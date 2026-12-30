# veafRemote — Commandes à distance

**Module ID:** `REMOTE` | **Fichier:** `veafRemote.lua`

---

## Objectif

Relie la mission au serveur DCS. Ce module :

- exécute dans la mission les commandes tapées dans le **tchat** (`/atis`, `/alias`, `/carrier`…) ;
- retient le niveau de chaque joueur et l'unité qu'il occupe, que [veafSecurity](veafSecurity.md) consulte pour autoriser une commande sécurisée.

---

## Prérequis {#requirements}

- Un **serveur dédié** avec le [hook serveur VEAF](veafServerHook.md). C'est lui qui lit le tchat et transmet la commande à la mission. Sans ce hook (en solo, par exemple), aucune commande de tchat ne marche.
- Un pilote inscrit dans [`veaf-pilots.txt`](veafServerHook.md) avec un niveau **supérieur ou égal à 1**. La commande d'un autre joueur est refusée sans réponse à l'écran.

Une ligne de tchat qui commence par `/` n'est jamais montrée aux autres joueurs, même si la commande est refusée.

---

## Activation

```yaml
modules:
  REMOTE: true
```

Le module n'a pas d'autre réglage. Chaque commande appartient à un autre module, et n'existe que si ce module est actif dans la mission.

---

## Commandes disponibles {#commands}

Une commande s'écrit `/<nom> <texte>`. Les majuscules ne comptent pas dans le nom.

| Commande | Module requis | Effet |
|----------|---------------|-------|
| `/atis`, `/atc`, `/weather` | `WEATHER` | Météo et informations du terrain le plus proche : voir [veafWeather](veafWeather.md#chat-commands) |
| `/air list`, `/air start <mission>`, `/air stop <mission>` | `COMBATMISSION` | Missions de combat : voir [veafCombatMission](veafCombatMission.md#remote) |
| `/carrier …` | `CARRIER` | Opérations sur porte-avions : voir [plus bas](#carrier) |
| `/alias …` | `SHORTCUTS` | Lance un alias sans poser de marqueur : voir [plus bas](#alias) |
| `/secu elevate` | `SECURITY` | Élève votre groupe à votre niveau pendant 2 minutes : voir [veafSecurity](veafSecurity.md) |
| `/point` | `NAMEDPOINTS` | Répond seulement qu'il n'y a pas de commande à distance pour les points nommés |

Si le nom est inconnu, la mission répond au pilote avec la liste des commandes disponibles. Si vous avez tapé le début d'un seul nom (`/sec elevate`), elle vous propose la commande complète, mais ne la lance pas.

Les commandes `/send`, `/pause`, `/restart`, `/restartnow`, `/halt`, `/haltnow` et `/code` sont traitées par le serveur et n'arrivent jamais à ce module : voir [veafServerHook](veafServerHook.md).

### `/carrier` {#carrier}

| Commande | Effet |
|----------|-------|
| `/carrier list` | Liste les groupes de porte-avions |
| `/carrier start <nom> [minutes]` | Démarre les opérations aériennes, pour 45 minutes par défaut |
| `/carrier stop <nom>` | Arrête les opérations aériennes |
| `/carrier atc <nom>` | Affiche les informations du porte-avions |

`<nom>` est une partie du nom du groupe, **en un seul mot et sans tiret**. Pour le groupe `CVN-71 Roosevelt`, tapez `71` ou `roosevelt` : `CVN-71` n'est pas trouvé. Si aucun groupe ne correspond, rien ne s'affiche ; l'erreur est dans le journal de la mission.

```
/carrier start roosevelt 60
```

### `/alias` {#alias}

```
/alias [position] -<alias> [options]
```

La position s'écrit **sans espace**, en MGRS ou en latitude et longitude :

```
/alias 37TGG1234512345 -sa6
/alias N42:30:00E041:30:00 -sa6
/alias -airstart Frappe-Nord
```

- Une position après l'alias marche aussi, comme sur un marqueur : `-sa6#<point nommé>`.
- Sans position, seuls marchent les alias qui n'en ont pas besoin, comme `-airstart`.
- Le [palier de l'alias](veafShortcuts.md#alias-level) s'applique avec votre niveau, comme pour un marqueur.

Voir [la liste des alias](../../ALIASES.md).

---

## Ajouter votre propre commande {#custom-command}

Dans `mission-script.lua`, donnez un nom et une fonction à `veafRemote.registerRemoteModule` :

```lua
veafRemote.registerRemoteModule("renfort", function(parameters)
  local pilot, pilotName, unitName, command = unpack(parameters)
  if pilot.level < veafSecurity.LEVEL_SENIOR_PILOT then
    veafRemote.answerPilot(unitName, "Commande réservée aux membres de confiance.")
    return false
  end
  veafRemote.answerPilot(unitName, "Renfort demandé : " .. command)
  return true
end)
```

Le pilote tape alors `/renfort nord`.

| Valeur reçue | Contenu |
|--------------|---------|
| `pilot` | Une table `{ name, level }` : le nom du pilote et son niveau |
| `pilotName` | Le nom du pilote |
| `unitName` | L'unité qu'il occupe |
| `command` | Le texte tapé après le nom de la commande |

- Le nom ne contient que des lettres sans accent et des chiffres. Évitez les noms du serveur, comme `send` ou `pause` : le hook les garde pour lui.
- **Vérifiez le niveau vous-même.** Le hook n'exige que le niveau 1.
- `veafRemote.answerPilot` ne montre le message qu'au pilote. Un spectateur, qui n'a pas d'unité, ne reçoit rien.

---

## Une commande ne répond pas {#troubleshooting}

Cherchez dans `dcs.log`, sur le serveur :

| Message | Cause |
|---------|-------|
| Aucune ligne `VEAFHOOK` | Le hook n'est pas installé, ou le serveur n'a pas redémarré depuis |
| `Unknown pilot [...] sent chat message` | Le pilote n'est pas dans `veaf-pilots.txt` |
| `Player ... was denied running command` | Son niveau est trop bas |
| `typed an unknown command` | Le nom est faux, ou le module de la commande n'est pas actif |
| `Error when [...] tried running` | La commande a échoué ; l'erreur suit sur la même ligne |

---

## Et l'ancienne commande `_remote` ? {#legacy}

Le marqueur `_remote` et la liaison avec SLMOD n'existent plus : ce module ne reçoit plus que le tchat. Un marqueur `_remote` ne fait rien.

---

## Voir aussi

- [veafServerHook](veafServerHook.md) — installer le hook et inscrire les pilotes
- [veafSecurity](veafSecurity.md) — niveaux et mots de passe
