# Changelog

All notable changes to **nvim-enterprise** are documented here.

Format based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Add `AGENTS.md` (project rulebook for contributors/agents) and `MEMORY.md`
  (living progress log and decision record).
- Track `lazy-lock.json` and `lazyvim.json` so plugin versions are reproducible.
- Healthcheck now validates `blink.cmp` and language modules whose filetype
  names differ from their module names.
- Add a dependency-free headless core test runner (`bash tests/run.sh`) and the
  **Core Tests** CI job.
- Add a fresh-HOME integration test (`tests/integration.sh`): install the locked
  plugin set, load every plugin, and require a clean checkhealth. New
  **Plugin Integration** CI job.

### Fixed
- `core.security:validate_path()` now requires a real path boundary instead of
  accepting sibling directories with the same prefix, and resolves a symlinked
  config directory before comparing paths.
- README performance and capability claims now reflect measured values.
- `lsp.auto_install = false` now also prevents Mason deferred tool installs and
  `mason-nvim-dap` ensure_installed.
- Define the missing `has_compiler` and `topiary` values, remove dead helpers and
  assignments, and drop an empty branch found by luacheck.
- Run a real luacheck analysis in CI with `.luacheckrc` (LuaJIT standard, declared
  plugin globals, unused method arguments excluded).
- Fix invalid `no-neck-pain` `colors.background = "Normal"` option (the plugin
  expects a hex color); the integration test exposed the config error.

### Changed
- Refresh README for the current modular configuration: real AI components
  (CodeCompanion, Avante, MCPHub), user profiles, split-module structure,
  9-language default set, validation/CI commands, and the post-split benchmark
  (52.8 ms median, 7 runs).
- Translate `AGENTS.md`, `MEMORY.md`, the remaining French source comments and
  the dashboard date labels to English; repository documentation is now
  English-only.
- Ignore per-user runtime metadata (`lua/users/*/.meta.json`).
- Harden CI: pinned actions and tool downloads with checksums, read-only default
  token permissions, workflow concurrency cancellation and Dependabot for
  GitHub Actions.
- Defer LuaSnip, dressing and Telescope initialization until they are used. Plugin
  spec collection no longer requires LuaSnip/Telescope; warm headless startup
  median drops from 97 ms to ~72 ms and plugins loaded before VeryLazy from 26 to 9.
- Run the Neovim Startup and Core Tests jobs against a pinned matrix of Neovim
  0.10.4 (minimum) and 0.13.0 (latest).
- Reduce the default enabled language set from 59 to 9 (git, json, lua,
  markdown, python, sh, vim, yaml, zsh); the other 50 modules remain opt-in.
  Plugin count 119 → 93, startup-loaded plugins 9 → 8, warm headless startup
  median 66.5 → 56.2 ms (7 runs). Pruned `lazy-lock.json` from 118 to 92 entries.
- Remove 11,617 lines of decorative ASCII banners and separator comments across
  155 Lua files. Comment lines: 35,952 → 24,489; comment ratio: 43.9% → 34.9%.
- Split `core/utils.lua` (1,499 lines → 49-line facade) into seven internal
  modules: tables, strings, files, runtime, icons, validation, misc. The 83
  public exports are unchanged.
- Add a **Platform Smoke** CI job on macOS and Windows (Neovim 0.13.0) running
  the core tests and a headless startup smoke; `tests/run.sh` now supports
  Windows path handling.
- Split `plugins/ui/lualine.lua` (1,516 lines) into the plugin spec (468),
  `lualine/shared.lua` (489), and `lualine/components.lua` (700).
- Split `langs/markdown.lua` (1,335 lines) into the plugin spec (599) and
  `langs/markdown/keymaps.lua` (755, helpers + all 29 keymap registrations).
- Split `plugins/editor/neo-tree.lua` (1,296 lines) into the plugin spec (761)
  and `neo-tree/actions.lua` (589, constants, helpers, actions and highlights).
- Split `config/colorscheme_manager.lua` (1,230 lines) into the class (446)
  and `colorscheme_manager/themes.lua` (798, the 26-entry theme registry).
- Split keymaps and their helpers out of nine language modules (`angular`, `c`,
  `cpp`, `csv`, `lua`, `php`, `python`, `terraform`, `xml`) into
  `langs/<lang>/keymaps.lua`; all keymap counts are unchanged.
- Split the remaining eight >800-line Lua files into focused submodules
  (codecompanion, cmp, mini-align, core.keymaps, settings_manager, namespace,
  config.commands, dashboard). No Lua file is over 800 lines now.

### Removed
- Trim the default colorscheme registry from 31 to 5 curated themes
  (Catppuccin, TokyoNight, Rose Pine, Kanagawa, Gruvbox Material).
- Remove the duplicate `neotest-go` adapter; `neotest-golang` remains.
- Prune the 28 orphaned entries (themes, `neotest-go`, `lush.nvim`) from
  `lazy-lock.json`: 148 → 121 plugins. Warm headless startup median measured
  64.9 ms (12 runs).
- Consolidate Markdown rendering on `render-markdown.nvim`; remove the
  duplicate `markview.nvim` and `headlines.nvim` renderers and their keymaps.
- Prune `markview.nvim` and `headlines.nvim` from `lazy-lock.json`: 121 → 119 plugins.

## [1.1.1] - 2026-03-10

### Changed
- **versioning**: `core/version.lua` is now the single source of truth
- **init.lua**: reads version from `core/version.lua` via `dofile()` (was `settings.lua`)
- **settings.lua**: removed `version` field (was duplicated)
- **version.lua**: command registration deferred via `setup_commands()` guard

### Removed
- **settings.lua**: `version = "1.0.0"` field (duplicated source of truth)
## [1.1.0] - 2026-03-10

### Changed
- **lualine**: Refactored statusline — contextual `lang_runtime` component replaces
  hardcoded `python_version`, `node_version`, and `runtimes_component`
- **lualine**: Section B always visible (git branch or CWD fallback)
- **lualine**: Section X anchor pattern — `user_component` always last for clean X→Y separator
- **lualine**: `comp()` factory reduces per-component boilerplate from 6 lines to 1
- **platform**: `lua` runtime entry now prefers `luajit` over `lua`

### Fixed
- **lualine**: Separator glitch when section B empty (no git repo)
- **lualine**: Separator glitch between sections X→Y (no LSP attached)
- **lualine**: Missing diagnostics display (`sources`, `sections`, `colored` options)
- **lualine**: Missing space between powerline separator and filename
- **secrets**: `luac` 5.4 error — `attempt to assign to const variable 'line'` in for loop
- **hooks**: `pre-push` now prefers `luajit` over system `luac` for syntax checking

### Added
- **lualine**: `lang_runtime()` — icon + version for 17 languages, driven by platform registry
- **lualine**: `diag_summary()` — compact diagnostic count in section X
- **lualine**: `branch_or_cwd()` — always-visible section B with project dir fallback
- **lualine**: Elite LuaDoc annotations (`@class`, `@field`, `@param`, `@return`, `@nodiscard`)
- **platform**: `Platform:get_runtime_executable()` — resolve first available executable
- **platform**: `Platform.RUNTIME_EXECUTABLES` — exposed as public class property
- **versioning**: `lua/core/version.lua` — single source of truth for project version
- **versioning**: `CHANGELOG.md` — Keep a Changelog format
- **versioning**: `scripts/release.sh` — semi-automated release workflow
- **versioning**: SemVer strategy documented in README

## [1.0.0] - 2026-03-04

### Added
- Initial release
- **Core modules**: bootstrap, class, settings, platform, security, secrets, icons, logger, utils
- **Config layer**: settings_manager, plugin_manager, colorscheme_manager, commands
- **Plugin specs**: 35+ plugins across ai/, code/, editor/, ui/, tools/, misc/
- **Language modules**: 45+ languages with Treesitter, LSP, formatters, linters, DAP
- **User system**: Multi-user namespaces with hot-swap, CRUD, isolation
- **AI integration**: Copilot, Avante, CodeCompanion, Continue
- **Platform detection**: OS, architecture, SSH, WSL, Docker, Proxmox, VPS, GUI, runtimes
- **Security**: Sandbox loading, path validation, .env secrets with permission checks
- **CI**: GitHub Actions — lint, syntax check, startup test, auto-release

[Unreleased]: https://github.com/ca971/nvim-enterprise/compare/v1.1.1...HEAD
[1.1.1]: https://github.com/ca971/nvim-enterprise/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/ca971/nvim-enterprise/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/ca971/nvim-enterprise/releases/tag/v1.0.0
