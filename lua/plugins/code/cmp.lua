---@file lua/plugins/code/cmp.lua
---@description Blink.cmp — enterprise-grade completion engine with per-filetype sources and AI integration
---@module "plugins.code.cmp"
---@version 1.0.0
---@since 2026-02
---@see plugins.code.lazydev LazyDev provides Neovim API completion for Lua files
---@see plugins.code.lsp LSP servers provide primary completion data
---@see plugins.ai.codecompanion CodeCompanion AI source (conditional)
---@see core.icons Icons for kind display and source indicators
---@see core.settings Settings for AI chain, UI borders, plugin toggling
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("cmp") then return {} end
local cmp_helpers = require("plugins.code.cmp.helpers")
local MAX_BUFFER_SIZE = cmp_helpers.MAX_BUFFER_SIZE
local ai_active = cmp_helpers.ai_active
local ai_excluded_ft = cmp_helpers.ai_excluded_ft
local api = cmp_helpers.api
local apply_highlights = cmp_helpers.apply_highlights
local build_default_sources = cmp_helpers.build_default_sources
local build_per_filetype = cmp_helpers.build_per_filetype
local icons = cmp_helpers.icons
local is_completion_enabled = cmp_helpers.is_completion_enabled
local source_display = cmp_helpers.source_display
local use_codecompanion_source = cmp_helpers.use_codecompanion_source

-- PLUGIN SPEC

local float_border = settings:get("ui.float_border", "rounded")

return {
	{
		"saghen/blink.cmp",
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" },
		dependencies = {
			-- ── Snippet engine ─────────────────────────────────────
			-- Full spec in lua/plugins/code/luasnip.lua
			-- lazy.nvim merges specs automatically.
			"L3MON4D3/LuaSnip",

			-- ── Blink extensions ───────────────────────────────────
			{ "saghen/blink.compat", version = "*", lazy = true, opts = {} },
			{ "moyiz/blink-emoji.nvim", lazy = true },
			{ "Kaiser-Yang/blink-cmp-dictionary", lazy = true },
			{
				"mikavilpas/blink-ripgrep.nvim",
				lazy = true,
				cond = function()
					return vim.fn.executable("rg") == 1
				end,
			},

			-- ── Git completion (conventional commits, co-authors) ──
			{
				"Kaiser-Yang/blink-cmp-git",
				lazy = true,
				dependencies = { "nvim-lua/plenary.nvim" },
				cond = function()
					return vim.fn.executable("git") == 1
				end,
			},
		},

		---@module 'blink.cmp'
		---@type blink.cmp.Config
		opts = {
			-- TOP-LEVEL ENABLED GUARD
			--
			-- Controls whether blink.cmp is active for the current buffer.
			-- Must be at the top level of opts (NOT under completion).
			-- Disables completion in large files (>1MB) and special buffers.
			enabled = is_completion_enabled,

			-- ── Keymap ───────────────────────────────────────────────
			keymap = {
				preset = "none",
				["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
				["<C-e>"] = { "hide", "fallback" },
				["<CR>"] = { "accept", "fallback" },
				["<S-CR>"] = {
					function(cmp)
						return cmp.accept({ behavior = "replace" })
					end,
					"fallback",
				},
				["<C-CR>"] = { "cancel", "fallback" },
				["<Tab>"] = {
					function(cmp)
						if cmp.snippet_active() then
							return cmp.accept()
						else
							return cmp.select_next()
						end
					end,
					"snippet_forward",
					"fallback",
				},
				["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
				["<C-n>"] = { "select_next", "fallback" },
				["<C-p>"] = { "select_prev", "fallback" },
				["<C-b>"] = { "scroll_documentation_up", "fallback" },
				["<C-f>"] = { "scroll_documentation_down", "fallback" },
				["<C-k>"] = { "show_signature", "hide_signature", "fallback" },
			},

			-- ── Appearance ───────────────────────────────────────────
			appearance = {
				use_nvim_cmp_as_default = false,
				nerd_font_variant = "mono",
				kind_icons = vim.tbl_extend("force", icons.kinds, {
					CodeCompanion = icons.misc.AI or "󰧑",
				}),
			},

			-- ── Completion ───────────────────────────────────────────
			completion = {
				accept = {
					auto_brackets = { enabled = true },
				},

				list = {
					max_items = 50,
					selection = {
						preselect = true,
						auto_insert = true,
					},
				},

				menu = {
					enabled = true,
					min_width = 20,
					max_height = 15,
					border = float_border,
					winhighlight = table.concat({
						"Normal:BlinkCmpMenu",
						"FloatBorder:BlinkCmpMenuBorder",
						"CursorLine:BlinkCmpMenuSelection",
						"Search:None",
						"PmenuSbar:BlinkCmpScrollBarGutter",
						"PmenuThumb:BlinkCmpScrollBarThumb",
					}, ","),
					scrollbar = true,
					auto_show = true,

					draw = {
						align_to = "label",
						padding = 1,
						gap = 1,
						treesitter = { "lsp" },

						columns = {
							{ "kind_icon" },
							{ "label", "label_description", gap = 1 },
							{ "source_icon" },
						},

						components = {
							kind_icon = {
								ellipsis = false,
								text = function(ctx)
									local ai_kinds = {
										Copilot = icons.kinds.Copilot,
										Supermaven = icons.kinds.Supermaven,
										TabNine = icons.kinds.TabNine,
										Codeium = icons.kinds.Codeium,
										CodeCompanion = icons.misc.AI or "󰧑",
									}
									return (ai_kinds[ctx.kind] or icons.kinds[ctx.kind] or icons.ui.Dot) .. " "
								end,
								highlight = function(ctx)
									return "BlinkCmpKind" .. ctx.kind
								end,
							},

							label = {
								width = { fill = true, max = 50 },
								text = function(ctx)
									return ctx.label .. ctx.label_detail
								end,
								highlight = function(ctx)
									local base = ctx.deprecated and "BlinkCmpLabelDeprecated" or "BlinkCmpLabel"
									local highlights = { { 0, #ctx.label, group = base } }
									if ctx.label_matched_indices then
										for _, idx in ipairs(ctx.label_matched_indices) do
											highlights[#highlights + 1] = { idx, idx + 1, group = "BlinkCmpLabelMatch" }
										end
									end
									return highlights
								end,
							},

							source_icon = {
								width = { max = 4 },
								text = function(ctx)
									local info = source_display[ctx.source_id]
									return (info and info.icon or icons.ui.Dot) .. " "
								end,
								highlight = function(ctx)
									local info = source_display[ctx.source_id]
									return info and info.hl or "BlinkCmpSource"
								end,
							},
						},
					},
				},

				documentation = {
					auto_show = true,
					auto_show_delay_ms = 200,
					update_delay_ms = 50,
					treesitter_highlighting = true,
					window = {
						min_width = 15,
						max_width = 80,
						max_height = 20,
						border = float_border,
						winhighlight = table.concat({
							"Normal:BlinkCmpDoc",
							"FloatBorder:BlinkCmpDocBorder",
							"CursorLine:BlinkCmpDocCursorLine",
							"EndOfBuffer:BlinkCmpDoc",
						}, ","),
						scrollbar = true,
					},
				},

				ghost_text = {
					enabled = ai_active,
				},
			},

			-- ── Signature Help ────────────────────────────────────────
			signature = {
				enabled = true,
				window = {
					min_width = 1,
					max_width = 80,
					max_height = 15,
					border = float_border,
					winhighlight = table.concat({
						"Normal:BlinkCmpSignatureHelp",
						"FloatBorder:BlinkCmpSignatureHelpBorder",
					}, ","),
					scrollbar = false,
					treesitter_highlighting = true,
				},
			},

			-- ── Snippets (LuaSnip) ───────────────────────────────────
			snippets = {
				expand = function(snippet)
					require("luasnip").lsp_expand(snippet)
				end,
				active = function(filter)
					if filter and filter.direction then return require("luasnip").jumpable(filter.direction) end
					return require("luasnip").in_snippet()
				end,
				jump = function(direction)
					require("luasnip").jump(direction)
				end,
			},

			-- ── Sources ──────────────────────────────────────────────
			sources = {
				default = build_default_sources(),
				per_filetype = build_per_filetype(),

				providers = {
					-- ── LSP (score: 100) ─────────────────────────
					lsp = {
						name = "LSP",
						module = "blink.cmp.sources.lsp",
						score_offset = 100,
						fallbacks = { "buffer" },
					},

					-- ── Path (score: 25) ─────────────────────────
					path = {
						name = "Path",
						module = "blink.cmp.sources.path",
						score_offset = 25,
						opts = {
							trailing_slash = true,
							label_trailing_slash = true,
							get_cwd = function(context)
								return vim.fn.expand(("#%d:p:h"):format(context.bufnr))
							end,
							show_hidden_files_by_default = true,
						},
					},

					-- ── Snippets (score: 80) ─────────────────────
					snippets = {
						name = "Snippets",
						module = "blink.cmp.sources.snippets",
						score_offset = 80,
						min_keyword_length = 2,
						opts = {
							friendly_snippets = true,
							search_paths = { vim.fn.stdpath("config") .. "/snippets" },
							global_snippets = { "all" },
						},
					},

					-- ── Buffer (score: -10) ──────────────────────
					buffer = {
						name = "Buffer",
						module = "blink.cmp.sources.buffer",
						score_offset = -10,
						min_keyword_length = 3,
						opts = {
							get_bufnrs = function()
								local bufs = {}
								for _, win in ipairs(api.nvim_list_wins()) do
									local buf = api.nvim_win_get_buf(win)
									local byte_size = api.nvim_buf_get_offset(buf, api.nvim_buf_line_count(buf))
									if byte_size < MAX_BUFFER_SIZE then bufs[buf] = true end
								end
								return vim.tbl_keys(bufs)
							end,
						},
					},

					-- ── LazyDev (score: 90) ──────────────────────
					lazydev = {
						name = "LazyDev",
						module = "lazydev.integrations.blink",
						score_offset = 90,
					},

					-- ── Emoji (score: -5) ────────────────────────
					emoji = {
						name = "Emoji",
						module = "blink-emoji",
						score_offset = -5,
						opts = { insert = true },
					},

					-- ── Dictionary (score: -20) ──────────────────
					dictionary = {
						name = "Dict",
						module = "blink-cmp-dictionary",
						score_offset = -20,
						min_keyword_length = 3,
					},

					-- ── Ripgrep (score: -15) ─────────────────────
					ripgrep = {
						name = "Rg",
						module = "blink-ripgrep",
						score_offset = -15,
						min_keyword_length = 4,
						opts = {
							prefix_min_len = 4,
							context_size = 3,
							max_filesize = "1M",
							additional_rg_options = {
								"--smart-case",
								"--hidden",
								"--glob=!.git",
							},
						},
					},

					-- ── Git (score: 20) ──────────────────────────
					git = {
						name = "Git",
						module = "blink-cmp-git",
						score_offset = 20,
						opts = {
							commit = { enabled = true },
							git_centers = {
								github = {
									issue = { enabled = true },
									pull_request = { enabled = true },
									mention = { enabled = true },
								},
							},
						},
					},

					-- ── CodeCompanion / AI (score: 95) ───────────
					codecompanion = use_codecompanion_source and {
						name = "CodeCompanion",
						module = "codecompanion.providers.completion.blink",
						score_offset = 95,
						enabled = function()
							return not ai_excluded_ft[vim.bo.filetype]
						end,
					} or nil,
				},
			},

			-- ── Cmdline ──────────────────────────────────────────────
			cmdline = {
				sources = function()
					local type = vim.fn.getcmdtype()
					if type == "/" or type == "?" then return { "buffer" } end
					if type == ":" then return { "cmdline", "path" } end
					if type == "@" or type == "-" then return { "buffer", "path" } end
					return {}
				end,
			},

			-- ── Fuzzy ────────────────────────────────────────────────
			fuzzy = {
				use_proximity = true,
				frecency = { enabled = true },
				sorts = { "score", "sort_text" },
			},
		},

		opts_extend = { "sources.default" },

		---@param _ table Plugin spec (unused)
		---@param opts table Resolved blink.cmp options
		config = function(_, opts)
			require("blink.cmp").setup(opts)
			apply_highlights()

			api.nvim_create_autocmd("ColorScheme", {
				group = api.nvim_create_augroup("NvimEnterprise_BlinkHL", { clear = true }),
				desc = "Re-apply blink.cmp highlights after colorscheme change",
				callback = apply_highlights,
			})
		end,
	},

	-- ── Disable nvim-cmp (prevent dual-engine conflicts) ─────────────
	{ "hrsh7th/nvim-cmp", enabled = false },
	{ "hrsh7th/cmp-nvim-lsp", enabled = false },
	{ "hrsh7th/cmp-buffer", enabled = false },
	{ "hrsh7th/cmp-path", enabled = false },
	{ "hrsh7th/cmp-cmdline", enabled = false },
	{ "saadparwaiz1/cmp_luasnip", enabled = false },
}
