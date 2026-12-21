---@file lua/langs/markdown.lua
---@description Markdown — LSP (marksman), formatter, linter, treesitter, preview & buffer-local keymaps
---@module "langs.markdown"
---@author ca971
---@license MIT
---@version 1.1.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see langs.json               JSON language support (shared prettier)
---@see langs.yaml               YAML language support (frontmatter)
---
-- GUARD
--
-- Early return if Markdown support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("markdown") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Markdown Nerd Font icon (trailing whitespace stripped)
local md_icon = icons.lang.markdown:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group label for Markdown buffers.
-- The group is buffer-local and only visible when filetype == "markdown".

keys.lang_group("markdown", "Markdown", md_icon)

-- KEYMAPS
--
-- Registered in a separate module to keep this spec readable.
require("langs.markdown.keymaps")

-- MINI.ALIGN PRESETS
--
-- Registers Markdown-specific alignment presets for mini.align:
-- • markdown_table — align table columns on "|"
--
-- Uses a guard (`is_language_loaded`) to prevent duplicate registration
-- when the module is re-sourced.

do
	local align_ok, align_registry = pcall(require, "core.mini-align-registry")

	if align_ok and not align_registry.is_language_loaded("markdown") then
		---@type string Alignment preset icon from icons.file
		local md_align_icon = icons.file.Markdown

		-- ── Register presets ─────────────────────────────────────────
		align_registry.register_many({
			markdown_table = {
				description = "Align Markdown table columns on '|'",
				icon = md_align_icon,
				split_pattern = "|",
				category = "data",
				lang = "markdown",
				filetypes = { "markdown" },
			},
		})

		-- ── Set default filetype mapping ─────────────────────────────
		align_registry.set_ft_mapping("markdown", "markdown_table")
		align_registry.mark_language_loaded("markdown")

		-- ── Alignment keymaps ────────────────────────────────────────
		keys.lang_map("markdown", { "n", "x" }, "<leader>aL", align_registry.make_align_fn("markdown_table"), {
			desc = md_align_icon .. "  Align Markdown table",
		})
	end
end

-- RUNTIME SETUP — FILETYPE, BUFFER OPTIONS
--
-- Runs at MODULE IMPORT TIME. Decoupled from any plugin lifecycle.
-- Guarantees filetype detection and buffer options are active
-- regardless of which plugins are loaded or their load order.

-- ── 1. Filetype detection ────────────────────────────────────────────────
vim.filetype.add({
	extension = {
		md = "markdown",
		mdx = "markdown.mdx",
		rmd = "rmd",
	},
	filename = {
		["README"] = "markdown",
		["CHANGELOG"] = "markdown",
		["LICENSE"] = "markdown",
	},
	pattern = {
		["%.marksman%.toml$"] = "toml",
		["%.markdownlint.*"] = "json",
	},
})

-- ── 2. Buffer-local options for prose filetypes ──────────────────────────
local prose_augroup = vim.api.nvim_create_augroup("MarkdownProseOpts", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
	group = prose_augroup,
	pattern = {
		"markdown",
		"markdown.mdx",
		"text",
		"plaintex",
		"rst",
		"org",
		"norg",
		"gitcommit",
		"mail",
	},
	callback = function()
		local opt = vim.opt_local
		opt.wrap = true
		opt.conceallevel = 2
		opt.linebreak = true
		opt.breakindent = true
		opt.breakindentopt = "shift:2"
		opt.textwidth = 80
		opt.colorcolumn = "80"
		opt.tabstop = 2
		opt.shiftwidth = 2
		opt.softtabstop = 2
		opt.expandtab = true
		opt.formatoptions = "tcroqnlj"
		opt.commentstring = "<!-- %s -->"
		opt.number = true
		opt.relativenumber = false
		opt.spell = true
		opt.spelllang = "en_us"
	end,
})

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Markdown-specific
-- parts (servers, formatters, linters, parsers, prose tools).
--
-- Loading strategy:
-- │ Plugin                     │ How it lazy-loads for Markdown       │
-- │ nvim-lspconfig             │ opts merge (marksman server added)   │
-- │ mason.nvim                 │ opts merge (tools → ensure_installed)│
-- │ conform.nvim               │ opts merge (formatters_by_ft)        │
-- │ nvim-lint                  │ opts merge (linters_by_ft)           │
-- │ nvim-treesitter            │ opts merge (parsers → ensure_install)│
-- │ render-markdown.nvim       │ ft = "markdown" (true lazy load)    │
-- │ markdown-preview.nvim      │ ft + cmd (true lazy load)           │
-- │ obsidian.nvim              │ ft + cond (.obsidian dir check)     │
-- │ mkdnflow.nvim              │ ft = "markdown" (true lazy load)    │
-- │ vim-table-mode             │ ft = "markdown" (true lazy load)    │
-- │ img-clip.nvim              │ ft = "markdown" (true lazy load)    │
-- │ nvim-toc                   │ ft = "markdown" (true lazy load)    │
-- │ toggle-checkbox.nvim       │ ft = "markdown" (true lazy load)    │
-- │ follow-md-links.nvim       │ ft = "markdown" (true lazy load)    │

---@return LazyPluginSpec[]
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────────
	-- marksman: cross-file references, wiki-links, heading completion.
	-- Filetype detection and buffer options are at module level above.
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				marksman = {},
			},
		},
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"prettier",
				"markdownlint-cli2",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- prettier:           prose-wrap at 80 chars, 2-space indent
	-- markdownlint-cli2:  auto-fixes lintable issues
	-- markdown-toc:       auto-generates/updates TOC markers
	--
	-- FIX: removed `optional = true` (can prevent merge)
	-- FIX: formatter config targets `prettier` (was `prettierd` — bug)
	{
		"stevearc/conform.nvim",
		opts = {
			formatters_by_ft = {
				["markdown"] = { "prettier", "markdownlint-cli2", "markdown-toc" },
				["markdown.mdx"] = { "prettier", "markdownlint-cli2", "markdown-toc" },
			},
			formatters = {
				prettier = {
					prepend_args = {
						"--prose-wrap",
						"always",
						"--print-width",
						"80",
						"--tab-width",
						"2",
					},
				},
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- FIX: removed `optional = true`
	{
		"mfussenegger/nvim-lint",
		opts = {
			linters_by_ft = {
				markdown = { "markdownlint-cli2" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"markdown",
				"markdown_inline",
				"html",
				"latex",
				"yaml",
				"toml",
				"mermaid",
			},
		},
	},

	-- ── OBSIDIAN ───────────────────────────────────────────────────────────
	{
		"epwalsh/obsidian.nvim",
		version = "*",
		lazy = true,
		ft = { "markdown" },
		cond = function()
			local cwd = vim.fn.getcwd()
			return vim.fn.filereadable(cwd .. "/.obsidian/app.json") == 1 or vim.fn.isdirectory(cwd .. "/.obsidian") == 1
		end,
		dependencies = {
			"nvim-lua/plenary.nvim",
			"saghen/blink.cmp",
			"nvim-telescope/telescope.nvim",
		},
		opts = {
			workspaces = {
				{
					name = "auto",
					path = function()
						return vim.fn.getcwd()
					end,
				},
			},
			completion = {
				nvim_cmp = true,
				min_chars = 2,
			},
			new_notes_location = "current_dir",
			note_id_func = function(title)
				if title ~= nil then return title:gsub(" ", "-"):gsub("[^A-Za-z0-9-]", ""):lower() end
				return tostring(os.time())
			end,
			wiki_link_func = function(opts)
				if opts.id == opts.label then return string.format("[[%s]]", opts.id) end
				return string.format("[[%s|%s]]", opts.id, opts.label)
			end,
			mappings = {
				["gf"] = {
					action = function()
						return require("obsidian").util.gf_passthrough()
					end,
					opts = { noremap = false, expr = true, buffer = true },
				},
				["<leader>oc"] = {
					action = function()
						return require("obsidian").util.toggle_checkbox()
					end,
					opts = { buffer = true },
				},
			},
			ui = {
				enable = true,
				checkboxes = {
					[" "] = { char = "󰄱", hl_group = "ObsidianTodo" },
					["x"] = { char = "", hl_group = "ObsidianDone" },
					[">"] = { char = "", hl_group = "ObsidianRightArrow" },
					["~"] = { char = "󰰱", hl_group = "ObsidianTilde" },
				},
				bullets = { char = "•", hl_group = "ObsidianBullet" },
				external_link_icon = { char = "", hl_group = "ObsidianExtLinkIcon" },
				reference_text = { hl_group = "ObsidianRefText" },
				highlight_text = { hl_group = "ObsidianHighlightText" },
				tags = { hl_group = "ObsidianTag" },
			},
		},
	},

	-- ── RENDER MARKDOWN ────────────────────────────────────────────────────
	{
		"MeanderingProgrammer/render-markdown.nvim",
		ft = { "markdown", "norg", "rmd", "org", "codecompanion", "Avante" },
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
			"echasnovski/mini.icons",
		},
		opts = {
			file_types = { "markdown", "norg", "rmd", "org", "codecompanion", "Avante" },
			code = {
				sign = false,
				width = "block",
				right_pad = 1,
				language_pad = 1,
				language_name = true,
				border = "thin",
				highlight = "RenderMarkdownCode",
			},
			heading = {
				sign = false,
				icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
				backgrounds = {
					"RenderMarkdownH1Bg",
					"RenderMarkdownH2Bg",
					"RenderMarkdownH3Bg",
					"RenderMarkdownH4Bg",
					"RenderMarkdownH5Bg",
					"RenderMarkdownH6Bg",
				},
				foregrounds = {
					"RenderMarkdownH1",
					"RenderMarkdownH2",
					"RenderMarkdownH3",
					"RenderMarkdownH4",
					"RenderMarkdownH5",
					"RenderMarkdownH6",
				},
			},
			bullet = {
				icons = { "●", "○", "◆", "◇" },
			},
			checkbox = {
				unchecked = { icon = "󰄱 " },
				checked = { icon = "󰱒 " },
				custom = {
					partial = { raw = "[~]", rendered = "󰥔 ", highlight = "RenderMarkdownWarn" },
					forwarded = { raw = "[>]", rendered = "󰒊 ", highlight = "RenderMarkdownInfo" },
					important = { raw = "[!]", rendered = "󰀦 ", highlight = "RenderMarkdownError" },
					question = { raw = "[?]", rendered = "󰘥 ", highlight = "RenderMarkdownWarn" },
				},
			},
			dash = {
				icon = "─",
				width = "full",
			},
			link = {
				hyperlink = "󰌹 ",
				image = "󰥶 ",
				email = "󰇮 ",
			},
			pipe_table = {
				enabled = true,
				style = "full",
				cell = "padded",
			},
			quote = {
				repeat_linebreak = true,
			},
			win_options = {
				conceallevel = { rendered = 2 },
				concealcursor = { rendered = "nc" },
			},
			anti_conceal = {
				enabled = true,
				above = 0,
				below = 0,
			},
		},
	},

	-- ── MARKDOWN PREVIEW ───────────────────────────────────────────────────
	{
		"iamcco/markdown-preview.nvim",
		cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
		ft = { "markdown" },
		build = function()
			require("lazy").load({ plugins = { "markdown-preview.nvim" } })
			vim.fn["mkdp#util#install"]()
		end,
		init = function()
			vim.g.mkdp_auto_start = 0
			vim.g.mkdp_auto_close = 1
			vim.g.mkdp_refresh_slow = 0
			vim.g.mkdp_preview_options = {
				mkit = {},
				katex = {},
				uml = {},
				maid = {},
				disable_sync_scroll = 0,
				sync_scroll_type = "middle",
				hide_yaml_meta = 1,
				sequence_diagrams = {},
				flowchart_diagrams = {},
				content_editable = false,
				disable_filename = 0,
				toc = {},
			}
			vim.g.mkdp_theme = "dark"
			vim.g.mkdp_page_title = "${name} — Preview"
			vim.g.mkdp_filetypes = { "markdown" }
		end,
	},

	-- ── IMG-CLIP ───────────────────────────────────────────────────────────
	{
		"HakonHarnes/img-clip.nvim",
		ft = { "markdown", "norg", "org" },
		opts = {
			default = {
				dir_path = "assets/images",
				relative_to_current_file = true,
				prompt_for_file_name = true,
				file_name = "%Y%m%d-%H%M%S",
				extension = "png",
				template = "![$CURSOR]($FILE_PATH)",
			},
			filetypes = {
				markdown = {
					url_encode_path = true,
					template = "![$CURSOR]($FILE_PATH)",
				},
			},
		},
	},

	-- ── VIM-TABLE-MODE ─────────────────────────────────────────────────────
	{
		"dhruvasagar/vim-table-mode",
		ft = { "markdown" },
		init = function()
			vim.g.table_mode_corner = "|"
			vim.g.table_mode_header_fillchar = "-"
			vim.g.table_mode_auto_align = 1
		end,
	},

	-- ── MARKDOWN-TOC ───────────────────────────────────────────────────────
	{
		"richardbizik/nvim-toc",
		ft = { "markdown" },
		opts = {
			toc_header = "Table of Contents",
		},
	},

	-- ── TOGGLE CHECKBOX ────────────────────────────────────────────────────
	{
		"opdavies/toggle-checkbox.nvim",
		ft = { "markdown" },
	},

	-- ── FOLLOW-MD-LINKS ────────────────────────────────────────────────────
	{
		"jghauser/follow-md-links.nvim",
		ft = { "markdown" },
	},

	-- ── MKDNFLOW ───────────────────────────────────────────────────────────
	{
		"jakewvincent/mkdnflow.nvim",
		ft = { "markdown" },
		opts = {
			modules = {
				bib = false,
				buffers = true,
				conceal = false,
				cursor = true,
				folds = false,
				foldtext = false,
				links = true,
				lists = true,
				maps = true,
				paths = true,
				tables = true,
				yaml = false,
			},

			-- FIX: use Neovim filetype names (not extensions)
			-- OLD: { md = true, rmd = true, mdx = true }
			filetypes = { "markdown", "rmd", "markdown.mdx" },

			create_dirs = true,
			perspective = {
				priority = "current",
				fallback = "first",
				root_tell = ".git",
				nvim_wd_heel = false,
			},
			wrap = false,
			links = {
				style = "markdown",
				name_is_source = false,
				conceal = false,
				context = 0,
				implicit_extension = nil,
				transform_implicit = false,
				transform_explicit = function(text)
					return text:gsub(" ", "-"):lower()
				end,
			},

			-- FIX: flatten placeholders (remove before/after nesting)
			-- OLD: placeholders = { before = { title = ..., date = ... }, after = {} }
			new_file_template = {
				use_template = true,
				placeholders = {
					title = "link_title",
					date = "os_date",
				},
				template = "# {{ title }}\n\nDate: {{ date }}\n\n",
			},

			-- FIX: complete rewrite of to_do section
			-- OLD: symbols, not_started, in_progress, complete, update_parents
			-- NEW: statuses (dict), status_order, status_propagation
			to_do = {
				statuses = {
					[" "] = { name = "not_started" },
					["-"] = { name = "in_progress" },
					["x"] = { name = "complete" },
				},
				status_order = { " ", "-", "x" },
				status_propagation = {
					up = true,
				},
			},

			tables = {
				trim_whitespace = true,
				format_on_move = true,
				auto_extend_rows = false,
				auto_extend_cols = false,
			},
			mappings = {
				MkdnEnter = { { "n", "v" }, "<CR>" },
				MkdnTab = false,
				MkdnSTab = false,
				MkdnNextLink = { "n", "]l" },
				MkdnPrevLink = { "n", "[l" },
				MkdnNextHeading = { "n", "]]" },
				MkdnPrevHeading = { "n", "[[" },
				MkdnGoBack = { "n", "<BS>" },
				MkdnGoForward = false,
				MkdnCreateLink = false,
				MkdnCreateLinkFromClipboard = { { "n", "v" }, "<leader>lmL" },
				MkdnFollowLink = false,
				MkdnDestroyLink = { "n", "<leader>lmd" },
				MkdnTagSpan = { "v", "<M-CR>" },
				MkdnMoveSource = { "n", "<F2>" },
				MkdnYankAnchorLink = { "n", "yaa" },
				MkdnYankFileAnchorLink = { "n", "yfa" },
				MkdnIncreaseHeading = { "n", "+" },
				MkdnDecreaseHeading = { "n", "-" },
				MkdnToggleToDo = { { "n", "v" }, "<leader>lmc" },
				MkdnNewListItem = false,
				MkdnNewListItemBelowInsert = { "n", "o" },
				MkdnNewListItemAboveInsert = { "n", "O" },
				MkdnExtendList = false,
				MkdnUpdateNumbering = { "n", "<leader>lmn" },
				MkdnTableNextCell = { "i", "<Tab>" },
				MkdnTablePrevCell = { "i", "<S-Tab>" },
				MkdnTableNextRow = false,
				MkdnTablePrevRow = { "i", "<M-CR>" },
				MkdnTableNewRowBelow = { "n", "<leader>lmir" },
				MkdnTableNewRowAbove = { "n", "<leader>lmiR" },
				MkdnTableNewColAfter = { "n", "<leader>lmia" },
				MkdnTableNewColBefore = { "n", "<leader>lmiA" },
				MkdnFoldSection = { "n", "<leader>lmf" },
				MkdnUnfoldSection = { "n", "<leader>lmF" },
			},
		},
	},
}
