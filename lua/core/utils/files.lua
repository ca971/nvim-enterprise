---@file lua/core/utils/files.lua
---@description Extracted filesystem and file I/O helpers.
---@module "core.utils.files"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

return function(M)
	-- FILE I/O
	--
	-- File system operations using vim.uv (libuv) for non-blocking I/O.
	-- All read/write functions return (result, nil) on success or
	-- (nil, error_string) on failure — never throw.
	-- Write functions auto-create parent directories as needed.

	--- Check if a file exists at the given path.
	---
	---@param path string File path to check
	---@return boolean exists `true` if a regular file exists at `path`
	function M.file_exists(path)
		if type(path) ~= "string" or path == "" then return false end
		local stat = vim.uv.fs_stat(path)
		return stat ~= nil and stat.type == "file"
	end

	--- Check if a directory exists at the given path.
	---
	---@param path string Directory path to check
	---@return boolean exists `true` if a directory exists at `path`
	function M.dir_exists(path)
		if type(path) ~= "string" or path == "" then return false end
		local stat = vim.uv.fs_stat(path)
		return stat ~= nil and stat.type == "directory"
	end

	--- Check if a path exists (file, directory, or any type).
	---
	---@param path string Path to check
	---@return boolean exists `true` if anything exists at `path`
	function M.path_exists(path)
		if type(path) ~= "string" or path == "" then return false end
		return vim.uv.fs_stat(path) ~= nil
	end

	--- Get the size of a file in bytes.
	---
	---@param path string File path
	---@return integer|nil size File size in bytes, or `nil` if not a file
	function M.file_size(path)
		local stat = vim.uv.fs_stat(path)
		if stat and stat.type == "file" then return stat.size end
		return nil
	end

	--- Get the last modification time of a file.
	---
	---@param path string File path
	---@return integer|nil mtime Unix timestamp, or `nil` on failure
	function M.file_mtime(path)
		local stat = vim.uv.fs_stat(path)
		if stat then return stat.mtime.sec end
		return nil
	end

	--- Read an entire file as a string.
	---
	--- Uses `vim.uv.fs_open/fstat/read/close` for efficient libuv-based I/O.
	---
	---@param path string File path to read
	---@return string|nil content File contents, or `nil` on failure
	---@return string|nil error Error message on failure, `nil` on success
	function M.read_file(path)
		if type(path) ~= "string" or path == "" then return nil, "Invalid path" end
		local fd = vim.uv.fs_open(path, "r", 438)
		if not fd then return nil, "Cannot open file: " .. path end
		local stat = vim.uv.fs_fstat(fd)
		if not stat then
			vim.uv.fs_close(fd)
			return nil, "Cannot stat file: " .. path
		end
		local data = vim.uv.fs_read(fd, stat.size, 0)
		vim.uv.fs_close(fd)
		if not data then return nil, "Cannot read file: " .. path end
		return data, nil
	end

	--- Read a file as a list of lines.
	---
	---@param path string File path to read
	---@return string[]|nil lines List of lines, or `nil` on failure
	---@return string|nil error Error message on failure
	function M.read_lines(path)
		local content, err = M.read_file(path)
		if not content then return nil, err end
		return M.split_lines(content), nil
	end

	--- Write a string to a file (creates parent directories as needed).
	---
	--- Overwrites the file if it already exists. Uses `vim.uv.fs_open`
	--- with write mode (`"w"`) and permissions `0o666` (438 decimal).
	---
	---@param path string File path to write
	---@param content string Content to write
	---@return boolean success `true` if the write succeeded
	---@return string|nil error Error message on failure
	function M.write_file(path, content)
		if type(path) ~= "string" or path == "" then return false, "Invalid path" end
		-- Ensure parent directory exists
		local dir = vim.fn.fnamemodify(path, ":h")
		if not M.dir_exists(dir) then vim.fn.mkdir(dir, "p") end
		local fd = vim.uv.fs_open(path, "w", 438) -- 0o666
		if not fd then return false, "Cannot open file for writing: " .. path end
		local ok = vim.uv.fs_write(fd, content)
		vim.uv.fs_close(fd)
		if not ok then return false, "Cannot write to file: " .. path end
		return true, nil
	end

	--- Append a string to a file (creates if it doesn't exist).
	---
	---@param path string File path to append to
	---@param content string Content to append
	---@return boolean success `true` if the append succeeded
	---@return string|nil error Error message on failure
	function M.append_file(path, content)
		if type(path) ~= "string" or path == "" then return false, "Invalid path" end
		local dir = vim.fn.fnamemodify(path, ":h")
		if not M.dir_exists(dir) then vim.fn.mkdir(dir, "p") end
		local fd = vim.uv.fs_open(path, "a", 438) -- 0o666
		if not fd then return false, "Cannot open file for appending: " .. path end
		local ok = vim.uv.fs_write(fd, content)
		vim.uv.fs_close(fd)
		if not ok then return false, "Cannot append to file: " .. path end
		return true, nil
	end

	--- Copy a file from source to destination.
	---
	--- Reads the entire source file into memory, then writes it to
	--- the destination. Creates parent directories for the destination.
	---
	---@param src string Source file path
	---@param dst string Destination file path
	---@return boolean success `true` if the copy succeeded
	---@return string|nil error Error message on failure
	function M.copy_file(src, dst)
		local content, err = M.read_file(src)
		if not content then return false, err end
		return M.write_file(dst, content)
	end

	--- List entries in a directory (sorted alphabetically).
	---
	--- Uses `vim.uv.fs_scandir` for libuv-based directory scanning.
	---
	---@param path string Directory path to scan
	---@param filter? "file"|"directory"|nil Only return entries of this type
	---@return string[] entries Sorted list of entry names (not full paths)
	function M.list_dir(path, filter)
		local entries = {}
		if type(path) ~= "string" or path == "" then return entries end
		local handle = vim.uv.fs_scandir(path)
		if not handle then return entries end
		while true do
			local name, typ = vim.uv.fs_scandir_next(handle)
			if not name then break end
			if not filter or typ == filter then table.insert(entries, name) end
		end
		table.sort(entries)
		return entries
	end

	--- List entries in a directory with full paths (sorted).
	---
	---@param path string Directory path to scan
	---@param filter? "file"|"directory"|nil Only return entries of this type
	---@return string[] entries Sorted list of full paths
	function M.list_dir_full(path, filter)
		local names = M.list_dir(path, filter)
		local results = {}
		for _, name in ipairs(names) do
			table.insert(results, path .. "/" .. name)
		end
		return results
	end

	--- Recursively list all files in a directory tree.
	---
	--- Returns relative paths from the root `path`. Optionally filters
	--- filenames by a Lua pattern (e.g., `"%.lua$"` for Lua files).
	---
	---@param path string Root directory to scan
	---@param pattern? string Lua pattern to filter filenames (e.g. `"%.lua$"`)
	---@return string[] files Sorted list of relative file paths
	function M.list_files_recursive(path, pattern)
		local results = {}

		--- Recursively scan a directory, building relative paths.
		---@param dir string Current directory to scan
		---@param prefix string Relative path prefix for entries
		local function scan(dir, prefix)
			local handle = vim.uv.fs_scandir(dir)
			if not handle then return end
			while true do
				local name, typ = vim.uv.fs_scandir_next(handle)
				if not name then break end
				local rel_path = prefix ~= "" and (prefix .. "/" .. name) or name
				if typ == "directory" then
					scan(dir .. "/" .. name, rel_path)
				elseif typ == "file" then
					if not pattern or name:match(pattern) then table.insert(results, rel_path) end
				end
			end
		end

		scan(path, "")
		table.sort(results)
		return results
	end

	--- Ensure a directory exists, creating it and parents if needed.
	---
	---@param path string Directory path to ensure
	---@return boolean success `true` if the directory exists or was created
	function M.ensure_dir(path)
		if M.dir_exists(path) then return true end
		return vim.fn.mkdir(path, "p") == 1
	end

	--- Get the file extension from a path (without the leading dot).
	---
	---@param path string File path
	---@return string extension Extension string, or `""` if none
	function M.file_extension(path)
		if type(path) ~= "string" then return "" end
		return path:match("%.([^%.]+)$") or ""
	end

	--- Get the filename without extension (basename).
	---
	---@param path string File path
	---@return string basename Filename without extension
	function M.file_basename(path)
		if type(path) ~= "string" then return "" end
		local name = vim.fn.fnamemodify(path, ":t")
		return name:match("(.+)%.[^%.]+$") or name
	end
end
