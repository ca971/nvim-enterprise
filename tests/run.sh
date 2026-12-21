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
ln -s "$repo" "$tmp/.config/nvim"

HOME="$tmp" \
  XDG_CONFIG_HOME="$tmp/.config" \
  XDG_DATA_HOME="$tmp/.local/share" \
  XDG_STATE_HOME="$tmp/.local/state" \
  NVIM_TEST_REPO="$repo" \
  nvim --headless -u NONE \
  --cmd 'let &runtimepath .= "," . $NVIM_TEST_REPO' \
  -l "$repo/tests/run.lua"
