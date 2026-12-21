# AGENTS.md — Le livre des règles de Nvim Enterprise

Ce fichier est le contrat de travail pour toute personne ou tout agent qui modifie
ce dépôt. Lire `MEMORY.md` avant de commencer, et le mettre à jour après un lot
fusionné.

Dernière revue : **2026-12-21**, commit de référence : **`277a1b2`**.

Dépôt local : `~/.config/nvim` — dépôt GitHub : `ca971/nvim-enterprise`.

## 1. Autorité et périmètre

- Les instructions système et utilisateur priment toujours sur ce document.
- Le dépôt canonique est `~/.config/nvim`. Le dépôt `~/dotfiles` est hors
  périmètre : ne pas le modifier.
- `main` est protégée et doit rester releasable en permanence.
- Toute modification passe par une branche et une pull request. Ne jamais pousser
  directement sur `main`, ne jamais réécrire son historique, ne jamais contourner
  les checks requis.
- Les rapports et descriptions de PR sont rédigés en français. Les commits
  suivent Conventional Commits, avec un sujet en anglais (voir §7).
- En cas de divergence entre un document et le code : les tests, la CI, les hooks
  et le code exécuté font foi. Corriger la documentation au passage.

Documents de référence :

- `README.md` : utilisation, architecture, commandes, benchmarks.
- `CONTRIBUTING.md` : guide contributeur (contient encore quelques exemples
  historiques erronés, voir « Dérive documentaire » dans `MEMORY.md`).
- `docs/ADDING_LANGUAGE.md`, `docs/ADDING_PLUGIN.md` : ajout de fonctionnalités.
- `docs/VERSIONING.md`, `docs/RELEASE_GUIDE.md`, `docs/HOOKS.md`.
- `CHANGELOG.md` : source des changements publiés.

## 2. Architecture : où va chaque chose

```text
init.lua                 point d'entrée et bootstrap
settings.lua             overrides globaux de l'utilisateur
lua/core/                moteur : bootstrap, settings, platform, sécurité, utils, icônes, keymaps
lua/config/              couche d'orchestration : plugin manager, settings manager, couleurs, commandes
lua/langs/<lang>.lua     un module de langue ; éventuellement lua/langs/<lang>/*.lua pour ses helpers
lua/plugins/<domaine>/   specs lazy.nvim par domaine (ai, code, editor, ui, tools, misc)
lua/users/               gestion multi-utilisateurs et namespaces
lua/plugins/ui/          statut, dashboard, bufferline, notifications
tests/                   tests unitaires, intégration et smoke
docs/                    documentation de référence
scripts/                 outillage, dont release.sh
```

Principes structurants :

- Une responsabilité par module. Les gros fichiers sont découpés en sous-modules
  avec une façade stable.
- **Aucun fichier Lua ne doit dépasser 800 lignes.** Le maximum actuel est 798.
  Si une fonctionnalité fait grandir un fichier, extraire un sous-module avant.
- Les sous-modules sont exposés par `require` explicite. Ne pas créer de global.
- Pour un sous-module qui alimente une façade existante, conserver les exports :
  - `lua/core/utils.lua` reste la façade de `lua/core/utils/{tables,strings,files,runtime,icons,validation,misc}.lua` ;
  - `lua/core/keymaps.lua` charge `core/keymaps/registrations.lua` ;
  - `lua/config/commands.lua` charge `config/commands/info.lua` ;
  - `lua/config/settings_manager.lua` charge `settings_manager/commands.lua` ;
  - `lua/config/colorscheme_manager.lua` charge `colorscheme_manager/themes.lua` ;
  - `lua/plugins/ui/lualine.lua` utilise `lualine/shared.lua` et `lualine/components.lua` ;
  - `lua/plugins/editor/neo-tree.lua` utilise `neo-tree/actions.lua` ;
  - `lua/plugins/ui/dashboard.lua` utilise `dashboard/constants.lua` et `dashboard/system.lua` ;
  - `lua/plugins/code/cmp.lua` utilise `cmp/helpers.lua` ;
  - `lua/plugins/ai/codecompanion.lua` utilise `codecompanion/helpers.lua` ;
  - `lua/plugins/editor/mini-align.lua` utilise `mini-align/core.lua` et `mini-align/commands.lua` ;
  - `lua/users/namespace.lua` utilise `namespace/profiles.lua` et `namespace/templates.lua` ;
  - neuf modules de langue utilisent `lua/langs/<lang>/keymaps.lua`.
- Les commentaires sont utiles mais concis. Ne pas rajouter de bannières ASCII,
  de séparateurs décoratifs ni de blocs de documentation redondants.
- Ne pas recréer un fichier monolithique en agrégeant des sous-modules.

## 3. Conventions de code

Les règles réellement imposées par StyLua et luacheck :

- Indentation par **tabulations**, largeur calculée 2, largeur de ligne 120
  (`stylua.toml`). Ne pas suivre l'ancien exemple de CONTRIBUTING qui parle de
  deux espaces.
- Chaînes en guillemets doubles (`AutoPreferDouble`), parenthèses d'appel
  toujours présentes.
- Nommage : `snake_case` pour variables/fonctions, `PascalCase` pour classes.
- LuaDoc pour les API publiques : `---@param`, `---@return`, `---@class`,
  `---@field` ; les annotations `---@private` et `---@nodiscard` sont encouragées.
- Pas de variable globale implicite. `luacheck` utilise `std = "lua51+luajit"` et
  autorise `vim`, `Snacks`, `MiniAlign` (`.luacheckrc`).
- Pour toute dépendance externe optionnelle, utiliser un `require` protégé par
  `pcall` et prévoir un fallback.
- Les gardes de fonctionnalité se font avec `core.settings` :
  `settings:is_plugin_enabled("nom")` ou `settings:is_language_enabled("lang")`.
  En l'absence de settings chargés, utiliser la forme `settings_ok, settings = pcall(...)`.
  L'ancien exemple `PluginManager.is_enabled(...)` de `CONTRIBUTING.md` est
  obsolète.
- Les modules de plugin/language retournent `{}` (no-op) quand la fonctionnalité
  est désactivée.
- Ne pas charger un plugin par `require` au moment de la collecte des specs : les
  dépendances lourdes sont chargées paresseusement (callback, `config`, events).
- Pas de **commentaire-décor** ni de code mort ; supprimer réellement plutôt que
  commenter.
- Préférer les fonctions locales pour les helpers internes. Si un sous-module a
  besoin de l'état de sa façade, passer cet état explicitement (par exemple
  `return function(M)` ou un mixin `function(Class)`), comme pour `utils`,
  `core.keymaps` et `settings_manager`.

## 4. Configuration : règles de comportement

- Cascade de settings : `lua/core/settings.lua` (défauts) → `settings.lua` global
  → `lua/users/<nom>/settings.lua`. L'utilisateur gagne toujours.
- Les langues activées par défaut sont volontairement peu nombreuses : **9**
  (`git`, `json`, `lua`, `markdown`, `python`, `sh`, `vim`, `yaml`, `zsh`), sur
  59 modules supportés. Les autres sont opt-in. Ne pas réactiver les 50 autres
  sans demande explicite.
- 93 specs de plugins sont collectées ; `lazy-lock.json` contient 92 entrées
  (le plugin local dashboard n'est pas verrouillé). `lazy-lock.json` et
  `lazyvim.json` sont suivis.
- Toute modification de dépendance doit être intentionnelle et validée par le
  test d'intégration, qui vérifie le lock et charge tous les plugins.
- `lsp.auto_install` pilote Mason et `mason-nvim-dap` : quand il vaut `false`,
  aucune installation automatique de serveurs/outils ne doit se produire ; la
  valeur actuelle de `settings.lua` est `true`. Le drapeau doit toujours être
  honoré, sans installation cachée quand il est désactivé.
- Le rendu Markdown est consolidé sur `render-markdown.nvim` ; ne pas réintroduire
  `markview.nvim` ou `headlines.nvim`.
- `neotest-golang` est l'unique adaptateur Go ; ne pas réintroduire `neotest-go`.
- Ne pas réintroduire de thème ou plugin supprimé sans demande et sans mise à jour
  du CHANGELOG, du lock et des tests concernés.
- Le registre interne des thèmes contient 26 entrées ; la configuration par
  défaut expose 5 thèmes. Le test des thèmes vérifie le nombre 26 : le mettre à
  jour si le registre change.
- Un utilisateur peut surcharger ses réglages, mais ne pas écrire de données
  privées d'utilisateur dans les fichiers versionnés (`lua/users/*/.meta.json` est
  ignoré).
- Pas de télémétrie, pas de secrets dans les fichiers, logs ou messages. Les
  secrets vivent dans l'environnement et `.env` est ignoré par Git.

## 5. Tests et validation

Depuis la racine du dépôt :

```bash
bash tests/run.sh
luacheck lua tests --no-color --codes
MISE_LOCKED=1 mise exec -- stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
git diff --check
bash tests/integration.sh
```

- `tests/run.sh` : tests cœur sans plugins, **15 tests** actuellement. Il crée un
  HOME temporaire et ajoute le dépôt au runtimepath.
- `tests/integration.sh` : test réseau plus long (~30–50 s), avec HOME temporaire.
  Il vérifie le snapshot du lock, les 92 entrées (auto-update de `lazy.nvim`
  exclue), installe les plugins, exécute `Lazy! load all`, exige 93 plugins
  chargés et `checkhealth nvimenterprise` sans warning. Prérequis : `rg`, `fd`,
  `lazygit`, réseau et une vraie couleur de terminal.
- `tests/smoke.sh` : démarrage headless dans une copie isolée de la config, avec
  installation de plugins désactivée.
- Le test d'intégration est le garde-fou contre les régressions de chargement de
  plugin et les erreurs de configuration au démarrage. Ne pas le considérer comme
  optionnel.
- Tout lot doit être vérifié avec au minimum tests unitaires + luacheck, et avec
  l'intégration dès que le chargement des plugins, `settings.lua`,
  `lazy-lock.json` ou un module de config est touché.
- Les benchmarks/claims de README ou CHANGELOG doivent être mesurés, pas
  estimés.
- Ne pas modifier les tests pour les faire passer sans raison valable.

## 6. CI et protection de branche

`.github/workflows/ci.yml` exécute :

- `Lint & Validate` : StyLua sur `lua/`, `tests/run.lua`, `tests/integration.lua`
  et absence de fichiers de sauvegarde.
- `Lua Syntax Check` : syntaxe LuaJIT + `luacheck lua tests`.
- `Neovim Startup (v0.10.4)` et `Neovim Startup (v0.13.0)` : démarrage headless
  dans un HOME vierge.
- `Core Tests (v0.10.4)` et `Core Tests (v0.13.0)` : `tests/run.sh`.
- `Plugin Integration` : Ubuntu, Neovim 0.13.0, `tests/integration.sh`.
- `Platform Smoke (macOS)` (runner `macos-15`) et `Platform Smoke (Windows)`
  (Neovim 0.13.0) : `tests/run.sh` + `tests/smoke.sh`.
- `Version Consistency` et `Create Release` uniquement sur les tags `v*`.

Ce sont les **9 checks requis** de `main` (`strict` activé, protection
appliquée aux administrateurs). Une PR ne se fusionne qu'après tous les checks
verts.

Autres règles CI :

- Les actions sont épinglées par SHA complet ; les téléchargements d'outils sont
  vérifiés par SHA-256. Conserver cette politique.
- Le droit par défaut du workflow est en lecture seule ; seule la release a des
  droits d'écriture.
- Ne pas ajouter de secret ou de clé dans le workflow.
- `apt-get update` est volontairement non bloquant dans le job d'intégration (le
  dépôt Microsoft externe peut renvoyer une erreur sans bloquer l'installation
  Ubuntu de `ripgrep`/`fd`).
- Les runners GitHub macOS peuvent annuler un job resté en file ~15 min malgré
  `timeout-minutes: 30` (limite de disponibilité de la plateforme). Dans ce cas,
  relancer uniquement les jobs échoués (`gh run rerun <id> --failed`) et ne pas
  modifier le code pour ce faux échec.

## 7. Git, hooks et PR

- Les hooks actifs viennent de `git config core.hooksPath` =
  `~/.config/git/hooks` (hors dépôt) et lisent `.githooks.conf`.
- Le pre-commit contrôle entre autres : marqueurs de debug, fichiers temporaires,
  taille des fichiers, secrets, conflits, StyLua, syntaxe Lua, shellcheck,
  JSON/YAML, espaces finaux, fichiers `.env`.
- Le commit-msg exige Conventional Commits et vérifie le sujet et le corps.
  Types utilisés : `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`,
  `build`, `ci`, `chore`, `revert`, `release`. La casse impérative est attendue
  dans le sujet.
- **Ne jamais utiliser `--no-verify`** sauf urgence explicite mainteneur.
- Faux positif connu du hook global : son motif de détection PHP correspond aussi
  à un identifiant local nommé `add` suivi d'une parenthèse. Si cela arrive,
  renommer le helper (par exemple `append_env`) plutôt que de contourner le hook.
- Le hook de pre-push refuse les commits WIP et vérifie syntaxe + format.
- Correction du dépôt après un merge distant :
  `gh pr merge <n> --merge --delete-branch`, puis sur `main` récupérer la branche
  distante. Le `git fetch` vers `refs/remotes/origin/main` peut échouer juste
  après la suppression de la branche distante : relancer exactement la même
  commande, puis `git merge --ff-only refs/remotes/origin/main`.
- Push si SSH échoue :

```bash
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null GIT_TERMINAL_PROMPT=0 \
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' \
  push https://github.com/ca971/nvim-enterprise.git HEAD:refs/heads/<branche>
```

- Un lancement local de Neovim peut modifier `lazy-lock.json` (self-update ou
  extras). Vérifier `git status` avant chaque commit et ne jamais committer une
  dérive de lock sans lien avec le lot.
- `lazy-lock.json` ne doit pas être édité à la main pour camoufler une
  dépendance : modifier la spec puis re-générer et valider l'intégration.
- Mettre à jour `CHANGELOG.md` sous `## [Unreleased]` pour tout changement
  notable (comportement, perf mesurée, CI, sécurité). Garder les chiffres exacts.

## 8. Checklists d'extension

### Nouvelle langue

1. Partir de `lua/langs/_template.lua` et respecter le garde
   `settings:is_language_enabled`.
2. Retourner une liste de specs lazy.nvim ; séparer les keymaps/helpers dans
   `lua/langs/<lang>/keymaps.lua` si le module devient volumineux.
3. Ajouter le module ; le laisser opt-in par défaut sauf demande explicite.
4. Ajouter les outils Mason/LSP/formatter/linter sans installer automatiquement
   si `lsp.auto_install` est désactivé.
5. Tester langue activée + `:NvimHealth` + intégration. Le test des langues par
   défaut vérifie que les 9 modules existent.

### Nouveau plugin

1. Choisir le dossier de domaine (`ai`, `code`, `editor`, `ui`, `tools`, `misc`).
2. Ajouter un garde `settings:is_plugin_enabled` et un défaut dans
   `settings.lua`.
3. Choisir un déclencheur lazy (event/cmd/ft/keys) et éviter les `require` de
   plugins pendant la collecte.
4. Ajouter les dépendances verrouillées nécessaires, puis `Lazy sync` et
   l'intégration.
5. Documenter les keymaps avec `desc` et mettre à jour README/CHANGELOG si
   pertinent.

### Nouvel utilisateur / namespace

- Les namespaces sont gérés par `users/user_manager.lua` et
  `users/namespace.lua`; les profils sont dans `users/namespace/profiles.lua`,
  les templates dans `users/namespace/templates.lua`.
- Ne pas écrire de données privées ou de secrets dans les namespaces.
- Utiliser `:UserCreate`, `:UserSwitch`, `:UserDelete` plutôt que de fabriquer
  les dossiers à la main.

### Nouveau sous-module

- Garder la façade `require(...)` et ses exports compatibles.
- Exporter explicitement les fonctions/valeurs nécessaires ; pas de globals.
- Ajouter un test de façade si le module est un point d'entrée significatif.
- Vérifier les tailles : aucun fichier > 800 lignes.

## 9. Sécurité

- En cas de doute sur un chemin, utiliser `core/security.lua` et ses validations
  de frontière ; ne pas prétendre que c'est un sandbox OS.
- Les `pcall` protègent l'utilisateur contre les erreurs de plugin, pas contre
  un attaquant.
- Ne pas journaliser de secrets, de tokens ni de contenu de `.env`.
- Ne pas committer `.env`, `.env.*`, `secrets/`, `*.secret`, `*.keys`,
  `secret.lua`, `local.lua`.
- Toute modification de sécurité ou de validation de chemin exige une revue
  explicite et une mise à jour du CHANGELOG.

## 10. Pièges connus et discipline de travail

- Toujours lire un fichier avant de l'éditer ; ne pas écraser un travail en cours.
- Préférer des patchs ciblés et de petits lots cohérents ; lancer les tests après
  chaque lot.
- Un job CI vert localement n'est pas une garantie : surveiller le run GitHub
  après le push, puis le run post-merge sur `main`.
- Les PR sont en français ; les messages de commit sont en anglais.
- Le dépôt `~/dotfiles` est hors périmètre. Les hooks globaux sont dans
  `~/.config/git/hooks`, pas dans `.git/hooks`.
- `tests/integration.sh` et `tests/smoke.sh` travaillent dans des HOME
  temporaires : ne pas remplacer ce mécanisme par des écritures dans le vrai HOME.
- La CI et les hooks locaux peuvent signaler des faux positifs de debug markers ;
  corriger le code ou le nom du helper, pas le hook sans demande.

## 11. Définition de « terminé »

- Le comportement demandé est implémenté, sans régression connue.
- Tests unitaires, luacheck, StyLua, `git diff --check` sont verts ; l'intégration
  est verte si le chargement des plugins/config est concerné.
- Aucun fichier Lua > 800 lignes ajouté ou aggravé ; documentation et CHANGELOG
  sont à jour.
- Le commit respecte Conventional Commits et a passé les hooks.
- La PR a tous ses checks requis verts ; le run post-merge est vérifié.
- `MEMORY.md` est mis à jour avec ce qui a été fait, les décisions prises et le
  reste éventuel.
