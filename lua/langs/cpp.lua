---@file lua/langs/cpp.lua
---@description C++ — Compiler, LSP (clangd), formatter, linter, DAP, CMake integration
---@module "langs.cpp"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.cpp`, `app.Cpp`, `ui`, `dev`)
---@see core.mini-align-registry   Alignment preset registration for C++ struct/class
---@see langs.c                    C support (shared clangd, clang-format, codelldb, cmake-tools)
---@see langs.cmake                CMake support (shared cmake-tools.nvim)
---@see langs.rust                 Rust support (similar systems-level toolchain pattern)
---
-- GUARD
--
-- Early return if C++ support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("cpp") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.cpp.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers C++-specific alignment presets when mini.align is available.
-- Loaded once per session (guarded by is_language_loaded).
--
-- Preset: cpp_struct — align struct and class member declarations
-- by whitespace. Useful for aligning member types and names:
--
-- Example:
--   int         count;
--   std::string name;
--   double      value;

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("cpp") then
		---@type string Alignment preset icon from icons.app
		local align_icon = icons.app.Cpp

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			cpp_struct = {
				description = "Align C++ struct / class members",
				icon = align_icon,
				split_pattern = "%s+",
				category = "systems",
				lang = "cpp",
				filetypes = { "cpp" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("cpp", "cpp_struct")
		align_registry.mark_language_loaded("cpp")

		-- ── Alignment keymap ─────────────────────────────────────────
		keys.lang_map("cpp", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("cpp_struct"), {
			desc = align_icon .. "  Align C++ struct",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the C++-specific
-- parts (servers, formatters, linters, parsers, adapters).
--
-- Many plugins are shared with langs/c.lua (clangd, clangd_extensions,
-- cmake-tools, codelldb). lazy.nvim's opts merge handles deduplication.
--
-- Loading strategy:
-- │ Plugin              │ How it lazy-loads for C++                   │
-- │ nvim-lspconfig      │ opts merge (clangd added to servers)        │
-- │ clangd_extensions   │ ft = { "c", "cpp", "objc", "objcpp" }      │
-- │ mason.nvim          │ opts merge (tools added to ensure_installed)│
-- │ conform.nvim        │ opts merge (formatters_by_ft.cpp)           │
-- │ nvim-lint           │ opts fn (conditional cppcheck registration) │
-- │ nvim-treesitter     │ opts merge (parsers added to ensure_install)│
-- │ cmake-tools.nvim    │ ft + cond (only if CMakeLists.txt exists)   │
-- │ mason-nvim-dap      │ opts merge (codelldb to ensure_installed)   │
--
-- NOTE: clangd server configuration is shared with langs/c.lua.
-- lazy.nvim deep-merges opts tables, so the same server config
-- works for both C and C++ without conflict.

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for C++
return {
	-- ── LSP SERVER (clangd — shared with C) ────────────────────────────
	-- clangd provides unified C/C++ language support. The same server
	-- instance handles both C and C++ files based on file extension
	-- and compile_commands.json settings.
	--
	-- See langs/c.lua for detailed flag documentation.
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
			-- ── Buffer-local options for C++ files ────────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "cpp" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout ────────────────────────────────────────
					opt.wrap = false
					opt.colorcolumn = "100"
					opt.textwidth = 100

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
				desc = "NvimEnterprise: C++ buffer options",
			})
		end,
	},

	-- ── CLANGD EXTENSIONS (shared with C) ──────────────────────────────
	-- Provides AST visualization, symbol info, type hierarchy, and
	-- memory usage reports. See langs/c.lua for icon configuration.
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
	-- Ensures clang-format and codelldb are installed and managed
	-- by Mason. Shared with langs/c.lua — lazy.nvim deduplicates.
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
	-- clang-format with LLVM base style for C++ files.
	-- Column limit is 100 (vs 80 for C) to accommodate longer C++
	-- identifiers (namespaces, templates, STL types).
	--
	-- If a `.clang-format` file exists in the project root, it takes
	-- precedence over the inline style configuration.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				cpp = { "clang-format" },
			},
			formatters = {
				["clang-format"] = {
					prepend_args = {
						"--style={BasedOnStyle: llvm, IndentWidth: 4, ColumnLimit: 100}",
					},
				},
			},
		},
	},

	-- ── LINTER (conditional) ───────────────────────────────────────────
	-- cppcheck with C++20 mode and extended static analysis.
	--
	-- Only registers if cppcheck is available on the system PATH.
	-- Uses `--language=c++` and `--std=c++20` to enable C++-specific
	-- checks (unlike langs/c.lua which uses default C mode).
	--
	-- Enabled checks: warning, style, performance, portability.
	-- Suppressed: missingIncludeSystem (noisy with system headers).
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = function(_, opts)
			if vim.fn.executable("cppcheck") == 1 then
				opts.linters_by_ft = opts.linters_by_ft or {}
				opts.linters_by_ft.cpp = { "cppcheck" }

				opts.linters = opts.linters or {}
				opts.linters.cppcheck = {
					args = {
						"--language=c++",
						"--std=c++20",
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
	-- cpp:     syntax highlighting, folding, text objects, indentation
	-- doxygen: doc comment highlighting (/** ... */ and /// style)
	-- make:    Makefile syntax highlighting
	-- cmake:   CMakeLists.txt syntax highlighting
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"cpp",
				"doxygen",
				"make",
				"cmake",
			},
		},
	},

	-- ── CMAKE TOOLS (shared with C) ────────────────────────────────────
	-- cmake-tools.nvim: integrated CMake project management.
	-- See langs/c.lua for detailed configuration documentation.
	-- lazy.nvim deduplicates shared specs.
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
	-- Ensures codelldb is installed via Mason. Shared with langs/c.lua.
	-- After loading, all core DAP keymaps work in C++ files.
	{
		"jay-babu/mason-nvim-dap.nvim",
		optional = true,
		opts = {
			ensure_installed = { "codelldb" },
		},
	},
}
