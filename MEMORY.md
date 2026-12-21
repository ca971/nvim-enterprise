# MEMORY.md — mémoire de progression

Document vivant pour suivre l’état réel de Nvim Enterprise, les décisions, les
travaux terminés et ce qui reste ouvert. Il complète `AGENTS.md` (règles) et ne
doit contenir aucun secret.

**Dernière mise à jour :** 2026-12-22
**Dernier commit de code :** `277a1b2`
**Base documentaire :** `545f170` (PR #23)

## Mode d’emploi

- Lire `AGENTS.md`, puis ce fichier, au début d’une session.
- Après un lot fusionné : ajouter une ligne au journal, cocher/retirer l’élément
  du backlog lorsqu’il est traité, et mettre à jour les chiffres de la section
  « Photo actuelle ».
- Ne pas effacer les entrées du journal : préférer une nouvelle entrée datée.
- Indiquer clairement les décisions prises et les pistes seulement envisagées.
- Ne jamais inscrire de token, mot de passe ou contenu de `.env` ici.

## Photo actuelle

| Élément | Valeur |
| --- | --- |
| Version projet (`lua/core/version.lua`) | `1.1.1` |
| Neovim supporté | minimum `0.10.4`, testé aussi sur `0.13.0` |
| PR ouverte | aucune |
| Issue ouverte | aucune |
| Plugins collectés | 93 |
| Entrées `lazy-lock.json` | 92 |
| Langues supportées / activées | 59 / 9 (`git`, `json`, `lua`, `markdown`, `python`, `sh`, `vim`, `yaml`, `zsh`) |
| Thèmes dans le registre / exposés par défaut | 26 / 5 |
| Tests unitaires | 15 (`tests/run.lua`) |
| Checks requis sur `main` | 9 |
| Fichiers Lua | 194 |
| Lignes Lua | 70 980 |
| Lignes de commentaires Lua | 24 743 (34,9 %) |
| Plus gros fichier Lua | 798 lignes (`config/colorscheme_manager/themes.lua`) |
| Fichiers Lua > 800 lignes | 0 |

Chiffres établis le 2026-12-21, après la fusion de la PR #22.

### Validation de référence

```bash
bash tests/run.sh
luacheck lua tests --no-color --codes
MISE_LOCKED=1 mise exec -- stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
bash tests/integration.sh
```

Derniers résultats connus : 15 tests unitaires verts, luacheck 0 warning,
intégration verte avec 92 entrées de lock vérifiées, 93 plugins chargés et
0 warning de checkhealth. Le CI post-merge de la PR #22 est vert.

## Décisions structurantes

1. **Settings unique et cascade** : `lua/core/settings.lua` →
   `settings.lua` → `lua/users/<nom>/settings.lua`; les overrides utilisateur
   gagnent.
2. **Socle de langues minimal** : 9 langues activées par défaut, les 50 autres
   sont opt-in ; ne pas les réactiver sans demande.
3. **Dépendances reproductibles** : `lazy-lock.json` et `lazyvim.json` sont
   versionnés ; les actions et téléchargements CI sont épinglés (SHA de commit,
   SHA-256 des archives).
4. **Respect de `lsp.auto_install`** : le drapeau doit être honoré par Mason et
   `mason-nvim-dap` ; à `false`, aucune installation automatique d’outils LSP ne
   doit se produire. La valeur actuelle de `settings.lua` est `true`.
5. **Qualité exécutable** : hooks locaux + 9 checks requis sur `main`
   (`Lint & Validate`, `Lua Syntax Check`, `Neovim Startup` 0.10.4 et 0.13.0,
   `Core Tests` 0.10.4 et 0.13.0, `Plugin Integration`, `Platform Smoke (macOS)`,
   `Platform Smoke (Windows)`).
6. **Test d’intégration réel** : HOME temporaire, lock vérifié, 93 plugins
   chargés, checkhealth sans warning. C’est le garde-fou contre les erreurs de
   configuration/chargement.
7. **Multi-plateforme** : `tests/run.sh` et `tests/smoke.sh` tournent sur Linux,
   macOS et Windows ; la CI plateforme utilise Neovim 0.13.0.
8. **Sécurité** : `core/security.lua` valide les frontières de chemins et résout
   les liens symboliques ; ce n’est pas un sandbox OS. Aucun secret dans le
   dépôt, les logs ou les messages.
9. **Markdown consolidé** sur `render-markdown.nvim` (suppression de
   `markview.nvim` et `headlines.nvim`).
10. **Un seul adaptateur Go** : `neotest-golang` (suppression de `neotest-go`).
11. **Qualité de taille** : aucun fichier Lua > 800 lignes ; bannières ASCII et
    séparateurs décoratifs supprimés (11 617 lignes retirées). Commentaires
    utiles uniquement.
12. **Runner macOS** : `macos-15` remplace `macos-latest` (macOS 26) pour le job
    Platform Smoke. La file GitHub peut encore annuler un job après ~15 min ;
    relancer le job échoué plutôt que modifier le code.
13. **CI d’intégration robuste** : `apt-get update` est non bloquant, car un dépôt
    Microsoft externe peut échouer (403) sans empêcher l’installation Ubuntu de
    `ripgrep`/`fd`.
14. **Changements par PR** : `main` est protégée (strict, admins inclus) ; toute
    modification passe par une branche, une PR et la CI verte.
15. **Documentation et CHANGELOG** : tout changement notable est consigné dans
    `CHANGELOG.md` sous `[Unreleased]` ; les benchmarks sont mesurés.

## Travaux terminés

### Réorganisation récente (2026-12-21)

- Audit initial et durcissement CI : actions épinglées, permissions minimales,
  Dependabot, lock et `lazyvim.json` suivis (#3, #5, #6, #11).
- Harnais de tests : tests cœur headless (#4), matrice Neovim 0.10.4/0.13.0 (#10),
  luacheck réel (#11), intégration complète en HOME temporaire (#12),
  Platform Smoke macOS/Windows (#16).
- Performance et dépendances : chargement différé de LuaSnip/Telescope/dressing
  (#7), registre de thèmes réduit (#8), socle de langues ramené de 59 à 9 (#13),
  lock 118 → 92 entrées, plugins 119 → 93, score startup médian 66,5 → 56,2 ms.
- Qualité du code : suppression de 11 617 lignes décoratives (#14) ; commentaires
  43,9 % → 34,9 %.
- Découpage des gros fichiers : `core/utils` (#15), `lualine` (#17), `markdown`
  (#18), `neo-tree` (#19), `colorscheme_manager` (#20), neuf modules de langues
  (#21), puis les huit derniers gros fichiers (#22). **Aucun fichier Lua > 800
  lignes**.
- Sécurité et correctifs : frontière de `validate_path` et chemins symboliques
  (#3), `lsp.auto_install` réellement respecté (#12), `no-neck-pain`
  `colors.background` invalide (#13), valeurs `has_compiler`/`topiary` et code
  mort (#11).

### Sous-modules créés (état après PR #22)

| Façade / fichier | Sous-modules |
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

### Pull requests fusionnées

| PR | Titre |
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

## Reste à faire / pistes

Aucun chantier prioritaire n’est ouvert à la fin de la session du 2026-12-21.
Pistes non commencées, à ne pas entreprendre sans accord :

- **Dérive documentaire résiduelle** : le README a été synchronisé le
  2026-12-22 ; aligner encore `CONTRIBUTING.md` (toujours « 2 espaces »,
  ancien exemple `PluginManager.is_enabled`, comptages datés), `docs/ARCHITECTURE.md`
  (ancienne arborescence monolithique de `core/utils.lua`, langues « 45+ ») et
  `docs/HOOKS.md` (emplacement `.git/hooks` au lieu de `core.hooksPath`). Les
  `AGENTS.md` et le code font foi en attendant.
- **Couverture de tests** : ajouter des tests de façade pour les sous-modules
  extraits récemment (codecompanion, cmp, mini-align, settings_manager,
  namespace, dashboard, core/keymaps, commands). Les modules ont été chargés
  manuellement et l’intégration passe, mais certains n’ont pas de test dédié.
- **Plateformes** : macOS/Windows ne testent que Neovim 0.13.0 ; la matrice des
  versions 0.10.4/0.13.0 ne tourne que sous Ubuntu. Étendre si le budget CI le
  permet.
- **CI macOS** : la file GitHub annule encore parfois le job `Platform Smoke
  (macOS)` après ~15 min. Option à explorer : un autre label disponible, ou
  accepter le rerun. Ne pas supprimer le check requis pour contourner.
- **Dette diverse** : aucun TODO/FIXME fonctionnel identifié dans le code de
  production. Les occurrences restantes sont des noms de commandes/pickers
  volontaires (todo-comments, Trouble).

## Journal

### 2026-12-22 — README synchronisé avec l’architecture actuelle

- README remis à jour : structure modulaire et sous-modules, AI réelle
  (CodeCompanion, Avante, MCPHub), profils `default`/`jane`/`bly`, 9 langues par
  défaut, tableau des 59 langues, nouvelle section Validation & CI (15 tests
  cœur / intégration / smoke, 9 checks requis), benchmark post-découpage
  (médiane 52,8 ms sur 7 runs).
- Formulation `lsp.auto_install` corrigée dans `AGENTS.md` et `MEMORY.md` : le
  drapeau doit être honoré ; il vaut actuellement `true` dans `settings.lua`.

### 2026-12-21 — clôture du chantier de simplification

- 17 fichiers > 800 lignes ramenés sous 800 ; 11 sous-modules ajoutés dans les
  dernières PR (#21, #22).
- 0 fichier Lua > 800 lignes ; 194 fichiers, 70 980 lignes, commentaires 34,9 %.
- CI finalement verte après quelques annulations de file macOS ; bascule du label
  de `macos-latest` vers `macos-15`.
- Tests : 15 unitaires + intégration complète ; aucun warning luacheck.
- Ajout de `AGENTS.md` et de ce `MEMORY.md` pour rendre les règles et la
  progression durables.

### 2026-12-21 — simplification et tests

- Réduction du socle de langues par défaut de 59 à 9 (#13), nettoyage des bannières
  et séparateurs (#14), découpage de `core/utils.lua` en 7 modules (#15).
- Ajout des tests Platform Smoke macOS/Windows (#16) et des tests d’intégration
  frais (#12).
- Premiers découpages : `lualine` (#17), `markdown` (#18), `neo-tree` (#19),
  `colorscheme_manager` (#20), neuf modules de langues (#21), huit derniers
  fichiers (#22).
- Mesures clés : démarrage headless médian 56,2 ms (7 runs), 93 plugins, 92
  entrées de lock, 9 langues par défaut, commentaires 43,9 % → 34,9 %.
