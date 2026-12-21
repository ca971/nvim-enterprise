<div align="center">

# <img src="https://neovim.io/logos/neovim-mark.svg" width="42" height="42" alt="Neovim" /> Nvim Enterprise

**Enterprise-Grade · Multi-User · Cross-Platform · Ultra-Modular · High-Performance**

A meticulously engineered, production-ready Neovim framework
designed for professional developers and team environments.

<br/>

[![Neovim](https://img.shields.io/badge/Neovim-0.10.0%2B-57A143?style=for-the-badge&logo=neovim&logoColor=white)](https://neovim.io/)
[![Lua](https://img.shields.io/badge/Lua-5.4%20·%20OOP-2C2D72?style=for-the-badge&logo=lua&logoColor=white)](https://www.lua.org/)
[![License](https://img.shields.io/badge/License-MIT-F7DF1E?style=for-the-badge)](./LICENSE)
[![Platform](https://img.shields.io/badge/Platform-macOS%20·%20Linux%20·%20Windows%20·%20BSD%20·%20WSL-E95420?style=for-the-badge&logo=linux&logoColor=white)](#-cross-platform-support)
[![CI](https://img.shields.io/github/actions/workflow/status/ca971/nvim-enterprise/ci.yml?style=for-the-badge&label=CI&logo=githubactions&logoColor=white)](https://github.com/ca971/nvim-enterprise/actions)

[![Release](https://img.shields.io/github/v/release/ca971/nvim-enterprise?style=flat-square&logo=semanticrelease&logoColor=white&label=Latest)](https://github.com/ca971/nvim-enterprise/releases/latest)
[![Plugins](https://img.shields.io/badge/Plugins-93-blue?style=flat-square&logo=hackthebox&logoColor=white)](#-plugin-ecosystem)
[![Languages](https://img.shields.io/badge/Languages-59-purple?style=flat-square&logo=treesitter&logoColor=white)](#-language-support)
[![Startup](https://img.shields.io/badge/Startup-measured-ff6b6b?style=flat-square&logo=speedtest&logoColor=white)](#-performance-benchmarks)
[![Maintained](https://img.shields.io/badge/Status-Active-success?style=flat-square)](https://github.com/ca971/nvim-enterprise)
[![Changelog](https://img.shields.io/badge/Changelog-Keep%20a%20Changelog-E05735?style=flat-square)](./CHANGELOG.md)

<br/>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/ca971nvim.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/ca971nvim.png">
  <img src="assets/ca971nvim.png" alt="Nvim Enterprise — Dashboard" width="850" style="border-radius: 12px; border: 2px solid #30363d;">
</picture>

<br/><br/>

[Features](#-key-features) •
[Install](#-installation) •
[Commands](#%EF%B8%8F-enterprise-command-reference) •
[Languages](#-language-support) •
[AI](#-ai-integration) •
[Versioning](#-versioning--releases) •
[Wiki](https://github.com/ca971/nvim-enterprise/wiki)

</div>

---

## 📑 Table of Contents

<details>
<summary><strong>Click to expand</strong></summary>

- [💎 The Enterprise Edge](#-the-enterprise-edge)
- [✨ Core Philosophy](#-core-philosophy)
- [🚀 Key Features](#-key-features)
- [🌐 Cross-Platform Support](#-cross-platform-support)
- [📦 Requirements](#-requirements)
- [🔧 Installation](#-installation)
- [⚙️ Post-Installation Setup](#%EF%B8%8F-post-installation-setup)
- [⌨️ Enterprise Command Reference](#%EF%B8%8F-enterprise-command-reference)
- [🎛️ Configuration & Settings Engine](#%EF%B8%8F-configuration--settings-engine)
- [📁 Project Structure](#-project-structure)
- [🌍 Language Support](#-language-support)
- [🤖 AI Integration](#-ai-integration)
- [🗺️ Keymap Reference](#%EF%B8%8F-keymap-reference)
- [🛡️ Security model](#%EF%B8%8F-security-model)
- [⚡ Performance Benchmarks](#-performance-benchmarks)
- [🧪 Validation & CI](#-validation--ci)
- [📋 Versioning & Releases](#-versioning--releases)
- [🤝 Contributing](#-contributing)
- [📄 License](#-license)

</details>

---

## 💎 The Enterprise Edge

> **NvimEnterprise** isn't just another dotfile collection — it's a **structured ecosystem** built on
> corporate-grade engineering principles: modularity, security, scalability, and reproducibility.

Whether you're a solo developer optimizing your workflow, a team lead standardizing editor
configurations across engineers, or a sysadmin managing shared server environments —
**NvimEnterprise scales with your needs**.

```
┌──────────────────────────────────────────────────────────────────┐
│                     NvimEnterprise Stack                         │
├──────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────┐   ┌──────────┐  ┌──────────┐  ┌─────────────────┐  │
│  │  Users   │   │  Langs   │  │ Plugins  │  │       AI        │  │
│  │Namespace │   │ Modules  │  │ Registry │  │   Providers     │  │
│  │ default  │   │  59      │  │  93      │  │ CodeCompanion   │  │
│  │ jane     │   │ per-file │  │ per-file │  │ Avante·MCPHub   │  │
│  │ bly      │   │          │  │          │  │ 8 providers     │  │
│  └────┬─────┘   └────┬─────┘  └────┬─────┘  └──────┬──────────┘  │
│       │              │             │               │             │
│  ┌────▼──────────────▼─────────────▼───────────────▼──────────┐  │
│  │        Config Layer (Settings · Plugin · Colorscheme)      │  │
│  │   settings_manager · plugin_manager · colorscheme_mgr      │  │
│  └────────────────────────────┬───────────────────────────────┘  │
│                               │                                  │
│  ┌────────────────────────────▼───────────────────────────────┐  │
│  │       Core Engine (OOP / Class System / LuaJIT 5.1)        │  │
│  │  bootstrap · class · settings · platform · security · log  │  │
│  │  version (SemVer) · icons · health · utils                 │  │
│  └────────────────────────────┬───────────────────────────────┘  │
│                               │                                  │
│  ┌────────────────────────────▼───────────────────────────────┐  │
│  │            Neovim 0.10+ Runtime (Nightly OK)               │  │
│  └────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────┘
```

---

## ✨ Core Philosophy

| Principle | Description |
| :--- | :--- |
| 🛡️ **Secure** | Namespace validation, path checks and `pcall` isolation via `core/security.lua` (not an OS sandbox) |
| 👥 **Multi-User** | Fully isolated namespaces — per-user settings, keymaps, and plugins |
| ⚡ **Blazing Fast** | Lazy-loaded via event/cmd/ft triggers; measured warm headless startup is ~53ms on macOS with 93 installed plugins |
| 🧩 **Modular** | Atomic modules — one concern per file; large files split behind stable facades |
| 📈 **Scalable** | From a single laptop to fleet-wide deployment across teams and servers |
| 🌐 **Portable** | Automatic OS/environment detection via `core/platform.lua` |
| 📋 **Versioned** | SemVer tags, CHANGELOG, per-module `@version`, automated releases |

---

## 🚀 Key Features

<table>
<tr>
<td width="50%" valign="top">

### 🏗️ Architecture & OOP Foundation

- Full **class system** (`core/class.lua`) with inheritance, mixins, and type checking
- **Single `settings.lua`** to control the entire configuration
- **Deep-merge engine** — user overrides cascade cleanly
- **Bootstrap loader** (`core/bootstrap.lua`) — deterministic init sequence
- Protected module loading with structured error handling
- **SemVer versioning** with `core/version.lua` as single source of truth

</td>
<td width="50%" valign="top">

### 👥 Multi-User Namespace System

- Isolated configs in `lua/users/<name>/` (settings, keymaps, plugins)
- **Hot-swap** users at runtime — `:UserSwitch`
- **CRUD management** via `users/user_manager.lua`
- Namespace isolation (`users/namespace.lua`)
- Ships with `default`, `jane`, and `bly` example profiles

</td>
</tr>
<tr>
<td width="50%" valign="top">

### 🎨 Visual Design & UI/UX

- **5 curated colorschemes** — Catppuccin, TokyoNight, Rose Pine, Kanagawa, Gruvbox Material
- Runtime theme switching via `config/colorscheme_manager.lua`
- Powerline statusline (Lualine) with **contextual runtime detection**
- Rich dashboard (Snacks.nvim) with quick actions
- Noice.nvim + Dressing.nvim for premium UI overlays

</td>
<td width="50%" valign="top">

### 🔌 Plugin Ecosystem

- **93 installed plugins** — lazy-loaded, with per-feature toggles
- Per-plugin toggle from `settings.lua` via `config/plugin_manager.lua`
- Categorized: `ui/` · `editor/` · `code/` · `ai/` · `tools/` · `misc/`
- Optional **LazyVim Extras** integration
- Fully lazy-loaded — event/cmd/ft-based triggers

</td>
</tr>
<tr>
<td width="50%" valign="top">

### 🌍 Language Support

- **59 languages supported, 9 enabled by default** — opt-in activation
- Treesitter, LSP, linters, formatters, DAP per language
- One language module per language in `lua/langs/` (large modules may add `<lang>/keymaps.lua`)
- Template system (`langs/_template.lua`) for new languages

</td>
<td width="50%" valign="top">

### 🤖 AI Integration

- **2 AI plugins**: CodeCompanion · Avante — plus optional MCPHub for MCP tools
- Inline chat, code generation, refactoring
- API keys managed securely via environment variables
- **Telemetry-free** — nothing leaves your machine unless you opt in

</td>
</tr>
</table>

---

## 🌐 Cross-Platform Support

> Automatic detection via `core/platform.lua` — optimizations applied transparently.

| Platform | Status | Notes |
| :--- | :---: | :--- |
| 🍎 macOS | ✅ | Native + Homebrew toolchain |
| 🐧 Linux (Ubuntu, Fedora, Arch…) | ✅ | All major distros tested |
| 🪟 Windows | ✅ | PowerShell + scoop/choco |
| 🖥️ WSL / WSL2 | ✅ | Auto-detected, clipboard bridge |
| 😈 FreeBSD / OpenBSD | ✅ | BSD-specific path handling |
| 🐳 Docker / Containers | ✅ | Minimal mode available |
| 🔒 SSH Remote Sessions | ✅ | Reduced UI, clipboard over OSC52 |
| 🖼️ GUI (Neovide, nvim-qt) | ✅ | Font scaling, transparency, animations |

---

## 📦 Requirements

| Dependency | Version | Purpose | Required |
| :--- | :---: | :--- | :---: |
| [Neovim](https://neovim.io/) | `≥ 0.10` | Core editor runtime (Nightly recommended) | ✅ |
| [Git](https://git-scm.com/) | `≥ 2.30` | Plugin management and version control | ✅ |
| [Nerd Font](https://www.nerdfonts.com/) | v3.x | Icon rendering (e.g. JetBrainsMono NF) | ✅ |
| C Compiler | gcc / clang | Treesitter grammar compilation | ✅ |
| [ripgrep](https://github.com/BurntSushi/ripgrep) | `≥ 13.0` | Telescope live grep | ✅ |
| [fd](https://github.com/sharkdp/fd) | `≥ 8.0` | Telescope file finder | ⚠️ |
| [Node.js](https://nodejs.org/) | `≥ 18` | Some LSP servers and AI providers | ⚠️ |
| [Python 3](https://www.python.org/) | `≥ 3.10` | Python LSP and tooling | ⚠️ |

> CI runs the startup smoke and core tests against Neovim 0.10.4 and 0.13.0, plus a Platform Smoke on macOS and Windows. A separate integration job installs the locked plugin set in a fresh HOME, loads every plugin, and requires a clean checkhealth.

<details>
<summary><strong>📋 Quick install per platform</strong></summary>

**macOS** (Homebrew):
```bash
brew install neovim ripgrep fd git node python3
brew install --cask font-jetbrains-mono-nerd-font
```

**Ubuntu / Debian:**
```bash
sudo apt update && sudo apt install -y ripgrep fd-find git gcc curl
sudo snap install nvim --classic
```

**Arch Linux:**
```bash
sudo pacman -S neovim ripgrep fd git base-devel nodejs python
```

**Fedora:**
```bash
sudo dnf install neovim ripgrep fd-find git gcc nodejs python3
```

**Windows** (Scoop):
```powershell
scoop install neovim ripgrep fd git nodejs python
scoop bucket add nerd-fonts && scoop install JetBrainsMono-NF
```

</details>

---

## 🔧 Installation

### One-Line Install (macOS & Linux)

```bash
curl -fsSL https://raw.githubusercontent.com/ca971/nvim-enterprise/main/install.sh | bash
```

### Windows (PowerShell)

```powershell
git clone https://github.com/ca971/nvim-enterprise.git "$env:LOCALAPPDATA\nvim"
nvim
```

### Manual

```bash
# Backup existing config
for d in nvim; do
  for p in ~/.config/$d ~/.local/share/$d ~/.local/state/$d ~/.cache/$d; do
    [ -e "$p" ] && mv "$p" "${p}.bak"
  done
done

# Clone and launch
git clone https://github.com/ca971/nvim-enterprise.git ~/.config/nvim
nvim
```

> **First launch:** Lazy.nvim will auto-install all plugins. Wait for completion, then run `:NvimHealth`.

---

## ⚙️ Post-Installation Setup

| Step | Action | Description |
| :---: | :--- | :--- |
| 1 | *(automatic)* | Lazy.nvim installs all plugins on first launch |
| 2 | `:NvimHealth` | Verify environment and dependencies |
| 3 | `:TSUpdate` | Install/update Treesitter parsers |
| 4 | `:Mason` | Manage LSP servers, linters, formatters (auto-install is governed by `lsp.auto_install`) |
| 5 | `:NvimInfo` | Review full system overview |
| 6 | `:NvimCommands` | Explore all enterprise commands |

---

## ⌨️ Enterprise Command Reference

> Run `:NvimCommands` to open the interactive **Command Central** floating HUD.

<details open>
<summary><strong>🔍 Configuration & Information</strong></summary>

| Command | Description |
| :--- | :--- |
| `:NvimInfo` | Detailed summary — OS, environment, active user, AI status, runtimes |
| `:NvimVersion` | NvimEnterprise and Neovim version details |
| `:Version` | Quick version display notification |
| `:NvimHealth` | Comprehensive health check (`nvimenterprise/health.lua`) |
| `:NvimPerf` | Startup time profiling and per-plugin load statistics |
| `:NvimCommands` | Interactive floating Command Central HUD |
| `:NvimEditConfig` | Quick-jump to configuration root in Neo-tree |
| `:SystemInfo` | Platform detection details in floating window |

</details>

<details>
<summary><strong>👥 User Management</strong></summary>

| Command | Description |
| :--- | :--- |
| `:UserSwitch` | Hot-swap to a different user namespace without restarting |
| `:UserCreate` | Create a new isolated user namespace with scaffolding |
| `:UserDelete` | Remove an existing user namespace |
| `:UserEdit` | Open the current user's `settings.lua` |
| `:UserList` | List all available user namespaces |

</details>

<details>
<summary><strong>📦 Plugin & Language Management</strong></summary>

| Command | Description |
| :--- | :--- |
| `:NvimPlugins` | Open the Lazy.nvim plugin manager UI |
| `:NvimLanguages` | List available and enabled language modules |
| `:NvimExtras` | Browse and toggle LazyVim extras |
| `:ColorschemeSwitch` | Switch colorscheme at runtime with preview |

</details>

<details>
<summary><strong>🔒 Git & Protocol</strong></summary>

| Command | Description |
| :--- | :--- |
| `:NvimGitProtocol` | View or switch Git protocol (SSH ↔ HTTPS) |
| `:NvimGitConvert` | Bulk-convert plugin remotes to active protocol |

</details>

<details>
<summary><strong>🔐 AI & Secrets</strong></summary>

| Command | Description |
| :--- | :--- |
| `:AIStatus` | Show AI API keys status (masked) |
| `:AISecrets` | Alias for `:AIStatus` |
| `:AIReload` | Reload secrets from `.env` files and show status |

</details>

<details>
<summary><strong>🛠️ Maintenance & System</strong></summary>

| Command | Description |
| :--- | :--- |
| `:NvimRestart` | Hot-restart Neovim — apply changes without losing session |
| `:NvimLogView` | Open the structured log file |
| `:NvimLogClear` | Truncate and clear the framework log |

</details>

---

## 🎛️ Configuration & Settings Engine

NvimEnterprise uses a **single-file settings engine** with deep-merge inheritance:

```
core/settings.lua           ← Framework defaults (lowest priority)
    │
    ▼
settings.lua                ← Global user overrides
    │
    ▼
users/<name>/settings.lua   ← Per-user overrides (highest priority)
```

<details>
<summary><strong>📝 Example: User settings override</strong></summary>

```lua
-- lua/users/jane/settings.lua
return {
  ui = { colorscheme = "kanagawa", colorscheme_style = "wave" },
  editor = { tab_size = 4, wrap = true },
  languages = {
    enabled = { "lua", "python", "r", "julia", "sql", "json", "yaml", "markdown", "csv" },
  },
  ai = {
    enabled = true,
    provider = "claude",
    avante = { enabled = true, provider = "claude" },
  },
  plugins = {
    flash = { enabled = false },
    startuptime = { enabled = true },
  },
  lazyvim_extras = { enabled = false },
}
```

</details>

---

## 📁 Project Structure

> Every file has **one responsibility**. Every directory is a **logical domain**.
> Large modules keep a stable facade and delegate to focused submodules.

```text
~/.config/nvim/
├── init.lua                        # Entry point — bootstraps the framework
├── settings.lua                    # Global settings override (user-facing)
├── install.sh                      # One-line installer script
├── lazy-lock.json                  # Plugin version lockfile
├── lazyvim.json                    # LazyVim extras state
├── AGENTS.md                       # Project rulebook
├── MEMORY.md                       # Living progress and decision log
├── CHANGELOG.md                    # Release history (Keep a Changelog)
├── docs/                           # How-to, architecture and reference docs
├── tests/                          # Unit, integration and platform smoke tests
├── scripts/
│   └── release.sh                  # Semi-automated SemVer release workflow
│
└── lua/
    ├── config/                     # ── Configuration layer ──────────────
    │   ├── init.lua                #   Config module loader
    │   ├── colorscheme_manager.lua #   Runtime theme switching engine
    │   ├── colorscheme_manager/    #   themes.lua — 26-entry theme registry
    │   ├── commands.lua            #   Enterprise command entry point
    │   ├── commands/               #   info.lua — information commands
    │   ├── extras_browser.lua      #   LazyVim extras browser UI
    │   ├── lazy.lua                #   Lazy.nvim bootstrap & plugin loading
    │   ├── lazyvim_shim.lua        #   LazyVim compatibility layer
    │   ├── plugin_manager.lua      #   Per-plugin toggle engine
    │   ├── settings_manager.lua    #   Deep-merge settings engine
    │   └── settings_manager/       #   commands.lua — command-registration mixin
    │
    ├── core/                       # ── Framework engine (low-level) ─────
    │   ├── init.lua                #   Core module loader
    │   ├── bootstrap.lua           #   Deterministic init sequence
    │   ├── class.lua               #   OOP class system (inheritance, mixins)
    │   ├── version.lua             #   SemVer — single source of truth
    │   ├── settings.lua            #   Default settings & schema
    │   ├── options.lua             #   Neovim option presets
    │   ├── keymaps.lua             #   Keymap registry and public API
    │   ├── keymaps/                #   registrations.lua — general/plugin maps
    │   ├── mini-align-registry.lua #   Alignment preset registry
    │   ├── autocmds.lua            #   Auto-commands
    │   ├── icons.lua               #   Centralized icon/glyph registry
    │   ├── platform.lua            #   OS & environment detection
    │   ├── security.lua            #   Path validation (not a sandbox)
    │   ├── secrets.lua             #   Secure .env API key loader
    │   ├── logger.lua              #   Structured logging system
    │   ├── health.lua              #   Core health checks
    │   ├── utils.lua               #   Utility facade
    │   └── utils/                  #   tables, strings, files, runtime, icons, validation, misc
    │
    ├── langs/                      # ── Language modules (1 module = 1 lang) ─
    │   ├── _template.lua           #   Template for new languages
    │   ├── lua.lua                 #   Lua (also lua/keymaps.lua)
    │   ├── python.lua              #   Python (also python/keymaps.lua)
    │   ├── rust.lua                #   Rust
    │   ├── go.lua                  #   Go
    │   ├── typescript.lua          #   TypeScript / TSX
    │   ├── <lang>/keymaps.lua      #   Helpers + keymaps for 10 larger modules
    │   └── ...                     #   59 language modules
    │
    ├── plugins/                    # ── Plugin specs (categorized) ────────
    │   ├── init.lua                #   Plugin registry loader
    │   ├── ai/                     #   AI (codecompanion/, avante, mcphub)
    │   ├── code/                   #   Code (cmp/, conform, treesitter, dap, lint)
    │   ├── editor/                 #   Editor (telescope, neo-tree/, mini-align/, flash)
    │   ├── ui/                     #   UI (lualine/, dashboard/, bufferline, noice)
    │   ├── tools/                  #   Tools (lazygit, toggleterm)
    │   ├── misc/                   #   Misc (startuptime, wakatime)
    │   └── lazyvim_extras/         #   LazyVim extras integration
    │
    ├── users/                      # ── User namespace system ────────────
    │   ├── init.lua                #   User module loader
    │   ├── namespace.lua           #   Namespace isolation engine
    │   ├── namespace/              #   profiles.lua, templates.lua
    │   ├── user_manager.lua        #   CRUD operations for profiles
    │   ├── default/                #   Default user profile
    │   ├── jane/                   #   "Jane" example profile
    │   └── bly/                    #   "Bly" example profile
    │
    ├── snippets/                   #   Snippet sources
    ├── types.lua                   #   Shared LuaLS type definitions
    └── nvimenterprise/             #   Health check namespace
        └── health.lua              #   :checkhealth nvimenterprise
```

### Split modules behind stable facades

| Facade | Internal modules |
| :--- | :--- |
| `core/utils.lua` | `core/utils/{tables,strings,files,runtime,icons,validation,misc}.lua` |
| `core/keymaps.lua` | `core/keymaps/registrations.lua` |
| `config/colorscheme_manager.lua` | `colorscheme_manager/themes.lua` |
| `config/commands.lua` | `config/commands/info.lua` |
| `config/settings_manager.lua` | `settings_manager/commands.lua` |
| `plugins/ui/lualine.lua` | `lualine/shared.lua`, `lualine/components.lua` |
| `plugins/editor/neo-tree.lua` | `neo-tree/actions.lua` |
| `plugins/ui/dashboard.lua` | `dashboard/constants.lua`, `dashboard/system.lua` |
| `plugins/code/cmp.lua` | `cmp/helpers.lua` |
| `plugins/ai/codecompanion.lua` | `codecompanion/helpers.lua` |
| `plugins/editor/mini-align.lua` | `mini-align/core.lua`, `mini-align/commands.lua` |
| `users/namespace.lua` | `namespace/profiles.lua`, `namespace/templates.lua` |
| `langs/<lang>.lua` (10 modules) | `langs/<lang>/keymaps.lua` |

No Lua file exceeds **800 lines** (largest: 798).

---

## 🌍 Language Support

Each language is a self-contained module in `lua/langs/` providing Treesitter, LSP, linters,
formatters, and DAP configuration.

| Category | Languages | # |
| :--- | :--- | :---: |
| 🌐 **Web** | TypeScript · JavaScript · Angular · Vue · Svelte · Ember · HTML · CSS · Tailwind · Twig · Prisma | 11 |
| ⚙️ **Systems** | Rust · Go · C/C++ · Zig · CMake | 6 |
| 🐍 **Scripting** | Python · Ruby · PHP · Lua · Elixir · Erlang · Nushell | 7 |
| ☕ **JVM & .NET** | Java · Kotlin · Scala · Clojure · .NET (C#) | 5 |
| 🧮 **Data** | R · Julia · SQL · CSV | 4 |
| 📝 **Config** | JSON · YAML · TOML · XML · Markdown · Nix · Helm | 7 |
| 🏗️ **DevOps** | Docker · Terraform · Ansible · Git | 4 |
| λ **Functional** | Haskell · Elm · Gleam · Lean · OCaml | 5 |
| 🧩 **Additional** | Astro · Dart · Fish · Rego · Shell (sh) · Solidity · TeX · Thrift · Vim · Zsh | 10 |

> **Total: 59 languages** — Add new ones by copying `langs/_template.lua`.
> **9 enabled by default:** `git`, `json`, `lua`, `markdown`, `python`, `sh`,
> `vim`, `yaml`, `zsh`. Enable more in `settings.lua` → `languages.enabled`.

<details>
<summary><strong>Per-language capabilities</strong></summary>

| Capability | Description |
| :--- | :--- |
| 🌳 Treesitter | Syntax highlighting, text objects, folding |
| 🔧 LSP | IntelliSense, go-to-definition, hover, diagnostics |
| 🎨 Formatter | Auto-formatting on save via `conform.nvim` |
| 🔍 Linter | Real-time linting via `nvim-lint` |
| 🐛 DAP | Debug Adapter Protocol support |
| ✂️ Snippets | Language-specific code snippets |
| 🧪 Tests | Test runner integration |

</details>

---

## 🤖 AI Integration

AI is opt-in (`ai.enabled = false` by default). The current configuration ships
two complementary assistants plus an optional MCP tool hub in `plugins/ai/`.

| Component | Features | Provider support |
| :--- | :--- | :--- |
| 🔵 **CodeCompanion** | Chat · inline assist · actions · ghost-text through blink.cmp | Claude, OpenAI, Gemini, DeepSeek, Qwen, GLM, Kimi, Ollama |
| 🟣 **Avante** | AI chat sidebar · code generation · refactoring · provider switching | Claude, OpenAI, Gemini, DeepSeek, Qwen, GLM, Kimi, Ollama |
| 🔌 **MCPHub** | Optional MCP server manager and tool provider shared by CodeCompanion and Avante | MCP servers |

> 🔒 **Privacy first** — All AI is opt-in. No telemetry. API keys are read from
> environment variables (for example `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`,
> `GEMINI_API_KEY`, `DEEPSEEK_API_KEY`); Ollama is the local, key-free option.
> Activation is layered: `ai.enabled` → `ai.codecompanion.enabled` /
> `ai.avante.enabled` → `ai.inline.enabled`.

```lua
-- settings.lua (excerpt)
ai = {
  enabled = true,
  provider = "claude",
  codecompanion = { enabled = true, provider = "claude" },
  avante = { enabled = false, provider = "claude" },
  inline = { enabled = true, source = "codecompanion" },
  ollama = {
    url = "http://localhost:11434",
    chat_model = "qwen2.5-coder:7b",
    completion_model = "qwen2.5-coder:1.5b",
  },
}
```

---

## 🗺️ Keymap Reference

> **Leader:** `<Space>` — Press and wait for **Which-Key** to see all bindings.

| Prefix | Category | Examples | Description |
| :---: | :--- | :--- | :--- |
| `<leader>f` | Find | `ff` `fg` `fb` `fh` | Files · Grep · Buffers · Help |
| `<leader>g` | Git | `gg` `gc` `gb` `gd` | Status · Commits · Branches · Diff |
| `<leader>l` | LSP | `la` `ld` `lr` `lf` | Actions · Diagnostics · Rename · Format |
| `<leader>b` | Buffers | `bd` `bn` `bp` `bl` | Delete · Next · Previous · List |
| `<leader>w` | Windows | `wv` `ws` `wq` `w=` | Vsplit · Hsplit · Close · Equalize |
| `<leader>t` | Terminal | `tt` `tf` `th` `tv` | Toggle · Float · Horizontal · Vertical |
| `<leader>e` | Explorer | `e` | Toggle Neo-tree |
| `<leader>u` | User | `us` `uc` `ud` | Switch · Create · Delete |
| `<leader>n` | Nvim | `ni` `nc` `np` `nr` | Info · Commands · Perf · Restart |
| `<leader>x` | Trouble | `xx` `xd` `xw` | Toggle · Document · Workspace |
| `<leader>s` | Search | `ss` `sw` `sr` | Symbols · Word · Resume |

---

## 🛡️ Security model

| Layer | Mechanism |
| :--- | :--- |
| 🔒 Protected Loading | Every user module loaded via `pcall()` for error isolation (not an OS sandbox) |
| 📁 Path Validation | Helper checks paths beneath `stdpath("config")`; not an OS security boundary |
| 🚫 No Telemetry | Zero data leaves your machine unless you enable an AI provider |
| 🔑 Key Isolation | Secrets in environment variables, never in config or logs |
| 🛡️ Input Sanitization | Namespace names validated against directory traversal |
| 📝 Audit Logging | All framework events logged via `core/logger.lua` |

---

## 🧪 Validation & CI

Three validation layers are available locally:

| Suite | Command | Scope |
| :--- | :--- | :--- |
| Core tests | `bash tests/run.sh` | **15** dependency-free headless tests, no plugin loading, temp HOME + runtimepath |
| Plugin integration | `bash tests/integration.sh` | installed/locked plugin set, `Lazy! load all`, lock snapshot check, 93 plugins loaded, clean checkhealth |
| Platform smoke | `bash tests/smoke.sh` | isolated startup on macOS and Windows; plugin installation disabled |

The integration test requires network access plus `rg`, `fd` and `lazygit` and
runs in a temporary HOME. It verifies **92 lock entries** (the `lazy.nvim`
self-update is excluded), loads **93 plugins** and requires **0 health
warnings**. It is the reference guard for plugin/config changes.

`.github/workflows/ci.yml` runs on `main` pushes and pull requests:

| Check | Runner | What it validates |
| :--- | :--- | :--- |
| `Lint & Validate` | Ubuntu | StyLua on Lua/tests and backup-file hygiene |
| `Lua Syntax Check` | Ubuntu | LuaJIT syntax for every Lua file + `luacheck lua tests` |
| `Neovim Startup (v0.10.4)` / `(v0.13.0)` | Ubuntu | headless startup in a fresh HOME |
| `Core Tests (v0.10.4)` / `(v0.13.0)` | Ubuntu | `bash tests/run.sh` |
| `Plugin Integration` | Ubuntu, Neovim 0.13.0 | locked plugin install + full load + checkhealth |
| `Platform Smoke (macOS)` | `macos-15`, Neovim 0.13.0 | core tests + startup smoke |
| `Platform Smoke (Windows)` | `windows-latest`, Neovim 0.13.0 | core tests + startup smoke |

All **9 required checks** must be green before merging to `main`. The platform
smokes use Neovim 0.13.0; the version matrix 0.10.4/0.13.0 is run on Ubuntu.
See [AGENTS.md](AGENTS.md) for the complete rulebook and [MEMORY.md](MEMORY.md)
for current decisions and known follow-ups.

---

## ⚡ Performance Benchmarks

| Metric | Target | Typical |
| :--- | :---: | :---: |
| Headless startup (macOS, 7 runs) | — | 51–142 ms, median 52.8 ms (mean 65.8 ms) |
| Plugin count | — | 93 installed, 8 loaded before VeryLazy (headless) |
| Memory usage | < 100MB | ~60MB |
| LSP attach | < 500ms | ~200ms |

> Run `:NvimPerf` to profile your own setup.

---

## 📋 Versioning & Releases

NvimEnterprise follows **[Semantic Versioning (SemVer)](https://semver.org/)** with a dual-level
versioning strategy.

### Version Levels

| Level | Scope | Location | Example |
| :--- | :--- | :--- | :--- |
| **Project version** | Entire repository | `lua/core/version.lua` + Git tag | `v1.0.1` |
| **Module version** | Individual file | `---@version` in file header | `@version 2.2.0` |

### SemVer Rules

```
MAJOR.MINOR.PATCH[-pre]
  │     │     │     └─ Pre-release: alpha, beta, rc.1
  │     │     └─────── Patch: bug fix, refactor, docs, style
  │     └───────────── Minor: new feature, module, command
  └─────────────────── Major: breaking change, architecture shift
```

| Increment | When | Examples |
| :--- | :--- | :--- |
| `x.x.+1` PATCH | Fix, refactor, doc, typo | Fix lualine separator, add luadoc |
| `x.+1.0` MINOR | New module, plugin, command | Add `core/snippets.lua`, `:AIReload` |
| `+1.0.0` MAJOR | Breaking change | Refonte `core/settings` API |

### Commit Convention

```bash
# Format: type(scope): description
git commit -m "fix(lualine): separator glitch when no LSP"
git commit -m "feat(platform): expose runtime executable resolver"
git commit -m "docs(lualine): add elite luadoc annotations"
git commit -m "chore(hooks): prefer luajit in pre-push"
```

| Type | SemVer | Usage |
| :--- | :---: | :--- |
| `fix` | PATCH | Bug fix |
| `feat` | MINOR | New feature |
| `refactor` | PATCH | Code restructuring, no behavior change |
| `docs` | PATCH | Documentation only |
| `chore` | PATCH | Tooling, hooks, CI |
| `perf` | PATCH | Performance optimization |
| `style` | PATCH | Formatting (stylua) |
| `feat!` | MAJOR | Breaking change |

### Release Workflow

```bash
# Semi-automated release
./scripts/release.sh 1.0.1 "Lualine refactor + platform API"

# Manual steps (if preferred)
nvim lua/core/version.lua    # Update version numbers
nvim CHANGELOG.md            # Document changes
git add -A
git commit -m "release: v1.0.1 — Lualine refactor"
git tag -a v1.0.1 -m "v1.0.1 — Lualine refactor + platform API"
git push origin main
git push origin v1.0.1       # Triggers CI → GitHub Release
```

### Files

| File | Purpose |
| :--- | :--- |
| `lua/core/version.lua` | Single source of truth (read by `:Version` command) |
| `CHANGELOG.md` | Human-readable history ([Keep a Changelog](https://keepachangelog.com/)) |
| `scripts/release.sh` | Automated version bump + tag + push |
| `.github/workflows/ci.yml` | CI creates GitHub Release on `v*` tags |

---

## 🤝 Contributing

Contributions are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines,
[AGENTS.md](AGENTS.md) for the engineering rulebook and [MEMORY.md](MEMORY.md) for current state and decisions.

```bash
# Fork → Branch → Commit → Push → PR
git checkout -b feat/amazing-feature
git commit -m 'feat: add amazing feature'
git push origin feat/amazing-feature
```

| Contribution | How |
| :--- | :--- |
| Add a language | Copy `lua/langs/_template.lua` → `lua/langs/your-lang.lua` |
| Add a plugin | Create a file in `lua/plugins/<category>/` |
| Add a user profile | Create `lua/users/<name>/` following existing patterns |

---

## 📄 License

[MIT](./LICENSE) — free to use, modify, and distribute for personal, educational,
or commercial purposes.

---

<div align="center">

<img src="https://neovim.io/logos/neovim-mark.svg" width="24" height="24" alt="Neovim" />

**Crafted with ❤️ by [ca971](https://github.com/ca971) — Christian ACHILLE, for dev teams and enterprise.**

[⬆ Back to Top](#-nvim-enterprise)

[![Release](https://img.shields.io/github/v/release/ca971/nvim-enterprise?style=social&logo=github)](https://github.com/ca971/nvim-enterprise/releases/latest)
[![Stars](https://img.shields.io/github/stars/ca971/nvim-enterprise?style=social)](https://github.com/ca971/nvim-enterprise)
[![Issues](https://img.shields.io/github/issues/ca971/nvim-enterprise?style=social)](https://github.com/ca971/nvim-enterprise/issues)
[![Forks](https://img.shields.io/github/forks/ca971/nvim-enterprise?style=social)](https://github.com/ca971/nvim-enterprise/fork)

</div>
