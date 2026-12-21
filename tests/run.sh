#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/run.sh
# @description Run the dependency-free NvimEnterprise core tests headlessly.
# @author      ca971
# @license     MIT
# @since       2026-12-21
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/nvim-enterprise-tests.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/.config"
if ! ln -s "$repo" "$tmp/.config/nvim" 2>/dev/null; then
	# Git Bash on Windows may not permit symlinks; a copy has the same effect
	# for the core tests.
	cp -R "$repo" "$tmp/.config/nvim"
fi

if [ "${RUNNER_OS:-}" = "Windows" ]; then
	export HOME
	HOME=$(cygpath -w "$tmp")
	export XDG_CONFIG_HOME
	XDG_CONFIG_HOME=$(cygpath -w "$tmp/.config")
	export XDG_DATA_HOME
	XDG_DATA_HOME=$(cygpath -w "$tmp/.local/share")
	export XDG_STATE_HOME
	XDG_STATE_HOME=$(cygpath -w "$tmp/.local/state")
else
	export HOME="$tmp"
	export XDG_CONFIG_HOME="$tmp/.config"
	export XDG_DATA_HOME="$tmp/.local/share"
	export XDG_STATE_HOME="$tmp/.local/state"
fi

# Use a relative runtimepath so the same launcher works from MSYS/Git Bash.
cd "$repo"
nvim --headless -u NONE --cmd 'set runtimepath+=.' -l tests/run.lua
