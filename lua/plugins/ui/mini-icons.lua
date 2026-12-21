---@file lua/plugins/ui/mini-icons.lua
---@description mini.nvim monorepo — sole icon provider + module host
---@module "plugins.ui.mini-icons"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.icons Central icon definitions (glyphs)
---@see plugins.editor.mini Core editing modules (ai, pairs, surround, etc.)
---@see plugins.editor.mini-align Alignment module (separate config)
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("mini_icons") then return {} end

return {
	"echasnovski/mini.nvim",
	version = false,
	lazy = true,

	specs = {
		{ "nvim-tree/nvim-web-devicons", enabled = false, optional = true },
	},

	---@param _ table Plugin spec (unused)
	---@param opts table Resolved options (unused, setup below)
	config = function(_, opts)
		require("mini.icons").setup({
			file = {
				[".keep"] = { glyph = "󰊢", hl = "MiniIconsGrey" },
				["devcontainer.json"] = { glyph = "", hl = "MiniIconsAzure" },
			},
			filetype = {
				dotenv = { glyph = "", hl = "MiniIconsYellow" },
			},
		})
	end,

	-- INIT — package.preload mock (runs before plugin loads)
	--
	-- Intercepts require("nvim-web-devicons") from ANY plugin and
	-- redirects to mini.icons' compatibility layer. This is the
	-- runtime counterpart to the specs block above:
	--
	--   specs  → prevents installation/loading by lazy.nvim
	--   mock   → prevents runtime errors from require() calls
	--
	-- Why package.preload and not package.loaded?
	-- • package.preload is a function — mini.icons loads ONLY when
	--   the first require() call happens (true lazy loading)
	-- • package.loaded would require mini.icons to be already loaded
	--
	-- The mock is idempotent: subsequent require() calls return
	-- the cached module from package.loaded automatically.
	init = function()
		---@diagnostic disable-next-line: duplicate-set-field
		package.preload["nvim-web-devicons"] = function()
			require("mini.icons").mock_nvim_web_devicons()
			return package.loaded["nvim-web-devicons"]
		end
	end,
}
