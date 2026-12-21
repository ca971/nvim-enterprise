---@file lua/config/settings_manager.lua
---@description SettingsManager — high-level settings & user namespace management
---@module "config.settings_manager"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Settings loader and accessor (low-level)
---@see core.options Neovim native options applicator
---@see core.icons Icon provider (command descriptions, notifications)
---@see core.class OOP base class (Class:extend)
---@see core.utils File I/O, string helpers, table utilities
---@see core.platform Platform detection (path_join, config_dir)
---@see core.logger Structured logging utility
---@see users.user_manager User namespace CRUD operations
---@see users.namespace Individual namespace abstraction (lock, meta, paths)
---@see config.colorscheme_manager Colorscheme application and commands
---
local Class = require("core.class")
local utils = require("core.utils")
local platform = require("core.platform")
local icons = require("core.icons")
local Logger = require("core.logger")

local log = Logger:for_module("config.settings_manager")

-- CLASS DEFINITION

---@class SettingsManager : Class
local SettingsManager = Class:extend("SettingsManager")

-- CONSTRUCTOR

--- Initialize the SettingsManager instance.
--- Loads the core.settings reference for all subsequent operations.
---@return nil
function SettingsManager:init()
	self._settings = require("core.settings")
end

-- INTERNAL HELPERS

--- Get the user_manager instance (lazy accessor).
---
--- Not stored as a field to avoid circular dependency issues
--- during early initialization.
---@return UserManager
---@private
function SettingsManager:_user_manager()
	return require("users.user_manager")
end

--- Update the `active_user` field in root `settings.lua` on disk.
---
--- Uses regex replacement to find `active_user = "..."` and replace
--- the value. This preserves all other settings and formatting.
---@param new_user string New user name to write
---@return boolean success Whether the file was updated
---@return string|nil error Error message if failed
---@private
function SettingsManager:_update_active_user_in_file(new_user)
	local path = platform:path_join(platform.config_dir, "settings.lua")
	local content, read_err = utils.read_file(path)
	if not content then return false, "Cannot read settings.lua: " .. (read_err or "unknown") end

	local new_content, count = content:gsub('(active_user%s*=%s*)"[^"]*"', '%1"' .. new_user .. '"')

	if count == 0 then return false, "Could not find 'active_user' field in settings.lua" end

	local ok, write_err = utils.write_file(path, new_content)
	if not ok then return false, "Cannot write settings.lua: " .. (write_err or "unknown") end

	log:info("Updated active_user in settings.lua to '%s'", new_user)
	return true, nil
end

--- Display a diff between two user namespaces.
---@param name_a string First user name
---@param name_b string Second user name
---@return nil
---@private
function SettingsManager:_show_diff(name_a, name_b)
	local diff = self:_user_manager():diff(name_a, name_b)
	local lines = {
		string.format("%s Settings Diff: %s vs %s", icons.ui.Diff, name_a, name_b),
		string.rep("─", 55),
	}

	local only_a_count = utils.tbl_count(diff.only_a)
	local only_b_count = utils.tbl_count(diff.only_b)
	local diff_count = utils.tbl_count(diff.different)
	local same_count = utils.tbl_count(diff.same)

	lines[#lines + 1] = string.format(
		"  %s %d same  %s %d different  %s %d only in %s  %s %d only in %s",
		icons.ui.Check,
		same_count,
		icons.diagnostics.Warn,
		diff_count,
		icons.ui.BoldArrowRight,
		only_a_count,
		name_a,
		icons.ui.BoldArrowLeft,
		only_b_count,
		name_b
	)
	lines[#lines + 1] = ""

	if diff_count > 0 then
		lines[#lines + 1] = "  Different values:"
		for k, v in pairs(diff.different) do
			lines[#lines + 1] = string.format("    %s:", k)
			lines[#lines + 1] = string.format("      %s: %s", name_a, vim.inspect(v.a):gsub("\n", " "))
			lines[#lines + 1] = string.format("      %s: %s", name_b, vim.inspect(v.b):gsub("\n", " "))
		end
		lines[#lines + 1] = ""
	end

	if only_a_count > 0 then
		lines[#lines + 1] = string.format("  Only in %s:", name_a)
		for k, v in pairs(diff.only_a) do
			lines[#lines + 1] = string.format("    %s = %s", k, vim.inspect(v):gsub("\n", " "))
		end
		lines[#lines + 1] = ""
	end

	if only_b_count > 0 then
		lines[#lines + 1] = string.format("  Only in %s:", name_b)
		for k, v in pairs(diff.only_b) do
			lines[#lines + 1] = string.format("    %s = %s", k, vim.inspect(v):gsub("\n", " "))
		end
	end

	vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "NvimEnterprise — User Diff" })
end

-- USER MANAGEMENT
--
-- High-level user operations that orchestrate multiple subsystems:
-- settings, options, keymaps, colorscheme, metadata, notifications.
-- These are the methods called by Vim commands and external APIs.

--- Switch the active user at runtime (hot-swap).
---
--- Executes an 8-step pipeline:
--- 1. Update `active_user` in root `settings.lua` on disk
--- 2. Reload settings in memory
--- 3. Re-apply Neovim options (deferred if in a special buffer)
--- 4. Invalidate options cache
--- 5. Load new user's keymaps
--- 6. Apply new colorscheme
--- 7. Record switch in namespace metadata
--- 8. Notify user with summary
---@param name string Target user namespace name
---@return boolean success Whether the switch completed
---@return string|nil error Error message if failed
function SettingsManager:switch_user(name)
	local um = self:_user_manager()

	if not um:exists(name) then
		return false, string.format("User '%s' does not exist. Create it first with :UserCreate %s", name, name)
	end

	local current = self._settings:get("active_user", "default")
	if current == name then return false, string.format("User '%s' is already active", name) end

	-- ── Step 1: Update settings.lua on disk ──────────────────────────
	local ok, err = self:_update_active_user_in_file(name)
	if not ok then return false, err end

	-- ── Step 2: Reload settings in memory ────────────────────────────
	self._settings:reload(name)

	-- ── Step 3: Re-apply options (deferred if special buffer) ────────
	local cur_buf = vim.api.nvim_get_current_buf()
	local cur_bt = vim.bo[cur_buf].buftype
	local cur_ft = vim.bo[cur_buf].filetype
	local is_special = cur_bt == "nofile"
		or cur_ft == "dashboard"
		or cur_ft == "lazy"
		or cur_ft == "mason"
		or not vim.bo[cur_buf].modifiable

	if is_special then
		-- Defer options.setup() to next normal buffer
		local options_applied = false
		vim.api.nvim_create_autocmd("BufEnter", {
			once = true,
			callback = function()
				if not options_applied then
					options_applied = true
					local buf = vim.api.nvim_get_current_buf()
					if vim.bo[buf].buftype == "" and vim.bo[buf].modifiable then require("core.options").setup() end
				end
			end,
			desc = "NvimEnterprise: Deferred options.setup() after user switch",
		})
		-- Leader keys must be set immediately regardless
		vim.g.mapleader = self._settings:get("keymaps.leader", " ")
		vim.g.maplocalleader = self._settings:get("keymaps.local_leader", "\\")
	else
		require("core.options").setup()
	end

	-- ── Step 4: Invalidate options cache ─────────────────────────────
	local options = require("core.options")
	if options.invalidate_cache then options.invalidate_cache() end

	-- ── Step 5: Load new user's keymaps ──────────────────────────────
	local Namespace = require("users.namespace")
	local ns = Namespace:new(name)
	ns:load_keymaps()

	-- ── Step 6: Apply new colorscheme ────────────────────────────────
	local cs_ok, cs_manager = pcall(require, "config.colorscheme_manager")
	if cs_ok then cs_manager:apply() end

	-- ── Step 7: Record switch in metadata ────────────────────────────
	ns:record_switch()

	-- ── Step 8: Notify ───────────────────────────────────────────────
	vim.schedule(function()
		vim.notify(
			string.format(
				"%s Switched to user '%s'\n\n"
					.. "  %s Options & keymaps reloaded\n"
					.. "  %s Colorscheme applied\n"
					.. "  %s Plugin changes require :NvimRestart",
				icons.ui.User,
				name,
				icons.ui.Check,
				icons.ui.Check,
				icons.ui.Fire
			),
			vim.log.levels.INFO,
			{ title = "NvimEnterprise — User Switch" }
		)
	end)

	log:info("Switched active user from '%s' to '%s'", current, name)
	return true, nil
end

--- Create a new user namespace.
---@param name string Namespace name (alphanumeric + hyphens)
---@param profile? string Optional profile template to apply
---@return boolean success Whether creation succeeded
---@return string|nil error Error message if failed
function SettingsManager:create_user(name, profile)
	local um = self:_user_manager()
	local ok, err = um:create(name, profile)
	if ok then
		local profile_info = profile and (" (profile: " .. profile .. ")") or ""
		vim.schedule(function()
			vim.notify(
				string.format(
					"%s Created user namespace '%s'%s\n\n"
						.. "  Edit settings: :UserEdit %s\n"
						.. "  Switch to it:  :UserSwitch %s",
					icons.ui.Plus,
					name,
					profile_info,
					name,
					name
				),
				vim.log.levels.INFO,
				{ title = "NvimEnterprise — User Created" }
			)
		end)
	end
	return ok, err
end

--- Delete a user namespace.
---
--- If the target user is currently active, switches to "default" first.
---@param name string Namespace name to delete
---@return boolean success Whether deletion succeeded
---@return string|nil error Error message if failed
function SettingsManager:delete_user(name)
	local um = self:_user_manager()
	local current = self._settings:get("active_user", "default")

	-- Switch away if deleting the active user
	if current == name then
		local switch_ok, switch_err = self:switch_user("default")
		if not switch_ok then return false, "Cannot switch to default before deletion: " .. (switch_err or "unknown") end
	end

	local ok, err = um:delete(name)
	if ok then
		vim.schedule(function()
			vim.notify(
				string.format("%s Deleted user namespace '%s'", icons.ui.BoldClose, name),
				vim.log.levels.INFO,
				{ title = "NvimEnterprise — User Deleted" }
			)
		end)
	end
	return ok, err
end

--- List all user namespaces with status and features.
---@return nil
function SettingsManager:list_users()
	local um = self:_user_manager()
	local infos = um:list_detailed()
	local current = self._settings:get("active_user", "default")

	local lines = { "User Namespaces:\n" }
	for _, info in ipairs(infos) do
		local marker = info.name == current and icons.ui.BoldArrowRight or "  "
		local status = info.name == current and "(active)" or ""
		local features = {}
		if info.has_settings then table.insert(features, "settings") end
		if info.has_keymaps then table.insert(features, "keymaps") end
		if info.has_plugins then table.insert(features, "plugins") end
		if info.is_locked then table.insert(features, icons.ui.Lock .. "locked") end

		local meta_info = ""
		if info.profile then meta_info = meta_info .. " profile:" .. info.profile end
		if info.switch_count and info.switch_count > 0 then meta_info = meta_info .. " switches:" .. info.switch_count end

		table.insert(
			lines,
			string.format(
				"%s %s %s [%s]%s",
				marker,
				info.name,
				status,
				#features > 0 and table.concat(features, ", ") or "empty",
				meta_info
			)
		)
	end

	vim.schedule(function()
		vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = icons.ui.User .. " NvimEnterprise — Users" })
	end)
end

--- Open a user's settings file for editing.
---@param name? string User name (defaults to active user)
---@return nil
function SettingsManager:edit_user(name)
	name = name or self._settings:get("active_user", "default")
	local Namespace = require("users.namespace")
	local ns = Namespace:new(name)

	if not ns:exists() then
		vim.notify(
			string.format("User '%s' does not exist. Create it first with :UserCreate %s", name, name),
			vim.log.levels.WARN,
			{ title = "NvimEnterprise" }
		)
		return
	end

	vim.cmd("edit " .. ns.settings_path)
end

--- Open the root `settings.lua` for editing.
---@return nil
function SettingsManager:edit_global_settings()
	local path = platform:path_join(platform.config_dir, "settings.lua")
	vim.cmd("edit " .. path)
end

-- VIM COMMANDS
--
-- Registers all user management commands. Each command supports both
-- direct invocation (:UserSwitch john) and interactive mode (omit args
-- to get a vim.ui.select/input prompt). Tab-completion is provided
-- where applicable.
--
-- Commands are registered once by config/init.lua after lazy.setup().

--- Register all user management and settings Vim commands.
---
--- Registers 17+ commands covering user CRUD, import/export,
--- diff, lock/unlock, health, stats, settings, and colorscheme.
--- Also sets up project-based auto-switch (.nvimuser) and
--- colorscheme commands via their respective managers.
---@return nil
-- VIM COMMANDS

require("config.settings_manager.commands")(SettingsManager)

-- SINGLETON
--
-- Only one SettingsManager instance exists per session. The singleton
-- is created on first require and reused thereafter.

---@type SettingsManager
local _instance

--- Get or create the singleton SettingsManager instance.
---@return SettingsManager instance The singleton instance
local function get_instance()
	if not _instance then
		---@diagnostic disable-next-line: assign-type-mismatch
		_instance = SettingsManager:new()
	end
	return _instance
end

return get_instance()
