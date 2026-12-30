# veafShortcuts — Alias de marqueurs

**Module ID :** `SHORTCUTS` | **Fichier :** `veafShortcuts.lua`

---

## Objectif

Fournit des commandes marqueur courtes et faciles à retenir (alias) qui correspondent à des commandes `_spawn` ou autres commandes VEAF complètes. Les joueurs tapent `-nomAlias` dans un marqueur F10 au lieu de mémoriser la syntaxe complète des commandes.

---

## Fonctionnement

1. Le joueur place un marqueur F10 avec un texte commençant par `-`
2. `veafShortcuts` résout l'alias vers la commande VEAF sous-jacente
3. La commande résolue est exécutée comme si le joueur l'avait tapée directement

Les alias peuvent inclure des **paramètres aléatoires** (ex : `-sam` choisit un niveau de défense aléatoire à chaque fois).

---

## Activation

```lua
veafShortcuts.initialize()
```

Cela enregistre automatiquement la liste d'alias par défaut.

> **Activé par défaut.** Les alias intégrés (`-shilka`, `-sa2`, …) fonctionnent d'emblée — la liste `shortcuts:` ci-dessous ne sert qu'à ajouter vos *propres* alias.

---

## Configuration (`mission.yaml`) {#configuration-missionyaml}

```yaml
modules:
  SHORTCUTS:
    enabled: true          # défaut : true
    logLevel: info        # surcharge optionnelle du niveau de log
    shortcuts:            # définitions d'aliases personnalisés
      - name: "-fumeerouge"           # nom de l'alias, tiret compris : c'est ce que le joueur tape
        description: "Fumée rouge"     # décrit l'alias dans la liste exportée des alias
        command: "_spawn smoke, color red"  # commande VEAF à exécuter
        bypass_security: false        # true = saute le contrôle de niveau de la commande (toujours disponible)
```

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| `enabled` | booléen | `true` | Non | Activer ou désactiver le module |
| `logLevel` | string | *(global)* | Non | Surcharge du niveau de log par module |
| `shortcuts` | objet[] | `[]` | Non | Alias personnalisés supplémentaires |
| `shortcuts[].name` | string | — | Oui | Nom de l'alias, **tiret compris** (`-fumeerouge`) : c'est le texte exact que le joueur tape dans un marqueur. Un nom écrit sans le tiret n'est jamais reconnu, et `mission validate` le signale |
| `shortcuts[].description` | string | — | Non | Description de l'alias, reprise dans la liste exportée des alias (`AliasesList.json`) |
| `shortcuts[].command` | string | — | Oui | Commande VEAF complète à exécuter, comme on la taperait dans un marqueur (ex : `_spawn smoke, color red`) |
| `shortcuts[].bypass_security` | booléen | `false` | Non | Si true, cet alias ignore le système de sécurité |

### Exemple minimal

```yaml
modules:
  SHORTCUTS:
    enabled: true
    shortcuts:
      - name: "-moncas"          # un nom déjà pris (ici `-cas`) remplacerait l'alias intégré
        description: "Demander CAS"
        command: "_spawn group, name CAS-Template"
```

---

## Alias personnalisés

Ajoutez des alias spécifiques à votre mission dans `mission-script.lua` :

```lua
veafShortcuts.AddAlias(
  VeafAlias:new()
    :setName("-monalias")
    :setDescription("Mon spawn personnalisé")
    :setVeafCommand("_spawn group, name mon-groupe-custom")
)
```

---

## Référence des alias par défaut {#default-aliases-reference}

Les alias intégrés les plus courants sont regroupés ci-dessous. Voir la **[Référence des Alias](../../ALIASES.md)** pour la liste complète de tous les alias intégrés.

### Missions aériennes

| Alias | Description |
|-------|-------------|
| `-cap` | CAP dynamique (nécessite le nom de l'appareil) |
| `-awacs` | AWACS en hippodrome depuis le marqueur, dans Skynet et liaison de données allumée ; `escort <template>` ajoute une escorte |
| `-escort` | Escorte de chasse pour l'avion ami ou neutre le plus proche du marqueur (template en option) |
| `-airstart` | Démarrer une mission de combat (nécessite un nom) |
| `-airstop` | Arrêter une mission de combat (nécessite un nom) |
| `-zonestart` | Activer une zone de combat (nécessite un nom) |
| `-zonestop` | Désactiver une zone de combat (nécessite un nom) |

### Radio

| Alias | Description |
|-------|-------------|
| `-send` | Envoyer un message radio (nécessite `"MESSAGE"`) |
| `-play` | Jouer un fichier son (nécessite `"NOMFICHIER"`) |

### Mission Master

| Alias | Description |
|-------|-------------|
| `-flag` | Lire la valeur d'un flag (nécessite un nom) |
| `-flagon` | Mettre un flag à ON (nécessite un nom) |
| `-flagoff` | Mettre un flag à OFF (nécessite un nom) |
| `-run` | Exécuter un runnable (nécessite un nom) |

### Commandes utilitaires

| Alias | Description |
|-------|-------------|
| `-destroy` | Détruire toute unité dans un rayon de 100 m du marqueur |
| `-ai_set` | Définir le handler IA d'un groupe terrestre |

---

## Sécurité

La plupart des alias respectent le système de sécurité (`veafSecurity`). **Neuf** alias utilitaires
le contournent et restent toujours disponibles pour tous les joueurs : `-smoke`, `-longsmoke`, `-signal`,
`-light`, `-point`, `-tacan`, `-jtac`, `-afac`, `-beacon`.

### Le palier d'un alias {#alias-level}

Un alias qui ne contourne pas la sécurité s'exécute au palier de la commande qu'il lance : celui que le module de cette commande déclare, retrouvé par son mot-clé.
`-send` et `-play` lancent `_radio`, donc demandent un membre de confiance ; `-ai_set` et les `-arty1_*` à `-arty3_*` lancent `_gc`, donc demandent un pilote VEAF.
Les alias de spawn suivent le palier de chaque commande `_spawn`, que `veafSpawn` vérifie lui-même.

Un alias peut déclarer son propre palier, qui remplace celui de sa commande : `:setSecurityLevel("KNOWN_PILOT")` (`OPEN`, `KNOWN_PILOT`, `SENIOR_PILOT` ou `ADMIN`).
C'est le cas de `-tankerlow`, `-tankerhigh`, `-tankerhere` (et `-tanker`) et `-afachere`, au palier pilote VEAF alors que `_move` tapé à la main demande un membre de confiance.

Jusqu'à la version 6.36, un alias sautait ce contrôle : `-send`, `-tankerlow` ou `-arty1_fire` marchaient pour n'importe quel joueur.

### Ce qu'on peut taper après un alias qui contourne la sécurité {#bypass-options}

Derrière un tel alias, un marqueur de joueur n'admet que les options qui **règlent** son effet, chacune sous une forme stricte :

| Alias | Options admises |
|---|---|
| `-smoke`, `-longsmoke` | `color` (red, green, orange, blue, white) |
| `-signal` | `color` (red, green, white, yellow) |
| `-light` | `alt`, `radius` (entiers) |
| `-jtac` | `laser` (4 chiffres), `freq` (MHz), `mod` (am, fm) |
| `-afac` | `laser`, `freq`, `mod`, `alt`, `speed`, `hdg` / `heading` (entiers), `immortal` |
| `-tacan` | `channel` (1 à 3 chiffres), `band` (x, y), `code` (1 à 4 lettres ou chiffres), `radius` (0 à 999 m) |
| `-point` | un nom, sans virgule |
| `-beacon` | aucune |

Tout le reste refuse le marqueur **en entier** : rien n'est exécuté, et seul l'auteur du marqueur reçoit un message qui dit ce que l'alias accepte.
Un mot-clé de commande VEAF (`_spawn`, `_cas`…) est refusé partout derrière ces alias.
Le texte refusé n'est jamais écrit dans le journal : il peut contenir un mot de passe.

Ne changent pas : l'alias seul, les coordonnées `#…` et le délai `!N`, les alias lancés par un script (lots d'alias, zones de combat), et une mission où la sécurité est désactivée.

Un alias de votre mission qui contourne la sécurité n'admet rien derrière lui, sauf s'il le déclare dans `mission-script.lua` :

```lua
veafShortcuts.AddAlias(
  VeafAlias:new()
    :setName("-mafumee")
    :setVeafCommand("_spawn smoke")
    :setBypassSecurity(true)
    :setAllowedOptions({ color = "color", shells = "^[1-3]$" })
)
```

Une forme est le nom d'une forme de `veafShortcuts.OptionForms` (`color`, `flareColor`, `laser`, `frequency`, `modulation`, `integer`, `tacanChannel`, `tacanBand`, `morseCode`, `radius999`, `flag`), ou un motif Lua ancré.
Un alias déclaré dans `mission.yaml` avec `bypass_security: true` n'admet rien derrière lui.

**Contourner le mot de passe ne veut pas dire se taire.** Ces deux notions ont longtemps été le même
réglage dans le code, et ça se voyait : un pilote qui posait un marqueur `-tacan` n'obtenait *aucune*
confirmation — ni canal, ni bande. Le silence ne dépend plus que d'une chose : **qui a demandé**.

| Qui pose l'objet | Message au joueur |
|---|---|
| un pilote, par un marqueur sur la carte F10 | **toujours**, même si l'alias contourne le mot de passe |
| un script — zone de combat, vague AirWaves, unité placée à l'avance | **aucun**, sinon une zone de trente groupes afficherait trente messages |

Deux exceptions volontaires, parce que leur message n'est pas une notification mais **la donnée dont le
pilote a besoin pour s'en servir** :

- un **JTAC** annonce son code laser et sa fréquence même quand c'est un script qui l'a posé ;
- un **TACAN** annonce son canal, sa bande et son indicatif — mais seulement au marqueur. Posé par un
  script, il reste muet : c'est le comportement d'avant, laissé tel quel faute de mission qui en ait
  besoin.

---

## Voir aussi

- [Référence des Alias](../../ALIASES.md) — liste complète de tous les alias intégrés
- [veafSpawn](veafSpawn.md) — le moteur de spawn sous-jacent
- [veafSecurity](veafSecurity.md) — système de permissions

