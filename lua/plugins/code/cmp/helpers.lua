---@file lua/plugins/code/cmp/helpers.lua
---@description Filetype groups, source builders and highlights for blink.cmp.
---@module "plugins.code.cmp.helpers"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings = require("core.settings")
if not settings:is_plugin_enabled("cmp") then return {} end

local icons = require("core.icons")
local api = vim.api

-- PERFORMANCE THRESHOLDS

--- Maximum file size before completion is disabled entirely.
---@type integer
---@private
local MAX_FILE_SIZE = 1024 * 1024 -- 1MB

--- Maximum buffer size for the buffer completion source.
--- Buffers larger than this are excluded from buffer-based completion.
---@type integer
---@private
local MAX_BUFFER_SIZE = 1024 * 1024 -- 1MB

-- AI COMPLETION GUARD
--
-- Resolves the full AI settings chain to determine whether the
-- CodeCompanion completion source should be registered.
-- Chain: ai.enabled → ai.inline.enabled → ai.codecompanion.enabled
--        → ai.inline.source == "codecompanion"

--- Resolve the AI settings chain to determine completion behavior.
---
--- Walks the full settings chain to determine:
--- 1. Whether AI features are active at all (`ai_active`)
--- 2. Whether the CodeCompanion blink source should be registered
---
---@return boolean ai_active `true` if any AI completion is enabled
---@return boolean use_cc_source `true` if the CodeCompanion source should be registered
---@private
local function resolve_ai_settings()
	local ai_master = settings:get("ai.enabled", false)
	if not ai_master then return false, false end

	local inline_enabled = settings:get("ai.inline.enabled", false)
	if not inline_enabled then return false, false end

	local cc_enabled = settings:get("ai.codecompanion.enabled", false)
	local avante_enabled = settings:get("ai.avante.enabled", false)
	if not cc_enabled and not avante_enabled then return false, false end

	local source = settings:get("ai.inline.source", "codecompanion")
	return true, (source == "codecompanion") and cc_enabled
end

local ai_active, use_codecompanion_source = resolve_ai_settings()

-- FILETYPE GROUP SYSTEM
--
-- Single source of truth for which languages belong to which category.
-- Each group gets a tailored source list with appropriate priorities.
-- This ensures ALL 55+ supported languages have optimal completion.
--
-- Adding a new language:
--   1. Add the filetype to the appropriate group below
--   2. Done. Sources are auto-generated from the group.

---@alias FtGroup
---| "programming"  # LSP-dominant, snippets secondary
---| "web"          # LSP + snippets balanced, emoji available
---| "config"       # LSP schema-aware, path important
---| "shell"        # LSP + buffer + path (system commands)
---| "prose"        # Dictionary, emoji, ripgrep enabled
---| "git"          # Conventional commits, emoji, git source
---| "database"     # LSP + buffer, no snippets noise
---| "disabled"     # No completion at all

---@type table<string, string[]>
---@private
local FT_GROUPS = {
	-- ── Systems programming ──────────────────────────────────────────
	-- LSP dominant. Snippets helpful for boilerplate. No emoji.
	systems = { "c", "cpp", "rust", "zig" },

	-- ── JVM languages ────────────────────────────────────────────────
	jvm = { "java", "kotlin", "scala" },

	-- ── Scripting languages ──────────────────────────────────────────
	scripting = {
		"python",
		"ruby",
		"lua",
		"elixir",
		"erlang",
		"perl",
	},

	-- ── Functional languages ─────────────────────────────────────────
	functional = {
		"haskell",
		"ocaml",
		"elm",
		"gleam",
		"clojure",
		"lean",
	},

	-- ── General-purpose ──────────────────────────────────────────────
	general = {
		"go",
		"dart",
		"julia",
		"r",
		"nim",
		"solidity",
		"thrift",
	},

	-- ── Web core ─────────────────────────────────────────────────────
	-- Snippets very valuable (html tags, css properties, JSX).
	-- Emoji available for JSX/TSX string literals.
	web_core = {
		"html",
		"css",
		"scss",
		"less",
		"sass",
		"javascript",
		"javascriptreact",
		"typescript",
		"typescriptreact",
		"javascript.jsx",
		"typescript.tsx",
	},

	-- ── Web frameworks ───────────────────────────────────────────────
	web_framework = {
		"vue",
		"svelte",
		"angular",
		"astro",
		"ember",
		"mdx",
	},

	-- ── Templating engines ───────────────────────────────────────────
	templating = {
		"twig",
		"htmldjango",
		"eruby",
		"gotmpl",
		"handlebars",
		"ejs",
		"jinja",
		"jinja2",
		"blade",
	},

	-- ── Configuration / data formats ─────────────────────────────────
	-- LSP provides schema-aware completion (jsonls, yamlls, taplo).
	-- Path completion very important (file references in config).
	config = {
		"json",
		"jsonc",
		"json5",
		"yaml",
		"yaml.ansible",
		"yaml.docker-compose",
		"toml",
		"xml",
		"ini",
		"conf",
		"dotenv",
		"editorconfig",
		"properties",
	},

	-- ── Infrastructure as Code ───────────────────────────────────────
	-- Similar to config but with snippets for resource blocks.
	iac = {
		"terraform",
		"hcl",
		"dockerfile",
		"helm",
		"ansible",
		"nix",
	},

	-- ── Shell / CLI ──────────────────────────────────────────────────
	-- Buffer source important (captures command names from context).
	-- Path completion critical (file paths everywhere).
	shell = {
		"sh",
		"bash",
		"zsh",
		"fish",
		"nushell",
		"powershell",
		"ps1",
		"csh",
		"tcsh",
	},

	-- ── Prose / documentation ────────────────────────────────────────
	-- Dictionary, emoji, ripgrep all enabled.
	-- Snippets for markdown syntax, LaTeX commands.
	prose = {
		"markdown",
		"markdown.mdx",
		"text",
		"rst",
		"asciidoc",
		"org",
		"norg",
		"tex",
		"latex",
		"plaintex",
		"quarto",
		"rmd",
		"typst",
	},

	-- ── Git ──────────────────────────────────────────────────────────
	-- Conventional commit keywords, co-author completion.
	-- Emoji for gitmoji workflow.
	git = {
		"gitcommit",
		"gitrebase",
		"git_rebase",
		"NeogitCommitMessage",
		"octo",
	},

	-- ── Database ─────────────────────────────────────────────────────
	-- LSP (sqlls, sqls) provides table/column completion.
	-- Buffer captures table names from context.
	database = {
		"sql",
		"mysql",
		"pgsql",
		"plsql",
		"sqlite",
	},

	-- ── Package manifests ────────────────────────────────────────────
	-- Special handling: crates.nvim, package.json aware.
	package_manifest = {
		"cargo.toml",
		"requirements",
	},

	-- ── Disabled ─────────────────────────────────────────────────────
	-- Buffers where completion must NEVER appear.
	disabled = {
		-- Plugin UIs
		"TelescopePrompt",
		"minifiles",
		"oil",
		"neo-tree",
		"neo-tree-popup",
		"NvimTree",
		"lazy",
		"mason",
		"lspinfo",
		"null-ls-info",
		"aerial",

		-- Snacks
		"snacks_dashboard",
		"snacks_notif",
		"snacks_terminal",
		"snacks_win",

		-- Help / docs
		"help",
		"man",
		"qf",
		"checkhealth",
		"tsplayground",

		-- Dashboard / start screens
		"alpha",
		"dashboard",
		"starter",
		"ministarter",

		-- DAP
		"dap-repl",
		"dapui_watches",
		"dapui_stacks",
		"dapui_breakpoints",
		"dapui_scopes",
		"dapui_console",

		-- Trouble / diagnostics
		"trouble",
		"Trouble",

		-- Diff / merge
		"DiffviewFiles",
		"DiffviewFileHistory",
		"NeogitStatus",
		"NeogitLogView",
		"NeogitPopup",
		"NeogitConsole",

		-- Terminal
		"terminal",
		"toggleterm",
		"FTerm",

		-- Misc
		"notify",
		"noice",
		"WhichKey",
		"Outline",
		"undotree",
		"spectre_panel",
	},
}

-- SOURCE LISTS PER GROUP
--
-- Each group gets a curated list of sources. The order matters for
-- fallback behavior but NOT for scoring (that's score_offset's job).
-- AI source is injected at position 2 where applicable.

---@type table<string, string[]>
---@private
local GROUP_SOURCES = {
	-- Programming: LSP is king, snippets for boilerplate, no fluff
	systems = { "lsp", "path", "snippets", "buffer" },
	jvm = { "lsp", "path", "snippets", "buffer" },
	scripting = { "lsp", "path", "snippets", "buffer" },
	functional = { "lsp", "path", "snippets", "buffer" },
	general = { "lsp", "path", "snippets", "buffer" },

	-- Web: snippets very valuable, emoji for JSX string literals
	web_core = { "lsp", "path", "snippets", "buffer", "emoji" },
	web_framework = { "lsp", "path", "snippets", "buffer", "emoji" },
	templating = { "lsp", "path", "snippets", "buffer" },

	-- Config: LSP schemas, path references, no snippets noise
	config = { "lsp", "path", "buffer" },

	-- IaC: snippets for resource blocks, path for file references
	iac = { "lsp", "path", "snippets", "buffer" },

	-- Shell: buffer captures commands, path is everywhere
	shell = { "lsp", "path", "buffer", "snippets" },

	-- Prose: full suite — dictionary, emoji, ripgrep
	prose = { "lsp", "path", "snippets", "buffer", "emoji", "dictionary", "ripgrep" },

	-- Git: emoji for gitmoji, git source for conventional commits
	git = { "buffer", "path", "emoji", "git" },

	-- Database: LSP for schemas, buffer for table names
	database = { "lsp", "buffer", "path", "snippets" },

	-- Package manifests: LSP + buffer + path
	package_manifest = { "lsp", "buffer", "path" },

	-- Disabled: nothing
	disabled = {},
}

--- Lua gets special treatment (lazydev source for Neovim API completion).
---@type string[]
---@private
local LUA_SOURCES = { "lsp", "path", "snippets", "buffer", "lazydev" }

-- AI SOURCE INJECTION
--
-- When AI is active, inject the codecompanion source at position 2
-- in each applicable group (after LSP, before snippets).
-- Not injected in: disabled, git, config, database, package_manifest.

--- Groups where AI source should NOT be injected.
---@type table<string, boolean>
---@private
local AI_EXCLUDED_GROUPS = {
	disabled = true,
	git = true,
	config = true,
	database = true,
	package_manifest = true,
}

if use_codecompanion_source then
	for group_name, sources in pairs(GROUP_SOURCES) do
		if not AI_EXCLUDED_GROUPS[group_name] and #sources > 0 then table.insert(sources, 2, "codecompanion") end
	end
	table.insert(LUA_SOURCES, 2, "codecompanion")
end

-- PER-FILETYPE BUILDER
--
-- Generates the blink.cmp per_filetype table from the group system.
-- This ensures EVERY supported filetype has an explicit source list.

--- Build the per-filetype source mapping from FT_GROUPS and GROUP_SOURCES.
---
--- Iterates all groups and assigns a deep-copied source list to each
--- filetype. Lua gets a special override with the lazydev source.
---
---@return table<string, string[]> per_filetype Map of filetype → source list
---@private
local function build_per_filetype()
	local ft = {}

	for group_name, filetypes in pairs(FT_GROUPS) do
		local sources = GROUP_SOURCES[group_name]
		if sources then
			for _, filetype in ipairs(filetypes) do
				ft[filetype] = vim.deepcopy(sources)
			end
		end
	end

	-- Override Lua with lazydev-aware sources
	ft.lua = vim.deepcopy(LUA_SOURCES)

	return ft
end

-- DEFAULT SOURCES
--
-- For filetypes NOT in any group. Covers edge cases and
-- newly-added languages automatically.

--- Build the default source list for unmapped filetypes.
---
---@return string[] sources Default source list with optional AI injection
---@private
local function build_default_sources()
	local sources = { "lsp", "path", "snippets", "buffer", "lazydev", "emoji" }
	if use_codecompanion_source then table.insert(sources, 2, "codecompanion") end
	return sources
end

-- COMPLETION ENABLED GUARD
--
-- Top-level enabled function for blink.cmp. Disables completion
-- entirely in:
--   1. Large files (>1MB) — prevents slowdowns
--   2. Prompt/terminal buffers — not applicable

local uv = vim.uv or vim.loop

--- Determine whether completion should be active for the current buffer.
---
--- Returns `false` for:
--- - Prompt and terminal buffers (`buftype == "prompt"` or `"terminal"`)
--- - Files larger than `MAX_FILE_SIZE` (1MB)
---
--- This function is called by blink.cmp on every completion trigger,
--- so it must be fast (two cheap checks, one optional stat call).
---
---@return boolean enabled `true` if completion should be active
---@private
local function is_completion_enabled()
	local bufnr = api.nvim_get_current_buf()

	-- Check buftype — disable in special buffers
	local buftype = vim.bo[bufnr].buftype
	if buftype == "prompt" or buftype == "terminal" then return false end

	-- Check file size — disable in large files
	local fname = api.nvim_buf_get_name(bufnr)
	if fname ~= "" then
		local stat = uv.fs_stat(fname)
		if stat and stat.size > MAX_FILE_SIZE then return false end
	end

	return true
end

-- HIGHLIGHT MANAGEMENT
--
-- Table-driven highlight system with cached color extraction.
-- Each highlight group color is resolved once per colorscheme change
-- and cached in a local table. The ColorScheme autocmd re-applies
-- all highlights when the theme changes.

--- Extract the foreground color of a highlight group (cached).
---
---@param name string Highlight group name
---@param cache table<string, string|false> Color cache (mutated)
---@return string|nil hex Hex color string (e.g. `"#7aa2f7"`), or `nil`
---@private
local function fg_of(name, cache)
	if cache[name] ~= nil then return cache[name] or nil end
	local ok, group = pcall(api.nvim_get_hl, 0, { name = name, link = false })
	if ok and group.fg then
		local hex = string.format("#%06x", group.fg)
		cache[name] = hex
		return hex
	end
	cache[name] = false
	return nil
end

--- Extract the background color of a highlight group (cached).
---
---@param name string Highlight group name
---@param cache table<string, string|false> Color cache (mutated)
---@return string|nil hex Hex color string, or `nil`
---@private
local function bg_of(name, cache)
	local key = name .. ":bg"
	if cache[key] ~= nil then return cache[key] or nil end
	local ok, group = pcall(api.nvim_get_hl, 0, { name = name, link = false })
	if ok and group.bg then
		local hex = string.format("#%06x", group.bg)
		cache[key] = hex
		return hex
	end
	cache[key] = false
	return nil
end

--- Apply all blink.cmp highlight groups.
---
--- Uses a table-driven approach: static highlights are defined in a
--- single table and applied in one loop, then kind-specific highlights
--- are generated from a kind→color mapping table.
---
--- Colors are extracted from the current colorscheme with fallbacks
--- to Tokyo Night defaults. A fresh cache is created on each call
--- (called once at setup + once per ColorScheme change).
---@private
local function apply_highlights()
	local hl = api.nvim_set_hl
	local c = {}

	-- ── Base palette ─────────────────────────────────────────────────
	local float_bg = bg_of("NormalFloat", c) or bg_of("Normal", c) or "#1a1b26"
	local float_fg = fg_of("NormalFloat", c) or fg_of("Normal", c) or "#c0caf5"
	local border_fg = fg_of("FloatBorder", c) or "#29a4bd"
	local comment_fg = fg_of("Comment", c) or "#565f89"
	local match_fg = fg_of("Special", c) or "#7dcfff"
	local deprecated_fg = fg_of("NonText", c) or "#3b4261"
	local cursor_bg = bg_of("CursorLine", c) or "#292e42"
	local selection_bg = bg_of("Visual", c) or "#364a82"

	-- ── Derived palette ──────────────────────────────────────────────
	local type_fg = fg_of("Type", c) or "#2ac3de"
	local func_fg = fg_of("Function", c) or "#7aa2f7"
	local var_fg = fg_of("@variable", c) or fg_of("Identifier", c) or "#c0caf5"
	local const_fg = fg_of("Constant", c) or "#ff9e64"
	local kw_fg = fg_of("Keyword", c) or "#bb9af7"
	local str_fg = fg_of("String", c) or "#9ece6a"
	local mod_fg = fg_of("Include", c) or fg_of("@module", c) or "#7dcfff"
	local snip_fg = fg_of("Special", c) or "#7dcfff"
	local dir_fg = fg_of("Directory", c) or "#7aa2f7"
	local ai_fg = str_fg
	local warn_fg = fg_of("DiagnosticWarn", c) or "#e0af68"

	-- ── Static highlights ────────────────────────────────────────────
	local static = {
		-- Menu
		BlinkCmpMenu = { fg = float_fg, bg = float_bg },
		BlinkCmpMenuBorder = { fg = border_fg, bg = float_bg },
		BlinkCmpMenuSelection = { bg = selection_bg, bold = true },
		BlinkCmpScrollBarThumb = { bg = deprecated_fg },
		BlinkCmpScrollBarGutter = { bg = float_bg },

		-- Labels
		BlinkCmpLabel = { fg = float_fg },
		BlinkCmpLabelMatch = { fg = match_fg, bold = true },
		BlinkCmpLabelDeprecated = { fg = deprecated_fg, strikethrough = true },
		BlinkCmpLabelDescription = { fg = comment_fg },
		BlinkCmpLabelDetail = { fg = comment_fg, italic = true },

		-- Documentation
		BlinkCmpDoc = { fg = float_fg, bg = float_bg },
		BlinkCmpDocBorder = { fg = border_fg, bg = float_bg },
		BlinkCmpDocSeparator = { fg = comment_fg, bg = float_bg },
		BlinkCmpDocCursorLine = { bg = cursor_bg },

		-- Signature help
		BlinkCmpSignatureHelp = { fg = float_fg, bg = float_bg },
		BlinkCmpSignatureHelpBorder = { fg = border_fg, bg = float_bg },
		BlinkCmpSignatureHelpActiveParameter = { fg = warn_fg, bold = true, underline = true },

		-- Ghost text
		BlinkCmpGhostText = { fg = deprecated_fg, italic = true },

		-- Source labels
		BlinkCmpSource = { fg = comment_fg, italic = true },
		BlinkCmpSourceLsp = { fg = func_fg, italic = true },
		BlinkCmpSourcePath = { fg = dir_fg, italic = true },
		BlinkCmpSourceSnippets = { fg = snip_fg, italic = true },
		BlinkCmpSourceBuffer = { fg = comment_fg, italic = true },
		BlinkCmpSourceEmoji = { fg = warn_fg, italic = true },
		BlinkCmpSourceDict = { fg = str_fg, italic = true },
		BlinkCmpSourceRipgrep = { fg = const_fg, italic = true },
		BlinkCmpSourceCmdline = { fg = fg_of("Statement", c) or "#9d7cd8", italic = true },
		BlinkCmpSourceLazydev = { fg = kw_fg, italic = true },
		BlinkCmpSourceGit = { fg = fg_of("diffAdded", c) or str_fg, italic = true },
		BlinkCmpSourceAI = { fg = ai_fg, italic = true },
		BlinkCmpSourceCodeCompanion = { fg = ai_fg, italic = true },
	}

	for name, def in pairs(static) do
		hl(0, name, def)
	end

	-- ── Kind highlights (table-driven) ───────────────────────────────
	local kinds = {
		Class = type_fg,
		Struct = type_fg,
		Interface = type_fg,
		Enum = type_fg,
		EnumMember = type_fg,
		TypeParameter = type_fg,
		Array = type_fg,
		Object = type_fg,

		Function = func_fg,
		Method = func_fg,
		Constructor = func_fg,
		StaticMethod = func_fg,

		Variable = var_fg,
		Field = var_fg,
		Property = var_fg,

		Constant = const_fg,
		Value = const_fg,
		Unit = const_fg,
		Number = const_fg,
		Boolean = const_fg,
		Null = const_fg,

		Keyword = kw_fg,
		Operator = kw_fg,
		Event = kw_fg,
		String = str_fg,
		Color = str_fg,

		Module = mod_fg,
		Namespace = mod_fg,
		Package = mod_fg,
		Snippet = snip_fg,

		Text = float_fg,
		Reference = fg_of("@markup.link", c) or "#7dcfff",
		Key = fg_of("@field", c) or var_fg,
		File = dir_fg,
		Folder = dir_fg,

		Copilot = ai_fg,
		Supermaven = ai_fg,
		TabNine = ai_fg,
		Codeium = ai_fg,
		CodeCompanion = ai_fg,
	}

	for kind, fg in pairs(kinds) do
		hl(0, "BlinkCmpKind" .. kind, { fg = fg })
	end
end

-- SOURCE DISPLAY MAP
--
-- Maps source IDs to display metadata (label, icon, highlight group)
-- used by the completion menu's source_icon column.

---@type table<string, { label: string, icon: string, hl: string }>
---@private
local source_display = {
	lsp = { label = "LSP", icon = icons.misc.Lsp, hl = "BlinkCmpSourceLsp" },
	path = { label = "Path", icon = icons.ui.Folder, hl = "BlinkCmpSourcePath" },
	snippets = { label = "Snip", icon = icons.kinds.Snippet, hl = "BlinkCmpSourceSnippets" },
	buffer = { label = "Buf", icon = icons.ui.File, hl = "BlinkCmpSourceBuffer" },
	cmdline = { label = "Cmd", icon = icons.ui.Terminal, hl = "BlinkCmpSourceCmdline" },
	emoji = { label = "Emoji", icon = "󰞅", hl = "BlinkCmpSourceEmoji" },
	dictionary = { label = "Dict", icon = "󰗚", hl = "BlinkCmpSourceDict" },
	ripgrep = { label = "Rg", icon = icons.ui.Search, hl = "BlinkCmpSourceRipgrep" },
	git = { label = "Git", icon = icons.git.Git, hl = "BlinkCmpSourceGit" },
	copilot = { label = "AI", icon = icons.kinds.Copilot, hl = "BlinkCmpSourceAI" },
	supermaven = { label = "AI", icon = icons.kinds.Supermaven, hl = "BlinkCmpSourceAI" },
	lazydev = { label = "Dev", icon = icons.misc.Neovim, hl = "BlinkCmpSourceLazydev" },
	codecompanion = { label = "AI", icon = icons.misc.AI or "󰧑", hl = "BlinkCmpSourceCodeCompanion" },
}

-- AI EXCLUDED FILETYPES
--
-- Hash map of filetypes where the AI source should not activate,
-- even if the provider is registered. Built from FT_GROUPS.disabled.

---@type table<string, boolean>
---@private
local ai_excluded_ft = {}
for _, ft in ipairs(FT_GROUPS.disabled) do
	ai_excluded_ft[ft] = true
end
ai_excluded_ft[""] = true

return {
	MAX_BUFFER_SIZE = MAX_BUFFER_SIZE,
	ai_active = ai_active,
	ai_excluded_ft = ai_excluded_ft,
	api = api,
	apply_highlights = apply_highlights,
	build_default_sources = build_default_sources,
	build_per_filetype = build_per_filetype,
	icons = icons,
	is_completion_enabled = is_completion_enabled,
	source_display = source_display,
	use_codecompanion_source = use_codecompanion_source,
}
