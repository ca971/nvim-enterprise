---@file lua/plugins/editor/neo-tree/actions.lua
---@description Neo-tree constants, helpers, actions and highlight setup.
---@module "plugins.editor.neo-tree.actions"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings = require("core.settings")
local icons = require("core.icons")
local platform = require("core.platform")

-- CONSTANTS

--- Maximum file size (in bytes) for content operations (copy, line count).
--- Prevents accidental clipboard flooding or slow reads on large files.
---@type integer
---@private
local MAX_FILE_SIZE = 10 * 1024 * 1024 -- 10 MB

--- Filetypes and buftypes that should not be replaced when opening files.
---@type string[]
---@private
local NO_REPLACE_TYPES = {
	"terminal",
	"trouble",
	"qf",
	"Outline",
	"aerial",
	"edgy",
	"toggleterm",
	"TelescopePrompt",
	"noice",
}

--- Path format identifiers for `copy_path()`.
---@alias PathFormat "absolute"|"relative"|"filename"|"stem"|"directory"

--- Path format functions keyed by `PathFormat`.
---@type table<PathFormat, fun(path: string): string>
---@private
local PATH_FORMATTERS = {
	absolute = function(p)
		return p
	end,
	relative = function(p)
		return vim.fn.fnamemodify(p, ":.")
	end,
	filename = function(p)
		return vim.fn.fnamemodify(p, ":t")
	end,
	stem = function(p)
		return vim.fn.fnamemodify(p, ":t:r")
	end,
	directory = function(p)
		return vim.fn.fnamemodify(p, ":h")
	end,
}

-- HELPERS: Notifications

--- Send a notification with the "Neo-tree" title and icon.
---@param msg string Notification message body
---@param level? integer vim.log.levels.* constant (default: INFO)
---@private
local function notify(msg, level)
	vim.notify(msg, level or vim.log.levels.INFO, {
		title = icons.tree.Explorer .. "  Neo-tree",
	})
end

-- HELPERS: Color Extraction

--- Extract a color component from an existing highlight group.
---@param name string Highlight group name (e.g. `"Function"`)
---@param component "fg"|"bg" Which color component to extract
---@return string|nil hex Hex color string (e.g. `"#7aa2f7"`) or `nil`
---@private
local function hl_color(name, component)
	local ok, group = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
	if ok and group[component] then return string.format("#%06x", group[component]) end
	return nil
end

-- HELPERS: Formatting

--- Format a byte count into a human-readable size string.
---@param size number File size in bytes
---@return string formatted Formatted size (e.g. `"1.5K"`, `"3.2M"`)
---@private
local function format_size(size)
	local units = { "B", "K", "M", "G", "T" }
	local unit_index = 1
	local value = size

	while value >= 1024 and unit_index < #units do
		value = value / 1024
		unit_index = unit_index + 1
	end

	if unit_index == 1 then return string.format("%d%s", value, units[unit_index]) end
	return string.format("%.1f%s", value, units[unit_index])
end

--- Format a Unix file mode into a `rwxrwxrwx` permission string.
--- Uses bitwise operations for correctness.
---@param mode number Raw `stat.mode` value
---@return string perms Formatted permission string (e.g. `"rwxr-xr--"`)
---@private
local function format_permissions(mode)
	local bits = mode % 512 -- last 9 bits (owner/group/other rwx)
	local result = {}
	local chars = { "r", "w", "x" }

	for i = 8, 0, -1 do
		local char_idx = (8 - i) % 3 + 1
		result[#result + 1] = (bit.band(bits, bit.lshift(1, i)) ~= 0) and chars[char_idx] or "-"
	end

	return table.concat(result)
end

-- HELPERS: Neo-tree Utilities

--- Resolve the directory path for a given Neo-tree node.
--- If the node is a directory, returns its path directly.
--- If the node is a file, returns its parent directory.
---@param node table Neo-tree node object
---@return string dir Absolute directory path
---@private
local function get_node_dir(node)
	local path = node:get_id()
	if node.type == "directory" then return path end
	return vim.fn.fnamemodify(path, ":h")
end

--- Safely refresh a Neo-tree source.
--- Wraps `require("neo-tree.sources.manager").refresh` in `pcall`
--- to prevent errors when Neo-tree is not fully loaded.
---@param source? string Source name (e.g. `"filesystem"`, `"git_status"`). Omit for all.
---@private
local function refresh(source)
	pcall(require("neo-tree.sources.manager").refresh, source)
end

-- ACTIONS: Path Operations

--- Copy a variant of the node's path to the system clipboard.
---@param state table Neo-tree state object
---@param fmt PathFormat Path format identifier
---@private
local function copy_path(state, fmt)
	local node = state.tree:get_node()
	local path = node:get_id()
	local result = (PATH_FORMATTERS[fmt] or PATH_FORMATTERS.absolute)(path)

	vim.fn.setreg("+", result, "c")
	notify(string.format("%s  Copied: %s", icons.ui.Check, result))
end

--- Copy the entire content of a file to the system clipboard.
--- Only works on file nodes smaller than `MAX_FILE_SIZE`.
---@param state table Neo-tree state object
---@private
local function copy_file_content(state)
	local node = state.tree:get_node()
	if node.type ~= "file" then
		notify("Can only copy content of files", vim.log.levels.WARN)
		return
	end

	local path = node:get_id()
	local stat = vim.uv.fs_stat(path)

	if stat and stat.size > MAX_FILE_SIZE then
		notify("File too large to copy (>10 MB)", vim.log.levels.WARN)
		return
	end

	local ok, content = pcall(vim.fn.readfile, path)
	if ok and content then
		vim.fn.setreg("+", table.concat(content, "\n"), "c")
		notify(string.format("%s  Copied %d lines from %s", icons.ui.Copy, #content, node.name))
	else
		notify("Failed to read file", vim.log.levels.ERROR)
	end
end

-- ACTIONS: System Integration

--- Open the node's file or directory with the system default application.
--- Uses platform-appropriate commands (macOS/Windows/WSL/Linux).
---@param state table Neo-tree state object
---@private
local function system_open(state)
	local node = state.tree:get_node()
	local path = node:get_id()

	---@type string[]
	local cmd
	if platform.is_mac then
		cmd = { "open", path }
	elseif platform.is_windows then
		cmd = { "cmd", "/c", "start", "", path }
	elseif platform.is_wsl then
		cmd = { "wslview", path }
	else
		cmd = { "xdg-open", path }
	end

	vim.fn.jobstart(cmd, { detach = true })
	notify(string.format("%s  Opened externally", icons.ui.Play))
end

--- Diff the selected file against the current buffer in a vertical split.
--- Closes Neo-tree before opening the diff to avoid layout issues.
---@param state table Neo-tree state object
---@private
local function diff_file(state)
	local node = state.tree:get_node()
	if node.type ~= "file" then
		notify("Can only diff files", vim.log.levels.WARN)
		return
	end
	local path = node:get_id()
	vim.cmd("Neotree close")
	vim.cmd("vert diffsplit " .. vim.fn.fnameescape(path))
end

--- Open a terminal in the directory of the selected node.
--- Closes Neo-tree first, then sets the local directory.
---@param state table Neo-tree state object
---@private
local function open_terminal_here(state)
	local node = state.tree:get_node()
	local dir = get_node_dir(node)
	vim.cmd("Neotree close")
	vim.cmd("lcd " .. vim.fn.fnameescape(dir))
	vim.cmd("terminal")
	vim.cmd("startinsert")
end

-- ACTIONS: File Operations

--- Move the selected node to system trash instead of permanent deletion.
--- Uses platform-appropriate trash commands with graceful fallback.
---@param state table Neo-tree state object
---@private
local function trash_delete(state)
	local node = state.tree:get_node()
	if node.type == "message" then return end

	local path = node:get_id()
	local name = node.name

	local confirm = vim.fn.confirm(string.format(" %s  Move '%s' to trash?", icons.ui.BoldClose, name), "&Yes\n&No", 2)
	if confirm ~= 1 then return end

	---@type string[]|nil
	local cmd

	if platform.is_mac then
		cmd = vim.fn.executable("trash") == 1 and { "trash", path } or { "mv", path, vim.fn.expand("~/.Trash/") }
	elseif platform.is_windows then
		notify("Trash not supported on Windows. Use 'd' to delete permanently.", vim.log.levels.WARN)
		return
	else
		if vim.fn.executable("gio") == 1 then
			cmd = { "gio", "trash", path }
		elseif vim.fn.executable("trash-put") == 1 then
			cmd = { "trash-put", path }
		else
			local trash_dir = vim.fn.expand("~/.local/share/Trash/files/")
			vim.fn.mkdir(trash_dir, "p")
			cmd = { "mv", path, trash_dir }
		end
	end

	vim.fn.system(cmd)
	if vim.v.shell_error == 0 then
		notify(string.format("%s  Trashed: %s", icons.ui.Check, name))
		refresh("filesystem")
	else
		notify(string.format("Failed to trash '%s'. Use 'd' to delete permanently.", name), vim.log.levels.ERROR)
	end
end

--- Toggle the executable permission bit on a file (Unix only).
--- Runs `chmod +x` or `chmod -x` depending on current state.
---@param state table Neo-tree state object
---@private
local function toggle_executable(state)
	if platform.is_windows then
		notify("Not supported on Windows", vim.log.levels.WARN)
		return
	end

	local node = state.tree:get_node()
	if node.type ~= "file" then
		notify("Can only toggle executable on files", vim.log.levels.WARN)
		return
	end

	local path = node:get_id()
	local stat = vim.uv.fs_stat(path)
	if not stat then return end

	-- Check if owner execute bit is set (0o100 = 64)
	local is_exec = bit.band(stat.mode, 64) ~= 0

	if is_exec then
		vim.fn.system({ "chmod", "-x", path })
		notify(string.format("%s  Removed execute: %s", icons.ui.Lock, node.name))
	else
		vim.fn.system({ "chmod", "+x", path })
		notify(string.format("%s  Made executable: %s", icons.ui.Unlock, node.name))
	end

	refresh("filesystem")
end

-- ACTIONS: Information Display

--- Display detailed file information in a floating popup window.
--- Shows: name, path, type, size, permissions, timestamps, line count.
---@param state table Neo-tree state object
---@private
local function file_info_popup(state)
	local node = state.tree:get_node()
	local path = node:get_id()
	local stat = vim.uv.fs_stat(path)

	if not stat then
		notify("Cannot stat: " .. path, vim.log.levels.WARN)
		return
	end

	---@type string[]
	local lines = {
		" " .. icons.documents.Default .. "  File Information",
		string.rep("─", 50),
		"",
		"  " .. icons.ui.File .. "  Name      " .. node.name,
		"  " .. icons.ui.Folder .. "  Path      " .. vim.fn.fnamemodify(path, ":."),
		"  " .. icons.ui.Settings .. "  Type      " .. stat.type,
		"  " .. icons.ui.Package .. "  Size      " .. format_size(stat.size) .. " (" .. stat.size .. " bytes)",
	}

	-- Permissions (Unix only)
	if not platform.is_windows then
		local perms = format_permissions(stat.mode)
		local octal = string.format("%o", stat.mode % 512)
		lines[#lines + 1] = "  " .. icons.ui.Lock .. "  Perms     " .. perms .. " (" .. octal .. ")"
	end

	-- Timestamps
	lines[#lines + 1] = ""
	lines[#lines + 1] = "  " .. icons.ui.Calendar .. "  Modified  " .. os.date("%Y-%m-%d %H:%M:%S", stat.mtime.sec)
	lines[#lines + 1] = "  " .. icons.ui.Calendar .. "  Accessed  " .. os.date("%Y-%m-%d %H:%M:%S", stat.atime.sec)
	if stat.birthtime and stat.birthtime.sec > 0 then
		lines[#lines + 1] = "  " .. icons.ui.Calendar .. "  Created   " .. os.date("%Y-%m-%d %H:%M:%S", stat.birthtime.sec)
	end

	-- Line count for text files
	if stat.type == "file" and stat.size < MAX_FILE_SIZE then
		local ok, content = pcall(vim.fn.readfile, path)
		if ok and content then
			lines[#lines + 1] = ""
			lines[#lines + 1] = "  " .. icons.ui.List .. "  Lines     " .. #content
		end
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "  Press q or <Esc> to close"

	-- Calculate popup dimensions
	local width = 4
	for _, line in ipairs(lines) do
		width = math.max(width, vim.fn.strdisplaywidth(line) + 4)
	end

	-- Create floating window
	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.api.nvim_set_option_value("modifiable", false, { buf = buf })
	vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "cursor",
		row = 1,
		col = 2,
		width = width,
		height = #lines,
		style = "minimal",
		border = settings:get("ui.float_border", "rounded"),
		title = " " .. icons.ui.File .. " Info ",
		title_pos = "center",
	})

	vim.api.nvim_set_option_value("winblend", 10, { win = win })
	vim.api.nvim_set_option_value("cursorline", false, { win = win })

	-- Close keymaps (single definition)
	for _, key in ipairs({ "q", "<Esc>", "<CR>" }) do
		vim.api.nvim_buf_set_keymap(buf, "n", key, "<cmd>close<cr>", { noremap = true, silent = true })
	end

	-- Auto-close on focus loss
	vim.api.nvim_create_autocmd("BufLeave", {
		buffer = buf,
		once = true,
		callback = function()
			pcall(vim.api.nvim_win_close, win, true)
		end,
	})
end

-- ACTIONS: Telescope Integration

--- Launch Telescope `find_files` scoped to the selected directory.
---@param state table Neo-tree state object
---@private
local function telescope_find_in_dir(state)
	local node = state.tree:get_node()
	local dir = get_node_dir(node)
	local short = vim.fn.fnamemodify(dir, ":~:.")

	local ok, builtin = pcall(require, "telescope.builtin")
	if ok then
		builtin.find_files({
			cwd = dir,
			prompt_title = icons.documents.FileFind .. " Find in " .. short,
		})
	else
		notify("Telescope not available", vim.log.levels.WARN)
	end
end

--- Launch Telescope `live_grep` scoped to the selected directory.
---@param state table Neo-tree state object
---@private
local function telescope_grep_in_dir(state)
	local node = state.tree:get_node()
	local dir = get_node_dir(node)
	local short = vim.fn.fnamemodify(dir, ":~:.")

	local ok, builtin = pcall(require, "telescope.builtin")
	if ok then
		builtin.live_grep({
			cwd = dir,
			prompt_title = icons.ui.Search .. " Grep in " .. short,
		})
	else
		notify("Telescope not available", vim.log.levels.WARN)
	end
end

-- ACTIONS: Git Integration

--- Show the git log/history for the selected file.
--- Tries integrations in order: diffview → telescope → terminal.
---@param state table Neo-tree state object
---@private
local function git_log_file(state)
	local node = state.tree:get_node()
	if node.type ~= "file" then
		notify("Can only show git log for files", vim.log.levels.WARN)
		return
	end

	local path = node:get_id()

	if pcall(require, "diffview") then
		vim.cmd("Neotree close")
		vim.cmd("DiffviewFileHistory " .. vim.fn.fnameescape(path))
	elseif pcall(require, "telescope.builtin") then
		require("telescope.builtin").git_bcommits({
			prompt_title = icons.git.Commit .. " Log: " .. node.name,
		})
	else
		vim.cmd("Neotree close")
		vim.cmd("terminal git log --oneline --follow " .. vim.fn.shellescape(path))
	end
end

-- HIGHLIGHTS

--- Apply theme-adaptive highlights for all Neo-tree UI elements.
--- Derives colors from the active colorscheme with curated fallbacks
--- (Tokyo Night palette). Called on setup and on every `ColorScheme` event.
---@private
local function apply_highlights()
	local hl = vim.api.nvim_set_hl
	local fg = function(name)
		return hl_color(name, "fg")
	end
	local bg = function(name)
		return hl_color(name, "bg")
	end

	local sidebar_bg = bg("NormalFloat") or bg("Normal")

	-- ── Sidebar panel ────────────────────────────────────────────────
	hl(0, "NeoTreeNormal", { bg = sidebar_bg })
	hl(0, "NeoTreeNormalNC", { bg = sidebar_bg })
	hl(0, "NeoTreeEndOfBuffer", { fg = sidebar_bg, bg = sidebar_bg })
	hl(0, "NeoTreeWinSeparator", { fg = sidebar_bg or fg("WinSeparator") or "#1d202f", bg = sidebar_bg })
	hl(0, "NeoTreeCursorLine", { bg = bg("CursorLine") })

	-- ── Names and icons ──────────────────────────────────────────────
	hl(0, "NeoTreeRootName", { fg = fg("Function") or "#7aa2f7", bold = true, italic = true })
	hl(0, "NeoTreeDirectoryName", { fg = fg("Directory") or "#7aa2f7", bold = true })
	hl(0, "NeoTreeDirectoryIcon", { fg = fg("Directory") or "#7aa2f7" })
	hl(0, "NeoTreeFileName", { fg = fg("Normal") or "#c0caf5" })
	hl(0, "NeoTreeFileNameOpened", { fg = fg("String") or "#9ece6a", bold = true })
	hl(0, "NeoTreeFileIcon", { link = "Normal" })
	hl(0, "NeoTreeSymbolicLinkTarget", { fg = fg("Special") or "#7dcfff", italic = true })

	-- ── Structural elements ──────────────────────────────────────────
	hl(0, "NeoTreeIndentMarker", { fg = fg("NonText") or "#3b4261" })
	hl(0, "NeoTreeExpander", { fg = fg("NonText") or "#3b4261" })
	hl(0, "NeoTreeModified", { fg = fg("DiagnosticWarn") or "#e0af68" })
	hl(0, "NeoTreeBufferNumber", { fg = fg("Comment") or "#565f89" })

	-- ── Dimmed elements ──────────────────────────────────────────────
	hl(0, "NeoTreeDotfile", { fg = fg("Comment") or "#565f89" })
	hl(0, "NeoTreeDimText", { fg = fg("Comment") or "#565f89" })
	hl(0, "NeoTreeFadeText1", { fg = fg("Comment") or "#565f89" })
	hl(0, "NeoTreeFadeText2", { fg = fg("NonText") or "#3b4261" })
	hl(0, "NeoTreeMessage", { fg = fg("Comment") or "#565f89", italic = true })

	-- ── Filter ───────────────────────────────────────────────────────
	hl(0, "NeoTreeFilterTerm", { fg = fg("String") or "#9ece6a", bold = true })

	-- ── Git status colors ────────────────────────────────────────────
	hl(0, "NeoTreeGitAdded", { fg = fg("DiffAdd") or "#449dab" })
	hl(0, "NeoTreeGitModified", { fg = fg("DiffChange") or "#6183bb" })
	hl(0, "NeoTreeGitDeleted", { fg = fg("DiffDelete") or "#914c54" })
	hl(0, "NeoTreeGitRenamed", { fg = fg("Special") or "#7dcfff" })
	hl(0, "NeoTreeGitUntracked", { fg = fg("DiagnosticHint") or "#73daca" })
	hl(0, "NeoTreeGitIgnored", { fg = fg("Comment") or "#565f89" })
	hl(0, "NeoTreeGitStaged", { fg = fg("String") or "#9ece6a" })
	hl(0, "NeoTreeGitUnstaged", { fg = fg("DiagnosticWarn") or "#e0af68" })
	hl(0, "NeoTreeGitConflict", { fg = fg("DiagnosticError") or "#f7768e", bold = true })

	-- ── Floating window ──────────────────────────────────────────────
	hl(0, "NeoTreeFloatBorder", { fg = fg("FloatBorder") or "#29a4bd", bg = sidebar_bg })
	hl(0, "NeoTreeFloatTitle", { fg = fg("FloatTitle") or "#7dcfff", bg = sidebar_bg, bold = true })
	hl(0, "NeoTreeFloatNormal", { bg = sidebar_bg })
	hl(0, "NeoTreeTitleBar", { fg = fg("Function") or "#7aa2f7", bg = sidebar_bg, bold = true })

	-- ── Source selector tabs ─────────────────────────────────────────
	local tab_sel_fg = fg("Normal") or "#c0caf5"
	local tab_sel_bg = bg("TabLineSel") or bg("CursorLine") or "#292e42"
	local tab_fg = fg("Comment") or "#565f89"
	local tab_bg = sidebar_bg

	hl(0, "NeoTreeTabActive", { fg = tab_sel_fg, bg = tab_sel_bg, bold = true })
	hl(0, "NeoTreeTabInactive", { fg = tab_fg, bg = tab_bg })
	hl(0, "NeoTreeTabSeparatorActive", { fg = tab_sel_bg, bg = tab_bg })
	hl(0, "NeoTreeTabSeparatorInactive", { fg = tab_bg, bg = tab_bg })

	-- ── Preview ──────────────────────────────────────────────────────
	hl(0, "NeoTreePreview", { link = "Search" })
end

return {
	MAX_FILE_SIZE = MAX_FILE_SIZE,
	NO_REPLACE_TYPES = NO_REPLACE_TYPES,
	PATH_FORMATTERS = PATH_FORMATTERS,
	apply_highlights = apply_highlights,
	copy_file_content = copy_file_content,
	copy_path = copy_path,
	diff_file = diff_file,
	file_info_popup = file_info_popup,
	format_permissions = format_permissions,
	format_size = format_size,
	get_node_dir = get_node_dir,
	git_log_file = git_log_file,
	hl_color = hl_color,
	notify = notify,
	open_terminal_here = open_terminal_here,
	refresh = refresh,
	system_open = system_open,
	telescope_find_in_dir = telescope_find_in_dir,
	telescope_grep_in_dir = telescope_grep_in_dir,
	toggle_executable = toggle_executable,
	trash_delete = trash_delete,
}
