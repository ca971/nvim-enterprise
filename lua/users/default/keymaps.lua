---@file lua/users/default/keymaps.lua
---@description Default user keymaps — applied after core keymaps
---@module "users.default.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.keymaps        Base keymap definitions and M.map() conflict detection API
---@see users.namespace     Namespace loader that calls M.setup()
---@see users.init          User loading orchestration
---
-- MODULE

local M = {}

--- Set up user-specific key mappings.
---
--- Called by `users/namespace.lua` after core keymaps have been loaded.
--- The default user uses all keymaps from `core/keymaps.lua` unchanged.
---
--- **Important:** Always use `require("core.keymaps").map()` instead of
--- `vim.keymap.set()` to ensure conflict detection and registry tracking.
---
--- Add additional or overriding keymaps here:
---
--- ```lua
--- function M.setup()
---   local keys = require("core.keymaps")
---
---   -- This will warn if <leader>xx is already taken by another module
---   keys.map("n", "<leader>xx", function()
---     vim.notify("Hello from default user!")
---   end, { desc = "Custom greeting" }, "user.default")
--- end
--- ```
function M.setup()
	-- The default user inherits all core keymaps unchanged.
	-- Uncomment below to add user-specific keymaps:
	--
	-- local keys = require("core.keymaps")
	--
	-- keys.map("n", "<leader>xx", function()
	--   vim.notify("Hello from default user!")
	-- end, { desc = "Custom greeting" }, "user.default")
end

return M
