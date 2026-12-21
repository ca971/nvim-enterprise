---@file lua/users/namespace/templates.lua
---@description Template generators for new user namespace files.
---@module "users.namespace.templates"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(Namespace)
	-- TEMPLATE GENERATORS
	--
	-- Private methods that produce boilerplate file content for new
	-- namespaces. Each returns a string that is written to disk by create().
	--
	-- Templates include:
	--   _template_init()             → init.lua with setup() stub
	--   _template_settings(profile?) → settings.lua with profile overrides
	--   _template_keymaps()          → keymaps.lua with setup() stub
	--   _template_plugins()          → plugins/init.lua with examples

	--- Generate init.lua template content.
	---@return string content Template file content
	---@private
	function Namespace:_template_init()
		return string.format(
			[=[-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  User namespace: %s
-- ║  This file is loaded when this user is active.

local M = {}

--- Called after plugins are loaded when this user is active.
function M.setup()
  -- Add any post-plugin initialization here.
  -- Example: custom highlights, autocmds, etc.
end

return M
]=],
			self.name
		)
	end

	--- Generate settings.lua template content.
	---
	--- If a profile is specified, its settings are serialized as Lua
	--- code and embedded in the template. Otherwise, commented-out
	--- examples are provided.
	---@param profile_settings? table Profile settings table to embed
	---@return string content Template file content
	---@private
	function Namespace:_template_settings(profile_settings)
		local overrides = ""
		if profile_settings then
			-- ── Generate Lua code from profile settings ───────────────────
			local lines = {}
			for section, values in pairs(profile_settings) do
				if type(values) == "table" then
					lines[#lines + 1] = string.format("  %s = {", section)
					for k, v in pairs(values) do
						if type(v) == "string" then
							lines[#lines + 1] = string.format('    %s = "%s",', k, v)
						elseif type(v) == "table" then
							local items = {}
							for _, item in ipairs(v) do
								items[#items + 1] = string.format('"%s"', item)
							end
							lines[#lines + 1] = string.format("    %s = { %s },", k, table.concat(items, ", "))
						else
							lines[#lines + 1] = string.format("    %s = %s,", k, tostring(v))
						end
					end
					lines[#lines + 1] = "  },"
				end
			end
			overrides = table.concat(lines, "\n")
		end

		return string.format(
			[=[-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  User settings: %s
-- ║                                                                  ║
-- ║  These values are deep-merged over the root settings.lua.        ║
-- ║  Only include keys you want to override.                         ║

---@type NvimEnterpriseSettings
return {
%s
}
]=],
			self.name,
			overrides ~= "" and overrides
				or [[  -- Add your overrides here
  -- Example:
  -- ui = {
  --   colorscheme = "tokyonight",
  -- },]]
		)
	end

	--- Generate keymaps.lua template content.
	---@return string content Template file content
	---@private
	function Namespace:_template_keymaps()
		return string.format(
			[=[-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  User keymaps: %s
-- ║                                                                  ║
-- ║  Applied AFTER default keymaps. Can override or extend them.     ║

local M = {}

--- Set up user-specific key mappings.
function M.setup()
  -- local map = vim.keymap.set

  -- Example:
  -- map("n", "<leader>xx", function()
  --   vim.notify("Hello from %s!")
  -- end, { desc = "Custom greeting" })
end

return M
]=],
			self.name,
			self.name
		)
	end

	--- Generate plugins/init.lua template content.
	---@return string content Template file content
	---@private
	function Namespace:_template_plugins()
		return string.format(
			[=[-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  User plugins: %s
-- ║                                                                  ║
-- ║  Add custom lazy.nvim plugin specs here.                         ║
-- ║  These are loaded IN ADDITION to the default plugins.            ║
-- ║  To override a default plugin's config, use the same repo name. ║

return {
  -- Example: add a new plugin
  -- {
  --   "tpope/vim-fugitive",
  --   cmd = { "Git", "Gstatus", "Gblame" },
  -- },
}
]=],
			self.name
		)
	end
end
