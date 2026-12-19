# Ravitaillement et reconstruction

> Dans une [campagne persistante](../PERSISTENT_CAMPAIGN.md), une zone abîmée ne se répare pas d'un coup.
> Tout ce qui est remis en place sur le terrain arrive à la vue des joueurs, à un rythme qu'ils peuvent lire, et ils peuvent l'arrêter.
> Cette page explique ce qui se passe, dans l'ordre, et les réglages qui le commandent.
> Le détail de chaque clé est dans [Le réseau d'approvisionnement](../PERSISTENT_CAMPAIGN.md#network) et [Usines et dépôts](../PERSISTENT_CAMPAIGN.md#zone-kinds).

## Les trois façons de remettre une zone en état {#three-ways}

| Qui ravitaille | Ce qui se passe | Les joueurs peuvent |
|---|---|---|
| **Une usine ou un dépôt** qui alimente la zone | Un convoi part de l'usine ou du dépôt, roule jusqu'à la zone, et ne ravitaille la zone que s'il arrive. | Détruire le convoi en route : la zone n'est pas ravitaillée, et les points qu'il portait sont perdus. |
| **La zone elle-même** (une usine ou un dépôt qui se ravitaille sur place) | Un convoi statique de camions arrive à côté des bâtiments. Au bout de 2 minutes il disparaît, et la zone récupère des unités en proportion des camions qui restent. | Détruire les camions pendant ces 2 minutes : tous détruits, la livraison est perdue. |
| **Les joueurs** | Un hélicoptère de ravitaillement, des caisses ou des troupes CTLD, ou l'achat « Hélico de ravitaillement » à la boutique. | Livrer eux-mêmes, sans attendre le réseau. |

Les deux premières sont celles de l'IA, dans les deux camps.
La troisième suit la même règle, décrite plus bas.

Le camp qui ravitaille paie les unités remises en place sur son stock sol de [ressources](../PERSISTENT_CAMPAIGN.md#resources), au prix de leur spawn.
Ce que le stock ne peut pas payer reste mort.

## Une seule règle : « peut-on ravitailler cette zone ? » {#can-be-supplied}

Le réseau, l'hélicoptère de ravitaillement, les caisses et les troupes passent par le même test, `canBeSupplied`.
Une zone **ne reçoit rien** dans trois cas :

1. Elle a perdu une unité **ou un bâtiment** il y a moins de `network.under_fire_seconds` (5 minutes).
2. Un convoi d'assaut ennemi se trouve à moins de `network.threat_radius` (5 km) de son centre.
3. Un véhicule ou des troupes ennemis se tiennent au sol dans la zone.

Un avion au-dessus de la zone ne compte jamais.
Un hélicoptère posé ne compte pas non plus, ni une caisse laissée là.
Un convoi de ravitaillement ennemi ne compte pas : il n'est pas armé.

```mermaid
flowchart TD
    A["Une livraison est prête\n(convoi, hélicoptère, caisse, troupes)"] --> B{"Zone amie ?"}
    B -- non --> X["Rien n'arrive\n(convoi : demi-tour)"]
    B -- oui --> C{"Une perte il y a\nmoins de 5 min ?"}
    C -- oui --> W["La livraison attend"]
    C -- non --> D{"Convoi d'assaut ennemi\nà moins de 5 km ?"}
    D -- oui --> W
    D -- non --> E{"Véhicule ou troupes\nennemis dans la zone ?"}
    E -- oui --> W
    E -- non --> F["La zone est renforcée"]
    W -->|"la zone se calme"| C
```

Ce que « attendre » veut dire dépend de qui livre :

- **Un convoi routier** attend à l'entrée de la zone, et fait demi-tour si la zone est perdue entre-temps.
- **Un convoi statique** reste en place, toujours une cible, et ses unités ne reviennent qu'au prochain calme.
- **Un hélicoptère** se pose, attend au sol et réessaie à chaque battement jusqu'à la fin de son délai.
- **Une caisse ou des troupes** restent en place, non consommées.

L'hélicoptère de capture de l'IA ne vise plus une zone neutre où un ennemi se tient.

## Les délais {#delays}

Le délai d'une livraison **commence quand la zone est calme**.
Il s'ajoute aux 5 minutes de calme : les deux ne se recouvrent plus.

Deux choses allongent le délai :

- **Une usine abîmée démarre tard.** Chaque bâtiment détruit ajoute `network.damaged_factory_seconds` (5 minutes) au départ de **toutes** les livraisons de cette usine, pour elle-même comme pour les zones voisines.
- **Une zone qui se ravitaille elle-même** ajoute `network.staging_seconds` (2 minutes), le temps que le convoi statique soit visible.

Pour une usine qui se ravitaille elle-même, la livraison arrive, après sa **dernière perte** :

| Bâtiments d'usine debout | Calme | Usine abîmée | Convoi visible | Total |
|---|---|---|---|---|
| 3 sur 3 | 5 min | 0 | 2 min | **7 min** |
| 2 sur 3 | 5 min | + 5 min | 2 min | **12 min** |
| 1 sur 3 | 5 min | + 10 min | 2 min | **17 min** |

La pente de 5 minutes par bâtiment est une première valeur, à régler sur le serveur.

![Trois frises : 7, 12 ou 17 minutes selon le nombre de bâtiments d'usine debout](../../assets/img/mission-maker/campaign-supply-delays.fr.svg)

Pour une zone alimentée par une autre, le délai est la somme des sauts le long des liaisons : `network.hop_seconds` (10 minutes) par saut, la moitié pour un saut qui touche un dépôt.
Le départ du convoi suit la règle de l'usine abîmée ci-dessus.

## Un bâtiment d'usine détruit reste détruit 30 minutes {#factory-buildings}

Chaque bâtiment d'une [usine](../PERSISTENT_CAMPAIGN.md#zone-kinds) a son propre compte à rebours.
Il avance avec l'horloge de la campagne et il est sauvegardé avec la zone.

- **Avant `factory.rebuild_seconds` (30 minutes)**, rien ne le reconstruit : ni un hélicoptère, ni des caisses, ni des troupes.
  Un hélicoptère qui se pose avant la fin du délai ravitaille la garnison, rien d'autre.
  Aucun hélicoptère n'est envoyé pour un bâtiment encore dans son délai.
- **Passé le délai**, l'usine devient une cible de l'hélicoptère de ravitaillement, **même si sa garnison est entière**.
  L'IA en envoie un, le joueur peut en acheter un, et la [tâche](pilot-guide.md#tasks) « ravitailler » est proposée : tous trois utilisent le même test.
- **Un seul bâtiment par livraison.**
  S'il en reste d'autres, chacun attend son propre compte, et demande un autre vol.
- **Une capture remet tous les comptes à zéro.**

```mermaid
flowchart LR
    A["Bâtiment\ndétruit"] --> B["30 minutes\n(compte propre au bâtiment)"]
    B --> C["Hélicoptère envoyé,\nmême si la garnison est entière"]
    C --> D["Un bâtiment\nreconstruit"]
    D -->|"d'autres bâtiments détruits"| B
```

Pour les joueurs : détruire un bâtiment d'usine prive l'ennemi de cette production pendant au moins une demi-heure, quoi qu'il fasse.
Intercepter l'hélicoptère qui vient le reconstruire retarde encore.

**Le camp adverse est prévenu de la reconstruction.**
À l'arrivée de l'hélicoptère, il lit une annonce « Renseignement » : « Al-Safira : un bâtiment d'usine est reconstruit (2 sur 3 debout). »
Il avait déjà lu le départ de l'hélicoptère.
Une garnison remise en état ne déclenche pas cette annonce.

Un **dépôt** suit une autre règle : ses bâtiments reviennent tous ensemble, après `network.depot_rebuild_seconds` (45 minutes), pour le camp qui tient la zone.
Aucune livraison ne relève un bâtiment de dépôt.

## Les unités reviennent là où elles sont mortes {#where-units-return}

Une unité remise en place apparaît à l'endroit où elle est **vraiment morte**, tel que l'événement de mort l'a enregistré.
Un véhicule qui s'était déplacé revient là où il est tombé, pas à la place que la sauvegarde lui donnait.

L'épave est effacée avant, avec `world.removeJunk`, dans une sphère de 15 m autour de ce point.
Les bâtiments détruits d'une usine et les épaves des joueurs restent.
Le journal (`dcs.log`) dit combien d'épaves ont été effacées.
Si rien n'a été effacé, l'unité apparaît à côté de son épave, à 12 m au moins du point d'origine.
Une unité vivante ne bouge pas.

## Les convois par vagues {#convoy-waves}

- **Un convoi porte 6 véhicules au plus** (`network.convoy_units`), les moins chers des morts du premier groupe touché.
- **Un convoi roule à 70 km/h** (`supply_speed`), plus vite qu'un convoi d'assaut (55 km/h).
- **Un groupe de défense antiaérienne part entier**, dans un seul convoi : un lanceur n'est jamais séparé de son radar.
- **Les fantassins voyagent en camion**, un camion pour quatre.
- **Un besoin plus grand fait plusieurs convois l'un après l'autre.**
  Une garnison est donc reconstruite par vagues, et non en une fois.
- **Un convoi touché en route** ravitaille la zone avec les véhicules qui lui restent.
  Un convoi détruit ne ravitaille rien.
- **Le convoi rouge est annoncé au camp bleu** comme une colonne ennemie, avec sa ligne sur la carte : c'est une cible.
- **Une zone qu'aucune usine ni aucun dépôt n'atteint** n'est plus réparée par le réseau : aucun convoi ne part pour elle.
  L'hélicoptère de ravitaillement de l'IA peut encore la remettre en état.
  Son vol se paie sur le [stock air](../PERSISTENT_CAMPAIGN.md#air-stock) du camp, que remplissent ses bases aériennes, tant que ce stock couvre son prix et la réserve.
  Les unités qu'il remet en place se paient sur le stock sol, qui, sans usine, ne monte plus que par la production de fond (60 points par heure par défaut).
  Détruire l'usine ne suffit donc pas à laisser la zone abîmée : il faut aussi abattre l'hélicoptère, prendre les bases qui le paient, ou vider le stock sol.

Fixer `network.convoy_units` à `0` garde l'ancienne livraison, pour les zones desservies par la route : un minuteur, puis les unités qui reviennent sur place.

## Les réglages {#settings}

Ils se placent dans le bloc `dynamic:` de `campaign.yaml`, tous facultatifs :

```yaml
dynamic:
  factory:
    rebuild_seconds: 1800     # un bâtiment d'usine détruit reste détruit au moins ce temps
  network:
    under_fire_seconds: 300   # calme exigé après la dernière perte
    damaged_factory_seconds: 300  # retard par bâtiment d'usine détruit
    staging_seconds: 120      # le convoi statique reste en vue ce temps
    threat_radius: 5000       # mètres : un convoi d'assaut ennemi plus près bloque le ravitaillement
    convoy_units: 6           # véhicules par convoi ; 0 = livraison par minuteur
    hop_seconds: 600          # un saut du réseau
    max_deliveries: 3         # livraisons d'un camp en route à la fois
    depot_rebuild_seconds: 2700
```

| Clé | Par défaut | Ce qu'elle règle |
|---|---|---|
| `factory.rebuild_seconds` | 1800 | durée minimale d'un bâtiment d'usine détruit |
| `network.under_fire_seconds` | 300 | calme exigé après la dernière perte, d'une unité ou d'un bâtiment |
| `network.damaged_factory_seconds` | 300 | retard ajouté, par bâtiment détruit, au départ des livraisons d'une usine |
| `network.staging_seconds` | 120 | durée du convoi statique d'une zone qui se ravitaille elle-même |
| `network.threat_radius` | 5000 | mètres : distance d'un convoi d'assaut ennemi qui bloque le ravitaillement |
| `network.convoy_units` | 6 | véhicules par convoi ; `0` garde la livraison par minuteur |
| `network.hop_seconds` | 600 | durée d'un saut du réseau ; la moitié si le saut touche un dépôt |
| `network.depot_rebuild_seconds` | 2700 | délai avant que les bâtiments d'un dépôt reviennent tous ensemble |

La liste complète est dans [Tous les réglages](../PERSISTENT_CAMPAIGN.md#settings).

## Un exemple {#example}

1. Les joueurs détruisent deux bâtiments sur trois d'une usine rouge.
   La zone est « sous le feu » pendant 5 minutes.
2. L'usine, abîmée, retarde de 10 minutes le départ de chaque convoi qu'elle envoie aux autres zones.
   Les zones qu'elle alimente sont réparées plus tard.
3. L'usine se ravitaille elle-même.
   Avec un seul bâtiment debout, des camions arrivent à côté de ses bâtiments 15 minutes après la dernière perte, annoncés au camp bleu.
   Les joueurs ont deux minutes pour les détruire ; sinon, la zone est ravitaillée à la 17e minute.
4. Les bâtiments détruits ne reviennent pas avant 30 minutes.
   Passé ce délai, un hélicoptère de ravitaillement est envoyé, même si la garnison est entière.
   Il reconstruit **un** bâtiment par vol.

## Mesuré, et à vérifier en jeu {#to-verify}

Les valeurs ci-dessus sont lues dans le code et couvertes par les tests hors de DCS.
Deux points ne sont pas encore mesurés en jeu :

- **Les camions du convoi statique** : ressortent-ils chauds, comme une vraie cible, dans un pod de désignation ?
  C'est une limite connue, non mesurée.
- **L'effacement des épaves au sol** par `world.removeJunk` : l'appel est fait et journalisé, mais on n'a pas vérifié qu'il efface une épave au sol sur le serveur.

La liste générale est dans [Ce qui reste à vérifier en jeu](../PERSISTENT_CAMPAIGN.md#to-verify).
