---@file lua/plugins/ui/lualine/components.lua
---@description Lualine status component functions extracted from the plugin spec.
---@module "plugins.ui.lualine.components"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local shared = require("plugins.ui.lualine.shared")
local platform = shared.platform
local FT_TO_RUNTIME = shared.FT_TO_RUNTIME
local LAZY_TTL = shared.LAZY_TTL
local LSP_IGNORED = shared.LSP_IGNORED
local VERSION_ARGS = shared.VERSION_ARGS
local app = shared.app
local cache = shared.cache
local fmt = shared.fmt
local gi = shared.gi
local hl_bg = shared.hl_bg
local hl_fg = shared.hl_fg
local ic = shared.ic
local mi = shared.mi
local platform_ok = shared.platform_ok
local setting = shared.setting
local ui = shared.ui

--- Resolve a Nerd Font icon for a runtime key from `icons.app`.
---
--- Capitalizes the first letter of the runtime key to match the
--- `icons.app` naming convention (e.g. `"lua"` → `icons.app.Lua`).
--- Returns `"•"` as fallback if the icon is not found.
---
--- ```lua
--- runtime_icon("lua")    -- → "" (from icons.app.Lua)
--- runtime_icon("python") -- → "󰌠" (from icons.app.Python)
--- runtime_icon("unknown") -- → "•"
--- ```
---
---@param rt_key string Runtime key (e.g. `"lua"`, `"python"`, `"node"`)
---@return string icon Nerd Font icon or `"•"` fallback
---@nodiscard
local function runtime_icon(rt_key)
	local cap = rt_key:gsub("^%l", string.upper)
	return ic(app, cap, "•")
end

--- Show icon + version of the runtime matching the current filetype.
---
--- Detection flow:
--- 1. Map `vim.bo.filetype` → runtime key via `FT_TO_RUNTIME`
--- 2. Check `platform.runtimes[key]` for availability (startup cache)
--- 3. On first call per runtime: resolve executable via
---    `platform:get_runtime_executable()`, run it with `VERSION_ARGS`,
---    parse version with Lua pattern, cache result
--- 4. On subsequent calls: return cached version immediately
---
--- Returns empty string for unknown filetypes, unavailable runtimes,
--- or failed version detection. Never throws.
---
--- ```lua
--- -- With filetype = "lua" and luajit installed:
--- lang_runtime()  -- → " 2.1.0-beta3"
---
--- -- With filetype = "csv" (no runtime mapping):
--- lang_runtime()  -- → ""
--- ```
---
---@return string component Formatted `"icon version"` or `""` if not applicable
---@nodiscard
local function lang_runtime()
	local rt_key = FT_TO_RUNTIME[vim.bo.filetype]
	if not rt_key then return "" end

	-- Availability from platform (already detected at startup)
	if not platform_ok or not platform or not platform.runtimes or not platform.runtimes[rt_key] then return "" end

	-- Return cached version
	if cache.runtime_checked[rt_key] then
		local ver = cache.runtime_versions[rt_key]
		if not ver then return "" end
		return runtime_icon(rt_key) .. " " .. ver
	end

	-- First detection for this runtime
	cache.runtime_checked[rt_key] = true

	local vargs = VERSION_ARGS[rt_key]
	if not vargs then return "" end

	-- Get executable from platform registry (single source of truth)
	local exe = platform:get_runtime_executable(rt_key)
	if not exe then return "" end

	-- Prefer the standard `lua` binary over `luajit` if it's installed
	if rt_key == "lua" and vim.fn.executable("lua") == 1 then exe = "lua" end

	local output = vim.fn.system(exe .. " " .. vargs.args .. " 2>&1")
	local ver = output:match(vargs.pattern)

	-- If LuaJIT is still used as a fallback, display the base Lua version (5.1) instead of the JIT version
	if rt_key == "lua" and exe:match("luajit") then ver = "5.1" end

	if ver then
		cache.runtime_versions[rt_key] = ver
		return runtime_icon(rt_key) .. " " .. ver
	end

	return ""
end

-- COMPONENTS — Git (Section B)
--
-- Section B is designed to NEVER be empty. When no git branch is
-- available, it falls back to the project directory name. This
-- prevents separator glitches between sections A and C.

--- Show git branch name or project directory as fallback.
---
--- Reads `vim.b.gitsigns_head` (set by gitsigns.nvim) for the current
--- branch. If unavailable (not a git repo), falls back to showing the
--- current working directory basename with a 📂 prefix.
---
--- Branch names longer than 20 characters are truncated with `"…"`.
---
--- This function **always returns content**, ensuring section B is never
--- empty and the A→B→C powerline transition remains clean.
---
--- ```lua
--- -- In a git repo:
--- branch_or_cwd()  -- → " main"
--- branch_or_cwd()  -- → " feature/very-lon…"
---
--- -- Outside a git repo:
--- branch_or_cwd()  -- → "📂 my-project"
--- ```
---
---@return string component Branch name with icon, or project dir with 📂
---@nodiscard
local function branch_or_cwd()
	local branch = vim.b.gitsigns_head
	if branch and branch ~= "" then
		local bi = ic(gi, "Branch", "")
		return bi .. " " .. (#branch > 20 and branch:sub(1, 17) .. "…" or branch)
	end
	return "📂 " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
end

-- COMPONENTS — File Info (Sections C & Y)

--- Show the current file size in human-readable format.
---
--- Uses adaptive unit suffixes: B, KB, MB, GB. Only displayed for
--- readable files with a positive size. Returns empty string for
--- unnamed buffers, unreadable files, or empty files.
---
--- ```lua
--- -- For a 56.3KB file:
--- filesize_component()  -- → "󰒋 56.3KB"
---
--- -- For a 1234 byte file:
--- filesize_component()  -- → "󰒋 1234B"
---
--- -- For an unnamed buffer:
--- filesize_component()  -- → ""
--- ```
---
---@return string component File size with 󰒋 icon, or `""` if unavailable
---@nodiscard
local function filesize_component()
	local file = vim.fn.expand("%:p")
	if file == "" or vim.fn.filereadable(file) == 0 then return "" end
	local size = vim.fn.getfsize(file)
	if size <= 0 then return "" end
	local suffixes = { "B", "KB", "MB", "GB" }
	local i = 1
	while size > 1024 and i < #suffixes do
		size = size / 1024
		i = i + 1
	end
	return i == 1 and ("󰒋 " .. size .. "B") or fmt("󰒋 %.1f%s", size, suffixes[i])
end

--- Show the current indent style and width.
---
--- Displays `"󰌒 {shiftwidth}"` for spaces or `"󰌑 Tab:{tabstop}"` for tabs.
--- Reads from buffer-local options (`vim.bo.expandtab`, `vim.bo.shiftwidth`,
--- `vim.bo.tabstop`).
---
--- ```lua
--- -- With expandtab=true, shiftwidth=2:
--- indent_component()  -- → "󰌒 2"
---
--- -- With expandtab=false, tabstop=4:
--- indent_component()  -- → "󰌑 Tab:4"
--- ```
---
---@return string component Indent info string (always non-empty)
---@nodiscard
local function indent_component()
	return vim.bo.expandtab and ("󰌒 " .. vim.bo.shiftwidth) or ("󰌑 Tab:" .. vim.bo.tabstop)
end

--- Show word count for prose filetypes.
---
--- In visual mode, shows selected word count instead of total.
--- Uses `vim.fn.wordcount()` which is fast (no buffer scanning).
--- Returns empty string if wordcount fails.
---
--- ```lua
--- -- In normal mode (markdown file with 1234 words):
--- wordcount_component()  -- → "󰈭 1234w"
---
--- -- In visual mode (5 words selected):
--- wordcount_component()  -- → "󰈭 5w sel"
--- ```
---
---@return string component Word count with 󰈭 icon, or `""` on error
---@nodiscard
local function wordcount_component()
	local ok, wc = pcall(vim.fn.wordcount)
	if not ok then return "" end
	if wc.visual_words then return "󰈭 " .. wc.visual_words .. "w sel" end
	return "󰈭 " .. (wc.words or 0) .. "w"
end

--- Show the current buffer number.
---
--- Always returns a non-empty string. Useful for debugging and
--- buffer navigation reference.
---
--- ```lua
--- bufnr_component()  -- → "󰓩 3"
--- ```
---
---@return string component Buffer number with 󰓩 icon
---@nodiscard
local function bufnr_component()
	return "󰓩 " .. vim.api.nvim_get_current_buf()
end

-- COMPONENTS — Environment & Context (Section X)
--
-- Components that show the execution environment and session state.
-- Environment string is built once per session (doesn't change at
-- runtime). Session name is checked on every refresh.

--- Build a cached display string showing the current execution environment.
---
--- Detects runtime environment from `core.platform` flags and `vim.env`
--- variables. Result is cached for the entire session since these
--- conditions don't change at runtime.
---
--- Detected environments:
--- • SSH (with hostname) • Docker • WSL (with distro name)
--- • Proxmox • VPS • Tmux • Zellij
--- • GUI (Neovide/NvUI/FVim) • Nix shell • Devcontainer/Codespaces
---
--- ```lua
--- -- On SSH to server "dev01" inside tmux:
--- build_env_string()  -- → " dev01   Tmux"
---
--- -- On local macOS:
--- build_env_string()  -- → ""
--- ```
---
---@return string env_string Double-space-separated environment indicators, or `""`
---@nodiscard
local function build_env_string()
	if cache.env_built then return cache.env_string or "" end
	cache.env_built = true

	if not platform_ok or not platform then
		cache.env_string = ""
		return ""
	end

	local parts = {}

	--- Append an environment indicator to the parts list.
	---@param s string Environment indicator string
	local function append_env(s)
		parts[#parts + 1] = s
	end

	if platform.is_ssh then
		if not cache.hostname then
			local ok, hn = pcall(vim.fn.hostname)
			cache.hostname = ok and (hn:match("^([^%.]+)") or hn) or "remote"
		end
		append_env(" " .. cache.hostname)
	end
	if platform.is_docker then append_env("󰡨 Docker") end
	if platform.is_wsl then
		append_env("󰖳 WSL" .. (vim.env.WSL_DISTRO_NAME and (" " .. vim.env.WSL_DISTRO_NAME) or ""))
	end
	if platform.is_proxmox then append_env("󰒋 Proxmox") end
	if platform.is_vps and not platform.is_docker then append_env("☁ VPS") end
	if platform.is_tmux then append_env(" Tmux") end
	if platform.is_zellij then append_env(" Zellij") end
	if platform.is_gui then
		append_env(
			"󰖲 " .. (vim.g.neovide and "Neovide" or vim.g.nvui and "NvUI" or vim.g.fvim_loaded and "FVim" or "GUI")
		)
	end
	if vim.env.IN_NIX_SHELL or vim.env.NIX_STORE then append_env("❄ Nix") end
	if vim.env.REMOTE_CONTAINERS or vim.env.CODESPACES then append_env("󰜫 Dev") end

	cache.env_string = table.concat(parts, "  ")
	return cache.env_string
end

--- Show the active session name from auto-session or persisted.nvim.
---
--- Checks auto-session first (via `auto-session.lib`), then falls back
--- to `vim.g.persisted_loaded_session`. Displays only the basename
--- of the session path for compact display.
---
--- ```lua
--- -- With auto-session active:
--- session_component()  -- → "󰆔 my-project"
---
--- -- With no session:
--- session_component()  -- → ""
--- ```
---
---@return string component Session name with 󰆔 icon, or `""` if no session
---@nodiscard
local function session_component()
	local ok, lib = pcall(require, "auto-session.lib")
	if ok then
		local name = lib.current_session_name()
		if name and name ~= "" then return "󰆔 " .. vim.fn.fnamemodify(name, ":t") end
	end
	if vim.g.persisted_loaded_session then
		return "󰆔 " .. vim.fn.fnamemodify(vim.g.persisted_loaded_session, ":t:r")
	end
	return ""
end

--- Show the active Python virtual environment name.
---
--- Checks `VIRTUAL_ENV`, `CONDA_DEFAULT_ENV`, and `PYENV_VIRTUAL_ENV`
--- environment variables. Displays only the basename of the path.
--- Uses 󰏖 (package icon) to distinguish from the Python version
--- displayed by `lang_runtime()`.
---
--- ```lua
--- -- With VIRTUAL_ENV="/home/user/.venvs/myproject":
--- venv_component()  -- → "󰏖 myproject"
---
--- -- With no venv active:
--- venv_component()  -- → ""
--- ```
---
---@return string component Venv name with 󰏖 icon, or `""` if no venv
---@nodiscard
local function venv_component()
	local venv = vim.env.VIRTUAL_ENV or vim.env.CONDA_DEFAULT_ENV or vim.env.PYENV_VIRTUAL_ENV
	return venv and ("󰏖 " .. vim.fn.fnamemodify(venv, ":t")) or ""
end

-- COMPONENTS — Tools: LSP, AI, DAP, Macro, Search, Lazy, User
--
-- Components that display development tool information.
-- Each returns a string (empty if inactive/unavailable).
-- All external requires are wrapped in pcall.

--- Show active LSP client names for the current buffer.
---
--- Filters out copilot, null-ls, and none-ls (displayed in the AI
--- component instead). Truncates to `"first_name +N"` if the
--- combined display string exceeds 25 characters.
---
--- ```lua
--- -- Two LSP clients attached:
--- lsp_component()  -- → " lua_ls, stylua"
---
--- -- Many clients (truncated):
--- lsp_component()  -- → " tsserver +3"
---
--- -- No LSP clients:
--- lsp_component()  -- → ""
--- ```
---
---@return string component Formatted LSP client list with  icon, or `""`
---@nodiscard
local function lsp_component()
	local clients = vim.lsp.get_clients({ bufnr = 0 })
	if #clients == 0 then return "" end
	local names = {}
	for _, c in ipairs(clients) do
		if not LSP_IGNORED[c.name] then names[#names + 1] = c.name end
	end
	if #names == 0 then return "" end
	local display = table.concat(names, ", ")
	return " " .. (#display > 25 and (names[1] .. " +" .. (#names - 1)) or display)
end

--- Aggregate AI assistant status from all providers.
---
--- Checks in order: GitHub Copilot (LSP client or legacy function),
--- Supermaven, Codeium, and the settings-configured AI provider.
--- Combines all active providers into a single space-separated string.
---
--- ```lua
--- -- Copilot + configured provider "claude":
--- ai_component()  -- → "  🤖 claude"
---
--- -- No AI assistants active:
--- ai_component()  -- → ""
--- ```
---
---@return string component Space-separated AI status indicators, or `""`
---@nodiscard
local function ai_component()
	local parts = {}

	-- Copilot: check LSP client first, then legacy vimscript function
	local ok1, cls = pcall(vim.lsp.get_clients, { name = "copilot", bufnr = 0 })
	if ok1 and #cls > 0 then
		parts[#parts + 1] = " "
	else
		local ok2, en = pcall(vim.api.nvim_call_function, "copilot#Enabled", {})
		if ok2 and en == 1 then parts[#parts + 1] = " " end
	end

	-- Supermaven
	local ok3, smapi = pcall(require, "supermaven-nvim.api")
	if ok3 and smapi.is_running() then parts[#parts + 1] = "󱙺" end

	-- Codeium
	local ok4, cstat = pcall(vim.api.nvim_call_function, "codeium#GetStatusString", {})
	if ok4 and cstat and vim.trim(cstat) ~= "" then parts[#parts + 1] = "󰘦 " .. vim.trim(cstat) end

	-- Configured provider from settings
	if setting("ai.enabled", false) then
		local provider = setting("ai.provider", "")
		if provider ~= "" and provider ~= "none" then parts[#parts + 1] = ic(mi, "AI", "🤖") .. " " .. provider end
	end

	return table.concat(parts, " ")
end

--- Show DAP (Debug Adapter Protocol) session status.
---
--- Displays the current debug status when a DAP session is active.
--- Falls back to `"active"` if `dap.status()` returns empty.
---
--- ```lua
--- -- While debugging at a breakpoint:
--- dap_component()  -- → "󰃤 Stopped at line 42"
---
--- -- No debug session:
--- dap_component()  -- → ""
--- ```
---
---@return string component Debug status with 󰃤 icon, or `""`
---@nodiscard
local function dap_component()
	local ok, dap = pcall(require, "dap")
	if not ok or not dap.session() then return "" end
	local status = dap.status()
	return "󰃤 " .. (status ~= "" and status or "active")
end

--- Show macro recording indicator.
---
--- Displays `"󰑋 REC @{register}"` when actively recording a macro.
--- Only visible during recording (ephemeral, high-visibility component).
---
--- ```lua
--- -- Recording into register q:
--- macro_component()  -- → "󰑋 REC @q"
---
--- -- Not recording:
--- macro_component()  -- → ""
--- ```
---
---@return string component Recording indicator with register name, or `""`
---@nodiscard
local function macro_component()
	local reg = vim.fn.reg_recording()
	return reg ~= "" and ("󰑋 REC @" .. reg) or ""
end

--- Show search match count (current/total).
---
--- Only displayed when `hlsearch` is active. Uses `vim.fn.searchcount()`
--- with a maximum of 999 matches and 250ms timeout to avoid blocking
--- on large files.
---
--- ```lua
--- -- Searching for "function" (3rd of 42 matches):
--- search_component()  -- → " 3/42"
---
--- -- No active search:
--- search_component()  -- → ""
--- ```
---
---@return string component Formatted `" current/total"`, or `""`
---@nodiscard
local function search_component()
	if vim.v.hlsearch == 0 then return "" end
	local ok, count = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 250 })
	if ok and count and count.total and count.total > 0 then return fmt(" %d/%d", count.current, count.total) end
	return ""
end

--- Show count of available lazy.nvim plugin updates.
---
--- Uses a TTL-based cache (`LAZY_TTL` = 300s) to avoid checking on
--- every statusline refresh. Only displays when updates are available.
---
--- ```lua
--- -- 5 updates available:
--- lazy_updates()  -- → "󰏔 5"
---
--- -- No updates or lazy not loaded:
--- lazy_updates()  -- → ""
--- ```
---
---@return string component Update count with 󰏔 icon, or `""`
---@nodiscard
local function lazy_updates()
	local now = (vim.uv or vim.loop).now() / 1000
	if cache.lazy_updates and (now - cache.lazy_checked) < LAZY_TTL then
		return cache.lazy_updates > 0 and ("󰏔 " .. cache.lazy_updates) or ""
	end
	local ok, ls = pcall(require, "lazy.status")
	if ok and ls.has_updates() then
		local num = tonumber(ls.updates():match("%d+")) or 0
		cache.lazy_updates, cache.lazy_checked = num, now
		return num > 0 and ("󰏔 " .. num) or ""
	end
	cache.lazy_updates, cache.lazy_checked = 0, now
	return ""
end

--- Show the active user namespace name.
---
--- Reads from `_G.NvimConfig.state.active_user` (set by settings_manager).
--- Defaults to `"default"` if the global state is not initialized.
---
--- This component is the **anchor** of section X — it is always visible
--- and always positioned last to ensure clean X→Y separator rendering.
---
--- ```lua
--- -- With custom user namespace "work":
--- user_component()  -- → "U work"
---
--- -- Default state:
--- user_component()  -- → "U default"
--- ```
---
---@return string component User name with icon (always non-empty)
---@nodiscard
local function user_component()
	local user = (_G.NvimConfig and _G.NvimConfig.state and _G.NvimConfig.state.active_user) or "default"
	return ic(ui, "User", "U") .. " " .. user
end

-- COMPONENTS — Noice (Section C)
--
-- Displays noice.nvim command and mode indicators inline in the
-- file section. Conditional: only shown when noice has content.

--- Show the last noice.nvim command display.
---
--- Renders the command-line content captured by noice's `command`
--- status module. Empty when no command is being displayed.
---
--- ```lua
--- -- After running :%s/foo/bar/g:
--- noice_command()  -- → ":%s/foo/bar/g"
---
--- -- No command displayed:
--- noice_command()  -- → ""
--- ```
---
---@return string component Last command string, or `""`
---@nodiscard
local function noice_command()
	local ok, noice = pcall(require, "noice")
	return (ok and noice.api.status.command.has()) and noice.api.status.command.get() or ""
end

--- Show the current noice.nvim mode indicator.
---
--- Renders mode information captured by noice's `mode` status module
--- (e.g., recording indicator, visual mode details).
---
--- ```lua
--- -- In visual block mode:
--- noice_mode()  -- → "-- VISUAL BLOCK --"
---
--- -- No mode displayed:
--- noice_mode()  -- → ""
--- ```
---
---@return string component Mode indicator string, or `""`
---@nodiscard
local function noice_mode()
	local ok, noice = pcall(require, "noice")
	return (ok and noice.api.status.mode.has()) and noice.api.status.mode.get() or ""
end

-- COMPONENTS — DateTime (Section Z)
--
-- Section Z uses a dynamic accent color derived from the active
-- colorscheme. The accent is applied by overriding lualine_z_*
-- highlight groups for all modes.

--- Show date and time in European 24h format.
---
--- Format: `DD.MM.YYYY HH:MM` with a 󰃭 calendar icon prefix.
--- The section Z background color is controlled by `apply_datetime_hl()`
--- which derives the accent from the active colorscheme.
---
--- ```lua
--- datetime_component()  -- → "󰃭 10.03.2026 08:25"
--- ```
---
---@return string component Formatted date and time (always non-empty)
---@nodiscard
local function datetime_component()
	return "󰃭 " .. os.date("%d.%m.%Y") .. " " .. os.date("%H:%M")
end

--- Get the accent color for the datetime badge from the active colorscheme.
---
--- Cascades through semantic highlight groups to find a prominent
--- accent color. This ensures the datetime badge looks good on ANY
--- colorscheme without hardcoding theme-specific values:
---
--- • Catppuccin Mocha: `#89b4fa` (blue)
--- • Tokyo Night:      `#7aa2f7` (blue)
--- • Gruvbox:          `#8ec07c` (aqua)
--- • Dracula:          `#bd93f9` (purple)
---
--- Cascade order: `Function` → `@keyword` → `Statement` → `DiagnosticInfo`
---
---@return string hex Accent hex color (always returns a value, fallback `"#94e2d5"`)
---@nodiscard
local function datetime_accent()
	return hl_fg("Function") or hl_fg("@keyword") or hl_fg("Statement") or hl_fg("DiagnosticInfo") or "#94e2d5"
end

--- Override lualine_z highlight groups for ALL modes with accent colors.
---
--- Forces the entire section Z to use the accent background (derived from
--- the active colorscheme's `Function` fg). Lualine's natural section
--- separator between Y and Z then creates a perfect powerline transition.
---
--- Overrides: `lualine_z_{normal,insert,visual,replace,command,terminal,inactive}`
---
--- Called once at setup and again on every `ColorScheme` event to keep
--- the accent in sync with theme changes.
---
---@return nil
local function apply_datetime_hl()
	local accent = datetime_accent()
	local dark = hl_bg("Normal") or "#1e1e2e"
	for _, mode in ipairs({ "normal", "insert", "visual", "replace", "command", "terminal", "inactive" }) do
		vim.api.nvim_set_hl(0, "lualine_z_" .. mode, { fg = dark, bg = accent, bold = true })
	end
end

-- CONDITIONS
--
-- Boolean functions that control component visibility in lualine.
-- Each condition is wrapped in safe_cond() at the call site via
-- the comp() factory. Raw functions are defined here for clarity.
--
-- Categories:
--   • Tool availability (LSP, noice, DAP, lazy)
--   • Runtime state (recording, searching, debugging)
--   • Environment (session, env string, venv, lang runtime)
--   • Filetype checks (prose)
--   • Encoding/format anomalies (non-UTF-8, non-Unix)

return {
	ai_component = ai_component,
	apply_datetime_hl = apply_datetime_hl,
	branch_or_cwd = branch_or_cwd,
	bufnr_component = bufnr_component,
	build_env_string = build_env_string,
	dap_component = dap_component,
	datetime_accent = datetime_accent,
	datetime_component = datetime_component,
	filesize_component = filesize_component,
	indent_component = indent_component,
	lang_runtime = lang_runtime,
	lazy_updates = lazy_updates,
	lsp_component = lsp_component,
	macro_component = macro_component,
	noice_command = noice_command,
	noice_mode = noice_mode,
	runtime_icon = runtime_icon,
	search_component = search_component,
	session_component = session_component,
	user_component = user_component,
	venv_component = venv_component,
	wordcount_component = wordcount_component,
}
