# Administrer une campagne persistante

> Cette page est celle de la personne qui tient le serveur : les fichiers de sauvegarde, la remise à zéro, le bot, la carte du site et ses rôles, le redéploiement, et ce qu'on sait mal.
> Les détails de chaque mécanisme sont dans la [référence](../PERSISTENT_CAMPAIGN.md).

## Ce que le serveur doit avoir {#server-requirements}

- `io` et `lfs` ouverts dans le `MissionScripting.lua` du serveur. C'est le cas des serveurs VEAF. Sans eux, la campagne tourne mais ne se sauvegarde pas, et le dit une fois dans le journal.
- Un dossier de sauvegarde que DCS peut écrire : `<Saved Games>\DCS\Missions\Saves\<nom de la campagne>\`.
- La météo, la date et l'heure sont réglées par le serveur (preset MizEdit avec RealWeather), pas par la mission.

## Les fichiers de sauvegarde {#save-files}

Dans le dossier de sauvegarde de la campagne (`<Saved Games>\DCS\Missions\Saves\<nom de la campagne>\`), quatre fichiers :

| Fichier | Contenu |
|---|---|
| `persistent.state` et `persistent.state.b` | l'état : zones, garnisons, crédits, ressources, renseignement |
| `persistent.scenery` et `persistent.scenery.b` | le décor détruit (bâtiments et poteaux tombés), écrit seulement quand un objet tombe |

Pour chaque paire, la mission écrit tour à tour dans les deux fichiers, toujours le plus ancien.
Un fichier **entier** finit par une ligne `-- VEAF-STATE-COMPLETE <n>`, et un fichier sans cette ligne a été coupé.
Au démarrage, la mission lit le plus récent des deux fichiers entiers, et le journal dit lequel.

Si DCS est arrêté de force au milieu d'une écriture, l'autre fichier reste entier : on repart du plus récent des deux.

À une victoire ou une défaite, la mission écrit aussi `persistent.result` dans ce dossier : c'est lui que lit `campaign next --result` pour préparer la mission suivante (voir [Des missions enchaînées](../PERSISTENT_CAMPAIGN.md#chain)).

### Sauvegarder une campagne {#backup}

Copiez **les quatre** fichiers.
Pour restaurer, remettez-les côte à côte dans ce dossier de sauvegarde : la mission choisit elle-même ceux qui sont entiers.
Copiez toujours les deux fichiers de chaque paire : l'un peut être coupé, l'autre est alors le seul entier.

### Ce qui n'est pas repris après un redémarrage {#not-restored}

Les avions, hélicoptères et convois en route au moment de l'arrêt sont perdus.
Les zones et les garnisons ne le sont pas, et le prix de ce qui est perdu retourne aux ressources de son camp au chargement suivant.
Un chargement d'armement en cours n'est pas sauvegardé non plus.

## Remettre la campagne à zéro {#reset}

En jeu, un administrateur utilise F10 → Autres → VEAF → Campagne → **Remettre la campagne à zéro (admin)**.
La campagne repart de son état déclaré au prochain chargement de la mission.
Une victoire ou une défaite fait la même chose.

## Redéployer une mission modifiée {#redeploy}

Avec `mission_file` (un nom de fichier fixe), un redéploiement remplace simplement le `.miz` : la configuration du serveur n'a pas à changer.

Une campagne déjà en cours garde ce que sa sauvegarde a déjà fixé :

- une zone ajoutée à `campaign.yaml` prend son état déclaré ;
- une zone retirée est ignorée, et le journal le dit ;
- une garnison déjà générée garde sa composition : pour la générer de nouveau avec de nouvelles règles, il faut une remise à zéro.

La vérification refuse une zone ajoutée après le démarrage tant que le fichier `campaign-state.yaml` du dossier de la campagne existe. Pour une campagne persistante, il ne garde rien d'utile : supprimez-le, puis relancez `campaign init` et `campaign next` sur le dossier de la campagne.

## Surveiller {#monitor}

- **En jeu** : F10 → Autres → VEAF → Campagne → **Auto-contrôle (admin)** affiche une ligne `OK` ou `KO` par mécanisme : zones placées, sauvegarde relue et écrite, dormance, captures, usines, réseau.
- **Dans `dcs.log`**, cherchez : `[CAMPAIGN DECISION]` (chaque décision de l'IA et sa raison), `[CAMPAIGN SUPPLY]` (livraisons), `[CAMPAIGN STATUS]` (un état toutes les 5 minutes), `CREDITS SUMMARY` et `ECONOMY SUMMARY` (bilans de fin de session).
  Le journal de campagne se règle par `dynamic.debug`, activé par défaut.
- Au chargement, le journal dit quel fichier de sauvegarde a été lu.

Le fichier se trouve à `%USERPROFILE%\Saved Games\DCS\Logs\dcs.log`.
Voir [Le journal de mise au point](../PERSISTENT_CAMPAIGN.md#debug-log).

## La carte du site {#site-map}

La carte <https://www.veaf.org/campaign> est alimentée ainsi :

```mermaid
flowchart LR
    M["Mission DCS"] -->|"écrit chaque minute"| F["persistent.state\n(bloc sitac)"]
    F -->|"lu par"| B["Plugin campaign\ndu bot DCSServerBot"]
    B -->|"/serverapi/campaign/..."| C["Reverse proxy\n(Caddy)"]
    C --> W["Site veaf.org"]
    W -->|"toutes les 30 s"| U["La page de la carte"]
```

- Chaque sauvegarde ajoute un bloc `sitac` au fichier d'état. Le plugin `campaign` du bot lit les deux fichiers d'état et garde le plus récent qui soit entier.
- Le site rafraîchit la carte toutes les 30 secondes : elle est aussi fraîche que la sauvegarde.
- Le reverse proxy doit laisser passer vers le bot, depuis l'adresse du site seulement, `/serverapi/campaign/list`, `/serverapi/campaign/sitac` et `/serverapi/campaign/live` en GET, et `/serverapi/campaign/live/lease` en POST.
  Les deux dernières servent au bouton « Temps réel » du game master ; sans elles, le bouton échoue et la carte reste à la minute.
- `player_side` dans `campaign.yaml` dit au bot et au site de quel camp parler en vue publique.

### Les trois niveaux et les rôles {#roles}

Le site déduit le niveau du serveur DCS de la campagne, comme en jeu : une campagne est **privée** quand son serveur a un mot de passe.

| Niveau | Qui | Ce qu'on voit |
|---|---|---|
| Visiteur | tout le monde ; sur une campagne privée, un compte qui n'est ni cadet ni membre | zones, front, territoire, liaisons, convois, crédits, joueurs, soutien, et les seules ressources du camp des joueurs |
| Pilote | un cadet ou un membre sur une campagne privée, tout compte connecté sur une campagne publique ; le contrôleur (`ROLE_CAMPAIGN_CONTROLLER`) | en plus : les unités détectées et le réseau de ravitaillement du camp des joueurs, le temps réel, la boutique et les commandes de marqueur |
| Maître de jeu | `ROLE_CAMPAIGN_GAMEMASTER` | tout, y compris les unités ennemies non détectées et le ravitaillement des deux camps |

Un pilote agit dans la mission au niveau que ses rôles Discord lui donnent en jeu : le bot le lit dans la même table que `veaf-pilots.txt` (plugin `veafpilots`, exceptions comprises).
Sans compte Discord lié, il agit au niveau de base : la boutique et les commandes ouvertes à tous.

`ROLE_CAMPAIGN_ADVANCED` (« pilote avancé ») est **obsolète** : il ne donne plus rien.
Retirez-le des lignes d'Administration, Rôles Discord qui le donnent encore.

Le filtre est double : le bot ne donne les unités et le ravitaillement qu'aux niveaux qui y ont droit, et le site retire à nouveau ce que le niveau de l'utilisateur ne permet pas.

**Donner un rôle de campagne.** Soit à la main (Administration, Utilisateurs), soit depuis Discord : dans Administration, Rôles Discord, une ligne associe un identifiant de rôle Discord à un rôle du site.
Un même rôle Discord peut avoir plusieurs lignes, donc donner plusieurs rôles du site : le rôle radio et le rôle contrôleur de campagne, par exemple. Seul le doublon exact est refusé.
Les rôles sont posés ou retirés à la connexion, puis toutes les heures, d'après les rôles du membre sur le Discord de VEAF. Il faut un compte Discord lié.

Le détail des champs du bloc `sitac` est dans [Le bloc pour la carte web](../PERSISTENT_CAMPAIGN.md#sitac), et le mode d'emploi pour les pilotes dans [La carte sur le site](../PERSISTENT_CAMPAIGN.md#site-map).

## L'historique des sauvegardes {#save-history}

Le bot garde des copies des sauvegardes de chaque campagne, et le site permet de revenir à l'une d'elles.
Il faut le plugin `campaign` du fork VEAF de DCSServerBot, avec un dossier d'historique réglé.

### Ce qui est gardé {#history-copies}

Toutes les 30 secondes, le bot regarde si `persistent.state` a changé.
Quand il a changé, le bot en écrit une copie dans `<dossier d'historique>\<campagne>\`, avec un résumé : date réelle, heure de la mission, zones de chaque camp, ressources, stock, crédits, unités, et pertes depuis la copie précédente.
Une sauvegarde identique à la précédente n'est pas recopiée.

Le bot garde :

| Copies | Espacement | Durée couverte |
|---|---|---|
| jusqu'à 10 | une toutes les 6 minutes | une heure |
| jusqu'à 12 | une par heure | une demi-journée |
| jusqu'à 30 | une par jour | un mois |

Le dossier d'historique ne doit **jamais** être servi au public : une sauvegarde montre toutes les unités des deux camps.
À la VEAF, c'est un dossier de la Storage Box hors du CDN public, que le site lit en lecture seule.

Seul `persistent.state` est copié.
Le décor détruit (`persistent.scenery`) ne l'est pas : après une restauration, ce qui est tombé reste tombé.

### La page de l'historique {#history-page}

Sur la carte du site, le bouton « Historique des sauvegardes » ouvre la page de la campagne.
On y voit les copies par tranche, leur résumé, la carte de situation de chacune, les copies « avant restauration » et le journal des restaurations.

| Qui | Rôle du site | Ce qu'il peut faire |
|---|---|---|
| Maître de jeu | `ROLE_CAMPAIGN_GAMEMASTER` | voir l'historique, et restaurer quand **aucun joueur** n'est connecté |
| Admin de campagne | `ROLE_CAMPAIGN_ADMIN`, ou administrateur du site | restaurer **même avec des joueurs**, après un préavis |

Le rôle `ROLE_CAMPAIGN_ADMIN` se donne comme les autres, à la main ou depuis un rôle Discord (voir [Les trois niveaux et les rôles](#roles)).

### Restaurer une sauvegarde {#restore}

1. Choisissez la copie dans la page, puis « Restaurer cette copie ».
2. Admin de campagne seulement : cochez « Prévenir les joueurs avant » et réglez le délai (2 minutes par défaut, 15 au plus).
3. Confirmez.

Pendant le délai, le bot prévient les joueurs toutes les 30 secondes : un message à l'écran dans DCS et une annonce sur les fréquences de garde par SRS ; il poste aussi un message sur Discord, une seule fois.
Puis le bot :

1. garde l'état actuel comme copie « avant restauration » (les 5 dernières restent) ;
2. arrête la mission ;
3. écrit la copie dans les deux fichiers d'état ;
4. relance la mission.

Pour annuler une restauration, restaurez la copie « avant restauration » qu'elle a laissée.
Les avions et les convois en route au moment de l'arrêt sont perdus, comme à tout redémarrage (voir [Ce qui n'est pas repris](#not-restored)).
Chaque restauration est inscrite au journal : qui, quand, quelle copie, et si elle a réussi.

### Les réglages du bot {#history-config}

Dans `config/plugins/campaign.yaml` du bot, bloc `history` :

| Clé | Rôle | Défaut |
|---|---|---|
| `directory` | dossier des copies, un sous-dossier par campagne ; un chemin UNC pour un partage réseau | aucun : sans lui, ni copie ni restauration |
| `guard_frequencies` | fréquences (MHz, AM) du préavis parlé par SRS | `243.0,121.5` |
| `warn_message` | texte du préavis ; `{time}` est remplacé par le temps restant | un texte en anglais |
| `discord_channel` | salon Discord du préavis | le salon des événements du serveur |

L'identifiant d'un partage réseau va dans le gestionnaire d'identification Windows du compte qui fait tourner le bot (`cmdkey`), jamais dans ce fichier.
Le préavis par SRS demande le plugin `srsgateway` du fork ; sans lui, le bot prévient en jeu et sur Discord seulement.

## Les tâches du game master {#game-master-tasks}

Le game master poste ses propres tâches avec un marqueur F10 qui commence par `_task`.
Elles s'ajoutent aux trois tâches que la campagne tire d'elle-même, sans en prendre la place.
Elles sont marquées sur la carte F10 et sur la carte du site, comme les autres, et les pilotes les voient dans le menu F10 « Tâches ».
Seul le niveau administrateur peut poster `_task`.
Le site le fait aussi, d'un clic droit sur la carte (voir [Agir dans la mission depuis la carte](site-map.md#actions)).

| Marqueur | Ce qu'il fait |
|---|---|
| `_task attack` | attaquer la zone la plus proche du marqueur ; aussi `capture`, `resupply` et `defend` |
| `_task attack, zone Kutaisi` | la même chose sur la zone nommée |
| `_task air` | supériorité aérienne |
| `_task intercept` | intercepter le raid ennemi en cours ; refusée quand aucun raid n'est en route |
| `_task free, text Escortez le convoi` | une tâche libre, à l'endroit du marqueur : le texte est l'ordre que lisent les pilotes |
| `_task free, group Convoi-1, text Escortez-le` | une tâche libre sur un groupe ; `nearest` prend le groupe le plus proche du marqueur, à 10 km au plus |
| `_task list` | les tâches ouvertes, avec leur numéro |
| `_task close, id 3, paid` | clore la tâche n°3 et verser sa récompense ; `cancel` l'annule sans rien verser |

Deux options valent pour toutes les tâches :

- `reward 500` remplace la récompense par défaut ;
- `minutes 30` limite une défense dans le temps.

`text` vient en dernier : tout ce qui le suit est l'ordre, virgules comprises.

Chaque sorte va sur une zone précise : une attaque sur une zone ennemie, une prise sur une zone neutre, un ravitaillement ou une défense sur une zone à vous.
Une zone qui ne convient pas est refusée, avec la raison.

| Tâche | Accomplie quand | Récompense par défaut |
|---|---|---|
| Attaque, prise, ravitaillement, supériorité aérienne, interception | comme les tâches de la campagne (voir [Les tâches](pilot-guide.md#tasks)) | 300, 300, 200, 200, 400 |
| Défense, avec `minutes` | la zone est encore à vous à la fin du temps | 300 |
| Défense, sans `minutes` | une attaque ennemie a visé la zone, puis plus aucun convoi ennemi ne la vise | 300 |
| Libre, sur un groupe ennemi | le groupe est détruit | 200 |
| Libre, sur un groupe ami (une escorte) | le game master la clôt lui-même : la perte du groupe ne se paie pas | 200 |
| Libre, en un point | le game master la clôt avec `_task close, id <n>, paid`, ou [depuis la carte](#close-from-map) | 200 |

La récompense va au camp des joueurs, comme celle des autres tâches.

### Terminer une tâche depuis la carte {#close-from-map}

Le game master termine aussi ses tâches depuis la carte du site, sans marqueur.

1. Choisissez le profil **Maître de jeu**.
2. Cliquez sur l'icône de la tâche : le panneau **Missions** s'ouvre dessus.
   Une tâche sans lieu, comme une supériorité aérienne, n'a pas d'icône : ouvrez le panneau vous-même.
3. Cliquez sur **Supprimer** pour l'annuler sans rien verser, ou sur **Terminer et payer** pour verser sa récompense.
4. Confirmez.

La mission termine la tâche tout de suite.
Sur la carte, la tâche reste grisée jusqu'à la sauvegarde suivante, deux minutes au plus tant que le serveur tourne.
Si le serveur est en pause ou arrêté, elle reste grisée jusqu'à ce qu'il reprenne.
« Peut-être déjà close » veut dire que la mission a refusé ou n'a pas répondu : attendez la sauvegarde suivante.
Si la tâche est toujours ouverte, ses boutons reviennent.

Seules les tâches du game master ont ces boutons, jamais celles que la campagne tire d'elle-même.

### Ce que deviennent les tâches {#task-life}

Une défense dont la zone est perdue est retirée, sans récompense.
Le marqueur d'une tâche sur un groupe suit le groupe quand il s'éloigne de plus d'un kilomètre.

Les tâches du game master sont reprises après un redémarrage de la mission, sauf une interception, qui suivait un raid perdu à l'arrêt.
Une défense reprend avec le temps qu'il lui restait.
Une tâche libre dont le groupe n'existe plus au redémarrage devient une tâche en un point, à sa dernière position : le game master la clôt lui-même.
Une défense sans `minutes` oublie au redémarrage l'attaque qui la visait, car le convoi de cette attaque ne revient pas : elle attend la suivante, ou le game master la clôt.

## Les commandes réservées aux administrateurs {#reserved}

Certaines commandes seraient de la triche dans une campagne persistante : elles sont réservées au niveau administrateur, quel que soit leur niveau ailleurs.
`-cas` est désactivée.
Une mission dont la sécurité est coupée (une copie de test) laisse tout passer, sauf `-cas`.
La liste est dans [Les commandes réservées](../PERSISTENT_CAMPAIGN.md#reserved-commands).

## Ce qu'on sait mal, et les limites connues {#limits}

- **Rien n'est repris** des avions et convois en route à l'arrêt du serveur.
- **Les camions du convoi statique** d'une zone qui se ravitaille elle-même ressortent-ils chauds dans un pod de désignation ? À vérifier en jeu.
- **L'effacement des épaves au sol** par `world.removeJunk` : à vérifier en jeu.
- **La taille d'un lot de sauvegarde** (50 éléments) est une estimation, pas une mesure.
- **Un bâtiment du décor détruit** reste-t-il détruit après un redémarrage de la mission ? L'écriture est faite ; la relecture à la reprise est à vérifier en jeu.
- Plusieurs comportements de DCS ne lèvent aucune erreur et donnent pourtant un mauvais résultat (une unité en activation tardive qui répond « présente », un SAM sans radar d'alerte). Ils sont réunis dans [les pièges du runtime DCS](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/agents/dcs-runtime-traps.md).

La liste générale est dans [Ce qui reste à vérifier en jeu](../PERSISTENT_CAMPAIGN.md#to-verify).
