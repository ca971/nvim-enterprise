---@file lua/langs/cpp/keymaps.lua
---@description cpp buffer-local keymaps and their helpers.
---@module "langs.cpp.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings = require("core.settings")
if not settings:is_language_enabled("cpp") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string C++ Nerd Font icon (trailing whitespace stripped)
local cpp_icon = icons.lang.cpp:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group as " C++" in which-key for cpp buffers.
-- All lang_map() calls below bind into this group.

keys.lang_group("cpp", "C++", cpp_icon)

-- HELPERS — COMPILER DETECTION
--
-- C++ compilation requires a compiler on the system PATH. This helper
-- detects the best available C++ compiler in preference order:
-- g++ (most common on Linux) → clang++ (macOS default) → c++ (POSIX alias).

--- Detect the best available C++ compiler.
---
--- Resolution order:
--- 1. `g++`     — GNU C++ Compiler (most common on Linux)
--- 2. `clang++` — LLVM Clang++ (macOS default, also common on Linux)
--- 3. `c++`     — POSIX alias (may point to either g++ or clang++)
---
--- ```lua
--- local cxx = get_cxx()
--- if cxx then
---   vim.cmd.terminal(cxx .. " -std=c++20 -o output source.cpp")
--- end
--- ```
---
---@return string|nil compiler Compiler command name, or `nil` if none found
---@private
local function get_cxx()
	if vim.fn.executable("g++") == 1 then return "g++" end
	if vim.fn.executable("clang++") == 1 then return "clang++" end
	if vim.fn.executable("c++") == 1 then return "c++" end
	return nil
end

--- Notify the user that no C++ compiler was found.
---
--- Centralizes the error notification to avoid repetition across
--- all keymaps that require a compiler binary.
---
---@return nil
---@private
local function notify_no_cxx()
	vim.notify("No C++ compiler found (g++, clang++, c++)", vim.log.levels.ERROR, { title = "C++" })
end

-- KEYMAPS — COMPILE & RUN
--
-- Single-file compilation and execution using C++20 standard.
-- Supports debug builds (with -g for DAP compatibility) and
-- optimized builds (with -O2 and NDEBUG).
--
-- Compilation flags:
-- ├─ Debug:     -Wall -Wextra -Wpedantic -g -std=c++20
-- ├─ Optimized: -Wall -Wextra -O2 -DNDEBUG -std=c++20
-- └─ Quick run: -Wall -Wextra -g -std=c++20 (compile + immediate execution)
--
-- Output binary: same name as source file without extension
-- (e.g. main.cpp → main)

--- Compile and immediately run the current file.
---
--- Uses debug flags (`-Wall -Wextra -g -std=c++20`) for a quick
--- compile-and-run cycle. Both compilation and execution happen in
--- a single chained shell command.
keys.lang_map("cpp", "n", "<leader>lr", function()
	local cxx = get_cxx()
	if not cxx then
		notify_no_cxx()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	local output = vim.fn.expand("%:p:r")
	vim.cmd.split()
	vim.cmd.terminal(
		string.format(
			"%s -Wall -Wextra -g -std=c++20 -o %s %s && %s",
			cxx,
			vim.fn.shellescape(output),
			vim.fn.shellescape(file),
			vim.fn.shellescape(output)
		)
	)
end, { desc = icons.ui.Play .. " Run file" })

--- Run a previously compiled binary with user-provided arguments.
---
--- Checks that the binary exists (derived from the current filename
--- without extension). If not found, prompts the user to compile first.
keys.lang_map("cpp", "n", "<leader>lR", function()
	local output = vim.fn.expand("%:p:r")
	if vim.fn.filereadable(output) ~= 1 then
		vim.notify("Compile first: <leader>lc", vim.log.levels.WARN, { title = "C++" })
		return
	end
	vim.ui.input({ prompt = "Arguments: " }, function(args)
		if args == nil then return end
		vim.cmd.split()
		vim.cmd.terminal(vim.fn.shellescape(output) .. " " .. args)
	end)
end, { desc = icons.ui.Play .. " Run with arguments" })

--- Compile the current file with debug symbols.
---
--- Uses strict warning flags and the C++20 standard:
--- `-Wall -Wextra -Wpedantic -g -std=c++20`
---
--- The `-g` flag generates DWARF debug info required by DAP (codelldb).
keys.lang_map("cpp", "n", "<leader>lc", function()
	local cxx = get_cxx()
	if not cxx then
		notify_no_cxx()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	local output = vim.fn.expand("%:p:r")
	vim.cmd.split()
	vim.cmd.terminal(
		string.format(
			"%s -Wall -Wextra -Wpedantic -g -std=c++20 -o %s %s",
			cxx,
			vim.fn.shellescape(output),
			vim.fn.shellescape(file)
		)
	)
end, { desc = cpp_icon .. " Compile (debug -g)" })

--- Compile the current file with optimizations.
---
--- Uses `-O2` optimization level and `-DNDEBUG` to disable `assert()`.
--- Produces a release-quality binary without debug symbols.
--- Not suitable for DAP debugging.
keys.lang_map("cpp", "n", "<leader>lC", function()
	local cxx = get_cxx()
	if not cxx then
		notify_no_cxx()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	local output = vim.fn.expand("%:p:r")
	vim.cmd.split()
	vim.cmd.terminal(
		string.format(
			"%s -Wall -Wextra -O2 -DNDEBUG -std=c++20 -o %s %s",
			cxx,
			vim.fn.shellescape(output),
			vim.fn.shellescape(file)
		)
	)
end, { desc = cpp_icon .. " Compile (optimized -O2)" })

--- Build the project using Make.
---
--- Requires a `Makefile` or `makefile` in the current working directory.
--- Saves the buffer before invoking `make` in a terminal split.
keys.lang_map("cpp", "n", "<leader>lb", function()
	if vim.fn.filereadable("Makefile") ~= 1 and vim.fn.filereadable("makefile") ~= 1 then
		vim.notify("No Makefile found in cwd", vim.log.levels.WARN, { title = "C++" })
		return
	end
	vim.cmd("silent! write")
	vim.cmd.split()
	vim.cmd.terminal("make")
end, { desc = icons.dev.Build .. " Build (make)" })

-- KEYMAPS — NAVIGATION
--
-- Header/source switching using a 3-tier fallback strategy.
-- C++ has richer extension mappings than C due to the variety of
-- header/source conventions in the ecosystem.
--
-- Extension mappings (tier 3 fallback):
-- ├─ .cpp ↔ .hpp, .h
-- ├─ .cxx ↔ .hxx, .h
-- ├─ .cc  ↔ .hh, .h
-- ├─ .hpp ↔ .cpp, .cxx, .cc
-- ├─ .hxx ↔ .cxx, .cpp
-- ├─ .hh  ↔ .cc, .cpp
-- └─ .h   ↔ .cpp, .cxx, .cc, .c

--- Switch between header and source files.
---
--- Uses a 3-tier fallback strategy:
--- 1. `:ClangdSwitchSourceHeader` — fastest, requires clangd_extensions.nvim
--- 2. `textDocument/switchSourceHeader` — direct LSP method call to clangd
--- 3. Manual extension mapping — tries all common C++ extension pairs
---
--- The manual fallback handles the full C++ extension matrix:
--- `.cpp` ↔ `.hpp`/`.h`, `.cxx` ↔ `.hxx`/`.h`, `.cc` ↔ `.hh`/`.h`,
--- and all reverse mappings. Checks each candidate path for existence.
keys.lang_map("cpp", "n", "<leader>ls", function()
	-- ── Tier 1: clangd_extensions command ─────────────────────────────
	if vim.fn.exists(":ClangdSwitchSourceHeader") == 2 then
		vim.cmd("ClangdSwitchSourceHeader")
		return
	end

	-- ── Tier 2: clangd LSP method ─────────────────────────────────────
	local clients = vim.lsp.get_clients({ bufnr = 0, name = "clangd" })
	if #clients > 0 then
		local params = { uri = vim.uri_from_bufnr(0) }
		clients[1]:request("textDocument/switchSourceHeader", params, function(err, result)
			if not err and result then
				vim.cmd.edit(vim.uri_to_fname(result))
			else
				vim.notify("No alternate file found", vim.log.levels.INFO, { title = "C++" })
			end
		end, 0)
		return
	end

	-- ── Tier 3: manual extension mapping ──────────────────────────────
	local ext = vim.fn.expand("%:e")
	---@type table<string, string[]> Extension → list of alternate extensions
	local alts = {
		cpp = { "hpp", "h" },
		cxx = { "hxx", "h" },
		cc = { "hh", "h" },
		hpp = { "cpp", "cxx", "cc" },
		hxx = { "cxx", "cpp" },
		hh = { "cc", "cpp" },
		h = { "cpp", "cxx", "cc", "c" },
	}

	local candidates = alts[ext]
	if candidates then
		local base = vim.fn.expand("%:p:r")
		for _, alt in ipairs(candidates) do
			local target = base .. "." .. alt
			if vim.fn.filereadable(target) == 1 then
				vim.cmd.edit(target)
				return
			end
		end
		vim.notify("No alternate file found", vim.log.levels.INFO, { title = "C++" })
	end
end, { desc = cpp_icon .. " Switch header/source" })

-- KEYMAPS — CODE INTELLIGENCE
--
-- Symbol information and documentation lookup.
-- C++ adds cppreference.com browser search as an alternative to
-- man pages, since the C++ standard library documentation is
-- best served by cppreference.

--- Show symbol information under cursor.
---
--- Prefers `:ClangdSymbolInfo` from clangd_extensions.nvim which shows
--- detailed type info, USR, and definition location. Falls back to
--- standard LSP hover if the extension is not loaded.
keys.lang_map("cpp", "n", "<leader>li", function()
	if vim.fn.exists(":ClangdSymbolInfo") == 2 then
		vim.cmd("ClangdSymbolInfo")
	else
		vim.lsp.buf.hover()
	end
end, { desc = icons.diagnostics.Info .. " Symbol info" })

--- Look up the word under cursor in man pages or cppreference.com.
---
--- Presents two options:
--- 1. **cppreference (search)** — opens a browser search on cppreference.com
---    for the word under cursor (best for STL types, algorithms, containers)
--- 2. **Man page** — tries sections 3 → 2 → any (best for POSIX/C functions)
---
--- If no word is under the cursor, shows a notification and returns.
keys.lang_map("cpp", "n", "<leader>lh", function()
	local word = vim.fn.expand("<cword>")
	if word == "" then
		vim.notify("No word under cursor", vim.log.levels.INFO, { title = "C++" })
		return
	end

	---@type { name: string, url?: string, action?: string }[]
	local refs = {
		{ name = "cppreference (search)", url = "https://en.cppreference.com/mwiki/index.php?search=" .. word },
		{ name = "Man page", action = "man" },
	}

	vim.ui.select(
		vim.tbl_map(function(r)
			return r.name
		end, refs),
		{ prompt = cpp_icon .. " Lookup '" .. word .. "':" },
		function(_, idx)
			if not idx then return end
			if refs[idx].url then
				vim.ui.open(refs[idx].url)
			elseif refs[idx].action == "man" then
				-- ── Section 3 (library) → 2 (syscalls) → any ─────────
				local ok = pcall(vim.cmd, "Man 3 " .. word)
				if not ok then
					ok = pcall(vim.cmd, "Man 2 " .. word)
					if not ok then pcall(vim.cmd, "Man " .. word) end
				end
			end
		end
	)
end, { desc = icons.ui.Note .. " Man / cppreference" })

-- KEYMAPS — PREPROCESSING & ASSEMBLY
--
-- Low-level inspection tools for understanding the C++ compilation
-- pipeline. Uses C++20 standard for both preprocessing and assembly.

--- Preprocess the current file (expand all macros, includes, templates).
---
--- Runs `cxx -E -std=c++20 <file>` which outputs the fully preprocessed
--- translation unit. C++ preprocessing can be significantly larger than
--- C due to template instantiations and header-only libraries.
keys.lang_map("cpp", "n", "<leader>le", function()
	local cxx = get_cxx()
	if not cxx then
		notify_no_cxx()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	vim.cmd.split()
	vim.cmd.terminal(string.format("%s -E -std=c++20 %s", cxx, vim.fn.shellescape(file)))
end, { desc = cpp_icon .. " Preprocess (expand macros)" })

--- Generate assembly output for the current file.
---
--- Runs `cxx -S -masm=intel -std=c++20` to produce Intel-syntax assembly.
--- C++ assembly includes name-mangled symbols; use `c++filt` to demangle.
keys.lang_map("cpp", "n", "<leader>la", function()
	local cxx = get_cxx()
	if not cxx then
		notify_no_cxx()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")
	local asm_file = vim.fn.expand("%:p:r") .. ".s"
	vim.cmd.split()
	vim.cmd.terminal(
		string.format(
			"%s -S -masm=intel -std=c++20 -o %s %s && cat %s",
			cxx,
			vim.fn.shellescape(asm_file),
			vim.fn.shellescape(file),
			vim.fn.shellescape(asm_file)
		)
	)
end, { desc = cpp_icon .. " Assembly output" })

-- KEYMAPS — TESTING & PROFILING
--
-- Test execution and memory analysis. Identical to C module but with
-- C++ title in notifications.
--
-- Test runner resolution:
-- ├─ cmake-tools.nvim  → :CMakeRunTest (if plugin loaded)
-- ├─ CTest             → ctest in build/ (if CTestTestfile.cmake exists)
-- ├─ Makefile           → make test (if Makefile exists)
-- └─ None              → error notification

--- Run tests using the best available test runner.
---
--- Resolution order:
--- 1. `cmake-tools.nvim` `:CMakeRunTest`
--- 2. CTest via `build/CTestTestfile.cmake`
--- 3. Make target `make test`
--- 4. Error notification if no runner found
keys.lang_map("cpp", "n", "<leader>lt", function()
	-- ── Strategy 1: cmake-tools.nvim ──────────────────────────────────
	if vim.fn.exists(":CMakeRun") == 2 then
		vim.cmd("CMakeRunTest")
		return
	end

	-- ── Strategy 2: CTest ─────────────────────────────────────────────
	if vim.fn.filereadable("build/CTestTestfile.cmake") == 1 then
		vim.cmd.split()
		vim.cmd.terminal("cd build && ctest --output-on-failure")
		return
	end

	-- ── Strategy 3: Make ──────────────────────────────────────────────
	if vim.fn.filereadable("Makefile") == 1 or vim.fn.filereadable("makefile") == 1 then
		vim.cmd.split()
		vim.cmd.terminal("make test")
		return
	end

	vim.notify("No test runner found (Makefile, CTest)", vim.log.levels.WARN, { title = "C++" })
end, { desc = icons.dev.Test .. " Run tests" })

--- Run Valgrind memory check on the compiled binary.
---
--- Requires:
--- 1. A compiled binary (same name as source without extension)
--- 2. Valgrind installed on the system
---
--- Valgrind flags:
--- - `--leak-check=full`       — report all memory leaks with details
--- - `--show-reachable=yes`    — also show blocks still reachable at exit
--- - `--track-origins=yes`     — track origins of uninitialized values
---
--- NOTE: Compile with `-g` (debug) for meaningful source-level output.
--- C++ smart pointers and RAII reduce but don't eliminate leak risks.
keys.lang_map("cpp", "n", "<leader>lp", function()
	local output = vim.fn.expand("%:p:r")
	if vim.fn.filereadable(output) ~= 1 then
		vim.notify("Compile first: <leader>lc", vim.log.levels.WARN, { title = "C++" })
		return
	end
	if vim.fn.executable("valgrind") ~= 1 then
		vim.notify("Install valgrind for memory checking", vim.log.levels.WARN, { title = "C++" })
		return
	end
	vim.cmd.split()
	vim.cmd.terminal("valgrind --leak-check=full --show-reachable=yes --track-origins=yes " .. vim.fn.shellescape(output))
end, { desc = icons.ui.Bug .. " Valgrind (memory check)" })

-- KEYMAPS — TOOLS
--
-- Development utilities: compile_commands.json generation and
-- clang-tidy automated fixes. Shared patterns with langs/c.lua.

--- Generate `compile_commands.json` for clangd LSP.
---
--- Strategy:
--- 1. `CMakeLists.txt` → `cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` + symlink
--- 2. `Makefile` + `bear` → `bear -- make`
--- 3. Neither → error with install instructions
keys.lang_map("cpp", "n", "<leader>lo", function()
	if vim.fn.filereadable("CMakeLists.txt") == 1 then
		vim.cmd.split()
		vim.cmd.terminal("cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && ln -sf build/compile_commands.json .")
		vim.notify("Generating via cmake…", vim.log.levels.INFO, { title = "C++" })
	elseif vim.fn.filereadable("Makefile") == 1 or vim.fn.filereadable("makefile") == 1 then
		if vim.fn.executable("bear") == 1 then
			vim.cmd.split()
			vim.cmd.terminal("bear -- make")
		else
			vim.notify(
				"Install bear: brew install bear\nor use cmake with -DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
				vim.log.levels.WARN,
				{ title = "C++" }
			)
		end
	else
		vim.notify("No CMakeLists.txt or Makefile found", vim.log.levels.WARN, { title = "C++" })
	end
end, { desc = icons.ui.Gear .. " Generate compile_commands.json" })

--- Apply clang-tidy automated fixes to the current file.
---
--- Auto-detects `compile_commands.json` in either the project root
--- or `build/` subdirectory for accurate analysis context.
keys.lang_map("cpp", "n", "<leader>lx", function()
	if vim.fn.executable("clang-tidy") ~= 1 then
		vim.notify("Install clang-tidy", vim.log.levels.WARN, { title = "C++" })
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.expand("%:p")

	---@type string
	local compile_db = ""
	if vim.fn.filereadable("compile_commands.json") == 1 then
		compile_db = "-p " .. vim.fn.getcwd()
	elseif vim.fn.filereadable("build/compile_commands.json") == 1 then
		compile_db = "-p build"
	end

	vim.cmd.split()
	vim.cmd.terminal(string.format("clang-tidy --fix %s %s", compile_db, vim.fn.shellescape(file)))
end, { desc = cpp_icon .. " Clang-tidy fix" })

-- KEYMAPS — DEBUG
--
-- DAP integration via codelldb (LLVM debug adapter).
-- Requires a binary compiled with `-g` (debug symbols).
-- After loading, all core DAP keymaps work:
-- <leader>dc, <leader>db, <leader>di, <leader>do, F5, F9, etc.

--- Start or continue a DAP debug session.
---
--- Saves the buffer, then calls `dap.continue()` which either resumes
--- a paused session or launches a new one using the codelldb adapter.
---
--- NOTE: The binary must be compiled with `-g` for source-level
--- debugging. Use `<leader>lc` (compile debug) before debugging.
keys.lang_map("cpp", "n", "<leader>ld", function()
	vim.cmd("silent! write")
	local ok, dap = pcall(require, "dap")
	if not ok then
		vim.notify("nvim-dap not available", vim.log.levels.WARN, { title = "C++" })
		return
	end
	dap.continue()
end, { desc = icons.dev.Debug .. " Debug (codelldb)" })

-- KEYMAPS — CMAKE SUB-GROUP
--
-- CMake project management keymaps under <leader>lm prefix.
-- Integrates with cmake-tools.nvim when available, falls back to
-- direct cmake CLI commands otherwise.
-- Shared pattern with langs/c.lua — both register cmake-tools.nvim.

--- CMake sub-group placeholder (which-key group header).
keys.lang_map("cpp", "n", "<leader>lm", function() end, {
	desc = icons.ui.Gear .. " CMake",
})

--- CMake: configure and generate build system.
---
--- Prefers `cmake-tools.nvim` `:CMakeGenerate` if available, otherwise
--- falls back to direct `cmake -B build` with compile commands export.
keys.lang_map("cpp", "n", "<leader>lmc", function()
	if vim.fn.exists(":CMakeGenerate") == 2 then
		vim.cmd("CMakeGenerate")
	elseif vim.fn.executable("cmake") == 1 then
		vim.cmd.split()
		vim.cmd.terminal("cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON")
	else
		vim.notify("cmake not found", vim.log.levels.WARN, { title = "C++" })
	end
end, { desc = icons.ui.Gear .. " Configure" })

--- CMake: build the project.
keys.lang_map("cpp", "n", "<leader>lmb", function()
	if vim.fn.exists(":CMakeBuild") == 2 then
		vim.cmd("CMakeBuild")
	elseif vim.fn.executable("cmake") == 1 then
		vim.cmd.split()
		vim.cmd.terminal("cmake --build build")
	else
		vim.notify("cmake not found", vim.log.levels.WARN, { title = "C++" })
	end
end, { desc = icons.dev.Build .. " Build" })

--- CMake: run the selected launch target.
---
--- Requires `cmake-tools.nvim` to be loaded.
keys.lang_map("cpp", "n", "<leader>lmr", function()
	if vim.fn.exists(":CMakeRun") == 2 then
		vim.cmd("CMakeRun")
	else
		vim.notify("cmake-tools.nvim not loaded", vim.log.levels.WARN, { title = "C++" })
	end
end, { desc = icons.ui.Play .. " Run" })

--- CMake: select the launch target from available executables.
keys.lang_map("cpp", "n", "<leader>lms", function()
	if vim.fn.exists(":CMakeSelectLaunchTarget") == 2 then
		vim.cmd("CMakeSelectLaunchTarget")
	else
		vim.notify("cmake-tools.nvim not loaded", vim.log.levels.WARN, { title = "C++" })
	end
end, { desc = icons.ui.Target .. " Select target" })

--- CMake: clean the build directory.
keys.lang_map("cpp", "n", "<leader>lmk", function()
	if vim.fn.exists(":CMakeClean") == 2 then
		vim.cmd("CMakeClean")
	elseif vim.fn.executable("cmake") == 1 then
		vim.cmd.split()
		vim.cmd.terminal("cmake --build build --target clean")
	else
		vim.notify("cmake not found", vim.log.levels.WARN, { title = "C++" })
	end
end, { desc = icons.ui.Close .. " Clean" })

--- CMake: select the build type.
---
--- Build types:
--- - `Debug`          — no optimization, full debug symbols
--- - `Release`        — full optimization, no debug symbols
--- - `RelWithDebInfo` — optimization + debug symbols
--- - `MinSizeRel`     — optimize for binary size
keys.lang_map("cpp", "n", "<leader>lmt", function()
	if vim.fn.exists(":CMakeSelectBuildType") == 2 then
		vim.cmd("CMakeSelectBuildType")
	else
		---@type string[]
		local build_types = { "Debug", "Release", "RelWithDebInfo", "MinSizeRel" }
		vim.ui.select(build_types, { prompt = "Build type:" }, function(choice)
			if choice then
				vim.cmd.split()
				vim.cmd.terminal("cmake -B build -DCMAKE_BUILD_TYPE=" .. choice .. " -DCMAKE_EXPORT_COMPILE_COMMANDS=ON")
			end
		end)
	end
end, { desc = icons.ui.List .. " Build type" })

return {}
