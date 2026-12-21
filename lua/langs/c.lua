---@file lua/langs/c.lua
---@description C — Compiler, LSP (clangd), formatter, linter, DAP, CMake integration
---@module "langs.c"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.c`, `app.Cpp`, `ui`, `dev`, `diagnostics`)
---@see core.mini-align-registry   Alignment preset registration for C struct/define
---@see langs.cpp                  C++ support (shared clangd, clang-format, codelldb)
---@see langs.rust                 Rust support (similar systems-level toolchain pattern)
---
-- GUARD
--
-- Early return if C support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("c") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.c.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers C-specific alignment presets when mini.align is available.
-- Loaded once per session (guarded by is_language_loaded).
--
-- Presets:
-- ├─ c_struct  — align struct member declarations by whitespace
-- └─ c_define  — align #define macro values by whitespace

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("c") then
		---@type string Alignment preset icon from icons.app
		local align_icon = icons.app.Cpp

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			c_struct = {
				description = "Align C struct members",
				icon = align_icon,
				split_pattern = "%s+",
				category = "systems",
				lang = "c",
				filetypes = { "c" },
			},
			c_define = {
				description = "Align C #define macros",
				icon = align_icon,
				split_pattern = "%s+",
				category = "systems",
				lang = "c",
				filetypes = { "c" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("c", "c_struct")
		align_registry.mark_language_loaded("c")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map("c", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("c_struct"), {
			desc = align_icon .. "  Align C struct",
		})
		keys.lang_map("c", { "n", "x" }, "<leader>aT", align_registry.make_align_fn("c_define"), {
			desc = align_icon .. "  Align C #define",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the C-specific
-- parts (servers, formatters, linters, parsers, adapters).
--
-- Loading strategy:
-- │ Plugin              │ How it lazy-loads for C                     │
-- │ nvim-lspconfig      │ opts merge (clangd added to servers)        │
-- │ clangd_extensions   │ ft = { "c", "cpp", "objc", "objcpp" }      │
-- │ mason.nvim          │ opts merge (tools added to ensure_installed)│
-- │ conform.nvim        │ opts merge (formatters_by_ft.c)             │
-- │ nvim-lint           │ opts fn (conditional cppcheck registration) │
-- │ nvim-treesitter     │ opts merge (parsers added to ensure_install)│
-- │ cmake-tools.nvim    │ ft + cond (only if CMakeLists.txt exists)   │
-- │ mason-nvim-dap      │ opts merge (codelldb to ensure_installed)   │

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for C
return {
	-- ── LSP SERVER (clangd) ────────────────────────────────────────────
	-- clangd: C/C++ language server from the LLVM project providing
	-- code completion, diagnostics, go-to-definition, cross-references,
	-- include management, and integrated clang-tidy checks.
	--
	-- Key flags:
	-- • --background-index:          index all files in the background
	-- • --clang-tidy:                enable clang-tidy diagnostics inline
	-- • --header-insertion=iwyu:     suggest include-what-you-use headers
	-- • --completion-style=detailed: show full function signatures
	-- • --function-arg-placeholders: insert argument placeholders
	-- • --fallback-style=llvm:       use LLVM style when no .clang-format
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				clangd = {
					cmd = {
						"clangd",
						"--background-index",
						"--clang-tidy",
						"--header-insertion=iwyu",
						"--completion-style=detailed",
						"--function-arg-placeholders",
						"--fallback-style=llvm",
					},
					init_options = {
						usePlaceholders = true,
						completeUnimported = true,
						clangdFileStatus = true,
					},
				},
			},
		},
		init = function()
			-- ── Filetype detection ──────────────────────────────────
			-- Default .h files to C filetype. In mixed C/C++ projects,
			-- use a modeline or .clang-tidy to override when needed.
			vim.filetype.add({
				extension = {
					h = "c",
				},
			})

			-- ── Buffer-local options for C files ─────────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "c" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout ────────────────────────────────────────
					opt.wrap = false
					opt.colorcolumn = "80"
					opt.textwidth = 80

					-- ── Indentation (LLVM style: 4 spaces) ───────────
					opt.tabstop = 4
					opt.shiftwidth = 4
					opt.softtabstop = 4
					opt.expandtab = true

					-- ── Line numbers ──────────────────────────────────
					opt.number = true
					opt.relativenumber = true

					-- ── Folding (treesitter-based) ────────────────────
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99
				end,
				desc = "NvimEnterprise: C buffer options",
			})
		end,
	},

	-- ── CLANGD EXTENSIONS ──────────────────────────────────────────────
	-- Provides AST visualization, symbol info, type hierarchy,
	-- and memory usage reports. Lazy-loaded on C/C++/ObjC filetypes.
	--
	-- role_icons/kind_icons use icons from core/icons.lua for
	-- consistent visual language across the configuration.
	{
		"p00f/clangd_extensions.nvim",
		lazy = true,
		ft = { "c", "cpp", "objc", "objcpp" },
		opts = {
			ast = {
				role_icons = {
					type = icons.kinds.Class,
					declaration = icons.kinds.Function,
					expression = icons.kinds.Variable,
					statement = icons.kinds.Keyword,
					specifier = icons.kinds.Property,
					["template argument"] = icons.kinds.TypeParameter,
				},
				kind_icons = {
					Compound = icons.kinds.Struct,
					Recovery = icons.diagnostics.Error,
					TranslationUnit = icons.kinds.Module,
					PackExpansion = icons.ui.Ellipsis,
					TemplateTypeParm = icons.kinds.TypeParameter,
					TemplateTemplateParm = icons.kinds.TypeParameter,
					TemplateParamObject = icons.kinds.TypeParameter,
				},
			},
			memory_usage = {
				border = "rounded",
			},
			symbol_info = {
				border = "rounded",
			},
		},
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────
	-- Ensures clang-format (formatter) and codelldb (DAP adapter) are
	-- installed and managed by Mason.
	--
	-- NOTE: clangd itself is typically installed via the system package
	-- manager (apt, brew) rather than Mason, as it depends on LLVM.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"clang-format",
				"codelldb",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────
	-- clang-format with LLVM base style and project-specific overrides.
	-- If a `.clang-format` or `_clang-format` file exists in the
	-- project root, it takes precedence over the inline style config.
	--
	-- Inline style: LLVM base, 4-space indent, 80-column limit.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				c = { "clang-format" },
			},
			formatters = {
				["clang-format"] = {
					prepend_args = {
						"--style={BasedOnStyle: llvm, IndentWidth: 4, ColumnLimit: 80}",
					},
				},
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────
	-- cppcheck: static analysis tool for C/C++ (conditional registration).
	--
	-- Only registers the linter if cppcheck is available on the system
	-- PATH. This prevents nvim-lint errors in environments without it.
	--
	-- Enabled checks: warning, style, performance, portability.
	-- Suppressed: missingIncludeSystem (noisy with system headers).
	--
	-- NOTE: Uses opts function (not table) to conditionally merge
	-- and to configure custom linter args.
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = function(_, opts)
			if vim.fn.executable("cppcheck") == 1 then
				opts.linters_by_ft = opts.linters_by_ft or {}
				opts.linters_by_ft.c = { "cppcheck" }

				opts.linters = opts.linters or {}
				opts.linters.cppcheck = {
					args = {
						"--enable=warning,style,performance,portability",
						"--suppress=missingIncludeSystem",
						"--inline-suppr",
						"--quiet",
						"--template=gcc",
					},
				}
			end
		end,
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────
	-- c:       syntax highlighting, folding, text objects, indentation
	-- doxygen: doc comment highlighting (/** ... */ style)
	-- make:    Makefile syntax highlighting
	-- cmake:   CMakeLists.txt syntax highlighting
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"c",
				"doxygen",
				"make",
				"cmake",
			},
		},
	},

	-- ── CMAKE TOOLS ────────────────────────────────────────────────────
	-- cmake-tools.nvim: integrated CMake project management.
	-- Conditionally loaded only if CMakeLists.txt exists in the project.
	--
	-- Provides Neovim commands for configure, build, run, clean,
	-- target selection, and build type switching. Also integrates
	-- with DAP for CMake-aware debug sessions.
	--
	-- Default DAP configuration uses codelldb adapter.
	{
		"Civitasv/cmake-tools.nvim",
		lazy = true,
		ft = { "c", "cpp", "cmake" },
		cond = function()
			return vim.fn.filereadable("CMakeLists.txt") == 1
		end,
		dependencies = {
			"nvim-lua/plenary.nvim",
		},
		opts = {
			cmake_command = "cmake",
			cmake_build_directory = "build",
			cmake_generate_options = {
				"-DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
			},
			cmake_build_options = {},
			cmake_console_size = 10,
			cmake_show_console = "always",
			cmake_dap_configuration = {
				name = "CMake Debug",
				type = "codelldb",
				request = "launch",
				stopOnEntry = false,
				runInTerminal = true,
				console = "integratedTerminal",
			},
		},
	},

	-- ── DAP — CODELLDB ADAPTER ─────────────────────────────────────────
	-- Ensures the codelldb debug adapter is installed via Mason.
	-- codelldb supports C, C++, Rust, and other LLVM-based languages.
	--
	-- After loading, all core DAP keymaps work in C files:
	-- <leader>dc, <leader>db, <leader>di, <leader>do, F5, F9, etc.
	{
		"jay-babu/mason-nvim-dap.nvim",
		optional = true,
		opts = {
			ensure_installed = { "codelldb" },
		},
	},
}
