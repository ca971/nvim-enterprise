---@file lua/plugins/editor/mini-align.lua
---@description Mini.align — enterprise-grade text alignment with registry, presets & Telescope picker
---@module "plugins.editor.mini-align"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.mini-align-registry  Alignment preset registration system (central API)
---@see core.keymaps               Keymap API used for generic alignment mappings
---@see core.icons                 Shared icon definitions for UI consistency
---@see langs.*                    Each lang module registers its own presets via the registry
---
---@see https://github.com/echasnovski/mini.nvim
---
-- GUARD
--
-- Early return if mini.align is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_plugin_enabled("mini_align") then return {} end

-- IMPORTS

---@type Icons
local icons = require("core.icons")

local core = require("plugins.editor.mini-align.core")
local apply_highlights = core.apply_highlights
local get_mini_align = core.get_mini_align
local notify = core.notify
local register_which_key_group = core.register_which_key_group
local setup_keymaps = core.setup_keymaps

local commands = require("plugins.editor.mini-align.commands")
local export_lualine_component = commands.export_lualine_component
local setup_autocommands = commands.setup_autocommands
local setup_user_commands = commands.setup_user_commands

-- LAZY.NVIM PLUGIN SPEC
--
-- Loading strategy:
-- │ Trigger            │ Details                                      │
-- │ event              │ BufReadPost, BufNewFile, VeryLazy            │
-- │                    │ (loads early so `ga`/`gA` are always ready)  │
-- │ dependencies       │ telescope.nvim (optional, for preset picker) │
-- │                    │ which-key.nvim (optional, for group label)   │

---@type lazy.PluginSpec[]
return {
	{
		"echasnovski/mini.nvim",
		name = "mini.align",
		version = false,

		-- LAZY LOADING STRATEGY
		--
		-- Event-based loading ensures `ga` / `gA` are available as
		-- soon as any buffer is opened. Cannot use keys-only because
		-- mini.align's `ga`/`gA` mappings are set during setup().
		event = { "BufReadPost", "BufNewFile", "VeryLazy" },

		dependencies = {
			{ "nvim-telescope/telescope.nvim", optional = true },
			{ "folke/which-key.nvim", optional = true },
		},

		-- CONFIG
		--
		-- Setup order:
		-- 1. Apply theme-adaptive highlights
		-- 2. Configure mini.align with modifiers and options
		-- 3. Register which-key group
		-- 4. Setup generic keymaps
		-- 5. Setup autocommands (colorscheme, visual hints)
		-- 6. Register user commands
		-- 7. Export lualine component
		config = function()
			-- ── 1. Highlights ────────────────────────────────────────
			apply_highlights()

			-- ── 2. Mini.align setup ──────────────────────────────────
			require("mini.align").setup({
				-- Core mappings (NOT remapped — these are standard mini.align)
				mappings = {
					start = "ga",
					start_with_preview = "gA",
				},

				-- ── Interactive modifiers ────────────────────────
				-- These keys are active AFTER pressing `ga` or `gA`,
				-- while the alignment operation is pending.
				modifiers = {
					-- Change split pattern interactively
					["s"] = function(_, opts)
						local input = MiniAlign.user_input(icons.ui.Search .. "  Split pattern: ")
						if input == nil then return end
						opts.split_pattern = input
					end,

					-- Cycle justification: left → right → center → none → left
					["j"] = function(_, opts)
						---@type table<string, string>
						local cycle = { left = "right", right = "center", center = "none", none = "left" }
						opts.justify_side = cycle[opts.justify_side] or "left"
						---@type table<string, string>
						local icon_map = {
							left = icons.ui.BoldArrowLeft,
							right = icons.ui.BoldArrowRight,
							center = "|",
							none = icons.ui.Close,
						}
						notify(
							string.format("Justification -> %s  %s", icon_map[opts.justify_side] or "?", opts.justify_side),
							vim.log.levels.INFO,
							icons.ui.Pencil
						)
					end,

					-- Add trim whitespace step
					["t"] = function(steps)
						local ma = get_mini_align()
						if not ma then return end
						table.insert(steps.pre_justify, ma.gen_step.trim())
						notify("Trim whitespace enabled", vim.log.levels.INFO, icons.ui.BoldClose)
					end,

					-- Add pair parts step
					["p"] = function(steps)
						local ma = get_mini_align()
						if not ma then return end
						table.insert(steps.pre_justify, ma.gen_step.pair())
						notify("Pair parts enabled", vim.log.levels.INFO, icons.ui.Code)
					end,

					-- Add filter lines step (Lua pattern)
					["f"] = function(steps)
						local input = MiniAlign.user_input(icons.ui.Search .. "  Filter (Lua pattern): ")
						if not input or input == "" then return end
						local ma = get_mini_align()
						if not ma then return end
						table.insert(steps.pre_justify, ma.gen_step.filter(input))
						notify(string.format("Filter: %s", input), vim.log.levels.INFO, icons.ui.Search)
					end,

					-- Add ignore split pattern step
					["i"] = function(steps)
						local input = MiniAlign.user_input(icons.ui.Search .. "  Ignore split pattern: ")
						if not input or input == "" then return end
						local ma = get_mini_align()
						if not ma then return end
						table.insert(steps.pre_justify, ma.gen_step.ignore_split({ input }))
						notify(string.format("Ignoring '%s' in split", input), vim.log.levels.INFO, icons.diagnostics.Info)
					end,

					-- Add merge delimiter step
					["m"] = function(steps)
						local input = MiniAlign.user_input(icons.ui.Pencil .. "  Merge delimiter: ")
						if input == nil then return end
						local ma = get_mini_align()
						if not ma then return end
						table.insert(steps.pre_justify, ma.gen_step.merge(input))
						notify(string.format("Merge delimiter: '%s'", input), vim.log.levels.INFO, icons.ui.Code)
					end,

					-- Remove last modifier (backspace)
					["\b"] = function(steps)
						if #steps.pre_justify > 0 then
							table.remove(steps.pre_justify)
							notify("Last modifier removed", vim.log.levels.WARN, icons.ui.BoldClose)
						end
					end,
				},

				-- ── Default options ──────────────────────────────
				options = {
					split_pattern = "",
					justify_side = "left",
					merge_delimiter = "",
				},

				-- ── Pipeline steps ──────────────────────────────
				steps = {
					pre_split = {},
					split = nil,
					pre_justify = {},
					justify = nil,
					pre_merge = {},
					merge = nil,
				},

				silent = false,
			})

			-- ── 3–7. Post-setup initialization ───────────────────────
			register_which_key_group()
			setup_keymaps()
			setup_autocommands()
			setup_user_commands()
			export_lualine_component()
		end,
	},
}
