# Mettre en place une campagne persistante

> Cette page est celle du mission maker : de la feuille blanche au fichier `.miz` posé sur le serveur.
> Deux voies mènent au même résultat : l'assistant IA, ou la ligne de commande.
> Chaque clé de réglage est détaillée dans la [référence](../PERSISTENT_CAMPAIGN.md).

## Ce qu'il faut avoir {#prerequisites}

- Les outils VEAF installés (`veaf-tools.exe`). Les commandes de cette page se tapent dans PowerShell, qui est le shell par défaut de Windows.
- Une mission **template** : une mission de la carte voulue, avec un AWACS et deux ravitailleurs (une perche, un panier). Elle doit les contenir avant le premier `campaign next`.
- Un serveur DCS dont le `MissionScripting.lua` ouvre `io` et `lfs`. C'est le cas des serveurs VEAF. Sans eux, la campagne tourne mais ne se sauvegarde pas.

## Voie 1 : avec l'assistant IA {#with-an-ai}

L'assistant construit la campagne de bout en bout, sans terminal.
Vous apportez le théâtre, le front et vos choix : il écrit le fichier, prépare la mission, la construit et la contrôle.
La marche à suivre, étape par étape, est dans [Avec une IA](../PERSISTENT_CAMPAIGN.md#with-an-ai).
L'installation de l'assistant est dans [Installer l'assistant](../AI_ASSISTANT_INSTALL.md#for-an-ai-assistant).

## Voie 2 : en ligne de commande {#with-the-cli}

1. Créez le dossier de la campagne, par exemple `C:\Campagnes\Georgie`.
2. Copiez-y l'exemple livré, [`campaign-folder-persistent/campaign.yaml`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/src/defaults/campaign-folder-persistent/campaign.yaml), et réécrivez-le pour votre campagne (voir plus bas).
3. Préparez dans ce dossier la mission modèle, `template\`, comme n'importe quel dossier de mission : voir [Le dossier de campagne](../CAMPAIGN.md#campaign-folder).
4. Contrôlez la campagne, créez son état de départ, puis fabriquez la mission :

```powershell
.\veaf-tools.exe campaign validate C:\Campagnes\Georgie
.\veaf-tools.exe campaign init C:\Campagnes\Georgie
.\veaf-tools.exe campaign next C:\Campagnes\Georgie
```

- `validate` contrôle le fichier et signale chaque défaut connu. Une erreur arrête, un avertissement se lit.
- `init` écrit l'état de départ de la campagne (`campaign-state.yaml`) depuis `campaign.yaml`. Il refuse d'écraser un état existant.
- `next` fabrique la mission et ses briefings dans `missions\mission-01\`. Relancé sur le même dossier, il met la mission à jour sans toucher à votre travail.

Puis on construit la mission du dossier `missions\mission-01\mission` comme n'importe quelle mission VEAF :

```powershell
.\veaf-tools.exe mission build mission.miz C:\Campagnes\Georgie\missions\mission-01\mission
```

Le premier argument, `mission.miz`, laisse `mission.yaml` donner son nom au fichier ; le second est le dossier de la mission.

`campaign apply` ne sert pas ici : il n'y a pas d'« entre deux missions ».

## Décrire la campagne : `campaign.yaml` {#campaign-yaml}

C'est le `campaign.yaml` d'une campagne multi-missions, avec `mode: persistent` et, au besoin, un bloc `dynamic:`.
Les objectifs sont facultatifs : sans eux, la victoire, c'est de tenir toutes les zones. Avec eux, voir [les objectifs de la mission](../PERSISTENT_CAMPAIGN.md#objectives).

```yaml
campaign:
  name: Front de Géorgie
  theatre: Caucasus
  era: MODERN
  mode: persistent
  player_side: blue

zones:
  - { name: Kobuleti, at: { airfield: Kobuleti }, size: airfield, side: blue, radius: 3000 }
  - { name: Poti, at: { lat: 42.155, lon: 41.705 }, size: outpost, side: neutral }
  - { name: Senaki, at: { airfield: Senaki-Kolkhi }, size: airfield, side: red, radius: 3000 }

connections:
  - [Kobuleti, Poti]
  - [Poti, Senaki]
```

Un exemple complet, prêt à copier, est livré avec les outils : `src/defaults/campaign-folder-persistent/campaign.yaml`.
La syntaxe complète est dans [Déclarer une campagne persistante](../PERSISTENT_CAMPAIGN.md#declare).

### Les zones et leurs sortes {#zones}

| Sorte | Comment la déclarer | Ce qu'elle fait |
|---|---|---|
| Aérodrome | `at: { airfield: … }`, sans `kind` | se prend, ses slots suivent |
| Avant-poste | `at: { lat, lon }`, sans `kind` | une garnison |
| Usine | `kind: factory` | trois bâtiments et une petite garnison ; elle remplit le stock de ressources de son camp |
| Dépôt | `kind: depot` | trois bâtiments ; il accélère le ravitaillement et garde une réserve |

Posez une zone proche d'un aérodrome **sur** l'aérodrome (`at: { airfield: … }`) : à moins de 4 km, sans `kind`, DCS et la campagne prendraient chacun leur objet, et la validation avertit.
Le détail est dans [Usines et dépôts](../PERSISTENT_CAMPAIGN.md#zone-kinds).

### Les liaisons forment le réseau {#network}

Les `connections` relient les zones deux à deux.
Elles dessinent le réseau d'approvisionnement : la production passe de zone en zone, et seulement à travers des zones du même camp.
Une zone ennemie ou neutre coupe la route.
Une zone qu'aucune usine ni aucun dépôt n'atteint n'est plus réparée par le réseau : aucun convoi ne part pour elle.
Le fonctionnement est expliqué dans [Ravitaillement et reconstruction](supply.md) ; les clés sont dans [Le réseau d'approvisionnement](../PERSISTENT_CAMPAIGN.md#network).

Une bonne carte met au moins une usine et un dépôt par camp, et des liaisons qui laissent un détour quand une route est coupée.

### Les SAM longue portée {#long-range-sams}

`long_range_sam: true` sur une zone y pose un SAM longue portée.
Par défaut, la validation en refuse plus de deux par camp, et deux d'un même camp à moins de 120 km (`long_range_sams.per_side` et `min_spacing`) : deux SA-5 trop proches ont couvert tout un front le premier soir joué.
Réservez-les aux points clés : une grande base, une usine, un dépôt.
Voir [Les SAM longue portée](../PERSISTENT_CAMPAIGN.md#long-range-sams).

### Les réglages : le bloc `dynamic:` {#dynamic}

Tous les réglages sont facultatifs et ont une valeur par défaut :

```yaml
dynamic:
  wake_radius: 60000
  economy:
    start_credits: 500
```

La table complète est dans [Tous les réglages](../PERSISTENT_CAMPAIGN.md#settings).
Ceux du ravitaillement sont dans [Ravitaillement et reconstruction](supply.md#settings).

## Ce que `campaign next` prépare pour vous {#what-next-does}

- **Les slots** : la liste `airports:` du camp des joueurs, avec **chaque aérodrome de la campagne**, quel que soit son camp au départ. Un aérodrome pris en vol offre ainsi ses slots.
- **Les waypoints** : un par zone, au centre, numérotés. Les joueurs les lisent dans la situation, la boutique et chaque annonce. Voir [Un waypoint par zone](../PERSISTENT_CAMPAIGN.md#waypoints).
- **Le plan radio** : VHF des aérodromes, UHF de l'AWACS et des ravitailleurs. Voir [Le plan radio](../PERSISTENT_CAMPAIGN.md#radio-plan).
- **Les caisses et les troupes CTLD** : la caisse « Zone supplies », l'équipe espion « Spy » et les sapeurs « Sappers ».
- **Le dossier de théâtre et la planchette** : le briefing des pilotes, tiré de `briefing.yaml`. Voir [Le dossier de théâtre](../PERSISTENT_CAMPAIGN.md#theatre-dossier).
- **La vue F10 « fog of war »** : un pilote ne voit que les ennemis que son camp a détectés.

La météo, la date et l'heure ne sont **pas** fixées : le serveur les règle (avec RealWeather), parce qu'une campagne dure des semaines.

## Ce qui est refusé ou signalé {#checks}

`campaign validate` et `campaign next` avertissent de chaque défaut vu au premier soir de vol :

- une zone posée par coordonnées à moins de 4 km d'un aérodrome, sans `kind` ;
- aucun AWACS ni ravitailleur dans `dynamic.support.assets`, ou un nom qui n'est aucun groupe du template ;
- aucun ravitailleur à perche, ou aucun à panier : sans perche, les F-16 ne pourraient pas ravitailler ; sans panier, les F/A-18 et AV-8B non plus.
  L'A-10C II ravitaille au panier, car le build coche son adaptateur PRA ([`mission.probe_refueling_adapter`](../../MISSION_YAML_REFERENCE.md#probe-refueling-adapter)) ; sans perche, seuls les A-10 sans cet adaptateur ne pourraient pas ravitailler (A-10A, A-10C, A-10C II avec `false`) ;
- un canal radio du template nommé d'après un aérodrome d'un autre théâtre ;
- plus de SAM longue ou moyenne portée que permis, ou trop proches : c'est une erreur.

Une campagne persistante n'accepte pas de commande d'interpréteur (une unité nommée `#veafInterpreter["…"]` dans l'éditeur) : ses unités reviendraient neuves à chaque redémarrage, leurs pertes oubliées.
Déclarez ce que la campagne doit tenir comme une zone avec sa garnison.

## Le nom du fichier de la mission {#mission-file}

Le navigateur de serveurs de DCS affiche le nom du fichier : le nom par défaut est trop long, et la date change à chaque redéploiement.
`mission_file` donne un nom fixe :

```yaml
campaign:
  name: Northern Syria
  mode: persistent
  mission_file: Campagne_Oronte
```

Le build écrit alors `Campagne_Oronte.miz`, et un redéploiement remplace simplement le fichier.
Voir [Le nom du fichier de la mission](../PERSISTENT_CAMPAIGN.md#mission-file).

## Mettre la mission sur le serveur {#publish}

1. Construisez la mission (voir plus haut).
2. Posez le `.miz` sur le serveur et lancez-le.
3. Donnez aux pilotes le dossier de théâtre (PDF) et la planchette.

Pour la sauvegarde, les fichiers du serveur et le bot, voir [Administrer](admin.md).
Une campagne déjà en cours garde ce que sa sauvegarde a déjà fixé : une zone ajoutée prend son état déclaré, une zone retirée est ignorée.

## Contrôler avant de voler {#self-check}

En jeu, F10 → Autres → VEAF → Campagne → **Auto-contrôle (admin)** affiche une ligne `OK` ou `KO` par mécanisme : zones placées, sauvegarde relue et écrite, dormance, captures, usines, réseau.
Le détail est dans [Contrôler une mission en jeu](../PERSISTENT_CAMPAIGN.md#self-check).
