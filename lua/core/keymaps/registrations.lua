---@file lua/core/keymaps/registrations.lua
---@description General and plugin keymap registration functions for core.keymaps.
---@module "core.keymaps.registrations"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local icons = require("core.icons")

return function(M)
	-- GENERAL KEYMAPS
	--
	-- All non-plugin keymaps: better defaults, cursor movement, search,
	-- empty lines, undo breakpoints, indentation, yank/paste, move lines,
	-- window navigation/resize/management, buffer switching, tab mgmt,
	-- diagnostic navigation, quickfix/location list, and clipboard.
	--
	-- All registered through M.map() with source "general" for
	-- conflict detection.

	--- Register all general-purpose (non-plugin) keymaps.
	---
	--- All keymaps are registered through `M.map()` with source `"general"`
	--- to participate in conflict detection.
	---@private
	function M._register_general()
		local map = M.map

		-- ── Better defaults ──────────────────────────────────────────────
		map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" }, "general")
		map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = icons.ui.Lock .. " Save file" }, "general")
		map("n", "<leader>qq", "<cmd>qa<cr>", { desc = icons.ui.SignOut .. " Quit all" }, "general")
		map("n", "<leader>fn", "<cmd>enew<cr>", { desc = icons.ui.NewFile .. " New file" }, "general")

		-- ── Better up/down (respects wrapped lines) ──────────────────────
		map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true }, "general")
		map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true }, "general")
		map({ "n", "x" }, "<Down>", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true }, "general")
		map({ "n", "x" }, "<Up>", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true }, "general")

		-- ── Better search (center + unfold) ──────────────────────────────
		map("n", "n", "'Nn'[v:searchforward].'zv'", { desc = "Next search result", expr = true }, "general")
		map("n", "N", "'nN'[v:searchforward].'zv'", { desc = "Prev search result", expr = true }, "general")
		map({ "x", "o" }, "n", "'Nn'[v:searchforward]", { desc = "Next search result", expr = true }, "general")
		map({ "x", "o" }, "N", "'nN'[v:searchforward]", { desc = "Prev search result", expr = true }, "general")

		-- ── Add empty lines ──────────────────────────────────────────────
		map("n", "]<Space>", function()
			local count = vim.v.count1
			local lines = {} ---@type string[]
			for _ = 1, count do
				lines[#lines + 1] = ""
			end
			vim.api.nvim_put(lines, "l", true, false)
		end, { desc = "Add empty line below" }, "general")

		map("n", "[<Space>", function()
			local count = vim.v.count1
			local lines = {} ---@type string[]
			for _ = 1, count do
				lines[#lines + 1] = ""
			end
			local row = vim.api.nvim_win_get_cursor(0)[1]
			vim.api.nvim_buf_set_lines(0, row - 1, row - 1, false, lines)
		end, { desc = "Add empty line above" }, "general")

		-- ── Undo breakpoints in insert mode ──────────────────────────────
		map("i", ",", ",<C-g>u", { desc = "Undo breakpoint", silent = false }, "general")
		map("i", ".", ".<C-g>u", { desc = "Undo breakpoint", silent = false }, "general")
		map("i", ";", ";<C-g>u", { desc = "Undo breakpoint", silent = false }, "general")

		-- ── Leave insert mode ────────────────────────────────────────────
		map("i", "jj", "<Esc>", { silent = true, desc = "Leave Insert Mode" }, "general")

	-- ── Toggle line numbers ──────────────────────────────────────────
	--stylua: ignore start
	map( "n", "<leader>N", "<cmd>exec &nu==&rnu? 'se nu!' : 'se rnu!'<CR>", { noremap = true, silent = true, desc = "Toggle Line Numbers" }, "general")
		--stylua: ignore end

		-- ── Better indenting (stay in visual mode) ───────────────────────
		-- map("v", "<", "<gv", { desc = "Indent left" }, "general")
		-- map("v", ">", ">gv", { desc = "Indent right" }, "general")

		-- ── Don't yank on x/X ───────────────────────────────────────────
		map("n", "x", '"_x', { desc = "Delete char (no yank)" }, "general")
		map("n", "X", '"_X', { desc = "Delete char back (no yank)" }, "general")

		-- ── Select all ───────────────────────────────────────────────────
		map("n", "<leader>A", "gg<S-v>G", { desc = "Select all" }, "general")

		-- ── Paste without yanking in visual mode ─────────────────────────
		map("x", "p", '"_dP', { desc = "Paste (no yank)" }, "general")

		-- ── Keywordprg ───────────────────────────────────────────────────
		map("n", "<leader>K", "<cmd>norm! K<cr>", { desc = icons.ui.List .. " Keywordprg" }, "general")

		-- ── Redraw / clear ───────────────────────────────────────────────
		map(
			"n",
			"<leader>ur",
			"<cmd>nohlsearch<bar>diffupdate<bar>normal! <C-L><cr>",
			{ desc = icons.ui.Refresh .. " Redraw / Clear hlsearch" },
			"general"
		)

		-- ── Move lines ───────────────────────────────────────────────────
		map("n", "<M-j>", "<cmd>execute 'move .+' . v:count1<cr>==", { desc = "Move line down" }, "general")
		map("n", "<M-k>", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", { desc = "Move line up" }, "general")
		map("i", "<M-j>", "<esc><cmd>m .+1<cr>==gi", { desc = "Move line down" }, "general")
		map("i", "<M-k>", "<esc><cmd>m .-2<cr>==gi", { desc = "Move line up" }, "general")
		map("v", "<M-j>", ":m '>+1<cr>gv=gv", { desc = "Move selection down" }, "general")
		map("v", "<M-k>", ":m '<-2<cr>gv=gv", { desc = "Move selection up" }, "general")

		-- ── Windows: navigation ──────────────────────────────────────────
		M._apply_window_navigation()

		-- ── Windows: resize ──────────────────────────────────────────────
		map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase height" }, "general")
		map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease height" }, "general")
		map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase width" }, "general")
		map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease width" }, "general")

		-- ── Windows: management ──────────────────────────────────────────
		map("n", "<leader>wd", "<C-w>c", { desc = icons.ui.BoldClose .. " Close window" }, "general")
		map("n", "<leader>w|", "<C-w>v", { desc = "Vertical split" }, "general")
		map("n", "<leader>w-", "<C-w>s", { desc = "Horizontal split" }, "general")
		map("n", "<leader>wo", "<C-w>o", { desc = "Close other windows" }, "general")
		map("n", "<leader>w=", "<C-w>=", { desc = "Equalize windows" }, "general")
		map("n", "<leader>wT", "<C-w>T", { desc = "Move to new tab" }, "general")

		-- ── Split shortcuts (quick access aliases) ───────────────────────
		map("n", "<leader>|", "<C-w>v", { desc = "Vertical split" }, "general")
		map("n", "<leader>-", "<C-w>s", { desc = "Horizontal split" }, "general")

		-- ── Buffers ──────────────────────────────────────────────────────
		map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Alternate buffer" }, "general")
		map("n", "<leader>bn", "<cmd>enew<cr>", { desc = icons.ui.NewFile .. " New buffer" }, "general")

		-- ── Tabs ─────────────────────────────────────────────────────────
		map("n", "<leader><Tab><Tab>", "<cmd>tabnew<cr>", { desc = "New tab" }, "general")
		map("n", "<leader><Tab>d", "<cmd>tabclose<cr>", { desc = "Close tab" }, "general")
		map("n", "<leader><Tab>o", "<cmd>tabonly<cr>", { desc = "Close other tabs" }, "general")
		map("n", "<leader><Tab>]", "<cmd>tabnext<cr>", { desc = "Next tab" }, "general")
		map("n", "<leader><Tab>[", "<cmd>tabprevious<cr>", { desc = "Prev tab" }, "general")
		map("n", "<leader><Tab>f", "<cmd>tabfirst<cr>", { desc = "First tab" }, "general")
		map("n", "<leader><Tab>l", "<cmd>tablast<cr>", { desc = "Last tab" }, "general")

		-- ── Diagnostics: quick navigation ────────────────────────────────
		local severity = vim.diagnostic.severity

		map("n", "[d", function()
			vim.diagnostic.jump({ count = -1, float = true })
		end, { desc = "Prev diagnostic" }, "general")

		map("n", "]d", function()
			vim.diagnostic.jump({ count = 1, float = true })
		end, { desc = "Next diagnostic" }, "general")

		map("n", "[e", function()
			vim.diagnostic.jump({ count = -1, severity = severity.ERROR, float = true })
		end, { desc = "Prev error" }, "general")

		map("n", "]e", function()
			vim.diagnostic.jump({ count = 1, severity = severity.ERROR, float = true })
		end, { desc = "Next error" }, "general")

		map("n", "[w", function()
			vim.diagnostic.jump({ count = -1, severity = severity.WARN, float = true })
		end, { desc = "Prev warning" }, "general")

		map("n", "]w", function()
			vim.diagnostic.jump({ count = 1, severity = severity.WARN, float = true })
		end, { desc = "Next warning" }, "general")

		-- ── Quickfix and location list ───────────────────────────────────
		map("n", "<leader>xq", "<cmd>copen<cr>", { desc = "Quickfix list" }, "general")
		map("n", "<leader>xl", "<cmd>lopen<cr>", { desc = "Location list" }, "general")
		map("n", "[q", "<cmd>cprevious<cr>", { desc = "Prev quickfix" }, "general")
		map("n", "]q", "<cmd>cnext<cr>", { desc = "Next quickfix" }, "general")
		map("n", "[Q", "<cmd>cfirst<cr>", { desc = "First quickfix" }, "general")
		map("n", "]Q", "<cmd>clast<cr>", { desc = "Last quickfix" }, "general")

		-- ── Clipboard (system register) ──────────────────────────────────
		map({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to clipboard" }, "general")
		map("n", "<leader>Y", '"+yg_', { desc = "Yank line to clipboard" }, "general")
		map({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from clipboard" }, "general")
		map({ "n", "v" }, "<leader>P", '"+P', { desc = "Paste before from clipboard" }, "general")
	end

	-- PLUGIN-SPECIFIC KEYMAPS
	--
	-- Keymaps for plugins not managed via lazy.nvim `keys = {}`.
	-- Each plugin section uses lazy require() so the plugin is only
	-- loaded when the keymap is first triggered. All keymaps registered
	-- through M.map() with explicit source names for conflict detection.

	--- Register keymaps for plugins not managed via lazy.nvim `keys = {}`.
	---@private
	function M._register_plugin_keymaps()
		local map = M.map

		-- ── Telescope: core shortcuts ────────────────────────────────────
		map("n", "<leader>/", function()
			require("telescope.builtin").live_grep()
		end, { desc = icons.ui.Search .. " Grep (live)" }, "telescope")

		map("n", "<leader>,", function()
			require("telescope.builtin").buffers({ sort_mru = true, sort_lastused = true })
		end, { desc = icons.ui.Tab .. " Buffers" }, "telescope")

		map("n", "<leader>:", function()
			require("telescope.builtin").command_history()
		end, { desc = "Command history" }, "telescope")

		-- ── Telescope: find ──────────────────────────────────────────────
		map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Find files" }, "telescope")
		map(
			"n",
			"<leader>fF",
			"<cmd>Telescope find_files hidden=true no_ignore=true<cr>",
			{ desc = "Find files (all)" },
			"telescope"
		)
		map("n", "<leader>fg", function()
			require("telescope.builtin").git_files()
		end, { desc = icons.git.Logo .. " Git files" }, "telescope")
		map(
			"n",
			"<leader>fb",
			"<cmd>Telescope buffers sort_mru=true sort_lastused=true<cr>",
			{ desc = icons.ui.Tab .. " Buffers" },
			"telescope"
		)
		map(
			"n",
			"<leader>fr",
			"<cmd>Telescope frecency<cr>",
			{ desc = icons.ui.History .. " Recent (frecency)" },
			"telescope"
		)
		map(
			"n",
			"<leader>fR",
			"<cmd>Telescope oldfiles<cr>",
			{ desc = icons.ui.History .. " Recent (oldfiles)" },
			"telescope"
		)

		-- ── Telescope: search ────────────────────────────────────────────
		map("n", "<leader>sg", "<cmd>Telescope live_grep<cr>", { desc = "Grep (live)" }, "telescope")
		map("n", "<leader>sw", "<cmd>Telescope grep_string<cr>", { desc = "Grep word" }, "telescope")
		map("v", "<leader>sw", "<cmd>Telescope grep_string<cr>", { desc = "Grep selection" }, "telescope")
		map("n", "<leader>sb", "<cmd>Telescope current_buffer_fuzzy_find<cr>", { desc = "Search in buffer" }, "telescope")
		map(
			"n",
			"<leader>sR",
			"<cmd>Telescope resume<cr>",
			{ desc = icons.ui.Refresh .. " Resume last search" },
			"telescope"
		)
		map("n", "<leader>sp", "<cmd>Telescope pickers<cr>", { desc = "Previous pickers" }, "telescope")
		map("n", "<leader>sk", "<cmd>Telescope keymaps<cr>", { desc = icons.ui.Keyboard .. " Keymaps" }, "telescope")
		map("n", "<leader>sH", "<cmd>Telescope help_tags<cr>", { desc = "Help tags" }, "telescope")
		map("n", "<leader>sM", "<cmd>Telescope man_pages<cr>", { desc = "Man pages" }, "telescope")
		map("n", "<leader>so", "<cmd>Telescope vim_options<cr>", { desc = "Vim options" }, "telescope")
		map("n", "<leader>sc", "<cmd>Telescope command_history<cr>", { desc = "Command history" }, "telescope")
		map("n", "<leader>sC", "<cmd>Telescope commands<cr>", { desc = "Commands" }, "telescope")
		map("n", "<leader>sa", "<cmd>Telescope autocommands<cr>", { desc = "Autocommands" }, "telescope")
		map("n", "<leader>sh", "<cmd>Telescope highlights<cr>", { desc = "Highlights" }, "telescope")
		map("n", "<leader>sj", "<cmd>Telescope jumplist<cr>", { desc = "Jumplist" }, "telescope")
		map("n", "<leader>sl", "<cmd>Telescope loclist<cr>", { desc = "Location list" }, "telescope")
		map("n", "<leader>sq", "<cmd>Telescope quickfix<cr>", { desc = "Quickfix list" }, "telescope")
		map("n", "<leader>s'", "<cmd>Telescope marks<cr>", { desc = "Marks" }, "telescope")
		map("n", '<leader>s"', "<cmd>Telescope registers<cr>", { desc = "Registers" }, "telescope")

		-- ── Telescope: LSP integration ───────────────────────────────────
		map("n", "<leader>ss", "<cmd>Telescope aerial<cr>", { desc = "Goto symbol (Aerial)" }, "telescope")
		map("n", "<leader>sS", "<cmd>Telescope lsp_workspace_symbols<cr>", { desc = "Workspace symbols" }, "telescope")
		map("n", "<leader>sd", "<cmd>Telescope diagnostics bufnr=0<cr>", { desc = "Buffer diagnostics" }, "telescope")
		map("n", "<leader>sD", "<cmd>Telescope diagnostics<cr>", { desc = "Workspace diagnostics" }, "telescope")
		map("n", "<leader>sr", "<cmd>Telescope lsp_references<cr>", { desc = "References" }, "telescope")
		map("n", "<leader>si", "<cmd>Telescope lsp_implementations<cr>", { desc = "Implementations" }, "telescope")
		map("n", "<leader>sT", "<cmd>Telescope treesitter<cr>", { desc = "Treesitter symbols" }, "telescope")

		-- ── Telescope: extensions ────────────────────────────────────────
		map("n", "<leader>sf", "<cmd>Telescope filetypes<cr>", { desc = "Filetypes" }, "telescope")
		map("n", "<leader>sP", "<cmd>Telescope lazy<cr>", { desc = icons.misc.Lazy .. " Plugins" }, "telescope")
		map("n", "<leader>sN", "<cmd>Telescope luasnip<cr>", { desc = "Snippets" }, "telescope")
		map("n", "<leader>su", "<cmd>Telescope undo<cr>", { desc = "Undo tree" }, "telescope")
		map("n", "<leader>fp", "<cmd>Telescope projects<cr>", { desc = icons.ui.Project .. " Projects" }, "telescope")
		map("n", "<leader>fz", "<cmd>Telescope zoxide list<cr>", { desc = "Zoxide" }, "telescope")
		map("n", "<leader>fe", "<cmd>Telescope file_browser<cr>", { desc = "File browser" }, "telescope")
		map(
			"n",
			"<leader>fE",
			"<cmd>Telescope file_browser path=%:p:h select_buffer=true<cr>",
			{ desc = "File browser (cwd)" },
			"telescope"
		)

		-- ── Telescope: colorschemes ──────────────────────────────────────
		map("n", "<leader>st", function()
			require("telescope.builtin").colorscheme({ enable_preview = true })
		end, { desc = icons.ui.Art .. " Colorschemes" }, "telescope")

		-- ── Git (Telescope pickers) ──────────────────────────────────────
		map("n", "<leader>gc", "<cmd>Telescope git_commits<cr>", { desc = icons.git.Commit .. " Commits" }, "telescope")
		map(
			"n",
			"<leader>gC",
			"<cmd>Telescope git_bcommits<cr>",
			{ desc = icons.git.Commit .. " Commits (buffer)" },
			"telescope"
		)
		map("n", "<leader>gb", "<cmd>Telescope git_branches<cr>", { desc = icons.git.Branch .. " Branches" }, "telescope")
		map("n", "<leader>gt", "<cmd>Telescope git_stash<cr>", { desc = "Stash" }, "telescope")
		map("n", "<leader>gs", function()
			require("telescope.builtin").git_status()
		end, { desc = icons.git.Git .. " Git status" }, "telescope")

		-- ── BufferLine ───────────────────────────────────────────────────
		map("n", "H", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev buffer" }, "bufferline")
		map("n", "L", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" }, "bufferline")
		map("n", "[b", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev buffer" }, "bufferline")
		map("n", "]b", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" }, "bufferline")
		map("n", "[B", "<cmd>BufferLineMovePrev<cr>", { desc = "Move buffer left" }, "bufferline")
		map("n", "]B", "<cmd>BufferLineMoveNext<cr>", { desc = "Move buffer right" }, "bufferline")
		map("n", "<leader>bo", "<cmd>BufferLineCloseOthers<cr>", { desc = "Close others" }, "bufferline")
		map("n", "<leader>bp", "<cmd>BufferLineTogglePin<cr>", { desc = "Toggle pin" }, "bufferline")
		map("n", "<leader>bP", "<cmd>BufferLineGroupClose ungrouped<cr>", { desc = "Close unpinned" }, "bufferline")
		map("n", "<leader>bl", "<cmd>BufferLineCloseLeft<cr>", { desc = "Close to left" }, "bufferline")
		map("n", "<leader>br", "<cmd>BufferLineCloseRight<cr>", { desc = "Close to right" }, "bufferline")
		map("n", "<leader>bs", "<cmd>BufferLineSortByDirectory<cr>", { desc = "Sort by directory" }, "bufferline")

		-- ── Noice ────────────────────────────────────────────────────────
		map("n", "<leader>snd", function()
			require("noice").cmd("dismiss")
		end, { desc = "Dismiss all" }, "noice")

		map("n", "<leader>sna", function()
			require("noice").cmd("all")
		end, { desc = "All messages" }, "noice")

		map("n", "<leader>snh", function()
			require("noice").cmd("history")
		end, { desc = "History" }, "noice")

		map("n", "<leader>snl", function()
			require("noice").cmd("last")
		end, { desc = "Last message" }, "noice")

		map("n", "<leader>snt", function()
			require("noice").cmd("pick")
		end, { desc = "Noice picker" }, "noice")

		-- Scroll in hover docs / signature help (Noice LSP override)
		map({ "n", "i", "s" }, "<C-f>", function()
			if not require("noice.lsp").scroll(4) then return "<C-f>" end
		end, { desc = "Scroll forward", expr = true }, "noice")

		map({ "n", "i", "s" }, "<C-b>", function()
			if not require("noice.lsp").scroll(-4) then return "<C-b>" end
		end, { desc = "Scroll backward", expr = true }, "noice")

		-- ── Flash ────────────────────────────────────────────────────────
		map({ "n", "x", "o" }, "s", function()
			require("flash").jump()
		end, { desc = "Flash" }, "flash")

		map({ "n", "x", "o" }, "S", function()
			require("flash").treesitter()
		end, { desc = "Flash Treesitter" }, "flash")

		map("o", "r", function()
			require("flash").remote()
		end, { desc = "Remote Flash" }, "flash")

		map({ "o", "x" }, "R", function()
			require("flash").treesitter_search()
		end, { desc = "Treesitter search" }, "flash")

		map("c", "<C-s>", function()
			require("flash").toggle()
		end, { desc = "Toggle Flash search" }, "flash")

		-- ── Trouble ──────────────────────────────────────────────────────
		map("n", "<leader>xx", function()
			require("trouble").toggle("diagnostics")
		end, { desc = icons.diagnostics.Error .. " Diagnostics (Trouble)" }, "trouble")

		map("n", "<leader>xX", function()
			require("trouble").toggle({ mode = "diagnostics", filter = { buf = 0 } })
		end, { desc = "Buffer diagnostics" }, "trouble")

		map("n", "<leader>xt", function()
			require("trouble").toggle("todo")
		end, { desc = "TODO (Trouble)" }, "trouble")

		map("n", "<leader>xT", function()
			require("trouble").toggle({ mode = "todo", keywords = { "TODO", "FIX", "FIXME" } })
		end, { desc = "TODO/FIX/FIXME" }, "trouble")

		map("n", "<leader>xQ", function()
			require("trouble").toggle("quickfix")
		end, { desc = "Quickfix (Trouble)" }, "trouble")

		map("n", "<leader>xL", function()
			require("trouble").toggle("loclist")
		end, { desc = "Location list (Trouble)" }, "trouble")

		map("n", "<leader>cl", function()
			require("trouble").toggle("lsp")
		end, { desc = "LSP defs/refs (Trouble)" }, "trouble")
	end
end
