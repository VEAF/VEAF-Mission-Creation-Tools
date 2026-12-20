# veafAirWaves — Attaques aériennes par vagues

**Module ID:** `AIRWAVES` | **Fichier:** `veafAirWaves.lua`

> **Voir en jeu** : étape 12 « Arène BVR (vagues aériennes) » de la [mission de démo](https://github.com/VEAF/VEAF-Demo-Mission-v6#la-visite-guidée).

---

## Objectif

Définit des zones qui font apparaître des vagues récurrentes d'aéronefs IA. Dès qu'un joueur humain d'une coalition déclenchante entre dans la zone, la première vague est lancée. À chaque vague détruite, la suivante apparaît (avec des délais optionnels). Gère la réinitialisation à la mort d'un joueur et des messages radio personnalisés.
La taille des vagues ne suit pas le nombre de joueurs : c'est `number` qui la fixe, vague par vague.

---

## Dépendances

- `veafSpawn` — spawn d'aéronefs IA
- `veafRadio` — messages de statut (optionnel)

---

## Activation

Pas d'`initialize()` global. Chaque zone est créée individuellement, puis démarrée avec `:start()` :

```lua
local defenseZone = AirWaveZone:new()
  :setName("AW-East")
  :setTriggerZone("ZONE-AIRWAVES-EAST")
  :setDescription("Zone d'interception est")
  :addPlayerCoalition(coalition.side.BLUE)
  :addWave({ "MiG-23 Wave 1a", "MiG-23 Wave 1b" })
  :addWave({ "MiG-29 Wave 2" })
  :start()
```

---

## Configuration (`mission.yaml`) {#configuration-missionyaml}

```yaml
modules:
  AIRWAVES:
    enabled: true          # défaut : true
    logLevel: info        # surcharge optionnelle du niveau de log
    airwave_zones:
      - name: "Zone BVR"                  # REQUIS — identifiant interne
        description: "Arène BVR Est"      # affiché dans les messages (optionnel)
        start: true                       # true = démarrer automatiquement au lancement
        player_coalitions: [BLUE]         # BLUE | RED — coalition dont les joueurs déclenchent les vagues
        zone_center_coordinates: "N41°00'00\" E044°00'00\""  # ou trigger_zone_name
        trigger_zone_name: "ZONE-BVR-EST"  # nom de la zone de trigger DCS (alternative aux coordonnées)
        zone_radius: 50000               # rayon en mètres (avec les coordonnées)
        draw_zone: true                  # dessiner le contour de la zone sur la carte
        respawn_default_offset: [0, 0]   # [delta_lat_m, delta_lon_m] décalage depuis le centre
        respawn_radius: 1000             # rayon de dispersion autour du point de spawn (mètres)
        delay_before_activation: 60      # secondes avant la première vague après entrée des joueurs
        delay_between_waves: 120         # délai fixe entre les vagues (remplacé par min_seconds_between_waves s'il est donné)
        max_altitude_ft: 30000          # plafond de détection des joueurs en pieds — un joueur au-dessus n'est pas compté dans la zone
        min_altitude_ft: 1000           # plancher de détection des joueurs en pieds
        max_seconds_outside_ia: 300     # secondes avant de détruire une unité IA sortie de la zone (défaut : 30)
        minimum_life_percent: 10        # pourcentage de vie (0–100) sous lequel une unité IA est considérée comme détruite (défaut : 0)
        reset_when_dying: false         # réinitialiser toutes les vagues quand un joueur meurt (défaut : true)
        closed_once_active: false       # true = mort c'est mort : un intrus est averti, pris sous le feu, puis détruit
        max_seconds_outside_players: 30 # délai de l'escalade (sortie de zone, intrus d'une zone fermée)
        # links: ["Maykop"]             # bases, FARP, navires, groupes ou statics dont dépend la zone
        # follow_unit: "CVN-74"         # la zone suit cette unité
        message_start: "Zone active !"  # message personnalisé de début de zone (optionnel)
        message_wait_for_humans: "En attente des joueurs..."
        message_wave_deployed: "Vague en approche !"
        message_end_zone: "Zone libérée !"
        waves:
          - groups: "su27-flight"       # nom de groupe DCS, liste YAML de noms, ou commande VEAF
            delay: 0                    # secondes après cette vague avant la suivante ; -1 = simultané
            number: "1-2"              # groupes à choisir : entier ou plage "min-max" (défaut : 1)
            bias: 0                     # décaler la sélection aléatoire vers les entrées plus difficiles
          - groups: "su30sm-flight"
            delay: 120
            friendly_groups: ["Tanker"]   # à défendre : s'ils meurent tous, la zone est perdue
            support_groups: "AWACS rouge" # de décor : ne comptent ni pour la fin de vague ni pour la défaite
```

### Champs communs de `airwave_zones[]`

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| `name` | string | — | Oui | Identifiant interne |
| `description` | string | — | Non | Libellé affiché dans les messages et les logs |
| `start` | booléen | `false` | Non | Démarrage automatique au lancement de la mission |
| `player_coalitions` | string[] | — | Non | Coalitions dont les joueurs déclenchent les vagues (`BLUE`, `RED`). Les vagues apparaissent pour le camp opposé |
| `links` | string[] | `[]` | Non | Ce dont dépend la zone : bases aériennes, FARP, navires, groupes ou statics, par leur nom DCS. Une base ou un FARP qui n'est plus tenu par le camp des vagues, ou trop endommagé, **met la zone en pause** (la vague en cours disparaît) jusqu'à sa reprise ; un navire, un groupe ou un static détruit **l'arrête pour de bon** |
| `follow_unit` | string | — | Non | Nom d'une unité que la zone suit (un porte-avions, par exemple). Une trigger zone liée à une unité dans l'éditeur la suit aussi, sans cette clé. Le tracé sur la carte, lui, reste où il a été posé au démarrage |
| `closed_once_active` | booléen | `false` | Non | **Mort c'est mort** : une fois la zone lancée, un humain qui n'y était pas à l'activation — ou qui revient dans le slot d'un avion abattu — est averti, puis pris sous la flak, puis détruit, avec le délai de `max_seconds_outside_players` (30 s sans lui) |

### Localisation de la zone (utiliser l'une ou l'autre)

| Champ | Type | Description |
|-------|------|-------------|
| `trigger_zone_name` | string | Nom de la zone de trigger DCS (recommandé) |
| `zone_center_coordinates` | string | Chaîne de coordonnées, ex : `"N41°00'00\" E044°00'00\""` |
| `zone_radius` | nombre | Rayon de la zone en mètres (requis avec les coordonnées) |

#### Écrire une coordonnée avec des secondes {#coordinate-with-seconds}

Le symbole des secondes est un guillemet double, et c'est la forme que DCS affiche à
l'écran — la coordonnée que vous recopiez depuis le jeu contient donc deux `"`. Deux
façons de l'écrire en YAML :

```yaml
# Entre guillemets doubles : le symbole des secondes doit être échappé par un antislash
zone_center_coordinates: "N41°00'00\" E044°00'00\""

# Entre guillemets simples : rien à échapper, mais le symbole des minutes doit être doublé
zone_center_coordinates: 'N41°00''00" E044°00''00"'
```

Les deux donnent la même position. Les espaces font aussi office de séparateurs, si vous
préférez éviter la ponctuation : `N41 00 00 E044 00 00`.

Jusqu'à la 6.17, une coordonnée écrite avec des secondes cassait le `veaf-config.lua`
généré, que DCS refusait alors *en entier* — la mission se chargeait sans aucun menu radio
VEAF. Le build vérifie désormais le fichier qu'il génère et refuse d'en livrer un qui ne
se lit pas.

### Timing et limites

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `delay_before_activation` | entier | `0` | Secondes avant la première vague après entrée des joueurs ; `delay_between_waves` ne compte qu'entre les vagues suivantes |
| `delay_between_waves` | entier | `0` | Délai fixe entre les vagues, pour une vague qui ne donne pas son propre `delay` |
| `min_seconds_between_waves` | entier | — | Remplace `delay_between_waves` quand il est donné. Le délai reste **fixe** : les scripts n'ont pas de délai tiré au hasard |
| `max_seconds_between_waves` | entier | — | **Sans effet** : lu par aucun script, il est ignoré au build |
| `max_altitude_ft` | entier | — | Plafond de détection des joueurs : un joueur au-dessus n'est pas compté dans la zone |
| `min_altitude_ft` | entier | — | Plancher de détection des joueurs : un joueur en dessous n'est pas compté dans la zone |
| `max_seconds_outside_ia` | entier | `30` | Secondes avant qu'une unité IA sortie de la zone soit détruite |
| `max_seconds_outside_players` | entier | — | Délai de l'escalade appliquée à un joueur sorti de la zone, ou à un intrus d'une zone fermée : flak passé ce délai, destruction passé le double |
| `minimum_life_percent` | nombre | `0` | Pourcentage de vie (0–100, comparé à `100 × vie / vie initiale`) sous lequel une unité IA est considérée comme détruite |

### Champs de `waves[]`

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `groups` | string ou string[] | — | Nom de groupe DCS, liste YAML de noms (`["su27-a", "su27-b"]`), ou commande VEAF (`-cap Su-27`, `[0,0]_spawn cap, name Su-27`). Seule une entrée qui commence par `-` ou `[` est lue comme une commande : un `_spawn …` sans crochets est pris pour un nom de groupe. Une chaîne n'est **pas** découpée sur les espaces : elle désigne un seul groupe. `validate` vérifie que chaque nom qui n'est pas une commande existe dans la mission |
| `delay` | entier | `delay_between_waves` | Secondes après la vague avant la suivante ; `-1` = simultané |
| `number` | string \| entier | `1` | Groupes à choisir : `2` ou plage `"1-3"`. Sans `number`, un seul groupe de la liste apparaît, tiré au hasard |
| `bias` | entier | `0` | Décaler l'index de début aléatoire vers les entrées plus difficiles |
| `friendly_groups` | string ou string[] | — | Groupes ou commandes VEAF **à défendre**, spawnés avec la vague pour le camp des joueurs. S'ils meurent tous, la zone est perdue — même message et même reset que la mort des joueurs. Les survivants disparaissent avec la vague |
| `support_groups` | string ou string[] | — | Groupes ou commandes VEAF **sans importance** (soutien, défense), spawnés avec la vague pour le camp des vagues. Ils ne comptent ni pour la fin de la vague ni pour la défaite, et disparaissent avec elle |

### Menu radio de contrôle (raccourci)

Les commandes de démarrage/arrêt/réinitialisation d'une zone AirWave **n'existent pas** dans le menu radio VEAF standard (contrairement à CombatZone ou Carrier). Pour donner au Mission Master un contrôle F10 sur une zone, ajoutez `radio_menu: true` à sa définition : le framework génère automatiquement un sous-menu nommé d'après la zone, avec les commandes « Démarrer &lt;nom&gt; », « Arrêter &lt;nom&gt; » et « Réinitialiser &lt;nom&gt; ».

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| `radio_menu` | booléen | `false` | Non | Générer automatiquement un sous-menu radio F10 de contrôle de cette zone |
| `radio_menu_restrict_to_group` | string | — | Non | Nom d'un groupe DCS ; le sous-menu généré n'apparaît que pour ce groupe |
| `radio_menu_secured` | booléen | `false` | Non | Commandes **sécurisées** : seul un pilote de ce groupe ayant le niveau de sécurité requis peut les exécuter. Exige `radio_menu_restrict_to_group` ; le build refuse sinon |

```yaml
modules:
  AIRWAVES:
    airwave_zones:
      - name: "Zone BVR"
        start: true
        player_coalitions: [BLUE]
        trigger_zone_name: "ZONE-BVR"
        waves:
          - groups: "su27-flight"
        radio_menu: true                         # génère le sous-menu de contrôle
        radio_menu_restrict_to_group: "MM Ctrl"  # optionnel : réserver le sous-menu à ce groupe DCS
        radio_menu_secured: true                 # optionnel : et exiger le niveau de sécurité (commandes « +… »)
```

!!! warning "Ce menu n'est pas sécurisé"
    Sans `radio_menu_restrict_to_group`, le sous-menu est proposé à **tous les joueurs**, des deux
    camps, et ses commandes s'exécutent sans demander de niveau de sécurité. Sur un serveur public,
    n'importe quel pilote peut arrêter ou réinitialiser une zone pendant que d'autres y combattent.
    Réservez-le à un groupe de Mission Master avec `radio_menu_restrict_to_group` — en sachant que tout
    joueur qui prend le slot de ce groupe voit le menu à son tour — et ajoutez `radio_menu_secured: true`
    pour que ce pilote doive en plus avoir le niveau de sécurité requis.

C'est le **mécanisme 1** (raccourci par module). Pour un menu MM personnalisé, structuré ou combinant plusieurs actions (AirWaves, QRA, flags, messages, Lua), utilisez le **mécanisme 2** décrit dans [veafRadio → Menus radio en YAML](veafRadio.md#radio-menus-in-yaml).

### Exemple minimal

```yaml
modules:
  AIRWAVES:
    enabled: true
    airwave_zones:
      - name: "Arène BVR"
        start: true
        player_coalitions: [BLUE]
        trigger_zone_name: "ZONE-BVR"
        delay_between_waves: 90
        waves:
          - groups: "su27-2ship"
            delay: 0
          - groups: "su30sm-2ship"
            delay: 60
```

---

## Méthodes du builder AirWaveZone

| Méthode | Description |
|---------|-------------|
| `:setName(name)` | Identifiant interne |
| `:setTriggerZone(zoneName)` | Zone de trigger DCS définissant la zone d'interception |
| `:setZoneCenter(vec3)` | Centre de la zone (point), alternative à la zone de trigger |
| `:setZoneCenterFromCoordinates(coords)` | Centre de la zone depuis une chaîne de coordonnées |
| `:setZoneRadius(m)` | Rayon de la zone en mètres (avec un centre) |
| `:setDescription(text)` | Libellé pour les messages et les logs |
| `:addWave(...)` | Ajouter une vague — voir [Définition d'une vague](#wave-definition) |
| `:resetWaves()` | Vider toutes les vagues ajoutées (utile après `veaf.deepCopy`) |
| `:addPlayerCoalition(side)` | Ajouter une coalition dont les joueurs comptent (ex : `coalition.side.BLUE`) |
| `:setRespawnRadius(m)` | Rayon de dispersion des spawns (défaut : 250 m) |
| `:setRespawnDefaultOffset(lat, lon)` | Décalage par rapport au centre de zone pour les spawns (mètres) — premier nombre vers le nord, second vers l'est ; voir [plus bas](#spawn-offset) |
| `:setMaxSecondsOutsideOfZoneIA(n)` | Secondes avant qu'un groupe IA hors zone soit considéré comme perdu |
| `:setMaxSecondsOutsideOfZonePlayers(n)` | Délai de l'escalade d'un joueur sorti de la zone (ou d'un intrus d'une zone fermée) : flak passé ce délai, destruction passé le double |
| `:setClosedOnceActive(bool)` | Fermer la zone une fois lancée : mort c'est mort |
| `:setFollowUnit(unitName)` | La zone suit cette unité, un porte-avions par exemple |
| `:addLink(name)` | Faire dépendre la zone d'une base, d'un FARP, d'un navire, d'un groupe ou d'un static |
| `:setLinkMinLifePercent(pct)` | Vie minimale d'une base liée (0–1, défaut `0,9`) |
| `:setCoalition(side)` | Camp des vagues (défaut : l'opposé des joueurs) |
| `:setDelayBetweenWaves(n)` | Délai par défaut en secondes entre les vagues |
| `:setDelayBeforeActivation(n)` | Secondes après l'entrée des joueurs avant la première vague |
| `:setMinimumAltitudeInFeet(n)` | Plancher de détection des joueurs (en pieds) |
| `:setMaximumAltitudeInFeet(n)` | Plafond de détection des joueurs (en pieds) |
| `:setMinimumLifeForAiInPercent(n)` | Pourcentage de vie (0–100) sous lequel une unité IA est considérée comme détruite (défaut : 0) |
| `:setResetWhenDying(bool)` | Réinitialiser la zone quand un joueur meurt (défaut : `true`) |
| `:setSilent(bool)` | Supprimer tous les messages |
| `:setDrawZone(bool)` | Dessiner le contour de la zone sur la carte |
| `:setOnStart(fn)` | Callback `(zoneName, playerUnits)` quand la zone s'active |
| `:setOnDeploy(fn)` | Callback `(zoneName, waveIndex, playerUnits)` quand une vague est lancée |
| `:setOnDestroyed(fn)` | Callback `(zoneName, waveIndex, playerUnits)` quand une vague est détruite |
| `:setOnWon(fn)` | Callback `(zoneName, playerUnits)` quand toutes les vagues sont terminées |
| `:setOnLost(fn)` | Callback `(zoneName, playerUnits)` quand la zone est perdue |
| `:setOnStop(fn)` | Callback `(zoneName, playerUnits)` quand la zone est arrêtée |
| `:setMessageStart(text)` | Message personnalisé de démarrage de zone |
| `:setMessageDeploy(text)` | Message personnalisé de vague lancée |
| `:setMessageDeployPlayers(text)` | Message BRAA personnalisé envoyé aux joueurs en zone |
| `:setMessageDestroyed(text)` | Message personnalisé de vague détruite |
| `:setMessageWon(text)` | Message personnalisé de toutes vagues terminées |
| `:setMessageLost(text)` | Message personnalisé de zone perdue |
| `:setMessageStop(text)` | Message personnalisé d'arrêt de zone |
| `:start()` | Démarrer la zone |
| `:stop()` | Arrêter la zone |

---

## Définition d'une vague {#wave-definition}

`addWave(...)` accepte plusieurs formes — de la plus simple à la plus puissante :

```lua
-- Un seul nom de groupe
:addWave("Bandits Alpha")

-- Plusieurs noms de groupes d'un coup : un seul apparaît, tiré au hasard
:addWave("Bandits Alpha", "Bandits Bravo")

-- Une table de noms de groupes : là aussi, un seul apparaît
:addWave({ "Bandits Alpha", "Bandits Bravo", "Bandits Charlie" })

-- Une table de paramètres avec contrôle complet
:addWave({
  groups  = { "Fighter 1", "Fighter 2", "Fighter 3", "Fighter 4", "Fighter 5" },
  number  = "1-3",   -- choisir entre 1 et 3 de ces groupes au hasard
  bias    = 2,        -- les 2 premiers groupes ne sont jamais tirés ; le 5e l'est 3 fois sur 5
  delay   = 30,       -- attendre 30 s avant la vague suivante une fois celle-ci nettoyée
})
```

### `number` — contrôler combien de groupes apparaissent

`number` définit combien de groupes de la liste apparaissent réellement. Sans `number`, il vaut 1 : une liste de plusieurs noms fait apparaître un seul groupe, tiré au hasard. Pour les faire tous apparaître, donnez leur nombre (`number = 3` pour trois noms) : chaque groupe est alors tiré au hasard, un même nom peut sortir deux fois. Valeurs possibles :
- un entier : `number = 2` fait toujours apparaître exactement 2 groupes ;
- une plage sous forme de chaîne : `number = "2-4"` fait apparaître 2, 3 ou 4 groupes au hasard.

Si `number` dépasse la longueur de la liste, un même groupe peut être tiré plusieurs fois — utile pour faire apparaître plusieurs exemplaires de la même menace.

### `bias` — pencher vers les variantes plus difficiles

`bias` décale l'index tiré vers la fin de la liste : le script tire un index entre 1 et la longueur de la liste, ajoute `bias`, puis ramène le résultat au dernier groupe s'il dépasse.
Un `bias` de 0 (défaut) tire uniformément dans toute la liste.
Un `bias` de 3 sur une liste de 6 groupes rend les 3 premières entrées **impossibles** à tirer, et le dernier groupe sort deux fois sur trois.

L'usage typique consiste à ordonner les groupes du plus facile au plus difficile — en début de campagne, `bias` reste à 0, puis vous l'augmentez au fil du temps pour rendre l'opposition progressivement plus dangereuse :

```lua
-- Un pool de vagues ordonné par difficulté. Ajustez bias= dynamiquement dans des callbacks.
:addWave({
  groups = {
    "Su-25 Flight",       -- 1 : facile
    "Su-25T Flight",      -- 2 : moyen
    "Su-27 Flight",       -- 3 : difficile
    "Su-30SM Flight",     -- 4 : très difficile
  },
  number = "1-2",
  bias   = 0,   -- démarrer facile ; monter à 2 plus tard dans la mission
})
```

### `delay` — vagues simultanées

Lorsque `delay` est **négatif**, la vague suivante apparaît immédiatement après celle-ci — sans attendre sa destruction. Cela permet d'envoyer plusieurs paquets de menaces en même temps :

```lua
:addWave({ groups = { "Fighter Escort" }, delay = -1 })  -- décolle en même temps que...
:addWave({ groups = { "Strike Package" } })              -- ...cette vague
```

### Ce que fait un groupe de chasse {#fighter-group-task}

Un groupe dont la **tâche** (dans l'éditeur) est `CAP` ou `Intercept` reçoit sa mission du script quand sa
route n'en prévoit pas : s'il ne porte aucune tâche d'engagement des aéronefs (`EngageTargets` ou
`EngageTargetsInZone` avec des cibles *Air*), il est lancé en **défense de zone** :

- il apparaît là où vous l'avez placé, avec les options de son premier point (ROE, réaction à la menace…) ;
- il rejoint la zone des vagues et y tient un hippodrome centré sur la zone, dans l'axe de son arrivée
  (branche de 20 NM, ou le diamètre de la zone s'il est plus court) ;
- il n'engage que les aéronefs qui entrent dans la zone, qu'il classe selon leur type et leur distance.

Un groupe placé **au parking ou sur la piste** garde son décollage tel que vous l'avez réglé, puis monte à
27 000 ft pour sa patrouille.
Il a **dix minutes pour décoller** (`veafAirWaves.TAKEOFF_TIMEOUT`) : tant qu'un avion n'a pas encore été vu en l'air, il roule, il n'est pas hors de combat ; resté au sol au-delà, il est compté comme tel et retiré, comme un avion qui s'est posé.

C'est donc le cas normal : placez le chasseur avec **un seul point**, sans tâche, et le script fait le
reste ; le build l'annonce pour chaque groupe concerné. Si vous voulez votre propre plan de vol, écrivez-le **avec** une tâche d'engagement des aéronefs : il
est alors suivi tel quel. Une route écrite à la main sans cet engagement est remplacée, et le build vous le
signale par un avertissement. Un groupe d'une autre tâche (`CAS`, `Ground Attack`, `Escort`…) suit toujours
sa route.

Une commande `-cap` listée dans une vague défend elle aussi la zone des vagues, et non la zone de
60 NM qu'elle dessine autour de sa propre branche.

### Commandes VEAF comme groupes {#spawn-offset}

Au lieu d'un nom de groupe DCS, vous pouvez utiliser n'importe quelle commande de spawn VEAF (la même syntaxe qu'un marqueur de la carte F10). La commande est exécutée à la position d'apparition, ajustable avec un préfixe `[latDelta,lonDelta]` (en mètres, par rapport au centre de la zone).
Un alias (`-cap`, `-sa6`) s'écrit tel quel ; une commande `_spawn` doit porter ce préfixe, `[0,0]` au besoin : sans lui, elle serait prise pour un nom de groupe.
`-cap Su-27` et `_spawn cap, name Su-27` cherchent un template d'avion `veafSpawn-Su-27…` dans la mission (voir [veafSpawn](veafSpawn.md)).

Le **premier** nombre déplace l'apparition sur l'axe nord-sud, le **second** sur l'axe est-ouest. Les deux sont positifs vers le nord et vers l'est :

```lua
:addWave({
  groups = {
    "[5000,0]-cap Su-27",                        -- 5 km au nord du centre de la zone
    "[0,-3000]_spawn cap, name MiG-29, alt 5000", -- 3 km à l'ouest, à 5 000 ft
  }
})
```

!!! warning "Changement de comportement"
    Jusqu'à la correction de ce défaut, les deux nombres étaient appliqués aux mauvais axes : le premier déplaçait l'apparition vers l'**est** et le second vers le **sud**, quels que soient leurs noms. Si votre mission utilise un décalage non nul — par ce préfixe ou par `setRespawnDefaultOffset` —, son point d'apparition change lors de la mise à jour qui apporte ce correctif, et un décalage que vous aviez réglé à l'œil sur l'ancien comportement doit être réécrit tel qu'il se lit.

Cela permet de monter facilement des menaces étagées venant de directions différentes, sans placer de groupes à l'avance dans l'éditeur de mission DCS.

---

## Exemples

### Zone d'interception basique à trois vagues

```lua
AirWaveZone:new()
  :setName("Intercept-West")
  :setTriggerZone("ZONE-WEST-INTERCEPT")
  :setDescription("Axe de menace ouest")
  :addPlayerCoalition(coalition.side.BLUE)
  :addWave({ "Su-25T Strike 1a", "Su-25T Strike 1b" })
  :addWave({ "Su-25T Strike 2a", "Su-25T Strike 2b", "Su-25T Strike 2c" })
  :addWave({ "Su-24M Deep Strike" })
  :setDrawZone(true)
  :setOnWon(function()
    trigger.action.setUserFlag("WEST_CLEAR", true)
  end)
  :start()
```

### Vagues aléatoires à difficulté croissante

```lua
AirWaveZone:new()
  :setName("Intercept-East")
  :setTriggerZone("ZONE-EAST-INTERCEPT")
  :setDescription("Axe de menace est — difficulté progressive")
  :addPlayerCoalition(coalition.side.BLUE)
  -- Vague 1 : tirer 1 ou 2 chasseurs légers dans un pool
  :addWave({
    groups = { "MiG-21 Flight", "MiG-23 Flight", "MiG-29 Flight", "Su-27 Flight" },
    number = "1-2",
    bias   = 0,
    delay  = 120,   -- 2 minutes de répit avant la vague 2
  })
  -- Vague 2 : chasseurs moyens, pool un peu plus difficile
  :addWave({
    groups = { "MiG-29 Flight", "Su-27 Flight", "Su-30SM Flight" },
    number = 2,
    bias   = 1,
    delay  = 60,
  })
  -- Vague 3 : escorte lourde + attaque au sol simultanée (delay négatif)
  :addWave({ groups = { "Su-27 Escort" }, delay = -1 })
  :addWave({ groups = { "Su-24M Strike" } })
  :setDrawZone(true)
  :start()
```

### Réutiliser une zone modèle par copie profonde

Quand plusieurs secteurs partagent la même structure de vagues, définissez une zone modèle et clonez-la. Utilisez `:resetWaves()` pour vider les vagues du modèle avant d'ajouter celles propres au secteur :

```lua
-- Définir un modèle partagé (PAS encore démarré)
local zoneTemplate = AirWaveZone:new()
  :addPlayerCoalition(coalition.side.BLUE)
  :setDrawZone(true)
  :addWave({ "MiG-29 Wave 1" })
  :addWave({ "Su-27 Wave 2" })

-- Cloner et personnaliser pour chaque secteur
local zoneNorth = veaf.deepCopy(zoneTemplate)
zoneNorth
  :setName("AW-North")
  :setTriggerZone("ZONE-AW-NORTH")
  :setDescription("Secteur nord")
  :start()

local zoneSouth = veaf.deepCopy(zoneTemplate)
zoneSouth
  :setName("AW-South")
  :setTriggerZone("ZONE-AW-SOUTH")
  :setDescription("Secteur sud")
  :resetWaves()                          -- vider les vagues du modèle
  :addWave({ "Su-25T Wave 1" })          -- ajouter les vagues propres au secteur
  :addWave({ "Su-24M Wave 2", "Su-24M Wave 2b" })
  :start()
```

---

## Cycle de vie de la zone (machine d'états)

Chaque `AirWaveZone` passe par une série d'états nommés. Les connaître aide à lire les logs ou à écrire des callbacks.

```
STOP ──start()──► READY
                    │  joueur(s) entrent dans la zone
                    ▼
         WAITING_FOR_MORE_HUMANS
                    │  délai d'activation écoulé
                    ▼
              ┌── NEXTWAVE ──┐
              │               │
         dernière vague   autres vagues
              │               │
              ▼               ▼
            OVER    WAITING_FOR_NEXTWAVE
                            │  délai entre vagues écoulé
                            ▼
                          ACTIVE
                            │  vague détruite
                            └──► NEXTWAVE  (boucle jusqu'à OVER)
```

| État | Signification |
|------|---------------|
| `STOP` | Zone inactive — `stop()` a été appelé ou la zone n'a jamais démarré. |
| `READY` | Zone démarrée, en attente de joueurs. |
| `WAITING_FOR_MORE_HUMANS` | Au moins un joueur est dans la zone ; le minuteur d'activation tourne. |
| `NEXTWAVE` | État d'aiguillage transitoire : décide immédiatement entre `OVER` et `WAITING_FOR_NEXTWAVE`. |
| `WAITING_FOR_NEXTWAVE` | Prochain slot de vague disponible ; le délai entre vagues décompte. |
| `ACTIVE` | La vague courante est spawnée et vivante. |
| `OVER` | Toutes les vagues ont été détruites — la zone est terminée. |
| `PAUSED` | Une base liée est perdue : la vague en cours a disparu, la zone attend que la base soit reprise, puis redémarre. |

`NEXTWAVE` est un état transitoire que la zone traverse en un seul cycle de `check()` : elle n'y reste jamais. Les callbacks comme `setOnDestroyed` se déclenchent à la sortie de `ACTIVE → NEXTWAVE`, et `setOnWon` à l'entrée de `NEXTWAVE → OVER`.

---

## Voir aussi

- [veafQraManager](veafQraManager.md) — système de scramble défensif
- [veafCombatZone](veafCombatZone.md) — zones de combat terrestres
- [Référence API Lua](../../LUA_API_REFERENCE.md) — API complète de `veafAirWaves`
