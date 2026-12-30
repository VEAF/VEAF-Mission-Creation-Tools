# veafTransportMission — Missions de transport et logistique

**Module ID:** `TRANSPORTMISSION` | **Fichier:** `veafTransportMission.lua`

> **Voir en jeu** : étape 03 « Missions générées : CAS et transport » de la [mission de démo](https://github.com/VEAF/VEAF-Demo-Mission-v6#la-visite-guidée).

---

## Objectif

Crée une mission d'entraînement au transport et à la logistique en hélicoptère, pilotée par un marqueur sur la carte F10. Quand un marqueur `_transport` est posé, le module fait apparaître le cargo à récupérer près d'un point nommé de départ, un groupe ami qui attend ce cargo sur la zone de livraison (sous le marqueur), et, en option, des défenses anti-aériennes ennemies le long de la route.

---

## Dépendances

- `veafRadio` — menu F10
- `veafMarkers` — gestionnaire d'événement de marqueur (`_transport`)
- `veafSpawn`, `veafUnits`, `veafNamedPoints`, `veafSecurity`

Le build ajoute `SPAWN` quand `TRANSPORTMISSION` est activé.

---

## Activation

```lua
veafTransportMission.initialize()
```

> **Activé par défaut** dans le `mission.yaml` livré (`TRANSPORTMISSION: true` sous `modules:`) ; le build appelle `initialize()` pour vous. Piloté par marqueur (`_transport`), sans configuration requise — posez simplement un marqueur `_transport`.

---

## Concepts clés

- **Point de départ** — un point nommé (déclaré via `veafNamedPoints`) où apparaît le cargo à transporter. Il est obligatoire et fourni par le paramètre `from`.
- **Zone de livraison** — là où apparaît le groupe ami qui attend le cargo, sous le marqueur `_transport`. La route entre le point de départ et la zone de livraison doit faire au moins 15 km.
- **Défenses sur la route** — groupes de défense anti-aérienne ennemis optionnels, placés le long de la route quand `defense` est supérieur à `0`.
- Une seule mission de transport peut être active à la fois.

---

## Commande par marqueur

Posez un marqueur sur la carte F10 et tapez `_transport` dans son texte, suivi de paramètres séparés par des virgules ; `from` est obligatoire.
La commande est réservée aux pilotes `SENIOR_PILOT` (niveau 10 ou plus dans le `veaf-pilots.txt` du serveur) ; les autres doivent donner le mot de passe avec `password`.
Le marqueur est effacé sauf si la sécurité refuse la commande.

```text
_transport, size 3, defense 2, from FARP London
```

### Paramètres du marqueur

| Paramètre | Valeurs | Défaut | Description |
|-----------|---------|--------|-------------|
| `size <n>` | `1`–`5` | `1` | Nombre de caisses de cargo à transporter |
| `defense <n>` | `0`–`5` | `0` | Couverture anti-aérienne le long de la route (`1` = légère, `5` = lourde) |
| `blocade <n>` | `0`–`5` | `0` | **Sans effet** : le paramètre est accepté mais la génération du blocus n'est pas implémentée (TODO dans le code) |
| `from <point nommé>` | point nommé | — | Point de départ **obligatoire** où apparaît le cargo |
| `password <mdp>` | string | — | Mot de passe qui ouvre la commande à un pilote qui n'est pas `SENIOR_PILOT` |

---

## Menu radio F10

Le menu **F10 → Autres → VEAF → MISSION DE TRANSPORT** garde les mêmes entrées toute la mission. Sans mission de transport en cours, chacune (sauf l'aide) répond comment en lancer une.

- **AIDE** — rappel d'utilisation
- **Infos sur la zone de largage** — nombre d'unités amies sur la zone de livraison, ainsi que ses coordonnées (Lat/Lon, MGRS, relèvement/distance depuis le bullseye), altitude et vent
- **Passer l'objectif en cours** — annule la mission en cours et fait le ménage ; réservé aux pilotes `SENIOR_PILOT`
- **Marquage de la zone de largage** (sous-menu)
  - **Demander de la fumée sur la zone de largage** — fumigène vert sur la zone de livraison ; la demande suivante est possible 3 minutes plus tard, et l'entrée le dit si vous insistez
  - **Demander une fusée éclairante sur la zone de largage** — la demande suivante est possible 2 minutes plus tard

---

## Voir aussi

- [veafCombatZone](veafCombatZone.md) — pour les zones d'objectif de combat
- [veafNamedPoints](veafNamedPoints.md) — déclarer le point nommé donné à `from`
- [veafSecurity](veafSecurity.md) — niveaux des pilotes et mots de passe
