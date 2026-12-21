---@file lua/langs/terraform.lua
---@description Terraform / OpenTofu — LSP, formatter, linter, treesitter & buffer-local keymaps
---@module "langs.terraform"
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
---@see langs.ruby               Ruby language support (same architecture)
---
-- GUARD
--
-- Early return if Terraform support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("terraform") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.terraform.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers Terraform-specific alignment presets for mini.align:
-- • terraform_attrs — align resource attribute assignments on "="
--
-- Applied to both terraform and hcl filetypes.
-- Uses a guard (`is_language_loaded`) to prevent duplicate registration
-- when the module is re-sourced.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("terraform") then
		---@type string Alignment preset icon from icons.dev
		local tf_align_icon = icons.dev.Terraform

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			terraform_attrs = {
				description = "Align Terraform resource attributes on '='",
				icon = tf_align_icon,
				split_pattern = "=",
				category = "devops",
				lang = "terraform",
				filetypes = { "terraform", "hcl" },
			},
		})

		-- ── Set default filetype mappings ─────────────────────────────
		align_registry.set_ft_mapping("terraform", "terraform_attrs")
		align_registry.set_ft_mapping("hcl", "terraform_attrs")
		align_registry.mark_language_loaded("terraform")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map({ "terraform", "hcl" }, { "n", "x" }, "<leader>aL", align_registry.make_align_fn("terraform_attrs"), {
			desc = tf_align_icon .. "  Align Terraform attrs",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Terraform-specific
-- parts (servers, formatters, linters, parsers).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for Terraform              │
-- │ nvim-lspconfig     │ opts merge (terraformls server, NO init)    │
-- │ mason.nvim         │ opts merge (terraform-ls + tflint ensured)  │
-- │ conform.nvim       │ opts merge (terraform_fmt for 3 filetypes)  │
-- │ nvim-lint          │ opts merge (tflint for terraform)           │
-- │ nvim-treesitter    │ opts merge (terraform + hcl parsers)        │
--
-- Design note:
-- • Filetype detection and buffer options are NOT in the lspconfig
--   init() — they are registered at the top level of this module to
--   guarantee execution before any FileType event fires, regardless
--   of lazy.nvim's plugin initialization order.
-- • The lspconfig spec uses opts-only (no init function) because
--   all init-time work is done at the top level.

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Terraform
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────────
	-- terraformls: HashiCorp Terraform Language Server (completions,
	-- diagnostics, hover, go-to-definition, formatting).
	-- NOTE: opts only — no init() (filetype detection is top-level).
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				terraformls = {},
			},
		},
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	-- Ensures terraform-ls and tflint are installed via Mason.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"terraform-ls",
				"tflint",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- terraform_fmt: built-in HCL formatter for all Terraform filetypes.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				terraform = { "terraform_fmt" },
				["terraform-vars"] = { "terraform_fmt" },
				hcl = { "terraform_fmt" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- tflint: Terraform linter (provider-specific rules, best practices).
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				terraform = { "tflint" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- terraform: HCL syntax highlighting, folding, indentation
	-- hcl:       generic HCL files (.hcl, .terraformrc, etc.)
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"terraform",
				"hcl",
			},
		},
	},
}
