---@file lua/plugins/editor/mini-align/core.lua
---@description Helpers, generic presets, picker and keymap setup for mini.align.
---@module "plugins.editor.mini-align.core"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

-- IMPORTS

---@type Icons
local icons = require("core.icons")

---@type table Registry API for alignment preset management
local registry = require("core.mini-align-registry")

-- HELPERS — COLOR EXTRACTION
--
-- Utility functions for extracting foreground/background colors from
-- existing highlight groups. Used to create theme-adaptive custom
-- highlight groups that follow the user's colorscheme.

--- Extract the foreground color from a highlight group as a hex string.
---
--- ```lua
--- fg_of("Function")        -- → "#7aa2f7"
--- fg_of("NonExistentGroup") -- → nil
--- ```
---
---@param name string Highlight group name
---@return string|nil hex Foreground color as `#RRGGBB`, or `nil` if not set
---@private
local function fg_of(name)
	local ok, group = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
	if ok and group.fg then return string.format("#%06x", group.fg) end
	return nil
end

--- Extract the background color from a highlight group as a hex string.
---
--- ```lua
--- bg_of("CursorLine")      -- → "#292e42"
--- bg_of("NonExistentGroup") -- → nil
--- ```
---
---@param name string Highlight group name
---@return string|nil hex Background color as `#RRGGBB`, or `nil` if not set
---@private
local function bg_of(name)
	local ok, group = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
	if ok and group.bg then return string.format("#%06x", group.bg) end
	return nil
end

-- HELPERS — NOTIFICATION
--
-- Centralized notification helper with consistent formatting.
-- All mini.align notifications use the pencil icon and "mini.align" title.

--- Send a notification with the "mini.align" title and icon.
---
--- ```lua
--- notify("Aligned 5 lines", vim.log.levels.INFO)
--- notify("No preset detected", vim.log.levels.WARN, icons.ui.Lightbulb)
--- ```
---
---@param msg string Notification message body
---@param level integer `vim.log.levels.*` constant
---@param icon? string Override icon (default: `icons.ui.Pencil`)
---@return nil
---@private
local function notify(msg, level, icon)
	level = level or vim.log.levels.INFO
	icon = icon or icons.ui.Pencil
	vim.notify(string.format("%s  %s", icon, msg), level, { title = icons.ui.Pencil .. "  mini.align" })
end

-- HELPERS — HIGHLIGHT MANAGEMENT
--
-- Theme-adaptive highlight groups for mini.align visual feedback.
-- Colors are extracted from the current colorscheme's existing groups
-- to ensure consistency. Re-applied on ColorScheme change via autocmd.

--- Apply all mini.align custom highlight groups.
---
--- Creates 7 highlight groups based on the current colorscheme:
--- - `MiniAlignPreview`   — live preview overlay (Function fg + CursorLine bg)
--- - `MiniAlignDelimiter` — split delimiter character (Error fg, bold+underline)
--- - `MiniAlignColumn`    — aligned column content (String fg + CursorLine bg)
--- - `MiniAlignActive`    — active mode indicator (Warn fg, bold+italic)
--- - `MiniAlignHint`      — virtual text hints (Comment fg, italic)
--- - `MiniAlignSuccess`   — success feedback (String fg, bold)
--- - `MiniAlignTarget`    — target highlight (Special fg + TabLineSel bg)
---
--- Each group has hardcoded fallback colors for themes that don't
--- define the expected source groups.
---
---@return nil
---@private
local function apply_highlights()
	local hl = vim.api.nvim_set_hl

	hl(0, "MiniAlignPreview", {
		fg = fg_of("Function") or "#7aa2f7",
		bg = bg_of("CursorLine") or "#292e42",
		bold = true,
	})
	hl(0, "MiniAlignDelimiter", {
		fg = fg_of("DiagnosticError") or "#f7768e",
		bold = true,
		underline = true,
	})
	hl(0, "MiniAlignColumn", {
		fg = fg_of("String") or "#9ece6a",
		bg = bg_of("CursorLine") or "#292e42",
	})
	hl(0, "MiniAlignActive", {
		fg = fg_of("DiagnosticWarn") or "#e0af68",
		bold = true,
		italic = true,
	})
	hl(0, "MiniAlignHint", {
		fg = fg_of("Comment") or "#565f89",
		italic = true,
	})
	hl(0, "MiniAlignSuccess", {
		fg = fg_of("String") or "#9ece6a",
		bold = true,
	})
	hl(0, "MiniAlignTarget", {
		fg = fg_of("Special") or "#7dcfff",
		bg = bg_of("TabLineSel") or "#3b4261",
		bold = true,
	})
end

-- HELPERS — MODULE ACCESS
--
-- Safe accessor for the mini.align module. Used by modifier callbacks
-- that need access to `gen_step.*` functions.

--- Safely require the mini.align module.
---
--- Returns `nil` if the module is not loaded (should never happen
--- inside modifier callbacks, but defensive coding is good practice).
---
---@return table|nil module The mini.align module, or `nil` if unavailable
---@private
local function get_mini_align()
	local ok, ma = pcall(require, "mini.align")
	if not ok then return nil end
	return ma
end

-- GENERIC PRESETS
--
-- Always-available presets that work across all filetypes.
-- Language-specific presets are registered by each langs/<lang>.lua
-- via core/mini-align-registry when the filetype is first opened.
--
-- Categories: "generic" (these), "systems", "jvm", "scripting",
-- "functional", "web", "data", "devops", "domain"

registry.register_many({
	eq_sign = {
		description = "Align on '=' (generic assignments)",
		icon = icons.ui.Pencil,
		split_pattern = "=",
		category = "generic",
	},
	colon = {
		description = "Align on ':' (generic key-value)",
		icon = icons.ui.Dot,
		split_pattern = ":",
		category = "generic",
	},
	comma = {
		description = "Align on ',' (arguments / array items)",
		icon = icons.ui.Dot,
		split_pattern = ",",
		category = "generic",
	},
	arrows = {
		description = "Align fat '=>' and thin '->' arrows",
		icon = icons.arrows.SmallArrowRight,
		split_pattern = "=>?",
		category = "generic",
	},
	pipe = {
		description = "Align '|' separators (tables / unions)",
		icon = icons.ui.Pencil,
		split_pattern = "|",
		category = "generic",
	},
	inline_comments = {
		description = "Align inline comments ('--' / '//')",
		icon = icons.ui.Comment,
		split_pattern = "%-%-",
		category = "generic",
	},
	inline_comments_slash = {
		description = "Align inline '//' comments",
		icon = icons.ui.Comment,
		split_pattern = "//",
		category = "generic",
	},
})

-- SMART AUTO-DETECTION
--
-- Analyses the current line content and filetype to determine the
-- best alignment preset. Used by <leader>az and the :AlignSmart command.

--- Auto-detect the best alignment preset for the current context.
---
--- Detection order (first match wins):
--- 1. Line contains `|` and `markdown_table` preset exists → markdown_table
--- 2. Line contains `&` and `tex_tabular` preset exists → tex_tabular
--- 3. Line contains `:=` and `helm_assign` preset exists → helm_assign
--- 4. Line contains `=>` or `->` → arrows
--- 5. Line contains `--` or `//` comments → inline_comments
--- 6. Filetype has a registered default preset → that preset
--- 7. No match → `nil`
---
---@return string|nil preset_name Name of the detected preset, or `nil`
---@private
local function auto_detect_preset()
	local line = vim.api.nvim_get_current_line()

	-- ── Content-based detection (highest priority) ───────────
	if line:match("|") and registry.is_registered("markdown_table") then return "markdown_table" end
	if line:match("&") and registry.is_registered("tex_tabular") then return "tex_tabular" end
	if line:match(":=") and registry.is_registered("helm_assign") then return "helm_assign" end
	if line:match("=>") or line:match("->") then return "arrows" end
	if line:match("%s+%-%-") or line:match("%s+//") then return "inline_comments" end

	-- ── Filetype default (lowest priority) ───────────────────
	local ft = vim.bo.filetype
	local ft_default = registry.get_ft_default(ft)
	if ft_default and registry.is_registered(ft_default) then return ft_default end

	return nil
end

--- Run smart alignment: auto-detect and apply the best preset.
---
--- If no preset is detected, notifies the user to use manual `ga`
--- alignment instead.
---
---@return nil
---@private
local function smart_align()
	local preset_name = auto_detect_preset()
	if not preset_name then
		notify("No preset detected — use 'ga' for manual alignment.", vim.log.levels.WARN, icons.ui.Lightbulb)
		return
	end
	registry.apply_preset(preset_name)
end

-- TELESCOPE PRESET PICKER
--
-- Context-aware Telescope picker that shows all available presets
-- filtered by the current filetype. Sorted by category then name.
-- Falls back to vim.ui.select if Telescope is not available.

--- Category labels for human-readable display in the picker.
---@type table<string, string>
---@private
local CATEGORY_LABELS = {
	generic = "Generic",
	systems = "Systems / Low-level",
	jvm = "JVM / Managed",
	scripting = "Scripting / Dynamic",
	functional = "Functional",
	web = "Web / Frontend",
	data = "Data / Config",
	devops = "DevOps / Infrastructure",
	domain = "Domain-specific",
}

--- Open the context-aware alignment preset picker.
---
--- Shows all presets relevant to the current filetype (generic +
--- filetype-specific). Each entry displays:
--- `<icon>  <name>  [<category>]  <description>  {<lang>}`
---
--- Selecting a preset applies it immediately to the current
--- selection or motion.
---
---@return nil
---@private
local function open_preset_picker()
	local ok_tel, pickers = pcall(require, "telescope.pickers")
	local ok_fin, finders = pcall(require, "telescope.finders")
	local ok_cfg, conf = pcall(require, "telescope.config")
	local ok_act, actions = pcall(require, "telescope.actions")
	local ok_ast, act_state = pcall(require, "telescope.actions.state")

	if not (ok_tel and ok_fin and ok_cfg and ok_act and ok_ast) then
		notify("Telescope not available.", vim.log.levels.WARN, icons.ui.Telescope)
		return
	end

	local ft = vim.bo.filetype
	local relevant_presets = registry.get_for_filetype(ft)

	---@type table[]
	local preset_list = {}
	for name, preset in pairs(relevant_presets) do
		preset_list[#preset_list + 1] = {
			name = name,
			description = preset.description,
			icon = preset.icon,
			pattern = preset.split_pattern,
			category = preset.category,
			lang = preset.lang,
		}
	end
	table.sort(preset_list, function(a, b)
		if a.category ~= b.category then return a.category < b.category end
		return a.name < b.name
	end)

	pickers
		.new({}, {
			prompt_title = string.format(
				"%s  Alignment Presets [%s] (%d available)",
				icons.ui.Pencil,
				ft ~= "" and ft or "any",
				#preset_list
			),
			finder = finders.new_table({
				results = preset_list,
				---@param entry table Preset entry data
				---@return table Telescope entry
				entry_maker = function(entry)
					local cat_label = CATEGORY_LABELS[entry.category] or entry.category
					local lang_tag = entry.lang and string.format(" {%s}", entry.lang) or ""
					return {
						value = entry,
						display = string.format(
							"%s  %-28s [%-20s]  %s%s",
							entry.icon,
							entry.name,
							cat_label,
							entry.description,
							lang_tag
						),
						ordinal = entry.category .. " " .. entry.name .. " " .. entry.description,
					}
				end,
			}),
			sorter = conf.values.generic_sorter({}),
			attach_mappings = function(prompt_bufnr, _)
				actions.select_default:replace(function()
					actions.close(prompt_bufnr)
					local selection = act_state.get_selected_entry()
					if not selection then return end
					registry.apply_preset(selection.value.name)
				end)
				return true
			end,
		})
		:find()
end

-- VIRTUAL TEXT HINTS
--
-- Shows contextual alignment hints as virtual text at EOL when the
-- user enters visual mode. Hints are cleared automatically when
-- leaving visual mode. Uses a dedicated namespace to avoid conflicts.

---@type integer Extmark namespace for alignment hints
local ns_id = vim.api.nvim_create_namespace("mini_align_hints")

--- Show a virtual text hint at the end of a specific line.
---
--- Clears any existing hints before showing the new one to prevent
--- stale hints from accumulating.
---
---@param bufnr integer Buffer number
---@param line_nr integer 0-indexed line number
---@param hint string Hint text to display
---@return nil
---@private
local function show_virtual_hint(bufnr, line_nr, hint)
	vim.api.nvim_buf_clear_namespace(bufnr, ns_id, 0, -1)
	vim.api.nvim_buf_set_extmark(bufnr, ns_id, line_nr, 0, {
		virt_text = { { "  " .. icons.ui.Pencil .. "  " .. hint, "MiniAlignHint" } },
		virt_text_pos = "eol",
		hl_mode = "combine",
	})
end

--- Clear all virtual text hints from a buffer.
---
---@param bufnr integer Buffer number
---@return nil
---@private
local function clear_virtual_hints(bufnr)
	vim.api.nvim_buf_clear_namespace(bufnr, ns_id, 0, -1)
end

-- WHICH-KEY GROUP REGISTRATION

--- Register the `<leader>a` which-key group with alignment icon.
---
--- Uses pcall to gracefully handle which-key not being loaded.
---
---@return nil
---@private
local function register_which_key_group()
	local ok, wk = pcall(require, "which-key")
	if not ok then return end
	wk.add({
		{
			"<leader>a",
			group = "Align",
			icon = { icon = icons.ui.Pencil, color = "orange" },
			mode = { "n", "x" },
		},
	})
end

-- KEYMAP SETUP
--
-- Registers all generic alignment keymaps under <leader>a.
-- Language-specific keymaps are registered by each langs/<lang>.lua.

--- Register all generic alignment keymaps.
---
--- Keymaps registered:
--- - `<leader>ap` — Telescope preset picker
--- - `<leader>az` — Smart auto-detect alignment
--- - `<leader>a?` — Cheatsheet (shows all modifiers and presets)
--- - `<leader>a=` — Align on `=`
--- - `<leader>a:` — Align on `:`
--- - `<leader>a,` — Align on `,`
--- - `<leader>a|` — Align on `|`
--- - `<leader>aA` — Align arrows (`=>` / `->`)
--- - `<leader>ai` — Align inline comments (`--`)
--- - `<leader>aI` — Align inline comments (`//`)
---
---@return nil
---@private
local function setup_keymaps()
	local core_keys = require("core.keymaps")

	--- Set a keymap via the core keymaps API.
	---@param modes string|string[] Vim mode(s)
	---@param lhs string Left-hand side
	---@param rhs function Right-hand side
	---@param desc string Keymap description
	local function map(modes, lhs, rhs, desc)
		core_keys.map(modes, lhs, rhs, { desc = desc }, "mini-align")
	end

	-- ── Picker & smart ───────────────────────────────────────────
	map({ "n", "x" }, "<leader>ap", open_preset_picker, icons.ui.Telescope .. " Alignment preset picker")
	map({ "n", "x" }, "<leader>az", smart_align, icons.misc.Robot .. " Smart auto-detect alignment")

	-- ── Cheatsheet ───────────────────────────────────────────────
	map({ "n", "x" }, "<leader>a?", function()
		local sep = string.rep("-", 58)
		local ft = vim.bo.filetype
		local ft_presets = registry.get_ft_presets_only(ft)
		local ft_count = vim.tbl_count(ft_presets)
		local ft_names = vim.tbl_keys(ft_presets)
		table.sort(ft_names)

		local loaded = registry.get_loaded_languages()
		local pending = registry.get_pending_languages()

		---@type string[]
		local lines = {
			icons.ui.Pencil .. "  mini.align Cheatsheet",
			sep,
			"  ga  " .. icons.arrows.SmallArrowRight .. "  Align (no preview)",
			"  gA  " .. icons.arrows.SmallArrowRight .. "  Align (live preview)",
			"",
			"  Modifiers after ga / gA:",
			"  s  Change split pattern      j  Cycle justification",
			"  t  Trim whitespace           m  Merge parts",
			"  f  Filter lines              i  Ignore split pattern",
			"  p  Pair parts                <BS>  Remove last modifier",
			"  <CR>  Confirm  |  <Esc>  Cancel",
			"",
			"  <leader>ap  Preset picker (Telescope)",
			"  <leader>az  Smart auto-detect",
			"  :AlignPreset <name>  Apply named preset",
			"  :AlignListPresets   List loaded presets",
			"  :AlignLangs        Language loading status",
		}

		if ft_count > 0 then
			lines[#lines + 1] = ""
			lines[#lines + 1] = string.format("  [%s] presets (%d):", ft, ft_count)
			for _, name in ipairs(ft_names) do
				local p = ft_presets[name]
				lines[#lines + 1] = string.format("    %s  %-24s  %s", p.icon, name, p.description)
			end
		end

		lines[#lines + 1] = ""
		lines[#lines + 1] = string.format(
			"  Loaded: %d generic + %d lang (%d langs active, %d pending)",
			registry.count_generic(),
			registry.count_lang(),
			#loaded,
			#pending
		)
		lines[#lines + 1] = sep
		notify(table.concat(lines, "\n"), vim.log.levels.INFO, icons.ui.Note)
	end, icons.ui.Note .. " mini.align cheatsheet")

	-- ── Quick-access presets ─────────────────────────────────────
	map({ "n", "x" }, "<leader>a=", registry.make_align_fn("eq_sign"), icons.ui.Pencil .. " Align on '='")
	map({ "n", "x" }, "<leader>a:", registry.make_align_fn("colon"), icons.ui.Dot .. " Align on ':'")
	map({ "n", "x" }, "<leader>a,", registry.make_align_fn("comma"), icons.ui.Dot .. " Align on ','")
	map({ "n", "x" }, "<leader>a|", registry.make_align_fn("pipe"), icons.ui.Pencil .. " Align on '|'")
	map({ "n", "x" }, "<leader>aA", registry.make_align_fn("arrows"), icons.arrows.SmallArrowRight .. " Align arrows")
	map(
		{ "n", "x" },
		"<leader>ai",
		registry.make_align_fn("inline_comments"),
		icons.ui.Comment .. " Inline comments (--)"
	)
	map(
		{ "n", "x" },
		"<leader>aI",
		registry.make_align_fn("inline_comments_slash"),
		icons.ui.Comment .. " Inline comments (//)"
	)
end

return {
	CATEGORY_LABELS = CATEGORY_LABELS,
	apply_highlights = apply_highlights,
	auto_detect_preset = auto_detect_preset,
	bg_of = bg_of,
	clear_virtual_hints = clear_virtual_hints,
	fg_of = fg_of,
	get_mini_align = get_mini_align,
	icons = icons,
	notify = notify,
	ns_id = ns_id,
	open_preset_picker = open_preset_picker,
	register_which_key_group = register_which_key_group,
	registry = registry,
	setup_keymaps = setup_keymaps,
	show_virtual_hint = show_virtual_hint,
	smart_align = smart_align,
}
