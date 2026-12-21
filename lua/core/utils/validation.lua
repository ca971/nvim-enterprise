---@file lua/core/utils/validation.lua
---@description Extracted input validation helpers.
---@module "core.utils.validation"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- VALIDATION UTILITIES
	--
	-- Input validation functions that return (valid, error_string) tuples.
	-- Used by security, settings, and user management modules for
	-- consistent error reporting without throwing.

	--- Validate a value against one or more expected types.
	---
	--- ```lua
	--- utils.validate_type(42, "number", "tab_size")        --> true, nil
	--- utils.validate_type("hi", { "string", "nil" }, "x")  --> true, nil
	--- utils.validate_type(42, "string", "name")             --> false, "Expected name to be string, got number"
	--- ```
	---
	---@param value any Value to validate
	---@param expected string|string[] Expected type name(s)
	---@param name? string Variable name for error messages (default: `"value"`)
	---@return boolean valid `true` if `type(value)` matches any expected type
	---@return string|nil error Error message on failure
	function M.validate_type(value, expected, name)
		local types = type(expected) == "table" and expected or { expected }
		local actual = type(value)
		for _, t in ipairs(types) do
			if actual == t then return true, nil end
		end
		local label = name or "value"
		return false, string.format("Expected %s to be %s, got %s", label, table.concat(types, " or "), actual)
	end

	--- Validate that a value is a non-blank string.
	---
	---@param value any Value to validate
	---@param name? string Variable name for error messages (default: `"value"`)
	---@return boolean valid `true` if value is a non-blank string
	---@return string|nil error Error message on failure
	function M.validate_not_empty(value, name)
		local label = name or "value"
		if type(value) ~= "string" then
			return false, string.format("Expected %s to be a string, got %s", label, type(value))
		end
		if M.is_blank(value) then return false, string.format("%s cannot be empty", label) end
		return true, nil
	end

	--- Validate that a value is one of a set of allowed values.
	---
	--- ```lua
	--- utils.validate_one_of("dark", { "dark", "light" }, "theme")  --> true, nil
	--- utils.validate_one_of("blue", { "dark", "light" }, "theme")  --> false, "theme must be one of [dark, light], got 'blue'"
	--- ```
	---
	---@param value any Value to validate
	---@param allowed table List of allowed values
	---@param name? string Variable name for error messages (default: `"value"`)
	---@return boolean valid `true` if `value` is in the allowed list
	---@return string|nil error Error message on failure
	function M.validate_one_of(value, allowed, name)
		if M.tbl_contains(allowed, value) then return true, nil end
		local label = name or "value"
		local allowed_str = table.concat(
			M.tbl_map(allowed, function(v)
				return tostring(v)
			end),
			", "
		)
		return false, string.format("%s must be one of [%s], got '%s'", label, allowed_str, tostring(value))
	end
end
