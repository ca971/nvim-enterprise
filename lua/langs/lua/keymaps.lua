---@file lua/langs/lua/keymaps.lua
---@description lua buffer-local keymaps and their helpers.
---@module "langs.lua.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings = require("core.settings")
if not settings:is_language_enabled("lua") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Lua Nerd Font icon (trailing whitespace stripped)
local lua_icon = icons.lang.lua:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group label for Lua buffers.
-- The group is buffer-local and only visible when filetype == "lua".

keys.lang_group("lua", "Lua", lua_icon)

-- HELPERS
--
-- Lua interpreter detection, module name resolution, and in-process
-- Lua code evaluation. All functions are module-local and not
-- exposed to consumers.

--- Detect the best available Lua interpreter.
---
--- Prefers LuaJIT (the runtime used by Neovim) over standard Lua
--- for maximum compatibility with Neovim-targeted code.
---
--- ```lua
--- local lua = get_lua()
--- if lua then vim.cmd.terminal(lua .. " script.lua") end
--- ```
---
---@return string|nil interpreter Executable name (`"luajit"` or `"lua"`), or `nil` if none found
---@private
local function get_lua()
	if vim.fn.executable("luajit") == 1 then return "luajit" end
	if vim.fn.executable("lua") == 1 then return "lua" end
	return nil
end

--- Detect the Lua module name from the current file path.
---
--- Searches Neovim runtime paths and CWD for a `lua/` directory,
--- then converts the relative path to a dot-separated module name.
--- Strips `init.lua` suffixes for package-style modules.
---
--- ```lua
--- -- With file: ~/.config/nvim/lua/core/utils.lua
--- get_module_name()   --> "core.utils"
---
--- -- With file: ~/.config/nvim/lua/plugins/init.lua
--- get_module_name()   --> "plugins"
--- ```
---
---@return string|nil module_name Dot-separated module name, or `nil` if undetectable
---@private
local function get_module_name()
	local file = vim.fn.expand("%:p")

	-- ── Search in all Lua package paths ──────────────────────────
	for _, dir in ipairs(vim.api.nvim_list_runtime_paths()) do
		local lua_dir = dir .. "/lua/"
		if file:sub(1, #lua_dir) == lua_dir then
			local module = file:sub(#lua_dir + 1):gsub("%.lua$", ""):gsub("/", ".")
			return (module:gsub("%.init$", ""))
		end
	end

	-- ── Fallback: try relative to cwd ────────────────────────────
	local cwd_lua = vim.fn.getcwd() .. "/lua/"
	if file:sub(1, #cwd_lua) == cwd_lua then
		local module = file:sub(#cwd_lua + 1):gsub("%.lua$", ""):gsub("/", ".")
		return (module:gsub("%.init$", ""))
	end

	return nil
end

--- Evaluate a Lua code string in the running Neovim instance.
---
--- Compiles the code via `loadstring()`, executes it with `pcall()`,
--- and displays the result (or error) via `vim.notify()`. Tries
--- `return <code>` first so expressions produce visible output,
--- then falls back to raw execution for statements.
---
--- For large outputs (> 5 lines), opens a scratch float window
--- instead of a notification to avoid flooding.
---
--- ```lua
--- eval_lua("vim.fn.getcwd()")          --> notification with CWD path
--- eval_lua("print('hello')")           --> "OK (no return value)"
--- eval_lua("invalid syntax !!!")       --> syntax error notification
--- ```
---
---@param code string Lua source code to evaluate
---@param title? string Notification title prefix (default: `"Lua"`)
---@return nil
---@private
local function eval_lua(code, title)
	title = title or "Lua"
	if code == "" then
		vim.notify("Empty input", vim.log.levels.INFO, { title = title })
		return
	end

	-- Try as expression first ("return <code>"), then as statement
	local chunk, compile_err = loadstring("return " .. code)
	if not chunk then
		chunk, compile_err = loadstring(code)
	end

	if not chunk then
		vim.notify("Syntax error:\n" .. tostring(compile_err), vim.log.levels.ERROR, { title = title })
		return
	end

	local ok, result = pcall(chunk)
	if not ok then
		vim.notify("Runtime error:\n" .. tostring(result), vim.log.levels.ERROR, { title = title })
		return
	end

	if result == nil then
		vim.notify("OK (no return value)", vim.log.levels.INFO, { title = title })
		return
	end

	local inspected = vim.inspect(result)
	local lines = vim.split(inspected, "\n")

	if #lines > 5 then
		local buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		vim.api.nvim_set_option_value("modifiable", false, { buf = buf })
		vim.api.nvim_set_option_value("filetype", "lua", { buf = buf })
		vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
		local width = math.min(80, vim.o.columns - 4)
		local height = math.min(#lines, vim.o.lines - 6)
		vim.api.nvim_open_win(buf, true, {
			relative = "cursor",
			row = 1,
			col = 0,
			width = width,
			height = height,
			style = "minimal",
			border = "rounded",
			title = " " .. lua_icon .. " result ",
			title_pos = "center",
		})
	else
		vim.notify(inspected, vim.log.levels.INFO, { title = title })
	end
end

-- KEYMAPS — RUN & SOURCE
--
-- File execution via external interpreter (luajit/lua) and
-- in-process sourcing within the running Neovim instance.

--- Run the current file with the detected Lua interpreter.
---
--- Saves the buffer before execution. Prefers `luajit` over `lua`
--- for compatibility with Neovim-targeted code.
keys.lang_map("lua", "n", "<leader>lr", function()
	local lua = get_lua()
	if not lua then
		vim.notify("No Lua interpreter found (luajit, lua)", vim.log.levels.ERROR, { title = "Lua" })
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	vim.cmd.split()
	vim.cmd.terminal(lua .. " " .. vim.fn.shellescape(file))
end, { desc = icons.ui.Play .. " Run file" })

--- Source the current file in the running Neovim instance.
---
--- Executes `:source %` which loads the file into the current
--- Neovim Lua state. Useful for reloading config modules without
--- restarting Neovim.
keys.lang_map("lua", "n", "<leader>lR", function()
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	local ok, err = pcall(vim.cmd.source, file)
	if ok then
		vim.notify("Sourced: " .. vim.fn.expand("%:t"), vim.log.levels.INFO, { title = "Lua" })
	else
		vim.notify("Source error:\n" .. tostring(err), vim.log.levels.ERROR, { title = "Lua" })
	end
end, { desc = lua_icon .. " Source in Neovim" })

-- KEYMAPS — EXECUTE
--
-- In-process Lua code evaluation via loadstring() + pcall().
-- Code runs in the current Neovim Lua state with full access to
-- vim.*, require(), and all loaded modules.

--- Execute the current line as Lua code in Neovim.
---
--- Strips leading whitespace, evaluates via `eval_lua()`, and
--- displays the result (or error) in a notification.
keys.lang_map("lua", "n", "<leader>le", function()
	local line = vim.api.nvim_get_current_line():gsub("^%s+", "")
	eval_lua(line, "Lua")
end, { desc = lua_icon .. " Execute current line" })

--- Execute the visual selection as Lua code in Neovim.
---
--- Yanks the selection into register `z`, then evaluates the
--- code via `eval_lua()`. Supports multi-line selections.
keys.lang_map("lua", "v", "<leader>le", function()
	vim.cmd('noautocmd normal! "zy')
	local code = vim.fn.getreg("z")
	if code ~= "" then eval_lua(code, "Lua") end
end, { desc = lua_icon .. " Execute selection" })

-- KEYMAPS — INSPECT
--
-- vim.inspect() integration for exploring Lua values interactively.
-- Supports both cursor-word and visual-selection evaluation.
-- Large outputs open in a floating scratch window instead of
-- a notification to avoid truncation.

--- Show `vim.inspect()` of the expression under cursor.
---
--- Evaluates the `<cWORD>` under the cursor as a Lua expression
--- and displays the inspected result. For large outputs (> 5 lines),
--- opens a floating scratch window with Lua syntax highlighting.
keys.lang_map("lua", "n", "<leader>li", function()
	local word = vim.fn.expand("<cWORD>")
	if word == "" then
		vim.notify("No expression under cursor", vim.log.levels.INFO, { title = "Lua" })
		return
	end
	eval_lua(word, "Lua: " .. word:sub(1, 40))
end, { desc = icons.diagnostics.Info .. " Inspect under cursor" })

--- Show `vim.inspect()` of the visual selection.
---
--- Yanks the selection, evaluates it as a Lua expression, and
--- displays the inspected result in a notification.
keys.lang_map("lua", "v", "<leader>li", function()
	vim.cmd('noautocmd normal! "zy')
	local expr = vim.fn.getreg("z")
	if expr ~= "" then eval_lua(expr, "Lua: inspect") end
end, { desc = icons.diagnostics.Info .. " Inspect selection" })

-- KEYMAPS — MODULE MANAGEMENT
--
-- Utilities for managing Lua's module cache (package.loaded).
-- Essential for Neovim config development where modules need
-- to be reloaded without restarting the editor.

--- Reload the Lua module corresponding to the current file.
---
--- Determines the module name from the file path (via `get_module_name()`),
--- clears it from `package.loaded`, and re-requires it. Notifies on
--- success, failure, or if the module was not cached.
keys.lang_map("lua", "n", "<leader>lx", function()
	local module = get_module_name()
	if not module then
		vim.notify("Cannot determine module name from file path", vim.log.levels.WARN, { title = "Lua" })
		return
	end

	if not package.loaded[module] then
		vim.notify("Module not cached: " .. module, vim.log.levels.INFO, { title = "Lua" })
		return
	end

	package.loaded[module] = nil
	local ok, err = pcall(require, module)
	if ok then
		vim.notify("Reloaded: " .. module, vim.log.levels.INFO, { title = "Lua" })
	else
		vim.notify("Reload failed:\n" .. tostring(err), vim.log.levels.ERROR, { title = "Lua" })
	end
end, { desc = icons.ui.Refresh .. " Reload module" })

--- Clear all user module cache.
---
--- Removes all modules matching `core.*`, `plugins.*`, `langs.*`,
--- and `config.*` from `package.loaded`. Displays a summary of
--- cleared module names sorted alphabetically.
---
--- Useful after editing multiple config files — forces all modules
--- to be re-loaded from disk on next `require()`.
keys.lang_map("lua", "n", "<leader>lp", function()
	---@type string[]
	local cleared = {}

	for name, _ in pairs(package.loaded) do
		if name:match("^core%.") or name:match("^plugins%.") or name:match("^langs%.") or name:match("^config%.") then
			package.loaded[name] = nil
			cleared[#cleared + 1] = name
		end
	end

	table.sort(cleared)

	if #cleared == 0 then
		vim.notify("No user modules in cache", vim.log.levels.INFO, { title = "Lua" })
	else
		local summary = string.format("Cleared %d module(s):\n  %s", #cleared, table.concat(cleared, "\n  "))
		vim.notify(summary, vim.log.levels.INFO, { title = "Lua" })
	end
end, { desc = icons.ui.Close .. " Clear module cache" })

-- KEYMAPS — TESTING
--
-- Test execution with auto-detection of the test framework.
-- Supports three runners in priority order:
-- 1. plenary.nvim (for Neovim plugin tests with *_spec.lua files)
-- 2. busted (standalone Lua test framework)
-- 3. mini.test (mini.nvim test runner)

--- Run tests — auto-detects plenary, busted, or mini.test.
---
--- Detection strategy (first match wins):
--- 1. **plenary.nvim** — if the file ends in `_spec.lua` or `_test.lua`
---    and plenary is installed → `:PlenaryBustedFile`
--- 2. **busted** — if the `busted` binary is available → runs in terminal
---    (auto-discovers the corresponding spec file if needed)
--- 3. **mini.test** — if `mini.test` is loadable → `MiniTest.run_file()`
--- 4. **None found** → notification with install instructions
keys.lang_map("lua", "n", "<leader>lt", function()
	local file = vim.fn.expand("%:p")
	local filename = vim.fn.expand("%:t")

	-- ── 1. Plenary test harness ──────────────────────────────────
	if filename:match("_spec%.lua$") or filename:match("_test%.lua$") then
		local has_plenary = pcall(require, "plenary")
		if has_plenary then
			vim.cmd("PlenaryBustedFile " .. vim.fn.fnameescape(file))
			return
		end
	end

	-- ── 2. Busted ────────────────────────────────────────────────
	if vim.fn.executable("busted") == 1 then
		---@type string
		local test_file = file
		if not filename:match("_spec%.lua$") then
			local spec_file = vim.fn.expand("%:p:r") .. "_spec.lua"
			if vim.fn.filereadable(spec_file) == 1 then test_file = spec_file end
		end
		vim.cmd.split()
		vim.cmd.terminal("busted " .. vim.fn.shellescape(test_file))
		return
	end

	-- ── 3. Mini.test ─────────────────────────────────────────────
	local has_mini_test = pcall(require, "mini.test")
	if has_mini_test then
		require("mini.test").run_file(file)
		return
	end

	-- ── 4. Nothing found ─────────────────────────────────────────
	vim.notify(
		"No test runner found.\n"
			.. "Supported: plenary (*_spec.lua), busted, mini.test\n"
			.. "Install: luarocks install busted",
		vim.log.levels.WARN,
		{ title = "Lua" }
	)
end, { desc = icons.dev.Test .. " Run tests" })

-- KEYMAPS — REPL
--
-- Opens an interactive Lua REPL in a terminal split.
-- Falls back to launching a minimal Neovim instance with Lua
-- if no external interpreter is available.

--- Open an interactive Lua REPL in a terminal split.
---
--- Prefers `luajit` or `lua` for a standard REPL experience.
--- Falls back to launching a clean Neovim instance with Lua
--- mode if no external interpreter is found.
keys.lang_map("lua", "n", "<leader>lc", function()
	local lua = get_lua()
	vim.cmd.split()
	if lua then
		vim.cmd.terminal(lua)
	else
		vim.cmd.terminal("nvim --clean -c 'lua vim.cmd(\"startinsert\")'")
	end
end, { desc = icons.ui.Terminal .. " REPL" })

-- KEYMAPS — DEBUG
--
-- DAP integration via one-small-step-for-vimkind.
--
-- <leader>ld starts or continues a debug session. The adapter
-- (nlua) attaches to the running Neovim instance, allowing
-- breakpoints and stepping through Lua code loaded by Neovim.

--- Start or continue a DAP debug session.
---
--- Uses the `nlua` adapter (one-small-step-for-vimkind) which
--- attaches to the running Neovim instance for debugging Lua
--- code in-process. Supports breakpoints, stepping, variable
--- inspection, and expression evaluation.
keys.lang_map("lua", "n", "<leader>ld", function()
	vim.cmd("silent! write")
	local ok, dap = pcall(require, "dap")
	if not ok then
		vim.notify("nvim-dap not available", vim.log.levels.WARN, { title = "Lua" })
		return
	end
	dap.continue()
end, { desc = icons.dev.Debug .. " Debug (DAP)" })

-- KEYMAPS — DOCUMENTATION
--
-- Neovim help integration, Lua/Neovim documentation links, and
-- context-aware API reference lookup.

--- Open Neovim `:help` for the word under cursor.
---
--- Tries multiple help tag patterns to maximize the chance of
--- finding relevant documentation:
--- 1. `vim.<word>` — vim namespace functions
--- 2. `<word>`     — direct match
--- 3. `lua-<word>` — Lua-specific help topics
--- 4. `api-<word>` — API documentation
--- 5. `nvim_<word>` — Neovim API functions
---
--- Notifies if no help tag matches any pattern.
keys.lang_map("lua", "n", "<leader>lh", function()
	local word = vim.fn.expand("<cword>")
	if word == "" then
		vim.notify("No word under cursor", vim.log.levels.INFO, { title = "Lua" })
		return
	end

	---@type string[]
	local patterns = {
		"vim." .. word,
		word,
		"lua-" .. word,
		"api-" .. word,
		"nvim_" .. word,
	}

	for _, pattern in ipairs(patterns) do
		local ok = pcall(vim.cmd.help, pattern)
		if ok then return end
	end

	vim.notify("No help found for: " .. word, vim.log.levels.INFO, { title = "Lua" })
end, { desc = icons.ui.Note .. " Help for word" })

--- Open Lua/Neovim documentation in the browser.
---
--- Presents a list of curated resources via `vim.ui.select()`:
--- 1. Lua 5.1 Reference Manual — the Lua version used by Neovim
--- 2. LuaJIT Documentation — JIT compiler documentation
--- 3. Neovim Lua Guide — official guide for Neovim Lua integration
--- 4. Neovim API Reference — complete C API bindings
--- 5. vim.* Functions — Lua-side vim namespace reference
---
--- Opens the selected URL in the system browser via `vim.ui.open()`.
keys.lang_map("lua", "n", "<leader>ls", function()
	---@type { name: string, url: string }[]
	local refs = {
		{ name = "Lua 5.1 Reference Manual", url = "https://www.lua.org/manual/5.1/" },
		{ name = "LuaJIT Documentation", url = "https://luajit.org/luajit.html" },
		{ name = "Neovim Lua Guide", url = "https://neovim.io/doc/user/lua-guide.html" },
		{ name = "Neovim API Reference", url = "https://neovim.io/doc/user/api.html" },
		{ name = "vim.* Functions", url = "https://neovim.io/doc/user/lua.html" },
	}

	vim.ui.select(
		vim.tbl_map(function(r)
			return r.name
		end, refs),
		{ prompt = lua_icon .. " Documentation:" },
		function(_, idx)
			if idx then vim.ui.open(refs[idx].url) end
		end
	)
end, { desc = icons.ui.Note .. " Lua/Neovim docs" })

--- Open Neovim API reference with context-aware detection.
---
--- Scans the current line for API call patterns:
--- - `vim.api.nvim_*` — C API bindings (e.g. `nvim_buf_set_lines`)
--- - `vim.fn.*`       — Vimscript function wrappers
--- - `vim.*`          — Lua-side vim namespace
---
--- If a pattern is found, opens the corresponding `:help` topic.
--- Falls back to the general `:help api` page.
keys.lang_map("lua", "n", "<leader>la", function()
	local line = vim.api.nvim_get_current_line()
	---@type string|nil
	local api_func = line:match("vim%.api%.(nvim_%w+)") or line:match("vim%.fn%.(%w+)") or line:match("vim%.(%w+)")

	if api_func then
		local ok = pcall(vim.cmd.help, api_func)
		if ok then return end
		ok = pcall(vim.cmd.help, "vim." .. api_func)
		if ok then return end
	end

	vim.cmd.help("api")
end, { desc = icons.diagnostics.Info .. " Neovim API docs" })

return {}
