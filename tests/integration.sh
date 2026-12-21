#!/usr/bin/env bash
# Integration test: install the locked plugin set in an isolated HOME, then
# load every plugin and validate checkhealth.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/nvim-enterprise-integration.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/.config/nvim"
COPYFILE_DISABLE=1 tar -C "$repo" --exclude=.git -cf - . | tar -C "$tmp/.config/nvim" -xf -

# Tool installation via Mason is out of scope for this test and needs the
# network for ~80 packages. Disable it before specs are collected.
python3 - "$tmp/.config/nvim/settings.lua" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text()
needle = "auto_install = true"
assert text.count(needle) == 1
path.write_text(text.replace(needle, "auto_install = false"))
PY

export HOME="$tmp"
export XDG_CONFIG_HOME="$tmp/.config"
export XDG_DATA_HOME="$tmp/.local/share"
export XDG_STATE_HOME="$tmp/.local/state"
export XDG_CACHE_HOME="$tmp/.cache"

run_nvim() {
	timeout 900 nvim --headless -i NONE "$@"
}

echo "Installing locked plugins in $tmp ..."
if ! run_nvim '+lua require("lazy").install({wait=true, show=false})' '+qa' >"$tmp/install1.log" 2>&1; then
	tail -100 "$tmp/install1.log"
	exit 1
fi

# First boot only sees the LazyVim bootstrap spec. A second pass picks up the
# configured LazyVim extras (edgy, aerial) now that LazyVim is installed.
if ! run_nvim '+lua require("lazy").install({wait=true, show=false})' '+qa' >"$tmp/install2.log" 2>&1; then
	tail -100 "$tmp/install2.log"
	exit 1
fi

cmp -s "$repo/lazy-lock.json" "$tmp/.config/nvim/lazy-lock.json" || {
	echo "❌ lazy-lock.json changed during install"
	diff -u "$repo/lazy-lock.json" "$tmp/.config/nvim/lazy-lock.json" || true
	exit 1
}

run_nvim '+luafile tests/integration.lua' '+qa'
