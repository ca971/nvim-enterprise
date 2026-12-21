-- Luacheck configuration for NvimEnterprise.
-- Neovim runs LuaJIT (Lua 5.1) plus a few documented plugin globals.
std = "lua51+luajit"
max_line_length = false
unused_args = false

globals = {
	"vim",
	"Snacks",
	"MiniAlign",
}
