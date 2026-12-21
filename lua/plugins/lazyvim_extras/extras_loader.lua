---@file lua/plugins/lazyvim_extras/extras_loader.lua
---@description ExtrasLoader — LazyVim dependency loader for extras compatibility layer
---@module "plugins.lazyvim_extras.extras_loader"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Settings singleton (lazyvim_extras.enabled)
---@see config.lazyvim_shim LazyVim global shim (created BEFORE lazy.setup)
---@see config.plugin_manager Plugin spec collector (handles actual extras imports)
---@see config.extras_browser Interactive extras toggle UI
---@see plugins.lazyvim_extras Extras subsystem entry point
---
---@see https://github.com/LazyVim/LazyVim
---
local settings = require("core.settings")

-- GUARD
--
-- Early return if LazyVim extras are disabled in settings.
-- No LazyVim dependency is added, saving clone time and disk space.

---@type table|boolean
local extras_enabled = settings:get("lazyvim_extras.enabled", false)

if not extras_enabled then return {} end

-- BOOTSTRAP DETECTION
--
-- Checks if the LazyVim directory exists on disk. On first launch
-- (bootstrap), the directory is missing and we use a minimal spec
-- to ensure a clean clone without attempting to reference LazyVim
-- config modules that don't exist yet.

---@diagnostic disable-next-line: undefined-field
local uv = vim.uv or vim.loop

---@type string Absolute path to the LazyVim installation directory
local lazyvim_path = vim.fn.stdpath("data") .. "/lazy/LazyVim"

---@type boolean Whether this is the first launch (LazyVim not yet cloned)
local is_bootstrap = not uv.fs_stat(lazyvim_path)

-- PLUGIN SPEC
--
-- Builds the LazyVim dependency spec. During bootstrap, opts is nil
-- (not present). After bootstrap, opts = {} allows configuration.

---@type lazy.PluginSpec
local lazyvim_spec = {
	"LazyVim/LazyVim",
	priority = 10000,
	lazy = false,
	-- opts is included only after bootstrap (LazyVim already cloned).
	-- During bootstrap, nil opts keeps the spec minimal for a clean clone.
	opts = not is_bootstrap and {} or nil,
}

return { lazyvim_spec }
