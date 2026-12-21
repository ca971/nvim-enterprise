---@file lua/langs/xml.lua
---@description XML — LSP, formatter, linter, treesitter & buffer-local keymaps
---@module "langs.xml"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see langs.html               HTML language support (related markup)
---@see langs.json               JSON language support (conversion target)
---
-- GUARD
--
-- Early return if XML support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("xml") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.xml.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers XML-specific alignment presets for mini.align:
-- • xml_attributes — align XML attributes on "="
--
-- Uses a guard (`is_language_loaded`) to prevent duplicate registration
-- when the module is re-sourced.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("xml") then
		---@type string Alignment preset icon from icons.file
		local xml_align_icon = icons.file.Xml

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			xml_attributes = {
				description = "Align XML attributes on '='",
				icon = xml_align_icon,
				split_pattern = "=",
				category = "data",
				lang = "xml",
				filetypes = { "xml" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("xml", "xml_attributes")
		align_registry.mark_language_loaded("xml")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map("xml", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("xml_attributes"), {
			desc = xml_align_icon .. "  Align XML attrs",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the XML-specific
-- parts (servers, formatters, parsers).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for XML                     │
-- │ nvim-lspconfig     │ opts merge (lemminx server added on require) │
-- │ mason.nvim         │ opts merge (tools added to ensure_installed) │
-- │ conform.nvim       │ opts merge (formatters_by_ft.xml/xsd/xsl/svg)│
-- │ nvim-treesitter    │ opts merge (parsers added to ensure_installed│
--
-- NOTE: No separate linter spec — lemminx provides real-time
-- diagnostics via LSP (validation, schema errors, well-formedness).

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for XML
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────────
	-- lemminx: Eclipse XML Language Server
	-- Provides completions, diagnostics, schema validation (XSD/DTD/RNG),
	-- code actions, hover, go-to-definition, and format capabilities.
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				lemminx = {
					settings = {
						xml = {
							catalogs = {},
							validation = {
								enabled = true,
								noGrammar = "hint",
								schema = { enabled = "always" },
							},
							format = {
								enabled = true,
								splitAttributes = false,
								joinCDATALines = false,
								joinContentLines = false,
								joinCommentLines = false,
								spaceBeforeEmptyCloseTag = true,
							},
							completion = {
								autoCloseTags = true,
							},
							codeLens = {
								enabled = true,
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
					xsd = "xml",
					xsl = "xml",
					xslt = "xml",
					wsdl = "xml",
					pom = "xml",
				},
				pattern = {
					[".*%.csproj$"] = "xml",
					[".*%.fsproj$"] = "xml",
					[".*%.props$"] = "xml",
					[".*%.targets$"] = "xml",
					[".*%.nuspec$"] = "xml",
				},
			})

			-- ── Buffer-local options for XML files ───────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "xml" },
				callback = function()
					local opt = vim.opt_local
					opt.wrap = false
					opt.colorcolumn = "120"
					opt.textwidth = 120
					opt.conceallevel = 0
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true
					opt.number = true
					opt.relativenumber = true
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99
					opt.commentstring = "<!-- %s -->"
				end,
			})
		end,
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	-- Ensures lemminx is installed via Mason. xmllint is expected to
	-- be available system-wide (libxml2-utils / libxml2).
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"lemminx",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- xmllint: libxml2 format utility for XML, XSD, XSL, and SVG files.
	-- Used for both pretty-printing (--format) and minification
	-- (--noblanks). Also serves as the conform.nvim formatter.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				xml = { "xmllint" },
				xsd = { "xmllint" },
				xsl = { "xmllint" },
				svg = { "xmllint" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- xml: syntax highlighting, folding, text objects
	-- dtd: Document Type Definition highlighting
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"xml",
				"dtd",
			},
		},
	},
}
