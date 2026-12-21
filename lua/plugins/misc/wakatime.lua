---@file lua/plugins/misc/wakatime.lua
---@description WakaTime — automatic coding time tracking via the WakaTime service
---@module "plugins.misc.wakatime"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Settings singleton (plugins.wakatime.enabled)
---
---@see https://github.com/wakatime/vim-wakatime
---@see https://wakatime.com/dashboard
---
-- GUARD
--
-- Uses pcall for settings access — degrades gracefully during
-- bootstrap when core modules may not be available yet.
-- Disabled by default in settings (plugins.wakatime.enabled = false).

local settings_ok, settings = pcall(require, "core.settings")
if settings_ok and not settings:is_plugin_enabled("wakatime") then return {} end

-- PLUGIN SPEC

---@type lazy.PluginSpec
return {
	"wakatime/vim-wakatime",
	event = "VeryLazy",
	cmd = { "WakaTimeApiKey", "WakaTimeDebugEnable", "WakaTimeDebugDisable", "WakaTimeToday" },

	-- No keymaps — wakatime is a background service
	-- No opts — configured via :WakaTimeApiKey and ~/.wakatime.cfg
}
