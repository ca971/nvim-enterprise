---@file lua/config/settings_manager/commands.lua
---@description Vim command registration mixin for SettingsManager.
---@module "config.settings_manager.commands"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local utils = require("core.utils")
local icons = require("core.icons")
local Logger = require("core.logger")
local log = Logger:for_module("config.settings_manager")

return function(SettingsManager)
	function SettingsManager:register_commands()
		local self_ref = self
		local Namespace = require("users.namespace")

		-- ── :UserCreate <name> [profile] ─────────────────────────────────
		vim.api.nvim_create_user_command("UserCreate", function(cmd)
			local args = vim.split(utils.trim(cmd.args), "%s+")
			local name = args[1] or ""
			local profile = args[2]

			if name == "" then
				-- Interactive mode with profile selection
				vim.ui.input({ prompt = icons.ui.User .. " New user name: " }, function(input_name)
					if not input_name or input_name == "" then return end

					local profiles = self_ref:_user_manager():list_profiles()
					local choices = { "none (blank template)" }
					for _, p in ipairs(profiles) do
						choices[#choices + 1] = string.format("%s — %s", p.name, p.description)
					end

					vim.ui.select(choices, {
						prompt = icons.ui.Gear .. " Select profile:",
					}, function(_, idx)
						local selected_profile = nil
						if idx and idx > 1 then selected_profile = profiles[idx - 1].name end
						local create_ok, create_err = self_ref:create_user(input_name, selected_profile)
						if not create_ok then
							vim.notify(create_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
						end
					end)
				end)
			else
				local create_ok, create_err = self_ref:create_user(name, profile)
				if not create_ok then
					vim.notify(create_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
				end
			end
		end, {
			nargs = "*",
			desc = icons.ui.Plus .. " Create a new user namespace (optional: with profile)",
			complete = function(_, cmd_line)
				local args = vim.split(cmd_line, "%s+")
				if #args >= 3 then return vim.tbl_keys(Namespace.PROFILES) end
				return {}
			end,
		})

		-- ── :UserSwitch <name> ───────────────────────────────────────────
		vim.api.nvim_create_user_command("UserSwitch", function(cmd)
			local name = utils.trim(cmd.args)
			if name == "" then
				local users = self_ref:_user_manager():list()
				local current = self_ref._settings:get("active_user", "default")

				vim.ui.select(users, {
					prompt = icons.ui.User .. " Switch to user:",
					format_item = function(item)
						local ns = Namespace:new(item)
						local meta = ns:load_meta()
						local marker = item == current and "● " or "○ "
						local profile_tag = meta.profile and (" [" .. meta.profile .. "]") or ""
						local switch_info = meta.switch_count
								and meta.switch_count > 0
								and string.format(" (%d switches)", meta.switch_count)
							or ""
						return marker .. item .. profile_tag .. switch_info
					end,
				}, function(selected)
					if selected then
						local switch_ok, switch_err = self_ref:switch_user(selected)
						if not switch_ok then
							vim.notify(switch_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
						end
					end
				end)
			else
				local switch_ok, switch_err = self_ref:switch_user(name)
				if not switch_ok then
					vim.notify(switch_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
				end
			end
		end, {
			nargs = "?",
			desc = icons.ui.SignIn .. " Switch active user namespace",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserDelete <name> ───────────────────────────────────────────
		vim.api.nvim_create_user_command("UserDelete", function(cmd)
			local name = utils.trim(cmd.args)
			if name == "" then
				vim.notify("Usage: :UserDelete <name>", vim.log.levels.WARN, { title = "NvimEnterprise" })
				return
			end
			vim.ui.select({ "Yes, delete '" .. name .. "'", "No, cancel" }, {
				prompt = icons.ui.Fire .. " Delete user '" .. name .. "'? This cannot be undone.",
			}, function(choice)
				if choice and utils.starts_with(choice, "Yes") then
					local del_ok, del_err = self_ref:delete_user(name)
					if not del_ok then
						vim.notify(del_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
					end
				else
					vim.notify("Deletion cancelled", vim.log.levels.INFO, { title = "NvimEnterprise" })
				end
			end)
		end, {
			nargs = "?",
			desc = icons.ui.BoldClose .. " Delete a user namespace",
			complete = function()
				local users = require("users.user_manager"):list()
				return vim.tbl_filter(function(u)
					return u ~= "default"
				end, users)
			end,
		})

		-- ── :UserClone <source> <target> ─────────────────────────────────
		vim.api.nvim_create_user_command("UserClone", function(cmd)
			local args = vim.split(utils.trim(cmd.args), "%s+")
			local source = args[1] or ""
			local target = args[2] or ""

			if source == "" or target == "" then
				-- Interactive mode
				local users = self_ref:_user_manager():list()
				vim.ui.select(users, {
					prompt = icons.ui.Copy .. " Clone from:",
				}, function(selected_source)
					if not selected_source then return end
					vim.ui.input({ prompt = "New namespace name: " }, function(new_name)
						if not new_name or new_name == "" then return end
						local clone_ok, clone_err = self_ref:_user_manager():clone(selected_source, new_name)
						if clone_ok then
							vim.notify(
								string.format("%s Cloned '%s' → '%s'", icons.ui.Check, selected_source, new_name),
								vim.log.levels.INFO,
								{ title = "NvimEnterprise" }
							)
						else
							vim.notify(clone_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
						end
					end)
				end)
			else
				local clone_ok, clone_err = self_ref:_user_manager():clone(source, target)
				if clone_ok then
					vim.notify(
						string.format("%s Cloned '%s' → '%s'", icons.ui.Check, source, target),
						vim.log.levels.INFO,
						{ title = "NvimEnterprise" }
					)
				else
					vim.notify(clone_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
				end
			end
		end, {
			nargs = "*",
			desc = icons.ui.Copy .. " Clone a user namespace",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserExport [name] [path] ────────────────────────────────────
		vim.api.nvim_create_user_command("UserExport", function(cmd)
			local args = vim.split(utils.trim(cmd.args), "%s+")
			local name = args[1] or self_ref._settings:get("active_user", "default")
			local output_path = args[2]

			local export_ok, result = self_ref:_user_manager():export(name, output_path)
			if export_ok then
				vim.notify(
					string.format("%s Exported '%s' to:\n  %s", icons.ui.Check, name, result),
					vim.log.levels.INFO,
					{ title = "NvimEnterprise — Export" }
				)
			else
				vim.notify(result or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
			end
		end, {
			nargs = "*",
			desc = icons.documents.Export .. " Export user namespace to JSON",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserImport <path> [name] ────────────────────────────────────
		vim.api.nvim_create_user_command("UserImport", function(cmd)
			local args = vim.split(utils.trim(cmd.args), "%s+")
			local import_path = args[1] or ""
			local target_name = args[2]

			if import_path == "" then
				vim.notify("Usage: :UserImport <file.json> [name]", vim.log.levels.WARN, { title = "NvimEnterprise" })
				return
			end

			local import_ok, import_err = self_ref:_user_manager():import(import_path, target_name)
			if import_ok then
				vim.notify(
					string.format("%s Imported namespace from '%s'", icons.ui.Check, import_path),
					vim.log.levels.INFO,
					{ title = "NvimEnterprise — Import" }
				)
			else
				vim.notify(import_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
			end
		end, {
			nargs = "+",
			desc = icons.documents.Import .. " Import user namespace from JSON",
			complete = "file",
		})

		-- ── :UserDiff [a] [b] ────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserDiff", function(cmd)
			local args = vim.split(utils.trim(cmd.args), "%s+")
			local name_a = args[1]
			local name_b = args[2]

			if not name_a or not name_b then
				-- Interactive mode
				local users = self_ref:_user_manager():list()
				vim.ui.select(users, { prompt = "First user:" }, function(a)
					if not a then return end
					vim.ui.select(users, { prompt = "Compare with:" }, function(b)
						if not b then return end
						self_ref:_show_diff(a, b)
					end)
				end)
			else
				self_ref:_show_diff(name_a, name_b)
			end
		end, {
			nargs = "*",
			desc = icons.ui.Diff .. " Compare settings between two users",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserLock <name> ─────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserLock", function(cmd)
			local name = utils.trim(cmd.args)
			if name == "" then name = self_ref._settings:get("active_user", "default") end
			local ns = Namespace:new(name)
			local lock_ok, lock_err = ns:lock()
			if lock_ok then
				vim.notify(
					string.format("%s Locked namespace '%s'", icons.ui.Lock, name),
					vim.log.levels.INFO,
					{ title = "NvimEnterprise" }
				)
			else
				vim.notify(lock_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
			end
		end, {
			nargs = "?",
			desc = icons.ui.Lock .. " Lock a namespace (prevent deletion)",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserUnlock <name> ───────────────────────────────────────────
		vim.api.nvim_create_user_command("UserUnlock", function(cmd)
			local name = utils.trim(cmd.args)
			if name == "" then name = self_ref._settings:get("active_user", "default") end
			local ns = Namespace:new(name)
			local unlock_ok, unlock_err = ns:unlock()
			if unlock_ok then
				vim.notify(
					string.format("%s Unlocked namespace '%s'", icons.ui.Unlock, name),
					vim.log.levels.INFO,
					{ title = "NvimEnterprise" }
				)
			else
				vim.notify(unlock_err or "Unknown error", vim.log.levels.ERROR, { title = "NvimEnterprise" })
			end
		end, {
			nargs = "?",
			desc = icons.ui.Unlock .. " Unlock a namespace (allow deletion)",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserHealth [name] ───────────────────────────────────────────
		vim.api.nvim_create_user_command("UserHealth", function(cmd)
			local name = utils.trim(cmd.args)
			if name == "" then name = self_ref._settings:get("active_user", "default") end

			local report = self_ref:_user_manager():health_check(name)
			local lines = {
				string.format(
					"%s Health Check: %s  %s",
					icons.ui.User,
					name,
					report.ok and (icons.ui.Check .. " PASS") or (icons.diagnostics.Error .. " FAIL")
				),
				string.rep("─", 50),
			}

			for _, check in ipairs(report.checks) do
				local status_icon = check.status == "ok" and icons.ui.Check or icons.diagnostics.Error
				lines[#lines + 1] = string.format("  %s %-15s %s", status_icon, check.name, check.detail)
			end

			vim.notify(
				table.concat(lines, "\n"),
				report.ok and vim.log.levels.INFO or vim.log.levels.WARN,
				{ title = "NvimEnterprise — User Health" }
			)
		end, {
			nargs = "?",
			desc = icons.diagnostics.Info .. " Run health check on a namespace",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserStats ───────────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserStats", function()
			local stats = self_ref:_user_manager():stats()
			local lines = {
				string.format("%s User Statistics", icons.ui.Dashboard),
				string.rep("─", 45),
				string.format("  Namespaces:     %d", stats.total_namespaces),
				string.format("  Total switches: %d", stats.total_switches),
				string.format("  Total size:     %s", utils.format_bytes(stats.total_size)),
				string.format("  Most used:      %s (%d switches)", stats.most_used.name, stats.most_used.count),
				string.format("  Last switch:    %s (%s)", stats.last_switch.name, stats.last_switch.time or "never"),
				"",
				"  Available profiles:",
			}

			for _, profile_name in ipairs(stats.available_profiles) do
				local used = stats.profiles_used[profile_name] or 0
				lines[#lines + 1] = string.format("    • %s (%d users)", profile_name, used)
			end

			vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "NvimEnterprise — User Stats" })
		end, {
			nargs = 0,
			desc = icons.ui.Dashboard .. " Show user namespace statistics",
		})

		-- ── :UserList ────────────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserList", function()
			self_ref:list_users()
		end, {
			nargs = 0,
			desc = icons.ui.List .. " List all user namespaces",
		})

		-- ── :UserEdit [name] ─────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserEdit", function(cmd)
			local name = utils.trim(cmd.args)
			self_ref:edit_user(name ~= "" and name or nil)
		end, {
			nargs = "?",
			desc = icons.ui.Pencil .. " Edit user settings (default: active user)",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserInfo [name] ─────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserInfo", function(cmd)
			local name = utils.trim(cmd.args)
			if name == "" then name = self_ref._settings:get("active_user", "default") end
			local info = self_ref:_user_manager():info(name)
			local lines = {
				string.format("%s User: %s", icons.ui.User, info.name),
				string.rep("─", 40),
				string.format("  Path:        %s", info.path),
				string.format("  Exists:      %s", info.exists and "yes" or "no"),
				string.format("  Active:      %s", info.is_active and "yes" or "no"),
				string.format("  Locked:      %s", info.is_locked and "yes" or "no"),
				string.format("  Settings:    %s", info.has_settings and "yes" or "no"),
				string.format("  Keymaps:     %s", info.has_keymaps and "yes" or "no"),
				string.format("  Plugins:     %s (%d files)", info.has_plugins and "yes" or "no", info.plugin_count or 0),
				string.format("  Size:        %s", utils.format_bytes(info.total_size or 0)),
			}

			if info.created_at then lines[#lines + 1] = string.format("  Created:     %s", info.created_at) end
			if info.profile then lines[#lines + 1] = string.format("  Profile:     %s", info.profile) end
			if info.description and info.description ~= "" then
				lines[#lines + 1] = string.format("  Description: %s", info.description)
			end
			if info.switch_count and info.switch_count > 0 then
				lines[#lines + 1] = string.format("  Switches:    %d", info.switch_count)
			end
			if info.last_active then lines[#lines + 1] = string.format("  Last active: %s", info.last_active) end
			if info.cloned_from then lines[#lines + 1] = string.format("  Cloned from: %s", info.cloned_from) end
			if info.tags and #info.tags > 0 then
				lines[#lines + 1] = string.format("  Tags:        %s", table.concat(info.tags, ", "))
			end

			vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "NvimEnterprise — User Info" })
		end, {
			nargs = "?",
			desc = icons.ui.User .. " Show user namespace info",
			complete = function()
				return require("users.user_manager"):list()
			end,
		})

		-- ── :UserProfiles ────────────────────────────────────────────────
		vim.api.nvim_create_user_command("UserProfiles", function()
			local profiles = self_ref:_user_manager():list_profiles()
			local lines = {
				string.format("%s Available Profiles", icons.ui.Gear),
				string.rep("─", 50),
			}
			for _, p in ipairs(profiles) do
				lines[#lines + 1] = string.format("  %s %-12s %s", icons.ui.BoldArrowRight, p.name, p.description)
			end
			lines[#lines + 1] = ""
			lines[#lines + 1] = "  Usage: :UserCreate <name> <profile>"

			vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "NvimEnterprise — Profiles" })
		end, {
			nargs = 0,
			desc = icons.ui.Gear .. " Show available user profiles",
		})

		-- ── :Settings ────────────────────────────────────────────────────
		vim.api.nvim_create_user_command("Settings", function()
			self_ref:edit_global_settings()
		end, {
			nargs = 0,
			desc = icons.ui.Gear .. " Open root settings.lua",
		})

		-- ── :SettingsReload ──────────────────────────────────────────────
		vim.api.nvim_create_user_command("SettingsReload", function()
			self_ref._settings:reload()

			-- Re-apply options (deferred if special buffer)
			local buf = vim.api.nvim_get_current_buf()
			if vim.bo[buf].buftype == "" and vim.bo[buf].modifiable then
				require("core.options").setup()
			else
				vim.api.nvim_create_autocmd("BufEnter", {
					once = true,
					callback = function()
						local b = vim.api.nvim_get_current_buf()
						if vim.bo[b].buftype == "" and vim.bo[b].modifiable then require("core.options").setup() end
					end,
				})
				vim.g.mapleader = self_ref._settings:get("keymaps.leader", " ")
				vim.g.maplocalleader = self_ref._settings:get("keymaps.local_leader", "\\")
			end

			require("users").setup()
			local cs_ok, cs_mgr = pcall(require, "config.colorscheme_manager")
			if cs_ok then cs_mgr:apply() end
			vim.notify(icons.ui.Check .. " Settings reloaded", vim.log.levels.INFO, { title = "NvimEnterprise" })
		end, {
			nargs = 0,
			desc = icons.ui.Gear .. " Reload settings from disk",
		})

		-- ── Colorscheme commands (delegated) ─────────────────────────────
		local cs_ok, cs_mgr = pcall(require, "config.colorscheme_manager")
		if cs_ok then cs_mgr:register_commands() end

		-- ── Project auto-switch (.nvimuser) ──────────────────────────────
		self_ref:_user_manager():setup_auto_switch()

		log:debug("Registered all user management commands")
	end
end
