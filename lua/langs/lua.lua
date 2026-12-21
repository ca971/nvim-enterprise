---@file lua/langs/lua.lua
---@description Lua — LSP (lua_ls), formatter, linter, DAP, treesitter & buffer-local keymaps
---@module "langs.lua"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see langs.python             Python language support (same architecture)
---@see langs.rust               Rust language support (same architecture)
---
-- GUARD
--
-- Early return if Lua support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("lua") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Lua Nerd Font icon (trailing whitespace stripped)
local lua_icon = icons.lang.lua:gsub("%s+$", "")

require("langs.lua.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers Lua-specific alignment presets for mini.align:
-- • lua_assignments — align variable assignments on "="
-- • lua_table       — align table fields on "="
--
-- Registered dynamically when the first Lua buffer is opened.
-- The `is_language_loaded` check makes this idempotent.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("lua") then
		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			lua_assignments = {
				description = "Align Lua variable assignments on '='",
				icon = lua_icon,
				split_pattern = "=",
				category = "scripting",
				lang = "lua",
				filetypes = { "lua" },
			},
			lua_table = {
				description = "Align Lua table fields on '='",
				icon = lua_icon,
				split_pattern = "=",
				category = "scripting",
				lang = "lua",
				filetypes = { "lua" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("lua", "lua_assignments")
		align_registry.mark_language_loaded("lua")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map("lua", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("lua_assignments"), {
			desc = lua_icon .. " Align Lua assignments",
		})

		keys.lang_map("lua", { "n", "x" }, "<leader>aT", align_registry.make_align_fn("lua_table"), {
			desc = lua_icon .. " Align Lua table fields",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Lua-specific
-- parts (servers, formatters, linters, parsers, DAP adapter).
--
-- Loading strategy:
-- │ Plugin                   │ How it lazy-loads for Lua              │
-- │ nvim-lspconfig           │ opts merge (lua_ls server added)       │
-- │ lazydev.nvim             │ ft = "lua" (true lazy load)            │
-- │ luvit-meta               │ lazy = true (loaded by lazydev)        │
-- │ mason.nvim               │ opts merge (tools → ensure_installed)  │
-- │ conform.nvim             │ opts merge (formatters_by_ft.lua)      │
-- │ nvim-lint                │ opts merge (linters_by_ft.lua)         │
-- │ nvim-treesitter          │ opts merge (parsers → ensure_installed)│
-- │ one-small-step-for-vimkind│ ft = "lua" (true lazy load)           │

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Lua
return {
	-- ── LSP SERVER (lua_ls) ────────────────────────────────────────────────
	-- sumneko/lua_ls: the standard Lua Language Server.
	-- Provides completions, diagnostics, go-to-definition, hover,
	-- rename, and inlay hints for Lua and Neovim-specific APIs.
	--
	-- Workspace library includes:
	--   • Neovim runtime (vim.*, vim.api.*, vim.fn.*)
	--   • User config directory (core.*, plugins.*, langs.*)
	--   • Plugin sources from lazy.nvim data directory
	--   • Dynamic types via lazydev.nvim (vim.uv, LazySpec, etc.)
	--
	-- Built-in formatting is DISABLED — stylua via conform.nvim
	-- is the authoritative formatter for this config.
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				lua_ls = {
					settings = {
						Lua = {
							runtime = {
								version = "LuaJIT",
								path = vim.split(package.path, ";"),
							},
							workspace = {
								checkThirdParty = false,
								library = {
									vim.fn.expand("$VIMRUNTIME/lua"),
									vim.fn.expand("$VIMRUNTIME/lua/vim"),
									vim.fn.expand("$VIMRUNTIME/lua/vim/lsp"),
									vim.fn.stdpath("config") .. "/lua",
									vim.fn.stdpath("config") .. "/lua/types.lua",
									vim.fn.stdpath("data") .. "/lazy",
								},
							},
							completion = {
								callSnippet = "Replace",
							},
							diagnostics = {
								disable = { "missing-fields" },
								globals = { "vim", "LazyVim", "NvimConfig" },
							},
							format = {
								enable = false,
							},
							hint = {
								enable = true,
								arrayIndex = "Disable",
								setType = true,
							},
							telemetry = {
								enable = false,
							},
						},
					},
				},
			},
		},
		init = function()
			-- ── Buffer-local options for Lua files ───────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "lua" },
				callback = function()
					local opt = vim.opt_local
					opt.wrap = false
					opt.colorcolumn = "120"
					opt.textwidth = 120
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = false
					opt.number = true
					opt.relativenumber = true
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99
				end,
			})
		end,
	},

	-- ── LAZYDEV (Neovim Lua types, docs, completion) ───────────────────────
	-- Provides Neovim-specific type annotations and completions
	-- for lua_ls. Dynamically injects type stubs for:
	--   • vim.uv (libuv bindings via luvit-meta)
	--   • LazySpec (lazy.nvim plugin spec types)
	--
	-- Loaded exclusively on ft = "lua" — zero cost for other filetypes.
	{
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				{ path = "lazy.nvim", words = { "LazySpec" } },
			},
		},
	},

	-- ── LUVIT-META (libuv type annotations) ────────────────────────────────
	-- Provides type definitions for the `vim.uv` namespace (libuv
	-- bindings). Loaded lazily by lazydev.nvim only when `vim.uv`
	-- is referenced in the current file.
	{
		"Bilal2453/luvit-meta",
		lazy = true,
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	-- Ensures Lua tooling is installed via Mason:
	--   • lua-language-server — sumneko Lua LSP (lua_ls)
	--   • stylua              — opinionated Lua formatter
	--   • selene              — Lua linter (stricter than lua_ls diagnostics)
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"stylua",
				"selene",
				"lua-language-server",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- stylua: opinionated Lua formatter (Rust-based, fast).
	-- Enforces consistent indentation (tabs), quote style, call
	-- parentheses, and line width. Configured via `.stylua.toml`.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				lua = { "stylua" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- selene: a blazing-fast Lua linter written in Rust.
	-- Catches bugs that lua_ls diagnostics miss: unused variables,
	-- shadowed variables, incorrect standard library usage, etc.
	-- Configured via `selene.toml` and `vim.toml` (for vim globals).
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				lua = { "selene" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- lua:    syntax highlighting, folding, text objects, indentation
	-- luadoc: LuaDoc comment parsing (@param, @return, @class, etc.)
	-- luap:   Lua pattern syntax highlighting in string.match/gsub/etc.
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"lua",
				"luadoc",
				"luap",
			},
		},
	},

	-- ── ONE-SMALL-STEP-FOR-VIMKIND (Neovim Lua debugger) ──────────────────
	-- Enables DAP-based debugging of Lua code running inside Neovim.
	-- The adapter (`nlua`) connects to the running Neovim instance
	-- as a debug server, allowing:
	--   • Breakpoints in any Lua file loaded by Neovim
	--   • Step into/over/out of function calls
	--   • Variable inspection and watch expressions
	--   • Evaluate Lua expressions in the debug console
	--
	-- Loaded exclusively on ft = "lua" — zero cost for other filetypes.
	{
		"jbyuki/one-small-step-for-vimkind",
		lazy = true,
		ft = { "lua" },
		dependencies = {
			"mfussenegger/nvim-dap",
		},
		config = function()
			local dap = require("dap")

			--- DAP adapter for Neovim Lua debugging.
			---
			--- Connects to the running Neovim instance as a debug server
			--- on localhost (configurable host/port).
			---
			---@param callback fun(adapter: table) DAP callback to receive adapter config
			---@param dap_config table DAP launch/attach configuration
			dap.adapters.nlua = function(callback, dap_config)
				callback({
					type = "server",
					host = dap_config.host or "127.0.0.1",
					port = dap_config.port or 8086,
				})
			end

			--- Default DAP configuration for Lua files.
			---
			--- Attaches to the running Neovim instance — the user must
			--- first call `require("osv").launch({ port = 8086 })` in
			--- the Neovim instance to start the debug server.
			dap.configurations.lua = {
				{
					type = "nlua",
					request = "attach",
					name = "Attach to running Neovim instance",
				},
			}
		end,
	},

	-- ── NEOTEST (Lua/Plenary adapter) ─────────────────────────────────
	{
		"nvim-neotest/neotest",
		optional = true,
		dependencies = {
			{ "nvim-neotest/neotest-plenary", lazy = true },
		},
		opts = function(_, opts)
			opts.adapters = opts.adapters or {}
			table.insert(opts.adapters, require("neotest-plenary"))
		end,
	},
}
