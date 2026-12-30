# veafWeather — Météo dynamique et conditions ATC

**Module ID:** `WEATHER` | **Fichier:** `veafWeather.lua`

> **Voir en jeu** : étape 17 « Météo, ATC et assistance cockpit » de la [mission de démo](https://github.com/VEAF/VEAF-Demo-Mission-v6#la-visite-guidée).

---

## Objectif

Deux rôles distincts :

1. **Au build** : injecter dans un `.miz` une météo réelle ou configurée, avant même que les joueurs chargent la mission. C'est le travail de `.\veaf-tools.exe content inject-weather`.
2. **En jeu** : les joueurs demandent des rapports météo et des informations ATC via le menu radio F10, et le créateur de mission peut scripter des changements de brouillard dynamiques.

Les rapports sont générés au format METAR, lisible par un pilote.

---

## Dépendances

- `veafRadio` — le menu météo, toujours construit
- `veafNamedPoints` — pour les rapports météo liés à une position
- `veafAirbases` et `veafAirfieldFrequencies` — terrains et fréquences de la tour
- `veafEventHandler`, `veafRemote`, `veafTime` — accueil à la prise de slot, commandes de chat, lever et coucher du soleil

---

## Activation

```lua
veafWeather.initialize()
```

> **Activé par défaut** dans le `mission.yaml` livré (`WEATHER: true` sous `modules:`) ; le build appelle `initialize()` pour vous.

---

## Injection de météo au moment du build

La météo est injectée au moment du build (avant le chargement de la mission) avec `veaf-tools.exe` :

```powershell
.\veaf-tools.exe content inject-weather mission.miz --config-file versions.yaml
```

Le vent de `weather:` est le vent voulu à 10 m au-dessus d'un terrain de référence, pas le réglage de l'éditeur : voir [Variantes météo — le vent](../concepts/weather-variants.md#wind).

### Exemple versions.yaml

```yaml
position:                    # facultatif : ici une mission en Syrie
  latitude: 33.5
  longitude: 35.5
  timezone: "Asia/Damascus"
base_date: "2024-03-15"
versions:
  - name: noon-clear
    time: "12:00"
    weather:
      temperature: 25.0
      wind_speed: 8.0
      wind_direction: 270.0
      visibility: 10000.0
      cloud_type: "clear"
      fog_enabled: false
  - name: with-metar
    time: "14:00"
    metar: "METAR OSDI 151420Z 27015G25KT 9999 BKN025 18/12 Q1018 NOSIG"
```

---

## Rapport météo au runtime

Pour obtenir un rapport météo à une position (un `vec3`) :

```lua
local report = veafWeatherData.getWeatherString(position)
veaf.outTextForUnit(unitName, report, 30)
```

Les arguments suivants sont optionnels : `getWeatherString(vec3, dcsElementName, unitSystem, iSurfaceAltitudeMeters)`. En passant le nom d'une unité DCS comme `dcsElementName`, le rapport s'adapte au type d'appareil (système d'unités, données LASTE pour le A-10).

### Unités du QNH {#qnh-units}

Le QNH (et le QFE, dans le rapport météo) s'affichent toujours **en hPa et en inHg**, quel que soit l'appareil ou le théâtre : à l'accueil de slot, dans le rapport météo, dans l'ATIS (y compris celui d'un porte-avions) et dans la météo d'une zone de combat.
Un pilote cale son altimètre dans l'unité qu'il utilise, sans conversion : `1013Hpa|29.91inHg`.
Le rapport météo d'un appareil de l'Est (MiG, Su, hélicoptères russes…), l'ATIS d'un porte-avions russe et la météo d'une zone de combat ont en plus le mmHg : `1013Hpa|29.91inHg|760mmHg`.
L'ATIS d'un terrain et l'accueil de slot n'en ont pas, même pour un MiG.

Le système d'unités choisi pour l'appareil change toujours le vent, la visibilité et les altitudes ; il ne retire plus aucune unité de pression.

---

## Menu radio F10

Le sous-menu **F10 → Autres → VEAF → MÉTÉO ET ATC** permet aux joueurs d'obtenir des informations détaillées sur la météo et la base aérienne la plus proche.

| Entrée | Accessible à | Ce qu'elle affiche |
|--------|--------------|--------------------|
| Météo sur le point le plus proche | Par groupe | Vent, visibilité, QNH et QFE, température au point nommé le plus proche — unités et format adaptés à l'appareil du joueur |
| ATC de la base la plus proche | Par groupe | Piste en service, vent, visibilité et nuages, température, QNH, lever ou coucher du soleil et [fréquences de la tour](#tower-frequencies) sur la base la plus proche |
| ATC et météo d'un coup | Par groupe | Les deux rapports d'un coup |
| Réglages du brouillard → … | Pilotes `SENIOR_PILOT` | Modifier les conditions de brouillard (voir plus bas) |

Ces commandes sont aussi accessibles depuis le chat multijoueur (voir [Commandes chat](#chat-commands)).

---

## Gestion du brouillard

Le brouillard peut être contrôlé en cours de mission — utile pour l'immersion, les scénarios d'entraînement ou les événements scriptés.

> ⚠️ **Dépendant de la carte/version DCS** : le contrôle du brouillard utilise l'API moderne de DCS (`world.weather.setFogThickness` / `setFogAnimation`). Son fonctionnement est vérifié sur le **Caucase**. Si le brouillard ne change pas en jeu sur une carte donnée, c'est une **limitation de DCS** (prise en charge du brouillard variable selon la carte/version), pas un bug de VEAF.

### Constantes prédéfinies

Trois familles de brouillard sont disponibles. Chacune s'active avec `:activate()` :

**Brouillard dynamique** — recalcule la densité périodiquement selon les conditions météo :

```lua
veafWeather.FOG_DYNAMIC_HEAVY:activate()
veafWeather.FOG_DYNAMIC_MEDIUM:activate()
veafWeather.FOG_DYNAMIC_SPARSE:activate()
```

**Brouillard statique** — visibilité fixe :

```lua
veafWeather.FOG_STATIC_HEAVY:activate()
veafWeather.FOG_STATIC_MEDIUM:activate()
veafWeather.FOG_STATIC_MEDIUM_LOW:activate()
veafWeather.FOG_STATIC_SPARSE:activate()
veafWeather.FOG_STATIC_SPARSE_LOW:activate()
veafWeather.FOG_STATIC_NO:activate()    -- supprime tout brouillard
```

**Brouillard animé** — transition progressive vers un état cible. Syntaxe : `FOG_ANIMATED_<DURÉE>M_<DENSITÉ>` :

| Durée | Variantes de densité |
|-------|---------------------|
| `1M`, `5M`, `10M`, `15M`, `30M`, `60M`, `90M` | `HEAVY`, `MEDIUM`, `MEDIUM_LOW`, `SPARSE`, `SPARSE_LOW`, `NO` |

Exemples :

```lua
veafWeather.FOG_ANIMATED_10M_MEDIUM:activate()   -- brouillard moyen en 10 minutes
veafWeather.FOG_ANIMATED_30M_NO:activate()       -- dissipation en 30 minutes
veafWeather.FOG_ANIMATED_5M_HEAVY:activate()     -- brouillard épais en 5 minutes
```

### Activer un objet brouillard directement

```lua
veafWeather.setAndActivateFog(veafWeather.FOG_STATIC_MEDIUM)
```

C'est équivalent à appeler `:activate()` sur la constante. Tout brouillard actif précédemment est d'abord annulé.

### Déclencher un changement de brouillard depuis un trigger

```lua
-- Sur un trigger DCS « Début phase de nuit », activer un brouillard épais
veaf.scheduleFunction(function()
    veafWeather.FOG_ANIMATED_15M_HEAVY:activate()
end, {}, timer.getTime() + 0)
```

---

## CAVOK dans l'ATIS {#atis-cavok}

L'ATIS et l'accueil de slot remplacent la visibilité et les nuages par une seule ligne, `CAVOK (aucun nuage sous 5000 ft, visibilité 10 km ou plus)`, quand toutes ces conditions sont réunies :

- aucun nuage sous 5 000 ft au-dessus du terrain : la base des nuages est plus haute, ou le ciel est clair ;
- une visibilité de 10 km ou plus ;
- ni précipitations, ni poussière.

Un brouillard qui recouvre le terrain baisse la visibilité : sous 10 km, l'ATIS donne la visibilité et les nuages, même par ciel clair.

Le rapport météo ne dit jamais CAVOK : il détaille toujours la visibilité et les nuages.

---

## Le vent de l'ATIS {#atis-wind}

L'ATIS, le rapport météo et la LASTE demandent le vent à DCS (`atmosphere.getWind`) au point qu'ils décrivent : le vent au sol est celui de 10 m au-dessus du terrain, le vent que DCS simule vraiment — pas le réglage de l'éditeur.

- **Les vitesses sont arrondies**, au nœud ou au m/s le plus proche : 13,9 kt se lit 14 (elles étaient tronquées).
- **Vent max 0-2000 ft** : l'ATIS ajoute une ligne avec le vent le plus fort entre le sol et 2 000 ft au-dessus du terrain, sa direction et sa hauteur, échantillonné tous les 100 ft — ce qu'il fallait aux pilotes d'hélico de *Marteau du Golan* (24 kt au sol, 36 kt à 1 000 ft). La ligne n'apparaît que quand ce maximum dépasse le vent au sol de 5 kt ou plus, pour qu'un profil calme n'allonge pas l'ATIS.
- **Rafales, en option** : avec `veafWeather.announceGusts = true` (désactivé par défaut), l'ATIS échantillonne `atmosphere.getWindWithTurbulence` sur un cercle de 100 m autour du terrain et annonce la rafale, à la manière du METAR, quand la pointe dépasse le vent moyen de 10 kt ou plus. Désactivé par défaut parce que DCS ajoute un plancher de turbulence même sans réglage : un ATIS qui annoncerait des rafales que personne n'a réglées serait du bruit.

| Réglage | Défaut | Rôle |
|---|---|---|
| `veafWeather.MaxWindTopFeet` | `2000` | Hauteur au-dessus du sol jusqu'à laquelle le vent max est cherché |
| `veafWeather.MaxWindStepFeet` | `100` | Pas d'échantillonnage |
| `veafWeather.MaxWindShowAboveSurfaceKnots` | `5` | Écart au vent au sol à partir duquel la ligne s'affiche |
| `veafWeather.announceGusts` | `false` | Annoncer les rafales |
| `veafWeather.GustAboveMeanKnots` | `10` | Écart au vent moyen à partir duquel une rafale est annoncée |

Pour le vent que la mission règle, voir [Variantes météo — le vent](../concepts/weather-variants.md#wind).

---

## Commandes chat / à distance {#chat-commands}

Ces commandes passent par le tchat (nécessite `veafRemote` et le [hook serveur](veafServerHook.md)) —
il n'existe pas de commande de marqueur pour ce module. Les trois alias `/weather`, `/atc` et `/atis`
sont interchangeables ; c'est le mot qui suit qui choisit l'action :

| Commande | Effet |
|----------|-------|
| `/atis` (ou `/weather`, `/atc`, sans argument ou suivi de `all`) | Rapport ATC + météo à la position courante |
| `/weather weather` | Rapport météo seul |
| `/atc atc` | ATIS de la base aérienne la plus proche seul |
| `/weather fog FOG_STATIC_MEDIUM` | Activer une constante de brouillard |
| `/weather fog FOG_ANIMATED_10M_NO` | Dissipation animée en 10 minutes |

Le nom de la constante est insensible à la casse (sans le préfixe `veafWeather.`).

> ⚠️ **`fog` par le chat n'est pas protégé** : contrairement au menu radio, n'importe quel pilote inscrit (niveau 1 ou plus) peut changer le brouillard avec `/weather fog …`.

---

## Accueil à la prise de slot {#welcome-brief}

Quand un pilote prend un slot, il reçoit quelques secondes plus tard un message court : le terrain le plus
proche, la **piste en service** déduite du vent, et la météo du moment.

```
Bienvenue à Kobuleti — piste en service 13
Vent 270°M @ 10kts
…
QNH 1013Hpa|29.91inHg
Tour 262.000 UHF / 133.000 VHF / 40.800 FM — TACAN 67X
```

Le message va **à son groupe seulement**, pas à la coalition : il parle de *son* terrain, et diffusé à
tout le monde il deviendrait du bruit dès que deux pilotes prennent des slots sur des bases différentes.

Quelques choix à connaître :

- **Il est différé de quelques secondes.** Un pilote qui vient d'entrer dans son appareil charge encore
  son cockpit ; un message affiché à cet instant est un message qu'il ne lit pas.
- **Il vient une fois par slot et par mission.** Un pilote qui change de slot reçoit la piste du nouveau
  terrain ; reprendre un slot déjà pris dans la même mission ne redonne pas l'accueil.
- **Un porte-avions n'a pas de piste en service** — il se met au vent, donc la piste est mobile. Il
  annonce à la place son **cap actuel (vrai)**, dans les mêmes termes que l'ATC du groupe aéronaval.
  Une **hélisurface** n'a ni l'un ni l'autre : elle donne la météo seule.
  Le message dit « vrai », mais le cap est lu sans la correction vers le nord vrai : c'est un cap grille.
- La météo de l'accueil est celle de l'ATIS du menu radio, sans son en-tête : l'accueil y ajoute le
  terrain et sa piste en service.

- Il finit par les [fréquences de la tour](#tower-frequencies), comme l'ATIS.

Pour le désactiver — par exemple si votre mission fait son propre briefing :

```yaml
modules:
  WEATHER:
    enabled: true
    welcomeBrief: false
```

---

## Fréquences de la tour {#tower-frequencies}

L'accueil à la prise de slot et l'ATIS du menu radio se terminent par la ligne qui dit comment appeler la tour du terrain : ses fréquences UHF, VHF et FM, puis son TACAN.
Ce sont celles que DCS donne au terrain, celles que montre sa fiche dans la vue F10.

```
Tour 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X
```

Les scripts de mission n'ont aucun moyen de demander ces fréquences à DCS : elles viennent d'une table livrée avec les scripts (`veafAirfieldFrequencies.lua`), relevée dans DCS et régénérée par `veaf-build update-dcs-data --airfield-freqs`.
Un porte-avions, un FARP ou un terrain absent de la table n'ont pas de ligne du tout, plutôt qu'une ligne vide ou inventée.

Si le plan radio de la mission donne au terrain **son propre canal** — une entrée de la collection `bases` de `src/presets.yaml` —, et que ce canal diffère de la tour DCS, une seconde ligne le donne, sous le titre que le pilote lit dans ses presets :

```
Tour 260.000 UHF / 131.000 VHF / 40.400 FM — TACAN 16X
Canal de la mission Batumi / 16X : 270.300 UHF / 130.300 VHF
```

Le canal est rattaché au terrain comme le fait `veaf-tools content airfield-channels` : par le nom DCS, ou par son premier mot quand aucun autre terrain de la carte ne le partage.
Quand il reprend les fréquences de la tour, il n'ajoute rien et la seconde ligne n'apparaît pas.

Une mission qui **rend l'ATC silencieux** (`mission.silence_atc_on_all_airbases`) laisse une tour qui ne répond à personne : quand le terrain a un canal de mission, ce canal est alors la seule ligne donnée.
Quand il n'en a pas — le cas courant —, la fréquence DCS est quand même donnée, puisque c'est la seule qui existe.

---

## Voir aussi

- [Référence CLI](../../CLI_REFERENCE.md#inject-weather) — toutes les options de `veaf-tools content inject-weather`
- [Référence API Lua](../../LUA_API_REFERENCE.md) — API complète de `veafWeather`
