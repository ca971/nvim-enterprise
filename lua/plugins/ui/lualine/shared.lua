---@file lua/plugins/ui/lualine/shared.lua
---@description Shared state and helpers for the lualine component modules.
---@module "plugins.ui.lualine.shared"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

-- GUARD & DEPENDENCIES

local settings_ok, settings = pcall(require, "core.settings")
if settings_ok and not settings:is_plugin_enabled("lualine") then return {} end

local augroup = require("core.utils").augroup
local platform_ok, platform = pcall(require, "core.platform")
local icons_ok, icons = pcall(require, "core.icons")

--- Fallback icon tables when core.icons is unavailable (minimal startup).
--- Guarantees lualine never crashes on missing icons regardless of load order.
---@type table<string, table<string, string>>
if not icons_ok or not icons then
	icons = {
		powerline = {
			Left = "",
			Right = "",
			Thin_left = "",
			Thin_right = "",
			Round_left = "",
			Round_right = "",
			Round_thin_left = "",
			Round_thin_right = "",
		},
		git = { Branch = "", Added = "+", Modified = "~", Removed = "-" },
		diagnostics = { Error = "E", Warn = "W", Info = "I", Hint = "H" },
		ui = { User = "U", Pencil = "●", Lock = "RO", NewFile = "N" },
		misc = { AI = "AI" },
		app = {},
	}
end

-- LOCAL REFERENCES
--
-- Module-level locals for frequently accessed globals.
-- Avoids repeated table lookups on every statusline refresh.

---@type fun(formatstring: string, ...: any): string
local fmt = string.format

--- Cached icon category references for repeated use.
---@type table<string, string>
local pw = icons.powerline or {}
---@type table<string, string>
local gi = icons.git or {}
---@type table<string, string>
local dg = icons.diagnostics or {}
---@type table<string, string>
local ui = icons.ui or {}
---@type table<string, string>
local mi = icons.misc or {}
---@type table<string, string>
local app = icons.app or {}

-- HELPERS

--- Safely access an icon from a table with fallback.
---
--- Provides nil-safe icon access: if the table is nil, the key is missing,
--- or the value is nil, returns the fallback string instead of erroring.
---
--- ```lua
--- ic(icons.git, "Branch", "")       -- → "" or fallback ""
--- ic(nil, "anything", "?")           -- → "?"
--- ```
---
---@param tbl table|nil Icon category table (e.g. `icons.git`)
---@param key string Icon key name (e.g. `"Branch"`)
---@param fallback? string Fallback string if key is missing (default: `""`)
---@return string icon The resolved icon or fallback
---@nodiscard
local function ic(tbl, key, fallback)
	if type(tbl) == "table" and tbl[key] ~= nil then return tbl[key] end
	return fallback or ""
end

--- Wrap a component function in pcall for error resilience.
---
--- Returns a new function that calls `fn` inside pcall and returns
--- the result if successful, or `fallback` if it throws. Every lualine
--- component should go through this wrapper to prevent a single broken
--- component from hiding the entire statusline.
---
--- ```lua
--- local my_comp = safe(function() return "hello" end)
--- my_comp()  -- → "hello"
---
--- local broken = safe(function() error("boom") end, "fallback")
--- broken()   -- → "fallback"
--- ```
---
---@param fn fun(): string Component function returning a display string
---@param fallback? string Fallback string on error (default: `""`)
---@return fun(): string wrapped Safe component function that never throws
---@nodiscard
local function safe(fn, fallback)
	return function()
		local ok, result = pcall(fn)
		if ok and type(result) == "string" then return result end
		return fallback or ""
	end
end

--- Wrap a condition function in pcall for error resilience.
---
--- Returns a new function that calls `fn` inside pcall and returns
--- `true` only if `fn` succeeds and returns `true`. Any error or
--- non-boolean return value results in `false` (component hidden).
---
--- ```lua
--- local cond = safe_cond(function() return true end)
--- cond()  -- → true
---
--- local broken = safe_cond(function() error("boom") end)
--- broken()  -- → false (component hidden, no crash)
--- ```
---
---@param fn fun(): boolean Condition function returning visibility flag
---@return fun(): boolean wrapped Safe condition function that never throws
---@nodiscard
local function safe_cond(fn)
	return function()
		local ok, result = pcall(fn)
		return ok and result == true
	end
end

--- Safely read a setting value from core.settings with fallback.
---
--- Wraps `settings:get()` in pcall to handle cases where core.settings
--- failed to load or the key doesn't exist. Returns `default` on any error.
---
--- ```lua
--- setting("ui.global_statusline", true)   -- → true (or saved value)
--- setting("nonexistent.key", 42)          -- → 42
--- ```
---
---@param key string Settings key path (e.g. `"ui.global_statusline"`)
---@param default any Fallback value if setting is unavailable
---@return any value The setting value or default
---@nodiscard
local function setting(key, default)
	if not settings_ok then return default end
	local ok, val = pcall(settings.get, settings, key, default)
	return ok and val or default
end

--- Extract foreground hex color from a highlight group.
---
--- Uses `nvim_get_hl()` with `link = false` to resolve through linked groups.
--- Returns nil if the group doesn't exist or has no fg color set.
---
--- ```lua
--- hl_fg("Function")      -- → "#89b4fa" (Catppuccin blue)
--- hl_fg("NonExistent")   -- → nil
--- ```
---
---@param name string Highlight group name (e.g. `"Function"`, `"@keyword"`)
---@return string|nil hex Hex color string (e.g. `"#89b4fa"`) or nil
---@nodiscard
local function hl_fg(name)
	local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
	if ok and hl.fg then return fmt("#%06x", hl.fg) end
end

--- Extract background hex color from a highlight group.
---
--- Uses `nvim_get_hl()` with `link = false` to resolve through linked groups.
--- Returns nil if the group doesn't exist or has no bg color set.
---
--- ```lua
--- hl_bg("Normal")        -- → "#1e1e2e" (Catppuccin base)
--- hl_bg("NonExistent")   -- → nil
--- ```
---
---@param name string Highlight group name (e.g. `"Normal"`, `"StatusLine"`)
---@return string|nil hex Hex color string (e.g. `"#1e1e2e"`) or nil
---@nodiscard
local function hl_bg(name)
	local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
	if ok and hl.bg then return fmt("#%06x", hl.bg) end
end

--- Get the OS icon from core.platform singleton.
---
--- Returns the platform-specific Nerd Font icon (e.g. 🐧 for Linux,
---  for macOS). Falls back to empty string if platform module is
--- unavailable or the method throws.
---
---@return string os_icon Platform Nerd Font icon or `""`
---@nodiscard
local function get_os_icon()
	if platform_ok and platform and platform.get_os_icon then
		local ok, r = pcall(platform.get_os_icon, platform)
		if ok and r then return r end
	end
	return ""
end

-- SEPARATORS & LAYOUT CONSTANTS
--
-- Pre-resolved separator characters and reusable layout shorthands.
-- Used throughout the lualine configuration to ensure consistent
-- visual language and reduce table allocation per-component.

--- Pre-resolved powerline separator characters from icons.powerline.
---@class LualineSeparators
---@field round_l string Round left separator `""`
---@field round_r string Round right separator `""`
---@field thin_r string Thin right divider `"│"`
---@field round_thin_l string Round thin left `""`
---@field round_thin_r string Round thin right `""`
local sep = {
	round_l = ic(pw, "Round_left", ""),
	round_r = ic(pw, "Round_right", ""),
	thin_r = ic(pw, "Thin_right", "│"),
	round_thin_l = ic(pw, "Round_thin_left", ""),
	round_thin_r = ic(pw, "Round_thin_right", ""),
}

--- Empty separator — disables separator between components.
---@type string
local SEP_NONE = ""

--- Thin vertical divider separator table for lualine components.
---@type table<string, string>
local SEP_THIN = { right = sep.thin_r }

--- Round powerline separator table for section transitions.
---@type table<string, string>
local SEP_ROUND = { right = sep.round_r }

--- Standard padding: 1 space on both sides.
---@type table<string, integer>
local PAD_STD = { left = 1, right = 1 }

--- Left-only padding: 1 space left, 0 right (compact layout).
---@type table<string, integer>
local PAD_L = { left = 1, right = 0 }

-- COMPONENT FACTORY
--
-- Reduces boilerplate for custom function components.
-- Every function goes through safe(), every condition through safe_cond().

---@class CompOpts
---@field color? table Lualine color table (e.g. `{ fg = "#89b4fa" }`)
---@field cond? fun(): boolean Condition function for component visibility
---@field sep? string|table Separator override (default: `SEP_NONE`)
---@field pad? table Padding override (e.g. `{ left = 1, right = 0 }`)
---
--- Create a lualine component table from a function and options.
---
--- Wraps the function in `safe()` and the condition in `safe_cond()`
--- automatically, reducing boilerplate from 6 lines to 1 per component.
---
--- ```lua
--- -- Without factory (verbose):
--- { safe(my_func), color = C.lsp, cond = safe_cond(cond.has_lsp), separator = "", padding = nil }
---
--- -- With factory (compact):
--- comp(my_func, { color = C.lsp, cond = cond.has_lsp })
--- ```
---@param fn fun(): string Component function returning a display string
---@param opts? CompOpts Component options
---@return table component Lualine-compatible component definition table
---@nodiscard
local function comp(fn, opts)
	opts = opts or {}
	return {
		safe(fn),
		color = opts.color,
		cond = opts.cond and safe_cond(opts.cond) or nil,
		separator = opts.sep ~= nil and opts.sep or SEP_NONE,
		padding = opts.pad,
	}
end

-- CACHE
--
-- Performance cache for expensive operations. Prevents repeated
-- system calls, hostname lookups, and version checks on every
-- statusline refresh (every 1000ms).
--
-- Cache lifetime:
--   • env_string:       session lifetime (environment doesn't change)
--   • runtime_versions: session lifetime per-language (checked once)
--   • hostname:         session lifetime (resolved once)
--   • lazy_updates:     TTL-based (refreshed every LAZY_TTL seconds)

---@class LualineCache
---@field env_string string|nil        Cached environment indicator string
---@field env_built boolean            Whether env_string has been computed
---@field lazy_updates number|nil      Cached count of available lazy.nvim updates
---@field lazy_checked number          Timestamp (seconds) of last lazy update check
---@field hostname string|nil          Cached hostname (first segment before dot)
---@field runtime_versions table<string, string|nil> Cached version strings per runtime key
---@field runtime_checked table<string, boolean>     Whether each runtime has been probed
local cache = {
	env_string = nil,
	env_built = false,
	lazy_updates = nil,
	lazy_checked = 0,
	hostname = nil,
	runtime_versions = {},
	runtime_checked = {},
}

--- Time-to-live for lazy.nvim update cache (in seconds).
--- After this interval, the next statusline refresh will re-check.
---@type integer
local LAZY_TTL = 300

-- LOOKUP TABLES
--
-- Pre-built lookup tables for O(1) filetype checks.
-- Used by conditions and components to avoid string comparisons.

--- Filetypes considered "prose" for word count display.
---@type table<string, boolean>
local PROSE_FILETYPES = {
	markdown = true,
	text = true,
	tex = true,
	latex = true,
	norg = true,
	org = true,
	rst = true,
	typst = true,
}

--- LSP client names to exclude from the LSP component display.
--- These are shown in dedicated components (AI, copilot) instead.
---@type table<string, boolean>
local LSP_IGNORED = { copilot = true, ["null-ls"] = true, ["none-ls"] = true }

-- LANGUAGE RUNTIME — CONTEXTUAL VERSION DISPLAY
--
-- Shows the icon + version of the runtime matching the current
-- buffer's filetype. Uses core.platform as the single source of
-- truth for executable names and availability.
--
-- Architecture:
--   FT_TO_RUNTIME : Neovim filetype → runtime key
--   VERSION_ARGS  : runtime key → { args, pattern } for version extraction
--   Executable    : resolved via platform:get_runtime_executable(key)
--   Availability  : read from platform.runtimes[key] (cached at startup)
--   Icon          : icons.app[Capitalized_key] (single source of truth)
--
-- Adding a new language:
--   1. Ensure runtime exists in platform.lua RUNTIME_EXECUTABLES
--   2. Add filetype → runtime mapping in FT_TO_RUNTIME
--   3. Add version extraction rule in VERSION_ARGS

--- Mapping from Neovim filetype to platform runtime key.
---
--- Keys are `vim.bo.filetype` values. Values are runtime keys matching
--- the `RUNTIME_EXECUTABLES` registry in `core/platform.lua`.
--- Multiple filetypes can map to the same runtime (e.g. JS/TS → `"node"`).
---
--- ```lua
--- FT_TO_RUNTIME["lua"]        -- → "lua"    (uses luajit or lua)
--- FT_TO_RUNTIME["typescript"] -- → "node"   (uses node)
--- FT_TO_RUNTIME["csv"]        -- → nil      (no runtime → component hidden)
--- ```
---
---@type table<string, string>
local FT_TO_RUNTIME = {
	lua = "lua",
	python = "python",
	javascript = "node",
	typescript = "node",
	typescriptreact = "node",
	javascriptreact = "node",
	vue = "node",
	svelte = "node",
	ruby = "ruby",
	go = "go",
	rust = "rust",
	c = "gcc",
	cpp = "gpp",
	php = "php",
	java = "java",
	zig = "zig",
	dart = "dart",
	scala = "scala",
	julia = "julia",
	haskell = "haskell",
	ocaml = "ocaml",
	nix = "nix",
}

--- Version extraction rules per runtime key.
---
--- Each entry defines the CLI arguments to pass to the executable
--- and a Lua pattern to capture the version string from stdout.
--- Keys MUST match `RUNTIME_EXECUTABLES` keys in `core/platform.lua`.
---
--- ```lua
--- VERSION_ARGS["lua"]    -- { args = "-v", pattern = "[Ll]ua[JITjit]*%s+(%S+)" }
--- -- Running: luajit -v 2>&1  →  "LuaJIT 2.1.0-beta3 -- ..."
--- -- Match:  "2.1.0-beta3"
--- ```
---
---@type table<string, { args: string, pattern: string }>
local VERSION_ARGS = {
	lua = { args = "-v", pattern = "[Ll]ua[JITjit]*%s+(%S+)" },
	python = { args = "--version", pattern = "Python%s+(%S+)" },
	node = { args = "-v", pattern = "(v%S+)" },
	ruby = { args = "-v", pattern = "ruby%s+(%S+)" },
	go = { args = "version", pattern = "go(%d[%d%.]+)" },
	rust = { args = "--version", pattern = "rustc%s+(%S+)" },
	gcc = { args = "--version", pattern = "(%d+%.%d+[%.%d]*)" },
	gpp = { args = "--version", pattern = "(%d+%.%d+[%.%d]*)" },
	php = { args = "-v", pattern = "PHP%s+(%S+)" },
	java = { args = "--version", pattern = "(%d+[%.%d]*)" },
	zig = { args = "version", pattern = "(%S+)" },
	dart = { args = "--version", pattern = "Dart%s+SDK%s+version:%s+(%S+)" },
	scala = { args = "-version", pattern = "(%d+[%.%d]*)" },
	julia = { args = "--version", pattern = "(%d+[%.%d]*)" },
	haskell = { args = "--version", pattern = "(%d+[%.%d]*)" },
	ocaml = { args = "--version", pattern = "(%S+)" },
	nix = { args = "--version", pattern = "nix.-(%d+[%.%d]*)" },
}
---@type LualineColors
local C = {
	env = { fg = "#f5c2e7", gui = "bold" },
	session = { fg = "#f2cdcd" },
	venv = { fg = "#a6e3a1" },
	runtime = { fg = "#74c7ec" },
	ai = { fg = "#7dcfff", gui = "bold" },
	lsp = { fg = "#89b4fa" },
	lazy = { fg = "#f9e2af" },
	user = { fg = "#bb9af7" },
	dap = { fg = "#f38ba8", gui = "bold" },
	macro = { fg = "#f38ba8", gui = "bold" },
	search = { fg = "#fab387" },
	indent = { fg = "#9399b2" },
	words = { fg = "#cba6f7" },
	fsize = { fg = "#9399b2" },
	bufnr = { fg = "#6c7086" },
	noice = { fg = "#cdd6f4" },
}

return {
	C = C,
	FT_TO_RUNTIME = FT_TO_RUNTIME,
	LAZY_TTL = LAZY_TTL,
	LSP_IGNORED = LSP_IGNORED,
	PAD_L = PAD_L,
	PAD_STD = PAD_STD,
	PROSE_FILETYPES = PROSE_FILETYPES,
	SEP_NONE = SEP_NONE,
	SEP_ROUND = SEP_ROUND,
	SEP_THIN = SEP_THIN,
	VERSION_ARGS = VERSION_ARGS,
	app = app,
	augroup = augroup,
	cache = cache,
	comp = comp,
	dg = dg,
	fmt = fmt,
	get_os_icon = get_os_icon,
	gi = gi,
	hl_bg = hl_bg,
	hl_fg = hl_fg,
	ic = ic,
	icons_ok = icons_ok,
	mi = mi,
	platform_ok = platform_ok,
	pw = pw,
	safe = safe,
	safe_cond = safe_cond,
	sep = sep,
	setting = setting,
	settings_ok = settings_ok,
	ui = ui,
	settings = settings,
	platform = platform,
	icons = icons,
}
