-- ═══════════════════════════════════════════════════════════════════════════
-- @file        tests/run.lua
-- @description Dependency-free unit checks for NvimEnterprise core modules.
--              Run with: bash tests/run.sh
-- @author      ca971
-- @license     MIT
-- @since       2026-12-21
-- ═══════════════════════════════════════════════════════════════════════════

local total = 0
local failed = 0

local function test(name, fn)
	total = total + 1
	local ok, err = xpcall(fn, debug.traceback)
	if ok then
		print(string.format("ok %d - %s", total, name))
	else
		failed = failed + 1
		print(string.format("not ok %d - %s\n%s", total, name, tostring(err)))
	end
end

local function expect_contains(haystack, needle)
	if type(haystack) ~= "string" or not haystack:find(needle, 1, true) then
		error(string.format("expected %q to contain %q", tostring(haystack), needle), 2)
	end
end

_G.NvimConfig = { settings = {}, state = { active_user = "default" } }

test("core.version is semantic and at_least is consistent", function()
	local version = require("core.version")
	local current = version.string()
	assert(type(current) == "string" and current:match("^%d+%.%d+%.%d+") ~= nil, current)
	assert(version.at_least(version.major, version.minor, version.patch))
	assert(not version.at_least(version.major + 1, 0, 0))
end)

test("security validates symlinked config paths and rejects path prefixes", function()
	local security = require("core.security")
	local cfg = vim.fn.stdpath("config")
	local real = vim.fn.fnamemodify(vim.fn.resolve(cfg), ":p"):gsub("/+$", "")

	assert(security:validate_path(cfg .. "/lua/core/security.lua"))
	assert(security:validate_path(real .. "/init.lua"))
	assert(not security:validate_path(real .. "-evil/init.lua"))
	assert(not security:validate_path("/etc/passwd"))
end)

test("security.validate_namespace accepts safe names only", function()
	local security = require("core.security")
	assert(security:validate_namespace("default"))
	assert(security:validate_namespace("jane-doe_2"))
	assert(not security:validate_namespace("1bad"))
	assert(not security:validate_namespace("../evil"))
	assert(not security:validate_namespace("core"))
	assert(not security:validate_namespace(string.rep("a", 65)))
end)

test("utils.deep_merge merges nested tables without mutating the base", function()
	local utils = require("core.utils")
	local base = { ui = { theme = "dark", font_size = 14 }, plugins = { "a" } }
	local merged = utils.deep_merge(base, { ui = { font_size = 16 }, plugins = { "b" } })
	assert(merged.ui.theme == "dark")
	assert(merged.ui.font_size == 16)
	assert(merged.plugins[1] == "b")
	assert(base.ui.font_size == 14)
end)

test("settings load and the merged defaults pass type validation", function()
	local security = require("core.security")
	local settings = require("core.settings")
	settings:load()
	local valid, errors = security:validate_settings(settings:all())
	assert(valid, table.concat(errors, "\n"))
	assert(type(settings:get("ui.colorscheme")) == "string")
	assert(settings:get("no.such.setting", "fallback") == "fallback")
end)

test("security.validate_settings reports a bad type", function()
	local security = require("core.security")
	local valid, errors = security:validate_settings({ editor = { tab_size = "4" } })
	assert(not valid)
	expect_contains(table.concat(errors, "\n"), "editor.tab_size")
end)

test("plugin spec collection does not eagerly require LuaSnip or Telescope", function()
	require("core.settings"):load()
	package.loaded["luasnip"] = nil
	package.loaded["telescope.themes"] = nil

	assert(type(require("plugins.code.luasnips")) == "table")
	assert(package.loaded["luasnip"] == nil, "LuaSnip was required while collecting its spec")

	assert(type(require("plugins.ui.dressing")) == "table")
	assert(package.loaded["telescope.themes"] == nil, "Telescope was required while collecting the dressing spec")
end)

test("the active colorscheme exists in the curated registry", function()
	local settings = require("core.settings"):load()
	local colorschemes = settings:get("colorschemes", {})
	assert(colorschemes[settings:get("ui.colorscheme")] ~= nil)

	local themes = require("config.colorscheme_manager.themes")
	assert(vim.tbl_count(themes) == 26)
	assert(require("config.colorscheme_manager").THEME_REGISTRY == themes)
end)

test("Go exposes only the neotest-golang adapter", function()
	local settings = require("core.settings"):load()
	local original = vim.deepcopy(settings:get("languages.enabled", {}))
	if not vim.tbl_contains(settings:all().languages.enabled, "go") then
		table.insert(settings:all().languages.enabled, "go")
	end
	package.loaded["langs.go"] = nil
	local ok, specs = pcall(require, "langs.go")
	settings:all().languages.enabled = original
	assert(ok, specs)

	local adapters = {}
	for _, spec in ipairs(specs) do
		if spec[1] == "nvim-neotest/neotest" then
			for _, dependency in ipairs(spec.dependencies or {}) do
				local name = type(dependency) == "string" and dependency or dependency[1]
				if name and name:find("neotest-", 1, true) then adapters[#adapters + 1] = name end
			end
		end
	end
	assert(#adapters == 1, "expected one Go neotest adapter, got " .. #adapters)
	assert(adapters[1] == "fredrikaverpil/neotest-golang")
end)

test("the default language set is a small valid core", function()
	local settings = require("core.settings"):load()
	local enabled = settings:get("languages.enabled", {})
	assert(#enabled > 0 and #enabled <= 12, "unexpected default language count: " .. #enabled)
	for _, lang in ipairs(enabled) do
		local path = vim.fn.stdpath("config") .. "/lua/langs/" .. lang .. ".lua"
		assert(vim.fn.filereadable(path) == 1, "missing language module: " .. lang)
	end
end)

test("Markdown uses render-markdown as the only inline renderer", function()
	local settings = require("core.settings"):load()
	assert(settings:get("plugins.markview") == nil)

	assert(type(require("langs.markdown.keymaps")) == "table")

	local ids = {}
	for _, spec in ipairs(require("langs.markdown")) do
		if type(spec) == "table" and type(spec[1]) == "string" then ids[spec[1]:lower()] = true end
	end
	assert(ids["meanderingprogrammer/render-markdown.nvim"])
	assert(not ids["lukas-reineke/headlines.nvim"])
	assert(not ids["oxy2dev/markview.nvim"])
end)

test("treesitter auto_install is a resolved boolean", function()
	require("core.settings"):load()
	local spec
	for _, item in ipairs(require("plugins.code.treesitter")) do
		if type(item) == "table" and item[1] == "nvim-treesitter/nvim-treesitter" then
			spec = item
			break
		end
	end
	assert(spec, "nvim-treesitter spec not found")
	assert(type(spec.opts.auto_install) == "boolean", type(spec.opts.auto_install))
end)

test("utils facade preserves helpers from every extracted section", function()
	local utils = require("core.utils")
	for _, name in ipairs({
		"deep_merge",
		"trim",
		"read_file",
		"require_or",
		"defer",
		"augroup",
		"icon",
		"validate_type",
		"format_ms",
		"measure",
	}) do
		assert(type(utils[name]) == "function", "missing utils." .. name)
	end
end)

test("lualine split modules expose the expected facade", function()
	require("core.settings"):load()
	local shared = require("plugins.ui.lualine.shared")
	local components = require("plugins.ui.lualine.components")
	assert(type(shared.comp) == "function")
	assert(type(shared.setting) == "function")
	assert(type(shared.C) == "table")
	assert(type(components.lang_runtime) == "function")
	assert(type(components.apply_datetime_hl) == "function")
	assert(type(require("plugins.ui.lualine")) == "table")
end)

test("neo-tree split preserves the action module facade", function()
	require("core.settings"):load()
	local actions = require("plugins.editor.neo-tree.actions")
	assert(type(actions) == "table")
	assert(type(actions.apply_highlights) == "function")
	assert(type(actions.copy_path) == "function")
	assert(type(actions.file_info_popup) == "function")
	assert(type(actions.NO_REPLACE_TYPES) == "table")
	assert(type(require("plugins.editor.neo-tree")) == "table")
end)

print(string.format("%d passed, %d failed", total - failed, failed))
if failed > 0 then vim.cmd("cquit 1") end
