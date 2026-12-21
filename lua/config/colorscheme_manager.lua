---@file lua/config/colorscheme_manager.lua
---@description ColorschemeManager — colorscheme lifecycle, specs, and hot-swap
---@module "config.colorscheme_manager"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see config.plugin_manager Plugin spec collector (calls :specs())
---@see config.settings_manager Settings manager (calls :apply(), :register_commands())
---@see core.settings Settings provider (ui.colorscheme, colorschemes map)
---@see core.class OOP base class (Class:extend)
---@see core.logger Structured logging utility
---
local Class = require("core.class")
local Logger = require("core.logger")

local log = Logger:for_module("config.colorscheme_manager")

-- CLASS DEFINITION

---@class ColorschemeManager : Class
local ColorschemeManager = Class:extend("ColorschemeManager")

-- THEME REGISTRY
--
-- The theme tables live in a submodule to keep this class focused.

ColorschemeManager.THEME_REGISTRY = require("config.colorscheme_manager.themes")

-- CONSTRUCTOR

--- Initialize the ColorschemeManager instance.
---@return nil
function ColorschemeManager:init()
	self._settings = require("core.settings")
end

-- INTERNAL HELPERS

--- Get the active colorscheme info from settings.
---@return string name Theme key (e.g. "catppuccin")
---@return string style Style variant (e.g. "mocha")
---@return boolean transparent Whether transparent background is enabled
---@return string background "dark" or "light"
---@return string variant Secondary style option (e.g. "material" for gruvbox-material)
---@private
function ColorschemeManager:_active_theme_info()
	local name = self._settings:get("ui.colorscheme", "habamax")
	local style = self._settings:get("ui.colorscheme_style", "")
	local transparent = self._settings:get("ui.transparent_background", false)
	local background = self._settings:get("ui.background", "dark")
	local variant = self._settings:get("ui.colorscheme_variant", "")
	return name, style, transparent, background, variant
end

--- Resolve the actual vim colorscheme name for a given theme.
---
--- Some themes have dynamic names based on style (e.g., kanagawa-wave,
--- rose-pine-moon). This function handles both static and dynamic names.
---@param name string Theme key from settings
---@param style string Style variant
---@return string colorscheme_name Name to pass to `vim.cmd.colorscheme()`
---@private
function ColorschemeManager:_resolve_colorscheme_name(name, style)
	local registry = self.THEME_REGISTRY[name]
	if registry and registry.colorscheme_name then
		if type(registry.colorscheme_name) == "function" then return registry.colorscheme_name(style) end
		return registry.colorscheme_name
	end
	return name
end

-- SPEC GENERATION
--
-- Generates lazy.nvim plugin specs for all configured colorschemes.
-- The active colorscheme is loaded eagerly (lazy=false, priority=1000)
-- with a config function that calls apply(). All others are lazy=true
-- (installed but not loaded until picked via :ColorschemeSwitch).

--- Generate lazy.nvim specs for all configured colorschemes.
---
--- The active colorscheme gets `lazy = false` and `priority = 1000`
--- so it loads immediately during startup. All others get `lazy = true`
--- and `priority = 50` (available via picker or command).
---@return table[] specs List of lazy.nvim plugin specs
function ColorschemeManager:specs()
	local specs = {}
	local active_name = self:_active_theme_info()
	local colorschemes = self._settings:get("colorschemes", {})

	for name, repo in pairs(colorschemes) do
		local is_active = (name == active_name)
		local registry = self.THEME_REGISTRY[name]
		local deps = (registry and registry.deps) or nil

		local spec = {
			repo,
			name = name,
			lazy = not is_active,
			priority = is_active and 1000 or 50,
			dependencies = deps,
		}

		-- Active theme gets a config function that applies it on load
		if is_active then spec.config = function()
			self:apply()
		end end

		table.insert(specs, spec)
		log:debug("Colorscheme spec: %s (%s) [%s]", name, repo, is_active and "ACTIVE" or "lazy")
	end

	if #specs == 0 then log:info("No colorschemes configured — using built-in 'habamax'") end

	return specs
end

-- APPLY
--
-- Executes the full colorscheme setup pipeline:
-- Step 0: Set vim.o.background
-- Step 1: pre_setup (vim.g vars, background overrides)
-- Step 2: require(module).setup(opts) if available
-- Step 3: vim.cmd.colorscheme(resolved_name) with habamax fallback

--- Apply (or re-apply) the active colorscheme.
---
--- Calls pre_setup (vim.g vars), then setup(), then sets the
--- colorscheme. Falls back to habamax if application fails.
---@return nil
function ColorschemeManager:apply()
	local name, style, transparent, background, variant = self:_active_theme_info()
	local registry = self.THEME_REGISTRY[name]

	-- ── Step 0: Set vim.o.background globally ────────────────────────
	vim.o.background = background

	-- ── Step 1: pre_setup (vim.g variables, etc.) ────────────────────
	if registry and registry.pre_setup then
		registry.pre_setup(style, transparent, background, variant)
		log:debug("Pre-setup completed for '%s'", name)
	end

	-- ── Step 2: Call theme setup() if available ──────────────────────
	if registry and registry.setup then
		local module_name = registry.module or name
		local ok, theme_mod = pcall(require, module_name)
		if ok and type(theme_mod) == "table" and theme_mod.setup then
			local opts = registry.setup(style, transparent, background, variant)
			theme_mod.setup(opts)
			log:debug("Configured theme '%s' (style=%s, bg=%s, variant=%s)", name, style, background, variant)
		elseif not ok then
			log:warn("Could not require module '%s': %s", module_name, theme_mod)
		end
	end

	-- ── Step 3: Resolve name and apply ───────────────────────────────
	local cs_name = self:_resolve_colorscheme_name(name, style)
	local ok, err = pcall(vim.cmd.colorscheme, cs_name)
	if not ok then
		log:warn("Failed to apply colorscheme '%s': %s — falling back to habamax", cs_name, err)
		vim.cmd.colorscheme("habamax")
	else
		log:info(
			"Applied colorscheme: %s (style=%s, bg=%s, variant=%s, transparent=%s)",
			cs_name,
			style,
			background,
			variant,
			tostring(transparent)
		)
	end
end

-- SWITCH (runtime hot-swap)
--
-- Switches to a different colorscheme at runtime:
-- 1. Lazy-loads the plugin if not loaded yet
-- 2. Persists the change to settings.lua (survives restart)
-- 3. Applies immediately via apply()
-- 4. Notifies the user

--- Switch to a different colorscheme at runtime.
---
--- Persists the change to `settings.lua` so it survives restart.
--- If the target colorscheme plugin is lazy-loaded, it is loaded
--- on demand before applying.
---@param name string Theme name (must be a key in `settings.colorschemes`)
---@param style? string Optional style/variant
---@param background? string Optional "dark" or "light"
---@param variant? string Optional secondary variant
---@return nil
function ColorschemeManager:switch(name, style, background, variant)
	local colorschemes = self._settings:get("colorschemes", {})
	if not colorschemes[name] then
		log:warn("Colorscheme '%s' is not in the configured list", name)
		pcall(vim.cmd.colorscheme, name)
		return
	end

	-- ── Lazy-load plugin if needed ───────────────────────────────────
	local lazy_ok, lazy_config = pcall(require, "lazy.core.config")
	if lazy_ok and lazy_config and lazy_config.plugins then
		for _, plugin in pairs(lazy_config.plugins) do
			if plugin.name == name and not plugin._.loaded then
				require("lazy").load({ plugins = { name } })
				log:debug("Lazy-loaded colorscheme plugin: %s", name)
				break
			end
		end
	end

	-- ── Persist to settings.lua ──────────────────────────────────────
	self._settings:persist("ui.colorscheme", name)
	self._settings:persist("ui.colorscheme_style", style or "")
	self._settings:persist("ui.background", background or "dark")
	self._settings:persist("ui.colorscheme_variant", variant or "")

	-- ── Apply immediately ────────────────────────────────────────────
	self:apply()

	-- ── Notify ───────────────────────────────────────────────────────
	local parts = { name }
	if style and style ~= "" then table.insert(parts, style) end
	if background and background ~= "" and background ~= "dark" then table.insert(parts, background) end
	if variant and variant ~= "" then table.insert(parts, variant) end
	vim.notify("🎨 Colorscheme: " .. table.concat(parts, " → "), vim.log.levels.INFO, { title = "NvimEnterprise" })
end

-- QUERIES

--- Get sorted list of available colorscheme names.
---@return string[] names Sorted list of configured colorscheme keys
function ColorschemeManager:available()
	local names = {}
	local colorschemes = self._settings:get("colorschemes", {})
	for name, _ in pairs(colorschemes) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

--- Get available variants for a given colorscheme.
---@param name string Colorscheme name
---@return table|nil info Table with `styles`, `backgrounds`, `variants` fields (or nil)
function ColorschemeManager:variant_info(name)
	--stylua: ignore start
	local info = {
		["catppuccin"]       = { styles = { "latte", "frappe", "macchiato", "mocha" } },
		["tokyonight"]       = { styles = { "night", "storm", "moon", "day" } },
		["rose-pine"]        = { styles = { "main", "moon", "dawn" } },
		["kanagawa"]         = { styles = { "wave", "dragon", "lotus" } },
		["gruvbox-material"] = { styles = { "hard", "medium", "soft" }, backgrounds = { "dark", "light" }, variants = { "material", "mix", "original" } },
		["everforest"]       = { styles = { "hard", "medium", "soft" }, backgrounds = { "dark", "light" } },
		["nord"]             = { styles = { "default" } },
		["onedark-pro"]      = { styles = { "onedark", "onelight", "onedark_vivid", "onedark_dark" } },
		["nightfox"]         = { styles = { "nightfox", "dayfox", "dawnfox", "duskfox", "nordfox", "terafox", "carbonfox" } },
		["solarized-osaka"]  = { backgrounds = { "dark", "light" } },
		["dracula"]          = { styles = { "dracula", "dracula-soft" } },
		["github-theme"]     = { styles = { "github_dark", "github_dark_default", "github_dark_dimmed", "github_dark_high_contrast", "github_dark_colorblind", "github_dark_tritanopia", "github_light", "github_light_default", "github_light_high_contrast", "github_light_colorblind", "github_light_tritanopia" } },
		["monokai-pro"]      = { styles = { "classic", "octagon", "pro", "machine", "ristretto", "spectrum" } },
		["cyberdream"]       = { styles = { "dark", "light" } },
		["material"]         = { styles = { "darker", "lighter", "oceanic", "palenight", "deep ocean" } },
		["bamboo"]           = { styles = { "vulgaris", "multiplex", "light" } },
		["oxocarbon"]        = { backgrounds = { "dark", "light" } },
		["melange"]          = { backgrounds = { "dark", "light" } },
		["fluoromachine"]    = { styles = { "fluoromachine", "retrowave", "delta" } },
		["vscode"]           = { backgrounds = { "dark", "light" } },
		["night-owl"]        = { styles = { "dark", "light" } },
		["nightfly"]         = { styles = { "default" } },
		["zenbones"]         = { styles = { "zenbones", "zenwritten", "neobones", "vimbones", "rosebones", "forestbones", "nordbones", "tokyobones", "seoulbones", "duckbones", "zenburned", "kanagawabones" } },
		["yorumi"]           = { styles = { "yorumi", "abyss" } },
		["gruvbox"]          = { backgrounds = { "dark", "light" }, styles = { "", "hard", "soft" } },
		["shadow"]           = { styles = { "default" } },
	}
	--stylua: ignore end
	return info[name]
end

-- VIM COMMANDS
--
-- Three commands for colorscheme management:
-- :ColorschemeSwitch — Interactive multi-step picker (style → bg → variant)
-- :ColorschemeSet    — Direct switch with args
-- :ColorschemeList   — Display all available with active marker

--- Register colorscheme-related Vim commands.
---@return nil
function ColorschemeManager:register_commands()
	local manager = self

	-- ── :ColorschemeSwitch — Interactive picker ──────────────────────
	vim.api.nvim_create_user_command("ColorschemeSwitch", function()
		local cs_available = manager:available()
		local active_name = manager:_active_theme_info()

		local items = {}
		for _, n in ipairs(cs_available) do
			local prefix = (n == active_name) and "● " or "  "
			local cs_info = manager:variant_info(n)
			local detail = ""
			if cs_info and cs_info.styles then detail = " [" .. table.concat(cs_info.styles, ", ") .. "]" end
			table.insert(items, { name = n, display = prefix .. n .. detail })
		end

		vim.ui.select(items, {
			prompt = "🎨 Select Colorscheme:",
			format_item = function(item)
				return item.display
			end,
		}, function(choice)
			if not choice then return end
			local chosen_name = choice.name
			local cs_info = manager:variant_info(chosen_name)

			-- Style picker
			if cs_info and cs_info.styles and #cs_info.styles > 1 then
				vim.ui.select(cs_info.styles, {
					prompt = "🎨 " .. chosen_name .. " — Style:",
				}, function(chosen_style)
					if not chosen_style then
						manager:switch(chosen_name)
						return
					end

					-- Background picker
					if cs_info.backgrounds and #cs_info.backgrounds > 1 then
						vim.ui.select(cs_info.backgrounds, {
							prompt = "🎨 " .. chosen_name .. " — Background:",
						}, function(chosen_bg)
							if not chosen_bg then
								manager:switch(chosen_name, chosen_style)
								return
							end

							-- Variant picker
							if cs_info.variants and #cs_info.variants > 1 then
								vim.ui.select(cs_info.variants, {
									prompt = "🎨 " .. chosen_name .. " — Variant:",
								}, function(chosen_variant)
									manager:switch(chosen_name, chosen_style, chosen_bg, chosen_variant)
								end)
							else
								manager:switch(chosen_name, chosen_style, chosen_bg)
							end
						end)
					else
						manager:switch(chosen_name, chosen_style)
					end
				end)
			else
				manager:switch(chosen_name)
			end
		end)
	end, {
		nargs = 0,
		desc = "🎨 Interactive colorscheme picker",
	})

	-- ── :ColorschemeSet <name> [style] [bg] [variant] ────────────────
	vim.api.nvim_create_user_command("ColorschemeSet", function(cmd)
		local args = vim.split(vim.trim(cmd.args), "%s+")
		local cs_name = args[1]
		local cs_style = args[2]
		local cs_background = args[3]
		local cs_variant = args[4]

		if not cs_name or cs_name == "" then
			vim.notify(
				"Usage: :ColorschemeSet <name> [style] [bg] [variant]\n\n"
					.. "Examples:\n"
					.. "  :ColorschemeSet catppuccin mocha\n"
					.. "  :ColorschemeSet gruvbox-material soft dark original\n"
					.. "  :ColorschemeSet tokyonight storm\n\n"
					.. "Use :ColorschemeSwitch for interactive picker\n"
					.. "Use :ColorschemeList to see all options",
				vim.log.levels.INFO,
				{ title = "NvimEnterprise" }
			)
			return
		end

		manager:switch(cs_name, cs_style, cs_background, cs_variant)
	end, {
		nargs = "+",
		desc = "Set colorscheme: :ColorschemeSet <name> [style] [bg] [variant]",
	})

	-- ── :ColorschemeList — Show all with variants ────────────────────
	vim.api.nvim_create_user_command("ColorschemeList", function()
		local cs_available = manager:available()
		local active_cs, active_style, _, active_bg, active_variant = manager:_active_theme_info()
		local lines = {}
		for _, n in ipairs(cs_available) do
			local prefix = (n == active_cs) and "  ● " or "  ○ "
			local cs_info = manager:variant_info(n)
			local detail_parts = {}
			if cs_info then
				if cs_info.styles then table.insert(detail_parts, "styles: " .. table.concat(cs_info.styles, " | ")) end
				if cs_info.backgrounds then table.insert(detail_parts, "bg: " .. table.concat(cs_info.backgrounds, " | ")) end
				if cs_info.variants then table.insert(detail_parts, "variant: " .. table.concat(cs_info.variants, " | ")) end
			end
			local detail = #detail_parts > 0 and (" [" .. table.concat(detail_parts, "; ") .. "]") or ""
			local active_marker = ""
			if n == active_cs then
				local current_parts = {}
				if active_style ~= "" then table.insert(current_parts, active_style) end
				if active_bg ~= "" and active_bg ~= "dark" then table.insert(current_parts, active_bg) end
				if active_variant ~= "" then table.insert(current_parts, active_variant) end
				if #current_parts > 0 then active_marker = " (current: " .. table.concat(current_parts, ", ") .. ")" end
			end
			table.insert(lines, prefix .. n .. detail .. active_marker)
		end
		vim.notify(
			"Available colorschemes:\n" .. table.concat(lines, "\n"),
			vim.log.levels.INFO,
			{ title = "NvimEnterprise Colorschemes" }
		)
	end, {
		nargs = 0,
		desc = "List all colorschemes with variants",
	})
end

-- SINGLETON
--
-- Only one ColorschemeManager instance exists per session. The singleton
-- is created on first require and reused thereafter.

---@type ColorschemeManager
local _instance

--- Get or create the singleton ColorschemeManager instance.
---@return ColorschemeManager instance The singleton instance
local function get_instance()
	if not _instance then
		---@diagnostic disable-next-line: assign-type-mismatch
		_instance = ColorschemeManager:new()
	end
	return _instance
end

return get_instance()
