---@file lua/langs/php.lua
---@description PHP — LSP (intelephense), formatter, linter, treesitter, DAP & buffer-local keymaps
---@module "langs.php"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see langs.javascript         JavaScript language support (web ecosystem peer)
---@see langs.python             Python language support (same architecture)
---
-- GUARD
--
-- Early return if PHP support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("php") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.php.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers PHP-specific alignment presets for mini.align:
-- • php_array — align array entries on "=>"
--
-- Uses a guard (`is_language_loaded`) to prevent duplicate registration
-- when the module is re-sourced.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("php") then
		---@type string Alignment preset icon from icons.app
		local php_align_icon = icons.app.Php

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			php_array = {
				description = "Align PHP array entries on '=>'",
				icon = php_align_icon,
				split_pattern = "=>",
				category = "scripting",
				lang = "php",
				filetypes = { "php" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("php", "php_array")
		align_registry.mark_language_loaded("php")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map("php", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("php_array"), {
			desc = php_align_icon .. "  Align PHP array",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the PHP-specific
-- parts (servers, formatters, linters, parsers, DAP, Laravel tools).
--
-- Loading strategy:
-- │ Plugin                 │ How it lazy-loads for PHP                │
-- │ nvim-lspconfig         │ opts merge (intelephense server added)  │
-- │ mason.nvim             │ opts fn (tools conditional on composer) │
-- │ conform.nvim           │ opts merge (formatters_by_ft.php)       │
-- │ nvim-lint              │ opts merge (linters_by_ft.php)          │
-- │ nvim-treesitter        │ opts merge (parsers → ensure_installed) │
-- │ mason-nvim-dap         │ opts merge (php adapter added)          │
-- │ neotest                │ opts fn (pest/phpunit adapter added)    │
-- │ laravel.nvim           │ ft + cond (artisan file check)          │
-- │ vim-blade              │ ft = "blade" (true lazy load)           │
--
-- Conditional tooling:
-- • composer available → pint, php-cs-fixer, phpstan added to Mason
-- • composer absent    → only intelephense + php-debug-adapter
-- • vendor/bin/pest    → neotest-pest adapter
-- • vendor/bin/phpunit → neotest-phpunit adapter (fallback)
-- • artisan exists     → laravel.nvim loaded

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for PHP
return {
	-- ── LSP SERVER (intelephense) ──────────────────────────────────────────
	-- intelephense: premium PHP language server with broad framework
	-- support (Laravel, Symfony, WordPress, Drupal, etc.).
	-- Provides completions, diagnostics, refactoring, go-to-definition,
	-- hover, code actions, and workspace symbol search.
	--
	-- Settings:
	--   • maxSize = 5MB (handles large vendor files)
	--   • phpVersion = "8.3" (latest stable PHP)
	--   • fullyQualifyGlobalConstantsAndFunctions = true (explicit imports)
	--   • telemetry disabled
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				intelephense = {
					settings = {
						intelephense = {
							files = {
								maxSize = 5000000,
							},
							environment = {
								phpVersion = "8.3",
							},
							completion = {
								fullyQualifyGlobalConstantsAndFunctions = true,
							},
							telemetry = {
								enabled = false,
							},
						},
					},
				},
			},
		},
		init = function()
			-- ── Filetype extensions ──────────────────────────────────
			vim.filetype.add({
				extension = {
					php = "php",
					phps = "php",
					blade = "blade",
				},
				pattern = {
					[".*%.blade%.php"] = "blade",
				},
			})

			-- ── Buffer-local options for PHP files ───────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "php", "blade" },
				callback = function()
					local opt = vim.opt_local
					opt.wrap = false
					opt.colorcolumn = "120"
					opt.textwidth = 120
					opt.tabstop = 4
					opt.shiftwidth = 4
					opt.softtabstop = 4
					opt.expandtab = true
					opt.number = true
					opt.relativenumber = true
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99
				end,
			})
		end,
	},

	-- ── MASON TOOLS (conditional on composer) ──────────────────────────────
	-- Standalone tools (always installed):
	--   • intelephense       — PHP LSP server
	--   • php-debug-adapter  — DAP adapter for Xdebug
	--
	-- Composer-dependent tools (only if composer is available):
	--   • pint               — Laravel code style fixer
	--   • php-cs-fixer       — generic PHP code style fixer
	--   • phpstan            — static analysis tool
	{
		"williamboman/mason.nvim",
		opts = function(_, opts)
			opts.ensure_installed = opts.ensure_installed or {}
			-- Always installable (standalone binaries)
			vim.list_extend(opts.ensure_installed, {
				"intelephense",
				"php-debug-adapter",
			})
			-- Require composer for installation
			if vim.fn.executable("composer") == 1 then
				vim.list_extend(opts.ensure_installed, {
					"pint",
					"php-cs-fixer",
					"phpstan",
				})
			end
		end,
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- php:   pint (Laravel style) → php_cs_fixer (fallback)
	-- blade: blade-formatter (Blade template formatter)
	--
	-- pint is Laravel's opinionated code style fixer (wraps php-cs-fixer
	-- with Laravel-specific rules). Falls through to php_cs_fixer for
	-- non-Laravel projects.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				php = { "pint", "php_cs_fixer" },
				blade = { "blade-formatter" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- phpstan: PHP static analysis tool. Catches bugs that type hints
	-- and runtime testing miss: type mismatches, dead code, incorrect
	-- return types, undefined methods/properties, etc.
	-- Configured via `phpstan.neon` in the project root.
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				php = { "phpstan" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- php:    syntax highlighting, folding, text objects, indentation
	-- phpdoc: PHPDoc comment parsing (@param, @return, @var, etc.)
	-- blade:  Laravel Blade template syntax (directives, components)
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"php",
				"phpdoc",
				"blade",
			},
		},
	},

	-- ── BLADE SUPPORT (Laravel templates) ──────────────────────────────────
	-- Provides Blade template syntax highlighting for files that
	-- the treesitter parser may not fully cover (older directives,
	-- custom components, etc.).
	{
		"jwalton512/vim-blade",
		ft = { "blade" },
	},

	-- ── NEOTEST (PHP adapters) ─────────────────────────────────────────────
	-- Auto-detects the test runner:
	--   • vendor/bin/pest    → neotest-pest (Pest/BDD style)
	--   • vendor/bin/phpunit → neotest-phpunit (classic xUnit)
	{
		"nvim-neotest/neotest",
		optional = true,
		dependencies = {
			"V13Axel/neotest-pest",
			"olimorris/neotest-phpunit",
		},
		opts = function(_, opts)
			opts.adapters = opts.adapters or {}
			if vim.fn.filereadable("vendor/bin/pest") == 1 then
				opts.adapters[#opts.adapters + 1] = require("neotest-pest")
			else
				opts.adapters[#opts.adapters + 1] = require("neotest-phpunit")
			end
		end,
	},

	-- ── LARAVEL.NVIM ───────────────────────────────────────────────────────
	-- Enhanced Laravel support: Artisan commands, route navigation,
	-- view resolution, and .env management.
	--
	-- Conditionally loaded: only when CWD contains `artisan` file.
	-- Zero cost outside of Laravel projects.
	{
		"adalessa/laravel.nvim",
		lazy = true,
		ft = { "php", "blade" },
		cond = function()
			return vim.fn.filereadable("artisan") == 1
		end,
		dependencies = {
			"nvim-telescope/telescope.nvim",
			"tpope/vim-dotenv",
			"MunifTanjim/nui.nvim",
		},
		opts = {},
	},

	-- ── DAP (PHP debugger) ─────────────────────────────────────────────────
	-- php-debug-adapter: VS Code PHP Debug extension for DAP.
	-- Connects to Xdebug for step debugging, breakpoints,
	-- variable inspection, and expression evaluation.
	{
		"jay-babu/mason-nvim-dap.nvim",
		optional = true,
		opts = {
			ensure_installed = { "php" },
		},
	},
}
