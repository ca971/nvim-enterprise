---@file lua/plugins/editor/mini-align/commands.lua
---@description User commands, autocmds and lualine component for mini.align.
---@module "plugins.editor.mini-align.commands"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local core = require("plugins.editor.mini-align.core")
local apply_highlights = core.apply_highlights
local auto_detect_preset = core.auto_detect_preset
local clear_virtual_hints = core.clear_virtual_hints
local fg_of = core.fg_of
local icons = core.icons
local notify = core.notify
local registry = core.registry
local show_virtual_hint = core.show_virtual_hint
local smart_align = core.smart_align

-- USER COMMANDS
--
-- Ex commands for command-line access to alignment features.
-- All commands include tab-completion where applicable.

--- Register all `:Align*` user commands.
---
--- Commands:
--- - `:AlignPreset <name>` — Apply a named preset (tab-complete)
--- - `:AlignListPresets`   — List all presets grouped by category
--- - `:AlignSmart`         — Run smart auto-detect alignment
--- - `:AlignInfo`          — Show context info for current buffer
--- - `:AlignLangs`         — Show language loading status dashboard
---
---@return nil
---@private
local function setup_user_commands()
	-- ── :AlignPreset <name> ──────────────────────────────────────
	vim.api.nvim_create_user_command("AlignPreset", function(opts)
		local name = opts.args
		if not registry.is_registered(name) then
			local available = vim.tbl_keys(registry.get_all())
			table.sort(available)
			notify(
				string.format(
					"Unknown preset '%s'.\nCurrently loaded (%d):\n  %s",
					name,
					#available,
					table.concat(available, "\n  ")
				),
				vim.log.levels.ERROR,
				icons.diagnostics.Error
			)
			return
		end
		registry.apply_preset(name)
	end, {
		nargs = 1,
		desc = "Apply a named mini.align preset",
		complete = function()
			local names = vim.tbl_keys(registry.get_all())
			table.sort(names)
			return names
		end,
	})

	-- ── :AlignListPresets ────────────────────────────────────────
	vim.api.nvim_create_user_command("AlignListPresets", function()
		local all = registry.get_all()
		---@type table<string, table[]>
		local by_cat = {}
		for name, p in pairs(all) do
			local cat = p.category or "other"
			if not by_cat[cat] then by_cat[cat] = {} end
			by_cat[cat][#by_cat[cat] + 1] = {
				name = name,
				icon = p.icon,
				description = p.description,
				pattern = p.split_pattern,
				lang = p.lang,
			}
		end

		---@type string[]
		local lines = {
			icons.ui.Pencil .. "  mini.align — Loaded Presets",
			string.rep("-", 68),
			"",
		}
		local cats = vim.tbl_keys(by_cat)
		table.sort(cats)
		for _, cat in ipairs(cats) do
			local entries = by_cat[cat]
			table.sort(entries, function(a, b)
				return a.name < b.name
			end)
			lines[#lines + 1] = string.format("  [%s]  (%d)", cat:upper(), #entries)
			for _, p in ipairs(entries) do
				local lang_tag = p.lang and string.format(" {%s}", p.lang) or ""
				lines[#lines + 1] = string.format("    %s  %-28s  %s%s", p.icon, p.name, p.description, lang_tag)
			end
			lines[#lines + 1] = ""
		end
		lines[#lines + 1] = string.format(
			"  Total: %d presets (%d generic + %d language)",
			registry.count(),
			registry.count_generic(),
			registry.count_lang()
		)
		notify(table.concat(lines, "\n"), vim.log.levels.INFO, icons.ui.List)
	end, {
		nargs = 0,
		desc = "List all currently loaded mini.align presets",
	})

	-- ── :AlignSmart ──────────────────────────────────────────────
	vim.api.nvim_create_user_command("AlignSmart", function()
		smart_align()
	end, {
		nargs = 0,
		desc = "Smart auto-detect alignment",
	})

	-- ── :AlignInfo ───────────────────────────────────────────────
	vim.api.nvim_create_user_command("AlignInfo", function()
		local ft = vim.bo.filetype
		local preset_name = auto_detect_preset()
		local preset = preset_name and registry.get(preset_name)
		local ft_only = registry.get_ft_presets_only(ft)
		local ft_all = registry.get_for_filetype(ft)
		local loaded = registry.get_loaded_languages()
		local pending = registry.get_pending_languages()

		---@type string[]
		local lines = {
			icons.ui.Pencil .. "  mini.align Context",
			string.rep("-", 54),
			"  Filetype       : " .. (ft ~= "" and ft or "(none)"),
			"  Detected       : " .. (preset and (preset.icon .. "  " .. preset_name) or "none"),
			"  Category       : " .. (preset and preset.category or "N/A"),
			"  Pattern        : " .. (preset and preset.split_pattern or "N/A"),
			"  FT presets     : " .. vim.tbl_count(ft_only) .. " language-specific",
			"  Available      : " .. vim.tbl_count(ft_all) .. " (generic + filetype)",
			"  Total loaded   : " .. registry.count() .. " in registry",
			string.rep("-", 54),
			"  Langs loaded   : " .. (#loaded > 0 and table.concat(loaded, ", ") or "(none)"),
			"  Langs pending  : " .. (#pending > 0 and tostring(#pending) .. " languages" or "(none)"),
			"  Enabled total  : " .. #registry.get_enabled_languages(),
			string.rep("-", 54),
		}
		notify(table.concat(lines, "\n"), vim.log.levels.INFO, icons.ui.Note)
	end, {
		nargs = 0,
		desc = "Show mini.align context info",
	})

	-- ── :AlignLangs ──────────────────────────────────────────────
	vim.api.nvim_create_user_command("AlignLangs", function()
		local enabled = registry.get_enabled_languages()
		local loaded = registry.get_loaded_languages()
		---@type table<string, boolean>
		local loaded_set = {}
		for _, l in ipairs(loaded) do
			loaded_set[l] = true
		end

		---@type string[]
		local lines = {
			icons.ui.Pencil .. "  mini.align — Language Status",
			string.rep("-", 58),
			"",
		}

		-- ── Loaded languages ─────────────────────────────────
		if #loaded > 0 then
			lines[#lines + 1] = string.format("  %s  LOADED (%d):", icons.ui.Check, #loaded)
			for _, lang in ipairs(loaded) do
				---@type string[]
				local lang_presets = {}
				for name, p in pairs(registry.get_all()) do
					if p.lang == lang then lang_presets[#lang_presets + 1] = name end
				end
				table.sort(lang_presets)
				lines[#lines + 1] = string.format(
					"    %s  %-16s  %d preset(s): %s",
					icons.ui.Check,
					lang,
					#lang_presets,
					table.concat(lang_presets, ", ")
				)
			end
			lines[#lines + 1] = ""
		end

		-- ── Pending languages ────────────────────────────────
		---@type string[]
		local pending = {}
		for _, lang in ipairs(enabled) do
			if not loaded_set[lang] then pending[#pending + 1] = lang end
		end

		if #pending > 0 then
			lines[#lines + 1] = string.format("  %s  PENDING (%d — open a file to load):", icons.ui.Clock, #pending)
			for i = 1, #pending, 4 do
				---@type string[]
				local chunk = {}
				for j = i, math.min(i + 3, #pending) do
					chunk[#chunk + 1] = string.format("%-16s", pending[j])
				end
				lines[#lines + 1] = "    " .. table.concat(chunk, "  ")
			end
			lines[#lines + 1] = ""
		end

		lines[#lines + 1] = string.rep("-", 58)
		lines[#lines + 1] = string.format(
			"  Summary: %d enabled, %d loaded, %d pending, %d total presets",
			#enabled,
			#loaded,
			#pending,
			registry.count()
		)
		notify(table.concat(lines, "\n"), vim.log.levels.INFO, icons.ui.List)
	end, {
		nargs = 0,
		desc = "Show mini.align language loading status",
	})
end

-- AUTOCOMMANDS
--
-- 1. ColorScheme: re-apply custom highlights when theme changes
-- 2. ModeChanged → visual: show alignment hint at EOL
-- 3. ModeChanged → non-visual: clear alignment hints

--- Register all mini.align autocommands.
---
---@return nil
---@private
local function setup_autocommands()
	local group = vim.api.nvim_create_augroup("MiniAlign_Autocmds", { clear = true })

	-- ── Re-apply highlights on colorscheme change ────────────────
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		pattern = "*",
		desc = "Re-apply mini.align highlights after colorscheme change",
		callback = apply_highlights,
	})

	-- ── Show hint when entering visual mode ──────────────────────
	vim.api.nvim_create_autocmd("ModeChanged", {
		group = group,
		pattern = "*:[vV\x16]*",
		desc = "Show mini.align hint when entering visual mode",
		callback = function()
			local bufnr = vim.api.nvim_get_current_buf()
			local preset_name = auto_detect_preset()
			if not preset_name then return end
			local preset = registry.get(preset_name)
			if not preset then return end
			show_virtual_hint(bufnr, vim.fn.line(".") - 1, preset.icon .. "  " .. preset_name .. " detected — gA to align")
		end,
	})

	-- ── Clear hints when leaving visual mode ─────────────────────
	vim.api.nvim_create_autocmd("ModeChanged", {
		group = group,
		pattern = "[vV\x16]*:*",
		desc = "Clear mini.align hints when leaving visual mode",
		callback = function()
			clear_virtual_hints(vim.api.nvim_get_current_buf())
		end,
	})
end

-- LUALINE COMPONENT
--
-- Provides a statusline component that shows alignment info in visual mode.
-- Exported via `vim.g.mini_align_lualine` for consumption by lualine config.

--- Create a lualine component table for alignment mode indicator.
---
--- The component:
--- - Is only visible in visual mode (v, V, <C-V>)
--- - Shows `"✏ ALIGN [ft:N]"` when filetype presets are available
--- - Shows `"✏ ALIGN"` otherwise
--- - Uses DiagnosticWarn foreground color for visibility
---
---@return table component Lualine component specification
---@private
local function make_lualine_component()
	return {
		function()
			local ft = vim.bo.filetype
			local ft_count = vim.tbl_count(registry.get_ft_presets_only(ft))
			if ft_count > 0 then return string.format("%s ALIGN [%s:%d]", icons.ui.Pencil, ft, ft_count) end
			return icons.ui.Pencil .. " ALIGN"
		end,
		color = { fg = fg_of("DiagnosticWarn") or "#e0af68", bold = true },
		cond = function()
			local m = vim.fn.mode()
			return m == "v" or m == "V" or m == "\22"
		end,
	}
end

--- Export the lualine component factory to a global variable.
---
--- This allows the lualine configuration to retrieve the component
--- without requiring this module directly:
--- ```lua
--- -- In lualine config:
--- local align_component = vim.g.mini_align_lualine()
--- ```
---
---@return nil
---@private
local function export_lualine_component()
	vim.g.mini_align_lualine = function()
		return make_lualine_component()
	end
end

return {
	export_lualine_component = export_lualine_component,
	make_lualine_component = make_lualine_component,
	setup_autocommands = setup_autocommands,
	setup_user_commands = setup_user_commands,
}
