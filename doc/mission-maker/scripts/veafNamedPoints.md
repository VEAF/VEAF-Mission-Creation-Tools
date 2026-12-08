# veafNamedPoints — Points nommés sur la carte

**Module ID:** `NAMEDPOINTS` | **Fichier:** `veafNamedPoints.lua`

---

## Objectif

Permet aux créateurs de missions (et aux joueurs disposant des permissions appropriées) de définir des positions nommées sur la carte. Les points nommés peuvent être référencés par d'autres systèmes (convois, missions, commandes de fumée) et peuvent aussi porter une fréquence ATC ou un canal TACAN.

---

## Dépendances

- `veafMarkers` — pour la commande de marqueur `_name point`
- `veafRadio` — entrée optionnelle dans le menu radio

---

## Activation

```lua
veafNamedPoints.initialize()
```

> **Activé par défaut** dans le `mission.yaml` livré (`NAMEDPOINTS: true` sous `modules:`) ; le build appelle `initialize()` pour vous, avec les `custom_points` du `mission.yaml`.

---

## Configuration (`mission.yaml`) {#configuration-missionyaml}

```yaml
modules:
  NAMEDPOINTS:
    enabled: true          # défaut : true
    logLevel: info        # surcharge optionnelle du niveau de log
    custom_points:        # points nommés prédéfinis
      - name: "Zone de Combat Alpha"  # nom du point (référencé dans les commandes)
        lat: "41.123456"               # latitude en string (degrés décimaux)
        lon: "44.987654"               # longitude en string (degrés décimaux)
      - name: "FARP Bravo"
        lat: "41.200000"
        lon: "44.100000"
```

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| `enabled` | booléen | `true` | Non | Activer ou désactiver le module |
| `logLevel` | string | *(global)* | Non | Surcharge du niveau de log par module |
| `custom_points` | objet[] | `[]` | Non | Points nommés prédéfinis |
| `custom_points[].name` | string | — | Oui | Nom du point — référencé dans les commandes de spawn et les menus radio |
| `custom_points[].lat` | nombre ou string | — | Oui | Latitude en degrés décimaux (ex : `"41.123456"` ou `41.123456`) ; une valeur qui n'est pas un nombre fait échouer le build |
| `custom_points[].lon` | nombre ou string | — | Oui | Longitude en degrés décimaux (ex : `"44.987654"` ou `44.987654`) ; une valeur qui n'est pas un nombre fait échouer le build |

> Les coordonnées sont géographiques (WGS84), en degrés décimaux.

### Exemple minimal

```yaml
modules:
  NAMEDPOINTS:
    enabled: true
    custom_points:
      - name: "BULLSEYE"
        lat: "41.100000"
        lon: "43.850000"
```

---

## Constantes clés

| Constante | Valeur par défaut | Description |
|-----------|-------------------|-------------|
| `veafNamedPoints.Keyphrase` | `"_name point"` | Préfixe de la commande de marqueur |
| `veafNamedPoints.RadioMenuName` | `"menu.namedpoints.root"` | Clé [i18n](veafI18n.md) du sous-menu F10 (« POINTS NOMMÉS » en français, « NAMED POINTS » en anglais) |

---

## Prédéfinir des points dans mission-script.lua

Les points nommés peuvent être prédéfinis par programmation. `addPoint(name, point)` prend un vec3 (`{x=…, y=0, z=…}` ; `y` vaut `0` par défaut). Les données ATC/TACAN/ILS/tour de contrôle sont attachées via `addDataToPoint(point, data)` :

```lua
-- Le build a déjà appelé veafNamedPoints.initialize() : ne l'appelez pas une seconde fois,
-- elle viderait la table et perdrait les custom_points du mission.yaml.

-- Ajouter un point nommé statique
local point = veafNamedPoints.addPoint("FARP Alpha", { x = 123456, y = 0, z = 654321 })

-- Attacher des données ATC/TACAN/tour/ILS au point
veafNamedPoints.addDataToPoint(point, {
  atc   = true,
  tower = "V131, U260",
  tacan = "16X BTM",
  ils   = "110.30",
})
```

`addAirbases()` ajoute en bloc toutes les bases aériennes de la carte (appelée automatiquement par `initialize()`) ; il n'existe pas de fonction d'ajout par base aérienne. `addCities()` ajoute de la même façon les villes du théâtre, en points cachés : un nom de ville sert alors de destination à un convoi, de position à un raccourci ou de départ à une mission de transport, et la météo « au point le plus proche » les connaît. Les listes viennent des fichiers du jeu (voir [Les villes des théâtres](../../developer/dcs-data.md#cities)) ; un théâtre qui n'en a pas encore (Kola, Iraq) le signale dans `dcs.log` au démarrage.

### Un lot de points déclaré par un script {#declare-points}

`addPoint` écrit dans la table des points, que `initialize()` vide avant de la remplir : un point ajouté avant `initialize()` est perdu.
Une mission qui construit ses propres points depuis ses données (BFR, avec les TACAN de ses terrains) les déclare plutôt en lot, avant ou après `initialize()` :

```lua
veafNamedPoints.declarePoints({
  { name = "Kobuleti", point = veafNamedPoints.addDataToPoint(coord.LLtoLO(41.93, 41.86), { tacan = "67X KBL" }) },
  { name = "Senaki", point = { x = -281000, y = 0, z = 648000 } },
})
```

Chaque entrée a la forme de `initialize(customPoints)` ; une entrée sans nom ou sans position est ignorée, avec une ligne dans le journal.

---

## Commande de marqueur joueur

Tous les joueurs peuvent créer des points nommés via des marqueurs de carte (commande ouverte, sans contrôle de sécurité) :

```
_name point Alpha
```

Place un point nommé « Alpha » à la position du marqueur, avec un marqueur visible par la coalition de son auteur.
Le nom est mis en majuscules ; un point du même nom est remplacé.

---

## Menu radio F10

Le sous-menu **POINTS NOMMÉS** (F10 → Autres → VEAF → POINTS NOMMÉS) a une seule entrée, **Lister tous les points**.
Elle affiche à votre groupe le nom, la position en latitude/longitude et en MGRS de chaque point visible.
Les villes et les terrains (`AIRBASE <nom>`) sont des points cachés : ils servent dans les commandes mais n'apparaissent pas dans cette liste.

---

## Référencer les points nommés

Les points nommés peuvent être utilisés comme destinations dans les commandes de spawn :

```
_spawn convoy, dest Alpha, speed 40
```

Un convoi accepte plusieurs `dest` et parcourt les points dans l'ordre écrit, ce qui permet de composer un trajet à partir de points nommés :

```
_spawn convoy, dest Alpha, dest Bravo, dest Charlie, speed 40
```

Voir [veafSpawn](veafSpawn.md#convoy-itinerary).

---

## Voir aussi

- [veafSpawn](veafSpawn.md) — utilise les points nommés pour les destinations de convois
- [Référence API Lua](../../LUA_API_REFERENCE.md) — API complète de `veafNamedPoints`
