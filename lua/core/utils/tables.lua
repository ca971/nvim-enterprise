---@file lua/core/utils/tables.lua
---@description Extracted table manipulation and deep-merge helpers.
---@module "core.utils.tables"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- TABLE UTILITIES
	--
	-- Core table manipulation functions used throughout the config.
	-- All functions are nil-safe: passing non-table values returns
	-- sensible defaults instead of throwing errors.
	--
	-- Key design choice: deep_merge() REPLACES lists rather than
	-- element-merging them. This is intentional for settings override
	-- semantics — if a user specifies languages.enabled = {"python"},
	-- it should replace the default list, not append to it.

	--- Deep-merge `override` into `base` (non-destructive).
	---
	--- Creates a new table with all keys from both inputs. When both
	--- values are dict-like tables, they are recursively merged.
	--- Lists (integer-indexed tables) are REPLACED, not merged.
	---
	--- ```lua
	--- local base = { ui = { theme = "dark", font_size = 14 }, plugins = { "a" } }
	--- local over = { ui = { font_size = 16 }, plugins = { "b" } }
	--- utils.deep_merge(base, over)
	--- --> { ui = { theme = "dark", font_size = 16 }, plugins = { "b" } }
	--- ```
	---
	---@param base table Base table (not modified)
	---@param override table Override table (values win on conflict)
	---@return table merged New deep-merged table
	function M.deep_merge(base, override)
		if type(base) ~= "table" or type(override) ~= "table" then return override end
		local result = vim.deepcopy(base)
		for k, v in pairs(override) do
			if type(v) == "table" and type(result[k]) == "table" and not M.is_list(v) then
				result[k] = M.deep_merge(result[k], v)
			else
				result[k] = vim.deepcopy(v)
			end
		end
		return result
	end

	--- Deep-equal comparison of two values.
	---
	--- Recursively compares tables by value (not reference). Non-table
	--- values are compared with `==`. Both key sets must match exactly.
	---
	--- ```lua
	--- utils.deep_equal({ a = { b = 1 } }, { a = { b = 1 } })  --> true
	--- utils.deep_equal({ a = 1 }, { a = 1, b = 2 })            --> false
	--- ```
	---
	---@param a any First value
	---@param b any Second value
	---@return boolean equal `true` if values are deeply equal
	function M.deep_equal(a, b)
		if type(a) ~= type(b) then return false end
		if type(a) ~= "table" then return a == b end
		-- Check all keys in a exist in b with same value
		for k, v in pairs(a) do
			if not M.deep_equal(v, b[k]) then return false end
		end
		-- Check b doesn't have extra keys
		for k in pairs(b) do
			if a[k] == nil then return false end
		end
		return true
	end

	--- Get a nested value from a table using dot-notation.
	---
	--- Traverses the table following each key segment. Returns `nil`
	--- if any segment along the path is not a table or is missing.
	---
	--- ```lua
	--- utils.tbl_get({ a = { b = { c = 42 } } }, "a.b.c")  --> 42
	--- utils.tbl_get({ a = 1 }, "a.b.c")                    --> nil
	--- ```
	---
	---@param tbl table Table to traverse
	---@param path string Dot-separated key path (e.g. `"a.b.c"`)
	---@return any|nil value The value at the path, or `nil` if not found
	function M.tbl_get(tbl, path)
		if type(tbl) ~= "table" then return nil end
		local keys = vim.split(path, ".", { plain = true })
		local current = tbl
		for _, key in ipairs(keys) do
			if type(current) ~= "table" then return nil end
			current = current[key]
		end
		return current
	end

	--- Set a nested value in a table using dot-notation.
	---
	--- Creates intermediate tables as needed. Overwrites non-table
	--- intermediates silently.
	---
	--- ```lua
	--- local t = {}
	--- utils.tbl_set(t, "a.b.c", 42)  --> t = { a = { b = { c = 42 } } }
	--- ```
	---
	---@param tbl table Table to modify (mutated in place)
	---@param path string Dot-separated key path
	---@param value any Value to set at the path
	function M.tbl_set(tbl, path, value)
		if type(tbl) ~= "table" then return end
		local keys = vim.split(path, ".", { plain = true })
		local current = tbl
		for i = 1, #keys - 1 do
			local key = keys[i]
			if type(current[key]) ~= "table" then current[key] = {} end
			current = current[key]
		end
		current[keys[#keys]] = value
	end

	--- Delete a nested value from a table using dot-notation.
	---
	--- ```lua
	--- local t = { a = { b = { c = 42 } } }
	--- utils.tbl_delete(t, "a.b.c")  --> true, t = { a = { b = {} } }
	--- utils.tbl_delete(t, "x.y.z")  --> false
	--- ```
	---
	---@param tbl table Table to modify (mutated in place)
	---@param path string Dot-separated key path
	---@return boolean deleted `true` if the key was found and removed
	function M.tbl_delete(tbl, path)
		if type(tbl) ~= "table" then return false end
		local keys = vim.split(path, ".", { plain = true })
		local current = tbl
		for i = 1, #keys - 1 do
			local key = keys[i]
			if type(current[key]) ~= "table" then return false end
			current = current[key]
		end
		local last_key = keys[#keys]
		if current[last_key] == nil then return false end
		current[last_key] = nil
		return true
	end

	--- Check if a list contains a value (sequential search).
	---
	---@param tbl table List to search
	---@param val any Value to find
	---@return boolean found `true` if `val` is in `tbl`
	function M.tbl_contains(tbl, val)
		if type(tbl) ~= "table" then return false end
		for _, v in ipairs(tbl) do
			if v == val then return true end
		end
		return false
	end

	--- Find the index of a value in a list.
	---
	---@param tbl table List to search
	---@param val any Value to find
	---@return integer|nil index 1-based index, or `nil` if not found
	function M.tbl_index_of(tbl, val)
		if type(tbl) ~= "table" then return nil end
		for i, v in ipairs(tbl) do
			if v == val then return i end
		end
		return nil
	end

	--- Return keys of a table sorted alphabetically.
	---
	---@param tbl table Table to extract keys from
	---@return string[] keys Sorted list of key names
	function M.tbl_keys_sorted(tbl)
		local keys = vim.tbl_keys(tbl)
		table.sort(keys)
		return keys
	end

	--- Return the number of entries in a table (handles both list and map).
	---
	---@param tbl table Table to count
	---@return integer count Number of key-value pairs
	function M.tbl_count(tbl)
		if type(tbl) ~= "table" then return 0 end
		local count = 0
		for _ in pairs(tbl) do
			count = count + 1
		end
		return count
	end

	--- Filter a list table by a predicate function.
	---
	--- ```lua
	--- utils.tbl_filter({ 1, 2, 3, 4 }, function(v) return v > 2 end)  --> { 3, 4 }
	--- ```
	---
	---@param tbl table List to filter
	---@param fn fun(value: any, index: integer): boolean Predicate function
	---@return table filtered New list containing only matching elements
	function M.tbl_filter(tbl, fn)
		local result = {}
		for i, v in ipairs(tbl) do
			if fn(v, i) then table.insert(result, v) end
		end
		return result
	end

	--- Map a list table through a transform function.
	---
	--- ```lua
	--- utils.tbl_map({ 1, 2, 3 }, function(v) return v * 2 end)  --> { 2, 4, 6 }
	--- ```
	---
	---@param tbl table List to transform
	---@param fn fun(value: any, index: integer): any Transform function
	---@return table mapped New list with transformed elements
	function M.tbl_map(tbl, fn)
		local result = {}
		for i, v in ipairs(tbl) do
			table.insert(result, fn(v, i))
		end
		return result
	end

	--- Reduce a list table to a single value.
	---
	--- ```lua
	--- utils.tbl_reduce({ 1, 2, 3 }, function(acc, v) return acc + v end, 0)  --> 6
	--- ```
	---
	---@param tbl table List to reduce
	---@param fn fun(accumulator: any, value: any, index: integer): any Reducer function
	---@param initial any Initial accumulator value
	---@return any result Final accumulated value
	function M.tbl_reduce(tbl, fn, initial)
		local acc = initial
		for i, v in ipairs(tbl) do
			acc = fn(acc, v, i)
		end
		return acc
	end

	--- Flatten a nested list table one level deep.
	---
	--- ```lua
	--- utils.tbl_flatten({ { 1, 2 }, { 3 }, { 4, 5 } })  --> { 1, 2, 3, 4, 5 }
	--- ```
	---
	---@param tbl table Nested list to flatten
	---@return table flattened Single-level list
	function M.tbl_flatten(tbl)
		local result = {}
		for _, v in ipairs(tbl) do
			if type(v) == "table" and M.is_list(v) then
				for _, inner in ipairs(v) do
					table.insert(result, inner)
				end
			else
				table.insert(result, v)
			end
		end
		return result
	end

	--- Remove duplicate values from a list.
	---
	--- Uses `tostring()` for deduplication keys, so different types
	--- that stringify identically will be considered duplicates.
	---
	---@param tbl table List with potential duplicates
	---@return table unique New list with duplicates removed (first occurrence kept)
	function M.tbl_unique(tbl)
		local seen = {}
		local result = {}
		for _, v in ipairs(tbl) do
			local key = tostring(v)
			if not seen[key] then
				seen[key] = true
				table.insert(result, v)
			end
		end
		return result
	end

	--- Slice a list table (1-based, inclusive on both ends).
	---
	---@param tbl table List to slice
	---@param start_idx integer Start index (1-based, inclusive)
	---@param end_idx? integer End index (1-based, inclusive, default: `#tbl`)
	---@return table slice New list containing the slice
	function M.tbl_slice(tbl, start_idx, end_idx)
		end_idx = end_idx or #tbl
		local result = {}
		for i = start_idx, end_idx do
			if tbl[i] ~= nil then table.insert(result, tbl[i]) end
		end
		return result
	end

	--- Group a list of items by a key function.
	---
	--- ```lua
	--- utils.tbl_group_by(items, function(item) return item.category end)
	--- --> { ui = { ... }, editor = { ... } }
	--- ```
	---
	---@param tbl table List of items to group
	---@param fn fun(value: any): string Key extraction function
	---@return table<string, table> groups Map of group key → list of items
	function M.tbl_group_by(tbl, fn)
		local groups = {}
		for _, v in ipairs(tbl) do
			local key = fn(v)
			if not groups[key] then groups[key] = {} end
			table.insert(groups[key], v)
		end
		return groups
	end
end
