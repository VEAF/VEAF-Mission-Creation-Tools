# <a id="en"></a>[![VEAF-logo]][VEAF website] Mission Creation Tools

> 🇫🇷 [Lire ce document en français](#fr)

[![Badge-Discord]][VEAF Discord]
![Badge-Wakatime]

Complete toolkit for creating dynamic [DCS World][DCS] missions using VEAF Lua scripts and automation tools.

**License:** [MIT](LICENSE.md) | **Version:** see [CHANGELOG.md](CHANGELOG.md)

---

## With an AI assistant

Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode or Cherry Studio can build and edit VEAF missions for you.
To install the tools and connect the assistant, run in PowerShell — or let Codex, OpenCode, Antigravity or Claude Code run it; Claude Desktop in chat mode cannot:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\VEAF\tools" | Out-Null
Set-Location "$env:USERPROFILE\VEAF\tools"
Invoke-WebRequest https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/download/published-latest/veaf-tools-updater.exe -OutFile veaf-tools-updater.exe -UseBasicParsing
.\veaf-tools-updater.exe
.\veaf-tools.exe ai-setup
```

Then restart the assistant and ask it to "create a mission": everything it needs ships with the tools.
Details: [Install the AI assistant](doc/mission-maker/AI_ASSISTANT_INSTALL.en.md).

---

## Documentation

Choose the guide that matches your role:

| Role | Guide | Description |
|------|-------|-------------|
| **Player / Pilot** | [Pilot Guide](doc/pilot/README.en.md) | F10 menus, marker commands, assets, combat zones, the website map and radio |
| **Mission Maker** | [Mission Maker Guide](doc/mission-maker/README.en.md) | Install, configure, build — all scripts documented |
| **Developer** | [Developer Guide](doc/developer/README.en.md) | Architecture, build pipeline, quality gates, contributing |

### Detailed References

| Reference | Description |
|-----------|-------------|
| [Lua API Reference](doc/LUA_API_REFERENCE.en.md) | Full API for the Lua runtime modules |
| [CLI Reference](doc/CLI_REFERENCE.en.md) | `veaf-tools.exe` — every command, its arguments and every option |
| [Updater & release tools](doc/TOOLS_REFERENCE.en.md) | `veaf-tools-updater.exe` and `veaf-build`: install, update, publish |
| [Testing Guide](doc/TESTING.en.md) | Lua unit test suite, CI/CD pipeline |
| [Roadmap](doc/ROADMAP.en.md) | Planned features and known limitations |

---

## Quick Start

### Players and Pilots

You're in a mission that uses VEAF scripts. Open the F10 map, place a marker, and type a command (e.g. `_spawn unit, name T-80UD` or `_cas`). See the [Pilot Guide](doc/pilot/README.en.md) for all available commands.

### Mission Makers

> **The `.\` is required.** The default Windows terminal is PowerShell, which does not search the current directory — on purpose.
> `cmd.exe` accepts both forms, so `.\` works everywhere.
> See [PowerShell or Command Prompt?](doc/mission-maker/GUIDE.en.md#powershell-vs-cmd).

```powershell
# 1. Download veaf-tools-updater.exe from the GitHub release page and run it:
.\veaf-tools-updater.exe
# → installs veaf-tools.exe and all VEAF scripts in the current folder
```

Then, depending on your starting point:

**To see every feature in game first**, play the [v6 demo mission](https://github.com/VEAF/VEAF-Demo-Mission-v6/blob/main/README.en.md): a guided tour leads you through all of them.

**You already have a VEAF mission folder** (or created one with `mission prepare`):
```powershell
.\veaf-tools.exe mission build
```

**You only have a `.miz` file:**
```powershell
.\veaf-tools.exe mission prepare .
# → creates mission.yaml (the module choice) and the folder structure
.\veaf-tools.exe mission extract my-mission.miz
# → edit mission.yaml to enable the modules you want
.\veaf-tools.exe mission build
```

Full workflow: [Mission Maker Guide](doc/mission-maker/README.en.md)

### Developers

```powershell
# Setup
poetry install --with build

# Build
poetry run veaf-build build --version <version>

# Test
poetry run test-lua

# Publish
poetry run veaf-build publish --version <version>
```

Full reference: [Developer Guide](doc/developer/README.en.md)

---

## About

VEAF Mission Creation Tools is a hybrid **Lua + Python** system:

- **Runtime** (`src/scripts/veaf/`) — 50+ Lua modules loaded inside DCS missions, providing spawning, asset management, mission types, radio menus, and more
- **Design-time** (`src/python/veaf-tools/`) — Python CLI (`veaf-tools.exe`) for manipulating `.miz` files: normalizing, injecting weather/waypoints/radio presets/aircraft groups
- **Release pipeline** (`veaf-build` CLI) — compiles Lua, builds EXE files, publishes to GitHub

## How It Works

```mermaid
flowchart LR
    A["Base .miz<br/>(DCS Editor)"] -->|veaf-tools mission extract| B["Mission folder<br/>(src/ + mission.yaml)"]
    B --- C["published/<br/>(VEAF scripts)"]
    B -->|veaf-tools mission build| D[".miz ready to fly"]
    D -->|DCS loads| E["50+ Lua modules active"]
    E -->|Players use| F["F10 markers · Radio menus"]
```

1. **Extract** — Create a base mission in DCS Editor and extract it into version-controllable source files (`src/mission/`, `src/scripts/`)
2. **Configure** — `mission.yaml` declares active modules; `published/` provides the VEAF Lua scripts
3. **Build** — `veaf-tools mission build` assembles everything (mission data, VEAF scripts, triggers) into a final `.miz`
4. **Runtime** — DCS loads the `.miz` and executes the VEAF Lua framework; players interact via F10

---

## Community & Support

- [VEAF Discord][VEAF Discord] — real-time help
- [VEAF Website][VEAF website]
- [GitHub Issues][GitHub] — bug reports
- [Support the project][Zip on coff.ee]

---

# <a id="fr"></a>[![VEAF-logo]][VEAF website] Outils de création de missions

> 🇫🇷 **Français** | 🇬🇧 [English](#en)

## Avec un assistant IA

Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode ou Cherry Studio peuvent construire et modifier des missions VEAF pour vous.
Pour installer les outils et brancher l'assistant, lancez dans PowerShell — ou laissez Codex, OpenCode, Antigravity ou Claude Code le faire ; Claude Desktop en mode chat ne le peut pas :

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\VEAF\outils" | Out-Null
Set-Location "$env:USERPROFILE\VEAF\outils"
Invoke-WebRequest https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/download/published-latest/veaf-tools-updater.exe -OutFile veaf-tools-updater.exe -UseBasicParsing
.\veaf-tools-updater.exe
.\veaf-tools.exe ai-setup
```

Relancez ensuite l'assistant et demandez-lui de « créer une mission » : tout ce dont il a besoin est livré avec les outils.
Détails : [Installer l'assistant IA](doc/mission-maker/AI_ASSISTANT_INSTALL.md).

## À propos

Ensemble complet d'outils pour créer des missions [DCS World][DCS] dynamiques avec les scripts Lua VEAF.

- **Runtime** (`src/scripts/veaf/`) — plus de 50 modules Lua s'exécutant dans DCS : spawning, assets, menus radio, zones de combat, météo, et plus
- **Design-time** (`src/python/veaf-tools/`) — CLI Python (`veaf-tools.exe`) pour manipuler les fichiers `.miz`
- **Pipeline de release** (`veaf-build` CLI) — compilation Lua, build EXE, publication GitHub

## Principe de fonctionnement

```mermaid
flowchart LR
    A[".miz de base<br/>(Éditeur DCS)"] -->|veaf-tools mission extract| B["Dossier mission<br/>(src/ + mission.yaml)"]
    B --- C["published/<br/>(scripts VEAF)"]
    B -->|veaf-tools mission build| D[".miz prêt à voler"]
    D -->|DCS charge| E["plus de 50 modules Lua actifs"]
    E -->|Les joueurs utilisent| F["Marqueurs F10 · Menus radio"]
```

1. **Extract** — Créez une mission de base dans l'éditeur DCS et extrayez-la en fichiers source versionnables (`src/mission/`, `src/scripts/`)
2. **Configure** — `mission.yaml` déclare les modules actifs ; `published/` fournit les scripts Lua VEAF
3. **Build** — `veaf-tools mission build` assemble tout (données mission, scripts VEAF, triggers) en un `.miz` final
4. **Runtime** — DCS charge le `.miz` et exécute le framework Lua VEAF ; les joueurs interagissent via F10

---

## Documentation

Choisissez le guide correspondant à votre rôle :

| Rôle | Guide | Description |
|------|-------|-------------|
| **Joueur / Pilote** | [Guide du pilote](doc/pilot/README.md) | Menus F10, commandes marqueurs, assets, zones de combat, carte et radio du site |
| **Créateur de missions** | [Guide créateur de missions](doc/mission-maker/README.md) | Installation, configuration, build — tous les scripts documentés |
| **Développeur** | [Guide du développeur](doc/developer/README.md) | Architecture, pipeline de build, qualité, contribution |

### Références détaillées

| Référence | Description |
|-----------|-------------|
| [Référence API Lua](doc/LUA_API_REFERENCE.md) | API complète des modules Lua runtime |
| [Référence CLI](doc/CLI_REFERENCE.md) | `veaf-tools.exe` — toutes les commandes, leurs arguments et toutes leurs options |
| [Mise à jour & publication](doc/TOOLS_REFERENCE.md) | `veaf-tools-updater.exe` et `veaf-build` : installer, mettre à jour, publier |
| [Guide de tests](doc/TESTING.md) | Suite de tests Lua unitaires, pipeline CI/CD |
| [Feuille de route](doc/ROADMAP.md) | Fonctionnalités prévues et limitations connues |

---

## Démarrage rapide

### Joueurs et pilotes

Vous êtes dans une mission utilisant les scripts VEAF. Ouvrez la carte F10, placez un marqueur et tapez une commande (ex : `_spawn unit, name T-80UD` ou `_cas`). Voir le [Guide du pilote](doc/pilot/README.md) pour toutes les commandes disponibles.

### Créateurs de missions

> **Le `.\` est obligatoire.** Le terminal Windows par défaut est PowerShell, qui ne cherche pas dans le dossier courant — exprès.
> `cmd.exe` accepte les deux formes, donc `.\` marche partout.
> Voir [PowerShell ou invite de commandes ?](doc/mission-maker/GUIDE.md#powershell-vs-cmd).

```powershell
# 1. Téléchargez veaf-tools-updater.exe depuis la page de release GitHub et lancez-le :
.\veaf-tools-updater.exe
# → installe veaf-tools.exe et tous les scripts VEAF dans le dossier courant
```

Ensuite, selon votre point de départ :

**Pour voir d'abord chaque fonctionnalité en jeu**, jouez la [mission de démo v6](https://github.com/VEAF/VEAF-Demo-Mission-v6) : une visite guidée vous les fait toutes parcourir.

**Vous avez déjà un dossier mission VEAF** (ou vous en avez créé un avec `mission prepare`) :
```powershell
.\veaf-tools.exe mission build
```

**Vous n'avez qu'un fichier `.miz` :**
```powershell
.\veaf-tools.exe mission prepare .
# → crée mission.yaml (le choix des modules) et la structure du dossier
.\veaf-tools.exe mission extract ma-mission.miz
# → éditez mission.yaml pour activer les modules souhaités
.\veaf-tools.exe mission build
```

Guide complet : [Guide créateur de missions](doc/mission-maker/README.md)

### Développeurs

```powershell
# Installation
poetry install --with build

# Build
poetry run veaf-build build --version <version>

# Tests
poetry run test-lua

# Publication
poetry run veaf-build publish --version <version>
```

Référence complète : [Guide du développeur](doc/developer/README.md)

---

## Communauté & Support

- [VEAF Discord][VEAF Discord] — aide en temps réel
- [Site VEAF][VEAF website]
- [Issues GitHub][GitHub] — signalement de bugs
- [Soutenir le projet][Zip on coff.ee]

---

[Badge-Discord]: https://img.shields.io/discord/471061487662792715?label=VEAF%20Discord&style=for-the-badge
[Badge-Wakatime]: https://wakatime.com/badge/github/VEAF/VEAF-Mission-Creation-Tools.svg
[VEAF-logo]: https://veaf.github.io/documentation/images/logo.png
[VEAF Discord]: https://www.veaf.org/discord
[Zip on Github]: https://github.com/davidp57
[Zip on coff.ee]: https://coff.ee/veaf_zip
[VEAF website]: https://www.veaf.org
[GitHub]: https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues
[DCS]: https://www.digitalcombatsimulator.com/
