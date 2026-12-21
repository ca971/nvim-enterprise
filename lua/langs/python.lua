---@file lua/langs/python.lua
---@description Python — LSP, formatter, linter, treesitter, DAP, neotest & buffer-local keymaps
---@module "langs.python"
---@author ca971
---@license MIT
---@version 1.1.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see plugins.code.neotest     Core neotest config (adapters = {} — populated here)
---@see langs.lua                Lua language support (same architecture)
---@see langs.rust               Rust language support (same architecture)
---
-- GUARD
--
-- Early return if Python support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("python") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

local lang_keymaps = require("langs.python.keymaps")
local get_python = lang_keymaps.get_python

-- MINI.ALIGN PRESETS
--
-- Registers Python-specific alignment presets for mini.align:
-- • python_dict   — align dictionary entries on ":"
-- • python_kwargs — align keyword arguments on "="
--
-- Uses a guard (`is_language_loaded`) to prevent duplicate registration
-- when the module is re-sourced.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("python") then
		---@type string Alignment preset icon from icons.app
		local py_align_icon = icons.app.Python

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			python_dict = {
				description = "Align Python dictionary entries on ':'",
				icon = py_align_icon,
				split_pattern = ":",
				category = "scripting",
				lang = "python",
				filetypes = { "python" },
			},
			python_kwargs = {
				description = "Align Python keyword arguments on '='",
				icon = py_align_icon,
				split_pattern = "=",
				category = "scripting",
				lang = "python",
				filetypes = { "python" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("python", "python_dict")
		align_registry.mark_language_loaded("python")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map("python", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("python_dict"), {
			desc = py_align_icon .. "  Align Python dict",
		})
		keys.lang_map("python", { "n", "x" }, "<leader>aT", align_registry.make_align_fn("python_kwargs"), {
			desc = py_align_icon .. "  Align Python kwargs",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Python-specific
-- parts (servers, formatters, linters, parsers, adapters).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for Python                 │
-- │ nvim-lspconfig     │ opts merge (servers added on require)        │
-- │ mason.nvim         │ opts merge (tools added to ensure_installed) │
-- │ conform.nvim       │ opts merge (formatters_by_ft.python)         │
-- │ nvim-lint          │ opts merge (linters_by_ft.python)            │
-- │ nvim-treesitter    │ opts merge (parsers added to ensure_installed│
-- │ nvim-dap-python    │ ft = "python" (true lazy load)               │
-- │ venv-selector      │ ft = "python" (true lazy load)               │
-- │ neotest            │ optional = true (adapter injected via merge) │

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Python
return {
	-- ── LSP SERVERS ────────────────────────────────────────────────────────
	-- basedpyright: fast type checker with auto-import completions
	-- ruff: extremely fast Python linter + formatter (Rust-based)
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				basedpyright = {
					settings = {
						basedpyright = {
							analysis = {
								typeCheckingMode = "standard",
								autoImportCompletions = true,
								diagnosticSeverityOverrides = {
									reportMissingImports = "error",
									reportUnusedVariable = "warning",
									reportUnusedImport = "warning",
								},
							},
						},
					},
				},
				ruff = {
					cmd_env = { RUFF_TRACE = "messages" },
					init_options = {
						settings = {
							logLevel = "error",
						},
					},
				},
			},
		},
		init = function()
			-- ── Filetype extensions ──────────────────────────────────
			vim.filetype.add({
				extension = {
					pyi = "python",
					pyw = "python",
					pyx = "python",
				},
				filename = {
					[".python-version"] = "text",
					["Pipfile"] = "toml",
					["pyproject.toml"] = "toml",
				},
				pattern = {
					["requirements.*%.txt"] = "requirements",
					[".*/%.ruff%.toml"] = "toml",
				},
			})

			-- ── Buffer-local options for Python files ────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "python" },
				callback = function()
					local opt = vim.opt_local
					opt.wrap = false
					opt.colorcolumn = "88"
					opt.textwidth = 88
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

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	-- Ensures basedpyright, ruff, and debugpy are installed via Mason.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"basedpyright",
				"ruff",
				"debugpy",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- Runs ruff_organize_imports first (isort-compatible), then ruff_format.
	-- Both are sub-commands of the ruff binary (no extra install needed).
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				python = { "ruff_organize_imports", "ruff_format" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- Ruff as a standalone linter via nvim-lint (complements the LSP).
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				python = { "ruff" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- python:       syntax highlighting, folding, text objects
	-- rst:          reStructuredText (docstrings, Sphinx)
	-- toml:         pyproject.toml, ruff.toml
	-- requirements: requirements.txt highlighting
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"python",
				"rst",
				"toml",
				"requirements",
			},
		},
	},

	-- ── DAP — PYTHON DEBUGGER ──────────────────────────────────────────────
	-- nvim-dap-python configures:
	--   • dap.adapters.python → debugpy (prefers Mason-installed binary)
	--   • dap.configurations.python → default + custom launch configs
	--
	-- Custom configurations added:
	--   1. Launch with arguments    — prompts for CLI args
	--   2. Launch module            — prompts for module name
	--   3. Django server            — manage.py runserver --noreload
	--   4. FastAPI (uvicorn)        — prompts for app module (e.g. main:app)
	--
	-- After loading, ALL core DAP keymaps work in Python files:
	--   <leader>dc, <leader>db, <leader>di, <leader>do, F5, F9, etc.
	{
		"mfussenegger/nvim-dap-python",
		ft = "python",
		dependencies = {
			"mfussenegger/nvim-dap",
		},
		config = function()
			-- ── Resolve debugpy path ─────────────────────────────────
			local debugpy_path = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"

			---@type string Python path for debugpy adapter
			local python_path
			if vim.fn.executable(debugpy_path) == 1 then
				python_path = debugpy_path
			else
				python_path = get_python() or "python3"
			end

			-- ── Initialize dap-python ────────────────────────────────
			local dap_python = require("dap-python")
			dap_python.setup(python_path)
			dap_python.test_runner = "pytest"

			-- ── Add custom launch configurations ─────────────────────
			local dap = require("dap")
			local configs = dap.configurations.python or {}

			-- Guard against duplicate registration on re-source
			---@type boolean
			local has_custom = false
			for _, cfg in ipairs(configs) do
				if cfg.name == "Launch with arguments" then
					has_custom = true
					break
				end
			end

			if not has_custom then
				--- Launch current file with user-provided CLI arguments.
				table.insert(configs, {
					type = "python",
					request = "launch",
					name = "Launch with arguments",
					program = "${file}",
					args = function()
						local input = vim.fn.input("Arguments: ")
						return vim.split(input, " ", { trimempty = true })
					end,
					console = "integratedTerminal",
				})

				--- Launch a Python module by name (e.g. `mypackage.cli`).
				table.insert(configs, {
					type = "python",
					request = "launch",
					name = "Launch module",
					module = function()
						return vim.fn.input("Module: ")
					end,
					console = "integratedTerminal",
				})

				--- Launch Django development server with reload disabled.
				table.insert(configs, {
					type = "python",
					request = "launch",
					name = "Django server",
					program = "${workspaceFolder}/manage.py",
					args = { "runserver", "--noreload" },
					django = true,
					console = "integratedTerminal",
				})

				--- Launch FastAPI via uvicorn with auto-reload.
				table.insert(configs, {
					type = "python",
					request = "launch",
					name = "FastAPI (uvicorn)",
					module = "uvicorn",
					args = function()
						local module = vim.fn.input("App module (e.g. main:app): ")
						return { module, "--reload" }
					end,
					console = "integratedTerminal",
				})

				dap.configurations.python = configs
			end
		end,
	},

	-- ── MASON-NVIM-DAP (adapter auto-install) ──────────────────────────────
	-- Ensures the Python DAP adapter is managed by Mason.
	{
		"jay-babu/mason-nvim-dap.nvim",
		optional = true,
		opts = {
			ensure_installed = { "python" },
		},
	},

	-- ── VENV SELECTOR ──────────────────────────────────────────────────────
	-- Telescope-based virtualenv picker. Lazy-loaded on ft = "python".
	-- Scans common venv directories and provides a fuzzy-searchable list.
	{
		"linux-cultist/venv-selector.nvim",
		ft = { "python" },
		dependencies = {
			"nvim-telescope/telescope.nvim",
			"neovim/nvim-lspconfig",
		},
		opts = {
			name = { "venv", ".venv", "env", ".env" },
			auto_refresh = true,
		},
	},

	-- ── NEOTEST (Python adapter) ───────────────────────────────────────────
	-- Registers neotest-python into the core neotest adapters list.
	-- The adapter is only loaded when a Python file is opened.
	-- Core neotest UI/keymaps are in plugins/code/neotest.lua.
	--
	-- Pattern:
	--   optional = true   → only merges if neotest core is installed
	--   opts function     → appends adapter to opts.adapters table
	--   dependencies      → ensures neotest-python is available
	{
		"nvim-neotest/neotest",
		optional = true,
		dependencies = {
			{ "nvim-neotest/neotest-python", lazy = true },
		},
		opts = function(_, opts)
			opts.adapters = opts.adapters or {}
			table.insert(
				opts.adapters,
				require("neotest-python")({
					dap = { justMyCode = false },
					runner = "pytest",
					args = { "--tb=short", "-q" },
				})
			)
		end,
	},
}
