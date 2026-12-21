---@file lua/core/utils/strings.lua
---@description Extracted string helpers and formatters.
---@module "core.utils.strings"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- STRING UTILITIES
	--
	-- String manipulation functions used for display formatting, path
	-- operations, and input validation. All functions are nil-safe:
	-- passing non-string values returns an empty string.

	--- Check if a command is available on the system PATH.
	---
	---@param cmd string Command name to check
	---@return boolean available `true` if the command is found
	function M.has_executable(cmd)
		return vim.fn.executable(cmd) == 1
	end

	--- Trim whitespace from both ends of a string.
	---
	---@param s string Input string
	---@return string trimmed String with leading/trailing whitespace removed
	function M.trim(s)
		if type(s) ~= "string" then return "" end
		return (s:gsub("^%s+", ""):gsub("%s+$", ""))
	end

	--- Trim whitespace from the left side of a string.
	---
	---@param s string Input string
	---@return string trimmed String with leading whitespace removed
	function M.ltrim(s)
		if type(s) ~= "string" then return "" end
		return (s:gsub("^%s+", ""))
	end

	--- Trim whitespace from the right side of a string.
	---
	---@param s string Input string
	---@return string trimmed String with trailing whitespace removed
	function M.rtrim(s)
		if type(s) ~= "string" then return "" end
		return (s:gsub("%s+$", ""))
	end

	--- Check if a string starts with a given prefix.
	---
	---@param s string String to check
	---@param prefix string Prefix to search for
	---@return boolean starts `true` if `s` starts with `prefix`
	function M.starts_with(s, prefix)
		if type(s) ~= "string" or type(prefix) ~= "string" then return false end
		return s:sub(1, #prefix) == prefix
	end

	--- Check if a string ends with a given suffix.
	---
	---@param s string String to check
	---@param suffix string Suffix to search for
	---@return boolean ends `true` if `s` ends with `suffix`
	function M.ends_with(s, suffix)
		if type(s) ~= "string" or type(suffix) ~= "string" then return false end
		return suffix == "" or s:sub(-#suffix) == suffix
	end

	--- Check if a string contains a substring (case-sensitive, plain match).
	---
	---@param s string String to search in
	---@param substring string Substring to search for
	---@return boolean found `true` if `substring` is found in `s`
	function M.contains(s, substring)
		if type(s) ~= "string" or type(substring) ~= "string" then return false end
		return s:find(substring, 1, true) ~= nil
	end

	--- Check if a string is empty or nil.
	---
	---@param s string|nil Value to check
	---@return boolean empty `true` if `s` is `nil` or `""`
	function M.is_empty(s)
		return s == nil or s == ""
	end

	--- Check if a string is blank (nil, empty, or whitespace-only).
	---
	---@param s string|nil Value to check
	---@return boolean blank `true` if `s` is nil, empty, or only whitespace
	function M.is_blank(s)
		return s == nil or M.trim(s) == ""
	end

	--- Capitalize the first letter of a string.
	---
	---@param s string Input string
	---@return string capitalized String with first character uppercased
	function M.capitalize(s)
		if type(s) ~= "string" or #s == 0 then return s or "" end
		return s:sub(1, 1):upper() .. s:sub(2)
	end

	--- Convert a string to title case (capitalize each word).
	---
	---@param s string Input string
	---@return string titled String with each word capitalized
	function M.title_case(s)
		if type(s) ~= "string" then return "" end
		return (s:gsub("(%a)([%w_']*)", function(first, rest)
			return first:upper() .. rest:lower()
		end))
	end

	--- Truncate a string to a maximum length, adding ellipsis if needed.
	---
	---@param s string Input string
	---@param max_len integer Maximum length (including ellipsis)
	---@param ellipsis? string Truncation indicator (default: `"…"`)
	---@return string truncated String of at most `max_len` characters
	function M.truncate(s, max_len, ellipsis)
		if type(s) ~= "string" then return "" end
		ellipsis = ellipsis or "…"
		if #s <= max_len then return s end
		return s:sub(1, max_len - #ellipsis) .. ellipsis
	end

	--- Pad a string on the right to a minimum width.
	---
	---@param s string Input string
	---@param width integer Minimum total width
	---@param char? string Pad character (default: `" "`)
	---@return string padded Right-padded string
	function M.pad_right(s, width, char)
		char = char or " "
		if #s >= width then return s end
		return s .. string.rep(char, width - #s)
	end

	--- Pad a string on the left to a minimum width.
	---
	---@param s string Input string
	---@param width integer Minimum total width
	---@param char? string Pad character (default: `" "`)
	---@return string padded Left-padded string
	function M.pad_left(s, width, char)
		char = char or " "
		if #s >= width then return s end
		return string.rep(char, width - #s) .. s
	end

	--- Split a string into a list of lines.
	---
	--- Handles both `\n` and `\r\n` line endings. Removes the trailing
	--- empty string artifact from `gmatch`.
	---
	---@param s string Input string
	---@return string[] lines List of line strings (without newline characters)
	function M.split_lines(s)
		if type(s) ~= "string" then return {} end
		local lines = {}
		for line in s:gmatch("([^\n]*)\n?") do
			table.insert(lines, line)
		end
		-- Remove trailing empty line from gmatch artifact
		if #lines > 0 and lines[#lines] == "" then table.remove(lines) end
		return lines
	end

	--- Wrap text to a maximum line width (word-aware).
	---
	--- Splits on whitespace boundaries. Does not break words that
	--- exceed `width` — they are placed on their own line.
	---
	---@param text string Input text
	---@param width integer Maximum characters per line
	---@return string[] lines List of wrapped lines
	function M.word_wrap(text, width)
		local lines = {}
		local current_line = ""
		for word in text:gmatch("%S+") do
			if #current_line + #word + 1 > width then
				if #current_line > 0 then table.insert(lines, current_line) end
				current_line = word
			else
				if #current_line > 0 then
					current_line = current_line .. " " .. word
				else
					current_line = word
				end
			end
		end
		if #current_line > 0 then table.insert(lines, current_line) end
		return lines
	end
end
