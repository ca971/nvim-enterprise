---@description Utils — pure utility functions for table manipulation, string ops, file I/O, async helpers, and more
---@module "core.utils"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Settings uses deep_merge, tbl_get, tbl_set, read_file, write_file
---@see core.security Security uses file_exists, starts_with, safe_require, tbl_get
---@see core.secrets Secrets uses file I/O utilities for .env parsing
---@see core.logger Logger uses string formatting utilities
---@see core.platform Platform uses has_executable, path utilities
---@see core.icons Icons module accessed via icon() helper and cache system
---
---@class Utils
local M = {}

-- COMPATIBILITY SHIMS
--
-- Bridges API differences between Neovim versions. Uses the native
-- implementation when available, falls back to a pure Lua polyfill.

--- Check if a table is a list (sequential integer keys starting at 1).
---
--- Uses `vim.islist` (Neovim 0.10+), falls back to a pure Lua
--- implementation for older versions.
---
---@type fun(t: any): boolean
M.is_list = vim.islist
	or function(t)
		if type(t) ~= "table" then return false end
		local i = 0
		for _ in pairs(t) do
			i = i + 1
			if t[i] == nil then return false end
		end
		return true
	end

require("core.utils.tables")(M)
require("core.utils.strings")(M)
require("core.utils.files")(M)
require("core.utils.runtime")(M)
require("core.utils.icons")(M)
require("core.utils.validation")(M)
require("core.utils.misc")(M)

return M
