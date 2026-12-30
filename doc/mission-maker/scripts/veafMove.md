# veafMove — Déplacement d'unités et gestion des routes de ravitailleurs

**Module ID:** `MOVE` | **Fichier:** `veafMove.lua`

---

## Objectif

Fournit des commandes pour déplacer ou téléporter des groupes DCS existants, et gère les routes d'orbite des ravitailleurs. Inclut des helpers pour modifier la position d'orbite (`changeTanker`) et l'altitude/vitesse d'un ravitailleur, ou pour le faire suivre une nouvelle route (`moveTanker`).

---

## Dépendances

- `veafMarkers` — pour les commandes de marqueur
- `veafRadio` — pour les entrées du menu radio
- `veafMissionDb` — lecture des fiches d'unités et de routes de la mission (`veaf.mist.getAllUnitData` est un alias VEAF, pas un appel à MiST). MiST lui-même n'est **pas** nécessaire.

---

## Activation

```lua
veafMove.initialize()
```

> **Activé par défaut** dans le `mission.yaml` livré (`MOVE: true` sous `modules:`) ; le build appelle `initialize()` pour vous.

---

## Commandes de marqueur (côté joueur)

> **Réservées aux pilotes `SENIOR_PILOT`** (niveau 10 ou plus dans le `veaf-pilots.txt` du serveur) : déplacer un ravitailleur ou un AFAC touche tous ceux qui volent.
> Ces commandes n'acceptent pas de mot-clé `password` ; voir [veafSecurity](veafSecurity.md).

### Déplacer un groupe

```
_move group, name [NOM_GROUPE]
```

Déplace le groupe nommé vers la position du marqueur, en ligne droite : le groupe reçoit une route d'un seul point, sans calcul d'itinéraire par les routes.
Accepte les mots-clés optionnels `speed`/`spd`, **en m/s** (défaut `20`, soit 39 nœuds), et `alt`/`altitude`, en mètres au-dessus de la mer.
Sans `alt`, un avion ou un hélicoptère garde son altitude. Donnez toujours `speed` à un avion : 20 m/s ne le tiennent pas en l'air (200 m/s = 390 nœuds).

### Déplacer un ravitailleur

```
_move tanker, name [NOM_GROUPE]
```

Recalcule la route d'orbite du ravitailleur nommé pour qu'elle commence à la position du marqueur. Accepte les mots-clés optionnels `speed`/`spd`, `alt`/`altitude`, `heading`/`hdg`, `distance`/`dist`, `teleport` (téléporte le ravitailleur près de la nouvelle orbite plutôt que de l'y faire voler) et `silent` (ne crée pas de points nommés `refuel start`/`refuel end`).

### Modifier l'orbite d'un ravitailleur

```
_move tankermission, name [NOM_GROUPE]
```

Prend un ravitailleur à moins de 2 km du marqueur (le premier trouvé, pas forcément le plus proche) et modifie sa vitesse (`speed`/`spd`, en nœuds) et son altitude (`alt`/`altitude`, en pieds) sans déplacer l'orbite.
Le `name` est exigé par la commande mais n'est pas lu : c'est la position du marqueur qui désigne le ravitailleur.

### Déplacer un AFAC

```
_move afac, name [NOM_GROUPE]
```

Déplace l'orbite de l'AFAC nommé vers la position du marqueur. Accepte les mots-clés optionnels `speed`/`spd` (défaut 150 nœuds), `alt`/`altitude` (défaut 15 000 pieds), `heading`/`hdg` et `immortal`.

---

## Menu radio F10

Le sous-menu **DÉPLACER** (F10 → Autres → VEAF → DÉPLACER) contient une entrée **AIDE**, puis deux entrées par ravitailleur de la mission : **<ravitailleur> - WEST** et **<ravitailleur> - EAST**.
Chacune téléporte le ravitailleur sur votre position, avec une branche de ravitaillement orientée à l'ouest (270°) ou à l'est (90°).
La vitesse et l'altitude de l'orbite dépendent de votre avion (par exemple 250 nœuds et 12 000 pieds pour un A-10C, 400 nœuds et 22 000 pieds pour un F/A-18C) ; un avion absent de la table garde celles du ravitailleur.

Les ravitailleurs listés sont ceux dont le type est `KC130`, `KC-135`, `KC135MPRS`, `KJ-2000` ou `IL-78M` ; quand le ravitailleur est déclaré dans [veafAssets](veafAssets.md), le menu affiche sa description.

---

## Gestion des ravitailleurs (API créateur de mission)

### Modifier l'orbite d'un ravitailleur

`veafMove.changeTanker(eventPos, speed, alt)` — prend un ravitailleur à moins de 2 km de `eventPos` et change sa vitesse (nœuds) et son altitude (pieds) sans déplacer l'orbite.

```lua
-- Régler le ravitailleur proche du marqueur à 430 kn / 7000 ft
veafMove.changeTanker(eventPos, 430, 7000)
```

### Déplacer un ravitailleur sur une nouvelle route

`veafMove.moveTanker(eventPos, groupName, speed, alt, hdg, distance, teleport, silent)` — recalcule la route d'orbite du ravitailleur nommé à partir de `eventPos`.

```lua
veafMove.moveTanker(eventPos, "KC-135 Texaco", 430, 7000, 270, 30, false, false)
```

---

## Comment l'orbite est trouvée {#orbit-search}

Les deux commandes de ravitailleur travaillent sur le waypoint qui porte la tâche **ORBIT**. Depuis la 6.15.12, ce point est **cherché dans toute la route**. Avant, il était supposé être l'avant-dernier : vrai pour les templates VEAF, dont la route est [approche, orbite, fin de branche], faux pour un ravitailleur généré par DCS-Liberation, dont la route est plus longue et finit par un point d'atterrissage — les deux commandes refusaient alors avec « aucune tâche ORBIT définie ».

- **Si la route porte plusieurs orbites, la première l'emporte** : c'est celle que le ravitailleur atteint d'abord, donc celle qui est en cours ou imminente.
- **Sans aucune tâche ORBIT, la commande refuse** et le dit. Déplacer un ravitailleur au mauvais endroit est pire que de dire que ce n'est pas possible.
- L'orbite peut être le **premier** ou le **dernier** point de la route ; ces routes sont valides et ne sont plus refusées.

Le point qui **suit** l'orbite est l'autre extrémité de la branche de ravitaillement — c'est la sémantique DCS d'une orbite `Race-Track`, qui fait voler l'appareil entre le point portant la tâche et le suivant. C'est pourquoi `_move tanker` le repositionne.

> Exception : une orbite `Circle` tourne autour d'un seul point et ne donne aucun rôle au point suivant. Il n'est donc pas touché — sur une route Liberation, ce serait peut-être l'atterrissage. Dans ce cas `_move tanker` ne peut pas déduire la branche : précisez `distance` et `hdg`.

---

## Constantes clés

| Constante | Valeur par défaut | Description |
|-----------|-------------------|-------------|
| `veafMove.Keyphrase` | `"_move"` | Préfixe des commandes de marqueur |

---

## Voir aussi

- [veafSpawn](veafSpawn.md) — faire apparaître de nouvelles unités
- [Référence API Lua](../../LUA_API_REFERENCE.md) — API complète de `veafMove`
