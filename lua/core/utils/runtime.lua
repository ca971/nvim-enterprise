---@file lua/core/utils/runtime.lua
---@description Extracted module, async/timer and Neovim helpers.
---@module "core.utils.runtime"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- MODULE UTILITIES
	--
	-- Safe wrappers around Lua's require() and package.loaded system.
	-- Enables graceful degradation when optional modules are missing
	-- and supports hot-reloading during development.

	--- Safely require a Lua module (never throws).
	---
	--- Returns `(module, nil)` on success or `(nil, error_string)` on failure.
	---
	--- ```lua
	--- local mod, err = utils.safe_require("optional.plugin")
	--- if mod then mod.setup() end
	--- ```
	---
	---@param modname string Module name (e.g. `"core.settings"`)
	---@return any|nil module The loaded module, or `nil` on failure
	---@return string|nil error Error message on failure
	function M.safe_require(modname)
		local ok, result = pcall(require, modname)
		if ok then
			return result, nil
		else
			return nil, tostring(result)
		end
	end

	--- Require a module, returning a default value on failure.
	---
	---@param modname string Module name
	---@param default any Fallback value if require fails
	---@return any result The loaded module, or `default`
	function M.require_or(modname, default)
		local mod, _ = M.safe_require(modname)
		return mod or default
	end

	--- Check if a Lua module exists (without loading it).
	---
	--- First checks `package.loaded`, then walks `package.searchers`
	--- to see if any searcher can find the module.
	---
	---@param modname string Module name to check
	---@return boolean exists `true` if the module can be found
	function M.module_exists(modname)
		if package.loaded[modname] then return true end
		---@diagnostic disable-next-line: deprecated
		local searchers = package.searchers or package.loaders -- luacheck: ignore 143
		for _, searcher in ipairs(searchers) do
			local loader = searcher(modname)
			if type(loader) == "function" then return true end
		end
		return false
	end

	--- Reload a Lua module (clears cache and re-requires).
	---
	---@param modname string Module name to reload
	---@return any|nil module The freshly loaded module, or `nil` on failure
	---@return string|nil error Error message on failure
	function M.reload_module(modname)
		package.loaded[modname] = nil
		return M.safe_require(modname)
	end

	--- Clear all cached modules matching a Lua pattern.
	---
	--- Useful for bulk-reloading a namespace (e.g., all plugin configs).
	---
	--- ```lua
	--- utils.clear_module_cache("^plugins%.")  --> clears all plugins.* modules
	--- ```
	---
	---@param pattern string Lua pattern to match module names
	---@return integer count Number of modules cleared from cache
	function M.clear_module_cache(pattern)
		local count = 0
		for name in pairs(package.loaded) do
			if name:match(pattern) then
				package.loaded[name] = nil
				count = count + 1
			end
		end
		return count
	end

	-- ASYNC / TIMER UTILITIES
	--
	-- Time-based function wrappers using vim.uv timers. Debounce and
	-- throttle are critical for performance-sensitive operations like
	-- search-as-you-type, buffer change handlers, and resize events.

	--- Execute a function after a delay.
	---
	---@param ms integer Delay in milliseconds
	---@param fn function Function to execute
	function M.defer(ms, fn)
		vim.defer_fn(fn, ms)
	end

	--- Execute a function on the next event loop iteration.
	---
	---@param fn function Function to execute
	function M.next_tick(fn)
		vim.schedule(fn)
	end

	-- NEOVIM UTILITIES
	--
	-- Neovim-specific helpers for autocommands, project root detection,
	-- filetype checks, visual selection, and notification wrappers.

	--- Create an autocommand group with `clear = true`.
	---
	--- Automatically prefixes the name with `"NvimEnterprise_"` for
	--- consistent namespace isolation across the configuration.
	---
	---@param name string Group name (will be prefixed with `"NvimEnterprise_"`)
	---@return integer augroup_id The created augroup ID
	function M.augroup(name)
		return vim.api.nvim_create_augroup("NvimEnterprise_" .. name, { clear = true })
	end

	--- Get the root directory of the current project.
	---
	--- Searches upward from the current file for common root markers.
	--- Falls back to `vim.uv.cwd()` if no marker is found.
	---
	---@param markers? string[] Custom root markers (default: `.git`, `package.json`, etc.)
	---@return string root Absolute path to the project root
	function M.get_root(markers)
		markers = markers
			or { ".git", "package.json", "Cargo.toml", "go.mod", "Makefile", "pyproject.toml", ".project_root" }
		local path = vim.fn.expand("%:p:h")
		local found = vim.fs.find(markers, { path = path, upward = true })[1]
		if found then return vim.fn.fnamemodify(found, ":h") end
		return vim.uv.cwd() or "."
	end

	--- Check if the current buffer has a specific filetype.
	---
	---@param ft string|string[] Filetype(s) to check against
	---@return boolean matches `true` if the current buffer's filetype matches
	function M.is_filetype(ft)
		local current = vim.bo.filetype
		if type(ft) == "table" then return M.tbl_contains(ft, current) end
		return current == ft
	end

	--- Get the current buffer's filename.
	---
	---@param full_path? boolean Return the full absolute path (default: `false`, returns tail only)
	---@return string filename The filename or full path
	function M.current_file(full_path)
		if full_path then return vim.fn.expand("%:p") end
		return vim.fn.expand("%:t")
	end

	--- Check if Neovim has a specific feature.
	---
	---@param feature string Feature string (e.g. `"nvim-0.10"`, `"python3"`, `"clipboard"`)
	---@return boolean has `true` if the feature is available
	function M.has(feature)
		return vim.fn.has(feature) == 1
	end

	--- Get the current visual selection as a string.
	---
	--- Works in visual, visual-line, and visual-block modes.
	--- Handles reversed selections (cursor before anchor).
	---
	---@return string selection The selected text (lines joined with `\n`)
	function M.get_visual_selection()
		local _, ls, cs = unpack(vim.fn.getpos("v"))
		local _, le, ce = unpack(vim.fn.getpos("."))
		if ls > le or (ls == le and cs > ce) then
			ls, cs, le, ce = le, ce, ls, cs
		end
		local lines = vim.api.nvim_buf_get_lines(0, ls - 1, le, false)
		if #lines == 0 then return "" end
		lines[#lines] = lines[#lines]:sub(1, ce)
		lines[1] = lines[1]:sub(cs)
		return table.concat(lines, "\n")
	end

	--- Notify with a consistent "NvimEnterprise" title.
	---
	---@param msg string Notification message
	---@param level? integer `vim.log.levels.*` constant (default: `INFO`)
	---@param opts? table Additional options passed to `vim.notify()`
	function M.notify(msg, level, opts)
		opts = opts or {}
		opts.title = opts.title or "NvimEnterprise"
		vim.notify(msg, level or vim.log.levels.INFO, opts)
	end

	--- Notify an error with optional title.
	---
	---@param msg string Error message
	---@param title? string Notification title (default: `"NvimEnterprise"`)
	function M.notify_error(msg, title)
		M.notify(msg, vim.log.levels.ERROR, { title = title })
	end

	--- Notify a warning with optional title.
	---
	---@param msg string Warning message
	---@param title? string Notification title (default: `"NvimEnterprise"`)
	function M.notify_warn(msg, title)
		M.notify(msg, vim.log.levels.WARN, { title = title })
	end
end
