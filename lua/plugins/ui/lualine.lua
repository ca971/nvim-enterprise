---@file lua/plugins/ui/lualine.lua
---@description Lualine — Enterprise statusline with contextual language runtime display
---@module "plugins.ui.lualine"
---@author ca971
---@license MIT
---@version 1.0.1
---@since 2026-01
---
---@see core.settings              Plugin guard, AI provider, global_statusline preference
---@see core.platform              OS detection, SSH/Docker/WSL/Tmux/GUI flags, runtime registry
---@see core.icons                 Unified icon registry (powerline, git, diagnostics, ui, misc, app)
---@see config.colorscheme_manager Theme changes affect lualine via `theme = "auto"`
---@see plugins.ui.bufferline      Tabline counterpart (top bar)
---@see plugins.editor.gitsigns    Git diff source for branch/diff components
---@see plugins.lsp                LSP client names displayed in section X
---@see plugins.ui.noice           Noice command/mode display in section C
---@see plugins.editor.navic       Winbar breadcrumb navigation
---
-- GUARD

local settings_ok, settings = pcall(require("core.settings"))
if settings_ok and not settings:is_plugin_enabled("lualine") then return {} end

local shared = require("plugins.ui.lualine.shared")
local components = require("plugins.ui.lualine.components")
local H = vim.tbl_extend("force", {}, shared, components)

local C = H.C
local PAD_L = H.PAD_L
local PAD_STD = H.PAD_STD
local PROSE_FILETYPES = H.PROSE_FILETYPES
local SEP_NONE = H.SEP_NONE
local SEP_ROUND = H.SEP_ROUND
local SEP_THIN = H.SEP_THIN
local ai_component = H.ai_component
local apply_datetime_hl = H.apply_datetime_hl
local augroup = H.augroup
local branch_or_cwd = H.branch_or_cwd
local bufnr_component = H.bufnr_component
local build_env_string = H.build_env_string
local comp = H.comp
local dap_component = H.dap_component
local datetime_component = H.datetime_component
local dg = H.dg
local filesize_component = H.filesize_component
local get_os_icon = H.get_os_icon
local gi = H.gi
local ic = H.ic
local indent_component = H.indent_component
local lang_runtime = H.lang_runtime
local lazy_updates = H.lazy_updates
local lsp_component = H.lsp_component
local macro_component = H.macro_component
local noice_command = H.noice_command
local noice_mode = H.noice_mode
local safe_cond = H.safe_cond
local search_component = H.search_component
local sep = H.sep
local session_component = H.session_component
local setting = H.setting
local ui = H.ui
local user_component = H.user_component
local venv_component = H.venv_component
local wordcount_component = H.wordcount_component

---@class LualineConditions
---@field has_lsp fun(): boolean          At least one LSP client attached to current buffer
---@field is_recording fun(): boolean     Macro recording is active
---@field is_searching fun(): boolean     Highlight search is active with matches
---@field is_debugging fun(): boolean     DAP debug session is running
---@field has_noice_cmd fun(): boolean    Noice has a command string to display
---@field has_noice_mode fun(): boolean   Noice has a mode indicator to display
---@field has_lazy fun(): boolean         Lazy.nvim has pending plugin updates
---@field has_env fun(): boolean          Environment string is non-empty
---@field has_session fun(): boolean      Session manager has an active session
---@field has_ai fun(): boolean           At least one AI assistant is active
---@field has_venv fun(): boolean         Python virtual environment is active
---@field has_lang_runtime fun(): boolean Current filetype has a detected runtime version
---@field is_prose fun(): boolean         Current filetype is a prose/markup format
---@field non_utf8 fun(): boolean         File encoding is not UTF-8
---@field non_unix fun(): boolean         File format is not Unix (LF)
local cond = {
	--- Check if any non-ignored LSP clients are attached to the current buffer.
	---@return boolean
	has_lsp = function()
		return #vim.lsp.get_clients({ bufnr = 0 }) > 0
	end,

	--- Check if a macro is currently being recorded.
	---@return boolean
	is_recording = function()
		return vim.fn.reg_recording() ~= ""
	end,

	--- Check if highlight search is active.
	---@return boolean
	is_searching = function()
		return vim.v.hlsearch == 1
	end,

	--- Check if a DAP debug session is active.
	---@return boolean
	is_debugging = function()
		local ok, d = pcall(require, "dap")
		return ok and d.session() ~= nil
	end,

	--- Check if noice.nvim has a command to display.
	---@return boolean
	has_noice_cmd = function()
		local ok, n = pcall(require, "noice")
		return ok and n.api.status.command.has()
	end,

	--- Check if noice.nvim has a mode indicator to display.
	---@return boolean
	has_noice_mode = function()
		local ok, n = pcall(require, "noice")
		return ok and n.api.status.mode.has()
	end,

	--- Check if lazy.nvim has pending plugin updates.
	---@return boolean
	has_lazy = function()
		local ok, l = pcall(require, "lazy.status")
		return ok and l.has_updates()
	end,

	--- Check if the cached environment string is non-empty.
	---@return boolean
	has_env = function()
		return build_env_string() ~= ""
	end,

	--- Check if a session manager has an active session.
	---@return boolean
	has_session = function()
		return session_component() ~= ""
	end,

	--- Check if at least one AI assistant is active.
	---@return boolean
	has_ai = function()
		return ai_component() ~= ""
	end,

	--- Check if a Python virtual environment is active.
	---@return boolean
	has_venv = function()
		return venv_component() ~= ""
	end,

	--- Check if the current filetype has a detected language runtime.
	---@return boolean
	has_lang_runtime = function()
		return lang_runtime() ~= ""
	end,

	--- Check if the current filetype is a prose/markup format.
	---@return boolean
	is_prose = function()
		return PROSE_FILETYPES[vim.bo.filetype] or false
	end,

	--- Check if the file encoding is NOT UTF-8 (encoding anomaly).
	---@return boolean
	non_utf8 = function()
		return vim.bo.fileencoding ~= "utf-8" and vim.bo.fileencoding ~= ""
	end,

	--- Check if the file format is NOT Unix/LF (format anomaly).
	---@return boolean
	non_unix = function()
		return vim.bo.fileformat ~= "unix"
	end,
}

-- COLORS
--
-- Static Catppuccin Mocha hex colors for component highlighting.
-- Theme-independent: they provide consistent color coding
-- regardless of the active colorscheme. Lualine handles section
-- backgrounds via `theme = "auto"`.

---@class LualineColors
---@field env table      Environment string: pink `#f5c2e7`
---@field session table  Session name: flamingo `#f2cdcd`
---@field venv table     Virtual environment: green `#a6e3a1`
---@field runtime table  Language runtime version: sapphire `#74c7ec`
---@field ai table       AI assistant status: cyan `#7dcfff`
---@field lsp table      LSP client names: blue `#89b4fa`
---@field lazy table     Lazy.nvim updates: yellow `#f9e2af`
---@field user table     User namespace: purple `#bb9af7`
---@field dap table      DAP debug status: red `#f38ba8`
---@field macro table    Macro recording: red `#f38ba8`
---@field search table   Search count: peach `#fab387`
---@field indent table   Indent style: overlay `#9399b2`
---@field words table    Word count: mauve `#cba6f7`
---@field fsize table    File size: overlay `#9399b2`
---@field bufnr table    Buffer number: surface `#6c7086`
---@field noice table    Noice command/mode: text `#cdd6f4`

-- PLUGIN SPEC
--
-- Loaded on VeryLazy. On dashboard launches (argc == 0), the
-- statusline is hidden (laststatus = 0) until a real file opens.
-- On file launches, a minimal " " statusline prevents flicker.

return {
	"nvim-lualine/lualine.nvim",
	event = "VeryLazy",
	dependencies = { "nvim-mini/mini.icons" },

	--- Pre-initialization: set statusline placeholder before lualine loads.
	---
	--- • With files (`argc > 0`): show minimal `" "` to prevent flicker
	--- • Without files (dashboard): hide statusline entirely (`laststatus = 0`)
	---
	---@return nil
	init = function()
		vim.g.lualine_laststatus = vim.o.laststatus
		if vim.fn.argc(-1) > 0 then
			vim.o.statusline = " "
		else
			vim.o.laststatus = 0
		end
	end,

	--- Build the complete lualine options table.
	---
	--- Uses a function (not a static table) because several components need
	--- runtime evaluation: navic availability check, icon resolution, and
	--- conditional winbar setup.
	---
	---@return table opts Lualine configuration table passed to `lualine.setup()`
	opts = function()
		-- ── Winbar (navic breadcrumbs) ────────────────────────
		---@type table
		local winbar = {}
		if pcall(require, "nvim-navic") then
			winbar = {
				lualine_c = {
					comp(function()
						return require("nvim-navic").get_location()
					end, {
						color = C.noice,
						cond = function()
							local ok, navic = pcall(require, "nvim-navic")
							return ok and navic.is_available()
						end,
					}),
				},
			}
		end

		-- ── Pre-resolved icon strings ─────────────────────────
		---@type string
		local git_added = ic(gi, "Added", "+") .. " "
		---@type string
		local git_modified = ic(gi, "Modified", "~") .. " "
		---@type string
		local git_removed = ic(gi, "Removed", "-") .. " "
		---@type string
		local diag_error = ic(dg, "Error", "E") .. " "
		---@type string
		local diag_warn = ic(dg, "Warn", "W") .. " "
		---@type string
		local diag_info = ic(dg, "Info", "I") .. " "
		---@type string
		local diag_hint = ic(dg, "Hint", "H") .. " "
		---@type string
		local sym_modified = " " .. ic(ui, "Pencil", "●")
		---@type string
		local sym_readonly = " " .. ic(ui, "Lock", "RO")
		---@type string
		local sym_newfile = " " .. ic(ui, "NewFile", "N")

		return {
			options = {
				theme = "auto",
				globalstatus = setting("ui.global_statusline", true),
				disabled_filetypes = {
					statusline = { "dashboard", "alpha", "ministarter", "snacks_dashboard" },
					winbar = {
						"dashboard",
						"alpha",
						"ministarter",
						"snacks_dashboard",
						"neo-tree",
						"toggleterm",
						"Trouble",
						"help",
						"qf",
					},
				},
				section_separators = { left = sep.round_r, right = sep.round_l },
				component_separators = { left = sep.round_thin_r, right = sep.round_thin_l },
				refresh = { statusline = 1000, tabline = 1000, winbar = 1000 },
			},

			-- ACTIVE SECTIONS

			sections = {

				-- ── A: MODE — Round bubble, bold, OS icon ─────
				lualine_a = {
					{ "mode", icon = get_os_icon() },
				},

				-- ── B: GIT — Always visible (branch or CWD) ──
				lualine_b = {
					comp(branch_or_cwd, { sep = SEP_ROUND }),
					{
						"diff",
						symbols = { added = git_added, modified = git_modified, removed = git_removed },
						--- Provide git diff stats from gitsigns buffer variable.
						---@return { added: number|nil, modified: number|nil, removed: number|nil }|nil
						source = function()
							---@diagnostic disable-next-line: undefined-field
							local gs = vim.b.gitsigns_status_dict
							if gs then return { added = gs.added, modified = gs.changed, removed = gs.removed } end
						end,
					},
				},

				-- ── C: FILE — Diagnostics + type + name + size + noice ──
				lualine_c = {
					{
						"diagnostics",
						sources = { "nvim_diagnostic" },
						sections = { "error", "warn", "info", "hint" },
						symbols = {
							error = diag_error,
							warn = diag_warn,
							info = diag_info,
							hint = diag_hint,
						},
						colored = true,
						update_in_insert = false,
						always_visible = false,
						separator = SEP_NONE,
						padding = PAD_STD,
					},
					{ "filetype", icon_only = true, separator = SEP_NONE, padding = PAD_L },
					{
						"filename",
						path = 1,
						symbols = {
							modified = sym_modified,
							readonly = sym_readonly,
							unnamed = " [No Name]",
							newfile = sym_newfile,
						},
						separator = SEP_NONE,
						padding = PAD_STD,
					},
					comp(filesize_component, { color = C.fsize }),
					comp(noice_command, { color = C.noice, cond = cond.has_noice_cmd }),
					comp(noice_mode, { color = C.noice, cond = cond.has_noice_mode }),
				},

				-- ── X: STATUS CENTER ──────────────────────────
				-- Order: ephemeral → context → language → AI → tools → ANCHOR
				-- Rule: user_component ALWAYS LAST → clean X→Y separator
				lualine_x = {
					-- Ephemeral (high-visibility, conditional)
					comp(dap_component, { color = C.dap, cond = cond.is_debugging, sep = SEP_THIN }),
					comp(macro_component, { color = C.macro, cond = cond.is_recording, sep = SEP_THIN }),
					comp(search_component, { color = C.search, cond = cond.is_searching, sep = SEP_THIN }),
					-- Context
					comp(session_component, { color = C.session, cond = cond.has_session }),
					comp(build_env_string, { color = C.env, cond = cond.has_env, sep = SEP_THIN }),
					-- Language (venv name + contextual runtime version)
					comp(venv_component, { color = C.venv, cond = cond.has_venv }),
					comp(lang_runtime, { color = C.runtime, cond = cond.has_lang_runtime, sep = SEP_THIN }),
					-- AI
					comp(ai_component, { color = C.ai, cond = cond.has_ai }),
					-- Tools (conditional)
					comp(lsp_component, { color = C.lsp, cond = cond.has_lsp }),
					comp(lazy_updates, { color = C.lazy, cond = cond.has_lazy }),
					-- ANCHOR — always visible, always last, no custom separator
					comp(user_component, { color = C.user }),
				},

				-- ── Y: META — indent, encoding, words, bufnr, progress, location ──
				lualine_y = {
					comp(indent_component, { color = C.indent, pad = PAD_L }),
					{
						"encoding",
						fmt = function(s)
							return (s and s ~= "") and s:upper() or ""
						end,
						cond = safe_cond(cond.non_utf8),
						separator = SEP_NONE,
						padding = PAD_L,
					},
					{ "fileformat", cond = safe_cond(cond.non_unix), separator = SEP_NONE, padding = PAD_L },
					comp(wordcount_component, { color = C.words, cond = cond.is_prose, pad = PAD_L }),
					comp(bufnr_component, { color = C.bufnr, pad = PAD_STD }),
					{ "progress", separator = SEP_NONE, padding = PAD_L },
					{ "location", padding = PAD_STD },
				},

				-- ── Z: DATETIME — accent badge (bg via highlight overrides) ──
				lualine_z = {
					comp(datetime_component, { pad = PAD_STD }),
				},
			},

			-- INACTIVE SECTIONS

			inactive_sections = {
				lualine_a = {},
				lualine_b = {},
				lualine_c = { { "filename", path = 1, symbols = { modified = " ●", readonly = " " } } },
				lualine_x = { "location" },
				lualine_y = {},
				lualine_z = {},
			},

			-- WINBAR & EXTENSIONS

			winbar = winbar,
			inactive_winbar = {},

			extensions = {
				"neo-tree",
				"lazy",
				"toggleterm",
				"trouble",
				"quickfix",
				"man",
				"mason",
				"nvim-dap-ui",
				"fugitive",
				"oil",
				"overseer",
			},
		}
	end,

	--- Post-setup: apply datetime highlights and register colorscheme autocmd.
	---
	--- 1. Override section Z highlights with colorscheme-derived accent
	--- 2. Initialize lualine with the options table
	--- 3. Register `ColorScheme` autocmd for automatic accent refresh
	---
	---@param _ table Plugin spec (unused)
	---@param opts table Lualine options table from `opts()`
	---@return nil
	config = function(_, opts)
		apply_datetime_hl()
		require("lualine").setup(opts)

		vim.api.nvim_create_autocmd("ColorScheme", {
			group = augroup("LualineDatetime"),
			callback = function()
				vim.schedule(function()
					apply_datetime_hl()
					pcall(function()
						require("lualine").refresh()
					end)
				end)
			end,
			desc = "Update lualine Z accent on colorscheme change",
		})
	end,
}
