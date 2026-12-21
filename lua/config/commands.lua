---@file lua/config/commands.lua
---@description Commands — global utility commands for NvimEnterprise
---@module "config.commands"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see config.settings_manager User management commands (registered separately)
---@see config.colorscheme_manager Colorscheme commands (registered separately)
---@see config.extras_browser LazyVim extras browser UI
---@see core.settings Settings provider (all configuration reads)
---@see core.icons Icon provider (command descriptions, notifications)
---@see core.platform Platform detection (OS, arch, SSH, WSL, Docker, GUI)
---@see core.utils File I/O, string helpers, table utilities
---@see core.keymaps Keymap registry (audit, check_health)
---@see core.logger Structured logging (log file path)
---
local icons = require("core.icons")
local utils = require("core.utils")
local platform = require("core.platform")

---@class CommandsModule
local M = {}

-- HELPERS

--- Create a floating window with the given lines and close keymaps.
---
--- Used by :NvimCommands, :NvimLspInfo, :ListAllKeymaps to display
--- read-only information in a centered floating window.
---@param lines string[] Lines to display
---@param opts table Options: width, height, title, filetype, border
---@return integer buf Buffer handle
---@return integer win Window handle
---@private
local function create_info_float(lines, opts)
	opts = opts or {}
	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = opts.filetype or "nviminfo"

	local width = opts.width or 80
	local height = opts.height or math.min(#lines, math.floor(vim.o.lines * 0.85))
	local ui_info = vim.api.nvim_list_uis()[1]

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		col = math.floor((ui_info.width - width) / 2),
		row = math.floor((ui_info.height - height) / 2),
		style = "minimal",
		border = opts.border or "rounded",
		title = opts.title,
		title_pos = opts.title and "center" or nil,
	})

	vim.wo[win].winblend = 0
	vim.wo[win].cursorline = true

	-- Close keymaps
	local close = function()
		if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
	end
	vim.keymap.set("n", "q", close, { buffer = buf, silent = true })
	vim.keymap.set("n", "<Esc>", close, { buffer = buf, silent = true })

	return buf, win
end

-- SETUP
--
-- Registers all NvimEnterprise commands. Called once by config/init.lua
-- after lazy.setup() completes. Each command is documented with its
-- purpose and usage in the command description.

--- Register all NvimEnterprise global commands.
---@return nil
function M.setup()
	local settings = require("core.settings")

	require("config.commands.info")(settings, create_info_float)

	-- UTILITY COMMANDS

	-- ── :NvimRestart ─────────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimRestart", function()
		vim.cmd("silent! wall")
		vim.notify(icons.ui.Rocket .. " Restarting Neovim...", vim.log.levels.INFO, { title = "NvimEnterprise" })
		vim.defer_fn(function()
			-- Utilise la commande native :restart (Neovim 0.10+)
			local ok = pcall(vim.cmd, "restart")
			if not ok then
				-- Fallback pour les anciennes versions de Neovim
				local args = vim.v.argv
				vim.fn.jobstart(args, { detach = true })
				vim.cmd("qa!")
			end
		end, 200)
	end, {
		nargs = 0,
		desc = icons.ui.Rocket .. " Hot-restart Neovim",
	})

	-- ── :NvimLogView ─────────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimLogView", function()
		local log_path = vim.fn.stdpath("state") .. "/nvimenterprise.log"
		if not utils.file_exists(log_path) then
			vim.notify("No log file found", vim.log.levels.INFO, { title = "NvimEnterprise" })
			return
		end

		local lines = utils.read_lines(log_path)
		if not lines or #lines == 0 then
			vim.notify("Log file is empty", vim.log.levels.INFO, { title = "NvimEnterprise" })
			return
		end

		-- Limit to 1,000 lines to prevent slowdowns if the file is very large
		local max_lines = 1000
		local start_idx = math.max(1, #lines - max_lines + 1)

		-- Reverses the order of the lines (most recent first)
		local reversed = {}
		for i = #lines, start_idx, -1 do
			table.insert(reversed, lines[i])
		end

		-- Creates a read-only scratch buffer
		local buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, reversed)
		vim.bo[buf].modifiable = false
		vim.bo[buf].bufhidden = "wipe"
		vim.bo[buf].filetype = "log"

		-- Opens the buffer in a horizontal split
		vim.cmd("split")
		vim.api.nvim_win_set_buf(0, buf)

		-- Shortcuts for easy closing
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true, desc = "Close log" })
		vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = buf, silent = true, desc = "Close log" })
	end, {
		nargs = 0,
		desc = icons.ui.File .. " View NvimEnterprise log file (newest first)",
	})

	-- ── :NvimLogClear ────────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimLogClear", function()
		local log_path = vim.fn.stdpath("state") .. "/nvimenterprise.log"

		if utils.file_exists(log_path) then
			-- 1. Write the file to disk
			utils.write_file(log_path, "")

			-- 2. Automatically closes any open log viewing windows
			for _, win in ipairs(vim.api.nvim_list_wins()) do
				local buf = vim.api.nvim_win_get_buf(win)
				-- On vérifie si c'est notre buffer scratch de log
				if vim.bo[buf].filetype == "log" and vim.bo[buf].buftype == "nofile" then vim.api.nvim_win_close(win, true) end
			end

			vim.notify(icons.ui.Check .. " Log file cleared", vim.log.levels.INFO, { title = "NvimEnterprise" })
		else
			vim.notify("No log file to clear", vim.log.levels.INFO, { title = "NvimEnterprise" })
		end
	end, {
		nargs = 0,
		desc = icons.ui.BoldClose .. " Clear NvimEnterprise log file",
	})

	-- ── :NvimEditConfig ──────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimEditConfig", function()
		vim.cmd("cd " .. platform.config_dir)
		vim.cmd("Neotree reveal " .. platform.config_dir)
	end, {
		nargs = 0,
		desc = icons.ui.Gear .. " Open NvimEnterprise config in file explorer",
	})

	-- LAZYVIM EXTRAS

	-- ── :NvimExtras ──────────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimExtras", function()
		local browser = require("config.extras_browser")
		browser:show()
	end, {
		nargs = 0,
		desc = icons.misc.Lazy .. " Browse & toggle LazyVim extras (priority-sorted)",
	})

	-- GIT PROTOCOL

	-- ── :NvimGitProtocol ─────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimGitProtocol", function(cmd)
		local arg = utils.trim(cmd.args):lower()
		local current = settings:get("performance.git_protocol", "https")

		-- Show current protocol if no arg
		if arg == "" then
			vim.notify(
				string.format("%s Git protocol: %s\n\nUsage: :NvimGitProtocol <https|ssh>", icons.ui.Lock, current:upper()),
				vim.log.levels.INFO,
				{ title = "NvimEnterprise" }
			)
			return
		end

		-- Validate arg
		if arg ~= "https" and arg ~= "ssh" then
			vim.notify(
				"Invalid protocol. Use: :NvimGitProtocol <https|ssh>",
				vim.log.levels.ERROR,
				{ title = "NvimEnterprise" }
			)
			return
		end

		if arg == current then
			vim.notify(string.format("Already using %s", arg:upper()), vim.log.levels.INFO, { title = "NvimEnterprise" })
			return
		end

		-- Update settings.lua on disk
		local path = platform:path_join(platform.config_dir, "settings.lua")
		local content, read_err = utils.read_file(path)
		if not content then
			vim.notify("Cannot read settings.lua: " .. (read_err or ""), vim.log.levels.ERROR)
			return
		end

		local new_content, count = content:gsub('(git_protocol%s*=%s*)"[^"]*"', '%1"' .. arg .. '"')

		if count == 0 then
			vim.notify(
				"Could not find 'git_protocol' in settings.lua.\nAdd it manually under performance = { ... }",
				vim.log.levels.WARN,
				{ title = "NvimEnterprise" }
			)
			return
		end

		local write_ok, write_err = utils.write_file(path, new_content)
		if not write_ok then
			vim.notify("Cannot write settings.lua: " .. (write_err or ""), vim.log.levels.ERROR)
			return
		end

		-- Update in-memory settings
		settings:all().performance.git_protocol = arg

		vim.notify(
			string.format(
				"%s Git protocol switched to %s\n\n"
					.. "  %s New plugin clones will use %s\n"
					.. "  %s Existing plugins keep their current remote\n"
					.. "  %s To convert existing: :NvimGitConvert",
				icons.ui.Check,
				arg:upper(),
				icons.ui.Check,
				arg:upper(),
				icons.ui.Fire,
				icons.ui.Rocket
			),
			vim.log.levels.INFO,
			{ title = "NvimEnterprise — Git Protocol" }
		)
	end, {
		nargs = "?",
		desc = icons.ui.Lock .. " Show or switch git protocol (https/ssh)",
		complete = function()
			return { "https", "ssh" }
		end,
	})

	-- ── :NvimGitConvert ──────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimGitConvert", function()
		local protocol = settings:get("performance.git_protocol", "https")
		local lazy_dir = vim.fn.stdpath("data") .. "/lazy"

		if not utils.dir_exists(lazy_dir) then
			vim.notify("Lazy directory not found", vim.log.levels.ERROR)
			return
		end

		--- Plugins that should NEVER have their remote converted.
		--- lazy.nvim manages its own git state.
		---@type table<string, boolean>
		local skip_plugins = {
			["lazy.nvim"] = true,
		}

		local dirs = utils.list_dir(lazy_dir, "directory")
		local converted = 0
		local skipped = 0
		local convert_errors = 0

		for _, dir in ipairs(dirs) do
			if skip_plugins[dir] then
				skipped = skipped + 1
				goto continue
			end

			local repo_path = platform:path_join(lazy_dir, dir)
			local git_dir = platform:path_join(repo_path, ".git")

			if utils.dir_exists(git_dir) then
				local result = vim.fn.system({
					"git",
					"-C",
					repo_path,
					"remote",
					"get-url",
					"origin",
				})
				result = utils.trim(result)

				if vim.v.shell_error == 0 and result ~= "" then
					local new_url

					if protocol == "ssh" then
						new_url = result:gsub("https://github%.com/", "git@github.com:")
					else
						new_url = result:gsub("git@github%.com:", "https://github.com/")
					end

					if new_url ~= result then
						vim.fn.system({
							"git",
							"-C",
							repo_path,
							"remote",
							"set-url",
							"origin",
							new_url,
						})
						if vim.v.shell_error == 0 then
							converted = converted + 1
						else
							convert_errors = convert_errors + 1
						end
					end
				end
			end

			::continue::
		end

		vim.notify(
			string.format(
				"%s Converted %d plugin remotes to %s\n" .. "  %s %d skipped (protected)\n%s",
				icons.ui.Check,
				converted,
				protocol:upper(),
				icons.ui.Lock,
				skipped,
				convert_errors > 0 and string.format("  %s %d errors", icons.diagnostics.Error, convert_errors) or ""
			),
			vim.log.levels.INFO,
			{ title = "NvimEnterprise — Git Convert" }
		)
	end, {
		nargs = 0,
		desc = icons.ui.Rocket .. " Convert all plugin remotes to current git protocol",
	})

	-- KEYMAP AUDIT

	-- ── :ListAllKeymaps ──────────────────────────────────────────────
	vim.api.nvim_create_user_command("ListAllKeymaps", function()
		local modes = { "n", "i", "v", "x", "t" }
		local keymaps = {}
		for _, mode in ipairs(modes) do
			local maps = vim.api.nvim_get_keymap(mode)
			for _, km in ipairs(maps) do
				table.insert(keymaps, {
					mode = mode,
					lhs = km.lhs,
					desc = km.desc or "(no desc)",
					rhs = km.rhs or "<Lua>",
				})
			end
		end

		local lines = {
			"Mode | Key                | Description                     | Source / Action",
			string.rep("─", 100),
		}

		for _, km in ipairs(keymaps) do
			local source = km.rhs or "<Lua Callback>"
			local desc = (km.desc or "(no desc)"):sub(1, 40)
			table.insert(
				lines,
				string.format("%s | %-18s | %-31s | %s", km.mode, km.lhs:gsub("%s+", "<Space>"), desc, source)
			)
		end

		create_info_float(lines, {
			width = math.floor(vim.o.columns * 0.85),
			height = math.floor(vim.o.lines * 0.85),
			filetype = "keymap_list",
			border = settings:get("ui.float_border", "rounded"),
		})
	end, {
		nargs = 0,
		desc = "List all keymaps in floating window",
	})

	-- ── :NvimAuditKeymaps ────────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimAuditKeymaps", function()
		require("core.keymaps").audit()
	end, {
		nargs = 0,
		desc = icons.ui.Keymap .. " Audit all registered keymaps",
	})

	-- ── :NvimKeymapsConflicts ────────────────────────────────────────
	vim.api.nvim_create_user_command("NvimKeymapsConflicts", function()
		require("core.keymaps").check_health()
	end, {
		nargs = 0,
		desc = icons.ui.Keymap .. " Check keymap prefix conflicts",
	})

	-- DEFERRED REGISTRATION
	--
	-- Colorscheme commands must be registered AFTER lazy.nvim finishes
	-- loading so that all colorscheme plugins are known. The VeryLazy
	-- event fires after lazy.setup() completes and the UI is ready.

	vim.api.nvim_create_autocmd("User", {
		pattern = "VeryLazy",
		once = true,
		callback = function()
			local cs_ok, cs_manager = pcall(require, "config.colorscheme_manager")
			if cs_ok and cs_manager and cs_manager.register_commands then cs_manager:register_commands() end
		end,
	})
end

return M
