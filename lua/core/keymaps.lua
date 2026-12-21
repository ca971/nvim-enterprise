---@file lua/core/keymaps.lua
---@description Keymaps — centralized keymap registry with conflict detection, which-key groups, and language-specific bindings
---@module "core.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.icons Icons referenced for keymap descriptions and which-key groups
---@see core.options Options sets leader keys before keymaps load
---@see core.bootstrap Bootstrap calls Keymaps.setup() during startup
---@see plugins.editor.which-key Which-key displays group definitions from M.groups
---@see plugins.editor.telescope Telescope keymaps registered here (find, search, git)
---@see plugins.editor.flash Flash keymaps registered here (jump, treesitter)
---@see plugins.editor.trouble Trouble keymaps registered here (diagnostics, todo)
---@see plugins.ui.bufferline BufferLine keymaps registered here (cycle, close, pin)
---@see plugins.ui.noice Noice keymaps registered here (dismiss, history, scroll)
---@see plugins.code.lsp LSP attach keymaps registered via M.on_lsp_attach()
---@see langs All langs/*.lua modules register via M.lang_map() and M.lang_group()
---
-- TYPE DEFINITIONS

--- Entry stored in the internal conflict-detection registry.
---@class core.keymaps.RegistryEntry
---@field desc string Human-readable description of the mapping
---@field source string Module or plugin name that registered this keymap
---@field mode string Single-character vim mode (e.g. `"n"`, `"v"`, `"i"`)

--- A deferred language-specific keymap to be applied on FileType.
---@class core.keymaps.LangKeymap
---@field mode string|string[] Vim mode(s) for the mapping
---@field lhs string Left-hand side key sequence (e.g. `"<leader>lr"`)
---@field rhs string|function Right-hand side action
---@field opts vim.keymap.set.Opts Options passed to `vim.keymap.set()`

--- Label and icon for a filetype-specific `<leader>l` which-key group.
---@class core.keymaps.LangGroup
---@field label string Display name shown in which-key (e.g. `"Python"`)
---@field icon string Nerd Font icon glyph (e.g. `""`)

--- Icon spec for which-key v3 group definitions.
---@class core.keymaps.WhichKeyIcon
---@field icon string Nerd Font glyph
---@field color "azure"|"blue"|"cyan"|"green"|"grey"|"orange"|"purple"|"red"|"yellow"

--- A single which-key v3 group spec entry.
---@class core.keymaps.WhichKeyGroup
---@field [1] string Key sequence (e.g. `"<leader>f"`)
---@field group string Display name for the group
---@field icon core.keymaps.WhichKeyIcon Icon with color
---@field buffer? integer Optional buffer number for buffer-local groups

-- MODULE DEFINITION

--- The keymap system module.
---
--- Provides centralized keymap registration with conflict detection,
--- which-key group definitions, language-specific buffer-local keymaps,
--- LSP attach keymaps, and audit/health-check tooling.
---
---@class core.keymaps
---@field groups core.keymaps.WhichKeyGroup[] Which-key v3 group specs (single source of truth)
---@field _registry table<string, core.keymaps.RegistryEntry> Internal conflict-detection registry (key = `"mode|lhs"`)
---@field _lang_maps table<string, core.keymaps.LangKeymap[]> Per-filetype deferred buffer-local keymaps
---@field _lang_groups table<string, core.keymaps.LangGroup> Per-filetype which-key label overrides for `<leader>l`
---@field _initialized boolean Guard flag to ensure `setup()` runs only once
---@field map fun(mode: string|string[], lhs: string, rhs: string|function, opts?: vim.keymap.set.Opts, source?: string)
---@field _navigate_window fun(dir: string, tmux_flag: string)
---@field _apply_window_navigation fun()
---@field lang_group fun(filetype: string, label: string, icon: string)
---@field lang_map fun(lang: string|string[], mode: string|string[], lhs: string, rhs: string|function, opts?: vim.keymap.set.Opts)
---@field _apply_lang_maps fun(bufnr: integer, filetype: string)
---@field on_lsp_attach fun(bufnr: integer, client?: vim.lsp.Client)
---@field _register_general fun()
---@field _register_plugin_keymaps fun()
---@field setup fun()
---@field audit fun()
---@field check_health fun()
---@field get_lang_groups fun(): table<string, core.keymaps.LangGroup>

local icons = require("core.icons")

---@type core.keymaps
local M = {}

-- WHICH-KEY GROUP DEFINITIONS
--
-- Single source of truth for every <leader> prefix group.
-- Each entry defines a key prefix with a display name and colored
-- icon. Registered with which-key via wk.add() during setup().
--
-- Color assignments follow a semantic strategy documented in the
-- architecture header above.

--- Which-key v3 group specifications.
---
--- Each entry defines a key prefix group with a display name and colored icon.
--- Registered with which-key during `setup()` via `wk.add()`.
---
---@type core.keymaps.WhichKeyGroup[]
M.groups = {
	-- ── Top-level leader groups ──────────────────────────────────────
	{ "<leader><Tab>", group = "Tabs", icon = { icon = icons.ui.Tab, color = "purple" } },
	{ "<leader>b", group = "Buffer", icon = { icon = icons.ui.Tab, color = "blue" } },
	{ "<leader>c", group = "Code", icon = { icon = icons.ui.Code, color = "orange" } },
	{ "<leader>d", group = "Debug", icon = { icon = icons.ui.Bug, color = "red" } },
	{ "<leader>e", group = "Explorer", icon = { icon = icons.tree.Explorer, color = "green" } },
	{ "<leader>f", group = "Find", icon = { icon = icons.documents.FileFind, color = "cyan" } },
	{ "<leader>g", group = "Git", icon = { icon = icons.git.Logo, color = "orange" } },
	{ "<leader>l", group = "Lang", icon = { icon = icons.misc.Lsp, color = "purple" } },
	{ "<leader>n", group = "Notifications", icon = { icon = icons.misc.Bell, color = "yellow" } },
	{ "<leader>q", group = "Session", icon = { icon = icons.ui.BookMark, color = "azure" } },
	{ "<leader>s", group = "Search", icon = { icon = icons.ui.Telescope, color = "green" } },
	{ "<leader>t", group = "Terminal", icon = { icon = icons.ui.Terminal, color = "cyan" } },
	{ "<leader>u", group = "UI / Toggle", icon = { icon = icons.ui.Gear, color = "purple" } },
	{ "<leader>w", group = "Windows", icon = { icon = icons.ui.Window, color = "blue" } },
	{ "<leader>x", group = "Diagnostics", icon = { icon = icons.diagnostics.Warn, color = "red" } },

	-- ── Sub-groups ───────────────────────────────────────────────────
	{ "<leader>dp", group = "Profiler", icon = { icon = icons.ui.History, color = "red" } },
	{ "<leader>gh", group = "Hunks", icon = { icon = icons.git.Diff, color = "orange" } },
	{ "<leader>sn", group = "Noice", icon = { icon = icons.ui.Fire, color = "orange" } },

	-- ── Bracket navigation groups ────────────────────────────────────
	{ "[", group = "Prev", icon = { icon = icons.ui.BoldArrowLeft, color = "cyan" } },
	{ "]", group = "Next", icon = { icon = icons.ui.BoldArrowRight, color = "cyan" } },

	-- ── g-prefix groups ──────────────────────────────────────────────
	{ "g", group = "Goto / Operators", icon = { icon = icons.kinds.Function, color = "blue" } },
	{ "gs", group = "Surround", icon = { icon = icons.type.Array, color = "yellow" } },
	{ "gr", group = "LSP", icon = { icon = icons.kinds.Interface, color = "blue" } },

	-- ── z-prefix ─────────────────────────────────────────────────────
	{ "z", group = "Folds / Spelling", icon = { icon = icons.ui.WordWrap, color = "grey" } },
}

-- INTERNAL STATE
--
-- Registry for conflict detection, per-filetype keymap storage,
-- per-filetype which-key label overrides, and initialization guard.

--- Internal registry mapping `"mode|lhs"` to entry metadata.
--- Used for conflict detection when registering global keymaps.
---@type table<string, core.keymaps.RegistryEntry>
M._registry = {}

--- Per-filetype buffer-local keymaps, applied via FileType autocmd.
--- Keys are filetype strings, values are lists of deferred keymap specs.
---@type table<string, core.keymaps.LangKeymap[]>
M._lang_maps = {}

--- Per-filetype which-key label overrides for the `<leader>l` group.
--- When a buffer of a registered filetype opens, the generic "Lang" label
--- is replaced with a language-specific label and icon.
---@type table<string, core.keymaps.LangGroup>
M._lang_groups = {}

--- Guard flag ensuring `setup()` only executes once.
---@type boolean
M._initialized = false

-- PRIVATE HELPERS
--
-- Normalization and utility functions for the keymap registry.
-- These handle mode expansion, leader-key normalization, registry
-- key construction, and automatic source detection from the call stack.

--- Normalize a mode argument into a flat list of single-character mode strings.
---
--- Accepts all forms used by `vim.keymap.set()`:
--- - A single character: `"n"` → `{"n"}`
--- - A multi-char string: `"nvi"` → `{"n", "v", "i"}`
--- - A table: `{"n", "v"}` → `{"n", "v"}` (returned as-is)
---
---@param mode string|string[] Mode specification
---@return string[] modes List of single-character mode strings
---@private
local function normalize_modes(mode)
	if type(mode) == "table" then return mode end
	local modes = {}
	for i = 1, #mode do
		modes[#modes + 1] = mode:sub(i, i)
	end
	return modes
end

--- Normalize the left-hand side key sequence for consistent registry lookups.
---
--- Handles case-insensitive `<Leader>` / `<leader>` / `<LEADER>` variants
--- by converting them all to lowercase `<leader>`. Ensures that bindings
--- registered with different casing do not create false conflicts.
---
---@param lhs string Raw key sequence (e.g. `"<Leader>ff"`, `"<leader>gg"`)
---@return string normalized Normalized key sequence (e.g. `"<leader>ff"`)
---@private
local function normalize_lhs(lhs)
	local normalized, _ = lhs:gsub("<[Ll][Ee][Aa][Dd][Ee][Rr]>", "<leader>")
	return normalized
end

--- Build a unique registry key from a single mode character and normalized lhs.
---
--- The separator `|` is used because it cannot appear in either a mode
--- character or a key sequence, ensuring uniqueness.
---
---@param m string Single mode character (e.g. `"n"`)
---@param lhs string Normalized key sequence (e.g. `"<leader>ff"`)
---@return string key Registry key (e.g. `"n|<leader>ff"`)
---@private
local function make_reg_key(m, lhs)
	return m .. "|" .. lhs
end

--- Auto-detect the calling module name from the Lua call stack.
---
--- Inspects `debug.getinfo(3)` (caller's caller) to extract the filename
--- without the `.lua` extension. Used as the default `source` parameter
--- in `M.map()` when none is explicitly provided.
---
---@return string source Module filename without extension, or `"unknown"`
---@private
local function detect_source()
	local info = debug.getinfo(3, "S")
	if info and info.source then return info.source:match("([^/\\]+)%.lua$") or "unknown" end
	return "unknown"
end

-- PUBLIC API — map()
--
-- Drop-in replacement for vim.keymap.set() that adds conflict
-- detection and source tracking. Every global keymap registered
-- through map() is tracked in M._registry for audit and health.

--- Register a keymap with automatic conflict detection.
---
--- Drop-in replacement for `vim.keymap.set()` that additionally:
--- - Tracks every global (non-buffer-local) mapping in `M._registry`
--- - Emits a `vim.notify()` warning if two different source modules
---   attempt to bind the same mode+lhs combination
--- - Defaults to `silent = true` unless overridden in `opts`
--- - Skips registry tracking for buffer-local and `<Plug>` mappings
---
--- ```lua
--- local keys = require("core.keymaps")
--- keys.map("n", "<leader>ff", "<cmd>Telescope find_files<cr>",
---   { desc = "Find files" }, "telescope")
--- ```
---
---@param mode string|string[] Vim mode(s): `"n"`, `"v"`, `"i"`, `"x"`, `{"n","v"}`, etc.
---@param lhs string Key sequence (e.g. `"<leader>ff"`, `"gd"`, `"]d"`)
---@param rhs string|function Right-hand side (command string or Lua function)
---@param opts? vim.keymap.set.Opts Options table (`desc`, `buffer`, `silent`, `expr`, `remap`, etc.)
---@param source? string Module/plugin name for conflict messages; auto-detected if `nil`
function M.map(mode, lhs, rhs, opts, source)
	opts = vim.tbl_extend("force", { silent = true }, opts or {})
	source = source or detect_source()

	-- Conflict detection (global, non-<Plug> keymaps only)
	if not opts.buffer and not lhs:match("^<Plug>") then
		local norm_lhs = normalize_lhs(lhs)
		for _, m in ipairs(normalize_modes(mode)) do
			local key = make_reg_key(m, norm_lhs)
			local prev = M._registry[key]

			if prev and prev.source ~= source then
				vim.schedule(function()
					vim.notify(
						string.format(
							"[keymaps] CONFLICT in mode '%s' for '%s':\n" .. '  was: "%s" (from %s)\n' .. '  now: "%s" (from %s)',
							m,
							lhs,
							prev.desc,
							prev.source,
							opts.desc or "(no desc)",
							source
						),
						vim.log.levels.WARN,
						{ title = "Keymap Conflict" }
					)
				end)
			end

			M._registry[key] = {
				desc = opts.desc or "",
				source = source,
				mode = m,
			}
		end
	end

	vim.keymap.set(mode, lhs, rhs, opts)
end

--- Navigate to an adjacent Neovim window, falling back to a tmux pane.
---@param dir string Direction for `winnr()`: `h`, `j`, `k` or `l`.
---@param tmux_flag string tmux direction flag: `-L`, `-D`, `-U` or `-R`.
function M._navigate_window(dir, tmux_flag)
	if vim.fn.winnr(dir) ~= vim.fn.winnr() then
		vim.cmd("wincmd " .. dir)
	elseif vim.env.TMUX and vim.env.TMUX ~= "" then
		vim.fn.system({ "tmux", "select-pane", tmux_flag })
	end
end

--- Apply the Neovim/tmux-aware window navigation mappings.
--- Kept separate so it can be re-applied after LazyVim loads its defaults.
function M._apply_window_navigation()
	M.map("n", "<C-h>", function()
		M._navigate_window("h", "-L")
	end, { desc = "Left window / tmux pane" }, "general")
	M.map("n", "<C-j>", function()
		M._navigate_window("j", "-D")
	end, { desc = "Lower window / tmux pane" }, "general")
	M.map("n", "<C-k>", function()
		M._navigate_window("k", "-U")
	end, { desc = "Upper window / tmux pane" }, "general")
	M.map("n", "<C-l>", function()
		M._navigate_window("l", "-R")
	end, { desc = "Right window / tmux pane" }, "general")

	M.map(
		"t",
		"<C-h>",
		"<C-\\><C-N><Cmd>lua require('core.keymaps')._navigate_window('h', '-L')<CR>",
		{ silent = true, desc = "Switch Left (Terminal)" },
		"general"
	)
	M.map(
		"t",
		"<C-l>",
		"<C-\\><C-N><Cmd>lua require('core.keymaps')._navigate_window('l', '-R')<CR>",
		{ silent = true, desc = "Switch Right (Terminal)" },
		"general"
	)
	M.map(
		"t",
		"<C-j>",
		"<C-\\><C-N><Cmd>lua require('core.keymaps')._navigate_window('j', '-D')<CR>",
		{ silent = true, desc = "Switch Down (Terminal)" },
		"general"
	)
	M.map(
		"t",
		"<C-k>",
		"<C-\\><C-N><Cmd>lua require('core.keymaps')._navigate_window('k', '-U')<CR>",
		{ silent = true, desc = "Switch Up (Terminal)" },
		"general"
	)
end

-- PUBLIC API — LANGUAGE KEYMAPS
--
-- Two-part system for filetype-specific keymaps:
-- 1. lang_group(): registers a which-key label override for <leader>l
-- 2. lang_map(): registers a deferred buffer-local keymap
--
-- Both are consumed by the FileType autocmd created in setup().
-- The deferred pattern allows langs/*.lua to be loaded at any time
-- during startup without depending on setup() order.

--- Register a which-key group label override for `<leader>l` (filetype-specific).
---
--- When a buffer with the given filetype opens, which-key will display
--- the custom label and icon instead of the generic "Lang" group.
---
--- ```lua
--- keys.lang_group("python", "Python", icons.app.Python)
--- -- In Python buffers: <leader>l shows " Python"
--- -- In other buffers:  <leader>l shows "󰄭 Lang"
--- ```
---
---@param filetype string Vim filetype (e.g. `"python"`, `"rust"`, `"go"`)
---@param label string Display name for which-key (e.g. `"Python"`, `"Rust"`)
---@param icon string Nerd Font icon glyph (e.g. `""`)
function M.lang_group(filetype, label, icon)
	M._lang_groups[filetype] = { label = label, icon = icon }
end

--- Register a language-specific buffer-local keymap.
---
--- The keymap is stored internally and applied as a **buffer-local** mapping
--- whenever a buffer with the matching filetype is opened (via the FileType
--- autocmd created in `setup()`). This prevents language-specific keymaps
--- from polluting the global keymap namespace.
---
--- ```lua
--- -- In lua/langs/python.lua:
--- keys.lang_map("python", "n", "<leader>lr", function()
---   vim.cmd.terminal("python3 " .. vim.fn.shellescape(vim.fn.expand("%:p")))
--- end, { desc = " Run file" })
--- ```
---
---@param lang string|string[] Filetype(s) to bind to (e.g. `"python"` or `{"typescript","javascript"}`)
---@param mode string|string[] Vim mode(s) (e.g. `"n"`, `{"n","v"}`)
---@param lhs string Key sequence (e.g. `"<leader>lr"`)
---@param rhs string|function Right-hand side action
---@param opts? vim.keymap.set.Opts Options (`desc` is strongly recommended for which-key display)
function M.lang_map(lang, mode, lhs, rhs, opts)
	opts = vim.tbl_extend("force", { silent = true }, opts or {})
	---@type string[]
	local langs
	if type(lang) == "string" then
		langs = { lang }
	else
		langs = lang
	end

	for _, ft in ipairs(langs) do
		if not M._lang_maps[ft] then M._lang_maps[ft] = {} end
		M._lang_maps[ft][#M._lang_maps[ft] + 1] = {
			mode = mode,
			lhs = lhs,
			rhs = rhs,
			opts = opts,
		}
	end
end

--- Apply all registered language-specific keymaps and which-key group
--- labels for a given buffer and filetype.
---
--- Called automatically by the FileType autocmd created in `setup()`.
--- Also called retroactively for buffers opened before `setup()` ran
--- (e.g., when opening Neovim with a file argument: `nvim file.py`).
---
---@param bufnr integer Buffer number to apply keymaps to
---@param filetype string Detected filetype of the buffer
---@private
function M._apply_lang_maps(bufnr, filetype)
	-- Apply buffer-local keymaps for this filetype
	local maps = M._lang_maps[filetype]
	if maps then
		for _, km in ipairs(maps) do
			local buf_opts = vim.tbl_extend("force", km.opts, { buffer = bufnr })
			vim.keymap.set(km.mode, km.lhs, km.rhs, buf_opts)
		end
	end

	-- Override <leader>l which-key label with language-specific version
	local lg = M._lang_groups[filetype]
	if lg then
		local ok, wk = pcall(require, "which-key")
		if ok then wk.add({
			{ "<leader>l", group = lg.label, icon = lg.icon, buffer = bufnr },
		}) end
	end
end

-- PUBLIC API — LSP ATTACH KEYMAPS
--
-- Buffer-local keymaps added when an LSP client attaches.
-- Only registers keymaps that supplement Neovim 0.11+ built-in
-- defaults (grn, grr, gra, gri, gO, CTRL-S are already provided).
-- Capability-dependent mappings (inlay hints, code lens) are
-- conditionally registered only when the client supports them.

--- Create standard LSP buffer-local keymaps on LspAttach.
---
--- Registers only keymaps that supplement Neovim 0.11+ built-in defaults
--- (`grn`, `grr`, `gra`, `gri`, `gO`, `CTRL-S` are already provided).
---
--- Conditionally registers capability-dependent mappings (inlay hints,
--- code lens) only when the attached LSP client supports them.
---
--- ```lua
--- vim.api.nvim_create_autocmd("LspAttach", {
---   callback = function(ev)
---     local client = vim.lsp.get_client_by_id(ev.data.client_id)
---     require("core.keymaps").on_lsp_attach(ev.buf, client)
---   end,
--- })
--- ```
---
---@param bufnr integer Buffer number to attach keymaps to
---@param client? vim.lsp.Client LSP client instance (used for capability checks; may be `nil`)
function M.on_lsp_attach(bufnr, client)
	--- Set a buffer-local keymap with common defaults.
	---@param mode string|string[] Vim mode(s)
	---@param lhs string Key sequence
	---@param rhs string|function Action
	---@param desc string Human-readable description
	local function bmap(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
	end

	-- ── Diagnostics ──────────────────────────────────────────────────
	bmap("n", "<leader>cd", vim.diagnostic.open_float, "Line diagnostics")

	-- ── Formatting ───────────────────────────────────────────────────
	bmap({ "n", "v" }, "<leader>cF", function()
		vim.lsp.buf.format({ async = true, bufnr = bufnr })
	end, icons.ui.Code .. " Format buffer")

	-- ── Inlay Hints (capability-gated) ───────────────────────────────
	if client and client:supports_method("textDocument/inlayHint") then
		bmap("n", "<leader>uh", function()
			local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
			vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
		end, "Toggle inlay hints")
	end

	-- ── Code Lens (capability-gated) ─────────────────────────────────
	if client and client:supports_method("textDocument/codeLens") then
		bmap("n", "<leader>cc", vim.lsp.codelens.run, "Run code lens")
	end
end

-- REGISTRATION MODULE

require("core.keymaps.registrations")(M)

-- SETUP
--
-- Initializes the full keymap system in order:
-- 1. General keymaps (better defaults, navigation, etc.)
-- 2. Plugin keymaps (Telescope, BufferLine, Noice, Flash, Trouble)
-- 3. Which-key group registration
-- 4. FileType autocmd for language-specific keymaps
-- 5. Retroactive application to already-loaded buffers
--
-- Idempotent via _initialized guard.

--- Initialize the keymap system.
---
--- Performs the following in order:
--- 1. Registers all general-purpose keymaps (`_register_general`)
--- 2. Registers all plugin-specific keymaps (`_register_plugin_keymaps`)
--- 3. Adds which-key group definitions (if which-key is loaded)
--- 4. Creates a `FileType` autocmd for language-specific keymaps
--- 5. Retroactively applies lang keymaps to already-loaded buffers
---
--- **Idempotent:** guarded by `M._initialized`; safe to call multiple times.
---
--- ```lua
--- -- Called from which-key plugin config after wk.setup():
--- require("core.keymaps").setup()
--- ```
function M.setup()
	if M._initialized then return end
	M._initialized = true

	-- Register keymaps
	M._register_general()
	M._register_plugin_keymaps()

	-- LazyVim installs its default keymaps later (during VeryLazy) and
	-- overwrites our <C-h/j/k/l> bindings. Re-apply them after LazyVim's
	-- defaults so the Neovim/tmux navigation fallback always wins.
	vim.api.nvim_create_autocmd("User", {
		group = vim.api.nvim_create_augroup("CoreKeymapWindowNavigation", { clear = true }),
		pattern = { "LazyVimKeymapsDefaults", "LazyVimKeymaps" },
		desc = "Re-apply Neovim/tmux window navigation after LazyVim keymaps",
		callback = function()
			vim.schedule(function()
				M._apply_window_navigation()
			end)
		end,
	})

	-- Register which-key groups (if which-key is already loaded)
	local ok, wk = pcall(require, "which-key")
	if ok then wk.add(M.groups) end

	-- FileType autocmd: apply per-language keymaps and which-key labels
	vim.api.nvim_create_autocmd("FileType", {
		group = vim.api.nvim_create_augroup("CoreKeymapLang", { clear = true }),
		desc = "Apply language-specific keymaps and which-key group labels",
		callback = function(ev)
			M._apply_lang_maps(ev.buf, ev.match)
		end,
	})

	-- Retroactively apply to buffers opened BEFORE setup() ran.
	-- Handles the case: `nvim file.py` (FileType fires before VeryLazy).
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then
			local ft = vim.bo[buf].filetype
			if ft ~= "" then M._apply_lang_maps(buf, ft) end
		end
	end
end

-- AUDIT & DEBUGGING
--
-- Tools for reviewing the full keymap landscape:
-- • audit(): dumps registry to a scratch buffer, grouped by source
-- • check_health(): detects prefix conflicts using termcode comparison
-- • get_lang_groups(): returns registered language groups for display

--- Print all registered keymaps to a scratch buffer, grouped by source module.
---
--- Opens a vertical split with a read-only buffer containing:
--- - Total keymap count and language group/keymap summary
--- - All keymaps sorted by source module then by registry key
--- - Language-specific keymaps with their filetype icons
---
--- **Usage:** `:lua require("core.keymaps").audit()`
function M.audit()
	---@type table<string, { key: string, desc: string }[]>
	local by_source = {}
	for key, entry in pairs(M._registry) do
		local src = entry.source
		if not by_source[src] then by_source[src] = {} end
		by_source[src][#by_source[src] + 1] = {
			key = key,
			desc = entry.desc,
		}
	end

	---@type string[]
	local lines = {
		"========================================",
		"       Keymap Registry Audit            ",
		"========================================",
		"",
		string.format("Total keymaps registered: %d", vim.tbl_count(M._registry)),
		string.format("Language groups: %d", vim.tbl_count(M._lang_groups)),
		string.format("Language keymaps: %d filetypes", vim.tbl_count(M._lang_maps)),
		"",
	}

	local sources = vim.tbl_keys(by_source)
	table.sort(sources)

	for _, src in ipairs(sources) do
		local entries = by_source[src]
		table.sort(entries, function(a, b)
			return a.key < b.key
		end)
		lines[#lines + 1] = string.format("-- %s (%d) --", src, #entries)
		for _, entry in ipairs(entries) do
			lines[#lines + 1] = string.format("  %-30s  %s", entry.key, entry.desc)
		end
		lines[#lines + 1] = ""
	end

	if next(M._lang_maps) then
		lines[#lines + 1] = "-- Language Keymaps --"
		for ft, maps in pairs(M._lang_maps) do
			local lg = M._lang_groups[ft]
			local ft_icon = lg and (lg.icon .. " ") or ""
			lines[#lines + 1] = string.format("  %s%s: %d keymaps", ft_icon, ft, #maps)
			for _, km in ipairs(maps) do
				lines[#lines + 1] = string.format("    %-20s  %s", km.lhs, km.opts.desc or "(no desc)")
			end
		end
		lines[#lines + 1] = ""
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.api.nvim_set_option_value("modifiable", false, { buf = buf })
	vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
	vim.api.nvim_set_option_value("filetype", "keymapaudit", { buf = buf })
	vim.cmd.vsplit()
	vim.api.nvim_win_set_buf(0, buf)
end

--- Detect prefix conflicts in the keymap registry.
---
--- A prefix conflict occurs when one key sequence is both a direct mapping
--- and a prefix for longer mappings in the same mode. While which-key
--- handles these gracefully via timeout, they may indicate unintentional
--- keymap design issues.
---
--- Uses `vim.api.nvim_replace_termcodes()` to compare actual internal
--- byte representations, avoiding false positives from raw string matching.
---
--- **Usage:** `:lua require("core.keymaps").check_health()`
function M.check_health()
	local all_keys = vim.tbl_keys(M._registry)
	table.sort(all_keys)

	--- Convert a key sequence to its internal byte representation.
	---@param lhs string Key sequence (e.g. `"<leader>ff"`, `"<M-j>"`)
	---@return string internal Internal byte representation
	local function to_internal(lhs)
		return vim.api.nvim_replace_termcodes(lhs, true, true, true)
	end

	---@type string[]
	local conflicts = {}
	for i, k1 in ipairs(all_keys) do
		local m1, lhs1 = k1:match("^(.)|(.+)$")
		if m1 and lhs1 then
			local internal1 = to_internal(lhs1)
			for j = i + 1, #all_keys do
				local k2 = all_keys[j]
				local m2, lhs2 = k2:match("^(.)|(.+)$")
				if m2 and lhs2 and m1 == m2 then
					local internal2 = to_internal(lhs2)
					if internal2:sub(1, #internal1) == internal1 and #internal2 > #internal1 then
						conflicts[#conflicts + 1] = string.format(
							"  mode '%s': '%s' (%s) <- prefix of -> '%s' (%s)",
							m1,
							lhs1,
							M._registry[k1].desc,
							lhs2,
							M._registry[k2].desc
						)
					end
				end
			end
		end
	end

	if #conflicts > 0 then
		vim.notify(
			string.format("Found %d prefix conflict(s):\n%s", #conflicts, table.concat(conflicts, "\n")),
			vim.log.levels.WARN,
			{ title = "Keymap Health Check" }
		)
	else
		vim.notify("No prefix conflicts detected", vim.log.levels.INFO, { title = "Keymap Health Check" })
	end
end

--- Get a deep copy of all registered language groups.
---
--- Useful for statusline or dashboard display, where you want to list
--- which language-specific which-key groups are available.
---
--- ```lua
--- local groups = require("core.keymaps").get_lang_groups()
--- for ft, info in pairs(groups) do
---   print(info.icon .. " " .. info.label)  --> " Python"
--- end
--- ```
---
---@return table<string, core.keymaps.LangGroup> groups Map of filetype to `{label, icon}`
function M.get_lang_groups()
	return vim.deepcopy(M._lang_groups)
end

return M
