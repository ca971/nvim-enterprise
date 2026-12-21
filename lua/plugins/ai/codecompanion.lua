---@file lua/plugins/ai/codecompanion.lua
---@description CodeCompanion — AI coding companion with chat, inline assist, slash commands, multi-provider support and MCP integration
---@module "plugins.ai.codecompanion"
---@author ca971
---@license MIT
---@version 1.1.0
---@since 2026-01
---
---@see core.settings Settings singleton (ai.enabled, ai.codecompanion.*, ai.provider, ai.ollama.*)
---@see core.icons Centralized icon definitions (UI, misc)
---@see plugins.ai AI plugin aggregator
---@see plugins.ai.avante Complementary AI plugin (different UX, different keymap prefix)
---@see plugins.ai.mcphub MCP server hub (tools provider for AI plugins)
---
---@see https://github.com/olimorris/codecompanion.nvim
---@see https://github.com/ravitemer/mcphub.nvim
---
-- GUARD
--
-- 3-level guard chain:
-- 1. Plugin-level: settings:is_plugin_enabled("codecompanion")
-- 2. AI master switch: ai.enabled
-- 3. Plugin-specific: ai.codecompanion.enabled
-- All three must be true for the plugin to load.

local settings_ok, settings = pcall(require, "core.settings")
if settings_ok then
	if not settings:is_plugin_enabled("codecompanion") then return {} end
	if not settings:get("ai.enabled", false) then return {} end
	if not settings:get("ai.codecompanion.enabled", false) then return {} end
end

local helpers = require("plugins.ai.codecompanion.helpers")
local ai_icon = helpers.ai_icon
local build_mcp_extensions = helpers.build_mcp_extensions
local cc_cmd = helpers.cc_cmd
local chat_provider = helpers.chat_provider
local cycle_provider = helpers.cycle_provider
local icon = helpers.icon
local inline_provider = helpers.inline_provider
local ollama_chat_model = helpers.ollama_chat_model
local ollama_url = helpers.ollama_url
local select_provider = helpers.select_provider
local ui = helpers.ui

return {
	"olimorris/codecompanion.nvim",
	event = "VeryLazy",

	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-treesitter/nvim-treesitter",
		"nvim-mini/mini.icons",

		-- ── MCP integration ──────────────────────────────────────
		-- Optional: when installed, MCP tools, variables, and slash
		-- commands are injected into CodeCompanion chat via extension.
		-- When absent, CodeCompanion works normally without tools.
		{
			"ravitemer/mcphub.nvim",
			optional = true,
		},

		{
			"MeanderingProgrammer/render-markdown.nvim",
			optional = true,
			opts = {
				file_types = { "markdown", "codecompanion" },
			},
			ft = { "markdown", "codecompanion" },
		},
	},

	-- KEYMAPS

	keys = {
		-- ── Action palette ────────────────────────────────────────────
		{
			"<leader>cca",
			cc_cmd("CodeCompanionActions"),
			mode = { "n", "v" },
			desc = ai_icon .. " Action palette",
		},

		-- ── Chat ──────────────────────────────────────────────────────
		{
			"<leader>ccc",
			cc_cmd("CodeCompanionChat Toggle"),
			mode = { "n", "v" },
			desc = ai_icon .. " Chat toggle",
		},
		{
			"<leader>ccq",
			cc_cmd("CodeCompanionChat Close"),
			desc = icon(ui, "Close", "×") .. " Close chat",
		},
		{
			"<leader>cch",
			cc_cmd("CodeCompanionChat History"),
			desc = icon(ui, "BookMark", "󰃀") .. " Chat history",
		},

		-- ── Inline ────────────────────────────────────────────────────
		{
			"<leader>cci",
			cc_cmd("CodeCompanion"),
			mode = { "n", "v" },
			desc = icon(ui, "Pencil", "●") .. " Inline assist",
		},

		-- ── Slash commands via keymaps ────────────────────────────────
		{
			"<leader>cce",
			cc_cmd("CodeCompanionChat Add /explain"),
			mode = { "n", "v" },
			desc = icon(ui, "Note", "󰎚") .. " Explain code",
		},
		{
			"<leader>ccf",
			cc_cmd("CodeCompanionChat Add /fix"),
			mode = { "n", "v" },
			desc = icon(ui, "Bug", " ") .. " Fix code",
		},
		{
			"<leader>cct",
			cc_cmd("CodeCompanionChat Add /tests"),
			mode = { "n", "v" },
			desc = icon(ui, "Target", "󰓾") .. " Generate tests",
		},
		{
			"<leader>ccd",
			cc_cmd("CodeCompanionChat Add /docs"),
			mode = { "n", "v" },
			desc = icon(ui, "Note", "󰎚") .. " Generate docs",
		},
		{
			"<leader>cco",
			cc_cmd("CodeCompanionChat Add /optimize"),
			mode = { "n", "v" },
			desc = icon(ui, "Rocket", "󰓅") .. " Optimize code",
		},
		{
			"<leader>ccr",
			cc_cmd("CodeCompanionChat Add /refactor"),
			mode = { "n", "v" },
			desc = icon(ui, "Code", "󰅩") .. " Refactor code",
		},

		-- ── Provider ──────────────────────────────────────────────────
		{
			"<leader>ccp",
			cycle_provider,
			desc = icon(ui, "Gear", "󰒓") .. " Cycle AI provider",
		},
		{
			"<leader>ccP",
			select_provider,
			desc = icon(ui, "Gear", "󰒓") .. " Select AI provider",
		},

		-- ── Help ──────────────────────────────────────────────────────
		{
			"<leader>ccH",
			function()
				vim.notify(
					table.concat({
						ai_icon .. " CodeCompanion — Commands & MCP",
						string.rep("─", 50),
						"",
						"  Slash Commands:",
						"  /explain     — Explain selected code",
						"  /fix         — Fix bugs in selection",
						"  /tests       — Generate unit tests",
						"  /docs        — Generate documentation",
						"  /optimize    — Optimize for performance",
						"  /refactor    — Refactor code",
						"  /buffer      — Include buffer context",
						"  /lsp         — Include LSP diagnostics",
						"  /commit      — Generate commit message",
						"",
						"  Variables:",
						"  #buffer      — Inject current buffer",
						"  #lsp         — Inject LSP info",
						"  #viewport    — Inject visible code",
						"",
						"  Tools:",
						"  @editor      — Editor tool (apply changes)",
						"  @cmd_runner  — Run shell commands",
						"",
						string.rep("─", 50),
						"  MCP (if mcphub.nvim installed):",
						"  /mcp_*       — Slash commands from MCP servers",
						"  #mcp_*       — Variables from MCP servers",
						"  Tools:       — filesystem, fetch, github, etc.",
						string.rep("─", 50),
					}, "\n"),
					vim.log.levels.INFO,
					{ title = "CodeCompanion" }
				)
			end,
			desc = ai_icon .. " Commands cheatsheet",
		},
	},

	-- OPTIONS

	opts = {
		-- ── Adapters ─────────────────────────────────────────────────
		adapters = {
			anthropic = function()
				return require("codecompanion.adapters").extend("anthropic", {
					schema = {
						model = { default = "claude-sonnet-4-20250514" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			openai = function()
				return require("codecompanion.adapters").extend("openai", {
					schema = {
						model = { default = "gpt-5" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			gemini = function()
				return require("codecompanion.adapters").extend("gemini", {
					schema = {
						model = { default = "gemini-2.5-pro-preview-06-05" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			deepseek = function()
				return require("codecompanion.adapters").extend("openai_compatible", {
					env = { api_key = "DEEPSEEK_API_KEY" },
					url = "https://api.deepseek.com/chat/completions",
					schema = {
						model = { default = "deepseek-chat" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			qwen = function()
				return require("codecompanion.adapters").extend("openai_compatible", {
					env = { api_key = "DASHSCOPE_API_KEY" },
					url = "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions",
					schema = {
						model = { default = "qwen-plus" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			glm = function()
				return require("codecompanion.adapters").extend("openai_compatible", {
					env = { api_key = "GLM_API_KEY" },
					url = "https://open.bigmodel.cn/api/paas/v4/chat/completions",
					schema = {
						model = { default = "glm-5" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			kimi = function()
				return require("codecompanion.adapters").extend("openai_compatible", {
					env = { api_key = "MOONSHOT_API_KEY" },
					url = "https://api.moonshot.cn/v1/chat/completions",
					schema = {
						model = { default = "kimi-2.5" },
						max_tokens = { default = 8192 },
						temperature = { default = 0 },
					},
				})
			end,

			ollama = function()
				return require("codecompanion.adapters").extend("ollama", {
					url = ollama_url .. "/api/chat",
					schema = {
						model = { default = ollama_chat_model },
						max_tokens = { default = 4096 },
						temperature = { default = 0 },
					},
				})
			end,
		},

		-- ── Strategies — adapter routing per interaction type ─────────
		strategies = {
			chat = {
				adapter = chat_provider,
				roles = {
					llm = ai_icon .. " AI",
					user = "👤 You",
				},
				keymaps = {
					close = { modes = { n = "q", i = "<C-c>" } },
					stop = { modes = { n = "<C-c>" } },
					send = { modes = { n = "<CR>", i = "<C-s>" } },
				},
			},
			inline = {
				adapter = inline_provider,
				keymaps = {
					accept_change = { modes = { n = "<leader>ccy" } },
					reject_change = { modes = { n = "<leader>ccn" } },
				},
			},
			cmd = {
				adapter = inline_provider,
			},
		},

		-- ── Slash commands ───────────────────────────────────────────
		slash_commands = {
			buffer = { opts = { provider = "snacks" } },
			file = { opts = { provider = "snacks" } },
			help = { opts = { provider = "snacks" } },
			symbols = { opts = { provider = "snacks" } },
		},

		-- ── Extensions (MCP) ─────────────────────────────────────────
		-- When mcphub.nvim is installed, registers the MCP extension
		-- which injects tools, variables, and slash commands from
		-- active MCP servers into CodeCompanion chat.
		--
		-- The callback is a string ("mcphub.extensions.codecompanion")
		-- which CodeCompanion resolves via require() lazily — zero
		-- cost at startup, tools loaded on first chat open.
		--
		-- When mcphub is absent, this resolves to {} (no extension,
		-- no error, normal operation).
		extensions = build_mcp_extensions(),

		-- ── Display ──────────────────────────────────────────────────
		display = {
			action_palette = {
				provider = "default",
				opts = {
					show_default_actions = true,
					show_default_prompt_library = true,
				},
			},
			chat = {
				window = {
					layout = "vertical",
					position = "right",
					width = 0.35,
					border = "rounded",
					opts = {
						wrap = true,
						linebreak = true,
						number = false,
						relativenumber = false,
						signcolumn = "no",
					},
				},
				intro_message = ai_icon .. " How can I help? (use /help for commands)",
				show_header_separator = true,
				separator = "─",
				show_references = true,
				show_settings = false,
				show_token_count = true,
			},
			inline = {
				diff = {
					enabled = true,
					priority = 130,
					hl_groups = {
						added = "DiffAdd",
						removed = "DiffDelete",
					},
				},
			},
		},

		-- ── Prompt library ───────────────────────────────────────────
		prompt_library = {
			["Code Review"] = {
				strategy = "chat",
				description = "Review code for bugs, security, and best practices",
				opts = { short_name = "review", auto_submit = true },
				prompts = {
					{
						role = "system",
						content = "You are a senior code reviewer. Review the code for bugs, security vulnerabilities, performance issues, and adherence to best practices. Be specific and actionable.",
					},
					{
						role = "user",
						content = "Please review this code:\n\n```${filetype}\n${buf}\n```",
					},
				},
			},
			["Commit Message"] = {
				strategy = "chat",
				description = "Generate a conventional commit message",
				opts = { short_name = "commit", auto_submit = true },
				prompts = {
					{
						role = "system",
						content = "You are a git commit message generator. Follow the Conventional Commits specification. Be concise. Output ONLY the commit message, nothing else.",
					},
					{
						role = "user",
						content = "Generate a commit message for these changes:\n\n```diff\n${git_diff}\n```",
					},
				},
			},
			["Explain Error"] = {
				strategy = "chat",
				description = "Explain an error message and suggest fixes",
				opts = { short_name = "error", auto_submit = false },
				prompts = {
					{
						role = "system",
						content = "You are a debugging expert. Explain the error clearly, identify the root cause, and provide specific fix suggestions with code examples.",
					},
					{
						role = "user",
						content = "Explain this error and suggest how to fix it:\n\n",
					},
				},
			},
			["Architecture"] = {
				strategy = "chat",
				description = "Discuss architecture and design patterns",
				opts = { short_name = "arch", auto_submit = false },
				prompts = {
					{
						role = "system",
						content = "You are a software architect. Discuss design patterns, SOLID principles, and architecture decisions. Provide concrete examples in the user's language/framework.",
					},
					{
						role = "user",
						content = "I'd like to discuss the architecture of this code:\n\n```${filetype}\n${buf}\n```\n\nMy question: ",
					},
				},
			},
		},

		-- ── General options ──────────────────────────────────────────
		opts = {
			log_level = "ERROR",
			send_code = true,
			use_default_actions = true,
			use_default_prompts = true,
			system_prompt = [[You are an expert software engineer.
You write clean, idiomatic, well-documented code.
When editing code, preserve the existing style and conventions.
Be concise in explanations unless asked for detail.
Always include the programming language in code fences.]],
		},
	},
}
