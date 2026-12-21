---@file lua/config/colorscheme_manager/themes.lua
---@description Theme registry data for config.colorscheme_manager.
---@module "config.colorscheme_manager.themes"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

-- THEME REGISTRY
--
-- Maps theme name → configuration table. Each entry defines how to
-- set up the theme (module name, setup function, pre_setup for vim.g
-- variables, and colorscheme name resolution).
--
-- Themes that use vim.g for configuration (gruvbox-material, everforest,
-- nord, etc.) define pre_setup instead of (or in addition to) setup.
-- Themes with dynamic colorscheme names (kanagawa-wave, rose-pine-moon)
-- define colorscheme_name as a function of style.

--- Known theme configurations.
---
--- Each entry can define:
--- - `module`           : Lua module name for `require()`
--- - `deps`             : Extra lazy.nvim dependencies
--- - `colorscheme_name` : Actual vim colorscheme name (string or `fn(style) → string`)
--- - `setup`            : `fn(style, transparent, bg, variant) → opts table`
--- - `pre_setup`        : `fn(style, transparent, bg, variant)` — called before setup
---@type table<string, table>
return {

	-- ── #1 Catppuccin — Latte / Frappe / Macchiato / Mocha ───────────
	catppuccin = {
		module = "catppuccin",
		---@param style string "latte"|"frappe"|"macchiato"|"mocha"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				flavour = (style ~= "" and style) or "mocha",
				transparent_background = transparent,
				term_colors = true,
				dim_inactive = { enabled = false, shade = "dark", percentage = 0.15 },
				styles = {
					comments = { "italic" },
					conditionals = { "italic" },
					keywords = { "bold" },
					functions = {},
					strings = {},
					variables = {},
				},
				integrations = {
					aerial = true,
					bufferline = true,
					cmp = true,
					dashboard = true,
					diffview = true,
					flash = true,
					gitsigns = true,
					indent_blankline = { enabled = true, scope_color = "lavender" },
					lsp_trouble = true,
					mason = true,
					mini = { enabled = true, indentscope_color = "lavender" },
					native_lsp = {
						enabled = true,
						underlines = {
							errors = { "undercurl" },
							hints = { "undercurl" },
							warnings = { "undercurl" },
							information = { "undercurl" },
						},
					},
					neotree = true,
					noice = true,
					notify = true,
					semantic_tokens = true,
					snacks = true,
					telescope = { enabled = true },
					treesitter = true,
					treesitter_context = true,
					which_key = true,
				},
			}
		end,
	},

	-- ── #2 Tokyo Night — Night / Storm / Moon / Day ──────────────────
	tokyonight = {
		module = "tokyonight",
		---@param style string "night"|"storm"|"moon"|"day"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				style = (style ~= "" and style) or "storm",
				transparent = transparent,
				terminal_colors = true,
				dim_inactive = false,
				lualine_bold = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
					functions = {},
					variables = {},
					sidebars = transparent and "transparent" or "dark",
					floats = transparent and "transparent" or "dark",
				},
				on_highlights = function(hl, c)
					hl.CursorLineNr = { fg = c.orange, bold = true }
				end,
			}
		end,
	},

	-- ── #3 Rose Pine — Main / Moon / Dawn ────────────────────────────
	["rose-pine"] = {
		module = "rose-pine",
		---@param style string "main"|"moon"|"dawn"
		---@return string
		colorscheme_name = function(style)
			if style ~= "" and style ~= "main" then return "rose-pine-" .. style end
			return "rose-pine"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				variant = (style ~= "" and style) or "auto",
				dark_variant = "main",
				dim_inactive_windows = false,
				extend_background_behind_borders = true,
				styles = {
					bold = true,
					italic = true,
					transparency = transparent,
				},
				highlight_groups = {
					CursorLineNr = { fg = "gold", bold = true },
					StatusLine = { fg = "love", bg = "love", blend = 10 },
				},
			}
		end,
	},

	-- ── #4 Kanagawa — Wave / Dragon / Lotus ──────────────────────────
	kanagawa = {
		module = "kanagawa",
		---@param style string "wave"|"dragon"|"lotus"
		---@return string
		colorscheme_name = function(style)
			if style ~= "" then return "kanagawa-" .. style end
			return "kanagawa"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				compile = false,
				undercurl = true,
				commentStyle = { italic = true },
				functionStyle = {},
				keywordStyle = { italic = true },
				statementStyle = { bold = true },
				typeStyle = {},
				transparent = transparent,
				dimInactive = false,
				terminalColors = true,
				theme = (style ~= "" and style) or "wave",
				colors = { theme = {} },
				overrides = function()
					return {}
				end,
			}
		end,
	},

	-- ── #5 Gruvbox Material — Hard/Medium/Soft × Dark/Light ──────────
	["gruvbox-material"] = {
		module = "gruvbox-material",
		---@return string
		colorscheme_name = function()
			return "gruvbox-material"
		end,
		---@param style string "hard"|"medium"|"soft"
		---@param transparent boolean
		---@param background string "dark"|"light"
		---@param variant string "material"|"mix"|"original"
		pre_setup = function(style, transparent, background, variant)
			vim.o.background = background or "dark"
			vim.g.gruvbox_material_background = (style ~= "" and style) or "medium"
			vim.g.gruvbox_material_foreground = (variant ~= "" and variant) or "material"
			vim.g.gruvbox_material_enable_bold = 1
			vim.g.gruvbox_material_enable_italic = 1
			vim.g.gruvbox_material_cursor = "auto"
			vim.g.gruvbox_material_transparent_background = transparent and 2 or 0
			vim.g.gruvbox_material_dim_inactive_windows = 0
			vim.g.gruvbox_material_visual = "grey"
			vim.g.gruvbox_material_diagnostic_text_highlight = 1
			vim.g.gruvbox_material_diagnostic_line_highlight = 1
			vim.g.gruvbox_material_diagnostic_virtual_text = "colored"
			vim.g.gruvbox_material_better_performance = 1
		end,
	},

	-- ── #6 Everforest — Hard/Medium/Soft × Dark/Light ────────────────
	everforest = {
		module = "everforest",
		---@return string
		colorscheme_name = function()
			return "everforest"
		end,
		---@param style string "hard"|"medium"|"soft"
		---@param transparent boolean
		---@param background string "dark"|"light"
		pre_setup = function(style, transparent, background)
			vim.o.background = background or "dark"
			vim.g.everforest_background = (style ~= "" and style) or "medium"
			vim.g.everforest_enable_italic = 1
			vim.g.everforest_cursor = "auto"
			vim.g.everforest_transparent_background = transparent and 2 or 0
			vim.g.everforest_dim_inactive_windows = 0
			vim.g.everforest_diagnostic_text_highlight = 1
			vim.g.everforest_diagnostic_line_highlight = 1
			vim.g.everforest_diagnostic_virtual_text = "colored"
			vim.g.everforest_better_performance = 1
		end,
	},

	-- ── #7 Nord — Default (dark only) ────────────────────────────────
	nord = {
		module = "nord",
		---@param _ string (unused — single variant)
		---@param transparent boolean
		pre_setup = function(_, transparent)
			vim.g.nord_contrast = true
			vim.g.nord_borders = true
			vim.g.nord_disable_background = transparent
			vim.g.nord_italic = true
			vim.g.nord_uniform_diff_background = true
			vim.g.nord_bold = true
		end,
		---@return table
		setup = function()
			return {}
		end,
	},

	-- ── #8 OneDark Pro — Onedark / Onelight / Vivid / Dark ──────────
	["onedark-pro"] = {
		module = "onedarkpro",
		---@param style string "onedark"|"onelight"|"onedark_vivid"|"onedark_dark"
		---@return string
		colorscheme_name = function(style)
			return (style ~= "" and style) or "onedark"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				colors = {},
				highlights = {},
				styles = {
					types = "NONE",
					methods = "NONE",
					numbers = "NONE",
					strings = "NONE",
					comments = "italic",
					keywords = "bold,italic",
					constants = "NONE",
					functions = "NONE",
					operators = "NONE",
					variables = "NONE",
					parameters = "NONE",
					conditionals = "italic",
					virtual_text = "NONE",
				},
				options = {
					cursorline = true,
					transparency = transparent,
					lualine_transparency = false,
					highlight_inactive_windows = false,
				},
			}
		end,
	},

	-- ── #9 Nightfox — Nightfox/Dayfox/Dawnfox/Duskfox/etc. ──────────
	nightfox = {
		module = "nightfox",
		---@param style string "nightfox"|"dayfox"|"dawnfox"|"duskfox"|"nordfox"|"terafox"|"carbonfox"
		---@return string
		colorscheme_name = function(style)
			return (style ~= "" and style) or "nightfox"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				options = {
					compile_path = vim.fn.stdpath("cache") .. "/nightfox",
					compile_file_suffix = "_compiled",
					transparent = transparent,
					terminal_colors = true,
					dim_inactive = false,
					module_default = true,
					styles = {
						comments = "italic",
						conditionals = "NONE",
						constants = "NONE",
						functions = "NONE",
						keywords = "bold",
						numbers = "NONE",
						operators = "NONE",
						strings = "NONE",
						types = "italic,bold",
						variables = "NONE",
					},
					inverse = {
						match_paren = false,
						visual = false,
						search = true,
					},
				},
				palettes = {},
				specs = {},
				groups = {},
			}
		end,
	},

	-- ── #10 Solarized Osaka — Dark / Light ───────────────────────────
	["solarized-osaka"] = {
		module = "solarized-osaka",
		---@param _ string (unused — controlled by vim.o.background)
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent = transparent,
				terminal_colors = true,
				dim_inactive = false,
				lualine_bold = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
					functions = {},
					variables = {},
					sidebars = transparent and "transparent" or "dark",
					floats = transparent and "transparent" or "dark",
				},
				sidebars = { "qf", "help", "terminal", "packer" },
				day_brightness = 0.3,
				on_highlights = function() end,
			}
		end,
	},

	-- ── #11 Dracula — Default / Soft ─────────────────────────────────
	dracula = {
		module = "dracula",
		---@param style string "dracula"|"dracula-soft"|"soft"
		---@return string
		colorscheme_name = function(style)
			if style == "soft" or style == "dracula-soft" then return "dracula-soft" end
			return "dracula"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent_bg = transparent,
				show_end_of_buffer = true,
				lualine_bg_color = nil,
				italic_comment = true,
				overrides = {},
			}
		end,
	},

	-- ── #12 GitHub Theme — github_dark_* / github_light_* ────────────
	["github-theme"] = {
		module = "github-theme",
		---@param style string One of the github_ variants
		---@return string
		colorscheme_name = function(style)
			if style ~= "" then
				if not style:match("^github_") then return "github_" .. style end
				return style
			end
			return "github_dark"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				options = {
					compile_path = vim.fn.stdpath("cache") .. "/github-theme",
					compile_file_suffix = "_compiled",
					hide_end_of_buffer = true,
					hide_nc_statusline = true,
					transparent = transparent,
					terminal_colors = true,
					dim_inactive = false,
					module_default = true,
					styles = {
						comments = "italic",
						functions = "NONE",
						keywords = "bold",
						variables = "NONE",
						conditionals = "NONE",
						constants = "NONE",
						numbers = "NONE",
						operators = "NONE",
						strings = "NONE",
						types = "NONE",
					},
					inverse = {
						match_paren = false,
						visual = false,
						search = false,
					},
					darken = {
						floats = false,
						sidebars = {
							enable = true,
							list = {},
						},
					},
				},
				palettes = {},
				specs = {},
				groups = {},
			}
		end,
	},

	-- ── #13 Monokai Pro — Classic/Octagon/Pro/Machine/etc. ───────────
	["monokai-pro"] = {
		module = "monokai",
		---@return string
		colorscheme_name = function()
			return "monokai"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent_background = transparent,
				terminal_colors = true,
				devicons = true,
				italic_comments = true,
			}
		end,
	},

	-- ── #14 Cyberdream — Dark / Light ────────────────────────────────
	cyberdream = {
		module = "cyberdream",
		---@param style string "dark"|"light"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			local is_light = (style == "light")
			return {
				transparent = transparent,
				italic_comments = true,
				hide_fillchars = false,
				borderless_telescope = true,
				terminal_colors = true,
				theme = {
					variant = is_light and "light" or "default",
				},
			}
		end,
	},

	-- ── #15 Material — Darker/Lighter/Oceanic/Palenight/Deep Ocean ───
	material = {
		module = "material",
		---@return string
		colorscheme_name = function()
			return "material"
		end,
		---@param style string "darker"|"lighter"|"oceanic"|"palenight"|"deep ocean"
		pre_setup = function(style)
			vim.g.material_style = (style ~= "" and style) or "deep ocean"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				contrast = {
					terminal = false,
					sidebars = false,
					floating_windows = false,
					cursor_line = false,
					non_current_windows = false,
					filetypes = {},
				},
				styles = {
					comments = { italic = true },
					strings = {},
					keywords = { bold = true },
					functions = {},
					variables = {},
					operators = {},
					types = {},
				},
				plugins = {
					"dap",
					"dashboard",
					"gitsigns",
					"indent-blankline",
					"mini",
					"neotree",
					"noice",
					"nvim-cmp",
					"mini.icons",
					"telescope",
					"trouble",
					"which-key",
				},
				disable = {
					colored_cursor = false,
					borders = false,
					background = transparent,
					term_colors = false,
					eob_lines = false,
				},
				lualine_style = "default",
			}
		end,
	},

	-- ── #16 Bamboo — Vulgaris / Multiplex / Light ────────────────────
	bamboo = {
		module = "bamboo",
		---@param style string "vulgaris"|"multiplex"|"light"
		---@return string
		colorscheme_name = function(style)
			if style ~= "" and style ~= "vulgaris" then return "bamboo-" .. style end
			return "bamboo"
		end,
		---@param style string
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				style = (style ~= "" and style) or "vulgaris",
				transparent = transparent,
				dim_inactive = false,
				term_colors = true,
				ending_tildes = false,
				code_style = {
					comments = { italic = true },
					conditionals = { italic = true },
					keywords = {},
					functions = {},
					namespaces = { italic = true },
					parameters = { italic = true },
					strings = {},
					variables = {},
				},
				lualine = { transparent = transparent },
				diagnostics = {
					darker = true,
					undercurl = true,
					background = true,
				},
			}
		end,
	},

	-- ── #17 Oxocarbon — Dark / Light (IBM Carbon) ────────────────────
	oxocarbon = {
		module = "oxocarbon",
		---@return string
		colorscheme_name = function()
			return "oxocarbon"
		end,
		---@param _ string (unused)
		---@param _ boolean (unused)
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
	},

	-- ── #18 Melange — Dark / Light ───────────────────────────────────
	melange = {
		module = "melange",
		---@return string
		colorscheme_name = function()
			return "melange"
		end,
		---@param _ string (unused)
		---@param _ boolean (unused)
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
	},

	-- ── #19 Fluoromachine — Fluoromachine / Retrowave / Delta ────────
	fluoromachine = {
		module = "fluoromachine",
		---@param style string "fluoromachine"|"retrowave"|"delta"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				glow = true,
				brightness = 0.05,
				theme = (style ~= "" and style) or "fluoromachine",
				transparent = transparent and "full" or false,
			}
		end,
	},

	-- ── #20 VSCode — Dark+ / Light+ ─────────────────────────────────
	vscode = {
		module = "vscode",
		---@return string
		colorscheme_name = function()
			return "vscode"
		end,
		---@param _ string
		---@param _ boolean
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent = transparent,
				italic_comments = true,
				underline_links = true,
				disable_nvimtree_bg = transparent,
				color_overrides = {},
				group_overrides = {},
			}
		end,
	},

	-- ── #21 Night Owl — Dark / Light ─────────────────────────────────
	["night-owl"] = {
		module = "night-owl",
		---@param style string "dark"|"light"
		---@return string
		colorscheme_name = function(style)
			if style == "light" then return "night-owl-light" end
			return "night-owl"
		end,
		---@param _ string
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				bold = true,
				italics = true,
				underline = true,
				undercurl = true,
				transparent_background = transparent,
			}
		end,
	},

	-- ── #22 Nightfly — Default (dark only) ───────────────────────────
	nightfly = {
		module = "nightfly",
		---@return string
		colorscheme_name = function()
			return "nightfly"
		end,
		---@param _ string (unused — single variant)
		---@param transparent boolean
		pre_setup = function(_, transparent)
			vim.g.nightflyTransparent = transparent
			vim.g.nightflyCursorColor = true
			vim.g.nightflyItalics = true
			vim.g.nightflyNormalFloat = true
			vim.g.nightflyTerminalColors = true
			vim.g.nightflyUndercurls = true
			vim.g.nightflyUnderlineMatchParen = false
			vim.g.nightflyVirtualTextColor = true
		end,
	},

	-- ── #23 Zenbones — Collection (requires lush.nvim) ───────────────
	zenbones = {
		module = "zenbones",
		deps = { "rktjmp/lush.nvim" },
		---@param style string Variant name from the zenbones family
		---@return string
		colorscheme_name = function(style)
			return (style ~= "" and style) or "zenbones"
		end,
		---@param style string
		---@param transparent boolean
		pre_setup = function(style, transparent)
			local base = (style ~= "" and style) or "zenbones"
			vim.g[base] = vim.tbl_extend("force", vim.g[base] or {}, {
				transparent_background = transparent,
				italic_comments = true,
				darken_noncurrent_window = false,
			})
		end,
	},

	-- ── #24 Yorumi — Yorumi / Abyss ─────────────────────────────────
	yorumi = {
		module = "yorumi",
		---@return string
		colorscheme_name = function()
			return "yorumi"
		end,
		---@param style string "yorumi"|"abyss"
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				transparent = transparent,
				style = (style ~= "" and style) or "yorumi",
			}
		end,
	},

	-- ── #25 Gruvbox (classic) — Dark / Light ─────────────────────────
	gruvbox = {
		module = "gruvbox",
		---@return string
		colorscheme_name = function()
			return "gruvbox"
		end,
		---@param _ string
		---@param _ boolean
		---@param background string "dark"|"light"
		pre_setup = function(_, _, background)
			vim.o.background = background or "dark"
		end,
		---@param style string contrast: "hard"|"soft"|""
		---@param transparent boolean
		---@return table
		setup = function(style, transparent)
			return {
				terminal_colors = true,
				undercurl = true,
				underline = true,
				bold = true,
				italic = {
					strings = true,
					emphasis = true,
					comments = true,
					operators = false,
					folds = true,
				},
				strikethrough = true,
				invert_selection = false,
				invert_signs = false,
				invert_tabline = false,
				invert_intend_guides = false,
				inverse = true,
				contrast = (style ~= "" and style) or "",
				palette_overrides = {},
				overrides = {},
				dim_inactive = false,
				transparent_mode = transparent,
			}
		end,
	},

	-- ── #26 Shadow — Default (dark only, minimalist) ─────────────────
	shadow = {
		module = "shadow",
		---@return string
		colorscheme_name = function()
			return "shadow"
		end,
		---@param _ string (unused — single variant)
		---@param transparent boolean
		---@return table
		setup = function(_, transparent)
			return {
				transparent = transparent,
			}
		end,
	},
}
