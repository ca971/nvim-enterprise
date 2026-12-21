---@file lua/users/init.lua
---@description Active user loader — loads user settings, keymaps, plugins and customizations after core setup
---@module "users"
---@author ca971
---@license MIT
---@version 1.1.0
---@since 2026-01
---
---@see users.namespace      Namespace resolution and file loading
---@see users.user_manager   User CRUD, switching, and lifecycle management
---@see core.settings        Active user detection (`active_user` key)
---@see core.logger          Structured logging for user loading events
---
-- IMPORTS

local Namespace = require("users.namespace")
local Logger = require("core.logger")

---@type Logger
local log = Logger:for_module("users")

-- MODULE

local M = {}

--- Load the active user's customizations.
---
--- Called **after** lazy.nvim has loaded all plugins. This ensures that
--- user keymaps can safely reference plugin commands and that user init
--- code can configure plugins that are already available.
---
--- Loading order (each step is optional — missing files are skipped):
--- 1. `settings.lua` — merged into `core/settings` (overrides defaults)
--- 2. `keymaps.lua`  — applied after default keymaps (can shadow them)
--- 3. `plugins/`     — user plugin specs already merged by lazy.nvim
--- 4. `init.lua`     — final post-plugin customization (runs last)
---
--- ```lua
--- -- Called from your top-level init.lua:
--- require("users").setup()
--- ```
function M.setup()
	local settings = require("core.settings")

	---@type string
	local active_user = settings:get("active_user", "default")

	---@type Namespace
	local ns = Namespace:new(active_user)

	-- ── Guard: namespace must exist ──────────────────────────────────
	if not ns:exists() then
		log:debug("User namespace '%s' does not exist — skipping", active_user)
		return
	end

	-- ── 1. Load user settings (overrides core/settings defaults) ─────
	ns:load_settings()

	-- ── 2. Load user keymaps (applied after default keymaps) ─────────
	ns:load_keymaps()

	-- ── 3. User plugins are loaded by lazy.nvim via plugin spec ──────
	-- User plugin specs in users/<name>/plugins/init.lua are
	-- discovered by lazy.nvim's import mechanism — no manual
	-- loading needed here. This comment documents the ordering.

	-- ── 4. Load user init (post-plugin customization, runs last) ─────
	ns:load_init()

	log:info("Loaded user customizations for '%s'", active_user)
end

return M
