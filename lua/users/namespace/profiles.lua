---@file lua/users/namespace/profiles.lua
---@description Built-in namespace profiles and their settings overrides.
---@module "users.namespace.profiles"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

-- PROFILES
--
-- Predefined settings templates applied during namespace creation.
-- Each profile defines a `description` (for :UserProfiles display)
-- and a `settings` table that is serialized into the user's
-- settings.lua template file.
--
-- Profiles available:
--   minimal    — Fast startup, essential plugins only
--   developer  — Full IDE features, copilot, animations
--   writer     — Prose mode, soft wrap, spell check
--   devops     — Docker, Helm, Terraform focus
--   presenter  — Large font, clean UI, no distractions

---@type table<string, {description: string, settings: table}>
return {
	minimal = {
		description = "Minimal setup — fast startup, essential plugins only",
		settings = {
			ui = {
				colorscheme = "habamax",
				animations = false,
				transparent_background = false,
			},
			editor = {
				relative_number = false,
				cursor_column = false,
				wrap = false,
			},
			ai = { enabled = false },
			performance = { lazy_load = true },
		},
	},
	developer = {
		description = "Full development setup — all IDE features enabled",
		settings = {
			ui = {
				colorscheme = "tokyonight",
				colorscheme_style = "storm",
				animations = true,
			},
			editor = {
				relative_number = true,
				cursor_column = true,
				tab_size = 2,
				wrap = false,
			},
			ai = { enabled = true, provider = "copilot" },
		},
	},
	writer = {
		description = "Writing & prose — soft wrap, spell check, minimal UI",
		settings = {
			ui = {
				colorscheme = "kanagawa",
				animations = false,
			},
			editor = {
				relative_number = false,
				cursor_column = false,
				wrap = true,
				tab_size = 4,
				number = false,
			},
			ai = { enabled = false },
		},
	},
	devops = {
		description = "DevOps & Infrastructure — Docker, Helm, Terraform focus",
		settings = {
			ui = {
				colorscheme = "catppuccin",
				colorscheme_style = "mocha",
			},
			editor = {
				relative_number = true,
				tab_size = 2,
			},
			languages = {
				enabled = {
					"lua",
					"yaml",
					"json",
					"toml",
					"bash",
					"docker",
					"helm",
					"terraform",
					"python",
					"go",
				},
			},
		},
	},
	presenter = {
		description = "Presentation mode — large font, clean UI, no distractions",
		settings = {
			ui = {
				colorscheme = "tokyonight",
				colorscheme_style = "day",
				gui_font = "JetBrainsMono Nerd Font:h20",
				animations = false,
			},
			editor = {
				relative_number = false,
				number = true,
				cursor_column = false,
				wrap = true,
				scroll_off = 4,
			},
			ai = { enabled = false },
		},
	},
}
