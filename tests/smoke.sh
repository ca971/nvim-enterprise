#!/usr/bin/env bash
# Cross-platform headless startup smoke test with an isolated config/home.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/nvim-enterprise-smoke.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/.config/nvim"
COPYFILE_DISABLE=1 tar -C "$repo" --exclude=.git -cf - . | tar -C "$tmp/.config/nvim" -xf -
# Avoid installing 93 plugins: this smoke only verifies config startup on
# the host platform.
sed -i.bak 's/auto_install = true/auto_install = false/' "$tmp/.config/nvim/settings.lua"
rm -f "$tmp/.config/nvim/settings.lua.bak"
sed -i.bak 's/missing = true/missing = false/' "$tmp/.config/nvim/lua/config/lazy.lua"
rm -f "$tmp/.config/nvim/lua/config/lazy.lua.bak"

if [ "${RUNNER_OS:-}" = "Windows" ]; then
	HOME=$(cygpath -w "$tmp")
	XDG_CONFIG_HOME=$(cygpath -w "$tmp/.config")
	XDG_DATA_HOME=$(cygpath -w "$tmp/.local/share")
	XDG_STATE_HOME=$(cygpath -w "$tmp/.local/state")
	XDG_CACHE_HOME=$(cygpath -w "$tmp/.cache")
else
	HOME="$tmp"
	XDG_CONFIG_HOME="$tmp/.config"
	XDG_DATA_HOME="$tmp/.local/share"
	XDG_STATE_HOME="$tmp/.local/state"
	XDG_CACHE_HOME="$tmp/.cache"
fi
export HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME

nvim --headless -c "lua print('✅ Neovim loaded successfully')" -c "quitall"
