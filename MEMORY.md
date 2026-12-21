# MEMORY.md — progress memory

Living document tracking the real state of Nvim Enterprise, its decisions,
completed work and open topics. It complements `AGENTS.md` (the rules) and must
never contain secrets.

**Last updated:** 2026-12-22
**Last code commit:** `277a1b2`
**Documentation baseline:** `c136073` (PR #24)

## How to use this file

- Read `AGENTS.md`, then this file, at the start of a session.
- After a merged batch, add a journal line, tick/remove the backlog item when it
  is handled, and update the numbers in "Current snapshot".
- Do not erase journal entries: prefer a new dated entry.
- Clearly distinguish decisions made from ideas that are only being considered.
- Never write tokens, passwords or `.env` contents here.

## Current snapshot

| Item | Value |
| --- | --- |
| Project version (`lua/core/version.lua`) | `1.1.1` |
| Supported Neovim | minimum `0.10.4`, also tested on `0.13.0` |
| Open PR | none |
| Open issue | none |
| Plugins collected | 93 |
| `lazy-lock.json` entries | 92 |
| Supported / enabled languages | 59 / 9 (`git`, `json`, `lua`, `markdown`, `python`, `sh`, `vim`, `yaml`, `zsh`) |
| Themes in registry / exposed by default | 26 / 5 |
| Unit tests | 15 (`tests/run.lua`) |
| Required checks on `main` | 9 |
| Lua files | 194 |
| Lua lines | 70,980 |
| Lua comment lines | 24,743 (34.9%) |
| Largest Lua file | 798 lines (`config/colorscheme_manager/themes.lua`) |
| Lua files > 800 lines | 0 |

Figures established on 2026-12-21 after the merge of PR #22.

### Reference validation

```bash
bash tests/run.sh
luacheck lua tests --no-color --codes
MISE_LOCKED=1 mise exec -- stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
bash tests/integration.sh
```

Known latest results: 15 unit tests green, luacheck 0 warnings, integration
green with 92 lock entries verified, 93 plugins loaded and 0 checkhealth
warnings. The post-merge CI for PR #22 is green.

## Structural decisions

1. **Single settings cascade**: `lua/core/settings.lua` → `settings.lua` →
   `lua/users/<name>/settings.lua`; user overrides win.
2. **Minimal default language set**: 9 languages enabled by default, the other
   50 are opt-in; do not re-enable them without a request.
3. **Reproducible dependencies**: `lazy-lock.json` and `lazyvim.json` are
   tracked; CI actions and downloads are pinned (commit SHA, archive SHA-256).
4. **`lsp.auto_install` is honored**: Mason and `mason-nvim-dap` must not install
   LSP tools automatically when the flag is `false`. Its current value in
   `settings.lua` is `true`.
5. **Executable quality gate**: local hooks plus 9 required checks on `main`
   (`Lint & Validate`, `Lua Syntax Check`, `Neovim Startup` 0.10.4 and 0.13.0,
   `Core Tests` 0.10.4 and 0.13.0, `Plugin Integration`, `Platform Smoke (macOS)`,
   `Platform Smoke (Windows)`).
6. **Real integration test**: temporary HOME, lock snapshot check, 93 loaded
   plugins, clean checkhealth. It is the safety net against configuration and
   loading errors.
7. **Cross-platform**: `tests/run.sh` and `tests/smoke.sh` run on Linux, macOS
   and Windows; the platform CI uses Neovim 0.13.0.
8. **Security**: `core/security.lua` validates path boundaries and resolves
   symlinks; this is not an OS sandbox. No secrets in the repository, logs or
   notifications.
9. **Markdown consolidation**: `render-markdown.nvim` only (removed
   `markview.nvim` and `headlines.nvim`).
10. **One Go test adapter**: `neotest-golang` only (removed `neotest-go`).
11. **Size budget**: no Lua file over 800 lines; ASCII banners and decorative
    separators were removed (11,617 lines deleted). Keep comments useful only.
12. **macOS runner**: `macos-15` replaces `macos-latest` (macOS 26) for the
    Platform Smoke job. The GitHub queue can still cancel a job after ~15 min;
    rerun the failed job rather than changing code.
13. **Resilient integration CI**: `apt-get update` is non-blocking because an
    external Microsoft repository can fail (403) without preventing Ubuntu from
    installing `ripgrep`/`fd`.
14. **Changes via PR**: `main` is protected (strict, administrators included);
    every change goes through a branch, a PR and green CI.
15. **Documentation and CHANGELOG**: record every notable change under
    `[Unreleased]` in `CHANGELOG.md`; benchmarks are measured.

## Completed work

### Recent refactor (2026-12-21)

- Initial audit and CI hardening: pinned actions, minimal permissions,
  Dependabot, tracked lock and `lazyvim.json` (#3, #5, #6, #11).
- Test harness: headless core tests (#4), Neovim 0.10.4/0.13.0 matrix (#10), real
  luacheck (#11), full integration in a temporary HOME (#12), macOS/Windows
  Platform Smoke (#16).
- Performance and dependencies: deferred LuaSnip/Telescope/dressing loading
  (#7), smaller theme registry (#8), default languages reduced from 59 to 9
  (#13), lock 118 → 92 entries, plugins 119 → 93, median startup score
  66.5 → 56.2 ms.
- Code quality: removed 11,617 decorative lines (#14); comments 43.9% → 34.9%.
- Large-file split: `core/utils` (#15), `lualine` (#17), `markdown` (#18),
  `neo-tree` (#19), `colorscheme_manager` (#20), nine language modules (#21),
  then the remaining eight large files (#22). **No Lua file over 800 lines.**
- Security and fixes: `validate_path` boundary handling and symlinks (#3),
  `lsp.auto_install` actually enforced (#12), invalid `no-neck-pain`
  `colors.background` (#13), missing `has_compiler`/`topiary` values and dead
  code (#11).

### Submodules created (state after PR #22)

| Facade / file | Submodules |
| --- | --- |
| `core/utils.lua` | `core/utils/{tables,strings,files,runtime,icons,validation,misc}.lua` |
| `core/keymaps.lua` | `core/keymaps/registrations.lua` |
| `config/commands.lua` | `config/commands/info.lua` |
| `config/settings_manager.lua` | `config/settings_manager/commands.lua` |
| `config/colorscheme_manager.lua` | `config/colorscheme_manager/themes.lua` |
| `plugins/ui/lualine.lua` | `lualine/shared.lua`, `lualine/components.lua` |
| `plugins/editor/neo-tree.lua` | `neo-tree/actions.lua` |
| `plugins/ui/dashboard.lua` | `dashboard/constants.lua`, `dashboard/system.lua` |
| `plugins/code/cmp.lua` | `cmp/helpers.lua` |
| `plugins/ai/codecompanion.lua` | `codecompanion/helpers.lua` |
| `plugins/editor/mini-align.lua` | `mini-align/core.lua`, `mini-align/commands.lua` |
| `users/namespace.lua` | `namespace/profiles.lua`, `namespace/templates.lua` |
| `langs/{angular,c,cpp,csv,lua,php,python,terraform,xml}.lua` | `langs/<lang>/keymaps.lua` |
| `langs/markdown.lua` | `langs/markdown/keymaps.lua` |

### Merged pull requests

| PR | Title |
| ---: | --- |
| #1 | docs: add project documentation |
| #2 | chore(nvim): consolidate pending local improvements |
| #3 | fix(nvim): make plugin resolution reproducible and health accurate |
| #4 | test(ci): add headless core test harness |
| #5 | ci: harden workflow actions and dependency integrity |
| #6 | chore(deps): bump softprops/action-gh-release from 2.6.2 to 3.0.6 |
| #7 | perf: defer LuaSnip, dressing and Telescope startup requires |
| #8 | chore: trim colorscheme catalog and duplicate Go test adapter |
| #9 | refactor(markdown): keep render-markdown as the only inline renderer |
| #10 | test(ci): run core tests and startup on Neovim 0.10.4 and 0.13.0 |
| #11 | fix(ci): enforce real luacheck analysis |
| #12 | test(ci): add fresh-HOME plugin integration suite |
| #13 | chore(config): reduce default enabled languages to a core set |
| #14 | refactor: trim decorative comment banners across Lua modules |
| #15 | refactor(core): split utils into focused submodules |
| #16 | test(ci): add macOS and Windows platform smoke |
| #17 | refactor(ui): split lualine into shared helpers and component modules |
| #18 | refactor(markdown): split keymaps and helpers into a module |
| #19 | refactor(neo-tree): split actions and highlights into a module |
| #20 | refactor(colorscheme): split theme registry into a data module |
| #21 | refactor(langs): split keymaps out of large language modules |
| #22 | refactor: split the remaining eight large Lua files |
| #23 | docs: add AGENTS rulebook and project memory |
| #24 | docs: refresh README for the current modular configuration |

## Remaining work / ideas

No priority work is open at the end of the 2026-12-22 session. Unexplored ideas
should not be started without agreement:

- **Residual documentation drift**: the README was synchronized on 2026-12-22;
  still align `CONTRIBUTING.md` (still says "2 spaces", old
  `PluginManager.is_enabled` example, dated counts), `docs/ARCHITECTURE.md`
  (old monolithic `core/utils.lua` layout, "45+" languages) and `docs/HOOKS.md`
  (`.git/hooks` location instead of `core.hooksPath`). `AGENTS.md` and code are
  authoritative in the meantime.
- **Test coverage**: add facade tests for the recently extracted submodules
  (codecompanion, cmp, mini-align, settings_manager, namespace, dashboard,
  core/keymaps, commands). The modules were loaded manually and integration
  passes, but some have no dedicated test.
- **Platforms**: macOS/Windows only test Neovim 0.13.0; the 0.10.4/0.13.0
  matrix runs on Ubuntu only. Extend if CI budget allows.
- **macOS CI**: the GitHub queue still sometimes cancels `Platform Smoke (macOS)`
  after ~15 min. Options: try another available label or accept a rerun. Do not
  remove the required check to bypass it.
- **Other backlog**: no functional TODO/FIXME is known in production code. The
  remaining occurrences are intentional command/picker names (todo-comments,
  Trouble).

## Journal

### 2026-12-22 — English-only project documentation

- Translated `AGENTS.md` and `MEMORY.md` to English.
- Translated the remaining French source comments and dashboard date labels to
  English; no accented French text remains in the repository. The working
  conversation with the user may remain French.
- Finalized the post-README wording for `lsp.auto_install`: it is a conditional
  flag, currently `true` in `settings.lua`.

### 2026-12-22 — README synchronized with the current architecture

- README refreshed: modular structure and submodules, actual AI components
  (CodeCompanion, Avante, MCPHub), `default`/`jane`/`bly` profiles, 9 default
  languages, complete 59-language table, a Validation & CI section (15 core
  tests / integration / smoke, 9 required checks), post-split benchmark
  (median 52.8 ms over 7 runs).
- Fixed the `lsp.auto_install` wording in `AGENTS.md` and `MEMORY.md`: the flag
  must be honored; its current value in `settings.lua` is `true`.

### 2026-12-21 — end of the simplification project

- 17 files over 800 lines brought below 800; 11 submodules added in the last PRs
  (#21, #22).
- 0 Lua files > 800 lines; 194 files, 70,980 lines, 34.9% comments.
- CI finally green after several macOS queue cancellations; runner label switched
  from `macos-latest` to `macos-15`.
- Tests: 15 unit tests + full integration; no luacheck warnings.
- Added `AGENTS.md` and this `MEMORY.md` to make the rules and progress durable.

### 2026-12-21 — simplification and tests

- Default language set reduced from 59 to 9 (#13), banner/separator cleanup
  (#14), `core/utils.lua` split into 7 modules (#15).
- Added Platform Smoke tests for macOS/Windows (#16) and fresh integration tests
  (#12).
- First splits: `lualine` (#17), `markdown` (#18), `neo-tree` (#19),
  `colorscheme_manager` (#20), nine language modules (#21), remaining eight files
  (#22).
- Key measurements: headless startup median 56.2 ms (7 runs), 93 plugins, 92 lock
  entries, 9 default languages, comments 43.9% → 34.9%.
