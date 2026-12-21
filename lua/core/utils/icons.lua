---@file lua/core/utils/icons.lua
---@description Extracted icon lookup and cache helpers.
---@module "core.utils.icons"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- ICON UTILITIES
	--
	-- Convenience API for accessing icons from core/icons.lua.
	-- Uses lazy-loading with a module-level cache to avoid circular
	-- dependencies at require time (utils is loaded before icons in
	-- some code paths). The cache is invalidated via icon_cache_clear().

	--- Icon module cache (lazy-loaded on first `icon()` call).
	---@type table|nil
	---@private
	M._icons_cache = nil

	--- Load and cache the icons module.
	---
	--- Uses `pcall(require, ...)` to avoid hard dependency — returns
	--- an empty table if `core.icons` is not yet available.
	---
	---@return table icons The cached icons module table
	---@private
	function M._get_icons()
		if not M._icons_cache then
			local ok, icons = pcall(require, "core.icons")
			if ok and type(icons) == "table" then
				M._icons_cache = icons
			else
				M._icons_cache = {}
			end
		end
		return M._icons_cache
	end

	--- Retrieve an icon by category and name, with optional spacing.
	---
	--- Supports multiple calling conventions:
	---
	--- ```lua
	--- -- Standard: category + name
	--- utils.icon("ui", "Check")                          --> "󰄬"
	--- utils.icon("diagnostics", "Error")                 --> ""
	---
	--- -- Dot-notation shorthand
	--- utils.icon("ui.Check")                             --> "󰄬"
	--- utils.icon("git.Branch")                           --> ""
	---
	--- -- With spacing
	--- utils.icon("ui", "Check", { after = true })        --> "󰄬 "
	--- utils.icon("ui", "Fire", true)                     --> "󰈸 "  (shorthand)
	--- utils.icon("ui", "Gear", { before = true })        --> " 󰒓"
	---
	--- -- Custom spacing strings
	--- utils.icon("ui", "Fire", { after = "  " })         --> "󰈸  "
	---
	--- -- Fallback for missing icons
	--- utils.icon("ui", "NonExistent", { fallback = "?" }) --> "?"
	---
	--- -- Nerd Font conditional
	--- utils.icon("ui", "Check", { nerd_only = true, fallback = "[x]" })
	--- ```
	---
	---@param category string Icon category or dot-path (e.g. `"ui"` or `"ui.Check"`)
	---@param name? string Icon name within the category (optional if using dot-path)
	---@param opts? table|boolean Options table, or `true` as shorthand for `{ after = true }`
	---@return string|table icon The icon glyph with optional spacing (or table for borders)
	function M.icon(category, name, opts)
		-- ── Normalize arguments ──────────────────────────────────────────
		-- Handle dot-notation: icon("ui.Check") or icon("ui.Check", { after = true })
		if type(category) == "string" and category:find("%.") then
			local dot_pos = category:find("%.")
			local parsed_cat = category:sub(1, dot_pos - 1)
			local parsed_name = category:sub(dot_pos + 1)
			-- Shift arguments: name becomes opts
			if type(name) == "table" or type(name) == "boolean" then opts = name end
			category = parsed_cat
			name = parsed_name
		end

		-- Handle boolean shorthand: icon("ui", "Check", true) → { after = true }
		if opts == true then
			opts = { after = true }
		elseif opts == false or opts == nil then
			opts = {}
		end

		-- ── Validate ─────────────────────────────────────────────────────
		if type(category) ~= "string" or type(name) ~= "string" then return opts.fallback or "" end

		-- ── Nerd Font check ──────────────────────────────────────────────
		if opts.nerd_only then
			local platform_ok, platform = pcall(require, "core.platform")
			local has_nerd = true
			if platform_ok then has_nerd = platform.has_nerd_font ~= false end
			if not has_nerd then return opts.fallback or "" end
		end

		-- ── Lookup ───────────────────────────────────────────────────────
		local icons = M._get_icons()
		local cat = icons[category]

		if type(cat) ~= "table" then return opts.fallback or "" end

		local glyph = cat[name]

		if glyph == nil then
			-- Case-insensitive fallback search
			local name_lower = name:lower()
			for k, v in pairs(cat) do
				if k:lower() == name_lower then
					glyph = v
					break
				end
			end
		end

		if glyph == nil then return opts.fallback or "" end

		-- Handle table values (e.g., borders.Rounded is a list)
		if type(glyph) == "table" then return glyph end

		-- ── Apply spacing ────────────────────────────────────────────────
		local before_str = ""
		local after_str = ""

		if opts.before then
			before_str = type(opts.before) == "string" and opts.before --[[@as string]] or " "
		end

		if opts.after then
			after_str = type(opts.after) == "string" and opts.after --[[@as string]] or " "
		end

		return before_str .. glyph .. after_str
	end

	--- Retrieve a full icon category table.
	---
	--- ```lua
	--- utils.icon_category("diagnostics")  --> { Error = "", Warn = "", ... }
	--- ```
	---
	---@param category string Category name (e.g. `"diagnostics"`, `"git"`, `"ui"`)
	---@return table<string, string> icons Map of name → glyph (empty table if not found)
	function M.icon_category(category)
		local icons = M._get_icons()
		local cat = icons[category]
		if type(cat) == "table" then return cat end
		return {}
	end

	--- List all available icon category names (sorted).
	---
	--- Excludes internal fields (prefixed with `_`).
	---
	--- ```lua
	--- utils.icon_categories()  --> { "app", "arrows", "borders", "dap", ... }
	--- ```
	---
	---@return string[] categories Sorted list of category names
	function M.icon_categories()
		local icons = M._get_icons()
		local categories = {}
		for k, v in pairs(icons) do
			if type(v) == "table" and not k:match("^_") then categories[#categories + 1] = k end
		end
		table.sort(categories)
		return categories
	end

	--- List all icon names within a category (sorted).
	---
	--- ```lua
	--- utils.icon_names("diagnostics")  --> { "Error", "Hint", "Info", "Warn" }
	--- ```
	---
	---@param category string Category name
	---@return string[] names Sorted list of icon names
	function M.icon_names(category)
		local cat = M.icon_category(category)
		local names = {}
		for k in pairs(cat) do
			names[#names + 1] = k
		end
		table.sort(names)
		return names
	end

	--- Search for an icon by name across all categories.
	---
	--- Returns the first match found. Case-insensitive by default.
	---
	--- ```lua
	--- utils.icon_search("Check")
	--- --> { category = "ui", name = "Check", glyph = "󰄬" }
	--- ```
	---
	---@param name string Icon name to search for
	---@param case_sensitive? boolean Use case-sensitive matching (default: `false`)
	---@return table|nil result `{ category: string, name: string, glyph: string }` or `nil`
	function M.icon_search(name, case_sensitive)
		local icons = M._get_icons()
		local search_name = case_sensitive and name or name:lower()

		for cat_name, cat in pairs(icons) do
			if type(cat) == "table" and not cat_name:match("^_") then
				for icon_name, glyph in pairs(cat) do
					local compare = case_sensitive and icon_name or icon_name:lower()
					if compare == search_name then
						return {
							category = cat_name,
							name = icon_name,
							glyph = glyph,
						}
					end
				end
			end
		end
		return nil
	end

	--- Search for all icons matching a Lua pattern across all categories.
	---
	--- ```lua
	--- utils.icon_find("arrow")
	--- --> { { category="arrows", name="ArrowDown", glyph="" }, ... }
	--- ```
	---
	---@param pattern string Lua pattern to match icon names
	---@param case_sensitive? boolean Use case-sensitive matching (default: `false`)
	---@return table[] results Sorted list of `{ category, name, glyph }` tables
	function M.icon_find(pattern, case_sensitive)
		local icons = M._get_icons()
		local results = {}
		local search_pattern = case_sensitive and pattern or pattern:lower()

		for cat_name, cat in pairs(icons) do
			if type(cat) == "table" and not cat_name:match("^_") then
				for icon_name, glyph in pairs(cat) do
					if type(glyph) == "string" then
						local compare = case_sensitive and icon_name or icon_name:lower()
						if compare:match(search_pattern) then
							results[#results + 1] = {
								category = cat_name,
								name = icon_name,
								glyph = glyph,
							}
						end
					end
				end
			end
		end

		table.sort(results, function(a, b)
			if a.category ~= b.category then return a.category < b.category end
			return a.name < b.name
		end)

		return results
	end

	--- Build a formatted icon + label string.
	---
	--- Convenience wrapper for the common `"icon separator label"` pattern.
	---
	--- ```lua
	--- utils.icon_label("ui", "Rocket", "Deploy")        --> "󰓅 Deploy"
	--- utils.icon_label("git", "Branch", "main", " → ")  --> " → main"
	--- ```
	---
	---@param category string Icon category
	---@param name string Icon name
	---@param label string Text label to display after the icon
	---@param separator? string Separator between icon and label (default: `" "`)
	---@return string formatted Icon + separator + label (just label if icon not found)
	function M.icon_label(category, name, label, separator)
		separator = separator or " "
		local glyph = M.icon(category, name)
		if glyph == "" then return label end
		return glyph .. separator .. label
	end

	--- Invalidate the icon cache.
	---
	--- Call after hot-reloading `core/icons.lua` to force a fresh
	--- `require()` on the next `icon()` call.
	function M.icon_cache_clear()
		M._icons_cache = nil
		-- Also clear from package.loaded so next require gets fresh data
		package.loaded["core.icons"] = nil
	end
end
