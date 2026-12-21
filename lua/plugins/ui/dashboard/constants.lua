---@file lua/plugins/ui/dashboard/constants.lua
---@description Constants for the Nvim Enterprise dashboard.
---@module "plugins.ui.dashboard.constants"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

-- CONSTANTS

--- French day names, indexed by `os.date("*t").wday` (1 = Sunday).
---@type string[]
---@private
local FRENCH_DAYS = { "Dimanche", "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi" }

--- French month names, indexed by `os.date("*t").month` (1 = January).
---@type string[]
---@private
local FRENCH_MONTHS = {
	"Janvier",
	"Février",
	"Mars",
	"Avril",
	"Mai",
	"Juin",
	"Juillet",
	"Août",
	"Septembre",
	"Octobre",
	"Novembre",
	"Décembre",
}

--- Rainbow gradient palette for ASCII art.
--- 18 colors cycling through the spectrum, used by the gradient engine
--- to apply per-character highlighting on the header ASCII art.
---@type string[]
---@private
local GRADIENT = {
	"#00d4ff",
	"#00e4d0",
	"#00f0a0",
	"#30ff70",
	"#70ff40",
	"#a0f020",
	"#d0e000",
	"#f0c000",
	"#ff9020",
	"#ff6040",
	"#ff3060",
	"#ff2080",
	"#e020a0",
	"#c030d0",
	"#9040f0",
	"#6050ff",
	"#4070ff",
	"#20a0ff",
}

--- ASCII art for the dashboard header.
--- Rendered with rainbow gradient via the gradient engine.
---@type string[]
---@private
-- stylua: ignore
local ASCII_ART = {
	[[             ___ _______  __     _ _           ]],
	[[   ___ __ _ / _ \___  / | \ \   / (_)_ __ ___  ]],
	[[  / __/ _` | (_) | / /| |  \ \ / /| | '_ ` _ \ ]],
	[[ | (_| (_| |\__, |/ / | |   \ V / | | | | | | |]],
	[[  \___\__,_|  /_//_/  |_|    \_/  |_|_| |_| |_|]],
	[[                                               ]],
}

--- Layout dimensions for the two-column action area.
---@type { col_w: integer, gap_w: integer }
---@private
local LAYOUT = {
	col_w = 34,
	gap_w = 6,
}

--- Commands that open floating windows (don't close dashboard).
--- When a keymap triggers one of these, the dashboard buffer is preserved
--- behind the floating window instead of being wiped.
---@type table<string, true>
---@private
local FLOAT_COMMANDS = {
	Lazy = true,
	Mason = true,
	NvimLspInfo = true,
	NvimInfo = true,
	NvimCommands = true,
	NvimExtras = true,
	NvimLanguages = true,
	NvimVersion = true,
	NvimPerf = true,
	NvimHealth = true,
	NvimLogView = true,
	NvimLogClear = true,
	NvimGitProtocol = true,
	NvimGitConvert = true,
	Settings = true,
	UserSwitch = true,
}

--- Command prefixes that indicate a picker/fuzzy-finder.
--- Used to detect whether a command will open a picker UI, in which
--- case the dashboard should not be closed prematurely.
---@type string[]
---@private
local PICKER_PREFIXES = { "Telescope", "lua Snacks" }

return {
	ASCII_ART = ASCII_ART,
	FLOAT_COMMANDS = FLOAT_COMMANDS,
	FRENCH_DAYS = FRENCH_DAYS,
	FRENCH_MONTHS = FRENCH_MONTHS,
	GRADIENT = GRADIENT,
	LAYOUT = LAYOUT,
	PICKER_PREFIXES = PICKER_PREFIXES,
}
