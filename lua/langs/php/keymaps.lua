---@file lua/langs/php/keymaps.lua
---@description php buffer-local keymaps and their helpers.
---@module "langs.php.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings = require("core.settings")
if not settings:is_language_enabled("php") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string PHP Nerd Font icon (trailing whitespace stripped)
local php_icon = icons.lang.php:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group label for PHP buffers.
-- The group is buffer-local and only visible when filetype == "php".

keys.lang_group("php", "PHP", php_icon)

-- HELPERS
--
-- PHP interpreter detection, Laravel project detection, PHP tag
-- stripping, and notification utilities. All functions are
-- module-local and not exposed to consumers.

--- Detect the PHP interpreter.
---
--- ```lua
--- local php = get_php()
--- if php then vim.cmd.terminal(php .. " script.php") end
--- ```
---
---@return string|nil php `"php"` if available, `nil` otherwise
---@private
local function get_php()
	if vim.fn.executable("php") == 1 then return "php" end
	return nil
end

--- Notify the user that PHP is not found in `$PATH`.
---
--- Centralizes the error notification to avoid repetition across
--- all keymaps that require the PHP binary.
---
---@return nil
---@private
local function notify_no_php()
	vim.notify("PHP not found", vim.log.levels.ERROR, { title = "PHP" })
end

--- Check if the current project is a Laravel project.
---
--- Laravel projects are identified by the presence of an `artisan`
--- file in the current working directory.
---
--- ```lua
--- if is_laravel() then ... end
--- ```
---
---@return boolean is_laravel `true` if `artisan` file exists in CWD
---@private
local function is_laravel()
	return vim.fn.filereadable("artisan") == 1
end

--- Check for Laravel and notify if not detected.
---
--- Combines the `is_laravel()` check with a notification, used as
--- a guard in all Artisan keymaps to avoid repetition.
---
--- ```lua
--- if not check_laravel() then return end
--- ```
---
---@return boolean is_laravel `true` if in a Laravel project, `false` with notification
---@private
local function check_laravel()
	if is_laravel() then return true end
	vim.notify("Not a Laravel project (no artisan file)", vim.log.levels.INFO, { title = "PHP" })
	return false
end

--- Strip PHP opening tags from a code string.
---
--- Removes `<?php` and `<?` prefixes (with optional whitespace)
--- from code before passing it to `php -r` for evaluation.
---
--- ```lua
--- strip_php_tags("<?php echo 'hello';")  --> "echo 'hello';"
--- strip_php_tags("echo 'hello';")         --> "echo 'hello';"
--- ```
---
---@param code string PHP code that may contain opening tags
---@return string stripped Code with opening tags removed
---@private
local function strip_php_tags(code)
	return code:gsub("^<%?php%s*", ""):gsub("^<%?%s*", "")
end

--- Run an artisan command in a terminal split.
---
--- Guards against non-Laravel projects, then opens a terminal
--- split with the artisan command.
---
--- ```lua
--- run_artisan("serve")
--- run_artisan("migrate:fresh --seed")
--- ```
---
---@param subcommand string Artisan subcommand (e.g. `"serve"`, `"tinker"`)
---@return boolean launched `true` if launched, `false` if not a Laravel project
---@private
local function run_artisan(subcommand)
	if not check_laravel() then return false end
	vim.cmd.split()
	vim.cmd.terminal("php artisan " .. subcommand)
	return true
end

-- KEYMAPS — RUN
--
-- File execution and line/selection evaluation.
-- PHP opening tags (<?php, <?) are automatically stripped when
-- evaluating lines/selections via `php -r`.

--- Run the current PHP file in a terminal split.
---
--- Saves the buffer before execution.
keys.lang_map("php", "n", "<leader>lr", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.shellescape(vim.fn.expand("%:p"))
	vim.cmd.split()
	vim.cmd.terminal(php .. " " .. file)
end, { desc = icons.ui.Play .. " Run file" })

--- Run the current PHP file with user-provided arguments.
---
--- Prompts for arguments via `vim.ui.input()`, then executes in a
--- terminal split. Aborts silently if the user cancels the prompt.
keys.lang_map("php", "n", "<leader>lR", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end
	vim.cmd("silent! write")
	local file = vim.fn.shellescape(vim.fn.expand("%:p"))
	vim.ui.input({ prompt = "Arguments: " }, function(args)
		if args == nil then return end
		vim.cmd.split()
		vim.cmd.terminal(php .. " " .. file .. " " .. args)
	end)
end, { desc = icons.ui.Play .. " Run with arguments" })

--- Execute the current line as PHP code.
---
--- Strips PHP opening tags (`<?php`, `<?`) before passing to
--- `php -r`. Skips silently if the line is empty after stripping.
keys.lang_map("php", "n", "<leader>le", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end
	local line = strip_php_tags(vim.api.nvim_get_current_line():gsub("^%s+", ""))
	if line == "" then return end
	vim.cmd.split()
	vim.cmd.terminal(php .. " -r " .. vim.fn.shellescape(line))
end, { desc = php_icon .. " Execute current line" })

--- Execute the visual selection as PHP code.
---
--- Yanks the selection into register `z`, strips PHP opening tags,
--- then passes it to `php -r` in a terminal split.
keys.lang_map("php", "v", "<leader>le", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end
	vim.cmd('noautocmd normal! "zy')
	local code = strip_php_tags(vim.fn.getreg("z"))
	if code == "" then return end
	vim.cmd.split()
	vim.cmd.terminal(php .. " -r " .. vim.fn.shellescape(code))
end, { desc = php_icon .. " Execute selection" })

-- KEYMAPS — TEST
--
-- Test execution with auto-detection of the test runner.
-- Supports Pest (Laravel-native), PHPUnit (classic), and
-- Laravel Sail (Docker-based). Test-under-cursor uses treesitter
-- to detect the method name for `--filter`.

--- Run the full test suite (auto-detects Pest, PHPUnit, or Sail).
---
--- Detection strategy (first match wins):
--- 1. `vendor/bin/pest`    → Pest (Laravel-native, BDD-style)
--- 2. `vendor/bin/phpunit` → PHPUnit (classic xUnit)
--- 3. Laravel + `sail`     → `sail test` (Docker environment)
--- 4. None found           → notification
keys.lang_map("php", "n", "<leader>lt", function()
	vim.cmd("silent! write")

	---@type string|nil
	local cmd
	if vim.fn.filereadable("vendor/bin/pest") == 1 then
		cmd = "vendor/bin/pest --colors=always"
	elseif vim.fn.filereadable("vendor/bin/phpunit") == 1 then
		cmd = "vendor/bin/phpunit --colors=always"
	elseif is_laravel() and vim.fn.executable("sail") == 1 then
		cmd = "sail test"
	end

	if not cmd then
		vim.notify("No test runner found (PHPUnit/Pest)", vim.log.levels.WARN, { title = "PHP" })
		return
	end

	vim.cmd.split()
	vim.cmd.terminal(cmd)
end, { desc = icons.dev.Test .. " Run tests" })

--- Run the test method under cursor.
---
--- Uses treesitter to walk up the AST from the cursor position until
--- a `method_declaration` node is found, then extracts its name for
--- the `--filter` argument. Falls back to running all tests if no
--- method is found.
keys.lang_map("php", "n", "<leader>lT", function()
	vim.cmd("silent! write")

	-- ── Detect test method via treesitter ─────────────────────────
	---@type TSNode|nil
	local node = vim.treesitter.get_node()
	---@type string|nil
	local method_name = nil

	while node do
		if node:type() == "method_declaration" then
			local name_node = node:field("name")[1]
			if name_node then method_name = vim.treesitter.get_node_text(name_node, 0) end
			break
		end
		node = node:parent()
	end

	---@type string
	local filter = method_name and (" --filter=" .. vim.fn.shellescape(method_name)) or ""

	---@type string|nil
	local cmd
	if vim.fn.filereadable("vendor/bin/pest") == 1 then
		cmd = "vendor/bin/pest --colors=always" .. filter
	elseif vim.fn.filereadable("vendor/bin/phpunit") == 1 then
		cmd = "vendor/bin/phpunit --colors=always" .. filter
	end

	if not cmd then
		vim.notify("No test runner found", vim.log.levels.WARN, { title = "PHP" })
		return
	end

	vim.cmd.split()
	vim.cmd.terminal(cmd)
end, { desc = icons.dev.Test .. " Test under cursor" })

-- KEYMAPS — DEBUG
--
-- DAP integration via php-debug-adapter (Xdebug).
--
-- <leader>ld starts or continues a debug session. The adapter is
-- auto-configured by mason-nvim-dap. Xdebug must be enabled in
-- php.ini for debugging to work.

--- Start or continue a DAP debug session.
---
--- Saves the buffer, then calls `dap.continue()` which either resumes
--- a paused session or starts listening for an Xdebug connection.
---
--- Prerequisites:
--- - `php-debug-adapter` installed via Mason
--- - Xdebug configured in `php.ini`:
---   ```ini
---   xdebug.mode = debug
---   xdebug.start_with_request = yes
---   ```
keys.lang_map("php", "n", "<leader>ld", function()
	vim.cmd("silent! write")
	local ok, dap = pcall(require, "dap")
	if not ok then
		vim.notify("nvim-dap not available", vim.log.levels.WARN, { title = "PHP" })
		return
	end
	dap.continue()
end, { desc = icons.dev.Debug .. " Debug (Xdebug)" })

-- KEYMAPS — REPL & SERVER
--
-- Interactive REPL and PHP built-in development server.
-- REPL prefers Laravel Tinker → PsySH → php -a.

--- Open an interactive PHP REPL in a terminal split.
---
--- Resolution order:
--- 1. Laravel project → `php artisan tinker` (enhanced, Eloquent-aware)
--- 2. `psysh` available → PsySH (better completion, docs, error handling)
--- 3. Fallback → `php -a` (built-in interactive mode, minimal features)
keys.lang_map("php", "n", "<leader>lc", function()
	---@type string
	local cmd
	if is_laravel() then
		cmd = "php artisan tinker"
	elseif vim.fn.executable("psysh") == 1 then
		cmd = "psysh"
	else
		cmd = "php -a"
	end
	vim.cmd.split()
	vim.cmd.terminal(cmd)
end, { desc = icons.ui.Terminal .. " REPL" })

--- Start the PHP built-in development server.
---
--- Prompts for a port number (default: 8000), then starts `php -S`
--- serving from the `public/` directory (Laravel convention) or
--- the current directory if `public/` doesn't exist.
keys.lang_map("php", "n", "<leader>ls", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end

	---@type string
	local docroot = vim.fn.isdirectory("public") == 1 and "public" or "."

	vim.ui.input({ prompt = "Port: ", default = "8000" }, function(port)
		if not port then return end
		vim.cmd.split()
		vim.cmd.terminal(string.format("%s -S localhost:%s -t %s", php, port, docroot))
		vim.notify("Server: http://localhost:" .. port, vim.log.levels.INFO, { title = "PHP" })
	end)
end, { desc = icons.dev.Server .. " Serve" })

-- KEYMAPS — TOOLS
--
-- PHP runtime information and OPcache management.

--- Show PHP version and loaded extensions.
---
--- Displays `php -v` output plus the first 30 loaded extensions
--- from `php -m` in a single notification.
keys.lang_map("php", "n", "<leader>lv", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end
	local version = vim.fn.system(php .. " -v"):gsub("\n$", "")
	local extensions = vim.fn.system(php .. " -m 2>/dev/null | head -30"):gsub("\n$", "")
	vim.notify(version .. "\n\nLoaded extensions:\n" .. extensions, vim.log.levels.INFO, { title = "PHP" })
end, { desc = icons.diagnostics.Info .. " PHP version info" })

--- Clear the PHP OPcache.
---
--- Runs `php -r "opcache_reset();"` to invalidate all cached
--- opcode. Useful during development when class/function changes
--- are not reflected due to OPcache.
keys.lang_map("php", "n", "<leader>lx", function()
	local php = get_php()
	if not php then
		notify_no_php()
		return
	end
	vim.fn.system(php .. ' -r "opcache_reset();"')
	vim.notify("OPcache cleared", vim.log.levels.INFO, { title = "PHP" })
end, { desc = icons.ui.Refresh .. " Clear opcode cache" })

-- KEYMAPS — DOCUMENTATION
--
-- LSP hover for class info and php.net documentation lookup
-- using the underscore-to-hyphen convention for function names.

--- Show class/method info via LSP hover.
---
--- Displays the signature, type info, and PHPDoc documentation
--- for the symbol under the cursor in a floating window.
keys.lang_map("php", "n", "<leader>li", function()
	vim.lsp.buf.hover()
end, { desc = icons.diagnostics.Info .. " Class info" })

--- Open php.net documentation for the function under cursor.
---
--- PHP documentation URLs use hyphens instead of underscores
--- for function names (e.g. `array_map` → `array-map`).
--- Opens the corresponding php.net manual page in the browser.
keys.lang_map("php", "n", "<leader>lh", function()
	local word = vim.fn.expand("<cword>")
	if word == "" then return end
	local doc_name = word:gsub("_", "-")
	vim.ui.open("https://www.php.net/manual/en/function." .. doc_name .. ".php")
end, { desc = icons.ui.Note .. " PHP docs" })

-- KEYMAPS — COMPOSER SUB-GROUP
--
-- Package management via Composer. All commands run in a terminal
-- split for real-time output.

--- Register the Composer sub-group placeholder for which-key.
---
--- This no-op keymap exists solely to create a labeled group in
--- which-key's popup menu under `<leader>lm`.
keys.lang_map("php", "n", "<leader>lm", function() end, {
	desc = icons.ui.Package .. " Composer",
})

--- Install all Composer dependencies.
---
--- Runs `composer install` which reads `composer.json` and installs
--- all required packages into `vendor/`.
keys.lang_map("php", "n", "<leader>lmi", function()
	vim.cmd.split()
	vim.cmd.terminal("composer install")
end, { desc = icons.ui.Package .. " Install" })

--- Update all Composer dependencies.
---
--- Runs `composer update` which updates all packages to the latest
--- versions allowed by `composer.json` constraints.
keys.lang_map("php", "n", "<leader>lmu", function()
	vim.cmd.split()
	vim.cmd.terminal("composer update")
end, { desc = icons.ui.Refresh .. " Update" })

--- Add a new Composer dependency.
---
--- Prompts for the package name (e.g. `laravel/framework`), then
--- runs `composer require <package>`. Aborts silently if cancelled.
keys.lang_map("php", "n", "<leader>lmr", function()
	vim.ui.input({ prompt = "Package: " }, function(pkg)
		if not pkg or pkg == "" then return end
		vim.cmd.split()
		vim.cmd.terminal("composer require " .. pkg)
	end)
end, { desc = icons.ui.Plus .. " Require package" })

--- Regenerate the Composer autoloader.
---
--- Runs `composer dump-autoload -o` which rebuilds the optimized
--- class map. Required after adding new classes without Composer.
keys.lang_map("php", "n", "<leader>lmd", function()
	vim.cmd.split()
	vim.cmd.terminal("composer dump-autoload -o")
end, { desc = icons.ui.Refresh .. " Dump autoload" })

-- KEYMAPS — ARTISAN SUB-GROUP (LARAVEL)
--
-- Laravel Artisan CLI commands for development workflows.
-- All Artisan keymaps are guarded by `check_laravel()` — they
-- silently abort with a notification outside Laravel projects.
--
-- Supports: serve, make (19 types), migrate (5 variants),
-- route:list, cache:clear (4 caches), and tinker.

--- Register the Artisan sub-group placeholder for which-key.
---
--- Guards against non-Laravel projects. The empty function acts
--- as a group placeholder — which-key intercepts the prefix.
keys.lang_map("php", "n", "<leader>la", function()
	check_laravel()
end, {
	desc = icons.ui.Rocket .. " Artisan (Laravel)",
})

--- Start the Laravel development server.
---
--- Runs `php artisan serve` which starts a local development server
--- on port 8000 (configurable via `--port`).
keys.lang_map("php", "n", "<leader>las", function()
	run_artisan("serve")
end, { desc = icons.dev.Server .. " Serve" })

--- Create a new Laravel component via `artisan make:*`.
---
--- Presents a list of 19 component types (model, controller,
--- migration, middleware, etc.) via `vim.ui.select()`, then
--- prompts for the component name.
keys.lang_map("php", "n", "<leader>lam", function()
	if not check_laravel() then return end

	---@type string[]
	local types = {
		"model",
		"controller",
		"migration",
		"middleware",
		"request",
		"resource",
		"command",
		"event",
		"listener",
		"job",
		"mail",
		"notification",
		"policy",
		"provider",
		"seeder",
		"factory",
		"test",
		"component",
		"livewire",
	}

	vim.ui.select(types, { prompt = "Make:" }, function(type)
		if not type then return end
		vim.ui.input({ prompt = "Name: " }, function(name)
			if not name or name == "" then return end
			run_artisan("make:" .. type .. " " .. name)
		end)
	end)
end, { desc = icons.ui.Plus .. " Make" })

--- Run database migrations via `artisan migrate`.
---
--- Presents a list of migration variants:
--- - `migrate` — run pending migrations
--- - `migrate:fresh` — drop all tables + migrate
--- - `migrate:fresh --seed` — drop + migrate + seed
--- - `migrate:rollback` — rollback last batch
--- - `migrate:status` — show migration status
keys.lang_map("php", "n", "<leader>lag", function()
	if not check_laravel() then return end

	---@type { name: string, cmd: string }[]
	local actions = {
		{ name = "migrate", cmd = "migrate" },
		{ name = "migrate:fresh", cmd = "migrate:fresh" },
		{ name = "migrate:fresh --seed", cmd = "migrate:fresh --seed" },
		{ name = "migrate:rollback", cmd = "migrate:rollback" },
		{ name = "migrate:status", cmd = "migrate:status" },
	}

	vim.ui.select(
		vim.tbl_map(function(a)
			return a.name
		end, actions),
		{ prompt = "Migration:" },
		function(_, idx)
			if idx then run_artisan(actions[idx].cmd) end
		end
	)
end, { desc = icons.dev.Database .. " Migrate" })

--- Show all registered routes via `artisan route:list`.
keys.lang_map("php", "n", "<leader>lar", function()
	run_artisan("route:list")
end, { desc = icons.ui.List .. " Route list" })

--- Clear all Laravel caches.
---
--- Runs four cache-clearing commands in sequence:
--- 1. `cache:clear` — application cache
--- 2. `config:clear` — configuration cache
--- 3. `view:clear` — compiled Blade templates
--- 4. `route:clear` — route cache
keys.lang_map("php", "n", "<leader>lac", function()
	if not check_laravel() then return end
	vim.cmd.split()
	vim.cmd.terminal(
		"php artisan cache:clear"
			.. " && php artisan config:clear"
			.. " && php artisan view:clear"
			.. " && php artisan route:clear"
	)
end, { desc = icons.ui.Close .. " Cache clear" })

--- Open Laravel Tinker REPL.
---
--- Tinker is Laravel's REPL built on PsySH, with full access
--- to Eloquent models, facades, and the application container.
keys.lang_map("php", "n", "<leader>lat", function()
	run_artisan("tinker")
end, { desc = icons.ui.Terminal .. " Tinker" })

return {}
