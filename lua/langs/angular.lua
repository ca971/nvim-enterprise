---@file lua/langs/angular.lua
---@description Angular — Framework support (CLI, LSP, keymaps, formatter, linter)
---@module "langs.angular"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.angular`, `ui`, `dev`, `diagnostics`)
---@see core.mini-align-registry   Alignment preset registration for Angular templates
---@see langs.typescript           TypeScript support (shared tooling: prettier, eslint)
---@see langs.python               Python support (same architecture pattern)
---
-- GUARD
--
-- Early return if Angular support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("angular") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.angular.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers Angular-specific alignment presets when mini.align is
-- available. Loaded once per session (guarded by is_language_loaded).
--
-- Preset: angular_bindings — align Angular template attribute bindings
-- on the '=' character (e.g. `[ngClass]="..."`, `(click)="..."`).

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("angular") then
		---@type string Alignment preset icon from icons.lang
		local angular_icon = icons.lang.angular

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			angular_bindings = {
				description = "Align Angular template bindings on '='",
				icon = angular_icon,
				split_pattern = "=",
				category = "web",
				lang = "angular",
				filetypes = { "html", "typescript" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("angular", "angular_bindings")
		align_registry.mark_language_loaded("angular")

		-- ── Alignment keymap ─────────────────────────────────────────
		keys.lang_map("angular", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("angular_bindings"), {
			desc = angular_icon .. "  Align Angular bindings",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Angular-specific
-- parts (servers, formatters, linters, parsers).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for Angular                │
-- │ nvim-lspconfig     │ opts merge (angularls added to servers)      │
-- │ mason.nvim         │ opts merge (tools added to ensure_installed) │
-- │ conform.nvim       │ opts merge (formatters_by_ft.htmlangular)    │
-- │ nvim-lint          │ opts merge (linters_by_ft.htmlangular)       │
-- │ nvim-treesitter    │ opts merge (parsers added to ensure_installed│

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Angular
return {
	-- ── LSP SERVER ────────────────────────────────────────────────────
	-- angularls: Angular Language Service providing completions,
	-- diagnostics, go-to-definition, and template type checking
	-- for Angular templates and TypeScript files.
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				angularls = {
					filetypes = { "htmlangular", "typescript", "html" },
				},
			},
		},
		init = function()
			-- ── Filetype detection ────────────────────────────────────
			-- Angular templates use "htmlangular" filetype (Neovim 0.10+).
			-- Reinforce detection for common naming patterns that may not
			-- be auto-detected outside of Angular project context.
			vim.filetype.add({
				pattern = {
					[".*%.component%.html$"] = "htmlangular",
					[".*%.template%.html$"] = "htmlangular",
				},
			})

			-- ── Buffer-local options for Angular templates ────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "htmlangular" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout ────────────────────────────────────────
					opt.wrap = false
					opt.colorcolumn = "120"
					opt.textwidth = 120
					opt.number = true
					opt.relativenumber = true

					-- ── Indentation (Angular convention: 2 spaces) ────
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true

					-- ── Folding (treesitter-based) ────────────────────
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99

					-- ── Comments ──────────────────────────────────────
					opt.commentstring = "<!-- %s -->"
				end,
				desc = "NvimEnterprise: Angular template buffer options",
			})
		end,
	},

	-- ── MASON TOOLS ───────────────────────────────────────────────────
	-- Ensures Angular Language Server, Prettier, and ESLint LSP are
	-- installed and managed by Mason.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"angular-language-server",
				"prettier",
				"eslint-lsp",
			},
		},
	},

	-- ── FORMATTER ─────────────────────────────────────────────────────
	-- Prettier for Angular templates (htmlangular filetype).
	-- Prettier auto-detects Angular template syntax and handles
	-- interpolation brackets, structural directives, and pipes.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				htmlangular = { "prettier" },
			},
		},
	},

	-- ── LINTER ────────────────────────────────────────────────────────
	-- eslint_d (daemon mode) for fast Angular template linting.
	-- Requires @angular-eslint to be configured in the project's
	-- .eslintrc or eslint.config.js.
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				htmlangular = { "eslint_d" },
			},
		},
	},

	-- ── TREESITTER PARSERS ────────────────────────────────────────────
	-- angular:    Angular template syntax (structural directives, pipes)
	-- html:       Base HTML parsing (inherited by angular parser)
	-- typescript: Component class files
	-- css/scss:   Component styles
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"angular",
				"html",
				"typescript",
				"css",
				"scss",
			},
		},
	},
}
