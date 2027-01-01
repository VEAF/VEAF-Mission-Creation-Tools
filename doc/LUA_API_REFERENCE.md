# Modules Lua VEAF — Référence API complète

**Version :** générée pour la 6.11.x

**Dernière mise à jour :** Juillet 2026

**Projet :** VEAF Mission Creation Tools

---

## Table des matières

1. [Introduction](#introduction)
2. [Architecture des modules](#architecture-des-modules)
3. [Infrastructure de base](#infrastructure-de-base)
   - [veaf.lua](#veaflua) — Utilitaires de base et logger
   - [veafEventHandler.lua](#veafeventhandlerlua) — Gestion des événements
   - [veafMarkers.lua](#veafmarkerslua) — Système de marqueurs carte
   - [veafCommands.lua](#veafcommandslua) — Aiguillage central des commandes
   - [veafInterpreter.lua](#veafinterpreterlua) — Analyse des commandes
4. [Gestion des unités et groupes](#gestion-des-unités-et-groupes)
   - [veafSpawnParser.lua](#veafspawnparserlua) — Parseur de commandes spawn
   - [veafSpawn.lua](#veafspawnlua) — Spawn dynamique
   - [veafUnits.lua](#veafunitslua) — Définitions d'unités
   - [veafAssets.lua](#veafassetslua) — Suivi des assets
5. [Systèmes de mission](#systèmes-de-mission)
   - [veafCombatMission.lua](#veafcombatmissionlua) — Missions de combat
   - [veafCasMission.lua](#veafcasmissionlua) — Missions CAS
6. [Infrastructure et services](#infrastructure-et-services)
   - [veafAirbases.lua](#veafairbaseslua) — Données aérodromes
   - [veafCarrierOperations.lua](#veafcarrieroperationslua) — Opérations porte-avions
7. [Communication et contrôle](#communication-et-contrôle)
   - [veafRadio.lua](#veafradiolua) — Menus radio
   - [veafRadioPresets.lua](#veafradiopresetslua) — Canaux radio de la mission, pour DCSServerBot
8. [Systèmes de support](#systèmes-de-support)
   - [veafWeather.lua](#veafweatherlua) — Système météo
   - [veafTime.lua](#veaftimelua) — Gestion du temps
9. [Données et base de données](#données-et-base-de-données)
   - [dcsUnits.lua](#dcsunitslua) — Base de données d'unités DCS
   - [dcsDataExport.lua](#dcsdataexportlua) — Export de données
10. [Annexe](#annexe)

---

## Introduction

Les modules Lua VEAF (Virtual European Air Force) fournissent un framework complet pour créer des missions DCS World dynamiques. Cette référence API documente toutes les fonctions publiques, classes et constantes disponibles pour les créateurs de missions.

### Fonctionnalités clés

- **Plus de 60 modules Lua** fournissant des fonctionnalités runtime
- **Architecture événementielle** utilisant le système d'événements DCS World
- **Conception modulaire** permettant une utilisation sélective des modules
- **Logs détaillés** avec niveaux configurables
- **Système de sécurité** pour un accès contrôlé
- **Intégration menus radio** via le menu F10
- **Commandes par marqueur** via les marqueurs carte

### Ordre de chargement des modules

Les modules doivent être chargés dans l'ordre de dépendance, et cet ordre compte pour tous :
1. `veaf.lua` (core — doit être premier)
2. Les modules dans l'ordre de la liste `LUA_BUNDLE_SCRIPTS` de `veaf_build/worker.py`

Un module vient toujours après ceux dont il étend la table.
Ainsi `veafScheduler`, `veafMath`, `veafGeo`, `veafMissionDb`, `veafDcsSpawner`, `veafI18n`, `dcsUnits` et `veafCacheManager` sont chargés avant `veafEventHandler.lua` et `veafMarkers.lua`.
Le build assemble les modules dans cet ordre : il n'y a rien à faire à la main.

### Conventions utilisées

**Types de paramètres :**

- `string` — Chaîne de texte
- `number` — Valeur numérique
- `boolean` — true/false
- `table` — Table/tableau Lua
- `vec3` — Vecteur 3D : `{x=number, y=number, z=number}`
- `function` — Fonction callback
- `coalition` — ID de coalition : 0=neutre, **1=rouge, 2=bleu** (`coalition.side.RED` vaut 1 — voir la note ci-dessous)

!!! danger "`coalition.side` vaut RED=1, BLUE=2"

    ```lua
    coalition.side = { NEUTRAL = 0, RED = 1, BLUE = 2 }
    ```

    Une inversion de ces valeurs n'est détectée par aucun contrôle : du code écrit d'après un mauvais
    tableau compile, s'exécute, et vise silencieusement **le camp adverse**.


**Valeurs de retour :**

- Les fonctions retournent `nil` en cas d'échec sauf mention contraire
- Les retours booléens indiquent succès/échec

---

## Architecture des modules

### Structure standard d'un module

Tous les modules VEAF suivent ce patron :

```lua
-- Déclaration du module
veafModuleName = veafModuleName or {}

-- Métadonnées du module
veafModuleName.Id = "MODULE_ID"
--veafModuleName.LogLevel = "trace"  -- laissé en commentaire : nil vaut "info"

-- Création du logger, retrouvé ensuite par veaf.loggers.get
veaf.loggers.new(veafModuleName.Id, veafModuleName.LogLevel)

-- Fonction d'initialisation
function veafModuleName.initialize()
  veaf.loggers.get(veafModuleName.Id):info("Initializing module")
  -- Code d'initialisation
end

-- Enregistrement auprès du framework (valeurs par défaut de la config, ordre d'initialisation)
veaf.registerModule(veafModuleName.Id, veafModuleName.initialize, { enable = true }, 100)
```

`veaf.loggers.new` ne sert pas à garder une référence : les modules appellent `veaf.loggers.get(Id)` à chaque log.
Dans une mission construite, c'est le `veaf-config.lua` généré qui appelle les `initialize()` des modules activés, dans son propre ordre.

### Niveaux de logging

Tous les modules utilisent un logging standardisé :

| Niveau | Valeur | Utilisation |
|--------|--------|-------------|
| `error` | 1 | Erreurs critiques uniquement |
| `warning` | 2 | Avertissements et erreurs |
| `info` | 3 | Opérations normales (défaut) |
| `debug` | 4 | Débogage détaillé |
| `trace` | 5 | Traçage très verbeux |

**Configurer les niveaux de log :**
```lua
veaf.loggers.setBaseLevel(veaf.Logger.LEVEL["debug"])  -- plafond global : un nombre, jamais une chaîne
veaf.loggers.get(veafModuleName.Id):setModuleLevel("debug")  -- niveau propre à un module
```

`veaf.BaseLogLevel` (3, soit `info`, par défaut) plafonne le niveau de chaque logger.
Un `veafModuleName.LogLevel = "debug"` seul reste donc à `info`, sauf si le plafond est relevé ou si `setLevel(value, true)` force le niveau.
`setModuleLevel` passe outre ce plafond : c'est ce qu'applique le `logLevel` d'un module dans `mission.yaml`.
`veaf.ForcedLogLevel` (le `global_log_level` de `mission.yaml`) impose un niveau à tous les loggers qui n'ont pas de niveau propre.
`setBaseLevel` attend un nombre : une chaîne comme `"info"` provoque une erreur Lua de comparaison.

---

## Infrastructure de base

### veaf.lua

**Module ID :** `VEAF`

**Objectif :** Bibliothèque racine : fonctions d'usage général, constantes et logger

#### Constantes

```lua
veaf.BuildVersion = "6.7.x+<sha>"  -- stamp de build (version package + sha git) injecté au build ; "dev" hors build
veaf.Development = false  -- Activer les fonctionnalités de développement
veaf.HideNamesFromSpawnedGroups = true  -- masque la zone et le type dans le nom des groupes créés ; réglable par mission via `mission.hide_names_from_spawned_groups`
veaf.BaseLogLevel = 3  -- Niveau de log par défaut (info) ; sert de plafond pour les modules
veaf.DEFAULT_GROUND_SPEED_KPH = 30  -- vitesse par défaut de veaf.generateVehiclesRoute, en km/h
veaf.Diagnostics = false  -- à true, veaf.diag écrit ses lignes DIAG| au niveau info
```

#### Localisation (i18n) & retour pilote

Les messages en jeu destinés au pilote sont localisés (FR/EN). La langue active est `veaf.config.language` (issue de `mission.language`, sinon la langue résolue des outils au build, dont le repli final est `en`) ; les logs restent toujours en anglais.

##### `veaf.t(key, ...)`

Renvoie la chaîne localisée pour `key` depuis `veaf.i18nCatalog` (peuplé par `veafI18n.lua`), avec interpolation `string.format`. Repli : langue demandée → français → la clé elle-même (une entrée manquante ne plante jamais).

```lua
trigger.action.outText(veaf.t("spawn.group_spawned", group.description, country), 5)
```

##### `veaf.reportToPilot(message, duration, coalition)`

Affiche `message` en jeu. Avec une `coalition`, utilise `outTextForCoalition` ; sinon (ou `nil`), l'affiche à tous (`outText`). À utiliser pour le feedback de commande adressé à l'émetteur.

##### `veaf.nearestMatch(word, candidates, maxDistance)`

Renvoie la chaîne de `candidates` la plus proche dans la limite de `maxDistance` éditions de Levenshtein (ou `nil`). Sert à l'indice « vouliez-vous dire… ? » des paramètres de spawn.

##### `veaf.getRequesterCoalition(event)`

La coalition qui a émis une commande (poseur du marqueur / unité `veafInterpreter`), normalisée en `coalition.side.RED`/`.BLUE`, ou `nil` si inconnue/all. À utiliser pour le feedback pilote — **pas** pour décider le camp des unités spawnées.

##### `veaf.getOppositeCoalition(side)`

La coalition opposée — le camp par défaut des unités spawnées depuis un marqueur (RED↔BLUE ; neutre/all → RED). Passez un paramètre `side`/`country` explicite pour surcharger.

#### Fonctions JSON

##### `veaf.json.stringify(obj, as_key)`

Convertit un objet Lua en chaîne JSON.

**Paramètres :**

- `obj` (any) — Objet Lua à sérialiser
- `as_key` (boolean, optionnel) — Formater comme clé JSON

**Retourne :** `string` — Représentation JSON

**Exemple :**
```lua
local data = {name = "Strike", type = "mission"}
local json = veaf.json.stringify(data)
-- Résultat : '{"name":"Strike", "type":"mission"}' (l'ordre des clés n'est pas garanti)
```

##### `veaf.json.parse(str, pos, end_delim)`

Parse une chaîne JSON en objet Lua.

**Paramètres :**

- `str` (string) — Chaîne JSON
- `pos` (number, optionnel) — Position de départ (défaut : 1)
- `end_delim` (string, optionnel) — Délimiteur de fin

**Retourne :** `any, number` — La valeur Lua décodée, puis la position qui suit la valeur lue

**Exemple :**
```lua
local json = '{"name":"Strike","type":"mission"}'
local data = veaf.json.parse(json)  -- la seconde valeur de retour (position) est ignorée ici
-- Résultat : {name = "Strike", type = "mission"}
```

#### Utilitaires de chaînes

##### `veaf.trim(s)`

Supprime les espaces en début et fin de chaîne.

**Paramètres :**

- `s` (string) — Chaîne à nettoyer

**Retourne :** `string` — Chaîne nettoyée

**Exemple :**
```lua
local trimmed = veaf.trim("  hello  ")
-- Résultat : "hello"
```

##### `veaf.split(str, sep)`

Découpe une chaîne par séparateur en tableau.

**Paramètres :**

- `str` (string) — Chaîne à découper
- `sep` (string) — Caractères séparateurs : chacun des caractères de `sep` coupe la chaîne (`";,"` coupe sur `;` et sur `,`)

**Retourne :** `table` — Tableau de sous-chaînes

**Exemple :**
```lua
local parts = veaf.split("red,blue,green", ",")
-- Résultat : {"red", "blue", "green"}
```

##### `veaf.splitWithPattern(str, pat)`

Découpe une chaîne en utilisant un pattern regex.

**Paramètres :**

- `str` (string) — Chaîne à découper
- `pat` (string) — Pattern Lua

**Retourne :** `table` — Tableau de sous-chaînes

##### `veaf.breakString(str, sep)`

Coupe une chaîne autour d'un séparateur (retourne 2 parties).

**Paramètres :**

- `str` (string) — Chaîne à couper
- `sep` (string) — Séparateur

**Retourne :** `table` — Une table `{avant, après}` ; sans séparateur, `{str, nil}`

**Exemple :**
```lua
local parts = veaf.breakString("key=value", "=")
-- Résultat : parts[1]="key", parts[2]="value"
```

##### `veaf.escapeRegex(stringToEscape)`

Échappe les caractères spéciaux regex.

**Paramètres :**

- `stringToEscape` (string) — Chaîne à échapper

**Retourne :** `string` — Chaîne échappée

#### Utilitaires de tables/tableaux

##### `veaf.length(T)`

Obtient la longueur d'une table (gère les clés non-séquentielles).

**Paramètres :**

- `T` (table) — Table à mesurer

**Retourne :** `number` — Nombre d'éléments

**Exemple :**
```lua
local t = {a=1, b=2, c=3}
local len = veaf.length(t)
-- Résultat : 3
```

##### `veaf.arrayRemoveWhen(t, fnKeep)`

Supprime en place les éléments d'un tableau selon une condition.

**Paramètres :**

- `t` (table) — Tableau à filtrer, modifié en place
- `fnKeep` (function) — Fonction de conservation : `function(t, i, j) return boolean end`, où `t[i]` est l'élément examiné ; elle renvoie `true` pour le garder

**Retourne :** `boolean` — `true` si au moins un élément a été supprimé

**Exemple :**
```lua
local numbers = {1, 2, 3, 4, 5}
veaf.arrayRemoveWhen(numbers, function(t, i) return t[i] <= 3 end)
-- Résultat : numbers vaut {1, 2, 3}
```

##### `veaf.shuffle(tbl)`

Mélange aléatoirement les éléments d'un tableau en place.

**Paramètres :**

- `tbl` (table) — Tableau à mélanger

**Retourne :** `table` — Tableau mélangé (même référence)

##### `veaf.tableContains(table, element)`

Vérifie si une table contient un élément.

**Paramètres :**

- `table` (table) — Table à chercher
- `element` (any) — Élément à trouver

**Retourne :** `boolean` — True si trouvé

##### `veaf.randomlyChooseFrom(aTable, bias)`

Choisit un élément aléatoire dans un tableau, avec un décalage d'index optionnel.

**Paramètres :**

- `aTable` (table) — Tableau source
- `bias` (number, optionnel) — Décalage ajouté à l'index tiré, borné à `[1, #aTable]` (défaut : 0)

**Retourne :** `any` — Élément aléatoire, ou `nil` si le tableau est vide

**Exemple :**
```lua
local colors = {"red", "blue", "green"}
local color = veaf.randomlyChooseFrom(colors)
```

#### Fonctions de vecteurs et coordonnées

##### `veaf.vecToString(vec)`

Convertit un vecteur 3D en chaîne lisible.

**Paramètres :**

- `vec` (vec3) — Vecteur `{x, y, z}`

**Retourne :** `string` — Chaîne formatée

**Exemple :**
```lua
local pos = {x=1000, y=50, z=2000}
local str = veaf.vecToString(pos)
-- Résultat : " x=1000.0 y=50.0 z=2000.0"
```

##### `veaf.findPointInZone(spawnSpot, dispersion, isShip)`

Trouve un point de spawn aléatoire dans une zone avec dispersion.

**Paramètres :**

- `spawnSpot` (vec3) — Position centrale
- `dispersion` (number) — Rayon en mètres ; il s'agrandit à chaque essai refusé
- `isShip` (boolean, optionnel) — Trouver un emplacement en eau

**Retourne :** `vec2` — Point `{x, y}` où `y` est l'axe est-ouest (le `z` d'un vec3), ou `nil` après 1000 essais

##### `veaf.placePointOnLand(vec3)`

Place un point sur la surface terrestre (ajuste l'altitude Y).

**Paramètres :**

- `vec3` (vec3) — Position à ajuster

**Retourne :** `vec3` — Position sur la surface

##### `veaf.findSpawnPoint(vec3, radius, safeRadius)`

Cherche un point d'apparition au sol acceptable près d'un centre. Là où `placePointOnLand`
déplace un point **verticalement**, celle-ci en **cherche** un.

La recherche se dégrade en trois paliers bornés :

1. **Tous les critères, dégagement du décor inclus** — via le singleton DCS `Disposition`, qui
   rend des points à l'écart des bâtiments et des forêts.
   Si aucun point ne convient, la recherche réessaie avec un dégagement plus petit, pris dans `veaf.SPAWN_CLEARANCE_STEPS`.
   Ce palier est sauté quand `radius` vaut 0 : un rayon nul veut dire « exactement ici ».
2. **Tous les critères sauf le dégagement** — tirages aléatoires validés dans le rayon.
3. **Échec** — retourne `nil` ; l'appelant signale et abandonne l'apparition.

Signature complète : `veaf.findSpawnPoint(vec3, radius, safeRadius, surfaces, noRandomFallback)`.

**Paramètres :**

- `vec3` (vec3) — Centre de la recherche
- `radius` (number) — Rayon de recherche en mètres ; aucun palier ne rend de point plus loin
- `safeRadius` (number, optionnel) — Dégagement exigé (défaut `veaf.DEFAULT_SPAWN_CLEARANCE`)
- `surfaces` (table, optionnel) — Surfaces acceptées, par nom (défaut `veaf.DEFAULT_SPAWN_TERRAIN` : `LAND`, `SHALLOW_WATER`, `ROAD`, `RUNWAY`)
- `noRandomFallback` (boolean, optionnel) — À `true`, saute le palier 2 et retourne `nil` si le palier 1 ne trouve rien

**Retourne :** `vec3` posé sur le sol, ou `nil` si aucun point acceptable n'a été trouvé

**Réglages :**

- `veaf.SPAWN_SEARCH_ATTEMPTS` (défaut 10) — nombre de candidats examinés par palier
- `veaf.DEFAULT_SPAWN_CLEARANCE` (défaut 100) — dégagement demandé, en mètres
- `veaf.SPAWN_CLEARANCE_STEPS` (défaut `{ 50, 25, 10 }`) — dégagements de repli du palier 1, en mètres ; seuls ceux plus petits que `safeRadius` servent
- `veaf.doNotAvoidScenery` (défaut `false`) — à `true`, saute le palier 1

> **Note :** `Disposition` est une API DCS **native mais non documentée**, absente de
> `dcs-world-schema`. L'appel est précédé d'un test et protégé par `pcall` : si le singleton est absent de
> cette version de DCS ou de cette carte, la recherche passe au palier 2 au lieu d'échouer.

##### `veafUnits.settleGroup(units, honourDeclaredPosition)`

Décale **le groupe entier**, d'un seul bloc, jusqu'à une clairière assez grande pour le contenir.
`veaf.findSpawnPoint` ne place que le **centre** du groupe ; `veafUnits.placeGroup` répartit ensuite
les véhicules autour de ce centre sans regarder le décor, si bien qu'une batterie posée en terrain
dégagé peut avoir la moitié de ses pièces dans les arbres.

Tous les véhicules subissent **le même déplacement**, donc les distances entre eux ne changent pas :
la formation est conservée. Un décalage véhicule par véhicule ne peut pas marcher — l'espacement
naturel d'une batterie est de 20 à 27 m alors que le point libre le plus proche que DCS sache
proposer est à 52 m.

**Comment il cherche :** il balaie des anneaux de rayon croissant autour du groupe, le plus proche
d'abord, et garde le premier décalage où chaque véhicule est sur un terrain praticable **et** passe la
petite sonde de décor (`Disposition.getSimpleZones` interrogé sur un seul point : 5 m libres dans un
rayon de 20 m). Il ne demande jamais à `Disposition` de proposer une clairière : cette requête-là
n'est pas déterministe et ne renvoie rien là où un groupe a le plus besoin de bouger (mesuré le
2026-09-26).

**Paramètres :**

- `units` — la liste des unités, telle que `veafUnits.placeGroup` l'a renseignée
- `honourDeclaredPosition` — à `true`, l'appelant déclare **maîtriser lui-même le placement** et rien
  ne bouge. Même contrat que `VeafGroupSpawn:honouringDeclaredPosition()`, et explicite pour la même
  raison : un rayon nul est la valeur par **défaut** du code, pas une intention. Mesuré le 2026-09-25
  sur GermanyCW-v6, 100 des 118 commandes de spawn d'un lancement passent `radius 0` — c'est-à-dire
  toutes les batteries que ce lot doit décaler.

**Retourne :** la distance dont le groupe a été déplacé, `0` s'il n'a pas bougé.

**Ne déplace jamais :** un groupe contenant une unité aérienne, navale ou un statique naval ; un
convoi ; un appelant qui a posé `honourDeclaredPosition` ; une mission ayant mis
`veaf.doNotAvoidScenery` à `true` ; et le contenu de l'éditeur de mission, qui passe par
`VeafGroupSpawn:honouringDeclaredPosition()` et ne vient jamais ici.

**Réglages :**

- `veafUnits.SETTLE_MAX_TRANSLATION` (défaut 300) — distance de déplacement acceptable, en mètres,
  et rayon jusqu'où le balayage cherche. Au-delà, le groupe reste où il est.
- `veafUnits.SETTLE_SWEEP_STEP` (défaut 20) — écart entre deux anneaux du balayage, et entre deux
  décalages sur un même anneau, en mètres.
- `veafUnits.SETTLE_SWEEP_PROBE_BUDGET` (défaut 1000) — nombre maximal de sondes par groupe. Tout se
  passe dans la frame du spawn : c'est l'à-coup qu'un groupe sans issue coûte à chaque activation
  (une sonde ≈ 0,38 ms, mesuré le 2026-09-26).

##### `veaf.getLandHeight(vec3)`

Obtient la hauteur du terrain aux coordonnées.

**Paramètres :**

- `vec3` (vec3) — Position

**Retourne :** `number` — Altitude du terrain en mètres

##### `veaf.headingBetweenPoints(point1, point2)`

Calcule le cap de point1 vers point2.

**Paramètres :**

- `point1` (vec2) — Point de départ `{x, y}` ; la fonction lit `x` et `y`, pas `z`
- `point2` (vec2) — Point de destination `{x, y}`

**Retourne :** `number` — Cap en **radians**, de 0 à 2π

##### `veaf.getBearingAndRangeFromTo(fromPoint, toPoint)`

Calcule le relèvement et la distance entre deux points.

**Paramètres :**

- `fromPoint` (vec3) — Point de départ
- `toPoint` (vec3) — Point de destination

**Retourne :** `number, number, number, number` — Relèvement (degrés, arrondi), distance (mètres), distance (km, arrondie), distance (NM, arrondie)

**Exemple :**
```lua
local bearing, range = veaf.getBearingAndRangeFromTo(pos1, pos2)
veaf.loggers.get(veaf.Id):info("Cible au %d° pour %.0f mètres", bearing, range)
```

##### `veaf.computeLLFromString(value)`

Parse une latitude/longitude depuis une chaîne.

**Paramètres :**

- `value` (string) — Chaîne Lat/Lon (plusieurs formats acceptés)

**Retourne :** `number, number` — Latitude puis longitude, ou `nil` si la chaîne est illisible

**Formats acceptés :**

- DMS : `N 43°15'30" E 005°45'20"`, ou `N43:15:30E005:45:20`
- Degrés et minutes décimales : `N43:15.5E005:45.33`
- Degrés décimaux : `N43.258333E005.755556` (les lettres d'hémisphère sont obligatoires)
- MGRS : `37T GG 12345 12345`, avec ou sans espaces

##### `veaf.computeCoordinatesOffsetFromRoute(startingPoint, destinationPoint, distanceFromStartingPoint, offset)`

Calcule une position décalée par rapport à une route.

**Paramètres :**

- `startingPoint` (vec3) — Début de route
- `destinationPoint` (vec3) — Fin de route
- `distanceFromStartingPoint` (number) — Distance le long de la route (mètres)
- `offset` (number) — Décalage perpendiculaire (mètres, positif = droite)

**Retourne :** `vec3` — Position décalée

#### Fonctions d'unités et groupes

##### `veaf.addUnit(group, spawnSpot, dispersion, unitType, unitName, skill)`

Ajoute une unité à une définition de groupe.

**Paramètres :**

- `group` (table) — Table de définition du groupe
- `spawnSpot` (vec3) — Position de spawn
- `dispersion` (number) — Rayon de dispersion (mètres)
- `unitType` (string) — Nom de type DCS de l'unité
- `unitName` (string) — Nom de l'unité
- `skill` (string) — Niveau de compétence : "Average", "Good", "High", "Excellent", "Random"

**Retourne :** Rien — l'unité est ajoutée à `group` ; si aucun point ne convient, rien n'est ajouté et un message est écrit dans le log

##### `veaf.getAveragePosition(group)`

Obtient la position centrale du groupe.

**Paramètres :**

- `group` (DCS Group ou string) — Groupe ou nom de groupe

**Retourne :** `vec3` — Position moyenne, ou `nil` si le groupe est introuvable ou vide

##### `veaf.getAvgGroupPos(groupName)`

Obtient la position moyenne d'un groupe par son nom.

**Paramètres :**

- `groupName` (string) — Nom du groupe

**Retourne :** `vec3` — Position moyenne ou nil

##### `veaf.moveGroupAt(groupName, leadUnitName, heading, speed, timeInSeconds, endPosition, pMiddlePointDistance)`

Déplace un groupe dans une direction et à une vitesse données.

**Paramètres :**

- `groupName` (string) — Groupe à déplacer
- `leadUnitName` (string) — Nom de l'unité leader
- `heading` (number) — Direction en degrés
- `speed` (number) — Vitesse en m/s
- `timeInSeconds` (number) — Durée du déplacement
- `endPosition` (vec3, optionnel) — Position finale
- `pMiddlePointDistance` (number, optionnel) — Distance du waypoint intermédiaire

**Retourne :** `boolean` — Indicateur de succès

##### `veaf.moveGroupTo(groupName, pos, speed, altitude)`

Déplace un groupe vers une position.

**Paramètres :**

- `groupName` (string) — Nom du groupe
- `pos` (vec3) — Destination
- `speed` (number) — Vitesse en m/s, obligatoire
- `altitude` (number, optionnel) — Altitude forcée (défaut : 0)

**Retourne :** `boolean` — Succès

##### `veaf.readyForCombat(group, alarm, disperseTime)`

Prépare un groupe terrestre au combat.

**Paramètres :**

- `group` (DCS Group ou string) — Groupe ou nom de groupe
- `alarm` (number, optionnel) — État d'alarme DCS de 0 à 2 (défaut : `veaf.defaultAlarmState`, soit 2) ; une valeur hors bornes prend le défaut
- `disperseTime` (number, optionnel) — Temps de dispersion sous attaque, en secondes (défaut : 0)

**Retourne :** Rien

**Description :** Active l'IA du groupe, règle son état d'alarme et sa dispersion, et passe sa ROE en `WEAPON_FREE`.

##### `veaf.getGroupsOfCoalition(coa)`

Obtient tous les groupes d'une coalition.

**Paramètres :**

- `coa` (coalition, optionnel) — Filtre de coalition (défaut : tous)

**Retourne :** `table` — Tableau d'objets DCS Group

##### `veaf.getUnitsOfCoalition(includeStatics, coa)`

Obtient toutes les unités d'une coalition.

**Paramètres :**

- `includeStatics` (boolean) — Inclure les objets statiques
- `coa` (coalition, optionnel) — Filtre de coalition

**Retourne :** `table` — Tableau d'objets unités/statiques

##### `veaf.findUnitsInCircle(center, radius, includeStatics, onlyTheseUnits)`

Trouve les unités dans une zone circulaire.

**Paramètres :**

- `center` (vec3) — Centre du cercle
- `radius` (number) — Rayon en mètres
- `includeStatics` (boolean, optionnel) — Inclure les statiques
- `onlyTheseUnits` (table, optionnel) — Liste de **noms** d'unités ou de statiques, à examiner seuls

**Retourne :** `table` — Table indexée par nom d'unité : `{ [nom] = unité }` ; l'opérateur `#` y vaut 0

**Exemple :**
```lua
local targetPos = {x=1000, y=0, z=2000}
local unitsNearby = veaf.findUnitsInCircle(targetPos, 500, false)
veaf.loggers.get(veaf.Id):info("Trouvé %d unités", veaf.length(unitsNearby))
```

##### `veaf.isUnitInZone(unitOrName, zoneOrName)`

Vérifie si une unité est dans une zone trigger.

**Paramètres :**

- `unitOrName` (DCS Unit ou string) — Unité ou nom d'unité
- `zoneOrName` (DCS Zone ou string) — Zone ou nom de zone

**Retourne :** `boolean` — True si dans la zone

##### `veaf.isUnitAlive(unit)`

Vérifie si une unité existe et est active.

**Paramètres :**

- `unit` (DCS Unit) — Objet unité ; un nom ne convient pas (voir `veaf.fixUnitsTable`)

**Retourne :** `boolean` — True si en vie

##### `veaf.getUnitLifeRelative(unit)`

Obtient la santé d'une unité, rapportée à sa vie initiale.

**Paramètres :**

- `unit` (DCS Unit) — Objet unité ; un nom ne convient pas

**Retourne :** `number` — Ratio de 0 à 1 ; 0 si l'unité n'est pas en vie ; la vie brute pour un objet sans vie initiale (statique)

##### `veaf.fixUnitsTable(unitsOrNames)`

Convertit les noms d'unités en objets unités.

**Paramètres :**

- `unitsOrNames` (table) — Tableau d'unités ou noms d'unités

**Retourne :** `table` — Tableau d'objets unités

#### Génération de routes

##### `veaf.generateVehiclesRoute(startPoint, destination, onRoad, speed, groupName)`

Génère une route de déplacement véhicule.

Signature complète : `veaf.generateVehiclesRoute(startPoint, destination, onRoad, speed, patrol, groupName)`.

**Paramètres :**

- `startPoint` (vec3) — Position de départ
- `destination` (string) — Nom d'un point nommé (`veafNamedPoints`) ou coordonnée lisible par `veaf.computeLLFromString`
- `onRoad` (boolean, optionnel) — Utiliser les routes (défaut : false)
- `speed` (number, optionnel) — Vitesse en **km/h** (défaut : `veaf.DEFAULT_GROUND_SPEED_KPH`, soit 30)
- `patrol` (boolean, optionnel) — À `true`, ajoute un retour au départ et lance `veaf.PatrolWatchdog` pour répéter la route (défaut : false)
- `groupName` (string, optionnel) — Nom du groupe, exigé quand `patrol` vaut `true`

**Retourne :** `table` — Table de route, ou `nil` si la destination est introuvable (le pilote reçoit un message)

**Structure de la table de route :**
```lua
{
  [1] = {
    x = number,
    y = number,  -- axe est-ouest (le z d'un vec3)
    alt = number,
    action = "Off Road",  -- premier point ; ensuite "On Road" sur route, "Diamond" hors route
    speed = number,  -- en m/s (vitesse en km/h divisée par 3,6)
    type = "Turning Point",
  },
  -- ... plus de waypoints
}
```

##### `veaf.PatrolWatchdog(groupName, patrolRoute, speed, firstPass)`

Surveille une route de patrouille et la répète.

**Paramètres :**

- `groupName` (string) — Nom du groupe
- `patrolRoute` (table) — Table de route
- `speed` (number) — Vitesse en m/s
- `firstPass` (string ou false) — État interne de la surveillance : `"notSeen"` au lancement, puis `"seenOnce"` ou `false`

**Retourne :** Rien (se reprogramme automatiquement)

#### Fonctions d'information

##### `veaf.getTankerData(tankerGroupName)`

Obtient les informations d'un ravitailleur.

**Paramètres :**

- `tankerGroupName` (string) — Nom du groupe ravitailleur

**Retourne :** `table` — Données lues dans la mission, ou `nil` si le groupe n'est pas placé dans l'éditeur ; chaque champ manque quand la mission ne le renseigne pas

**Structure de données ravitailleur :**
```lua
{
  tankerCallsign = "Texaco11",  -- callsign.name de la première unité
  tankerFrequency = 251,  -- fréquence du groupe, si la communication est active
  tankerTacanChannel = 61,  -- canal de la première tâche TACAN trouvée dans la route
  tankerTacanMode = "Y",  -- modeChannel de cette tâche
  tankerTacanTask = {},  -- la tâche TACAN elle-même
}
```

##### `veaf.getCarrierATCdata(carrierGroupName, carrierUnitName)`

Obtient les données ATC d'un porte-avions.

**Paramètres :**

- `carrierGroupName` (string) — Nom du groupe porte-avions
- `carrierUnitName` (string) — Nom de l'unité porte-avions dans ce groupe, obligatoire

**Retourne :** `table` — Données ATC, ou `nil` si le groupe n'est pas placé dans l'éditeur ; chaque champ manque quand la mission ne le programme pas

**Structure de données ATC :**
```lua
{
  tower = "127.50 AM (Check Freq. Plan)",  -- fréquence et modulation de l'unité
  tacan = "73X (TRU)",  -- tâche ActivateBeacon : canal, mode, indicatif
  icls = 13,  -- tâche ActivateICLS : canal
  link4 = "336.00MHz",  -- tâche ActivateLink4
  acls = true,  -- tâche ActivateACLS présente
}
```

##### `veaf.getGroupData(groupIdent)`

Obtient les données brutes DCS d'un groupe.

**Paramètres :**

- `groupIdent` (string ou number) — Nom ou ID du groupe

**Retourne :** `table` — Table de données DCS du groupe

##### `veafWeatherData.getWeatherString(vec3, dcsElementName, unitSystem, iSurfaceAltitudeMeters)`

Génère un rapport météo sous forme de texte pour une position. Le système d'unités et l'inclusion des données LASTE sont déduits de l'élément DCS fourni (ex. : un A-10 active automatiquement le LASTE).

**Paramètres :**

- `vec3` (vec3) — Position pour le rapport
- `dcsElementName` (string, optionnel) — Nom d'un élément DCS (unité/base) servant à déduire le système d'unités et le LASTE
- `unitSystem` (string, optionnel) — Système d'unités ; par défaut déduit de l'élément
- `iSurfaceAltitudeMeters` (number, optionnel) — Altitude du sol en mètres

**Retourne :** `string` — Texte du rapport météo

**Exemple de sortie :**
```
Weather at position:
QNH: 29.92 inHg (1013 hPa)
Temperature: 15°C (59°F)
Wind: 270° at 10 kts
```

#### Fonctions de sortie

##### `veaf.outTextForUnit(unitName, message, duration, forAllGroup)`

Affiche un message texte à une unité.

**Paramètres :**

- `unitName` (string) — Nom de l'unité cible
- `message` (string) — Texte du message
- `duration` (number) — Durée d'affichage en secondes, transmise telle quelle à DCS
- `forAllGroup` (boolean, optionnel) — Afficher à tous les membres du groupe

**Retourne :** Rien

Un message vide est refusé.
Si l'unité nommée a disparu, rien n'est affiché : le message lui était destiné, pas à tout le serveur.
Sans `unitName`, le message s'affiche à tous.

**Exemple :**
```lua
veaf.outTextForUnit("Viper 1-1", "Cible détruite !", 10, true)
```

##### `veaf.outTextForGroup(unitName, message, duration)`

Affiche un texte à tout le groupe.

**Paramètres :**

- `unitName` (string) — N'importe quelle unité du groupe
- `message` (string) — Texte du message
- `duration` (number, optionnel) — Durée en secondes

**Retourne :** Rien

#### Fonctions de conversion

##### `veaf.convertMachSpeed(mach, altitude, temperature)`

Convertit un nombre Mach en vitesses vraie (TAS) et indiquée (IAS).

**Paramètres :**

- `mach` (number) — Nombre Mach
- `altitude` (number, optionnel) — Altitude en mètres (défaut : 10000)
- `temperature` (number, optionnel) — Température de l'air en °C (défaut : atmosphère standard à cette altitude)

**Retourne :** `table` — La table de `veaf.convertSpeeds`

##### `veaf.convertTrueAirSpeed(ktas, altitude, temperature)`

Convertit une vitesse vraie en Mach et en vitesse indiquée.

**Paramètres :**

- `ktas` (number) — Vitesse vraie en nœuds
- `altitude` (number, optionnel) — Altitude en mètres (défaut : 10000)
- `temperature` (number, optionnel) — Température de l'air en °C (défaut : atmosphère standard)

**Retourne :** `table` — La table de `veaf.convertSpeeds`

##### `veaf.convertIndicatedAirSpeed(kias, altitude, temperature)`

Convertit une vitesse indiquée en Mach et en vitesse vraie.

**Paramètres :**

- `kias` (number) — Vitesse indiquée en nœuds
- `altitude` (number, optionnel) — Altitude en mètres (défaut : 10000)
- `temperature` (number, optionnel) — Température de l'air en °C (défaut : atmosphère standard)

**Retourne :** `table` — La table de `veaf.convertSpeeds`

##### `veaf.convertSpeeds(mach, kias, ktas, altitude, temperature, pressure)`

Convertit entre formats de vitesse.

**Paramètres :**

- `mach` (number, optionnel) — Nombre Mach
- `kias` (number, optionnel) — Vitesse indiquée (nœuds)
- `ktas` (number, optionnel) — Vitesse vraie (nœuds)
- `altitude` (number, optionnel) — Altitude en mètres (défaut : 10000)
- `temperature` (number, optionnel) — Température de l'air en °C (défaut : atmosphère standard)
- `pressure` (number, optionnel) — Pression statique en **Pa** (défaut : atmosphère standard)

**Retourne :** `table` — `{Mach, KIAS, KTAS, IAS_ms, TAS_ms}` (nœuds et m/s)

**Exemple :**
```lua
local speeds = veaf.convertSpeeds(0.9, nil, nil, 10000)
-- Résultat : speeds.Mach = 0.9, speeds.KIAS et speeds.KTAS calculés
```

##### `veaf.getMagneticDeclination()`

Obtient la déclinaison magnétique du théâtre actuel.

**Retourne :** `number` — Déclinaison en degrés

##### `veaf.getWind(point)`

Obtient le vent à une position.

**Paramètres :**

- `point` (vec3) — Position

**Retourne :** `number, number, vec3` — Direction d'où vient le vent (degrés), force (m/s), vecteur vent brut de DCS

#### Fonctions mathématiques et utilitaires

##### `veaf.round(num, numDecimalPlaces)`

Arrondit un nombre à un nombre de décimales.

**Paramètres :**

- `num` (number) — Nombre à arrondir
- `numDecimalPlaces` (number, optionnel) — Nombre de décimales (défaut : 0)

**Retourne :** `number` — Nombre arrondi

##### `veaf.getRandomizableNumeric(val)`

Parse une valeur numérique randomisable.

**Paramètres :**

- `val` (string ou number) — Valeur comme "2-6" ou "5"

**Retourne :** `number` — Valeur aléatoire dans la plage

**Exemple :**
```lua
local size = veaf.getRandomizableNumeric("3-7")
-- Résultat : Nombre aléatoire entre 3 et 7
```

##### `veaf.invertHeading(heading)`

Obtient le cap opposé.

**Paramètres :**

- `heading` (number) — Cap en degrés

**Retourne :** `number` — Cap opposé (0-360)

##### `veaf.laserCodeToDigit(code)`

Découpe un code laser en ses quatre chiffres.

**Paramètres :**

- `code` (number) — Code laser (ex : 1688)

**Retourne :** `table` — `{thousands, hundreds, tens, units}` ; pour 1688 : `{thousands=1, hundreds=6, tens=8, units=8}`

#### Fonctions pays et coalition

##### `veaf.getCountryId(countryName)`

Obtient l'ID pays DCS à partir du nom.

**Paramètres :**

- `countryName` (string) — Nom du pays, sans distinction de casse (ex : "USA", "Russia")

**Retourne :** `number` — ID du pays, ou **0** si le pays est inconnu ; attention, 0 est aussi l'ID de la Russie

##### `veaf.getCountryName(countryId)`

Obtient le nom du pays à partir de l'ID.

**Paramètres :**

- `countryId` (number) — ID pays DCS

**Retourne :** `string` — Nom du pays

##### `veaf.getCountryForCoalition(coalition)`

Obtient le pays par défaut pour une coalition.

**Paramètres :**

- `coalition` (coalition ou string) — ID de coalition (défaut : 1, rouge), ou nom `"red"`/`"blue"`/`"neutral"`

**Retourne :** `string` — Nom de pays en minuscules : le premier pays de cette coalition dans la mission

Les pays `usa` et `russia` passent en tête de liste quand ils appartiennent à la coalition.
Sinon, la fonction prend le premier pays par ordre alphabétique.

##### `veaf.getCoalitionForCountry(countryName, asNumber)`

Obtient la coalition pour un pays.

**Paramètres :**

- `countryName` (string) — Nom du pays
- `asNumber` (boolean, optionnel) — Retourner un nombre (0, 1, 2) au lieu d'un nom

**Retourne :** `string` ou `number` — `"red"`, `"blue"` ou `"neutral"`, ou leur valeur 1, 2, 0 avec `asNumber` ; `nil` si le pays est inconnu

##### `veaf.getAirbaseForCoalition(airbase_name, coa)`

Obtient l'objet aérodrome pour une coalition.

**Paramètres :**

- `airbase_name` (string) — Nom de l'aérodrome
- `coa` (coalition) — Coalition

**Retourne :** `DCS Airbase` — Objet aérodrome ou nil

#### Fonctions aérodromes

##### `veaf.findDcsAirbase(name)`

Trouve un aérodrome DCS par nom (insensible à la casse).

**Paramètres :**

- `name` (string) — Nom de l'aérodrome

**Retourne :** `DCS Airbase` — Objet aérodrome ou nil

##### `veaf.silenceAtcOnAllAirbases()`

Désactive l'ATC sur tous les aérodromes.

**Retourne :** Rien

**Description :** Utile pour l'immersion ou pour éviter les conflits ATC.

##### `veaf.loadAirbasesLife0()`

Charge les données de santé initiale des aérodromes.

**Retourne :** Rien

**Description :** `veaf.lua` l'appelle déjà au chargement : une mission n'a pas besoin de l'appeler.

##### `veaf.getAirbaseLife(airbase_name, percentage, loading)`

Obtient la santé/dommages d'un aérodrome.

**Paramètres :**

- `airbase_name` (string) — Nom de l'aérodrome
- `percentage` (boolean, optionnel) — Retourner un ratio au lieu de points de vie
- `loading` (boolean, optionnel) — Mode chargement, utilisé par `veaf.loadAirbasesLife0`

**Retourne :** `number` — Points de vie bruts, ou ratio de 0 à 1 avec `percentage` ; `-1` si l'aérodrome n'a pas de vie mesurable

##### `veaf.getPolygonFromUnits(unitNames)`

Crée un polygone à partir des positions d'unités-repères.

!!! warning "Les unités-repères sont détruites"

    La fonction lit la position de chaque unité, puis la détruit (`unit:destroy()`).
    Ne passez que des unités placées pour servir de repères.

**Paramètres :**

- `unitNames` (table) — Tableau de noms d'unités ; un nom de groupe prend la première unité du groupe

**Retourne :** `table` — Tableau de positions vec3

#### Fonctions de zones trigger

##### `veaf.getTriggerZone(zoneName)`

Obtient une zone trigger par nom.

**Paramètres :**

- `zoneName` (string) — Nom de la zone

**Retourne :** `DCS Zone` — Objet zone ou nil

##### `veaf.getZoneProperty(zoneName, key)`

Lit une propriété de zone trigger, telle que saisie par le mission maker dans l'éditeur.

DCS stocke ces propriétés sous forme de **tableau de paires** `{ key = "…", value = "…" }`,
jamais de dictionnaire, et **toute valeur est une chaîne**. Ces trois accesseurs remplacent le
parcours linéaire et le `tonumber` que chaque appelant devrait écrire.

**Paramètres :**

- `zoneName` (string) — Nom de la zone
- `key` (string) — Nom de la propriété

**Retourne :** `string` — ou `nil` si la zone, ses propriétés ou la clé sont absentes

##### `veaf.getZonePropertyBoolean(zoneName, key, default)`

Lit une propriété comme booléen. Accepte `true`/`false` sans distinction de casse ; toute autre
valeur est un échec de lecture et rend `default` — une coquille ne peut donc pas se lire
silencieusement comme `false`.

**Paramètres :**

- `zoneName` (string) — Nom de la zone
- `key` (string) — Nom de la propriété
- `default` (boolean) — Valeur rendue si absente ou illisible

**Retourne :** `boolean`

##### `veaf.getZonePropertyNumber(zoneName, key, default, min, max)`

Lit une propriété comme nombre, **borné** dans un intervalle optionnel. Borne au lieu de
rejeter : un mission maker qui saisit une valeur absurde obtient la borne, pas un module mort.

**Paramètres :**

- `zoneName` (string) — Nom de la zone
- `key` (string) — Nom de la propriété
- `default` (number) — Valeur rendue si absente ou non numérique
- `min` (number, optionnel) — Borne basse
- `max` (number, optionnel) — Borne haute

**Retourne :** `number`

#### Fonctions de contrôle de mission

##### `veaf.endMissionAt(endTimeHour, endTimeMinute, checkIntervalInSeconds, checkMessage, ...)`

Planifie la fin de mission à une heure précise.

**Paramètres :**

- `endTimeHour` (number) — Heure (0-23)
- `endTimeMinute` (number) — Minute (0-59)
- `checkIntervalInSeconds` (number) — Fréquence de vérification
- `checkMessage` (string, optionnel) — Message affiché tel quel à chaque vérification, sans formatage
- `delay1`, `message1`, `delay2`, `message2`, `delay3`, `message3` (optionnels) — Jusqu'à trois avertissements avant la fin : chaque message s'affiche, puis la fonction attend le délai associé, en secondes

**Retourne :** Rien

À l'heure dite, après les avertissements, la fonction affiche le message de fin et passe le **flag 666** à 1.
C'est un trigger de la mission, à poser dans l'éditeur, qui doit terminer la mission sur ce flag.

**Exemple :**
```lua
-- Fin de mission à 14:30, avec un avertissement 10 minutes avant la fin effective
veaf.endMissionAt(14, 30, 60, nil, 600, "La mission se termine dans 10 minutes")
```

##### `veaf.getDcsTypeName(dcsElementName)`

Obtient le nom de type DCS d'un élément.

**Paramètres :**

- `dcsElementName` (string) — Nom de l'élément DCS

**Retourne :** `string` — Nom de type

#### Fonctions de sérialisation

##### `veaf.p(o, level, skip, includeMeta, dontRecurse)`

Sérialise/affiche joliment un objet.

**Paramètres :**

- `o` (any) — Objet à sérialiser
- `level` (number, optionnel) — Niveau d'indentation
- `skip` (table, optionnel) — Clés à ignorer
- `includeMeta` (boolean, optionnel) — Inclure les métatables
- `dontRecurse` (boolean, optionnel) — À `true`, ne descend pas dans les tables imbriquées

**Retourne :** `string` — Représentation sérialisée

Un vec3 s'écrit sur une ligne, `{x=…, z=…, y=…}` ; `nil` s'écrit `[nil]`, un booléen `[true]` ou `[false]`.

**Exemple :**
```lua
local data = {name = "Strike", units = {1, 2, 3}}
veaf.loggers.get(veaf.Id):info("data=%s", veaf.p(data))
-- Sortie (une clé par ligne, triées) :
--  .name=Strike
--  .units=
--   .1=1
--   .2=2
--   .3=3
```

##### `veaf.serialize(name, value, level)`

Sérialise une valeur en code Lua.

**Paramètres :**

- `name` (string) — Nom de variable
- `value` (any) — Valeur à sérialiser
- `level` (number, optionnel) — Niveau d'indentation

**Retourne :** `string` — Chaîne de code Lua

##### `veaf.exportAsJson(data, name, jsonify, filename, export_path)`

Exporte des données vers un fichier JSON de la forme `{ "name": [ … ] }`.

**Paramètres :**

- `data` (table) — Données à exporter, parcourues par `pairs`
- `name` (string) — Nom de la clé racine du fichier
- `jsonify` (function) — Fonction `function(key, value) return string end` qui écrit une entrée JSON
- `filename` (string, optionnel) — Nom du fichier de sortie (défaut : `name .. ".json"`)
- `export_path` (string, optionnel) — Répertoire d'export, terminé par un séparateur (défaut : `VEAF_EXPORT_DIR`, sinon `lfs.writedir()`, sinon `TEMP`)

**Retourne :** Rien ; sans répertoire utilisable ou si le fichier ne s'ouvre pas, la fonction ne fait rien

**Exemple :**
```lua
local missions = {
  {name = "CAP Alpha", type = "air"},
  {name = "Strike Bravo", type = "ground"}
}
veaf.exportAsJson(missions, "missions", function(key, value)
  return "    " .. veaf.json.stringify(value)
end, "missions.json")
```

#### Autres fonctions publiques

Ces fonctions de `veaf.lua` servent aussi aux mission makers et aux auteurs de modules.

##### `veaf.registerModule(id, initFn, defaults, order)`

Enregistre un module auprès du framework.

**Paramètres :**

- `id` (string) — Identifiant du module (`veafX.Id`)
- `initFn` (function) — Fonction sans argument qui initialise le module
- `defaults` (table, optionnel) — Valeurs par défaut fusionnées dans `veaf.config[id]`, sans écraser une valeur déjà posée
- `order` (number, optionnel) — Ordre d'initialisation voulu (défaut : 100)

**Retourne :** Rien

##### `veaf.getConfig(moduleId)`, `veaf.setConfig(moduleId, key, value)`, `veaf.isEnabled(moduleId)`

Lisent et écrivent la configuration d'un module, `veaf.config[moduleId]`.

- `getConfig` retourne la table de configuration du module, ou une table vide.
- `setConfig` pose une clé ; une clé `logLevel` règle aussitôt le niveau propre du logger du module.
- `isEnabled` retourne `true` sauf si la configuration pose `enable = false`.

##### `veaf.safeNumber(value, options)`

Convertit un paramètre de marqueur en nombre, sans jamais lever d'erreur.

**Paramètres :**

- `value` (any) — Valeur saisie
- `options` (table, optionnel) — `default` si la valeur n'est pas un nombre, `min` et `max` pour borner

**Retourne :** `number` — La valeur bornée, ou `options.default`

##### `veaf.safeNumberInRange(value, min, max)`

Convertit un paramètre en nombre et le **rejette** s'il sort de `[min, max]`.

**Retourne :** `number` ou `nil`

##### `veaf.reportUnknownParameters(options, moduleLabel, requesterCoalition)`

Signale au pilote, en un seul message, les mots-clés de marqueur qu'aucune règle ne reconnaît, avec une suggestion.

**Paramètres :**

- `options` (table) — Table produite par `veaf.parseMarkerText` avec `reportUnknownKeys`
- `moduleLabel` (string) — `Id` du module appelant, le préfixe de ses lignes de log
- `requesterCoalition` (number, optionnel) — Camp qui a posé le marqueur ; `nil` pour tous

**Retourne :** `boolean` — `true` si quelque chose a été signalé ; l'appelant abandonne alors la commande

##### `veaf.parseMarkerText(text, spec)`

Analyse le texte d'un marqueur selon la spécification déclarée par un module (`commands`, `parameters`, `separator`, `validate`…).
Les règles prêtes à l'emploi sont dans `veaf.markerRules` (`number`, `boundedNumber`, `text`, `flag`…).

**Retourne :** `table` — Les options lues, ou `nil` si le texte n'est pas une commande de ce module

##### `veaf.getUnitsInTriggerZone(zoneName, unitNames, moduleId)`

Retourne les unités de la liste qui sont dans une zone trigger, circulaire ou quadrilatère.

**Paramètres :**

- `zoneName` (string) — Nom de la zone
- `unitNames` (table) — Noms des unités à tester
- `moduleId` (string, optionnel) — `Id` du module appelant, pour le log d'erreur

**Retourne :** `table` — Les unités dans la zone, ou `nil` si la zone manque ou si sa forme est illisible (à distinguer d'une zone vide)

##### `veaf.isGroupCombatEffective(groupOrName)`

Dit si un groupe peut encore combattre : un site SAM sans radar de poursuite ne le peut plus, même s'il lui reste des lanceurs.

**Paramètres :**

- `groupOrName` (DCS Group ou string) — Groupe ou nom de groupe

**Retourne :** `boolean` — `false` si le groupe a disparu, est vide ou ne peut plus combattre

Les groupes particuliers se déclarent dans `veaf.ImportantUnitsByGroupPattern`.

##### `veaf.findGroupByPartialName(name)`

Retrouve un groupe à partir du nom donné à un spawn, que VEAF décore (`arty-1` devient `[b]-arty-1#7`).

**Retourne :** `DCS Group` ou `nil` ; en cas d'ambiguïté, `nil` puis la liste des noms candidats

##### `veaf.isTerrainValid(point, surfaces)`

Dit si un point est sur l'une des surfaces données.

**Paramètres :**

- `point` (vec2 ou vec3) — Point à tester
- `surfaces` (table ou string) — Nom de surface ou liste de noms (`veaf.DRIVABLE_TERRAIN`, `veaf.OPEN_WATER`, `veaf.WATER_TERRAIN`…)

**Retourne :** `boolean`

##### `veaf.resolveSideAndCountry(countryName, carrierSide)`

Choisit le camp et le pays d'un spawn `country X`.
Un pays absent des coalitions de la mission prend le camp de la commande, avec un pays de ce camp et un avertissement dans le log.

**Retourne :** `number, string` — Le camp (0, 1 ou 2) puis le pays à utiliser

##### `veaf.getStaticsOfCoalition(coa)`, `veaf.getUnitsNamesOfCoalition(includeStatics, coa)`, `veaf.getUnitsOfAllCoalitions(includeStatics)`

Compléments de `veaf.getUnitsOfCoalition` : les statiques d'une coalition, les **noms** des unités, ou les unités de toutes les coalitions.

##### `veaf.diag(loggerId, text, ...)`

Écrit une ligne préfixée `DIAG|` au niveau info, quel que soit le niveau du module, quand `veaf.Diagnostics` vaut `true`.
Sert à une session surveillée : activez-le par `module_settings` dans `mission.yaml`, puis désactivez-le.

##### Alias de `veafGeo`

`veafGeo.lua` expose aussi ces fonctions sous `veaf.` :

- `veaf.getRandomPointInCircle(point, radius)` — Point aléatoire dans un cercle, en vec2 `{x, y}`
- `veaf.toStringLL(lat, lon, acc, dms)` — Coordonnée lat/lon en texte
- `veaf.toStringMGRS(mgrs, acc)` — Coordonnée MGRS en texte
- `veaf.toStringBR(reference, position, altitude, metric)` — Relèvement et distance en texte
- `veaf.pointInPolygon(point, polygon, maxAltitude)` — Le point est-il dans le polygone ?
- `veaf.getUnitsInPolygon(unitNames, polygon, maxAltitude)` — Unités dans un polygone
- `veaf.getUnitsInCircularZone(unitNames, zoneName)` — Unités dans une zone circulaire
- `veaf.getAvgGroupPos(groupName)` — Position moyenne d'un groupe

#### Classe Logger

La classe `veaf.Logger` fournit un logging structuré avec des niveaux.

##### Créer des loggers

```lua
-- Loggers globaux
veaf.loggers.setBaseLevel(veaf.Logger.LEVEL["info"])  -- Plafond global : un nombre
local logger = veaf.loggers.new("MYMODULE", "debug")  -- Créer un logger
local existingLogger = veaf.loggers.get("MYMODULE")  -- Obtenir un existant

-- Loggers d'instance
local myLogger = veaf.Logger:new("MYMODULE", "info")
```

##### Méthodes du logger

**`logger:setName(value)`**

Définit le nom du logger.

**`logger:setLevel(value, force)`**

Définit le niveau de logging.

**Paramètres :**

- `value` (string ou number) — Niveau : "error", "warning", "info", "debug", "trace"
- `force` (boolean, optionnel) — Forcer le dépassement du niveau de base

**`logger:error(text, ...)`**

Logue un message d'erreur (niveau 1).

**Paramètres :**

- `text` (string) — Message avec marqueurs de format
- `...` — Arguments de format

**Exemple :**
```lua
logger:error("Échec du spawn %s à la position %s", groupName, veaf.vecToString(pos))
```

**`logger:warn(text, ...)`**

Logue un avertissement (niveau 2).

**`logger:info(text, ...)`**

Logue un message d'info (niveau 3).

**`logger:debug(text, ...)`**

Logue un message de débogage (niveau 4).

**`logger:trace(text, ...)`**

Logue un message de trace (niveau 5).

**`logger:wouldLogDebug()`**

Vérifie si le logging debug est activé.

**Retourne :** `boolean`

**`logger:wouldLogTrace()`**

Vérifie si le logging trace est activé.

**Retourne :** `boolean`

**Usage :**
```lua
if logger:wouldLogTrace() then
  -- Logging trace coûteux
  logger:trace("Données complexes : %s", veaf.p(largeTable))
end
```

##### Marqueurs carte pour le logging

**`logger:marker(id, header, message, position, markersTable, radius, fillColor)`**

Ajoute un marqueur carte pour le débogage.

**Paramètres :**

- `id` (number) — ID du marqueur
- `header` (string) — Texte d'en-tête
- `message` (string) — Message du marqueur
- `position` (vec3) — Position du marqueur
- `markersTable` (table, optionnel) — Suivi des marqueurs dans une table
- `radius` (number, optionnel) — Rayon du cercle
- `fillColor` (table, optionnel) — Couleur de remplissage `{r, g, b, a}`

**Retourne :** Rien

**`logger:markerArrow(id, header, message, positionStart, positionEnd, markersTable, lineType, fillColor)`**

Ajoute un marqueur flèche.

**Paramètres :**

- `id` (number) — ID du marqueur
- `header` (string) — Texte d'en-tête
- `message` (string) — Message
- `positionStart` (vec3) — Début de la flèche
- `positionEnd` (vec3) — Fin de la flèche
- `markersTable` (table, optionnel) — Suivi des marqueurs
- `lineType` (number, optionnel) — Type de ligne
- `fillColor` (table, optionnel) — Couleur

**`logger:markerQuad(id, header, message, points, markersTable, lineType, fillColor)`**

Ajoute un marqueur quadrilatère.

**Paramètres :**

- `id` (number) — ID du marqueur
- `header` (string) — En-tête
- `message` (string) — Message
- `points` (table) — Tableau de 4 points vec3
- `markersTable` (table, optionnel) — Suivi des marqueurs
- `lineType` (number, optionnel) — Type de ligne
- `fillColor` (table, optionnel) — Couleur

---

### veafEventHandler.lua

**Module ID :** `EVENTS`

**Objectif :** Gestion des événements DCS World et des callbacks

#### Constantes

##### Types d'événements

```lua
veafEventHandler.EVENTS = {
  [0] = { name = "S_EVENT_INVALID", id = 0, enabled = false },
  [1] = { name = "S_EVENT_SHOT", id = 1, enabled = true },
  -- ...
  [15] = { name = "S_EVENT_BIRTH", id = 15, enabled = true, delaycallback = true },
  -- ...
  [20] = { name = "S_EVENT_PLAYER_ENTER_UNIT", id = 20, enabled = true, delaycallback = true },
  -- ...
  [61] = { name = "S_EVENT_MAX", id = 61, enabled = false },
}
```

Chaque entrée est une table : `name` (nom de l'événement DCS), `id`, `enabled` (traitement actif) et, pour BIRTH et PLAYER_ENTER_UNIT, `delaycallback = true`.
Les événements vont de 0 (`S_EVENT_INVALID`) à 61 (`S_EVENT_MAX`) ; seuls ces deux-là sont désactivés par défaut.

##### Délai de callback

```lua
veafEventHandler.CALLBACK_DELAY = 0.5  -- secondes
```

#### Fonctions

##### `veafEventHandler.addCallback(name, events, callback)`

Enregistre une fonction callback d'événement.

**Paramètres :**

- `name` (string) — Nom unique du callback
- `events` (table ou nil) — Tableau d'ID/noms d'événements, ou nil pour tous
- `callback` (function) — Fonction callback

**Signature du callback :**
```lua
function callback(transformedEvent)
  -- transformedEvent est une table d'événement enrichie
end
```

**Retourne :** `boolean` — True si enregistré avec succès

**Exemple :**
```lua
-- Écouter tous les événements
veafEventHandler.addCallback("myHandler", nil, function(event)
  veaf.loggers.get("MYMODULE"):info("Événement : %s", event.type.name)
end)

-- Écouter des événements spécifiques
veafEventHandler.addCallback("birthHandler",
  {"S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT"},
  function(event)
    if event.initiator then
      veaf.loggers.get("MYMODULE"):info("Unité apparue : %s", event.initiator.unitName)
    end
  end
)

-- Écouter par ID d'événement
veafEventHandler.addCallback("shotHandler", {1, 23}, function(event)
  -- Gère S_EVENT_SHOT et S_EVENT_SHOOTING_START
end)
```

##### `veafEventHandler.completeUnit(unit)`

Obtient les informations complètes d'une unité DCS.

**Paramètres :**

- `unit` (DCS Unit) — Objet unité

**Retourne :** `table` — Table d'info unité

Retourne `nil` si `unit` vaut nil ou n'a pas de `getName`.

**Structure de l'info unité :**
```lua
{
  unitName = "Viper 1-1",
  unitCallsign = "Viper11",
  unitType = "F-16C_50",
  unitGroupName = "Viper Flight",
  unitGroupId = 123,
  unitCoalition = coalition.side.BLUE,
  unitCategory = Unit.Category.AIRPLANE,
  unitPilotName = "Nom du joueur",  -- si humain
  unitPilotUcid = "abc123...",       -- si humain connu de veafRemote
  unitLifePercent = 100.0
}
```

##### `veafEventHandler.completeUnitFromName(unitName)`

Obtient les informations d'unité à partir du nom.

**Paramètres :**

- `unitName` (string) — Nom de l'unité

**Retourne :** `table` — Table d'info unité (même structure que completeUnit)

**Exemple :**
```lua
local unitInfo = veafEventHandler.completeUnitFromName("Viper 1-1")
if unitInfo then
  veaf.loggers.get("MYMODULE"):info("L'unité %s est à %.0f%% de vie",
    unitInfo.unitName, unitInfo.unitLifePercent)
end
```

##### `veafEventHandler.checkEventKnown(eventNameOrId, warnOnly)`

Vérifie qu'un événement est reconnu par DCS.

**Paramètres :**

- `eventNameOrId` (string ou number) — Nom ou ID de l'événement
- `warnOnly` (boolean, optionnel) — Émet seulement un avertissement, sans erreur

**Retourne :** `boolean` — True si l'événement est connu

##### `veafEventHandler.setEventEnabled(eventNameOrId, enabled)`

Active ou désactive le traitement d'un événement.

**Paramètres :**

- `eventNameOrId` (string ou number) — Événement à contrôler
- `enabled` (boolean) — Indicateur d'activation

**Retourne :** Rien

**Exemple :**
```lua
-- Désactiver les événements de tir pour les performances
veafEventHandler.setEventEnabled("S_EVENT_SHOOTING_START", false)
veafEventHandler.setEventEnabled("S_EVENT_SHOOTING_END", false)
```

##### `veafEventHandler.isEventEnabled(eventNameOrId)`

Vérifie si le traitement d'un événement est activé.

**Paramètres :**

- `eventNameOrId` (string ou number) — Événement à vérifier

**Retourne :** `boolean` — True si activé, `nil` si l'événement est inconnu

##### `veafEventHandler.isEventDelayedCallback(eventNameOrId)`

Vérifie si un événement utilise un callback différé.

**Paramètres :**

- `eventNameOrId` (string ou number) — Événement à vérifier

**Retourne :** `boolean` — True si différé, `nil` si l'événement est inconnu ou non différé

**Description :** Certains événements comme BIRTH nécessitent des callbacks différés pour laisser DCS initialiser complètement les objets.

##### `veafEventHandler.initialize()`

Initialise le système de gestion des événements.

**Retourne :** Rien

**Description :** Appelé automatiquement lors de l'initialisation VEAF. Enregistre le handler d'événements DCS world.

#### Structure d'événement enrichi

Les événements passés aux callbacks sont enrichis de champs supplémentaires :

```lua
{
  -- Champs d'événement DCS repris tels quels
  time = number,                  -- Temps mission
  weapon = DCS_Weapon,            -- Objet arme (si applicable)
  birthPlace = number,            -- event.subPlace de DCS (pour BIRTH)
  dcsInitiator = DCS_Object,      -- Objet DCS déclencheur, non transformé
  dcsTarget = DCS_Object,         -- Objet DCS cible, non transformé

  -- Enrichissements VEAF
  type = {                        -- Entrée de veafEventHandler.EVENTS
    id = number,                  -- ID de l'événement DCS (pas de champ `id` à la racine)
    name = "S_EVENT_XXX",
    enabled = boolean,
    delaycallback = boolean       -- présent pour BIRTH et PLAYER_ENTER_UNIT
  },
  place = table,                  -- Info unité tirée de event.place (même structure que initiator)
  idx = number,                   -- ID du marqueur (événements marqueur)
  coordinates = vec3,             -- Position de l'événement
  text = string,                  -- Texte marqueur (pour événements marqueur)
  coalition = coalition,          -- ID coalition
  groupId = number,               -- ID du groupe

  -- Info unité enrichie (si initiator existe)
  initiator = {
    unitName = string,
    unitCallsign = string,
    unitType = string,
    unitGroupName = string,
    unitGroupId = number,
    unitCoalition = coalition,
    unitCategory = category,
    unitPilotName = string,       -- si humain
    unitPilotUcid = string,       -- si humain connu de veafRemote
    unitLifePercent = number
  },

  -- Info cible enrichie (si target existe)
  target = {
    -- même structure que initiator
  },

  -- Info arme (si une arme a tiré/touché)
  weaponName = string,            -- Nom du type d'arme

  -- Champs d'événement marqueur
  comment = string                -- Texte du commentaire de marqueur
}
```

#### Bonnes pratiques de gestion des événements

**Performance :**

- Désactiver les événements inutilisés pour réduire la charge
- Utiliser les callbacks différés pour les opérations coûteuses
- Filtrer les événements par type lors de l'enregistrement des callbacks

**Timing des événements :**

- Les événements BIRTH se déclenchent avant que les unités soient complètement initialisées
- Utiliser les callbacks différés pour BIRTH si vous accédez aux propriétés de l'unité
- PLAYER_ENTER_UNIT se déclenche après le chargement complet du joueur

**Exemple : handler d'événements complet :**
```lua
-- Suivre les kills des joueurs
local playerKills = {}

veafEventHandler.addCallback("killTracker", {"S_EVENT_KILL"}, function(event)
  if event.initiator and event.initiator.unitPilotName then
    -- Un joueur humain a réalisé un kill
    local playerName = event.initiator.unitPilotName
    playerKills[playerName] = (playerKills[playerName] or 0) + 1

    local targetName = "unknown"
    if event.target and event.target.unitName then
      targetName = event.target.unitName
    end

    veaf.outTextForUnit(event.initiator.unitName,
      string.format("Kill confirmed! Total: %d", playerKills[playerName]),
      10, false)

    veaf.loggers.get("MYMODULE"):info("%s killed %s (total kills: %d)",
      playerName, targetName, playerKills[playerName])
  end
end)
```

---

### veafMarkers.lua

**Module ID :** `MARKERS`

**Objectif :** Écouter les événements de marqueurs carte et exécuter des handlers

#### Constantes

```lua
veafMarkers.MarkerAdd = 1       -- Événement ajout de marqueur
veafMarkers.MarkerChange = 2    -- Événement modification de marqueur
veafMarkers.MarkerRemove = 3    -- Événement suppression de marqueur
veafMarkers.DCSbugfixed = true  -- Statut du bug marqueur DCS
```

#### Fonctions

##### `veafMarkers.registerEventHandler(eventType, eventHandler)`

Enregistre un handler pour les événements marqueur.

**Paramètres :**

- `eventType` (number) — Type d'événement : `MarkerAdd`, `MarkerChange` ou `MarkerRemove`
- `eventHandler` (function) — Fonction handler

**Signature du handler :**
```lua
function eventHandler(vec3_position, event)
  -- vec3_position : position du marqueur
  -- event : table d'événement DCS
end
```

**Retourne :** `number` — ID du handler pour désenregistrement

**Exemple :**
```lua
-- Écouter les ajouts de marqueurs
local handlerId = veafMarkers.registerEventHandler(
  veafMarkers.MarkerAdd,
  function(pos, event)
    local text = event.text or ""
    if text:match("^_spawn") then
      veaf.loggers.get("MYMODULE"):info("Marqueur spawn à %s", veaf.vecToString(pos))
    end
  end
)
```

##### `veafMarkers.unregisterEventHandler(id)`

Supprime un handler d'événement marqueur.

**Paramètres :**

- `id` (number) — ID du handler depuis registerEventHandler

**Retourne :** `boolean` — True si désenregistré avec succès

**Exemple :**
```lua
local handlerId = veafMarkers.registerEventHandler(veafMarkers.MarkerAdd, myHandler)
-- Plus tard...
veafMarkers.unregisterEventHandler(handlerId)
```

#### Structure d'événement marqueur

Les événements marqueur reçus par les handlers contiennent :

```lua
{
  id = number,              -- ID de l'événement DCS (S_EVENT_MARK_*)
  idx = number,             -- ID du marqueur
  time = number,            -- Temps mission
  initiator = DCS_Unit,     -- Unité ayant créé le marqueur (si applicable)
  coalition = coalition,    -- Coalition (-1 pour toutes, 0=neutre, 1=rouge, 2=bleu)
  groupID = number,         -- ID du groupe
  text = string,            -- Texte du marqueur
  pos = vec3                -- Position du marqueur
}
```

#### Patrons d'utilisation

**Patron commande :**

Les modules enregistrent un handler auprès de `veafCommands`, qui route de façon centralisée toutes les commandes des marqueurs F10 :
```lua
-- Dans la fonction initialize() d'un module :
veafCommands.registerCommandHandler(function(pos, event, bypass, fromMarker, groups, route)
  local text = event.text or ""
  if not text:lower():match("^_mycommand") then
    return false  -- not our command
  end
  -- handle the command...
  return true   -- consumed
end, veafCommands.PRIORITY_SPAWN, veafCommands.SECURITY_HANDLED, "_mycommand")
```

Tous les handlers sont appelés par ordre de priorité jusqu'à ce que l'un retourne `true`.
Le troisième argument (niveau de sécurité) est obligatoire : sans lui, l'enregistrement échoue sur un `assert`.
Le handler central de marqueurs, posé par `veafCommands.initialize()`, supprime le marqueur quand `veafCommands.dispatchMarker` retourne `true`.

**Patron sécurité :**

Vérifiez la coalition avant d'exécuter :
```lua
veafMarkers.registerEventHandler(veafMarkers.MarkerAdd, function(pos, event)
  -- Only allow blue coalition markers
  if event.coalition == coalition.side.BLUE then
    processCommand(pos, event.text)
  else
    veaf.loggers.get("MYMODULE"):warn("Unauthorized marker from coalition %d", event.coalition)
  end
end)
```

**Patron nettoyage :**

Supprimez les marqueurs après traitement :
```lua
veafMarkers.registerEventHandler(veafMarkers.MarkerChange, function(pos, event)
  if processMarkerCommand(pos, event.text) then
    -- Remove marker after successful processing
    trigger.action.removeMark(event.idx)
  end
end)
```

---

### veafCommands.lua

**Module ID :** `COMMANDS`

**Ordre d'init :** 15 (après veafMarkers, avant tous les modules de commande)

**Objectif :** Registre central et dispatcher pour toutes les commandes texte (marqueurs F10 et interpréteur)

#### Constantes

```lua
veafCommands.PRIORITY_SHORTCUTS    = 10
veafCommands.PRIORITY_SPAWN        = 20
veafCommands.PRIORITY_NAMEDPOINTS  = 30
veafCommands.PRIORITY_CASMISSION   = 40
veafCommands.PRIORITY_SECURITY     = 50
veafCommands.PRIORITY_MOVE         = 60
veafCommands.PRIORITY_GROUNDAI     = 62
veafCommands.PRIORITY_RADIO        = 70
veafCommands.PRIORITY_REMOTE       = 80
```

#### Fonctions

##### `veafCommands.registerCommandHandler(fn, priority)`

Enregistre une fonction handler de commande. Les handlers sont appelés par ordre de priorité croissant.

**Signature complète :** `veafCommands.registerCommandHandler(fn, priority, security, keyphrase)`

**Paramètres :**

- `fn` (function) — Handler avec signature `(pos, event, bypass, fromMarker, groups, route) → boolean`
- `priority` (number) — Ordre d'exécution (plus bas = plus tôt) ; utiliser les constantes `PRIORITY_*`
- `security` (string) — **Obligatoire.** `veafCommands.SECURITY_HANDLED` (le handler vérifie lui-même) ou une clé de `veafCommands.SECURITY_CHECKS` : `"ADMIN"`, `"SENIOR_PILOT"`, `"KNOWN_PILOT"`, `"OPEN"`. Sans niveau valide, un `assert` refuse l'enregistrement.
- `keyphrase` (string, facultatif mais conseillé) — Texte de marqueur auquel le handler répond (`"_move"`…) ; pour tout autre texte, le dispatcher saute le handler, avant toute vérification de sécurité

##### `veafCommands.execute(pos, text, coalition, groups, route)`

Exécute une commande depuis le chemin interpréteur (noms d'unités). La coalition est utilisée telle quelle.

**Paramètres :**

- `pos` (vec3) — Position d'exécution
- `text` (string) — Texte de commande
- `coalition` (number) — Numéro de coalition
- `groups` (table, optionnel) — Table pour recevoir les noms de groupes spawnés
- `route` (table, optionnel) — Définition de route

**Retourne :** `boolean` — true si un handler a consommé la commande

##### `veafCommands.dispatchMarker(eventPos, event)`

Gère un événement de modification de marqueur.
Applique d'abord la politique de la mission (`veafCommands.markerPolicy`), puis essaie les handlers par ordre de priorité : un handler n'est appelé que si le texte contient sa keyphrase et si la sécurité le permet.
Retourne `true` si un handler a consommé l'événement ; le handler central posé par `veafCommands.initialize()` supprime alors le marqueur.

**Paramètres :**

- `eventPos` (vec3) — Position du marqueur
- `event` (table) — Objet événement marqueur

---

### veafInterpreter.lua

**Module ID :** `INTERPRETER`

**Objectif :** Interpréter et exécuter des commandes depuis les noms d'unités et marqueurs

#### Constantes

```lua
veafInterpreter.Starter = '#veafInterpreter%["'  -- Motif Lua du préfixe de commande dans le nom d'unité
veafInterpreter.Trailer = '"%]'                   -- Motif Lua du suffixe de commande
veafInterpreter.DelayForStartup = 1              -- Délai de démarrage (secondes)
```

#### Fonctions

##### `veafInterpreter.interpret(text)`

Extrait la commande d'une chaîne de texte.

**Paramètres :**

- `text` (string) — Texte contenant la commande (nom d'unité ou texte de marqueur)

**Retourne :** `string` — Commande extraite ou nil

**Exemple :**
```lua
local unitName = "#veafInterpreter[\"_spawn group, name sa6\"]"
local command = veafInterpreter.interpret(unitName)
-- Résultat : "_spawn group, name sa6"
```

##### `veafInterpreter.execute(command, position, coalition, route, spawnedGroups)`

Exécute une commande VEAF. Délègue à `veafCommands.execute()` — tous les handlers enregistrés sont essayés par ordre de priorité.

**Paramètres :**

- `command` (string) — Chaîne de commande
- `position` (vec3) — Position d'exécution de la commande
- `coalition` (coalition, optionnel) — Coalition exécutant la commande
- `route` (table, optionnel) — Définition de route pour les groupes spawnés
- `spawnedGroups` (table, optionnel) — Table pour recevoir les noms des groupes spawnés

**Retourne :** `boolean` — True si la commande a été exécutée avec succès

**Note :** le routage des commandes est géré par `veafCommands`. Les modules s'enregistrent via `veafCommands.registerCommandHandler()`.

**Exemple :**
```lua
local pos = {x=1000, y=50, z=2000}
local success = veafInterpreter.execute("_spawn group, name sa6", pos, coalition.side.BLUE)
if success then
  veaf.loggers.get("MYMODULE"):info("Commande exécutée avec succès")
end
```

##### `veafInterpreter.executeCommandOnUnit(unitName, command)`

Exécute une commande depuis la position d'une unité.

**Signature complète :** `veafInterpreter.executeCommandOnUnit(unitName, command, missionUnit)`

**Paramètres :**

- `unitName` (string) — Nom de l'unité ou statique
- `command` (string) — Commande à exécuter
- `missionUnit` (table, optionnel) — L'enregistrement `mist.DBs.units` de l'unité, utilisé quand le monde ne la renvoie pas (une unité à activation retardée, par exemple)

**Retourne :** Rien

**Description :**

- Trouve l'unité ou l'objet statique par nom
- Exécute la commande à la position de l'unité
- Après une exécution réussie, détruit **tout le groupe** de l'unité, ou le statique
- Sans unité ni statique dans le monde, exécute la commande à la position de `missionUnit`, sans rien détruire
- Utile pour les unités trigger pré-placées

**Exemple :**
```lua
-- Dans l'éditeur de mission, créer une unité nommée : "#veafInterpreter[\"_spawn group, name sa6\"]"
-- Ou exécuter par script :
veafInterpreter.executeCommandOnUnit("TriggerUnit1", "_spawn group, name sa6")
```

##### `veafInterpreter.initialize()`

Initialise le module interpréteur.

**Retourne :** Rien

**Description :**

- Appelé automatiquement lors de l'initialisation VEAF
- Scanne les unités avec des commandes interpréteur dans les noms
- Exécute les commandes après un délai

#### Flux d'exécution des commandes

```
1. Commande reçue (nom d'unité ou marqueur)
   ↓
2. veafInterpreter.interpret() extrait la commande
   ↓
3. veafCommands essaie les handlers enregistrés par priorité :
   - veafShortcuts (10, raccourcis)
   - veafSpawn (20, commandes de spawn)
   - veafNamedPoints (30, points nommés)
   - veafCasMission (40, missions CAS)
   - veafSecurity (50, commandes de sécurité)
   - veafMove (60, déplacements)
   - veafGroundAI (62, IA au sol)
   - veafRadio (70, radio)
   - veafRemote (80, API distante)
   ↓
4. Retourne le succès ou l'échec
```

#### Patron d'utilisation des commandes dans les noms d'unités

**Usage dans l'éditeur de mission :**
1. Créer une unité (n'importe quel type, même statique)
2. Nommer l'unité : `#veafInterpreter["COMMANDE ICI"]`
3. L'unité exécute la commande au démarrage de la mission, puis son groupe est détruit

**Exemples d'utilisation :**
```lua
-- Spawner une CAP au démarrage
Nom d'unité : #veafInterpreter["_spawn cap, name CAP-2, alt 25000, hdg 090, speed 450"]

-- Créer une zone cible CAS
Nom d'unité : #veafInterpreter["_cas, size 5, defense 3, armor 2"]

-- Spawner un convoi sur route
Nom d'unité : #veafInterpreter["_spawn convoy, dest marker1, speed 50"]
```

---

## Gestion des unités et groupes

### veafSpawnParser.lua

**Objectif :** Parser le texte des commandes spawn en tables d'options. Sous-module extrait de `veafSpawn`.

#### Fonctions

##### `veafSpawn.markTextAnalysis(text)`

Parse le texte d'un marqueur pour les paramètres de spawn. Défini dans `veafSpawnParser.lua`, disponible sur la table `veafSpawn`.

**Paramètres :**

- `text` (string) — Texte du marqueur à parser

**Retourne :** `table` — Table d'options avec les paires clé/valeur parsées, ou `nil` si le texte n'est pas une commande de ce module

##### `veafSpawn.convertLaserToFreq(laser)`

Convertit un code laser en fréquence de la radio du JTAC qui l'annonce.

**Paramètres :**

- `laser` (number) — Code laser (1111–1688, chacun des trois derniers chiffres de 1 à 8)

**Retourne :** `string` — Fréquence en MHz, ou nil si le code n'est pas composable

---

### veafSpawn.lua

**Module ID :** `SPAWN`

**Objectif :** Système de spawn dynamique pour unités, groupes, convois et effets

#### Constantes

##### Mots-clés

```lua
veafSpawn.SpawnKeyphrase = "_spawn"
veafSpawn.DestroyKeyphrase = "_destroy"
veafSpawn.TeleportKeyphrase = "_teleport"
veafSpawn.DrawingKeyphrase = "_drawing"
veafSpawn.MissionMasterKeyphrase = "_mm"
```

##### Configuration

```lua
veafSpawn.IlluminationFlareAglAltitude = 1000  -- mètres
veafSpawn.LogisticUnitType = "FARP Ammo Dump Coating"
veafSpawn.CAP_WATCHDOG_DELAY = 10  -- secondes
veafSpawn.AFAC.maximumAmount = 8   -- max AFACs simultanés
```

#### Fonctions principales

##### `veafSpawn.executeCommand(eventPos, eventText, coalition, markId, bypassSecurity, spawnedGroups, repeatCount, repeatDelay, route, allowStartDelay, requesterCoalition)`

Exécute une commande spawn depuis un marqueur ou un script.

**Signature complète :** `veafSpawn.executeCommand(eventPos, eventText, coalition, markId, bypassSecurity, spawnedGroups, repeatCount, repeatDelay, route, allowStartDelay, requesterCoalition, scripted)`

**Paramètres :**

- `eventPos` (vec3) — Position de spawn
- `eventText` (string) — Texte de commande
- `coalition` (coalition, optionnel) — Camp du spawn quand le texte ne donne ni `side` ni `country`
- `markId` (number, optionnel) — ID du marqueur ; la vérification de sécurité s'en sert pour trouver le niveau de son auteur (rien ne supprime le marqueur)
- `bypassSecurity` (boolean, optionnel) — Ignorer la vérification de sécurité centrale (mot de passe ou niveau du pilote)
- `spawnedGroups` (table, optionnel) — Recevoir les noms des groupes spawnés
- `repeatCount` (number, optionnel) — Nombre de spawns supplémentaires : la commande spawne `repeatCount + 1` fois
- `repeatDelay` (number, optionnel) — Délai entre les spawns (secondes)
- `route` (table, optionnel) — Route pour les groupes spawnés
- `allowStartDelay` (boolean, optionnel) — Autoriser un démarrage différé
- `requesterCoalition` (coalition, optionnel) — Coalition du demandeur
- `scripted` (boolean, optionnel) — Appel venant d'un script (une combat zone, par exemple) : aucun message aux joueurs, et ni contrôle ni débit du budget de spawn de la campagne (`veafSpawn.spawnGate`, `veafSpawn.spawnPaid`)

**Retourne :** `boolean|nil` — `false` si le texte n'est pas une commande de spawn ou contient un paramètre inconnu, `nil` si la sécurité ou le budget de spawn de la campagne la refuse, `true` sinon

**Exemple :**
```lua
local pos = {x=1000, y=0, z=2000}
veafSpawn.executeCommand(pos, "_spawn group, name sa6, hdg 270, multiplier 2", coalition.side.RED, nil, true)
```

##### `veafSpawn.markTextAnalysis(text)`

Analyse le texte d'un marqueur pour en extraire les paramètres de spawn.

**Paramètres :**

- `text` (string) — Texte du marqueur

**Retourne :** `table` — Options analysées, ou `nil` si le texte n'est pas une commande de spawn

La table est construite par `veaf.parseMarkerText(text, veafSpawn.MarkerSpec)`, à partir de `veafSpawn.CommandDescriptors` (la commande) et de `veafSpawn.ParameterRules` (les paramètres), dans `veafSpawnParser.lua`.

**Commande reconnue → champ mis à `true` :**
```lua
-- "_spawn unit"           → unit            "_spawn group"          → group
-- "_spawn afac"           → afac            "_spawn cap"            → cap
-- "_spawn awacs"          → awacs           "_spawn escort"         → escort
-- "_spawn farp"           → farp            "_spawn fob"            → fob
-- "_spawn beacon"         → beacon          "_spawn convoy"         → convoy
-- "_spawn infantrygroup"  → infantryGroup   "_spawn armorgroup"     → armoredPlatoon
-- "_spawn samgroup"       → airDefenseBattery
-- "_spawn longrangesam"   → airDefenseBattery + longRange
-- "_spawn transportgroup" → transportCompany
-- "_spawn combatgroup"    → fullCombatGroup
-- "_spawn smoke"          → smoke           "_spawn flare"          → flare
-- "_spawn signal"         → signal          "_spawn cargo"          → cargo
-- "_spawn logistic"       → logistic        "_spawn bomb"           → bomb
-- "_spawn jtac"           → unit, role = "jtac"
-- "_spawn tacan"          → unit, role = "tacan"
-- "_destroy" → destroy    "_teleport" → teleport
-- "_drawing add|erase|square|circle" → addDrawing | eraseDrawing | drawSquare | drawCircle
-- "_mm flagon|flagoff|getflag|run"   → mmFlagOn | mmFlagOff | mmGetFlag | mmRun
```

**Mot-clé du marqueur → champ de la table :**
```lua
{
  name = string,            -- name (for "_spawn cargo": cargoType)
  unitName = string,        -- unitname
  czName = string,          -- czname
  destination = string,     -- destination, dest (the first one; all of them in itinerary)
  itinerary = table,        -- destination, dest repeated
  task = string,            -- task
  convoy = boolean,         -- isconvoy
  patrol = boolean,         -- patrol
  offroad = boolean,        -- offroad
  skynet = boolean|string,  -- skynet
  forceEwr = boolean,       -- ewr
  pointDefense = boolean|string, -- pointdefense
  AlarmState = number,      -- alarm (0, 1 or 2; default 2)
  radius = number,          -- radius
  spacing = number,         -- spacing
  multiplier = number,      -- multiplier (default 1)
  altitude = number,        -- alt (default 0)
  altitudedelta = number,   -- altdelta (default 0)
  speed = number,           -- speed
  capradius = number,       -- capradius
  shells = number,          -- shells (default 1)
  heading = number,         -- hdg, heading (default 0)
  country = string,         -- country (uppercased)
  side = number,            -- side (blue or red)
  password = string,        -- password
  power = number,           -- power (default 100)
  laserCode = number,       -- laser (also sets freq)
  freq = string,            -- freq
  mod = string,             -- mod
  tacanBand = string,       -- band
  tacanCode = string,       -- code
  tacanChannel = number,    -- channel
  drawArrow = boolean,      -- arrow
  drawFillColor = string,   -- fill
  drawColor = string,       -- color
  colorName = string,       -- color (lowercased)
  smokeColor = number,      -- color (trigger.smokeColor.*)
  skill = string,           -- skill
  distance = number,        -- dist, distance
  cargoWeightBias = number, -- weight ("_spawn cargo", from 0 to 6)
  type = string,            -- type
  noFarpMarkers = boolean,  -- nofarpmarkers ("_spawn farp")
  cargoSmoke = boolean,     -- smoke ("_spawn cargo")
  size = number,            -- size
  defense = number,         -- defense
  armor = number,           -- armor
  repeatCount = number,     -- repeat
  repeatDelay = number,     -- delay
  forceStatic = boolean,    -- static
  immortal = boolean,       -- immortal
  delayedStart = number,    -- delayed (default 0)
  showMFD = boolean,        -- showmfd (default false)
  eplrs = boolean,          -- eplrs, datalink
  escortTemplate = string,  -- escort ("_spawn awacs")
  disperse = number,        -- disperse (default 15)
}
```

Un mot-clé inconnu est signalé au pilote.
`name` est obligatoire pour `_spawn unit`, `_spawn group` et les commandes `_mm`.

#### Fonctions de spawn d'unités

##### `veafSpawn.spawnUnit(spawnPosition, radius, name, czName, country, alt, hdg, unitName, role, static, code, freq, mod, silent, hiddenOnMFD)`

Spawne une unité individuelle.

**Signature complète :** `veafSpawn.spawnUnit(spawnPosition, radius, name, czName, country, alt, hdg, unitName, role, static, code, freq, mod, silent, hiddenOnMFD, job, skill, immortal)`

**Paramètres :**

- `spawnPosition` (vec3) — Position de spawn
- `radius` (number) — Rayon de dispersion (mètres)
- `name` (string) — Nom de type d'unité (type DCS ou alias) ; un avion ne spawne qu'en statique (`static = true`), un hélicoptère normalement
- `czName` (string, optionnel) — Nom de zone de combat
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; un nombre échoue ; sans lui, un pays du camp rouge
- `alt` (number, optionnel) — Altitude en mètres, `0` (la valeur par défaut) au sol ; un hélicoptère part du sol et s'en sert pour sa mission
- `hdg` (number, optionnel) — Cap (degrés)
- `unitName` (string, optionnel) — Nom d'unité forcé (remplacé par le nom du rôle pour un JTAC ou un TACAN)
- `role` (string, optionnel) — `"jtac"` (désigne au laser avec `code`) ou `"tacan"` (balise TACAN)
- `static` (boolean, optionnel) — Spawner en tant qu'objet statique
- `code` (number|string, optionnel) — Code laser pour un JTAC ; indicatif pour un TACAN
- `freq` (string|number, optionnel) — Fréquence radio du JTAC (MHz) ; canal pour un TACAN
- `mod` (string, optionnel) — Modulation radio du JTAC (`"am"`, `"fm"`) ; bande (`"X"`, `"Y"`) pour un TACAN
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `job` (table, optionnel) — Hélicoptère seulement : ce qu'il fait une fois spawné, `{ task, destination, altitude, speed }`
- `skill` (string, optionnel) — Niveau de l'IA selon DCS (`"Average"`… `"Excellent"`), `"Random"` par défaut
- `immortal` (boolean, optionnel) — L'unité ne prend aucun dégât (pas sur un static)

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

**Exemple :**
```lua
-- Spawner un char T-90 à une position
local pos = {x=1000, y=0, z=2000}
veafSpawn.spawnUnit(pos, 50, "T-90", nil, "RUSSIA", 0, 270)

-- Spawner un JTAC qui désigne sur le code 1688
veafSpawn.spawnUnit(pos, 0, "LUV HMMWV Jeep", nil, "USA", 0, 0, nil, "jtac", false, 1688, veafSpawn.convertLaserToFreq(1688), "fm")

-- Spawner une balise TACAN sur le canal 61Y, indicatif TKR
veafSpawn.spawnUnit(pos, 0, "TACAN_beacon", nil, "USA", 0, 0, nil, "tacan", false, "TKR", 61, "Y")
```

##### `veafSpawn.spawnGroup(spawnSpot, radius, name, czName, country, alt, hdg, spacing, groupName, silent, hasDest, hiddenOnMFD)`

Spawne un groupe prédéfini.

**Signature complète :** `veafSpawn.spawnGroup(spawnSpot, radius, name, czName, country, alt, hdg, spacing, groupName, silent, hasDest, hiddenOnMFD, job)`

**Paramètres :**

- `spawnSpot` (vec3) — Position de spawn
- `radius` (number) — Rayon de dispersion
- `name` (string) — Alias de groupe du catalogue d'unités VEAF (`veaf-units.yaml`), `"sa6"` par exemple
- `czName` (string, optionnel) — Zone de combat
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; sans lui, un pays du camp rouge
- `alt` (number, optionnel) — Altitude en mètres, `0` (la valeur par défaut) au sol
- `hdg` (number, optionnel) — Cap
- `spacing` (number, optionnel) — Espacement des unités
- `groupName` (string, optionnel) — Nom de groupe forcé
- `silent` (boolean, optionnel) — Masquer les messages
- `hasDest` (vec3, optionnel) — Destination de déplacement
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `job` (table, optionnel) — Groupe d'hélicoptères seulement : ce qu'il fait une fois spawné, `{ task, destination, altitude, speed }`

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

**Exemple :**
```lua
-- Spawner un site SA-6 du catalogue
veafSpawn.spawnGroup(pos, 100, "sa6", nil, "RUSSIA", 0, 180, 50)
```

#### Spawn de forces terrestres

##### `veafSpawn.spawnInfantryGroup(spawnSpot, radius, czName, country, side, heading, spacing, defense, armor, size, silent, hiddenOnMFD)`

Spawne un groupe d'infanterie avec paramètres.

**Paramètres :**

- `spawnSpot` (vec3) — Position de spawn
- `radius` (number) — Rayon de dispersion
- `czName` (string, optionnel) — Zone de combat
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; sans lui, un pays du camp donné par `side`
- `side` (coalition) — Coalition
- `heading` (number, optionnel) — Cap de formation
- `spacing` (number) — Espacement des unités (mètres)
- `defense` (number) — Niveau de défense 0-5
- `armor` (number) — Niveau de blindage 0-5
- `size` (number) — Nombre approximatif de soldats (tiré entre 80 % et 120 %), plus un véhicule
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

**Exemple :**
```lua
-- Spawner une section d'infanterie d'environ huit soldats
veafSpawn.spawnInfantryGroup(pos, 50, nil, "RUSSIA", coalition.side.RED, 0, 10, 0, 0, 8, false)
```

##### `veafSpawn.spawnArmoredPlatoon(spawnSpot, radius, czName, country, side, heading, spacing, defense, armor, size, silent, hasDest, hiddenOnMFD)`

Spawne un peloton blindé.

**Paramètres :** Identiques à infantry + `hasDest` pour le déplacement ; ici `size` est le nombre approximatif de véhicules

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

**Exemple :**
```lua
-- Spawner un peloton de chars moyens
veafSpawn.spawnArmoredPlatoon(pos, 100, nil, "USA", coalition.side.BLUE, 90, 50, 2, 3, 3, false)
```

##### `veafSpawn.spawnAirDefenseBattery(spawnSpot, radius, czName, country, side, heading, spacing, defense, silent, hasDest, hiddenOnMFD)`

Spawne une batterie SAM/AAA.

**Signature complète :** `veafSpawn.spawnAirDefenseBattery(spawnSpot, radius, czName, country, side, heading, spacing, defense, silent, hasDest, hiddenOnMFD, longRange)`

**Paramètres :** Similaires au peloton blindé, plus `longRange` (boolean, optionnel) : batterie longue portée (`_spawn longrangesam`) au lieu d'une batterie tirée selon `defense`.
Sans `country`, la batterie prend le pays de `side`.

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

**Exemple :**
```lua
-- Spawner une batterie SA-6
veafSpawn.spawnAirDefenseBattery(pos, 200, nil, nil, coalition.side.RED, 0, 75, 4, false)
```

##### `veafSpawn.spawnTransportCompany(spawnSpot, radius, czName, country, side, heading, spacing, defense, size, silent, hasDest, hiddenOnMFD)`

Spawne une compagnie de transport (camions, avec une défense aérienne mobile tirée selon `defense`).

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

##### `veafSpawn.spawnFullCombatGroup(spawnSpot, radius, czName, country, side, heading, spacing, defense, armor, size, silent, hiddenOnMFD)`

Spawne un seul groupe d'armes combinées : les unités d'une section d'infanterie, d'un peloton blindé et d'une compagnie de transport, dans un même groupe DCS.

**Retourne :** `string|nil` — Nom du groupe spawné, ou nil en cas d'échec

#### Système de convois

##### `veafSpawn.spawnConvoy(spawnSpot, name, czName, radius, country, side, heading, spacing, speed, patrol, offroad, destination, defense, size, armor, silent, hiddenOnMFD)`

Spawne un convoi de véhicules avec waypoints.

**Signature complète :** `veafSpawn.spawnConvoy(spawnSpot, name, czName, radius, country, side, heading, spacing, speed, patrol, offroad, destination, defense, size, armor, silent, hiddenOnMFD, itinerary, armorTypes)`

**Paramètres :**

- `spawnSpot` (vec3) — Position de départ
- `name` (string) — Nom du convoi
- `czName` (string, optionnel) — Zone de combat
- `radius` (number) — Dispersion
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; sans lui, un pays du camp donné par `side`
- `side` (coalition) — Coalition
- `heading` (number, optionnel) — Cap initial
- `spacing` (number) — Espacement entre véhicules
- `speed` (number) — Vitesse (km/h)
- `patrol` (boolean) — Mode patrouille (retour au point de départ)
- `offroad` (boolean) — Autoriser le déplacement hors route
- `destination` (string) — Nom d'un point nommé (`veafNamedPoints`) ou coordonnées en texte (MGRS, lat/long) ; un vec3 lève une erreur
- `defense` (number) — Niveau de défense 0-5
- `size` (number) — Nombre de camions
- `armor` (number) — Niveau de blindage 0-5
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `itinerary` (table, optionnel) — Liste ordonnée de destinations (sous la même forme que `destination`) ; par défaut `{ destination }`
- `armorTypes` (table, optionnel) — Liste exacte des types de blindés à emmener, à la place du peloton tiré de `armor`

**Retourne :** `string|false` — Nom du groupe du convoi, ou false en cas d'échec (destination absente ou inconnue)

**Exemple :**
```lua
local start = {x=1000, y=0, z=2000}
-- "MY POINT" est un point connu de veafNamedPoints
veafSpawn.spawnConvoy(start, "Convoy1", nil, 50, "RUSSIA", coalition.side.RED,
  nil, 25, 40, false, false, "MY POINT", 2, 3, 2, false)
```

##### Fonctions de contrôle des convois

**`veafSpawn.stopClosestConvoy(unitName)`**

Arrête sur place le convoi le plus proche de l'unité.

**`veafSpawn.moveClosestConvoy(unitName)`**

Remet en route le convoi le plus proche après un arrêt.

**`veafSpawn.markClosestConvoyWithSmoke(unitName)`**

Marque le convoi le plus proche à la fumée blanche.

**`veafSpawn.markClosestConvoyRouteWithSmoke(unitName)`**

Marque à la fumée la route du convoi le plus proche : verte sur son point de départ, rouge là où il rejoint la route.

**`veafSpawn.infoOnAllConvoys(unitName)`**

Affiche les informations de tous les convois actifs.

**`veafSpawn.cleanupAllConvoys()`**

Détruit tous les convois actifs.

**`veafSpawn.advanceClosestConvoy(unitName)`** et **`veafSpawn.holdClosestConvoy(unitName)`**

Envoient le convoi le plus proche vers le point suivant de son itinéraire, ou le font attendre au point suivant.

#### Spawn aérien

##### `veafSpawn.spawnCombatAirPatrol(spawnSpot, radius, name, country, altitude, altitudeDelta, hdg, distance, speed, capRadius, skill, silent, hiddenOnMFD)`

Spawne un vol CAP avec orbite de patrouille.

**Paramètres :**

- `spawnSpot` (vec3) — Position de spawn
- `radius` (number) — Dispersion en mètres (5000 par défaut)
- `name` (string) — Motif Lua cherché dans les noms des groupes templates `veafSpawn-` de la mission (son camp d'abord) ; une correspondance est tirée au hasard
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; sans lui, un pays du camp rouge
- `altitude` (number) — Altitude de patrouille (pieds, 27000 par défaut)
- `altitudeDelta` (number, optionnel) — Variation aléatoire d'altitude (pieds, 2000 par défaut)
- `hdg` (number) — Cap de l'orbite
- `distance` (number) — Longueur de la branche de l'hippodrome (milles nautiques, 20 par défaut)
- `speed` (number) — Vitesse indiquée (nœuds)
- `capRadius` (number) — Rayon de la zone défendue, centrée au milieu de la branche (milles nautiques, 60 par défaut)
- `skill` (string) — Niveau de compétence
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD

**Retourne :** `string|nil` — Nom du groupe CAP spawné, ou nil en cas d'échec

**Description :**

- Spawne l'appareil à la position
- Crée une orbite racetrack à l'emplacement indiqué
- Démarre un watchdog pour surveiller et engager les cibles

**Exemple :**
```lua
-- Spawner une CAP depuis un groupe template "veafSpawn-F-15C..." de la mission
local pos = {x=0, y=0, z=0}
veafSpawn.spawnCombatAirPatrol(pos, 5000, "F-15C", "USA", 25000, 2000,
  90, 20, 450, 60, "Good", false)
```

##### `veafSpawn.spawnAFAC(spawnSpot, name, country, altitude, speed, hdg, frequency, mod, code, immortal, silent, hiddenOnMFD)`

Spawne un contrôleur aérien avancé en vol (AFAC).

**Paramètres :**

- `spawnSpot` (vec3) — Position de spawn
- `name` (string) — Motif Lua cherché dans les groupes templates `veafSpawn-` de la mission, comme pour la CAP (`"mq-9"` par marqueur)
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; sans lui, un pays du camp rouge
- `altitude` (number) — Altitude d'orbite (pieds) ; 8000 ou moins devient 15000
- `speed` (number) — Vitesse (nœuds, 150 par défaut)
- `hdg` (number) — Cap d'orbite
- `frequency` (number|string) — Fréquence (MHz) annoncée pour le JTAC par CTLD ; la radio de l'appareil est réglée par le script
- `mod` (string) — `"AM"` ou `"FM"` (casse indifférente ; obligatoire)
- `code` (number) — Code laser (ex : 1688)
- `immortal` (boolean) — Indicateur invulnérable
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD

**Retourne :** `string|nil|false` — Nom du groupe AFAC spawné, ou nil/false en cas d'échec

**Exemple :**
```lua
-- Spawner un AFAC MQ-9 depuis un groupe template "veafSpawn-...mq-9..."
veafSpawn.spawnAFAC(pos, "mq-9", "USA", 15000, 150, 0, veafSpawn.convertLaserToFreq(1688), "fm", 1688, true, false)
```

##### `veafSpawn.startCapWatchdog(capGroupName, capCoalition, capZone, pTargetsList, pEngagedTargetIds)`

Démarre le watchdog d'engagement de la CAP.

**Paramètres :**

- `capGroupName` (string) — Nom du groupe CAP
- `capCoalition` (coalition) — Coalition
- `capZone` (table) — Zone défendue `{x, z, radius}` (mètres)
- `pTargetsList` (table, optionnel) — Cibles suivies, du passage précédent
- `pEngagedTargetIds` (table, optionnel) — Cibles ayant déjà un `EngageUnit`, du passage précédent

**Retourne :** Rien

**Description :** Surveille la zone et missionne la CAP pour engager les appareils ennemis.
Les cibles sont classées par type, distance et aspect ; une cible cold au-delà de `veafSpawn.CAP_COLD_CUTOFF` (40 000 m) n'est pas engagée.
Face à plusieurs cibles, chaque avion reçoit la sienne sur son propre contrôleur (`veafSpawn.spreadCapTargets`).

##### `veafSpawn.targetAspect(targetPosition, targetVelocity, capPosition)`

Renvoie `"hot"`, `"flanking"` ou `"cold"` selon l'angle entre la trajectoire de la cible et la ligne cible → CAP, dans le plan horizontal : jusqu'à `veafSpawn.CAP_ASPECT_HOT_MAX` (60°) hot, à partir de `veafSpawn.CAP_ASPECT_COLD_MIN` (120°) cold.
Sans vitesse lisible, `"flanking"`.
Renvoie aussi l'angle en degrés (nil sans vitesse).

##### `veafSpawn.spreadCapTargets(unitNames, targets)`

Répartit les cibles (triées, la plus prioritaire d'abord) entre les avions de la CAP, à tour de rôle.
Renvoie une table nom d'avion → id de cible, vide avec une seule cible ou un seul avion.

#### Cargo et logistique

##### `veafSpawn.spawnCargo(spawnSpot, radius, cargoType, country, weightBias, cargoSmoke, unitName, silent, hiddenOnMFD)`

Spawne un cargo CTLD.

**Paramètres :**

- `spawnSpot` (vec3) — Position de spawn
- `radius` (number) — Dispersion
- `cargoType` (string) — Type de cargo : "container", "barrels", "ammo", "fueltank"
- `country` (string, optionnel) — Nom du pays (`"USA"`, `"RUSSIA"`…) ; sans lui, un pays du camp rouge
- `weightBias` (number, optionnel) — Préférence de poids, de 0 (le plus léger) à 6 (le plus lourd) ; défaut 2
- `cargoSmoke` (boolean) — Ajouter un marqueur fumée
- `unitName` (string, optionnel) — Nom du cargo
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD

**Retourne :** `string|nil` — Nom de l'unité cargo, ou nil en cas d'échec

**Exemple :**
```lua
-- Spawner des conteneurs de carburant
veafSpawn.spawnCargo(pos, 10, "fueltank", "USA", 2, true, "Fuel-1", false)
```

##### `veafSpawn.spawnLogistic(spawnSpot, radius, country, silent, hiddenOnMFD)`

Spawne une unité logistique CTLD.

**Retourne :** `string|nil` — Nom de l'unité logistique, ou nil en cas d'échec

#### FARP et FOB

##### `veafSpawn.spawnFarp(spawnSpot, radius, name, country, farptype, side, hdg, spacing, silent, hiddenOnMFD, noFarpMarkers, code, freq, mod)`

Spawne un point d'armement et de ravitaillement avancé (FARP).

**Paramètres :**

- `spawnSpot` (vec3) — Position
- `radius` (number) — Dispersion (0 par défaut : le point exact)
- `name` (string) — Nom du FARP
- `country` (string, optionnel) — Nom du pays (`"usa"` par défaut)
- `farptype` (string, optionnel) — `"quad"`, `"single"`, `"pad"` ou `"invisible"` (par défaut)
- `side` (coalition) — Coalition (rouge par défaut)
- `hdg` (number, optionnel) — Cap
- `spacing` (number) — Espacement des unités
- `silent` (boolean, optionnel) — Masquer les messages
- `hiddenOnMFD` (boolean, optionnel) — Masquer du MFD
- `noFarpMarkers` (boolean, optionnel) — Ne pas créer de marqueurs
- `code` (string, optionnel) — Indicatif TACAN de l'escorte
- `freq` (number, optionnel) — Canal TACAN (1-126)
- `mod` (string, optionnel) — Bande TACAN (`"X"` ou `"Y"`)

**Retourne :** `string|nil` — le nom du FARP, ou `nil` quand il est refusé faute de terrain dégagé pour son escorte (rien n'est alors créé). Avec `silent`, il n'est jamais refusé : personne ne lirait le message

**Exemple :**
```lua
-- Spawner un FARP basique
veafSpawn.spawnFarp(pos, 0, "FARP Alpha", "USA", "invisible", coalition.side.BLUE,
  0, 50, false, false, false, "FRP", 71, "X")
```

##### `veafSpawn.spawnFob(spawnSpot, radius, name, country, fobtype, side, hdg, spacing, silent, hiddenOnMFD)`

Spawne une base d'opérations avancée (FOB).

**Paramètres :** Similaires au FARP ; `spacing` multiplie les distances entre l'avant-poste, sa tour de guet (20 m) et sa balise (3 m) (1 par défaut), `silent` coupe le message à la coalition, `hiddenOnMFD` cache l'avant-poste et la tour des MFD

**Retourne :** `string|nil` — Nom du FOB (avec un suffixe unique ` #N`), ou nil quand CTLD n'est pas disponible

#### Effets et marqueurs

##### `veafSpawn.spawnBomb(spawnSpot, radius, shells, power, altitude, altitudedelta, password)`

Crée un effet d'explosion.

**Paramètres :**

- `spawnSpot` (vec3) — Position de l'explosion
- `radius` (number) — Dispersion
- `shells` (number) — Nombre d'explosions
- `power` (number) — Puissance de l'explosion (`trigger.action.explosion`), tirée entre 31 % et 130 % pour chaque obus ; plafonnée à 1000 sans le bon mot de passe
- `altitude` (number, optionnel) — Altitude au-dessus de la mer (mètres) ; 0 ou nil au sol
- `altitudedelta` (number, optionnel) — Variation aléatoire d'altitude (mètres) ; obligatoire quand `altitude` est donnée
- `password` (string, optionnel) — Mot de passe de sécurité

**Retourne :** Rien

**Exemple :**
```lua
-- Créer 5 explosions de puissance 500 environ
veafSpawn.spawnBomb(pos, 50, 5, 500, 0, 0)
```

##### `veafSpawn.spawnSmoke(spawnSpot, color, radius, shells)`

Ajoute des marqueurs fumée.

**Paramètres :**

- `spawnSpot` (vec3) — Position
- `color` (number) — Une valeur de `trigger.smokeColor` : `Green`, `Red`, `White`, `Orange`, `Blue`
- `radius` (number) — Dispersion
- `shells` (number) — Nombre de marqueurs fumée

**Retourne :** Rien

**Exemple :**
```lua
-- Marquer une position avec de la fumée rouge
veafSpawn.spawnSmoke(pos, trigger.smokeColor.Red, 0, 1)
```

##### `veafSpawn.spawnSignalFlare(spawnSpot, radius, shells, color)`

Tire des fusées éclairantes de signalisation.

**Paramètres :**

- `spawnSpot` (vec3) — Position
- `radius` (number) — Dispersion
- `shells` (number) — Nombre de fusées
- `color` (number) — Une valeur de `trigger.flareColor` : `Red`, `Green`, `White`, `Yellow`

**Retourne :** Rien

##### `veafSpawn.spawnIlluminationFlare(spawnSpot, radius, steps, power, height, heading, distance, speed)`

Crée un schéma d'éclairement par fusées éclairantes.

**Paramètres :**

- `spawnSpot` (vec3) — Position
- `radius` (number) — Dispersion
- `steps` (number) — Nombre de fusées en ligne
- `power` (number) — Puissance de la fusée
- `height` (number, optionnel) — Altitude AGL (mètres, 500 par défaut)
- `heading` (number, optionnel) — Cap de la ligne
- `distance` (number, optionnel) — Longueur totale de la ligne (milles nautiques), répartie entre les étapes ; avec une seule étape, les fusées restent au-dessus du point
- `speed` (number, optionnel) — Vitesse (nœuds), utilisée seulement sans `distance`

**Retourne :** Rien

**Exemple :**
```lua
-- Créer une ligne d'illumination
veafSpawn.spawnIlluminationFlare(pos, 0, 5, 1000000, 1000, 90, 2)
```

#### Fonctions de dessin

##### `veafSpawn.drawCircle(point, name, radius, color, fillColor, lineType)`

Dessine un cercle sur la carte.

**Paramètres :**

- `point` (vec3) — Position du centre
- `name` (string) — Nom du dessin
- `radius` (number) — Rayon du cercle (mètres)
- `color` (table|string, optionnel) — Couleur de ligne `{r, g, b, a}` (plage 0-1) ou nom de couleur (`"red"`, `"blue"`…)
- `fillColor` (table, optionnel) — Couleur de remplissage
- `lineType` (number, optionnel) — Type de ligne

**Retourne :** Rien

**Exemple :**
```lua
-- Dessiner un cercle rouge
veafSpawn.drawCircle(pos, "Zone1", 5000, {1, 0, 0, 1}, {1, 0, 0, 0.3})
```

##### `veafSpawn.drawSquare(point, name, side, color, fillColor, lineType)`

Dessine un carré sur la carte.

**Paramètres :**

- `point` (vec3) — Centre
- `name` (string) — Nom du dessin
- `side` (number) — Longueur du côté (mètres)
- `color` (table, optionnel) — Couleur de ligne
- `fillColor` (table, optionnel) — Couleur de remplissage
- `lineType` (number, optionnel) — Type de ligne

**Retourne :** Rien

##### `veafSpawn.eraseDrawing(name)`

Supprime un dessin de la carte.

**Paramètres :**

- `name` (string) — Nom du dessin

**Retourne :** Rien

#### Destruction et téléportation

##### `veafSpawn.destroy(spawnSpot, radius, unitName)`

Détruit les unités dans une zone, ou une unité précise.

**Paramètres :**

- `spawnSpot` (vec3) — Position
- `radius` (number) — Rayon de recherche en mètres (150 par défaut)
- `unitName` (string, optionnel) — Nom d'une unité, d'un statique ou d'un groupe à détruire ; la position et le rayon sont alors ignorés

**Retourne :** Rien

**Exemple :**
```lua
-- Détruire toutes les unités dans un rayon de 500m
veafSpawn.destroy(pos, 500)

-- Détruire une unité spécifique
veafSpawn.destroy(pos, 0, "Tank-1")
```

##### `veafSpawn.teleport(spawnSpot, name, silent)`

Téléporte un groupe à une position.
Refuse un groupe où se trouve un joueur, et l'affiche sauf si `silent`.

**Paramètres :**

- `spawnSpot` (vec3) — Destination
- `name` (string) — Nom du groupe
- `silent` (boolean, optionnel) — Masquer les messages

**Retourne :** Rien

**Exemple :**
```lua
-- Téléporter un groupe à une position
veafSpawn.teleport(newPos, "Tank Platoon 1", false)
```

#### Fonctions JTAC

##### `veafSpawn.JTACAutoLase(groupName, laserCode, radioData)`

Configure un JTAC en auto-désignation laser.

**Paramètres :**

- `groupName` (string) — Nom du groupe JTAC
- `laserCode` (number) — Code laser (ex : 1688)
- `radioData` (table, optionnel) — Radio du JTAC annoncée par CTLD : `freq`, `mod` (`"FM"` par défaut), `name`

**Retourne :** Rien

**Exemple :**
```lua
veafSpawn.JTACAutoLase("JTAC-1", 1688, {freq=133.0, mod="AM"})
```

##### `veafSpawn.convertLaserToFreq(laser)`

Convertit un code laser en fréquence radio.

**Paramètres :**

- `laser` (number) — Code laser (1111–1688, chacun des trois derniers chiffres de 1 à 8)

**Retourne :** `string` — Fréquence en MHz, ou nil si le code n'est pas composable

#### Fonctions Mission Master

Mission Master fournit un contrôle de mission scriptable.

##### `veafSpawn.missionMasterSetMessagingMode(silent, toGroupId)`

Définit le mode de sortie des messages (silencieux par défaut : rien ne s'affiche tant qu'on ne l'appelle pas avec `false`).

**Paramètres :**

- `silent` (boolean) — Mode silencieux
- `toGroupId` (number, optionnel) — ID du groupe cible

**Retourne :** Rien

##### `veafSpawn.missionMasterOutText(message)`

Affiche un message Mission Master.

**Paramètres :**

- `message` (string) — Texte du message

**Retourne :** Rien

##### `veafSpawn.missionMasterAddRunnable(name, code, parameters)`

Ajoute une commande exécutable.

**Paramètres :**

- `name` (string) — Nom de la commande
- `code` (function) — Fonction à exécuter ; appelée avec `parameters`
- `parameters` (table, optionnel) — Paramètres

**Retourne :** Rien

##### `veafSpawn.missionMasterRun(name)`

Exécute une commande Mission Master.

**Paramètres :**

- `name` (string) — Nom de la commande

**Retourne :** Rien

##### `veafSpawn.missionMasterSetFlag(name, value)`

Définit un flag Mission Master.

**Paramètres :**

- `name` (string) — Nom du flag
- `value` (number) — Valeur du flag (`trigger.action.setUserFlag`)

**Retourne :** Rien

##### `veafSpawn.missionMasterGetFlag(name)`

Récupère la valeur d'un flag.

**Paramètres :**

- `name` (string) — Nom du flag

**Retourne :** Rien (la valeur est affichée au Mission Master)

##### `veafSpawn.missionMasterAddValueToFlag(name, increment)`

Modifie la valeur d'un flag.

**Paramètres :**

- `name` (string) — Nom du flag
- `increment` (number) — Valeur à ajouter

**Retourne :** Rien

#### Fonctions utilitaires

##### `veafSpawn.listAllCAP(unitName)`

Affiche la liste des templates d'avions disponibles pour la CAP (les groupes `veafSpawn-` de la mission).

**Paramètres :**

- `unitName` (string) — Nom de l'unité demandeuse

**Retourne :** Rien

##### `veafSpawn.dumpSpawnablePlanesList(export_path)`

Exporte la liste des appareils spawnables vers un fichier.

**Paramètres :**

- `export_path` (string, optionnel) — Répertoire d'export (`veaf.config.MISSION_EXPORT_PATH` par défaut)

**Retourne :** Rien

##### `veafSpawn.buildRadioMenu()`

Construit le menu radio de spawn.

**Retourne :** Rien

##### `veafSpawn.initialize()`

Initialise le module de spawn.

**Retourne :** Rien

---

### veafUnits.lua

**Module ID :** `UNITS`

**Objectif :** Définitions d'unités/groupes et utilitaires

#### Constantes

```lua
veafUnits.DefaultCellWidth = 10        -- meters
veafUnits.DefaultCellHeight = 10       -- meters
veafUnits.DefaultPathfindingUnitType = "TZ-22_KrAZ"
veafUnits.delayBeforePathfindingFix = 5  -- seconds
```

#### Fonctions

##### `veafUnits.findDcsUnit(unitType)`

Trouve une unité DCS par nom de type (insensible à la casse).

**Paramètres :**

- `unitType` (string) — Type ou nom d'unité DCS (ex : "F-16C_50", "M-1 Abrams")

**Retourne :** `table` — Définition d'unité ou nil

**Exemple :**
```lua
local f16 = veafUnits.findDcsUnit("F-16C_50")
if f16 then
  veaf.loggers.get("MYMODULE"):info("Found: %s", f16.description)
end
```

##### `veafUnits.countInfantryAndVehicles(groupname)`

Compte les unités d'infanterie et de véhicules dans un groupe.

**Paramètres :**

- `groupname` (string) — Nom du groupe

**Retourne :** `number, number` — Nombre de véhicules, Nombre d'infanterie

##### `veafUnits.processGroup(group)`

Traite et valide une définition de groupe.

**Paramètres :**

- `group` (table) — Table de définition du groupe

**Retourne :** `table` — Groupe traité

**Description :** Gère le positionnement des unités, l'espacement, la formation.

---

### veafAssets.lua

**Module ID :** `ASSETS`

**Objectif :** Gérer et suivre les assets de mission (ravitailleurs, AWACS, porte-avions)

#### Structures de données

##### Définition d'asset

```lua
{
  name = "Tanker-1",              -- Nom du groupe
  description = "KC-135 Texaco",  -- Nom d'affichage
  information = "TACAN 61X",      -- Info optionnelle
  disposable = false,             -- Ajoute une commande « dispose » à son menu
  jtac = 1688,                    -- Code laser JTAC optionnel
  linked = {"AWACS-1"}            -- Respawner ces groupes aussi
}
```

#### Fonctions

##### `veafAssets.respawn(name)`

Respawne un groupe d'asset.

**Paramètres :**

- `name` (string) — Nom de l'asset

**Retourne :** Rien

**Description :**

- Respawne le groupe d'asset
- Respawne tous les groupes liés
- **Répare la tâche `Escort` de son escorte** — le groupe nommé `<nom> escort`, s'il existe. DCS
  invalide cette tâche dès que le groupe escorté est recréé, et l'escorte part alors atterrir au bout
  d'une dizaine de minutes. Voir
  [Escorter une ressource](mission-maker/scripts/veafAssets.md#escorting-an-asset)
- Démarre le JTAC si configuré

**Exemple :**
```lua
veafAssets.respawn("Tanker-1")
```

##### `veafAssets.dispose(name)`

Détruit un asset.

**Paramètres :**

- `name` (string) — Nom de l'asset

**Retourne :** Rien

**Exemple :**
```lua
veafAssets.dispose("AWACS-1")
```

##### `veafAssets.info(parameters)`

Obtient les informations d'un asset.

**Paramètres :**

- `parameters` (table) — `{ name, unitName }`, positionnels : nom de l'asset, puis unité qui reçoit le message

**Retourne :** Rien (le texte est affiché au groupe de l'unité)

**Exemple :**
```lua
veafAssets.info({ "Tanker-1", "Viper 1-1" })
-- Displays tanker position, TACAN, frequency
```

##### `veafAssets.get(assetName)`

Obtient la définition d'un asset.

**Paramètres :**

- `assetName` (string) — Nom de l'asset

**Retourne :** `table` — Définition de l'asset, ou nil

##### `veafAssets.help(unitName)`

Affiche le texte d'aide.

**Paramètres :**

- `unitName` (string) — Unité destinataire de l'aide

**Retourne :** Rien

##### `veafAssets.buildRadioMenu()`

Construit le menu radio des assets.

**Retourne :** Rien

##### `veafAssets.buildAssetsDatabase()`

Construit les tables de recherche des assets.

**Retourne :** Rien

##### `veafAssets.initialize()`

Initialise le module assets.

**Retourne :** Rien

**Description :**

- Construit la base de données des assets
- Crée les menus radio
- Doit être appelé après la définition des assets

---

## Systèmes de mission

### veafCombatMission.lua

**Module ID :** `COMBATMISSION`

**Objectif :** Créer et gérer des missions de combat avec objectifs

#### Constantes

```lua
veafCombatMission.SecondsBetweenWatchdogChecks = 30
veafCombatMission.RadioMenuName = "menu.combatmission.root"  -- clé i18n du titre du menu
veafCombatMission.MinimumSpacingBetweenClones = 300  -- meters
```

#### Classes

##### VeafCombatMissionObjective

Définition d'objectif de mission.

**Champs :**

- `name` (string) — Nom de l'objectif
- `description` (string) — Texte de description
- `message` (string) — Message de complétion
- `parameters` (table) — Paramètres de l'objectif
- `onStartupFunction` (function) — Appelée au démarrage de la mission, avec les `parameters` de l'objectif
- `onCheckFunction` (function) — Appelée périodiquement avec `(mission, parameters)` ; retourne un des états ci-dessous

**États :**
```lua
VeafCombatMissionObjective.FAILED = -1
VeafCombatMissionObjective.SUCCESS = 1
VeafCombatMissionObjective.NOTHING = 0
```

**Méthodes :**
```lua
obj = VeafCombatMissionObjective:new()
obj:setName(value)
obj:getName()
obj:setDescription(value)
obj:getDescription()
obj:setMessage(value)
obj:getMessage()
obj:setParameters(value)
obj:getParameters()
obj:setOnStartup(value)
obj:getOnStartup()
obj:setOnCheck(value)
obj:getOnCheck()
obj:onStartup(mission)
obj:onCheck(mission)
obj:configureAsTimedObjective(timeInSeconds)
obj:configureAsKillEnemiesObjective(nbKillsToWin, whatsInAKill)
obj:configureAsPreventDestructionOfSceneryObjectsInZone(zones, objects)
```

**Exemple :**
Le premier objectif qui retourne `SUCCESS` ou `FAILED` termine toute la mission.

```lua
local objective = VeafCombatMissionObjective:new()
objective:setName("Destroy Armor")
objective:setDescription("Destroy all enemy tanks")
objective:setOnStartup(function(parameters)
  -- Spawn enemy tanks
end)
objective:setOnCheck(function(mission)
  -- Check if tanks destroyed
  if allTanksDestroyed() then  -- une fonction à vous
    return VeafCombatMissionObjective.SUCCESS
  end
  return VeafCombatMissionObjective.NOTHING
end)
```

##### VeafCombatMission

Définition complète d'une mission.

**Champs :**

- `name` (string) — Nom de la mission (technique)
- `friendlyName` (string) — Nom lisible de la mission
- `briefing` (string) — Texte de briefing complet
- `secured` (boolean) — Nécessite une autorisation de sécurité
- `radioMenuEnabled` (boolean) — Afficher dans le menu F10
- `objectives` (table) — Tableau d'objectifs
- `elements` (table) — Éléments définis dans la mission
- `spawnedGroups` (table) — Groupes DCS spawnés
- `active` (boolean) — La mission est active
- `training` (boolean) — Mission d'entraînement
- `hidden` (boolean) — Aucun message à l'activation/désactivation
- `silent` (boolean) — Comme `hidden`, mais pour une seule activation

**Méthodes :**
```lua
mission = VeafCombatMission:new()
mission:setName(value)
mission:getName()
mission:setFriendlyName(value)
mission:getFriendlyName()
mission:setBriefing(value)
mission:getBriefing()
mission:setSecured(value)
mission:isSecured()
mission:setRadioMenuEnabled(value)
mission:isRadioMenuEnabled()
mission:setActive(value)
mission:isActive()
mission:setTraining(value)
mission:isTraining()
mission:setHidden(value)
mission:isHidden()
mission:setSilent(value)
mission:isSilent()
mission:addObjective(objective)
mission:getObjectives()
mission:addElement(value)
mission:addSpawnedGroup(group)
mission:getRemainingEnemies(whatsInAKill)
mission:getInformation()
mission:initialize()
mission:activate(silent)
mission:desactivate()
```

**Exemple :**
```lua
local mission = VeafCombatMission:new()
mission:setName("Strike Alpha")
mission:setFriendlyName("Strike Alpha")
mission:setBriefing("Enemy armor advancing on friendly position. Destroy all tanks.")
mission:setRadioMenuEnabled(true)   -- sinon elle n'est dans aucun menu ni aucune liste
mission:addElement(VeafCombatMissionElement:new():setName("Enemy armor"):setGroups({"Enemy armor"}))  -- un groupe de la mission
mission:addObjective(destroyTanksObjective)

veafCombatMission.AddMission(mission)
```

#### Fonctions

##### `veafCombatMission.AddMission(mission)`

Enregistre une mission.

**Paramètres :**

- `mission` (VeafCombatMission) — Objet mission

**Retourne :** `VeafCombatMission` — La mission, initialisée

Les groupes qu'une mission spawne sont ses éléments, des objets `VeafCombatMissionElement` (`setName`, `setGroups`, `setSkill`, `setScale`, `setSpawnRadius`, `setSpawnChance`), ajoutés par `mission:addElement`.

##### `veafCombatMission.AddMissionsWithSkillAndScale(mission, includeOriginal, skills, scales)`

Ajoute des variantes de mission avec différents niveaux de compétence/échelle.

**Paramètres :**

- `mission` (VeafCombatMission) — Mission de base
- `includeOriginal` (boolean) — Inclure l'original
- `skills` (table, optionnel) — Niveaux de compétence ; défaut `{"Average", "Good", "High", "Excellent", "Random"}`
- `scales` (table, optionnel) — Échelles, entières : chaque groupe est spawné autant de fois ; défaut `{1, 2, 3, 4}`

**Retourne :** `VeafCombatMission` — La mission de base

**Description :** Crée une variante par couple compétence × échelle, nommée `nom/compétence/échelle` (ex : "Strike Alpha/Good/2")

**Exemple :**
```lua
veafCombatMission.AddMissionsWithSkillAndScale(
  baseMission,
  false,
  {"Average", "Good", "High", "Excellent"},
  {1, 2, 3, 4}
)
-- Creates 16 mission variants (4 skills × 4 scales)
```

##### `veafCombatMission.GetMission(name)`

Obtient une mission par nom.

**Paramètres :**

- `name` (string) — Nom de la mission (casse indifférente)

**Retourne :** `VeafCombatMission` — Objet mission ou nil (avec un message d'erreur à tous)

##### `veafCombatMission.GetMissionNumber(number)`

Obtient une mission par index.

**Paramètres :**

- `number` (number) — Index de la mission (à partir de 1)

**Retourne :** `VeafCombatMission` — Objet mission

##### `veafCombatMission.ActivateMission(name, silent, unitName)`

Active une mission.

**Paramètres :**

- `name` (string) — Nom de la mission
- `silent` (boolean, optionnel) — Masquer les messages
- `unitName` (string, optionnel) — Unité recevant les messages

**Retourne :** Rien

**Description :**

- Spawne les éléments de mission
- Exécute toutes les fonctions de démarrage des objectifs
- Démarre le timer watchdog
- Sauf en mode silencieux : annonce l'activation à `unitName`, puis montre à tous les informations de la mission (briefing, objectifs) une seconde plus tard

**Exemple :**
```lua
veafCombatMission.ActivateMission("Strike Alpha", false, "Viper 1-1")
```

##### `veafCombatMission.ActivateMissionNumber(number, silent)`

Active une mission par index.

**Paramètres :**

- `number` (number) — Index de la mission
- `silent` (boolean, optionnel) — Masquer les messages

**Retourne :** Rien

##### `veafCombatMission.DesactivateMission(name, silent, unitName)`

Désactive une mission.

**Paramètres :**

- `name` (string) — Nom de la mission
- `silent` (boolean, optionnel) — Masquer les messages
- `unitName` (string, optionnel) — Unité recevant les messages

**Retourne :** Rien

**Description :**

- Arrête le watchdog de mission
- Détruit les groupes spawnés

##### `veafCombatMission.DesactivateMissionNumber(number, silent)`

Désactive une mission par index.

**Retourne :** Rien

##### `veafCombatMission.GetInformationOnMission(parameters)`

Obtient l'état d'une mission.

**Paramètres :**

- `parameters` (table) — `{ name, unitName }`, positionnels : nom de la mission, puis unité qui reçoit le message (sans unité, message à tous)

**Retourne :** Rien (le texte est affiché)

**Exemple :**
```lua
veafCombatMission.GetInformationOnMission({ "Strike Alpha", "Viper 1-1" })
```

##### `veafCombatMission.CompletionCheck(name)`

Vérifie l'état de complétion d'une mission.

**Paramètres :**

- `name` (string) — Nom de la mission

**Retourne :** Rien

**Description :** Appelle les fonctions de vérification des objectifs ; le premier qui retourne `FAILED` ou `SUCCESS` termine la mission.

##### `veafCombatMission.addCapMission(missionName, missionDescription, missionBriefing, secured, radioMenuEnabled, skills, scales, spawnRadius)`

Assistant de création de mission CAP.

**Paramètres :**

- `missionName` (string) — Nom de la mission
- `missionDescription` (string) — Description
- `missionBriefing` (string) — Briefing
- `secured` (boolean, optionnel) — Sécurité requise (true par défaut)
- `radioMenuEnabled` (boolean, optionnel) — Afficher dans le menu (false par défaut)
- `skills` (table, optionnel) — Niveaux de compétence (`{"Good", "Excellent"}` par défaut avec un menu)
- `scales` (table, optionnel) — Échelles (`{1, 2}` par défaut avec un menu)
- `spawnRadius` (number, optionnel) — Dispersion de spawn en mètres (20000 par défaut)

**Retourne :** Rien

**Description :** Assistant pour créer des missions CAP avec des objectifs standard.
Les avions viennent du groupe de la mission nommé `OnDemand-<missionName>`.

##### `veafCombatMission.listAvailableMissions(unitName)`

Affiche la liste des missions au joueur.

**Paramètres :**

- `unitName` (string) — Unité recevant la liste

**Retourne :** Rien

##### `veafCombatMission.listActiveMissions()`

Affiche les missions actives.

**Retourne :** Rien

##### `veafCombatMission.help(unitName)`

Affiche le texte d'aide.

**Paramètres :**

- `unitName` (string) — Unité recevant l'aide

**Retourne :** Rien

##### `veafCombatMission.buildRadioMenu()`

Construit le menu radio des missions.

**Retourne :** Rien

##### `veafCombatMission.executeCommandFromRemote(parameters)`

Exécute une commande depuis l'API distante.

**Paramètres :**

- `parameters` (table) — `{ pilot, pilotName, unitName, command }`, positionnels ; `command` vaut `list`, `start <mission> [silent]` ou `stop <mission> [silent]`

**Retourne :** `boolean` — True si la commande a été comprise

##### `veafCombatMission.dumpMissionsList(export_path)`

Exporte les missions vers un fichier.

**Paramètres :**

- `export_path` (string, optionnel) — Répertoire d'export

**Retourne :** Rien

##### `veafCombatMission.initialize()`

Initialise le module.

**Retourne :** Rien

---

### veafCasMission.lua

**Module ID :** `CASMISSION`

**Objectif :** Créer des missions d'entraînement Close Air Support

#### Constantes

```lua
veafCasMission.Keyphrase = "_cas"
veafCasMission.SecondsBetweenWatchdogChecks = 15
veafCasMission.SecondsBetweenSmokeRequests = 180
veafCasMission.SecondsBetweenFlareRequests = 120
veafCasMission.RedCasGroupName = "Red CAS Group"
veafCasMission.BlueCasGroupName = "Blue CAS Group"
veafCasMission.RadioMenuName = "menu.casmission.root"  -- clé i18n du titre du menu
```

#### Tables de types d'unités

Les unités sont catégorisées par coalition, époque et niveau de défense :

```lua
veafCasMission.TRANSPORT_TYPES[side][era][level] = {unit_types}
veafCasMission.ARMOR_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_IFV_TYPES[side][era][level] = {unit_types}
veafCasMission.INFANTRY_TYPES[side][era] = {unit_types}
```

**Coalition :** `coalition.side.BLUE`, `coalition.side.RED`

**Époque :** `veaf.ERA.WW2`, `veaf.ERA.COLD_WAR`, `veaf.ERA.MODERN`

**Niveau :** `0-5` (0=aucun, 5=le plus fort)

#### Fonctions

##### `veafCasMission.executeCommand(eventPos, eventText, coalition, markId, bypassSecurity)`

Exécute une commande de mission CAS.

**Paramètres :**

- `eventPos` (vec3) — Position de spawn
- `eventText` (string) — Texte de commande
- `coalition` (coalition, optionnel) — Coalition
- `markId` (number, optionnel) — ID du marqueur
- `bypassSecurity` (boolean, optionnel) — Ignorer la sécurité
- `spawnedGroups` (table, optionnel) — Reçoit les noms des groupes spawnés

**Retourne :** `boolean|nil` — Indicateur de succès ; `false` pour un paramètre inconnu, `nil` quand la sécurité refuse la commande

Un marqueur spawne la mission pour le camp **opposé** à celui qui l'a posé, sauf si le texte donne `side`.

##### `veafCasMission.markTextAnalysis(text)`

Analyse le texte d'un marqueur CAS.

**Paramètres :**

- `text` (string) — Texte du marqueur

**Retourne :** `table` — Options analysées, ou `nil` si le texte n'est pas une commande `_cas`

**Options :**
```lua
{
  size = 1-5,              -- Force size (default 1)
  defense = 0-5,           -- Defense level (default 1)
  armor = 0-5,             -- Armor level (default 1)
  spacing = 1-5,           -- Spacing factor, 5 the widest (default 1)
  disperseOnAttack = false|number,  -- false, or the delay in seconds before dispersing (bare "disperse": 15)
  side = coalition         -- Coalition (nil: taken from the marker)
}
```

Mots-clés du marqueur : `size`, `defense`, `armor`, `spacing`, `side`, `disperse`, `password`.

##### `veafCasMission.generateCasMission(spawnSpot, size, defense, armor, spacing, disperseOnAttack, side, country)`

Génère une mission CAS complète.

**Paramètres :**

- `spawnSpot` (vec3) — Position de spawn
- `size` (number) — Taille 1-5
- `defense` (number) — Défense 0-5
- `armor` (number) — Blindage 0-5
- `spacing` (number) — Facteur d'espacement, de 1 à 5
- `disperseOnAttack` (false|number) — false, ou délai en secondes avant dispersion
- `side` (coalition) — Coalition
- `country` (string, optionnel) — Pays des cibles ; sans lui, un pays du camp donné par `side`

**Retourne :** Rien

**Description :**

- Refuse si une mission CAS tourne déjà : une seule à la fois
- Spawne de l'infanterie, des blindés (si `armor` > 0), de la DCA (si `defense` > 0) et du transport, en un seul groupe DCS
- Spawne un AFAC MQ-9 du camp opposé (laser 1688)
- La mission se termine quand il ne reste plus aucun véhicule (l'infanterie ne compte pas) ; le marquage par fumée et fusée est dans le menu radio

**Exemple :**
```lua
-- Générer une mission CAS de difficulté moyenne
local pos = {x=1000, y=0, z=2000}
veafCasMission.generateCasMission(pos, 3, 3, 3, 1, 15, coalition.side.RED)
```

##### `veafCasMission.smokeCasTargetGroup()`

Ajoute de la fumée sur la cible CAS actuelle.

**Retourne :** Rien

**Description :** Limité par le timer `SecondsBetweenSmokeRequests`.

##### `veafCasMission.flareCasTargetGroup()`

Ajoute une fusée sur la cible CAS actuelle.

**Retourne :** Rien

**Description :** Limité par le timer `SecondsBetweenFlareRequests`.

##### `veafCasMission.smokeReset()`

Rend de nouveau possible la demande de fumée, et l'annonce à tous.

**Retourne :** Rien

##### `veafCasMission.flareReset()`

Rend de nouveau possible la demande de fusée, et l'annonce à tous.

**Retourne :** Rien

##### `veafCasMission.skipCasTarget()`

Passe le groupe cible actuel : le détruit avec son AFAC et arrête la mission (commande sécurisée du menu).

**Retourne :** Rien

##### `veafCasMission.reportTargetInformation(unitName)`

Obtient les informations de la cible CAS.

**Paramètres :**

- `unitName` (string) — Unité recevant le rapport

**Retourne :** Rien

##### `veafCasMission.help(unitName)`

Affiche le texte d'aide CAS.

**Paramètres :**

- `unitName` (string) — Unité recevant l'aide

**Retourne :** Rien

##### `veafCasMission.buildRadioMenu()`

Construit le menu radio CAS.

**Retourne :** Rien

##### `veafCasMission.initialize()`

Initialise le module CAS.

**Retourne :** Rien

---

## Infrastructure et services

### veafAirbases.lua

**Module ID :** `AIRBASES`

**Objectif :** Informations normalisées sur les aérodromes et pistes

#### Classes

##### veafAirbase

Descripteur d'aérodrome contenant les informations normalisées d'un aérodrome DCS.

**Champs :**

- `Name` (string) — Nom de l'aérodrome
- `DisplayName` (string) — Nom d'affichage normalisé
- `Category` (number) — Catégorie DCS (`AIRDROME`, `HELIPAD`, `SHIP`)
- `DcsAirbase` (DCS Airbase) — Objet aérodrome DCS sous-jacent
- `Runways` (table) — Tableau d'objets `veafAirbaseRunway`

**Méthodes :**
```lua
airbase = veafAirbase:create(dcsAirbase)
airbase:getRunwayInService(iWindDirectionTrue)        -- Meilleure extrémité de piste face au vent
airbase:getRunwayInServiceString(iWindDirectionTrue)  -- Numéro de piste en service ("02")
airbase:toString()
```

##### veafAirbaseRunway

Descripteur de piste contenant les informations normalisées d'une piste d'aérodrome DCS.

Chaque objet est une table indexée des deux extrémités de la piste (`[1]` et `[2]`), chacune ayant :

- `Number` (number) — Numéro de piste (1-36)
- `Heading` (number) — Cap vrai de l'extrémité (degrés)

**Méthodes :**
```lua
runway = veafAirbaseRunway:create(dcsAirbase, dcsRunway, sOwnName)  -- nil pour une piste fermée
runway:toString()
```

#### Fonctions

##### `veafAirbases.initialize(bReset)`

Initialise la base de données des aérodromes.

**Paramètres :**

- `bReset` (boolean, optionnel) — Forcer la reconstruction de la base

**Retourne :** Rien

##### `veafAirbases.getAirbaseByName(sAirbaseName)`

Obtient un aérodrome par nom.

**Paramètres :**

- `sAirbaseName` (string) — Nom de l'aérodrome

**Retourne :** `veafAirbase` — Objet aérodrome ou nil

**Exemple :**
```lua
local kutaisi = veafAirbases.getAirbaseByName("Kutaisi")
if kutaisi then
  veaf.loggers.get("AIRBASES"):info("Kutaisi has %d runways", #kutaisi.Runways)
  veaf.loggers.get("AIRBASES"):info("Airbase: %s", kutaisi:toString())
end
```

##### `veafAirbases.getAirbaseFromDcsAirbase(dcsAirbase)`

Convertit un aérodrome DCS en objet `veafAirbase`.

**Paramètres :**

- `dcsAirbase` (DCS Airbase) — Objet aérodrome DCS

**Retourne :** `veafAirbase` — Objet aérodrome VEAF

##### `veafAirbases.getNearestAirbaseList(dcsUnit, iCount)`

Obtient les aérodromes les plus proches d'une unité.

**Paramètres :**

- `dcsUnit` (DCS Unit) — Objet unité
- `iCount` (number, optionnel) — Nombre de résultats (1 par défaut)

**Retourne :** `table` — Tableau de paires `{veafAirbase, distance}` triées par distance croissante

**Exemple :**
```lua
local unit = Unit.getByName("Viper 1-1")
local nearestBases = veafAirbases.getNearestAirbaseList(unit, 3)
for i, pair in ipairs(nearestBases) do
  local airbase = pair[1]
  local distance = pair[2]
  veaf.loggers.get("AIRBASES"):info("%d. %s (%dm)", i, airbase.Name, distance)
end
```

##### `veafAirbases.getNearestAirbase(dcsUnit)`

Obtient l'aérodrome le plus proche.

**Paramètres :**

- `dcsUnit` (DCS Unit) — Objet unité

**Retourne :** `veafAirbase` — Aérodrome le plus proche, ou nil

**Exemple :**
```lua
local unit = Unit.getByName("Viper 1-1")
local nearest = veafAirbases.getNearestAirbase(unit)
if nearest then
  veaf.outTextForUnit("Viper 1-1",
    string.format("Nearest airbase: %s", nearest.Name), 10)
end
```

##### `veafAirbases.getAtcFrequencies(veafAirbase)`

Fréquences de la tour (MHz) et TACAN que DCS donne au terrain, lues dans `veafAirfieldFrequencies` (table livrée avec les scripts, les scripts de mission n'ayant aucune API pour les demander à DCS).

**Paramètres :**

- `veafAirbase` (veafAirbase) — Aérodrome

**Retourne :** `table|nil` — `{ uhf?, vhf?, fm?, tacan? }`, ou `nil` pour un porte-avions, une FARP ou un terrain absent de la table

##### `veafAirbases.getMissionChannel(veafAirbase)`

Canal que le plan radio de la mission donne au terrain (collection `bases` de `src/presets.yaml`), écrit par le build dans `veaf-config.lua`.

**Paramètres :**

- `veafAirbase` (veafAirbase) — Aérodrome

**Retourne :** `table|nil` — `{ alias, title, uhf?, vhf?, fm? }`, ou `nil` quand la mission n'en a pas

---

### veafCarrierOperations.lua

**Module ID :** `CARRIER`

**Objectif :** Gérer les opérations de porte-avions

#### Fonctions

##### `veafCarrierOperations.startCarrierOperations(parameters)`

Démarre les opérations de récupération du porte-avions.

**Paramètres :**

- `parameters` (table) — `{ {groupName, duration}, userUnitName }`, positionnels : le groupe du porte-avions et la durée des opérations (minutes), puis l'unité qui reçoit le message

**Retourne :** Rien

**Description :**

- Tourne le porte-avions face au vent
- Maintient la position pour la recovery
- Rapporte la direction du vent et les infos ATC

**Exemple :**
```lua
veafCarrierOperations.startCarrierOperations({ { "CVN-73", 60 }, "Hornet 1-1" })
```

##### `veafCarrierOperations.continueCarrierOperations(groupName, userUnitName)`

Poursuit les opérations du porte-avions.

**Paramètres :**

- `groupName` (string) — Nom du groupe porte-avions
- `userUnitName` (string, optionnel) — Unité utilisateur

**Retourne :** Rien

##### `veafCarrierOperations.stopCarrierOperations(parameters)`

Arrête les opérations du porte-avions.

**Paramètres :**

- `parameters` (table) — `{ groupName, userUnitName }`, positionnels

**Retourne :** Rien

**Description :** Ramène le porte-avions à la navigation normale.

##### `veafCarrierOperations.getAtcForCarrierOperations(groupName, skipNavigationData)`

Obtient les données ATC du porte-avions.

**Paramètres :**

- `groupName` (string) — Nom du groupe porte-avions
- `skipNavigationData` (boolean, optionnel) — Ignorer les infos de navigation

**Retourne :** `string` — Texte d'information ATC

**Contenu :** l'état des opérations, puis les lignes `  - ATC : `, `  - TACAN : `, `  - ICLS : ` et `  - LINK 4 : ` quand le porte-avions les a.
Suivent le BRC, la navigation (sauf avec `skipNavigationData`) et la météo au pont.
Les phrases viennent des clés i18n `carrier.atc_*` : le texte suit la langue de la mission.

##### `veafCarrierOperations.atcForCarrierOperations(parameters)`

Obtient l'ATC pour le porte-avions (avec sortie).

**Paramètres :**

- `parameters` (table) — `{ groupName, unitName }`, positionnels : le groupe du porte-avions, puis l'unité qui reçoit le message

**Retourne :** Rien

##### `veafCarrierOperations.listAvailableCarriers(forGroup)`

Affiche les porte-avions disponibles.

**Paramètres :**

- `forGroup` (number, optionnel) — ID du groupe recevant la liste ; sans lui, message à tous

**Retourne :** Rien

##### `veafCarrierOperations.executeCommandFromRemote(parameters)`

Exécute depuis l'API distante (module nommé `carrier`).

**Paramètres :**

- `parameters` (table) — `{ pilot, pilotName, unitName, command }`, positionnels ; `command` vaut `list`, `start <porte-avions> [minutes]`, `stop <porte-avions>` ou `atc <porte-avions>` ; `start` sans minutes lance les opérations aériennes pour 45 minutes

**Retourne :** `boolean` — True si la commande a été comprise

##### `veafCarrierOperations.initializeCarrierGroups()`

Initialise les groupes de porte-avions.

**Retourne :** Rien

##### `veafCarrierOperations.buildRadioMenu()`

Construit le menu radio des porte-avions.

**Retourne :** Rien

##### `veafCarrierOperations.initialize()`

Initialise le module opérations porte-avions.

**Signature complète :** `veafCarrierOperations.initialize(includeRadioMenu, runOperationsScheduler)`

- `includeRadioMenu` (boolean, optionnel) — `false` ne construit pas le menu radio
- `runOperationsScheduler` (boolean, optionnel) — `false` ne lance pas la boucle d'opérations de 60 s, pour une mission qui pilote elle-même ses porte-avions

**Retourne :** Rien

---

## Communication et contrôle

### veafRadio.lua

**Module ID :** `RADIO`

**Objectif :** Gérer les menus radio F10 et les communications

#### Constantes

```lua
veafRadio.RadioMenuName = "menu.radio.root"  -- clé i18n du titre du menu
veafRadio.Keyphrase = "_radio"
veafRadio.BEACONS_SCHEDULE = 5  -- secondes
veafRadio.USAGE_ForAll = 0
veafRadio.USAGE_ForGroup = 1
veafRadio.USAGE_ForUnit = 2
```

#### Fonctions

##### `veafRadio.addSubMenu(title, parentMenu, coalitionSide)`

Ajoute un sous-menu au menu radio.

**Paramètres :**

- `title` (string) — Titre du sous-menu
- `parentMenu` (menu, optionnel) — Menu parent (nil = menu VEAF racine)
- `coalitionSide` (number, optionnel) — `coalition.side.RED` / `coalition.side.BLUE` : le
  sous-menu **et tout ce qu'il contient** ne sont montrés qu'à cette coalition (`nil` = tout le
  monde). L'appartenance est héritée par les sous-menus, les commandes et les pages de
  pagination ; une commande `USAGE_ForGroup` n'est posée que pour les groupes de ce camp.

**Retourne :** `menu` — Objet sous-menu

**Exemple :**
```lua
local assetsMenu = veafRadio.addSubMenu("Assets")
local tankersMenu = veafRadio.addSubMenu("Ravitailleurs", assetsMenu)
```

##### `veafRadio.addRootMenu(i18nKey, coalitionSide, rankKey)`

Ajoute un menu à la racine du menu VEAF, nommé d'après sa clé i18n et placé selon `veafRadio.ROOT_MENU_ORDER` : le même ordre dans toutes les langues (campagne, zones de combat, météo, moyens en premier ; MISSION CAS en dernier). Un menu dont la clé n'est pas dans la liste se range après les menus classés, par ordre alphabétique.

**Paramètres :**

- `i18nKey` (string) — Clé i18n du titre du menu (`"menu.weather.root"`…)
- `coalitionSide` (number, optionnel) — comme pour `addSubMenu`
- `rankKey` (string, optionnel) — Clé qui donne la place du menu quand `i18nKey` est un nom choisi par la mission (`radio_menu_name`) : le menu renommé garde sa place

**Retourne :** `menu` — Objet sous-menu

**Exemple :**
```lua
veafWeather.rootPath = veafRadio.addRootMenu("menu.weather.root")
```

##### `veafRadio.addCommandToSubmenu(text, menu, callback, parameters, usage)`

Ajoute une commande à un sous-menu.

**Paramètres :**

- `text` (string) — Texte de la commande
- `menu` (menu) — Menu cible
- `callback` (function) — Fonction callback
- `parameters` (any, optionnel) — Paramètres passés au callback
- `usage` (number, optionnel) — Type d'usage : `USAGE_ForAll`, `USAGE_ForGroup`, `USAGE_ForUnit`

**Retourne :** Rien

**Signature du callback :**
```lua
function callback(parameters)
  -- parameters: value passed to addCommandToSubmenu
end
```

**Exemple :**
```lua
local menu = veafRadio.addSubMenu("Test")
veafRadio.addCommandToSubmenu("Dire Bonjour", menu, function(params)
  veaf.loggers.get("MYMODULE"):info("Bonjour de %s !", params.unitName)
end, {unitName = "Player"}, veafRadio.USAGE_ForAll)
```

##### `veafRadio.addSecuredCommandToSubmenu(text, menu, callback, parameters, usage)`

Ajoute une commande protégée par la sécurité.

**Paramètres :** Identiques à `addCommandToSubmenu`

**Retourne :** Rien

**Description :** La commande apparaît pour tous ; au clic, elle est refusée si l'utilisateur n'a pas le niveau de sécurité requis.

##### `veafRadio.executeCommand(eventPos, eventText, eventCoalition, bypassSecurity)`

Exécute une commande radio depuis un marqueur.

**Paramètres :**

- `eventPos` (vec3) — Position de la commande
- `eventText` (string) — Texte de la commande
- `eventCoalition` (coalition) — Coalition
- `bypassSecurity` (boolean, optionnel) — Ignorer la vérification de sécurité

**Retourne :** `boolean` — Indicateur de succès

**Commandes supportées :**

- `_radio transmit` — Transmettre via SRS
- `_radio play` — Jouer un MP3 via SRS

##### `veafRadio.markTextAnalysis(text)`

Analyse le texte d'un marqueur radio.

**Paramètres :**

- `text` (string) — Texte du marqueur

**Retourne :** `table` — Options analysées, ou `nil` si le texte n'est pas une commande `_radio`

**Options :**
```lua
{
  transmit = boolean,      -- Transmit message
  playmp3 = boolean,       -- Play MP3 file
  message = string,        -- Message text
  frequencies = string,    -- Comma-separated frequencies in MHz (default "251")
  modulations = string,    -- Comma-separated "AM"/"FM" (default "AM")
  name = string,           -- Transmission name (default "SRS")
  path = string,           -- MP3 file path
  quiet = boolean          -- Suppress confirmation
}
```

##### `veafRadio.transmitMessage(message, frequencies, modulations, name, coalition, position, quiet, voice)`

Transmet un message via SRS.

**Paramètres :**

- `message` (string) — Texte du message (TTS)
- `frequencies` (string) — Fréquences en MHz, séparées par des virgules : `"251.0,305.0"`
- `modulations` (string) — Modulations, une par fréquence ou une pour toutes : `"AM,FM"`
- `name` (string) — Nom/indicatif de la transmission
- `coalition` (coalition, optionnel) — Coalition
- `position` (vec3, optionnel) — Origine de la transmission
- `quiet` (boolean, optionnel) — Masquer la confirmation
- `voice` (string, optionnel) — Nom d'une voix de la passerelle SRS VEAF ; sans effet avec `DCS-SR-ExternalAudio.exe`

**Retourne :** Rien

**Description :** Sur un serveur piloté par DCSServerBot (`dcsbot.sendBotTable` existe), le message part au plugin `srsgateway` du bot, qui le confie à la passerelle SRS VEAF ; `DCS-SR-ExternalAudio.exe` n'est pas lancé.
Sans le bot, ou avec `veafRadio.SRS_VIA_DCSSERVERBOT = false`, la mission lance l'exe comme avant ([Faire parler la mission](mission-maker/scripts/veafGroundAI.md#srs-voice)).

**Exemple :**
```lua
veafRadio.transmitMessage(
  "À tous les appareils, retour à la base",
  "251.0,305.0",
  "AM,AM",
  "Tour",
  coalition.side.BLUE,
  airbasePos,
  false
)
```

##### `veafRadio.playToRadio(path, frequencies, modulations, name, coalition, position, quiet)`

Joue un fichier MP3 via SRS.

**Paramètres :**

- `path` (string) — Chemin du fichier MP3 ou OGG ; avec DCSServerBot, le fichier doit être dans un dossier autorisé du plugin `srsgateway`
- Autres paramètres identiques à `transmitMessage`, sans `voice`

**Retourne :** Rien

**Exemple :**
```lua
veafRadio.playToRadio(
  "D:\\Sounds\\airraid.mp3",
  "305.0",
  "AM",
  "Alert",
  coalition.side.BLUE,
  nil,
  false
)
```

##### `veafRadio.refreshRadioMenu()`

Reconstruit le menu radio (différé).

**Signature complète :** `veafRadio.refreshRadioMenu(dontDelay)` — avec `dontDelay` à `true`, la reconstruction est immédiate.

**Retourne :** Rien

**Description :** Planifie la reconstruction du menu après un délai pour éviter les conflits.
La reconstruction ne touche dans DCS que ce qui a changé : une entrée inchangée garde sa place, une entrée nouvelle s'ajoute en fin de son menu.
DCS redonne le numéro d'une entrée supprimée à la suivante créée, et un pilote dont le menu F10 était resté ouvert déclencherait celle-ci (`f10-menu-entry-id-is-recycled` dans les pièges du runtime DCS).

##### `veafRadio.addPaginatedRadioElements(menu, buildFunction, elements, sortKey, sortField)`

Ajoute des éléments paginés à un menu.

**Paramètres :**

**Signature réelle :** `veafRadio.addPaginatedRadioElements(radioMenu, addCommandToSubmenuMethod, elements, titleAttribute, sortAttribute)`

- `radioMenu` (menu) — Menu cible
- `addCommandToSubmenuMethod` (function) — Obligatoire : fonction appelée pour ajouter chaque élément au menu
- `elements` (table) — Éléments, indexés par nom
- `titleAttribute` (string, optionnel) — Champ du titre de l'élément ; défaut `"title"`
- `sortAttribute` (string, optionnel) — Champ de tri ; défaut `"sort"`, à défaut le nom de l'élément

**Retourne :** Rien

**Description :** Une page contient 9 éléments et une entrée « page suivante » ; il n'y a pas d'entrée « page précédente ».

##### `veafRadio.onBirthEvent(event)`

Gère la naissance d'une unité (ajout au menu radio).

**Paramètres :**

- `event` (table) — Événement de naissance

**Retourne :** Rien

**Description :** Ajoute automatiquement les unités humaines au menu radio.

##### `veafRadio.initialize()`

Initialise le module radio.

**Signature complète :** `veafRadio.initialize(skipHelpMenus, dontCreateMenus)`

**Retourne :** Rien

---

### veafRadioPresets.lua

Envoie à DCSServerBot les canaux nommés du plan radio de la mission (Magic, Texaco, les patrouilles, les aérodromes), pour la radio du site VEAF.
Le build écrit la liste dans `veaf-config.lua` (`veafRadioPresets.Plan`) et démarre le module ; rien à déclarer dans `mission.yaml`.
Sans DCSServerBot dans la mission (pas de table `dcsbot`), rien ne part et rien ne casse.

##### `veafRadioPresets.Plan`

Les canaux : `{ side, kind, name, title, freq, mod }` chacun (`freq` en MHz, `mod` `"AM"` ou `"FM"`), écrits par le build depuis `src/presets.yaml` ([Préréglages radio](mission-maker/concepts/radio-presets.md#website)).

##### `veafRadioPresets.send()`

Envoie toute la liste au bot (commande `radioPresets`, avec `seq`, le compteur de la mission, et `theatre`).
Le bot l'appelle aussi quand il se reconnecte à une mission qui tourne (`radioPresetsRequest`).

**Retourne :** `true` quand la liste est partie ; `false` sans canal ou sans bot

##### `veafRadioPresets.initialize()`

Premier envoi `FIRST_SEND_SECONDS` (1 s, en temps de mission : il s'arrête quand le serveur est en pause) après le démarrage, puis toutes les `RETRY_SECONDS` (30 s) tant que le bot n'est pas là, `MAX_TRIES` (10) fois au plus.

**Retourne :** Rien

---

## Systèmes de support

### veafWeather.lua

**Module ID :** `WEATHER`

**Objectif :** Système météo dynamique

#### Fonctions

##### `veafWeatherData.getWeatherString(vec3, dcsElementName, unitSystem, iSurfaceAltitudeMeters)`

Construit le rapport météo textuel complet à une position donnée.

**Paramètres :**

- `vec3` (vec3) — Position
- `dcsElementName` (string) — Nom de l'élément DCS (sert à déduire le système d'unités par défaut)
- `unitSystem` (optionnel) — Système d'unités (par défaut déduit du type de l'élément)
- `iSurfaceAltitudeMeters` (number, optionnel) — Altitude de la surface en mètres

**Retourne :** `string` — Le rapport météo

##### `veafWeather.getWind(vec3, iAltitudeMeters, bTurbulence)`

Calcule le vent à une position et une altitude.

**Paramètres :**

- `vec3` (vec3) — Position
- `iAltitudeMeters` (number) — Altitude en mètres
- `bTurbulence` (boolean, optionnel) — Inclure la turbulence (par défaut `false`)

**Retourne :** `number, number` — Direction (degrés, « d'où vient le vent », `[1, 360]`) et vitesse (m/s)

##### `veafWeather.messageWeatherAtClosestPoint(unitName, forUnit)`

Affiche le rapport météo du point nommé le plus proche de l'unité.

**Paramètres :**

- `unitName` (string) — Nom de l'unité
- `forUnit` (boolean) — Si `true`, affiche au pilote uniquement ; sinon au groupe

##### `veafWeather.messageAtcClosestAirbase(unitName, forUnit)`

Affiche le rapport ATC (ATIS) de l'aérodrome le plus proche de l'unité.

**Paramètres :**

- `unitName` (string) — Nom de l'unité
- `forUnit` (boolean) — Si `true`, affiche au pilote uniquement ; sinon au groupe

##### `veafWeather.messageAtcAndWeather(unitName, forUnit)`

Affiche successivement le rapport ATC puis le rapport météo.

**Paramètres :**

- `unitName` (string) — Nom de l'unité
- `forUnit` (boolean) — Si `true`, affiche au pilote uniquement ; sinon au groupe

##### `veafWeather.createStaticFog(name, thickness, visibility, density)`

Crée un objet de brouillard statique.

**Paramètres :**

- `name` (string) — Nom du brouillard
- `thickness` (number) — Épaisseur (mètres)
- `visibility` (number) — Visibilité (mètres)
- `density` (string) — Libellé de densité : `"heavy"`, `"medium"`, `"medium_low"`, `"sparse"`, `"sparse_low"` ou `"no"` (clé i18n `weather.fog_density.*`, reprise dans les messages)

**Retourne :** Un objet brouillard

##### `veafWeather.createDynamicFog(name, baseFactor, notAnimated, density)`

Crée un objet de brouillard dynamique.

**Paramètres :**

- `name` (string) — Nom du brouillard
- `baseFactor` (number) — Facteur de base du brouillard dynamique
- `notAnimated` (boolean, optionnel) — Si `true`, le brouillard n'est pas animé
- `density` (string) — Libellé de densité, comme pour `createStaticFog`

**Retourne :** Un objet brouillard

##### `veafWeather.createAnimatedFog(name, minutes, thickness, visibility, density)`

Crée un objet de brouillard animé sur une durée donnée.

**Paramètres :**

- `name` (string) — Nom du brouillard
- `minutes` (number) — Durée de l'animation (minutes)
- `thickness` (number) — Épaisseur (mètres)
- `visibility` (number) — Visibilité (mètres)
- `density` (string) — Libellé de densité, comme pour `createStaticFog`

**Retourne :** Un objet brouillard

##### `veafWeather.setAndActivateFog(fogObject)`

Désactive le brouillard existant éventuel puis active l'objet de brouillard fourni.

**Paramètres :**

- `fogObject` — Un objet brouillard (créé via les fonctions `create*Fog` ou une constante `veafWeather.FOG_*`)

**Retourne :** L'objet brouillard activé

**Constantes de brouillard prédéfinies :** `veafWeather.FOG_DYNAMIC_HEAVY`, `FOG_DYNAMIC_MEDIUM`, `FOG_DYNAMIC_SPARSE`, `FOG_STATIC_HEAVY`, `FOG_STATIC_MEDIUM`, `FOG_STATIC_MEDIUM_LOW`, `FOG_STATIC_SPARSE`, `FOG_STATIC_SPARSE_LOW`, `FOG_STATIC_NO`.

---

### veafTime.lua

**Module ID :** `TIME`

**Objectif :** Gestion du temps de mission

> Module en lecture seule : il **calcule** des informations de date et d'heure à
> partir de l'heure de mission, il ne modifie jamais l'heure ou la date de la mission.

#### Fonctions

##### `veafTime.getMissionDateTime(iAbsTime)`

Calcule la date et l'heure de mission correspondant à un temps absolu (gère les
débordements de jour, mois et année).

**Paramètres :**

- `iAbsTime` (number, optionnel) — Temps absolu (par défaut `timer.getAbsTime()`)

**Retourne :** `table` — `{ year, month, day, yday, hour, min, sec }`

##### `veafTime.absTimeToStringTime(iAbsTime, bWithSeconds)`

Formate un temps absolu en chaîne d'heure.

**Paramètres :**

- `iAbsTime` (number) — Temps absolu
- `bWithSeconds` (boolean, optionnel) — Inclure les secondes

**Retourne :** `string`

##### `veafTime.toZulu(dateTime, nOffsetHours)`

Convertit une date/heure locale en temps Zulu (UTC).

**Paramètres :**

- `dateTime` (table) — Date/heure (format de `getMissionDateTime`)
- `nOffsetHours` (number, optionnel) — Décalage horaire (par défaut déduit de `getTimezone`)

**Retourne :** `table` — Date/heure en Zulu

##### `veafTime.getSunTimesZulu(vec3, iAbsTime)`

Calcule les heures de lever et coucher du soleil (en Zulu) pour une position.

**Paramètres :**

- `vec3` (vec3) — Position
- `iAbsTime` (number) — Temps absolu

**Retourne :** Les heures de lever et de coucher du soleil

##### `veafTime.determineSeason(month, latitude)`

Détermine la saison à partir du mois et de la latitude (gère les deux hémisphères).

**Paramètres :**

- `month` (number) — Mois (1-12)
- `latitude` (number, optionnel) — Latitude (hémisphère nord si `nil` ou `>= 0`)

**Retourne :** `string` — Saison (« spring », « summer », « autumn », « winter »)

> Autres fonctions disponibles : `getMissionAbsTime`, `absTimeToDateTime`,
> `toStringDate` / `absTimeToStringDate`, `toStringTime`, `toStringDateTime` /
> `absTimeToStringDateTime`, `getTimezone`, `toLocal`, `getSunTimesLocal`,
> `isAeronauticalNight`.

---

## Données et base de données

### dcsUnits.lua

**Module ID :** `DCSUNITS`

Les données viennent d'un datamine de DCS ; sa référence est dans `dcsUnits.Version` (par exemple `datamine-583a4df0`).

**Objectif :** Base de données complète des unités DCS

> Ce module n'expose pas de fonctions : il fournit uniquement des tables de données.

#### Structures de données

##### `dcsUnits.DcsUnitsDatabase`

Base de données brute des unités DCS, indexée par identifiant de type DCS.

Schéma de chaque entrée :
```lua
{
  type = ".Ammunition depot",      -- Identifiant de type DCS (clé de la table)
  name = "Ammunition depot",       -- Nom lisible
  kind = "static",                 -- Genre : "air", "infantry", "naval", "static" ou "vehicle"
  category = "Warehouse",          -- Catégorie DCS
  description = "Ammunition depot", -- Description
  attribute = {},                  -- Table des attributs DCS
}
```

##### `dcsUnits.NavalStatics`

Ensemble (table de booléens) des noms de statiques considérés comme navals :

```lua
dcsUnits.NavalStatics = {
  ["Gas platform"] = true,
  ["M1 barrage balloon"] = true,
  ["Oil platform"] = true,
  ["Oil rig"] = true,
  ["Orca"] = true,
  ["offshore WindTurbine"] = true,
  ["offshore WindTurbine2"] = true,
}
```

> Voir aussi [dcs-data.md](developer/dcs-data.md) pour la description détaillée du schéma.

---

### dcsDataExport.lua

**Module ID :** `DCSEXPORT`

**Objectif :** Script d'export de données DCS, à exécuter dans l'éditeur de mission

#### Description

Il ne s'agit pas d'une bibliothèque : ce script n'expose **aucune fonction
publique**. Il est conçu pour être chargé (`dofile`) à la fin du fichier
`DCS World\MissionEditor\modules\me_mission.lua`. Au chargement, il définit la
table globale `DcsDataExport` (utilitaires de log et de sérialisation interne)
puis exécute immédiatement l'export : il écrit la base de données des unités
(`db.Units.lua`) et appelle `browseUnits(...)` pour chaque catégorie d'unités
(Animal, Cargo, Vehicle, Effect, Fortification, GrassAirfield, GroundObject,
Helicopter, Heliport, Personnel, Plane, Ship, Warehouse).

Le répertoire de sortie est défini par la variable locale `export_path` (par
défaut `.\`, le répertoire courant).

---

## Annexe

### Patrons courants

#### Créer une commande de spawn

```lua
-- Via marqueur
local pos = {x=1000, y=0, z=2000}
veafSpawn.executeCommand(pos, "_spawn group, name sa6, hdg 270", coalition.side.BLUE)

-- Via interpréteur (dans le nom d'unité)
veafInterpreter.executeCommandOnUnit("SpawnTrigger1", "_spawn group, name sa6")

-- Programmatiquement
veafSpawn.spawnUnit(pos, 50, "T-90", nil, "RUSSIA", 0, 270)
```

#### Écouter les événements

```lua
-- Enregistrer un callback
veafEventHandler.addCallback("myHandler", {"S_EVENT_TAKEOFF", "S_EVENT_LAND"},
  function(event)
    if event.initiator then
      veaf.loggers.get("MYMODULE"):info("%s - %s", event.type.name, event.initiator.unitName)
    end
  end
)
```

#### Créer une mission

```lua
-- Définir un objectif
local objective = VeafCombatMissionObjective:new()
objective:setName("Détruire les chars")
objective:setOnStartup(function(parameters)
  -- Spawner les chars
  local spawnPos = veafGeo.zoneToVec3("TargetZone")
  veafSpawn.spawnArmoredPlatoon(spawnPos, 100, nil, "RUSSIA",
    coalition.side.RED, 0, 50, 2, 3, 3, true)
end)
objective:setOnCheck(function(mission)
  -- Vérifier la complétion
  if allTanksDestroyed() then  -- une fonction à vous
    return VeafCombatMissionObjective.SUCCESS
  end
  return VeafCombatMissionObjective.NOTHING
end)

-- Définir la mission
local mission = VeafCombatMission:new()
mission:setName("Chasse aux chars")
mission:setFriendlyName("Chasse aux chars")
mission:setBriefing("Détruire les blindés ennemis")
mission:setRadioMenuEnabled(true)  -- activée depuis le menu radio
mission:addObjective(objective)

-- Enregistrer
veafCombatMission.AddMission(mission)
```

#### Construire des menus radio

```lua
-- Créer un sous-menu
local myMenu = veafRadio.addSubMenu("Mes commandes")

-- Ajouter une commande
veafRadio.addCommandToSubmenu("Faire quelque chose", myMenu, function(params)
  veaf.loggers.get("MYMODULE"):info("Commande exécutée !")
  veaf.outTextForUnit(params.unitName, "Fait !", 5)
end, {unitName = "Viper 1-1"}, veafRadio.USAGE_ForAll)
```

### Bonnes pratiques de sécurité

1. **Utiliser veafSecurity pour les commandes sensibles**
2. **Valider la coalition avant de spawner**
3. **Utiliser bypassSecurity uniquement quand nécessaire**
4. **Vérifier les permissions utilisateur via les menus radio**

### Optimisation des performances

1. **Désactiver les événements inutilisés :** `veafEventHandler.setEventEnabled("S_EVENT_SHOOTING_START", false)`
2. **Utiliser les callbacks différés pour les opérations coûteuses**
3. **Limiter le nombre de spawns et les zones**
4. **Nettoyer régulièrement les groupes inactifs**

### Conseils de débogage

1. **Activer le logging trace :** `logLevel: trace` sous le module dans `mission.yaml`, ou `veaf.loggers.get(veafSpawn.Id):setModuleLevel("trace")` en cours de mission
2. **Utiliser les marqueurs logger :** `veaf.loggers.get("MYMODULE"):marker(id, "Debug", "Position", pos)` (dessinés seulement au niveau trace)
3. **Exporter les données pour analyse :** `veaf.exportAsJson(data, "debug", true, "debug.json")`
4. **Vérifier les handlers d'événements :** Vérifier que les callbacks sont bien enregistrés

---

## Historique des versions

Les changements sont listés version par version dans le [journal des modifications](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/CHANGELOG.md).

---

## Crédits

**Projet VEAF :** https://www.veaf.org

**Dépôt :** https://github.com/VEAF/VEAF-Mission-Creation-Tools

**Documentation :** https://veaf.github.io/documentation/

**Développeur principal :** Zip (davidp57)

---

**Version du document :** 1.0

**Dernière mise à jour :** Juin 2026

**Généré pour :** VEAF Mission Creation Tools v6.5.25
