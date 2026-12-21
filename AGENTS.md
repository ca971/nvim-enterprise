# AGENTS.md — The Nvim Enterprise Rulebook

This file is the working contract for anyone or any agent modifying this
repository. Read `MEMORY.md` before starting, and update it after a merged batch.

Last review: **2026-12-22**, code reference: **`277a1b2`**.

Local repository: `~/.config/nvim` — GitHub repository: `ca971/nvim-enterprise`.

All repository files, docs, commit messages and GitHub text (issues, PR titles,
PR descriptions, review comments) must be written in English. Conversation with
the user may be in French.

## 1. Authority and scope

- System and user instructions always take precedence over this document.
- The canonical repository is `~/.config/nvim`. The `~/dotfiles` repository is
  out of scope: do not modify it.
- `main` is protected and must stay releasable at all times.
- Every change goes through a branch and a pull request. Never push directly to
  `main`, never rewrite its history and never bypass required checks.
- If documentation and code disagree, tests, CI, hooks and executable code are
  authoritative. Fix the documentation along the way.

Reference documents:

- `README.md`: usage, architecture, commands and benchmarks.
- `CONTRIBUTING.md`: contributor guide (it still contains a few outdated
  examples; see "Documentation drift" in `MEMORY.md`).
- `docs/ADDING_LANGUAGE.md`, `docs/ADDING_PLUGIN.md`: adding features.
- `docs/VERSIONING.md`, `docs/RELEASE_GUIDE.md`, `docs/HOOKS.md`.
- `CHANGELOG.md`: record of published changes.

## 2. Architecture: where each thing belongs

```text
init.lua                 entry point and bootstrap
settings.lua             global user overrides
lua/core/                engine: bootstrap, settings, platform, security, utils, icons, keymaps
lua/config/              orchestration: plugin manager, settings manager, colorschemes, commands
lua/langs/<lang>.lua     one language module; optional lua/langs/<lang>/*.lua helpers
lua/plugins/<domain>/    lazy.nvim specs by domain (ai, code, editor, ui, tools, misc)
lua/users/               multi-user namespaces
lua/plugins/ui/          statusline, dashboard, bufferline, notifications
tests/                   unit, integration and smoke tests
docs/                    reference documentation
scripts/                 tooling, including release.sh
```

Structural principles:

- One responsibility per module. Large files are split into submodules behind
  a stable facade.
- **No Lua file may exceed 800 lines.** The current maximum is 798. If a feature
  grows a file, extract a submodule first.
- Submodules are exposed through explicit `require`. Do not create globals.
- For a submodule that backs an existing facade, preserve its exports:
  - `lua/core/utils.lua` stays the facade for `lua/core/utils/{tables,strings,files,runtime,icons,validation,misc}.lua`;
  - `lua/core/keymaps.lua` loads `core/keymaps/registrations.lua`;
  - `lua/config/commands.lua` loads `config/commands/info.lua`;
  - `lua/config/settings_manager.lua` loads `settings_manager/commands.lua`;
  - `lua/config/colorscheme_manager.lua` loads `colorscheme_manager/themes.lua`;
  - `lua/plugins/ui/lualine.lua` uses `lualine/shared.lua` and `lualine/components.lua`;
  - `lua/plugins/editor/neo-tree.lua` uses `neo-tree/actions.lua`;
  - `lua/plugins/ui/dashboard.lua` uses `dashboard/constants.lua` and `dashboard/system.lua`;
  - `lua/plugins/code/cmp.lua` uses `cmp/helpers.lua`;
  - `lua/plugins/ai/codecompanion.lua` uses `codecompanion/helpers.lua`;
  - `lua/plugins/editor/mini-align.lua` uses `mini-align/core.lua` and `mini-align/commands.lua`;
  - `lua/users/namespace.lua` uses `namespace/profiles.lua` and `namespace/templates.lua`;
  - nine language modules use `lua/langs/<lang>/keymaps.lua`.
- Comments are useful but concise. Do not add ASCII banners, decorative
  separators or redundant documentation blocks.
- Do not recreate a monolith by aggregating the submodules back into one file.

## 3. Coding conventions

Rules actually enforced by StyLua and luacheck:

- Indentation uses **tabs**, calculated width 2, line width 120 (`stylua.toml`).
  Do not follow the old two-space example in CONTRIBUTING.
- Double-quoted strings (`AutoPreferDouble`), always include call parentheses.
- Naming: `snake_case` for variables/functions, `PascalCase` for classes.
- LuaDoc for public APIs: `---@param`, `---@return`, `---@class`, `---@field`;
  `---@private` and `---@nodiscard` annotations are encouraged.
- No implicit globals. `luacheck` uses `std = "lua51+luajit"` and allows `vim`,
  `Snacks`, `MiniAlign` (`.luacheckrc`).
- For any optional external dependency, use a `pcall`-protected `require` and
  provide a fallback.
- Feature guards use `core.settings`:
  `settings:is_plugin_enabled("name")` or `settings:is_language_enabled("lang")`.
  If settings are not loaded yet, use the
  `settings_ok, settings = pcall(...)` pattern. The old
  `PluginManager.is_enabled(...)` example in `CONTRIBUTING.md` is obsolete.
- Plugin and language modules return `{}` (a no-op) when the feature is disabled.
- Do not `require` a plugin during spec collection: heavy dependencies load
  lazily through callbacks, `config` or events.
- No **decorative comments** or dead code; delete instead of commenting out.
- Prefer local functions for internal helpers. If a submodule needs the state
  of its facade, pass that state explicitly (for example
  `return function(M)` or a `function(Class)` mixin), as done for `utils`,
  `core.keymaps` and `settings_manager`.

## 4. Configuration: behavioural rules

- Settings cascade: `lua/core/settings.lua` (defaults) → global `settings.lua` →
  `lua/users/<name>/settings.lua`. User overrides always win.
- Few languages are enabled by default: **9** (`git`, `json`, `lua`, `markdown`,
  `python`, `sh`, `vim`, `yaml`, `zsh`) out of 59 supported modules. The others
  are opt-in. Do not re-enable the other 50 without an explicit request.
- 93 plugin specs are collected; `lazy-lock.json` has 92 entries (the local
  dashboard plugin is not locked). `lazy-lock.json` and `lazyvim.json` are
  tracked.
- Every dependency change must be intentional and validated by the integration
  test, which checks the lock and loads every plugin.
- `lsp.auto_install` controls Mason and `mason-nvim-dap`: when it is `false`, no
  LSP/tool servers may be installed automatically; its current value in
  `settings.lua` is `true`. The flag must always be respected, with no hidden
  installation when disabled.
- Markdown rendering is consolidated on `render-markdown.nvim`; do not
  reintroduce `markview.nvim` or `headlines.nvim`.
- `neotest-golang` is the only Go adapter; do not reintroduce `neotest-go`.
- Do not reintroduce a removed theme or plugin without a request and without
  updating CHANGELOG, the lock and the relevant tests.
- The internal theme registry contains 26 entries; the default configuration
  exposes 5 themes. The theme test asserts the count 26: update it if the
  registry changes.
- A user can override settings, but never write private user data into tracked
  files (`lua/users/*/.meta.json` is ignored).
- No telemetry, no secrets in files, logs or messages. Secrets live in the
  environment and `.env` is ignored by Git.

## 5. Tests and validation

From the repository root:

```bash
bash tests/run.sh
luacheck lua tests --no-color --codes
MISE_LOCKED=1 mise exec -- stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
git diff --check
bash tests/integration.sh
```

- `tests/run.sh`: plugin-free core tests, currently **15 tests**. It creates a
  temporary HOME and adds the repository to the runtimepath.
- `tests/integration.sh`: longer network test (~30–50 s) with a temporary HOME.
  It checks the lock snapshot, its 92 entries (`lazy.nvim` auto-update
  excluded), installs the plugins, runs `Lazy! load all`, requires 93 loaded
  plugins and a clean `checkhealth nvimenterprise`. Prerequisites: `rg`, `fd`,
  `lazygit`, network and a real-color terminal.
- `tests/smoke.sh`: isolated headless startup from a copy of the config with
  plugin installation disabled.
- The integration test is the safety net against plugin-loading regressions and
  configuration errors at startup. Do not treat it as optional.
- Every batch must be checked with at least the unit tests and luacheck, plus the
  integration test whenever plugin loading, `settings.lua`, `lazy-lock.json` or
  a config module is touched.
- README/CHANGELOG benchmarks and claims must be measured, not estimated.
- Do not alter tests to make them pass without a valid reason.

## 6. CI and branch protection

`.github/workflows/ci.yml` runs:

- `Lint & Validate`: StyLua on `lua/`, `tests/run.lua`, `tests/integration.lua`
  and a backup-file check.
- `Lua Syntax Check`: LuaJIT syntax plus `luacheck lua tests`.
- `Neovim Startup (v0.10.4)` and `Neovim Startup (v0.13.0)`: headless startup
  in a fresh HOME.
- `Core Tests (v0.10.4)` and `Core Tests (v0.13.0)`: `tests/run.sh`.
- `Plugin Integration`: Ubuntu, Neovim 0.13.0, `tests/integration.sh`.
- `Platform Smoke (macOS)` (`macos-15` runner) and `Platform Smoke (Windows)`
  (Neovim 0.13.0): `tests/run.sh` + `tests/smoke.sh`.
- `Version Consistency` and `Create Release`: only on `v*` tags.

These are the **9 required checks** on `main` (`strict` enabled, enforcement
applies to administrators). A PR may merge only after every check is green.

Other CI rules:

- Actions are pinned by full commit SHA; tool downloads are checked with SHA-256.
  Keep this policy.
- The workflow default token permission is read-only; only the release job has
  write access.
- Do not add secrets or keys to workflows.
- `apt-get update` is intentionally non-blocking in the integration job (an
  external Microsoft apt repository can fail without blocking Ubuntu package
  installation of `ripgrep`/`fd`).
- GitHub macOS runners can cancel a job queued for ~15 minutes despite
  `timeout-minutes: 30` (platform capacity limitation). In that case, rerun only
  the failed jobs (`gh run rerun <id> --failed`) and do not change code for this
  false failure.

## 7. Git, hooks and PRs

- Active hooks come from `git config core.hooksPath` = `~/.config/git/hooks`
  (outside the repository) and read `.githooks.conf`.
- The pre-commit hook checks, among other things: debug markers, temporary files,
  file size, secrets, conflicts, StyLua, Lua syntax, shellcheck, JSON/YAML,
  trailing whitespace and `.env` files.
- commit-msg requires Conventional Commits and validates subject and body. Types:
  `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`,
  `chore`, `revert`, `release`. The subject should use imperative mood.
- **Never use `--no-verify`** except for an explicit maintainer emergency.
- Known false positive in the global hook: its PHP dump detector also matches a
  local identifier named `add` followed by a parenthesis. If that happens,
  rename the helper (for example to `append_env`) instead of bypassing the hook.
- The pre-push hook rejects WIP commits and checks syntax and formatting.
- Syncing the checkout after a remote merge:
  `gh pr merge <n> --merge --delete-branch`, then fetch the remote branch on
  `main`. The `git fetch` for `refs/remotes/origin/main` can fail right after
  the remote branch deletion: rerun the exact same command, then
  `git merge --ff-only refs/remotes/origin/main`.
- Fallback push if SSH fails:

```bash
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null GIT_TERMINAL_PROMPT=0 \
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' \
  push https://github.com/ca971/nvim-enterprise.git HEAD:refs/heads/<branch>
```

- A local Neovim launch can modify `lazy-lock.json` (self-update or extras).
  Check `git status` before every commit and never commit a lock drift unrelated
  to the batch.
- Do not edit `lazy-lock.json` by hand to hide a dependency: change the spec,
  regenerate, then validate with integration.
- Update `CHANGELOG.md` under `## [Unreleased]` for every notable change
  (behaviour, measured performance, CI, security). Keep numbers exact.

## 8. Extension checklists

### New language

1. Start from `lua/langs/_template.lua` and respect the
   `settings:is_language_enabled` guard.
2. Return a list of lazy.nvim specs; move keymaps/helpers to
   `lua/langs/<lang>/keymaps.lua` when the module grows.
3. Add the module; keep it opt-in by default unless explicitly requested.
4. Add Mason/LSP/formatter/linter tools without auto-installing when
   `lsp.auto_install` is disabled.
5. Test the enabled language, `:NvimHealth` and the integration suite. The
   default-language test verifies that the 9 modules exist.

### New plugin

1. Choose the domain folder (`ai`, `code`, `editor`, `ui`, `tools`, `misc`).
2. Add a `settings:is_plugin_enabled` guard and a default in `settings.lua`.
3. Choose a lazy trigger (event/cmd/ft/keys) and avoid requiring plugins during
   spec collection.
4. Add the required locked dependencies, then run `Lazy sync` and integration.
5. Document keymaps with `desc` and update README/CHANGELOG when relevant.

### New user / namespace

- Namespaces are managed by `users/user_manager.lua` and
  `users/namespace.lua`; profiles live in `users/namespace/profiles.lua`,
  templates in `users/namespace/templates.lua`.
- Do not write private data or secrets into namespaces.
- Use `:UserCreate`, `:UserSwitch`, `:UserDelete` instead of creating folders by
  hand.

### New submodule

- Keep the `require(...)` facade and its exports compatible.
- Explicitly export the needed functions/values; no globals.
- Add a facade test when the module is a significant entry point.
- Check sizes: no file may exceed 800 lines.

## 9. Security

- When in doubt about a path, use `core/security.lua` and its boundary
  validation; do not claim it is an OS sandbox.
- `pcall` protects the user from plugin errors, not from an attacker.
- Never log secrets, tokens or `.env` contents.
- Never commit `.env`, `.env.*`, `secrets/`, `*.secret`, `*.keys`, `secret.lua`
  or `local.lua`.
- Any security or path-validation change requires explicit review and a CHANGELOG
  update.

## 10. Known traps and working discipline

- Always read a file before editing it; never overwrite ongoing work.
- Prefer targeted patches and small coherent batches; run tests after each batch.
- A locally green CI job is not a guarantee: watch the GitHub run after pushing,
  then the post-merge run on `main`.
- Repository files, commit messages and GitHub-facing text are in English; the
  conversation with the user may be in French.
- The `~/dotfiles` repository is out of scope. Global hooks live in
  `~/.config/git/hooks`, not in `.git/hooks`.
- `tests/integration.sh` and `tests/smoke.sh` use temporary HOME directories;
  never replace that mechanism with writes to the real HOME.
- CI and local hooks may report debug-marker false positives; fix the code or
  the helper name, not the hook, without a request.

## 11. Definition of done

- The requested behaviour is implemented without known regressions.
- Unit tests, luacheck, StyLua and `git diff --check` are green; integration is
  green when plugin/config loading is involved.
- No Lua file > 800 lines has been added or made worse; documentation and
  CHANGELOG are current.
- The commit follows Conventional Commits and passed the hooks.
- The PR has all required checks green; the post-merge run has been verified.
- `MEMORY.md` is updated with what was done, decisions made and any remaining
  work.
