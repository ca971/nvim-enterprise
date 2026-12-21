---@file lua/langs/csv.lua
---@description CSV / TSV / PSV — Tabular data viewing, alignment, sorting, conversion
---@module "langs.csv"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.csv`, `file.Csv`, `ui`, `diagnostics`)
---@see core.mini-align-registry   Alignment preset registration for CSV columns
---@see langs.json                 JSON support (conversion target from CSV)
---@see langs.markdown             Markdown support (table conversion target)
---
-- GUARD
--
-- Early return if CSV support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("csv") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

require("langs.csv.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers CSV-specific alignment presets when mini.align is available.
-- Loaded once per session (guarded by is_language_loaded).
--
-- Preset: csv_columns — align CSV fields on the comma delimiter.
-- For more advanced alignment, use the built-in <leader>la keymap
-- which respects quoted fields and multi-character delimiters.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("csv") then
		---@type string Alignment preset icon from icons.file
		local align_icon = icons.file.Csv

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			csv_columns = {
				description = "Align CSV column data on ','",
				icon = align_icon,
				split_pattern = ",",
				category = "data",
				lang = "csv",
				filetypes = { "csv" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("csv", "csv_columns")
		align_registry.mark_language_loaded("csv")

		-- ── Alignment keymap ─────────────────────────────────────────
		keys.lang_map("csv", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("csv_columns"), {
			desc = align_icon .. "  Align CSV columns",
		})
	end
end

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations.
--
-- NOTE: This module does not configure an LSP server, formatter, or
-- linter — CSV is a data format, not a programming language. The
-- nvim-lspconfig entry is used solely for filetype detection and
-- buffer option registration.
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for CSV                    │
-- │ nvim-lspconfig     │ init only (filetype + buffer opts, no LSP)  │
-- │ rainbow_csv        │ ft = "csv" (true lazy load)                  │
-- │ nvim-treesitter    │ opts merge (csv parser to ensure_installed)  │

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for CSV
return {
	-- ── FILETYPE DETECTION & BUFFER OPTIONS ────────────────────────────
	-- No LSP server is configured — this entry is used solely for
	-- filetype registration and buffer option setup.
	--
	-- Filetype mapping:
	-- • .csv → csv (Comma-Separated Values)
	-- • .tsv → csv (Tab-Separated Values, same parsing logic)
	-- • .psv → csv (Pipe-Separated Values)
	--
	-- Buffer options are optimized for tabular data viewing:
	-- • wrap=false + sidescroll/sidescrolloff for horizontal navigation
	-- • relativenumber=false for absolute row references
	-- • cursorline=true for row tracking
	-- • expandtab=false to preserve TAB delimiters in TSV files
	{
		"neovim/nvim-lspconfig",
		init = function()
			-- ── Filetype detection ──────────────────────────────────
			vim.filetype.add({
				extension = {
					csv = "csv",
					tsv = "csv",
					psv = "csv",
				},
			})

			-- ── Buffer-local options for CSV files ────────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "csv" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout (horizontal scrolling) ─────────────────
					opt.wrap = false
					opt.sidescroll = 5
					opt.sidescrolloff = 10

					-- ── Line numbers (absolute for row reference) ─────
					opt.number = true
					opt.relativenumber = false
					opt.cursorline = true

					-- ── Tabs (preserve TSV delimiters) ────────────────
					opt.tabstop = 4
					opt.shiftwidth = 4
					opt.expandtab = false
				end,
				desc = "NvimEnterprise: CSV buffer options",
			})
		end,
	},

	-- ── RAINBOW CSV ────────────────────────────────────────────────────
	-- rainbow_csv: per-column syntax highlighting and RBQL query engine.
	-- Each column gets a distinct color for visual identification.
	--
	-- Configuration (via vim.g global variables):
	-- • rbql_with_headers = 1 — treat first row as column headers
	-- • rainbow_csv_autodetect = 1 — auto-detect delimiter on file open
	--
	-- RBQL commands: :RainbowQuery, :RainbowDelim, :NoRainbowDelim
	{
		"mechatroner/rainbow_csv",
		ft = { "csv" },
		init = function()
			-- Must be set before the plugin loads (hence init, not config)
			vim.g.rbql_with_headers = 1
			vim.g.rainbow_csv_autodetect = 1
		end,
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────
	-- csv: basic syntax highlighting and folding for CSV files.
	-- Complements rainbow_csv's column-based coloring.
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"csv",
			},
		},
	},
}
