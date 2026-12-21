---@file lua/plugins/misc/vim-startuptime.lua
---@description StartupTime — Neovim boot performance profiler with multi-sample averaging
---@module "plugins.misc.vim-startuptime"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Settings singleton (plugins.startuptime.enabled)
---
---@see https://github.com/dstein64/vim-startuptime
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("startuptime") then return {} end

---@type lazy.PluginSpec
return {
	"dstein64/vim-startuptime",
	cmd = "StartupTime",

	-- INIT — vim.g variables must be set BEFORE the plugin loads
	--
	-- vim.g.startuptime_tries is read by the plugin when :StartupTime
	-- executes. Setting it in init (not config) ensures the value is
	-- available regardless of load timing.

	init = function()
		vim.g.startuptime_tries = 10
	end,
}
