---@file lua/plugins/editor/mini-surround.lua
---@description mini.surround — fast surround operations (add, delete, replace, find)
---@module "plugins.editor.mini-surround"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see plugins.editor.mini-ai     Text objects (complementary)
---@see plugins.editor.mini-pairs  Auto-pairing (sibling mini config)
---@see https://github.com/echasnovski/mini.surround
---
-- GUARD
local settings = require("core.settings")
if not settings:is_plugin_enabled("mini_surround") then return {} end

-- IMPORTS
---@type Icons
local icons = require("core.icons")

-- PLUGIN SPEC

---@type lazy.PluginSpec
return {
	"echasnovski/mini.surround",

	-- stylua: ignore
	keys = {
		{ "gsa", mode = { "n", "v" }, desc = icons.ui.Code   .. " Add surrounding" },
		{ "gsd",                       desc = icons.ui.Code   .. " Delete surrounding" },
		{ "gsr",                       desc = icons.ui.Pencil .. " Replace surrounding" },
		{ "gsf",                       desc = icons.ui.Search .. " Find right surrounding" },
		{ "gsF",                       desc = icons.ui.Search .. " Find left surrounding" },
		{ "gsh",                       desc = icons.ui.Code   .. " Highlight surrounding" },
		{ "gsn",                       desc = icons.ui.Code   .. " Update n_lines scope" },
	},

	opts = {
		-- ── Mappings ─────────────────────────────────────────────────
		-- gs prefix keeps s/S free for flash.nvim
		mappings = {
			add = "gsa",
			delete = "gsd",
			find = "gsf",
			find_left = "gsF",
			highlight = "gsh",
			replace = "gsr",
			update_n_lines = "gsn",
			suffix_last = "l",
			suffix_next = "n",
		},

		-- ── Behavior ─────────────────────────────────────────────────
		n_lines = 50,
		respect_selection_type = false,
		custom_surroundings = nil,
		highlight_duration = 500,
		search_method = "cover",
	},
}
