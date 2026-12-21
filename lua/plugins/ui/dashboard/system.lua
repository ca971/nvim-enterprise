---@file lua/plugins/ui/dashboard/system.lua
---@description Cached system information getters for the dashboard.
---@module "plugins.ui.dashboard.system"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings = require("core.settings")
local utils = require("core.utils")
local platform = require("core.platform")
local icons = require("core.icons")

local fn = vim.fn
local fmt = string.format
local ic = utils.icon
local constants = require("plugins.ui.dashboard.constants")
local FRENCH_DAYS = constants.FRENCH_DAYS
local FRENCH_MONTHS = constants.FRENCH_MONTHS

-- CACHED SYSTEM INFO
--
-- Each getter caches its result on first call. The cache
-- is never invalidated — system info doesn't change
-- during a single Neovim session.

---@type string|nil Cached OS display string with icon
---@private
local cached_os_display

---@type string|nil Cached environment tags string
---@private
local cached_env_tags

---@type string|nil Cached "enabled/total" language count string
---@private
local cached_langs_count

---@type string|nil Cached formatted runtimes display string
---@private
local cached_runtimes

--- Get a time-of-day greeting string.
---
--- Maps the current hour to a contextual greeting:
--- - 00–05: "Night owl mode"
--- - 06–11: "Good morning"
--- - 12–17: "Good afternoon"
--- - 18–23: "Good evening"
---
---@return string greeting Time-appropriate greeting
---@private
local function get_greeting()
	local h = tonumber(os.date("%H"))
	if h < 6 then
		return "Night owl mode"
	elseif h < 12 then
		return "Good morning"
	elseif h < 18 then
		return "Good afternoon"
	else
		return "Good evening"
	end
end

--- Return today's date formatted in French.
---
--- Uses lookup tables instead of relying on the system locale
--- (`os.date` returns English under the default C locale). Avoids
--- calling `os.setlocale()`, which would mutate shared global state.
---
---@return string date Formatted date (e.g. `"Lundi 15 Janvier 2026"`)
---@private
local function get_french_date()
	local t = os.date("*t")
	return fmt("%s %d %s %d", FRENCH_DAYS[t.wday], t.day, FRENCH_MONTHS[t.month], t.year)
end

--- Get the OS display string with platform-specific icon.
---
--- On Linux, attempts to detect the distribution via `lsb_release`
--- and uses distribution-specific icons (Ubuntu, Debian, Arch, etc.).
--- Falls back to generic Linux icon if detection fails.
---
--- Result is cached after first call.
---
---@return string os_display OS name with Nerd Font icon prefix
---@private
local function get_os_display()
	if cached_os_display then return cached_os_display end

	local result
	if platform.is_mac then
		result = ic("os", "Mac", { after = true }) .. "macOS"
	elseif platform.is_windows then
		result = ic("os", "Windows", { after = true }) .. "Windows"
	elseif platform.is_linux then
		if platform:has_executable("lsb_release") then
			local d = fn.system("lsb_release -si 2>/dev/null"):gsub("%s+$", ""):lower()
			---@type table<string, string>
			local m = {
				ubuntu = "Ubuntu",
				debian = "Debian",
				fedora = "Fedora",
				arch = "Arch",
				centos = "Centos",
				alpine = "Alpine",
				nixos = "Nixos",
			}
			if m[d] then result = ic("os", m[d], { after = true }) .. utils.capitalize(d) end
		end
		result = result or (ic("os", "Linux", { after = true }) .. "Linux")
	elseif platform.is_bsd then
		result = ic("os", "Freebsd", { after = true }) .. "FreeBSD"
	else
		result = platform.os
	end

	cached_os_display = result
	return result
end

--- Get environment tags string (SSH, WSL, Docker, Tmux, etc.).
---
--- Builds a space-separated string of active environment indicators.
--- Returns `"Local"` if no special environment is detected.
---
--- Result is cached after first call.
---
---@return string env_tags Formatted environment tags or `"Local"`
---@private
local function get_env_tags()
	if cached_env_tags then return cached_env_tags end

	---@type string[]
	local t = {}
	if platform.is_ssh then t[#t + 1] = ic("app", "Ssh", { after = true }) .. "SSH" end
	if platform.is_wsl then t[#t + 1] = ic("os", "Linux", { after = true }) .. "WSL" end
	if platform.is_docker then t[#t + 1] = ic("app", "Docker", { after = true }) .. "Docker" end
	if platform.is_proxmox then t[#t + 1] = ic("dev", "Container", { after = true }) .. "Proxmox" end
	if platform.is_vps then t[#t + 1] = ic("dev", "Cloud", { after = true }) .. "VPS" end
	if platform.is_tmux then t[#t + 1] = ic("app", "Tmux", { after = true }) .. "Tmux" end
	if platform.is_zellij then t[#t + 1] = "Zellij" end

	cached_env_tags = #t > 0 and table.concat(t, " ") or "Local"
	return cached_env_tags
end

--- Count enabled LazyVim extras.
---
--- Reads from `lazyvim_extras.extras` and `lazyvim_extras` settings
--- keys, deduplicates, and returns the total count as a string.
---
---@return string count Number of enabled extras as a string
---@private
local function get_extras_count()
	local e = settings:get("lazyvim_extras.extras", {})
	local r = settings:get("lazyvim_extras", {})
	---@type table<string, true>
	local seen = {}
	local c = 0
	for _, id in ipairs(e) do
		if type(id) == "string" then
			seen[id] = true
			c = c + 1
		end
	end
	for _, id in ipairs(r) do
		if type(id) == "string" and not seen[id] then c = c + 1 end
	end
	return tostring(c)
end

--- Count available and enabled languages from `lua/langs/`.
---
--- Scans the `lua/langs/` directory for `.lua` files (excluding
--- `init.lua` and `_*` prefixed files), then cross-references with
--- `settings.languages.enabled` to build a "enabled/total" string.
---
--- Result is cached after first call.
---
---@return string count Formatted "enabled/total" string (e.g. `"8/12"`)
---@private
local function get_langs_count()
	if cached_langs_count then return cached_langs_count end

	local total_count = 0
	---@type table<string, true>
	local available = {}
	local langs_dir = platform:path_join(platform.config_dir, "lua", "langs")

	if utils.dir_exists(langs_dir) then
		for _, filepath in ipairs(fn.globpath(langs_dir, "*.lua", false, true)) do
			local filename = fn.fnamemodify(filepath, ":t")
			if filename ~= "init.lua" and not vim.startswith(filename, "_") then
				available[filename:gsub("%.lua$", "")] = true
				total_count = total_count + 1
			end
		end
	end

	local enabled = settings:get("languages.enabled", {})
	---@type table<string, true>
	local seen = {}
	local enabled_count = 0
	if type(enabled) == "table" then
		for _, lang in ipairs(enabled) do
			if available[lang] and not seen[lang] then
				seen[lang] = true
				enabled_count = enabled_count + 1
			end
		end
	end

	cached_langs_count = fmt("%d/%d", enabled_count, total_count)
	return cached_langs_count
end

--- Build a display string of all installed runtimes with icons.
---
--- Dynamically iterates over **all** runtimes detected by
--- `core/platform.lua` (populated from `RUNTIME_EXECUTABLES`).
--- For each installed runtime, attempts to find a matching icon
--- in `icons.app` using the capitalized runtime name as key.
---
--- Icon resolution:
--- - `"go"`     → `icons.app["Go"]`     → `""` → `" Go"`
--- - `"python"` → `icons.app["Python"]`  → `""` → `" Python"`
--- - `"gcc"`    → `icons.app["Gcc"]`     → `nil` → `"Gcc"` (no icon)
---
--- Adding a new runtime requires **only** a change in
--- `core/platform.lua` (RUNTIME_EXECUTABLES). Adding its icon
--- requires **only** a change in `core/icons.lua` (icons.app).
--- This function picks up both automatically.
---
--- Result is cached after first call.
---
---@return string runtimes Formatted runtime display string
---@private
local function get_runtimes()
	if cached_runtimes then return cached_runtimes end
	if not platform.runtimes then
		cached_runtimes = ""
		return cached_runtimes
	end

	-- Collect installed runtimes and sort for deterministic display
	---@type string[]
	local names = {}
	for name, installed in pairs(platform.runtimes) do
		if installed then names[#names + 1] = name end
	end
	table.sort(names)

	-- Build display items — icon from icons.app when available
	---@type string[]
	local items = {}
	for _, name in ipairs(names) do
		---@type string
		local display = utils.capitalize(name)
		-- icons.app keys are capitalized: "Go", "Python", "Rust", etc.
		if icons.app and icons.app[display] then
			items[#items + 1] = ic("app", display, { after = true }) .. display
		else
			items[#items + 1] = display
		end
	end

	cached_runtimes = #items > 0 and table.concat(items, " ") or ""
	return cached_runtimes
end

return {
	get_env_tags = get_env_tags,
	get_extras_count = get_extras_count,
	get_french_date = get_french_date,
	get_greeting = get_greeting,
	get_langs_count = get_langs_count,
	get_os_display = get_os_display,
	get_runtimes = get_runtimes,
}
