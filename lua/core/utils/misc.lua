---@file lua/core/utils/misc.lua
---@description Extracted formatting and performance helpers.
---@module "core.utils.misc"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- FORMATTING UTILITIES
	--
	-- Human-readable formatting for bytes, durations, dates, and
	-- relative timestamps. Used in status displays, notifications,
	-- and :checkhealth output.

	--- Format a byte count into human-readable form.
	---
	--- ```lua
	--- utils.format_bytes(1536)      --> "1.5 KB"
	--- utils.format_bytes(2097152)   --> "2.0 MB"
	--- ```
	---
	---@param bytes integer Number of bytes
	---@return string formatted Human-readable size string
	function M.format_bytes(bytes)
		if bytes < 1024 then
			return string.format("%d B", bytes)
		elseif bytes < 1048576 then
			return string.format("%.1f KB", bytes / 1024)
		elseif bytes < 1073741824 then
			return string.format("%.1f MB", bytes / 1048576)
		else
			return string.format("%.2f GB", bytes / 1073741824)
		end
	end

	--- Format a duration in milliseconds into human-readable form.
	---
	--- ```lua
	--- utils.format_ms(0.5)    --> "500μs"
	--- utils.format_ms(42.3)   --> "42.3ms"
	--- utils.format_ms(1500)   --> "1.50s"
	--- ```
	---
	---@param ms number Duration in milliseconds
	---@return string formatted Human-readable duration string
	function M.format_ms(ms)
		if ms < 1 then
			return string.format("%.0fμs", ms * 1000)
		elseif ms < 1000 then
			return string.format("%.1fms", ms)
		else
			return string.format("%.2fs", ms / 1000)
		end
	end

	--- Format a Unix timestamp as a readable date string.
	---
	---@param timestamp integer Unix timestamp
	---@param format? string `os.date` format string (default: `"%Y-%m-%d %H:%M:%S"`)
	---@return string formatted Formatted date string
	function M.format_date(timestamp, format)
		format = format or "%Y-%m-%d %H:%M:%S"
		return os.date(format, timestamp) --[[@as string]]
	end

	--- Format a Unix timestamp as a relative time string.
	---
	--- ```lua
	--- utils.format_relative_time(os.time() - 120)   --> "2 minutes ago"
	--- utils.format_relative_time(os.time() - 7200)  --> "2 hours ago"
	--- ```
	---
	---@param timestamp integer Unix timestamp
	---@return string relative Human-readable relative time (e.g. `"2 hours ago"`)
	function M.format_relative_time(timestamp)
		local now = os.time()
		local diff = now - timestamp

		if diff < 60 then
			return "just now"
		elseif diff < 3600 then
			local mins = math.floor(diff / 60)
			return string.format("%d minute%s ago", mins, mins > 1 and "s" or "")
		elseif diff < 86400 then
			local hours = math.floor(diff / 3600)
			return string.format("%d hour%s ago", hours, hours > 1 and "s" or "")
		elseif diff < 2592000 then
			local days = math.floor(diff / 86400)
			return string.format("%d day%s ago", days, days > 1 and "s" or "")
		else
			return M.format_date(timestamp)
		end
	end

	-- PERFORMANCE UTILITIES
	--
	-- Measurement and memoization tools for profiling and optimizing
	-- hot code paths during development.

	--- Measure the execution time of a function.
	---
	--- Uses `vim.uv.hrtime()` for nanosecond-precision timing.
	---
	--- ```lua
	--- local result, ms = utils.measure(function()
	---   return heavy_computation()
	--- end)
	--- log:info("Took %s", utils.format_ms(ms))
	--- ```
	---
	---@param fn function Function to measure
	---@param ... any Arguments to pass to `fn`
	---@return any result Return value of `fn`
	---@return number ms Execution time in milliseconds
	function M.measure(fn, ...)
		local start = vim.uv.hrtime()
		local result = fn(...)
		local elapsed = (vim.uv.hrtime() - start) / 1e6
		return result, elapsed
	end

	--- Create a memoized version of a function.
	---
	--- Caches results by stringified arguments (`vim.inspect`).
	--- Returns both the memoized function and a cache-clear function.
	---
	--- ```lua
	--- local fast_fn, clear = utils.memoize(expensive_fn)
	--- fast_fn(1, 2)  -- computes and caches
	--- fast_fn(1, 2)  -- returns cached result
	--- clear()        -- purge all cached results
	--- ```
	---
	---@param fn function Function to memoize
	---@return function memoized Memoized wrapper function
	---@return function clear Cache-clearing function
	function M.memoize(fn)
		local cache = {}
		local memoized = function(...)
			local key = vim.inspect({ ... })
			if cache[key] == nil then cache[key] = fn(...) end
			return cache[key]
		end
		local clear = function()
			cache = {}
		end
		return memoized, clear
	end
end
