---@file lua/plugins/editor/neo-tree.lua
---@description Neo-tree — pro-grade file explorer with git awareness and rich integrations
---@module "plugins.editor.neo-tree"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see plugins.editor.oil       Lightweight file manager (complementary)
---@see plugins.editor.telescope  Telescope integration for find/grep in directory
---@see plugins.editor.diffview   Diffview integration for git log per file
---@see https://github.com/nvim-neo-tree/neo-tree.nvim
---
-- GUARD
local settings = require("core.settings")
if not settings:is_plugin_enabled("neo_tree") then return {} end

-- IMPORTS
---@type Icons
local icons = require("core.icons")
---@type fun(name: string): integer
local augroup = require("core.utils").augroup
---@type PlatformInfo

-- ACTIONS MODULE

local actions = require("plugins.editor.neo-tree.actions")

local NO_REPLACE_TYPES = actions.NO_REPLACE_TYPES
local apply_highlights = actions.apply_highlights
local copy_file_content = actions.copy_file_content
local copy_path = actions.copy_path
local diff_file = actions.diff_file
local file_info_popup = actions.file_info_popup
local get_node_dir = actions.get_node_dir
local git_log_file = actions.git_log_file
local open_terminal_here = actions.open_terminal_here
local refresh = actions.refresh
local system_open = actions.system_open
local telescope_find_in_dir = actions.telescope_find_in_dir
local telescope_grep_in_dir = actions.telescope_grep_in_dir
local toggle_executable = actions.toggle_executable
local trash_delete = actions.trash_delete

-- PLUGIN SPEC

---@type lazy.PluginSpec[]
return {
	{
		"nvim-neo-tree/neo-tree.nvim",
		branch = "v3.x",
		cmd = "Neotree",

		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-mini/mini.icons",
			"MunifTanjim/nui.nvim",

			-- Image preview support (optional, terminal-dependent)
			{
				"3rd/image.nvim",
				optional = true,
				cond = function()
					return vim.env.TERM_PROGRAM == "WezTerm"
						or vim.env.TERM == "xterm-kitty"
						or vim.env.TERM_PROGRAM == "iTerm.app"
				end,
			},

			-- Window picker for opening files in specific splits
			{
				"s1n7ax/nvim-window-picker",
				name = "window-picker",
				event = "VeryLazy",
				version = "2.*",
				opts = {
					hint = "floating-big-letter",
					show_prompt = false,
					filter_rules = {
						include_current_win = false,
						autoselect_one = true,
						bo = {
							filetype = {
								"neo-tree",
								"neo-tree-popup",
								"notify",
								"noice",
								"snacks_notif",
								"quickfix",
								"TelescopePrompt",
							},
							buftype = { "terminal", "quickfix" },
						},
					},
				},
			},
		},

		-- ── Keymaps (lazy.nvim triggers) ─────────────────────────────
		keys = {
			-- stylua: ignore start
			{ "<leader>ee", function() require("neo-tree.command").execute({ toggle = true, position = "left" }) end,                                        desc = icons.tree.Explorer    .. " File Explorer" },
			{ "<leader>eE", function() require("neo-tree.command").execute({ toggle = true, position = "float" }) end,                                       desc = icons.tree.Explorer    .. " Float Explorer" },
			{ "<leader>ef", function() require("neo-tree.command").execute({ reveal = true, position = "left", reveal_force_cwd = true }) end,               desc = icons.documents.FileFind .. " Reveal in Explorer" },
			{ "<leader>eg", function() require("neo-tree.command").execute({ source = "git_status", toggle = true, position = "left" }) end,                 desc = icons.git.Git          .. " Git Explorer" },
			{ "<leader>eb", function() require("neo-tree.command").execute({ source = "buffers", toggle = true, position = "left" }) end,                    desc = icons.ui.Tab           .. " Buffer Explorer" },
			{ "<leader>ed", function() require("neo-tree.command").execute({ source = "document_symbols", toggle = true, position = "right" }) end,          desc = icons.ui.Code          .. " Document Symbols" },
			-- stylua: ignore end
		},

		deactivate = function()
			vim.cmd([[Neotree close]])
		end,

		-- ── Init: directory argument detection ───────────────────────
		init = function()
			vim.api.nvim_create_autocmd("BufEnter", {
				group = augroup("NeoTreeStart"),
				once = true,
				callback = function()
					if package.loaded["neo-tree"] then return end
					local f = vim.fn.argv(0)
					if f and f ~= "" then
						local stat = vim.uv.fs_stat(f)
						if stat and stat.type == "directory" then require("neo-tree") end
					end
				end,
			})
		end,

		-- OPTIONS
		opts = {
			-- ── Sources ──────────────────────────────────────────────
			sources = {
				"filesystem",
				"buffers",
				"git_status",
				"document_symbols",
			},

			-- ── Global behavior ──────────────────────────────────────
			close_if_last_window = true,
			popup_border_style = settings:get("ui.float_border", "rounded"),
			enable_git_status = true,
			enable_diagnostics = true,
			enable_modified_markers = true,
			enable_opened_markers = true,
			enable_cursor_hijack = true,
			enable_refresh_on_write = true,
			sort_case_insensitive = true,
			use_popups_for_input = true,
			resize_timer_interval = 200,
			log_level = "info",
			log_to_file = false,
			open_files_do_not_replace_types = NO_REPLACE_TYPES,

			-- ── Source selector (top tab bar) ────────────────────────
			source_selector = {
				winbar = true,
				statusline = false,
				content_layout = "center",
				show_scrolled_off_parent_node = true,
				tabs_layout = "equal",
				show_separator_on_edge = true,
				separator = {
					left = icons.powerline.Round_left,
					right = icons.powerline.Round_right,
				},
				sources = {
					{ source = "filesystem", display_name = " " .. icons.ui.Folder .. " Files " },
					{ source = "buffers", display_name = " " .. icons.ui.Tab .. " Buffers " },
					{ source = "git_status", display_name = " " .. icons.git.Git .. " Git " },
					{ source = "document_symbols", display_name = " " .. icons.ui.Code .. " Symbols " },
				},
			},

			-- ── Event handlers ───────────────────────────────────────
			event_handlers = {
				{
					event = "file_open_requested",
					handler = function()
						require("neo-tree.command").execute({ action = "close" })
					end,
				},
				{
					event = "terminal_opened",
					handler = function()
						vim.schedule(function()
							refresh("git_status")
						end)
					end,
				},
				{
					event = "neo_tree_window_after_open",
					handler = function(args)
						if args.position == "left" or args.position == "right" then vim.cmd("wincmd =") end
					end,
				},
				{
					event = "neo_tree_window_after_close",
					handler = function(args)
						if args.position == "left" or args.position == "right" then vim.cmd("wincmd =") end
					end,
				},
				{
					event = "neo_tree_buffer_enter",
					handler = function()
						vim.schedule(function()
							refresh()
						end)
					end,
				},
			},

			-- ── Default component configs ────────────────────────────
			default_component_configs = {
				container = {
					enable_character_fade = true,
					width = "100%",
				},
				indent = {
					indent_size = 2,
					padding = 1,
					with_markers = true,
					with_expanders = true,
					indent_marker = icons.tree.Indent,
					last_indent_marker = icons.tree.LastIndent,
					highlight = "NeoTreeIndentMarker",
					expander_collapsed = icons.arrows.ArrowClosed,
					expander_expanded = icons.arrows.ArrowOpen,
					expander_highlight = "NeoTreeExpander",
				},
				icon = {
					folder_closed = icons.ui.FolderClosed,
					folder_open = icons.ui.FolderOpen,
					folder_empty = icons.ui.FolderEmpty,
					folder_empty_open = icons.ui.EmptyFolderOpen,
					default = icons.ui.File,
					highlight = "NeoTreeFileIcon",
				},
				symlink_target = { enabled = true },
				name = {
					trailing_slash = true,
					use_git_status_colors = true,
					highlight = "NeoTreeFileName",
					highlight_opened_files = "all",
				},
				modified = {
					symbol = icons.ui.Pencil .. " ",
					highlight = "NeoTreeModified",
				},
				diagnostics = {
					symbols = {
						error = icons.diagnostics.Error .. " ",
						warn = icons.diagnostics.Warn .. " ",
						hint = icons.diagnostics.Hint .. " ",
						info = icons.diagnostics.Info .. " ",
					},
					highlights = {
						error = "DiagnosticSignError",
						warn = "DiagnosticSignWarn",
						hint = "DiagnosticSignHint",
						info = "DiagnosticSignInfo",
					},
				},
				git_status = {
					symbols = {
						added = icons.git.Added,
						modified = icons.git.Modified,
						deleted = icons.git.Removed,
						renamed = icons.git.Renamed,
						untracked = icons.git.Untracked,
						ignored = icons.git.Ignored,
						unstaged = icons.git.Unstaged,
						staged = icons.git.Staged,
						conflict = icons.git.Conflict,
					},
					align = "right",
				},
				file_size = { enabled = true, required_width = 50 },
				last_modified = { enabled = true, required_width = 70 },
				type = { enabled = true, required_width = 90 },
				created = { enabled = false, required_width = 110 },
			},

			-- FILESYSTEM SOURCE
			filesystem = {
				bind_to_cwd = true,
				cwd_target = { sidebar = "tab", current = "window" },
				follow_current_file = { enabled = true, leave_dirs_open = true },
				use_libuv_file_watcher = true,
				hijack_netrw_behavior = "open_default",
				scan_mode = "shallow",
				group_empty_dirs = true,
				async_directory_scan = "auto",

				filtered_items = {
					visible = false,
					show_hidden_count = true,
					hide_dotfiles = false,
					hide_gitignored = true,
					hide_hidden = true,
					hide_by_name = {
						".git",
						".DS_Store",
						"thumbs.db",
						"node_modules",
						"__pycache__",
						".cache",
						".vscode",
						".idea",
						".mypy_cache",
						".pytest_cache",
						".ruff_cache",
						".tox",
						"dist",
						"build",
						".next",
						".nuxt",
						".svelte-kit",
						"target",
						"vendor",
					},
					hide_by_pattern = {
						"*.pyc",
						"*.pyo",
						"*.o",
						"*.obj",
						"*.class",
						"*.swp",
						"*.swo",
						"*.egg-info",
					},
					always_show = {
						".gitignore",
						".gitattributes",
						".env",
						".env.local",
						".editorconfig",
						".prettierrc",
						".eslintrc",
						".dockerignore",
						".luacheckrc",
						".stylua.toml",
						".selene.toml",
						"Makefile",
						"Dockerfile",
						"Justfile",
					},
					always_show_by_pattern = { ".env*" },
					never_show = {
						".DS_Store",
						"thumbs.db",
						"desktop.ini",
						".Spotlight-V100",
						".Trashes",
					},
					never_show_by_pattern = { "*.swp", "*~", "*.bak" },
				},

				find_command = "fd",
				find_args = {
					fd = {
						"--exclude",
						".git",
						"--exclude",
						"node_modules",
						"--exclude",
						"__pycache__",
						"--exclude",
						".mypy_cache",
						"--exclude",
						"target",
					},
				},

				commands = {
					--- Create file or folder with parent directory auto-creation.
					--- Paths ending with `/` create directories.
					---@param state table Neo-tree state object
					smart_create = function(state)
						local node = state.tree:get_node()
						local dir = get_node_dir(node)

						vim.ui.input({ prompt = "Create (end with / for folder): ", default = dir .. "/" }, function(input)
							if not input or input == "" then return end
							if input:match("/$") then
								vim.fn.mkdir(input, "p")
							else
								local parent = vim.fn.fnamemodify(input, ":h")
								if vim.fn.isdirectory(parent) == 0 then vim.fn.mkdir(parent, "p") end
								vim.fn.writefile({}, input)
							end
							refresh("filesystem")
						end)
					end,
				},

				window = {
					mappings = {
						["H"] = "toggle_hidden",
						["<bs>"] = "navigate_up",
						["."] = "set_root",
						["/"] = "fuzzy_finder",
						["#"] = "fuzzy_sorter",
						["f"] = "filter_on_submit",
						["<C-x>"] = "clear_filter",
						["[g"] = "prev_git_modified",
						["]g"] = "next_git_modified",
					},
				},
			},

			-- BUFFERS SOURCE
			buffers = {
				follow_current_file = { enabled = true, leave_dirs_open = true },
				group_empty_dirs = true,
				show_unloaded = true,
				terminals_first = false,
				window = {
					mappings = {
						["bd"] = "buffer_delete",
						["<bs>"] = "navigate_up",
						["."] = "set_root",
					},
				},
			},

			-- GIT STATUS SOURCE
			git_status = {
				window = {
					position = "left",
					mappings = {
						["A"] = "git_add_all",
						["gu"] = "git_unstage_file",
						["ga"] = "git_add_file",
						["gr"] = "git_revert_file",
						["gc"] = "git_commit",
						["gp"] = "git_push",
						["gg"] = "git_commit_and_push",
					},
				},
			},

			-- DOCUMENT SYMBOLS SOURCE
			document_symbols = {
				follow_cursor = true,
				client_filters = "first",
				renderers = {
					root = {
						{ "indent" },
						{ "icon", default = icons.ui.Code },
						{ "name", zindex = 10 },
					},
					symbol = {
						{ "indent", with_expanders = true },
						{ "kind_icon", default = icons.ui.Dot },
						{
							"container",
							content = {
								{ "name", zindex = 10 },
								{ "kind_name", zindex = 20, align = "right" },
							},
						},
					},
				},
				window = {
					mappings = {
						["<cr>"] = "jump_to_symbol",
						["o"] = "jump_to_symbol",
						["A"] = "noop",
						["d"] = "noop",
						["y"] = "noop",
						["x"] = "noop",
						["p"] = "noop",
						["c"] = "noop",
						["m"] = "noop",
						["a"] = "noop",
					},
				},
				-- stylua: ignore
				kinds = {
					File          = { icon = icons.kinds.File,          hl = "Tag" },
					Module        = { icon = icons.kinds.Module,        hl = "Exception" },
					Namespace     = { icon = icons.kinds.Namespace,     hl = "Include" },
					Package       = { icon = icons.kinds.Package,       hl = "Label" },
					Class         = { icon = icons.kinds.Class,         hl = "Type" },
					Method        = { icon = icons.kinds.Method,        hl = "Function" },
					Property      = { icon = icons.kinds.Property,      hl = "@property" },
					Field         = { icon = icons.kinds.Field,         hl = "@field" },
					Constructor   = { icon = icons.kinds.Constructor,   hl = "@constructor" },
					Enum          = { icon = icons.kinds.Enum,          hl = "Type" },
					Interface     = { icon = icons.kinds.Interface,     hl = "Type" },
					Function      = { icon = icons.kinds.Function,      hl = "Function" },
					Variable      = { icon = icons.kinds.Variable,      hl = "@variable" },
					Constant      = { icon = icons.kinds.Constant,      hl = "Constant" },
					String        = { icon = icons.kinds.String,        hl = "String" },
					Number        = { icon = icons.kinds.Number,        hl = "Number" },
					Boolean       = { icon = icons.kinds.Boolean,       hl = "Boolean" },
					Array         = { icon = icons.kinds.Array,         hl = "Type" },
					Object        = { icon = icons.kinds.Object,        hl = "Type" },
					Key           = { icon = icons.kinds.Key,           hl = "@field" },
					Null          = { icon = icons.kinds.Null,          hl = "Constant" },
					EnumMember    = { icon = icons.kinds.EnumMember,    hl = "Constant" },
					Struct        = { icon = icons.kinds.Struct,        hl = "Type" },
					Event         = { icon = icons.kinds.Event,         hl = "Type" },
					Operator      = { icon = icons.kinds.Operator,      hl = "Operator" },
					TypeParameter = { icon = icons.kinds.TypeParameter, hl = "Type" },
				},
			},

			-- WINDOW CONFIGURATION
			window = {
				position = "left",
				width = 38,
				auto_expand_width = false,
				mapping_options = { noremap = true, nowait = true },

				mappings = {
					-- ── Navigation ───────────────────────────────────
					["<space>"] = "none",
					["<cr>"] = "open",
					["o"] = "open",
					["<2-LeftMouse>"] = "open",
					["l"] = "open",
					["h"] = "close_node",
					["<esc>"] = "cancel",

					-- ── Open modes ───────────────────────────────────
					["s"] = "open_split",
					["v"] = "open_vsplit",
					["t"] = "open_tabnew",
					["w"] = "open_with_window_picker",

					-- ── Preview ──────────────────────────────────────
					["P"] = { "toggle_preview", config = { use_float = true, use_image_nvim = true } },
					["<tab>"] = function(state)
						local node = state.tree:get_node()
						if require("neo-tree.utils").is_expandable(node) then
							state.commands["toggle_node"](state)
						else
							state.commands["toggle_preview"](state)
							vim.cmd("Neotree reveal")
						end
					end,

					-- ── Window focus ─────────────────────────────────
					["<C-h>"] = function()
						vim.cmd("wincmd h")
					end,
					["<C-l>"] = function()
						vim.cmd("wincmd l")
					end,

					-- ── Tree manipulation ────────────────────────────
					["a"] = { "add", config = { show_path = "relative" } },
					["A"] = { "add_directory", config = { show_path = "relative" } },
					["d"] = "delete",
					["r"] = "rename",
					["c"] = { "copy", config = { show_path = "relative" } },
					["m"] = { "move", config = { show_path = "relative" } },
					["x"] = "cut_to_clipboard",
					["p"] = "paste_from_clipboard",

					-- ── Trash (safer delete) ─────────────────────────
					["T"] = trash_delete,

					-- ── Copy path variants ───────────────────────────
					["Y"] = function(state)
						copy_path(state, "absolute")
					end,
					["y"] = function(state)
						copy_path(state, "relative")
					end,
					["yn"] = function(state)
						copy_path(state, "filename")
					end,
					["ys"] = function(state)
						copy_path(state, "stem")
					end,
					["yd"] = function(state)
						copy_path(state, "directory")
					end,
					["yc"] = copy_file_content,

					-- ── System integration ───────────────────────────
					["O"] = system_open,
					["D"] = diff_file,

					-- ── File info & permissions ──────────────────────
					["I"] = file_info_popup,
					["X"] = toggle_executable,

					-- ── Terminal ──────────────────────────────────────
					["<C-t>"] = open_terminal_here,

					-- ── Telescope integration ────────────────────────
					["gf"] = telescope_find_in_dir,
					["gg"] = telescope_grep_in_dir,

					-- ── Git log ──────────────────────────────────────
					["gl"] = git_log_file,

					-- ── Source navigation ────────────────────────────
					["[d"] = "prev_source",
					["]d"] = "next_source",

					-- ── Sort operations ──────────────────────────────
					["oc"] = { "order_by_created", nowait = true },
					["od"] = { "order_by_diagnostics", nowait = true },
					["og"] = { "order_by_git_status", nowait = true },
					["om"] = { "order_by_modified", nowait = true },
					["on"] = { "order_by_name", nowait = true },
					["os"] = { "order_by_size", nowait = true },
					["ot"] = { "order_by_type", nowait = true },

					-- ── Expand / collapse ────────────────────────────
					["z"] = "close_all_nodes",
					["Z"] = "expand_all_nodes",

					-- ── Information ──────────────────────────────────
					["i"] = "show_file_details",
					["?"] = "show_help",

					-- ── Refresh ──────────────────────────────────────
					["R"] = "refresh",
				},
			},

			-- ── Renderers ────────────────────────────────────────────
			renderers = {
				directory = {
					{ "indent" },
					{ "icon" },
					{ "current_filter" },
					{
						"container",
						content = {
							{ "name", zindex = 10 },
							{ "clipboard", zindex = 10 },
							{ "diagnostics", errors_only = true, zindex = 20, align = "right", hide_when_expanded = true },
							{ "git_status", zindex = 10, align = "right", hide_when_expanded = true },
						},
					},
				},
				file = {
					{ "indent" },
					{ "icon" },
					{
						"container",
						content = {
							{ "name", zindex = 10 },
							{ "clipboard", zindex = 10 },
							{ "bufnr", zindex = 10 },
							{ "modified", zindex = 20, align = "right" },
							{ "diagnostics", zindex = 20, align = "right" },
							{ "git_status", zindex = 10, align = "right" },
							{ "file_size", zindex = 5, align = "right" },
							{ "last_modified", zindex = 5, align = "right" },
						},
					},
				},
			},

			-- ── Nesting rules ────────────────────────────────────────
			-- stylua: ignore
			nesting_rules = {
				-- JavaScript / TypeScript
				["js"]  = { "js.map", "d.ts" },
				["ts"]  = { "ts.map", "d.ts" },
				["tsx"] = { "tsx.map" },
				["jsx"] = { "jsx.map" },

				-- Styles
				["css"]  = { "css.map", "min.css" },
				["scss"] = { "scss.map", "min.css" },

				-- Package managers
				["package.json"]  = { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", ".npmrc", ".yarnrc", ".yarnrc.yml" },
				["composer.json"] = { "composer.lock" },
				["Gemfile"]       = { "Gemfile.lock" },
				["mix.exs"]       = { "mix.lock" },
				["Pipfile"]       = { "Pipfile.lock" },

				-- Language build files
				["go.mod"]            = { "go.sum" },
				["Cargo.toml"]        = { "Cargo.lock" },
				["pyproject.toml"]    = { "poetry.lock", "uv.lock", "pdm.lock" },
				["flake.nix"]         = { "flake.lock" },
				["build.gradle"]      = { "gradle.lockfile" },
				["build.gradle.kts"]  = { "gradle.lockfile" },

				-- Config file groups
				["tsconfig.json"] = { "tsconfig.*.json" },
				[".eslintrc"]     = { ".eslintrc.js", ".eslintrc.cjs", ".eslintrc.json", ".eslintrc.yaml", ".eslintignore" },
				[".prettierrc"]   = { ".prettierrc.js", ".prettierrc.cjs", ".prettierrc.json", ".prettierrc.yaml", ".prettierignore" },
				["tailwind.config"] = { "tailwind.config.js", "tailwind.config.ts", "tailwind.config.cjs", "postcss.config.js", "postcss.config.cjs" },

				-- Framework configs
				["vite.config"]    = { "vite.config.ts", "vite.config.js", "vite.config.mjs" },
				["next.config"]    = { "next.config.js", "next.config.mjs", "next.config.ts" },
				["nuxt.config"]    = { "nuxt.config.ts", "nuxt.config.js" },
				["svelte.config"]  = { "svelte.config.js", "svelte.config.ts" },
				["webpack.config"] = { "webpack.config.js", "webpack.config.ts" },
				["jest.config"]    = { "jest.config.js", "jest.config.ts", "jest.setup.ts", "jest.setup.js" },
				["vitest.config"]  = { "vitest.config.ts", "vitest.config.js" },

				-- Docker
				["docker-compose.yml"] = { "docker-compose.*.yml", "docker-compose.*.yaml" },
				["Dockerfile"]         = { "Dockerfile.*", ".dockerignore" },

				-- Documentation
				["README.md"] = { "CHANGELOG.md", "CONTRIBUTING.md", "LICENSE", "LICENSE.md", "CODE_OF_CONDUCT.md" },

				-- Git
				[".gitignore"] = { ".gitattributes", ".gitmodules" },
			},
		},

		-- POST-CONFIGURATION
		config = function(_, opts)
			-- ── Diagnostic signs ─────────────────────────────────────
			for severity, icon in pairs(icons.diagnostics) do
				local name = "DiagnosticSign" .. severity
				vim.fn.sign_define(name, { text = icon, texthl = name, numhl = "" })
			end

			-- ── Apply highlights (initial + on colorscheme change) ───
			apply_highlights()

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = augroup("NeoTreeHL"),
				desc = "Re-apply Neo-tree custom highlights after colorscheme change",
				callback = apply_highlights,
			})

			-- ── Setup ────────────────────────────────────────────────
			require("neo-tree").setup(opts)

			-- ── Auto-refresh on focus ────────────────────────────────
			vim.api.nvim_create_autocmd("FocusGained", {
				group = augroup("NeoTreeRefresh"),
				desc = "Auto-refresh Neo-tree on window focus",
				callback = function()
					if package.loaded["neo-tree"] then refresh() end
				end,
			})

			-- ── Auto-refresh on git operations ───────────────────────
			vim.api.nvim_create_autocmd("TermClose", {
				group = augroup("NeoTreeGitRefresh"),
				desc = "Refresh Neo-tree git status after terminal closes",
				callback = function()
					if package.loaded["neo-tree"] then vim.schedule(function()
						refresh("git_status")
					end) end
				end,
			})
		end,
	},
}
