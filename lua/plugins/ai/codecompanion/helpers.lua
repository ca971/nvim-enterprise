---@file lua/plugins/ai/codecompanion/helpers.lua
---@description Provider detection, commands and MCP helpers for CodeCompanion.
---@module "plugins.ai.codecompanion.helpers"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12

local settings_ok, settings = pcall(require, "core.settings")
if settings_ok then
	if not settings:is_plugin_enabled("codecompanion") then return {} end
	if not settings:get("ai.enabled", false) then return {} end
	if not settings:get("ai.codecompanion.enabled", false) then return {} end
end

-- SAFE REQUIRES
--
-- Icons are loaded via pcall with a complete fallback table.
-- This ensures the plugin spec can be evaluated even during
-- bootstrap or in minimal environments where core modules
-- haven't loaded yet.

local icons_ok, icons = pcall(require, "core.icons")

if not icons_ok or not icons then
	icons = {
		ui = {
			Code = "󰅩",
			Rocket = "󰓅",
			Gear = "󰒓",
			Pencil = "●",
			Search = "",
			List = "󰗚",
			Close = "×",
			BookMark = "󰃀",
			Robot = "󰚩",
			Bug = " ",
			Check = "󰄬",
			Terminal = "󰞷",
			Target = "󰓾",
			Fire = "󰈸",
			Note = "󰎚",
		},
		misc = { AI = "󰧑" },
	}
end

-- HELPERS

--- Safely get an icon from a table with a fallback value.
--- Prevents crashes when an icon key is missing from the icons module.
---
---@param tbl table|nil Icon group table (e.g. `icons.ui`)
---@param key string Icon key within the group
---@param fallback string Fallback string if key is missing or tbl is nil
---@return string icon The icon string
---@private
local function icon(tbl, key, fallback)
	if type(tbl) == "table" and tbl[key] ~= nil then return tbl[key] end
	return fallback or ""
end

---@type table
local ui = icons.ui or {}
---@type table
local mi = icons.misc or {}

--- Safely read a setting value with pcall protection.
--- Returns `default` if settings module is not loaded or the
--- key lookup fails for any reason.
---
---@param key string Dot-separated settings path
---@param default any Fallback value
---@return any value The setting value or default
---@private
local function setting(key, default)
	if not settings_ok or not settings then return default end
	local ok, val = pcall(settings.get, settings, key, default)
	return ok and val or default
end

-- PROVIDER REGISTRY
--
-- Static metadata for all supported providers. The `adapter` field
-- holds the codecompanion adapter name (differs from settings for
-- "claude" → "anthropic").

---@class CCProviderInfo
---@field name string Human-readable provider name
---@field icon string Emoji icon for notifications
---@field env string|nil Environment variable for API key (`nil` for local providers)
---@field adapter string codecompanion adapter name
---@field description string Short description for picker/notifications

---@type table<string, CCProviderInfo>
local PROVIDER_INFO = {
	anthropic = {
		name = "Claude Sonnet 4",
		icon = "🧠",
		env = "ANTHROPIC_API_KEY",
		adapter = "anthropic",
		description = "Anthropic — best coding quality",
	},
	openai = {
		name = "GPT-5",
		icon = "🤖",
		env = "OPENAI_API_KEY",
		adapter = "openai",
		description = "OpenAI — flagship model",
	},
	gemini = {
		name = "Gemini 2.5 Pro",
		icon = "💎",
		env = "GEMINI_API_KEY",
		adapter = "gemini",
		description = "Google — large context window",
	},
	deepseek = {
		name = "DeepSeek V4",
		icon = "🔍",
		env = "DEEPSEEK_API_KEY",
		adapter = "deepseek",
		description = "DeepSeek — fast, cost-effective",
	},
	qwen = {
		name = "Qwen 3.5",
		icon = "🌐",
		env = "DASHSCOPE_API_KEY",
		adapter = "qwen",
		description = "Alibaba — multilingual, reasoning",
	},
	glm = {
		name = "GLM-5",
		icon = "🐉",
		env = "GLM_API_KEY",
		adapter = "glm",
		description = "Zhipu AI — strong Chinese/English",
	},
	kimi = {
		name = "Kimi 2.5",
		icon = "🌙",
		env = "MOONSHOT_API_KEY",
		adapter = "kimi",
		description = "Moonshot — long context specialist",
	},
	ollama = {
		name = "Ollama (local)",
		icon = "🦙",
		env = nil,
		adapter = "ollama",
		description = "Local — offline, privacy-first",
	},
}

--- Provider cycle order (most capable → local fallback).
--- Uses codecompanion adapter names (not settings names).
---@type string[]
local PROVIDERS = { "anthropic", "openai", "gemini", "deepseek", "qwen", "glm", "kimi", "ollama" }

--- Map settings provider names to codecompanion adapter names.
--- Settings uses "claude", codecompanion uses "anthropic".
--- All others map 1:1.
---@type table<string, string>
local SETTINGS_TO_ADAPTER = {
	claude = "anthropic",
	openai = "openai",
	gemini = "gemini",
	deepseek = "deepseek",
	qwen = "qwen",
	glm = "glm",
	kimi = "kimi",
	ollama = "ollama",
}

-- PROVIDER DETECTION
--
-- 4-step cascade identical to avante.lua, but with an additional
-- mapping layer (SETTINGS_TO_ADAPTER) because codecompanion uses
-- "anthropic" where settings uses "claude".
--
-- Separate detection for inline provider allows using a fast/cheap
-- model for inline suggestions and a more capable model for chat.

--- Auto-detect the best available provider (adapter name).
---
---@return string adapter Codecompanion adapter name
---@private
local function detect_provider()
	local cc_provider = setting("ai.codecompanion.provider", nil)
	if cc_provider and cc_provider ~= "" then
		local mapped = SETTINGS_TO_ADAPTER[cc_provider]
		if mapped and PROVIDER_INFO[mapped] then return mapped end
	end

	local global_provider = setting("ai.provider", nil)
	if global_provider and global_provider ~= "" and global_provider ~= "auto" then
		local mapped = SETTINGS_TO_ADAPTER[global_provider]
		if mapped and PROVIDER_INFO[mapped] then return mapped end
	end

	local detection_order = {
		{ provider = "anthropic", env = "ANTHROPIC_API_KEY" },
		{ provider = "openai", env = "OPENAI_API_KEY" },
		{ provider = "gemini", env = "GEMINI_API_KEY" },
		{ provider = "deepseek", env = "DEEPSEEK_API_KEY" },
		{ provider = "qwen", env = "DASHSCOPE_API_KEY" },
		{ provider = "glm", env = "GLM_API_KEY" },
		{ provider = "kimi", env = "MOONSHOT_API_KEY" },
	}

	for _, entry in ipairs(detection_order) do
		local val = vim.env[entry.env]
		if val and val ~= "" then return entry.provider end
	end

	return "ollama"
end

--- Detect the inline provider (may differ from chat provider).
---
---@return string adapter Codecompanion adapter name for inline strategy
---@private
local function detect_inline_provider()
	local inline = setting("ai.codecompanion.inline_provider", nil)
	if inline and inline ~= "" then
		local mapped = SETTINGS_TO_ADAPTER[inline]
		if mapped and PROVIDER_INFO[mapped] then return mapped end
	end
	return detect_provider()
end

-- ICONS

---@type string AI icon for keymaps and notifications
local ai_icon = icon(mi, "AI", "󰧑")

-- COMMAND WRAPPER

--- Create a safe CodeCompanion command executor.
---
---@param cmd string CodeCompanion command string
---@return function executor Closure suitable for lazy.nvim `keys[]` entries
---@private
local function cc_cmd(cmd)
	return function()
		local ok = pcall(require, "codecompanion")
		if ok then
			pcall(function()
				vim.cmd(cmd)
			end)
		else
			vim.notify("CodeCompanion not loaded", vim.log.levels.WARN)
		end
	end
end

-- PROVIDER SWITCHER

--- Cycle to the next provider in the PROVIDERS list and notify.
---@private
local function cycle_provider()
	local ok, _ = pcall(require, "codecompanion")
	if not ok then
		vim.notify("CodeCompanion not loaded", vim.log.levels.WARN)
		return
	end

	local config_ok, config = pcall(require, "codecompanion.config")
	local current = "anthropic"
	if config_ok and config and config.options and config.options.strategies then
		local chat_adapter = config.options.strategies.chat and config.options.strategies.chat.adapter
		if chat_adapter then current = type(chat_adapter) == "string" and chat_adapter or current end
	end

	local idx = 1
	for i, p in ipairs(PROVIDERS) do
		if p == current then
			idx = i
			break
		end
	end
	local next_p = PROVIDERS[(idx % #PROVIDERS) + 1]
	local info = PROVIDER_INFO[next_p] or {}

	pcall(function()
		local cfg = require("codecompanion.config")
		if cfg and cfg.options and cfg.options.strategies then
			cfg.options.strategies.chat.adapter = next_p
			cfg.options.strategies.inline.adapter = next_p
			cfg.options.strategies.cmd.adapter = next_p
		end
	end)

	vim.notify(
		string.format("%s Switched to: %s\n   %s", info.icon or "🤖", info.name or next_p, info.description or ""),
		vim.log.levels.INFO,
		{ title = "CodeCompanion" }
	)
end

--- Show an interactive picker to select a provider.
---@private
local function select_provider()
	local items = {}
	for _, p in ipairs(PROVIDERS) do
		local info = PROVIDER_INFO[p]
		local has_key = true
		if info.env then
			local val = vim.env[info.env]
			has_key = val and val ~= ""
		end
		items[#items + 1] = string.format(
			"%s %s %s %s",
			info.icon,
			info.name,
			has_key and "✅" or "❌",
			has_key and "" or ("(set " .. (info.env or "N/A") .. ")")
		)
	end

	vim.ui.select(items, {
		prompt = ai_icon .. " Select AI Provider:",
	}, function(_, idx)
		if not idx then return end
		local selected = PROVIDERS[idx]
		local info = PROVIDER_INFO[selected] or {}

		pcall(function()
			local cfg = require("codecompanion.config")
			if cfg and cfg.options and cfg.options.strategies then
				cfg.options.strategies.chat.adapter = selected
				cfg.options.strategies.inline.adapter = selected
				cfg.options.strategies.cmd.adapter = selected
			end
		end)

		vim.notify(
			string.format("%s Now using: %s", info.icon or "🤖", info.name or selected),
			vim.log.levels.INFO,
			{ title = "CodeCompanion" }
		)
	end)
end

-- OLLAMA SETTINGS

---@type string Ollama server URL (from ai.ollama.url)
local ollama_url = setting("ai.ollama.url", "http://localhost:11434")

---@type string Ollama chat model name (from ai.ollama.chat_model)
local ollama_chat_model = setting("ai.ollama.chat_model", "qwen2.5-coder:7b")

-- RESOLVED PROVIDERS

---@type string Resolved chat adapter name
local chat_provider = detect_provider()

---@type string Resolved inline/cmd adapter name
local inline_provider = detect_inline_provider()

-- MCP INTEGRATION
--
-- Builds the extensions table for CodeCompanion's MCP support.
-- Uses a string callback (deferred require) — zero cost if mcphub
-- is not installed. CodeCompanion calls the callback lazily when
-- the chat is first opened.
--
-- Extension capabilities:
-- • show_result_in_chat:  tool call results displayed in chat
-- • make_vars:           #mcp_* variables available in prompts
-- • make_slash_commands: /mcp_* commands from active MCP servers
--
-- When mcphub is absent:
--   extensions = {}  (no error, no tools, normal operation)
-- When mcphub is present:
--   extensions.mcphub registered with callback string

--- Build the MCP extensions table for CodeCompanion.
---
--- Checks if mcphub.nvim is available (installed as optional dep).
--- If available, returns an extensions table with the mcphub callback.
--- If absent, returns an empty table (graceful degradation).
---
---@return table extensions CodeCompanion extensions config
---@private
local function build_mcp_extensions()
	-- Check if mcphub module is resolvable (installed but maybe not loaded yet)
	local mcp_available = pcall(require, "mcphub")
	if not mcp_available then
		-- Also check if the plugin directory exists (lazy.nvim may not have loaded it)
		local lazy_ok, lazy_config = pcall(require, "lazy.core.config")
		if lazy_ok and lazy_config and lazy_config.plugins then
			mcp_available = lazy_config.plugins["mcphub.nvim"] ~= nil
		end
	end

	if mcp_available then
		return {
			mcphub = {
				callback = "mcphub.extensions.codecompanion",
				opts = {
					show_result_in_chat = true,
					make_vars = true,
					make_slash_commands = true,
				},
			},
		}
	end

	return {}
end

-- PLUGIN SPEC

---@type lazy.PluginSpec

return {
	ai_icon = ai_icon,
	build_mcp_extensions = build_mcp_extensions,
	cc_cmd = cc_cmd,
	chat_provider = chat_provider,
	cycle_provider = cycle_provider,
	icon = icon,
	icons = icons,
	inline_provider = inline_provider,
	ollama_chat_model = ollama_chat_model,
	ollama_url = ollama_url,
	select_provider = select_provider,
	ui = ui,
}
