# Migration d'une mission vers VEAF MCT v6

Ce guide couvre deux scénarios :

1. **[Depuis VEAF MCT v5.xx](#migration-depuis-veaf-mct-v5xx)** — votre mission utilise déjà les scripts VEAF MCT mais est antérieure à la chaîne d'outils v6
2. **[Depuis une mission DCS vanilla](#intégration-de-veaf-mct-dans-une-mission-dcs-vanilla)** — votre mission n'a aucun script VEAF MCT

Dans les deux cas, le résultat final est un **dossier de mission VEAF MCT v6** que vous gérez avec `veaf-tools.exe`.

```mermaid
flowchart TD
    V5[Mission VEAF MCT v5] -->|veaf-tools convert v5| FOLDER[Dossier de mission v6]
    VAN[Mission DCS vanilla .miz] -->|veaf-tools mission extract| FOLDER
    FOLDER --> CFG[Éditer mission.yaml]
    CFG --> BUILD[veaf-tools mission build]
    BUILD --> MIZ[.miz v6 prêt à voler]
```

---

## Avant de commencer

### Terminologie

| Terme | Signification |
|-------|--------------|
| **Dossier de mission** | Le répertoire géré par `veaf-tools` — contient les fichiers source, la config et le `.miz` |
| **Fichier `.miz`** | Le fichier de mission DCS (une archive ZIP) ; le résultat du build |
| **`published/`** | Dossier où `veaf-tools-updater.exe` installe les scripts VEAF |
| **`src/`** | Vos fichiers source spécifiques à la mission (scripts, données) |

### Prérequis

1. Installez `veaf-tools-updater.exe` — téléchargez depuis la [dernière release GitHub](https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/tag/published-latest)

   > **Sécurité Windows :** Windows peut bloquer les fichiers `.exe` téléchargés depuis Internet. Si le fichier ne s'exécute pas, faites un clic droit dessus → **Propriétés** → onglet **Général** → cochez **Débloquer** en bas de la fenêtre → **OK**.

2. Exécutez l'updater une fois pour installer `veaf-tools.exe` et tous les scripts VEAF :

```powershell
.\veaf-tools-updater.exe
```

3. Ayez votre dossier de mission v5 sous la main

> **Le `.\` est obligatoire.** Le terminal Windows par défaut est PowerShell, qui ne cherche pas dans
> le dossier courant — exprès. `cmd.exe` accepte les deux formes, donc `.\` marche partout. Voir
> [PowerShell ou invite de commandes ?](GUIDE.md#powershell-vs-cmd).

> **Conseil — configuration globale utilisateur :** Avant de commencer, créez `~/veafmct.yaml` (soit `C:\Users\VotreNom\veafmct.yaml` sous Windows) pour définir des préférences persistantes sur cette machine — notamment la langue (`lang: fr`) afin que tous les outils s'affichent en français. Voir [Configuration globale utilisateur](GUIDE.md#global-user-configuration) pour le détail et les commandes disponibles.

---

## Migration depuis VEAF MCT v5.xx

### Ce qui a changé en v6

| Domaine | v5 | v6 |
|---------|----|----|
| **Trigger DCS** | Triggers `DO SCRIPT FILE` manuels pointant vers chaque fichier `.lua` | Triggers de chargement injectés automatiquement par `veaf-tools mission build` ; aucun travail de trigger manuel |
| **Chaîne de build** | Pas d'étape de build — scripts chargés directement depuis le disque au démarrage de la mission | `.\veaf-tools.exe mission build` assemble le `.miz` depuis `src/mission/` + `src/scripts/` |
| **Script de build** | `build.cmd` complexe avec une ligne par commande d'injection | Pas de `build.cmd` — lancez simplement `.\veaf-tools-updater.exe` puis `.\veaf-tools.exe mission build` ; vos propres étapes vont dans un script à vous ([Vos propres étapes après le build](#post-build-steps)) |
| **Pipeline d'auto-injection** | Chaque commande d'injection devait être ajoutée manuellement à `build.cmd` | `veaf-tools mission build` auto-détecte et exécute chaque étape quand le fichier correspondant est présent dans `src/` |
| **Mises à jour des outils** | NPM (`npm install`) — scripts distribués sous forme de package versionné | `veaf-tools-updater.exe` — télécharge et vérifie la dernière release en une commande |
| **Config au moment du build** | Pas de fichier de config au moment du build | `mission.yaml` — contrôle les niveaux de log, l'activation/désactivation des modules, les surcharges d'étapes du pipeline |
| **Activation/désactivation de modules** | Éditer `missionConfig.lua` (ou simplement omettre l'appel à `initialize()`) | Bloc `modules:` dans `mission.yaml` ; génère `veaf-config.lua` automatiquement |
| **Configuration de modules** | Affectation directe : `veafSpawn.SpawnKeyphrase = "_spawn"` dans `missionConfig.lua` | La même affectation directe fonctionne toujours dans `mission-script.lua` ; ou `veaf.setConfig("MODULE_ID", "key", value)` pour les surcharges pilotées par config |
| **Pattern d'init des modules** | Appels directs `veafXxx.initialize()` | Auto-généré dans `veaf-config.lua` par `veaf-tools mission build` ; aucun appel `initialize()` manuel nécessaire |
| **Emplacement de la config** | Initialisation dispersée dans des scripts de trigger DCS ou un fichier Lua séparé | `mission.yaml` génère `veaf-config.lua` au moment du build ; code Lua personnalisé optionnel dans `mission-script.lua` |
| **Migration de la config** | Réécriture manuelle | `.\veaf-tools.exe convert v5` — une seule commande migre `missionConfig.lua`, convertit les fichiers pipeline (préréglages, waypoints, météo, groupes d'aéronefs) et génère `mission.yaml` + `mission-script.lua`. Utilisez `migrate-config` uniquement pour migrer `missionConfig.lua` seul. |
| **Niveaux de log des modules** | Définis par module en assignant `veafXxx.LogLevel` avant l'init | Section `modules: → MODULE_ID: logLevel:` dans `mission.yaml` ou option CLI `--log-modules` |
| **Skynet / CTLD / CSAR / QRA** | Sections séparées `external_modules:` et `qra:` | Tout sous le bloc `modules:` (`modules.SKYNET`, `modules.CSAR` avec un sous-bloc `settings:`, `modules.QRA` avec `silence_all` + `definitions:`). **`modules.CTLD` n'a plus de bloc `settings:`** : CTLD 2 se configure dans un `ctld-config.yaml` à côté de `mission.yaml`, un bloc `settings:` y est refusé par `validate` — et il s'édite avec `ctld-tools`, un outil livré avec CTLD qu'il faut [télécharger séparément](GUIDE.md#getting-ctld-tools). Les sections `external_modules:` et `qra:` n'existent plus — voir [ADR 0001](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0001-modules-single-source-of-truth.md). `convert-v5` émet directement la nouvelle forme. |

### Migration étape par étape

#### 1. Créer un nouveau dossier de mission et copier les fichiers source v5

Créez un nouveau dossier vide pour votre projet de mission v6, puis copiez le dossier `src/` de votre mission v5 dedans. Partir d'un dossier neuf évite les interférences avec les anciens fichiers v5 et conserve une seule copie propre de vos sources :

```powershell
# Adaptez ces chemins à votre configuration
New-Item -ItemType Directory "C:\chemin\vers\ma-nouvelle-mission-v6"
Copy-Item -Recurse "C:\chemin\vers\mission-v5\src" "C:\chemin\vers\ma-nouvelle-mission-v6"
Set-Location "C:\chemin\vers\ma-nouvelle-mission-v6"
```

> **Conseil :** Vous pouvez aussi le faire dans l'Explorateur Windows — créez un nouveau dossier, copiez-y le dossier `src/` de votre mission v5, puis ouvrez un terminal dans ce nouveau dossier.

#### 2. Installer VEAF MCT v6

Copiez `veaf-tools-updater.exe` dans le dossier et exécutez :

```powershell
.\veaf-tools-updater.exe
```

Cela crée le répertoire `published/` avec tous les scripts et outils. Vos fichiers `src/` existants ne sont pas touchés.

#### 3. Convertir le dossier de mission en v6

Exécutez le convertisseur tout-en-un :

```powershell
.\veaf-tools.exe convert v5 .
```

Cette commande unique gère tout en une seule passe :

- **Migration de `missionConfig.lua`** — commente les appels `doFile()` qui chargent les scripts VEAF (le builder les injecte automatiquement), entoure les appels directs `veafXxx.initialize()` de gardes `if veafXxx then … end`.
- **Conversion des configs pipeline** — convertit les fichiers de config v5 (préréglages radio, waypoints, météo, groupes d'aéronefs) du format Lua vers le YAML v6.
- **Génération de `mission.yaml`** — crée `mission.yaml` avec les sections `modules:` et `pipeline:` correctes.
- **Promotion de `src/mission/` en v6** — réécrit le `.miz` éclaté (`src/mission/`) au format v6 : un build de base migre les triggers v5 hérités **sur disque**, après avoir sauvegardé l'original dans `backup_v5/src/mission/`. Activé par défaut ; tout le contenu de l'éditeur (groupes, routes, unités) est préservé — seule la couche de triggers v5 hérités est purgée. Utilisez `--no-promote` pour l'ignorer.
- **Tri des fichiers v5 hérités** — l'outillage v5 obsolète (`*.cmd`, `*.ps1`, `package.json`, `yarn.lock`, `configuration.json`, …) est déplacé dans `backup_v5/` ; les artefacts régénérables (`node_modules/`, `build/`, `cache/`) sont supprimés ; tout autre fichier non géré est simplement **listé** dans le rapport pour que vous décidiez. `configuration.json` est signalé car il peut contenir une clé API v5 (inutile en v6 : la météo réelle passe par `avwx-engine`, sans clé).
- **Rapport de conversion** — sauvegarde `backup_v5/convert-v5-report.md` avec toutes les actions effectuées et les éléments nécessitant une révision manuelle.

> **La mission convertie garde son comportement v5.** Le `mission.yaml` généré coupe ce que la v6 ajoute et que la mission v5 n'avait pas.
> Une étape `pipeline:` sans fichier dans la mission v5 est à `false` : préréglages, waypoints, groupes d'aéronefs, météo.
> Les templates de slots dynamiques et les entrepôts sont à `false`, sauf si l'éditeur donnait déjà des slots dynamiques.
> Sur une étape convertie, les planchettes des préréglages et le waypoint BULLSEYE sont à `false`.
> REMOTE n'est activé que si la mission v5 le démarrait.
> `mission.language` est toujours écrit, et `silence_all` est gardé même sans QRA en YAML.
> Le rapport liste ces lignes dans « Comportement gardé de la v5 » : mettez-en une à `true` pour avoir la fonctionnalité v6.

> **La v6 ne fournit plus AIEN** (depuis la 6.44.0).
> Si la mission v5 l'utilisait, le rapport le dit : l'artillerie ne tire plus d'elle-même, et un groupe au sol touché ne réagit plus.
> Pour le garder, mettez votre propre `AIEN.lua` dans `src/scripts/` et déclarez-le sous [`custom_scripts:`](concepts/custom-scripts.md).
> Une ligne `AIEN:` restée sous `modules:` est ignorée, et le build vous demande de la supprimer.

> **Lisez les avertissements du rapport avant de supprimer `backup_v5/`.** Le convertisseur y nomme, avec sa ligne ou son nom, ce qu'il reconnaît dans la mission v5 et ne sait pas traduire : QRA, mission de combat, réglage, script.
> Il ne reconnaît pas tout : un appel ou une fonction de `missionConfig.lua` qu'il ne connaît pas n'est pas converti, et le rapport n'en dit rien.
> Comparez donc votre ancien `missionConfig.lua`, gardé dans `backup_v5/`, avec le `mission.yaml` obtenu.
> Un script communautaire (CTLD, CSAR, Skynet, STTS) n'est activé que si la mission v5 le chargeait ou l'utilisait ; le rapport nomme ceux qui restent coupés.
> Le code que v5 n'exécutait jamais (`if false then … end`) n'est pas converti, et le rapport donne ses lignes.
> Une mission sur The Channel, Normandy ou Marianas WWII reçoit `mission.era: WW2`.
> Sur une mission WW2, CARRIER, CTLD, CSAR et SKYNET restent coupés quand la mission n'a ni porte-avions, ni hélicoptère, ni radar ; le rapport le dit.
> `mission.name` reprend le `MISSION_NAME` de `build.cmd`, car c'est lui qui nommait le `.miz`.
> Un script que seuls les triggers v5 chargeaient et que la v6 ne fournit pas (`WeatherMark.lua`, par exemple) est listé : déclarez-le sous `custom_scripts:` si la mission en a besoin.

Si votre pipeline contient des versions météo `realweather` et que le nom de mission de `build.cmd` contient un code ICAO (`…_ICAO_EGLL`), ce code est utilisé. Sinon, ou pour en imposer un autre, fournissez le code ICAO de l'aéroport via l'option `--icao` pour l'intégrer dans la config générée. Si vous l'omettez, la conversion réussit quand même : l'outil écrit `airport_icao: TODO` dans la config générée (`versions.yaml`) et affiche un avertissement. Renseignez-le ensuite, au choix, en éditant le `TODO` dans `versions.yaml`, ou en relançant `convert-v5 --icao UGGG --force` :

```powershell
.\veaf-tools.exe convert v5 . --icao UGGG
```

Les anciens triggers DCS `DO SCRIPT FILE` sont supprimés automatiquement par `veaf-tools mission build` à l'étape suivante — aucune action manuelle requise.

> **Promotion de `src/mission/` en v6 (activée par défaut)** : `convert-v5` termine en réécrivant `src/mission/` au format v6 (build de base + extraction), ce qui rend la bascule v6 définitive et évite de re-migrer les triggers v5 à chaque build. L'original est sauvegardé dans `backup_v5/src/mission/`. Si vous préférez d'abord vérifier les configs générées et construire vous-même, désactivez l'étape avec `--no-promote` ; vous pourrez relancer `convert-v5` plus tard pour promouvoir.

> **Si vous n'avez besoin de migrer que `missionConfig.lua`** sans convertir les fichiers pipeline, utilisez `.\veaf-tools.exe convert migrate-config src\scripts\missionConfig.lua` directement.

#### 4. Vérifier les patterns v5 supprimés

Ce que devient chaque élément de la v5 — certains ont été renommés, d'autres sont inchangées et n'ont donc rien à migrer :

| v5 | v6 |
|----|-----|
| `veaf.SecurityDisabled = true` | Toujours `veaf.SecurityDisabled` — inchangé. L'ancien `veafSecurity.SecurityDisabled` marche encore, mais il est déprécié et écrit un avertissement dans `dcs.log` : remplacez-le par `veaf.SecurityDisabled`. En v6, le plus simple reste `security: disabled: true` dans `mission.yaml` |
| `veafSpawn.SpawnKeyphrase` défini au niveau global | Toujours `veafSpawn.SpawnKeyphrase` — inchangé |
| Table `veafAssets.Assets` inline | Même format de table — inchangé |
| Chargement de fichiers `.lua` individuels via `DO SCRIPT FILE` | Automatique — ne pas ajouter ces triggers manuellement |
| Scripts `IADS` chargés manuellement | Skynet est livré avec VEAF : activez `modules.SKYNET` dans `mission.yaml`, sans copier le script. Un autre script à vous va dans `src/scripts/`, qui est chargé automatiquement |

#### 5. Vérifier avec un build de test

```powershell
.\veaf-tools.exe mission build
```

Ouvrez le `.miz` résultant dans DCS, chargez la mission et confirmez :
- Pas de triggers `DO SCRIPT FILE` en double dans l'éditeur de triggers
- Les triggers de chargement VEAF MCT v6 sont présents : `VEAF scripts loading method`, `VEAF scripts loading - static`, `Mission scripts loading - static`…
- Les menus radio et les commandes de marqueurs fonctionnent comme prévu

#### 6. Configurer le contrôle de version

Créez d'abord le fichier `.gitignore` (voir le [.gitignore recommandé](#recommended-gitignore)) : `published/`, `veaf-tools.exe` et `*.miz` sont des artefacts de build, ils ne vont pas dans Git.
Puis :

```powershell
git init
git add src/ mission.yaml .gitignore
git commit -m "feat: migration de ma-mission vers VEAF MCT v6"
```

#### Une mission avec sa propre couche de scripts {#own-script-layer}

Quand votre mission v5 charge ses propres scripts par la liste `scriptsToLoad` de `veafDynamicConfig.lua`, `convert v5` en plus :

- reporte cette liste dans `custom_scripts:`, dans le même ordre (sauf `missionConfig.lua`, qui est migré) ;
- lit tous les scripts de `src/scripts`, pas seulement `missionConfig.lua` : un module que l'un d'eux appelle est activé, et un module que l'un d'eux **démarre** (`veafXxx.initialize(…)`, ou `initializeCarrierGroups` du porte-avions) est activé avec `initialized_by_mission: true`, pour que le build ne le démarre pas une seconde fois — CSAR et Skynet compris (CTLD est seulement activé : son démarrage v6 reste à VEAF) ;
- distingue, parmi les réglages qu'il ne peut pas reporter, ceux que votre script **calcule** (lus dans des données, par un appel) au lieu de les écrire comme une valeur.

La méthode complète est dans [Porter une mission à couche de scripts maison](custom-script-layer.md).

#### Vos propres étapes après le build {#post-build-steps}

En v5, `build.cmd` était à vous : on y ajoutait ses propres étapes. En v6, VEAF ne fournit plus de script de build, mais rien ne vous empêche d'en écrire un qui lance le build, puis vos traitements à vous sur le `.miz` produit — par exemple injecter ou modifier vos propres triggers selon que vous construisez pour le serveur ou pour vos tests.

Choisissez la variante avec un [profil de build](GUIDE.md#build-profiles) (`--profile TEST`, `--profile SERVER`) : chaque profil écrit son propre `.miz`, suffixé de son nom (`MaMission_20261109_TEST.miz`). Un `build.ps1` dans le dossier de la mission :

```powershell
param([string]$BuildProfile = "TEST")

.\veaf-tools.exe mission build --profile $BuildProfile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Le .miz que ce build vient d'écrire
$miz = Get-ChildItem -Filter "*_$BuildProfile.miz" | Sort-Object LastWriteTime -Descending | Select-Object -First 1

# Vos étapes à vous, sur ce fichier
.\mon-outil.exe $miz.FullName
```

Lancez-le avec `.\build.ps1 -BuildProfile SERVER`. Si PowerShell refuse d'exécuter un script (« l'exécution de scripts est désactivée sur ce système »), lancez-le avec `powershell -ExecutionPolicy Bypass -File .\build.ps1`.

Le fichier `mission` du `.miz` est écrit dans la même mise en forme que l'éditeur de mission (`["coalition"] = `, indentation par tabulations, commentaires `-- end of`) : un outil qui lit une mission sauvée par l'éditeur lit aussi celle de VEAF. L'ordre des clés, lui, n'est pas celui de l'éditeur, qui le change d'ailleurs à chaque sauvegarde : ne vous appuyez pas dessus.

---

## Intégration de VEAF MCT dans une mission DCS vanilla

Une mission **vanilla** n'a pas de scripts VEAF MCT, pas de triggers spéciaux, et a été construite entièrement avec l'éditeur de missions DCS.

### Intégration étape par étape

#### 1. Créer le dossier de mission

```powershell
mkdir ma-mission
cd ma-mission
```

#### 2. Installer VEAF MCT v6

Copiez `veaf-tools-updater.exe` dans le dossier et exécutez :

```powershell
.\veaf-tools-updater.exe
```

#### 3. Extraire le .miz vanilla puis construire

Extrayez votre `.miz` vanilla dans le dossier source, puis lancez le build qui injecte les scripts VEAF MCT et reconstruit un nouveau `.miz` :

```powershell
.\veaf-tools.exe mission extract "C:\chemin\vers\vanilla.miz" .
.\veaf-tools.exe mission build
```

Cela :
1. `extract` extrait `vanilla.miz` dans `src/mission/`
2. `build` crée les fichiers par défaut qui manquent : `mission.yaml`, `src/scripts/mission-script.lua`…
3. `build` injecte les triggers de chargement VEAF MCT v6
4. `build` écrit le `.miz` : `mission.miz` dans le dossier courant, car le `mission.yaml` créé par défaut ne donne pas de `mission.name` (voir l'étape 7)

#### 4. Optionnel : préparer le dossier avec les défauts seulement

Si vous souhaitez configurer la structure du dossier sans convertir de mission immédiatement, utilisez `prepare` :

```powershell
.\veaf-tools.exe mission prepare .
```

Puis copiez votre `.miz` sous `mission.miz` et exécutez :

> **Gardez l'original ailleurs.** Sans `mission.name` dans `mission.yaml`, le build écrit son résultat dans ce même `mission.miz`, et remplace votre copie.

```powershell
.\veaf-tools.exe mission extract mission.miz .
.\veaf-tools.exe mission build
```

#### 5. Configurer les modules à activer

Éditez `mission.yaml` pour activer les modules souhaités. Un ensemble de modules courants est actif par défaut — radio, spawn, raccourcis, CAS, transport, météo… — à ajuster selon vos besoins :

```yaml
mission:
  name: Ma Mission Vanilla

modules:
  RADIO:
    enabled: true
  SPAWN:
    enabled: true
  # Les missions CAS sont actives par défaut ; pour les couper :
  # CASMISSION:
  #   enabled: false
  # Décommenter pour activer les opérations de porte-avions :
  # CARRIER:
  #   enabled: true
```

Pour du Lua personnalisé (appels de modules avancés, alias, etc.), éditez `src/scripts/mission-script.lua`.

Consultez la [référence YAML](../MISSION_YAML_REFERENCE.md) et les guides de scripts individuels dans [scripts/](scripts/README.md) pour toutes les options.

#### 6. Conserver votre contenu de mission existant

Tout ce que vous avez construit dans l'éditeur de missions DCS (unités, triggers, waypoints, zones) est préservé. VEAF ne supprime ni n'écrase le contenu de la mission — il se contente de :
- Ajouter ses triggers de chargement au démarrage de la mission
- Ajouter des entrées de menu radio F10 au moment de l'exécution
- Répondre aux commandes de marqueurs sur la carte F10

Vos triggers personnalisés, statiques et groupes sont intacts.

#### 7. Tester et itérer

```powershell
# Reconstruire après chaque changement de config
.\veaf-tools.exe mission build
```

Avec un `mission.name` (`Ma Mission Vanilla` dans l'exemple ci-dessus), chaque build produit un fichier `.miz` daté : `Ma Mission Vanilla_20260516.miz`.
Sans `mission.name`, il réécrit `mission.miz` à chaque fois.
Ouvrez-le dans DCS et testez.

---

## Référence du dossier de mission

Après la migration, votre dossier devrait ressembler à ceci :

```
ma-mission/
├── src/
│   ├── mission/                ← données de mission DCS extraites (à commiter)
│   │   ├── mission             ← dictionnaire Lua principal de la mission
│   │   ├── options
│   │   └── warehouses
│   ├── scripts/
│   │   ├── mission-script.lua  ← code Lua personnalisé (à commiter)
│   │   └── veafDynamicConfig.lua   ← config du chargement dynamique des scripts (dev, optionnel)
│   ├── presets.yaml            ← config des préréglages radio
│   ├── spawnables.yaml         ← groupes spawnables personnalisés
│   ├── waypoints.yaml          ← waypoints personnalisés
│   └── …                       ← les autres fichiers du pipeline (versions.yaml, warehouses.yaml…)
├── mission.yaml                ← config des modules et du pipeline (à commiter)
├── published/                  ← installé par veaf-tools-updater (NE PAS commiter)
│   ├── veaf-scripts.lua
│   └── ...
├── veaf-tools.exe              ← installé par veaf-tools-updater (NE PAS commiter)
├── veaf-tools-updater.exe      ← à commiter
└── Ma-Mission_20260516.miz     ← sortie du build (NE PAS commiter)
```

Le build recopie dans `src/` chaque fichier du pipeline qui manque, depuis `published/`.
Supprimer un de ces fichiers ne coupe donc pas son étape : passez-la à `false` sous `pipeline:` dans `mission.yaml`.

### .gitignore recommandé {#recommended-gitignore}

```gitignore
published/
veaf-tools.exe
*.miz
*.log
__pycache__/
```

---

## Référence mission-script.lua

`mission-script.lua` est un fichier optionnel pour du code Lua personnalisé exécuté après l'initialisation de tous les modules VEAF. Utilisez-le pour la configuration avancée qui ne peut pas encore s'exprimer dans `mission.yaml` — alias personnalisés, surcharges de paramètres de modules, assets, etc.

Exemple minimal :

```lua
-- Optionnel : surcharger un paramètre de module
veafSpawn.SpawnKeyphrase = "_spawn"

-- Alias personnalisé
veafShortcuts.AddAlias(
  VeafAlias:new()
    :setName("-monalias")
    :setVeafCommand("_spawn group, name mon-template")
)
```

L'activation/désactivation des modules se configure dans `mission.yaml` → `modules:` — pas dans ce fichier. Consultez la [référence YAML](../MISSION_YAML_REFERENCE.md) pour la syntaxe complète de `mission.yaml`.

---

## Problèmes courants

### « impossible de charger le fichier de préréglages » après une conversion

Un `src/presets.yaml` déjà présent avant la conversion peut être écrit selon le **schéma v5** : même nom, même format de fichier, mais une structure interne différente (`presets_definition:` au lieu de `presets_collection:`, un niveau `coalitions:` en trop, les radios définies en ligne dans chaque préréglage).

`convert-v5` détecte ce cas **par la structure du fichier** et le réécrit sur place, en conservant l'original dans `backup_v5/src/presets.yaml`.
Le rapport de conversion le signale, avec un avertissement pour chaque point qu'il n'a pas pu trancher seul (une radio dont les canaux couvrent plusieurs bandes, par exemple).

Si vous éditez ce fichier à la main, sachez que le lecteur refuse une section qu'il ne connaît pas au lieu de l'ignorer en silence, et qu'il nomme la clé fautive, ce qu'il y a trouvé et ce qu'il attendait.

### Les scripts VEAF sont chargés deux fois

Un ancien trigger `DO SCRIPT FILE` manuel coexiste avec les triggers de chargement injectés par la v6. `veaf-tools mission build` supprime les anciens triggers v5 automatiquement (option `--migrate-from-v5`, active par défaut) — relancer le build suffit. Une suppression manuelle dans l'éditeur DCS n'est nécessaire que si vous avez explicitement désactivé cette migration (`--no-migrate-from-v5`).

### Les menus radio n'apparaissent pas

Vérifiez que `RADIO` est activé dans `mission.yaml` :

```yaml
modules:
  RADIO:
    enabled: true
```

Reconstruisez avec `.\veaf-tools.exe mission build` après toute modification de `mission.yaml`.

### Les commandes de marqueurs ne fonctionnent pas

Vérifiez que `SPAWN` est activé dans `mission.yaml` :

```yaml
modules:
  SPAWN:
    enabled: true
```

Ensuite, consultez le journal DCS (`Saved Games\DCS\Logs\dcs.log`) pour les erreurs VEAF — filtrez sur `VEAF` ou `ERROR`.

### Lire les journaux

Tous les messages VEAF sont écrits dans `Saved Games\DCS\Logs\dcs.log`. Pour les trouver rapidement :

- **[Klogg](https://klogg.filimonov.dev/)** (recommandé) : ouvrez `dcs.log`, utilisez la barre de recherche pour filtrer sur `VEAF`. Un profil de coloration VEAF est livré avec le dépôt, dans `tools/klogg/veaf.conf` — chargez-le via *Fichier > Importer les surligneurs…*.
- **Notepad++** : ouvrez `dcs.log` → Recherche → Rechercher (`Ctrl+F`) → cherchez `VEAF`.

### Le build échoue avec "VEAF scripts file not found"

Exécutez `.\veaf-tools-updater.exe` d'abord — le dossier `published/` est manquant ou obsolète.

---

## Voir aussi

- [Guide du créateur de missions](GUIDE.md) — workflow général de création de missions
- [Référence des scripts](scripts/README.md) — tous les modules disponibles
- [Référence CLI](../CLI_REFERENCE.md) — les 49 commandes de `veaf-tools`, arguments et options
