# La carte sur veaf.org (SITAC)

Le site VEAF montre sur une carte ce qui se passe sur un serveur DCS de la VEAF.
On l'appelle aussi la SITAC.
On la consulte avant de décoller, pendant un vol depuis un second écran, ou pour suivre la mission sans voler.

La carte existe sous deux formes :

| Carte | Quelle mission | Ce qu'elle montre |
|---|---|---|
| **Carte de campagne** | une campagne persistante | les zones, le front, les convois, l'économie, lus dans la sauvegarde ; et le temps réel, si vous l'allumez |
| **Carte temps réel d'un serveur** | toute mission construite avec VMCT, campagne ou pas | ce qui vole, roule et navigue en ce moment ([voir plus bas](#server-map)) |

Les outils, les réglages et la barre du haut sont les mêmes.
Quand une fonction n'existe que sur l'une des deux, cette page le dit.

Cette page décrit la carte du point de vue du pilote.
Les contrôleurs et les game masters ont leur propre mode d'emploi : [La carte pour les contrôleurs et les game masters](../../pilot/map-controller.md).
La mise en place côté serveur est dans [La carte sur le site](../PERSISTENT_CAMPAIGN.md#site-map).

Les captures d'écran montrent une mission de démonstration : les pilotes, les unités et les fréquences sont inventés.

## Ouvrir la carte {#open}

**La carte d'une campagne :**

1. Allez sur <https://www.veaf.org/campaign>.
   La page **Campagnes dynamiques** liste les campagnes en cours, avec leur serveur, leur théâtre et l'heure de la dernière sauvegarde.
2. Cliquez sur une campagne.

Sur la page des serveurs du site, l'icône de carte à côté d'un serveur qui fait tourner une campagne mène aussi à la carte de cette campagne.

**La carte temps réel d'un serveur :**

1. Connectez-vous au site.
2. Ouvrez la page des serveurs : <https://www.veaf.org/servers>.
3. Cliquez sur la parabole à côté du nom du serveur (au survol : « Carte temps réel »).
   Elle n'apparaît que si le serveur est lancé ou en pause.

![La page des serveurs : la parabole à côté de Public 1 et Public 2 ouvre la carte temps réel, l'icône de carte à côté de Campagne publique ouvre la carte de la campagne](../../assets/img/mission-maker/site-map-servers.jpg)

Pas besoin de compte pour ouvrir une carte : un visiteur a la vue publique.
Un compte connecté voit souvent davantage : cela dépend du serveur et de vos rôles (voir [Ce que chaque profil voit](#profiles)).

## La carte temps réel d'un serveur {#server-map}

Une Open Training, une opération, une mission d'entraînement : toute mission construite avec VMCT a cette carte.
Elle montre le direct, et rien d'autre : pas de zones, pas de front, pas de convois, pas d'économie.

**Ce que vous y voyez**, si vous êtes [pilote sur ce serveur](#who) :

- tous les pilotes humains en vol, des deux camps ;
- les avions IA, les unités au sol et les navires de votre camp ;
- les unités ennemies que votre camp détecte, par ses radars, ses pilotes ou ses JTAC (voir [Les cibles au sol détectées](#ground-contacts)) ;
- toutes les cibles d'une [zone de combat d'entraînement](../scripts/veafCombatZone.md#training-mode) active, même sans radar pour les détecter ;
- les aérodromes que tient votre camp (voir [Les aérodromes](#airfields)) ;
- les armes que votre camp a tirées et qui volent encore (voir [Les armes en vol](../../pilot/map-controller.md#weapons)) ;
- le bullseye de votre camp ;
- la météo de la mission, dans le panneau **Météo**, et celle de chaque aérodrome, dans sa fiche (voir [Les panneaux](#panels)) ;
- les zones de contrôle et les notes tactiques des contrôleurs de votre camp.

Votre camp est celui de votre slot (voir [Le camp de la carte](#map-side)).

Un visiteur n'y voit ni avion ni unité.

**Ce qui change par rapport à une carte de campagne :**

- Le temps réel s'allume tout seul, sauf pour un visiteur, qui n'y a pas droit.
- La carte s'ouvre sur le profil de votre rôle, et non sur le profil Public.
- La carte suit le camp de votre slot (voir [Le camp de la carte](#map-side)).
- La colonne de droite n'a que les panneaux **Pilotes**, **Notes** et **Météo** (tous deux sauf pour un visiteur), **Repères**, et **Radar** quand le radar est allumé.

Le carburant et l'armement d'un pilote ennemi ne s'affichent jamais, sauf pour un game master.

### Le camp de la carte {#map-side}

Sur la carte d'un serveur, un pilote voit la carte du camp pour lequel il vole.
La barre du haut dit lequel : « Camp : Bleu » ou « Camp : Rouge ».

| Votre situation sur ce serveur | Votre carte |
|---|---|
| Vous êtes dans un slot rouge | rouge |
| Vous êtes dans un slot bleu | bleue |
| Vous êtes spectateur, ou vous n'avez pas encore de slot | bleue |
| Vous n'êtes pas connecté au serveur | bleue |
| Votre compte DCS n'est pas lié à votre compte du site | bleue |

Vous changez de slot : la carte change de camp en quelques secondes, sans recharger la page, et un message le dit.
Les unités, les notes et les fiches ouvertes de l'ancien camp disparaissent.

Un pilote ne choisit pas son camp sur la carte.
Un contrôleur et un game master, eux, [le choisissent](../../pilot/map-controller.md#side).

Si une campagne tourne sur le serveur, la carte est celle du camp de ses joueurs, quel que soit votre slot.

**Pour lier votre compte DCS :**

1. Tapez `/linkme` sur le Discord VEAF, et suivez la réponse du bot.
2. Connectez-vous au site avec Discord.
3. Attendez : le site fait le lien tout seul, en une heure environ.

### Les notes tactiques {#map-notes}

Un contrôleur peut poser une note sur la carte : un objectif à attaquer, une position à défendre, un simple texte.
La couche **Notes tactiques** les montre, et le panneau **Notes** en donne la liste.
Un clic sur une note de la liste centre la carte dessus.
Les pilotes lisent les notes ; [les contrôleurs et les game masters les écrivent](../../pilot/map-controller.md#notes).

Si la carte reste vide et qu'un bandeau dit « Temps réel : cette mission n'envoie rien. », les scripts VEAF de la mission sont trop anciens.

## Deux tailles, une seule carte {#sizes}

La carte s'ouvre à la largeur de la page du site, sous le menu.
Le dernier bouton de la barre du haut (deux flèches) l'agrandit : la carte prend alors toute la fenêtre sous le menu du site.
Le même bouton la remet à la largeur de la page.
Le bouton Précédent du navigateur fait aussi le chemin inverse.

![La carte d'une campagne à la largeur de la page, sous le menu du site](../../assets/img/mission-maker/site-map-page.jpg)

![La même carte agrandie à toute la fenêtre](../../assets/img/mission-maker/site-map-fullscreen.jpg)

Les deux tailles ont exactement les mêmes outils et les mêmes panneaux.
Passer de l'une à l'autre garde les données, l'outil en cours et le panneau ouvert.

## La barre du haut {#top-bar}

![La barre du haut de la carte d'une campagne](../../assets/img/mission-maker/site-map-top-bar.png)

De gauche à droite :

- la flèche de retour vers la liste des campagnes ;
- le nom de la campagne, son théâtre et son serveur ;
- l'œil : votre niveau de vue. Passez la souris dessus pour lire ce qu'il vous montre ;
- sur une campagne, les crédits et les deux stocks de votre camp, sol et air (et ceux de l'ennemi en vue game master) ;
- les outils de la carte : règle, repère, réglages, et la radio si vous y avez droit ;
- le bouton **Temps réel** (une antenne), pour les pilotes, les contrôleurs et les game masters (voir [Le temps réel](#realtime)) ;
- le bouton **Radar** (une parabole), tant que le temps réel est allumé (voir [Le radar](#radar)) ;
- le bouton **Enregistrement** : son point rouge signale à tous qu'un enregistrement de la SITAC tourne, et son panneau sert aux rôles d'enregistrement (voir [L'enregistrement de la SITAC](../../pilot/sitac-recording.md#panel)) ;
- sur une campagne, l'historique des sauvegardes, pour le game master et les administrateurs ;
- la fraîcheur des données ;
- la langue ;
- le camp, bleu ou rouge, sur la carte d'un serveur : un pilote le lit, un contrôleur et un game master le choisissent ;
- le profil, si votre compte en propose plusieurs ;
- le bouton d'agrandissement.

La plupart des boutons n'ont qu'une icône : passez la souris dessus pour lire leur nom.

## La fraîcheur des données {#freshness}

Cette partie concerne la carte d'une campagne.
Sur la carte temps réel d'un serveur, il n'y a pas de sauvegarde à dater : ce sont les bandeaux du [temps réel](#realtime) qui comptent.

La carte montre l'état de la **dernière sauvegarde** de la campagne.
La mission sauvegarde environ une fois par minute.
La page relit cette sauvegarde toutes les 30 secondes.

Le témoin de fraîcheur, dans la barre du haut, donne l'âge des données (« il y a 40 s ») :

| Pastille | Âge des données |
|---|---|
| verte | moins de 2 minutes |
| orange | de 2 à 5 minutes |
| rouge | plus de 5 minutes |

![Le témoin de fraîcheur : vert, orange et rouge](../../assets/img/mission-maker/site-map-freshness.png)

Le petit cercle à côté se vide jusqu'à la prochaine relecture.
Un clic sur le témoin relit tout de suite.

Un bandeau orange s'affiche au-dessus de la carte dans trois cas :

- **le serveur est arrêté** : la carte montre la dernière sauvegarde, avec sa date ;
- **le serveur est en pause** : il n'y a personne en ligne, le temps de la mission est figé. La carte reprend dès qu'un joueur se connecte ;
- **les données sont figées** : la dernière sauvegarde est trop ancienne, le bandeau dit depuis combien de temps.

Si une relecture échoue, la carte reste affichée avec les données précédentes, et un bandeau dit pourquoi.

## Ce que montre la carte {#layers}

Le bouton des couches, en haut à droite de la carte, choisit le fond de carte et coche les couches.

- **Fonds de carte** : Satellite, Plan, Relief, et Olympus quand le théâtre en a un.
  Sur Olympus et Relief, la carte charge d'avance les images autour de ce que vous regardez.
- **Couches** : la liste ne propose que les couches qui ont quelque chose à montrer.
  Elle change donc selon la carte, la mission et votre profil.

Les couches possibles :

| Couches | Où les lire |
|---|---|
| Territoire, Ligne de front, Liaisons, Zones | [Les zones](#zones) |
| Convois, Ravitaillement | [Les convois](#convoys), et le panneau Ravitaillement |
| Unités, Avions ennemis, Menaces | [Les unités](#units), [Les menaces](#threats) |
| Pertes | [Les pertes](#losses) |
| Armes en vol | en temps réel : celles de votre camp, ou toutes pour le game master (voir [Les armes en vol et les impacts](../../pilot/map-controller.md#weapons)) |
| Impacts | sur une campagne, pour le game master (voir [Les armes en vol et les impacts](../../pilot/map-controller.md#weapons)) |
| Soutien, Joueurs, Pilotes éjectés, Missions, Bullseye | [Le soutien, les joueurs, les éjectés](#support-players) |
| Zones de contrôle, Notes tactiques | tracées par les contrôleurs (voir [Les zones de contrôle](../../pilot/map-controller.md#control-zones) et [Les notes tactiques](../../pilot/map-controller.md#notes)) |
| Aérodromes | [Les aérodromes](#airfields) |
| Espaces aériens | [Les espaces aériens](#airspaces) |

Le navigateur retient le fond de carte et les couches cochées ou décochées, d'une visite à l'autre.
Le profil **Contrôleur** a ses propres couches, retenues à part.

Le zoom règle ce que disent les marqueurs.
De loin, on ne voit que les icônes.
Plus près, les noms apparaissent.
Tout près, un avion de joueur affiche aussi son type.

### L'opacité d'une couche {#opacity}

![La liste des fonds de carte et des couches, avec un curseur d'opacité par couche](../../assets/img/mission-maker/site-map-layers.jpg)

Chaque couche a un curseur au bout de sa ligne, de 10 à 200 %.
Baissez-le pour qu'une couche gêne moins la lecture.
Montez-le au-dessus de 100 % pour la rendre plus dense.
Le navigateur retient ce réglage.
Les fonds de carte n'ont pas de curseur.

### Les cibles au sol détectées {#ground-contacts}

La règle est la même sur une campagne et sur la carte d'un serveur.
Votre camp détecte une cible au sol ennemie de quatre façons :

| Moyen | Condition |
|---|---|
| Passage bas | un joueur à moins de 1 500 m du sol, dans le cercle de la zone, ou à moins de 3 km d'un véhicule d'un convoi ou d'un autre groupe |
| Nacelle de désignation | un avion ou un hélicoptère de joueur qui en porte une, à une distance de deux fois sa hauteur au-dessus du sol au plus, 15 km au maximum, pendant 60 secondes |
| JTAC | un JTAC de CTLD (drone, véhicule ou soldat) à moins de 10 km |
| Radar | un radar de l'IA qui voit l'unité (AWACS, EWR, SAM, navire, avion) |

Pour une zone, la distance de la nacelle et du JTAC se compte jusqu'à son centre.
Les trois premiers moyens détectent toute la zone, ou tout le groupe, d'un coup : une zone pour une heure, un convoi ou un autre groupe pour 10 minutes après la dernière observation.
Un radar ne montre que l'unité qu'il voit, tant qu'il la voit.

**Une cible que personne ne voit plus reste à sa dernière position connue** jusqu'à la fin de ce temps, même si elle a roulé depuis.
Si votre camp la voit de nouveau, elle reprend sa place réelle et tout son temps.
Détruite, elle quitte la carte.
Le maître de jeu voit toujours les unités à leur position réelle.

**À savoir :**

- Le relief ne compte pas : une cible derrière une crête peut être détectée.
- La mission ne sait pas si un avion porte vraiment une nacelle, ni où elle regarde. Elle suppose qu'elle est là sur les types qui peuvent en porter une, et sur ceux qui ont un viseur intégré : A-10C, AH-64D, AV-8B, F-14A (tardif) et F-14B, F-15E, F-16C, F-4E, F/A-18C, JF-17, Ka-50, Mi-24P, OH-58D, SA342L et M, Su-25T.
- Sur la carte d'un serveur, la mission ne cherche les cibles que tant que quelqu'un regarde la carte, ou que la SITAC enregistre. Un passage fait avant ne compte pas.
- Sur la carte d'un serveur, une zone est une [zone de combat](../scripts/veafCombatZone.md) active.

### Les zones {#zones}

Une zone est un cercle dans la couleur de son camp, avec l'icône de sa sorte : aérodrome, avant-poste, usine ou dépôt.
Son nom commence par son numéro de waypoint, celui du plan de vol des pilotes : « WP2 - Minakh ».
Une zone sans waypoint garde son nom seul.

Un clic sur son icône ouvre une bulle : sa sorte, son camp, son numéro de waypoint, sa garnison (unités vivantes sur le total), ses bâtiments debout, et une capture en cours avec son chrono.
En vue pilote, la bulle d'une zone ennemie reconnue dit aussi ce que votre camp en sait, et pour combien de minutes encore.
« Renseigné » : la garnison est connue, sa composition s'affiche ligne par ligne, mais ses unités ne sont pas sur la carte (renseignement acheté, équipe espion).
« Détecté » : chaque unité est sur la carte, à sa position (survol bas, drone, JTAC, nacelle de désignation ; voir [Les cibles au sol détectées](#ground-contacts)).
Une unité ennemie qu'un radar de votre camp voit (AWACS, EWR, SAM, navire, avion de l'IA) est aussi détectée, indépendamment du niveau de sa zone.
La bulle d'une zone de votre camp donne toujours sa composition.
Pour un aérodrome, la bulle donne aussi la météo du terrain, telle que l'ATIS la donne en jeu :

- le vent, d'où il vient, en degrés **magnétiques** comme l'ATIS (« Vent 085°M / 15 kt (8 m/s) »), ou « Vent calme » ;
- le QNH et le QFE, en hPa et en inHg ;
- la température, celle de l'ATIS, ramenée au niveau de la mer ;
- la piste en service que l'ATIS recommande (« Piste en service : 27 ») ;
- les nuages, avec leur base en pieds **au-dessus du terrain** comme l'ATIS (« Nuages : BKN 3000 ft AGL »), ou « CAVOK ».

Une FARP ou une ville n'a pas de météo.
La mission recalcule ces valeurs à chaque sauvegarde, environ une fois par minute.
La bulle ouverte reste ouverte quand la carte se met à jour : son contenu change, elle ne se ferme pas et la carte ne bouge pas.
Elle ne se ferme que si vous la fermez, si la zone disparaît ou si vous décochez la couche des zones.

Une capture en cours trace un second cercle en pointillés, dans la couleur du camp qui prend la zone.

### Les zones endormies {#sleeping-zones}

Une zone loin des joueurs **dort** : sa garnison n'est pas dans le monde, mais elle existe toujours.
Elle se réveille quand un ennemi approche (voir [Les zones en sommeil](../PERSISTENT_CAMPAIGN.md#dormancy)).

Sur la carte, une zone endormie a :

- un cercle plus pâle, à bordure en pointillés ;
- une petite lune sur son icône.

Dès qu'une zone dort, le bouton des couches a une ligne de plus, avec la lune : elle rappelle ce que veulent dire les pointillés.
Au survol, l'icône d'une zone endormie affiche « Zone endormie ».
En vue game master, le survol d'une zone éveillée dit aussi pourquoi elle est éveillée : zone de front ou cible d'une sortie, joueur ennemi qui approche, appareil ou véhicule ennemi qui approche.

### Les convois {#convoys}

Un convoi est une ligne de sa zone de départ à sa zone d'arrivée, avec une icône de camion.
Le survol du camion donne son camp, son trajet et son nombre de véhicules.

Quand votre vue contient les véhicules du convoi (pilote, game master), le camion est placé à la hauteur du véhicule de tête : c'est sa vraie progression sur le trajet.
Sinon (vue publique, convoi ennemi non détecté), le camion est posé aux deux tiers de la ligne, à titre indicatif.
Un convoi ennemi annoncé est « renseigné » : son infobulle le dit, mais ses véhicules ne sont pas sur la carte.
Un joueur qui passe à moins de 3 km d'un de ses véhicules, sous 1 500 m du sol, le détecte : tous ses véhicules sont sur la carte pendant 10 minutes après le dernier passage, à leur [dernière position connue](#ground-contacts).
Si deux convois du même camp vont vers la même zone et qu'on ne peut pas les distinguer, le survol le signale : « position estimée ».

### Les unités {#units}

En vue pilote et game master, les unités au sol ont une icône par famille, dans la couleur de leur camp :

| Icône | Famille |
|---|---|
| lanceur de missile sur son véhicule | SAM |
| canon double sur son affût | AAA |
| char | blindé lourd |
| pick-up | véhicule léger |
| fantassin | infanterie |
| cible | autre |

![Les icônes des unités ennemies détectées autour d'un aérodrome : SAM, AAA, char, véhicule léger, infanterie et autre](../../assets/img/mission-maker/site-map-unit-icons.jpg)

Le survol donne la famille et le type, et le groupe pour les unités de votre camp.
Le groupe d'une unité ennemie n'est jamais écrit sur la carte : son nom en dirait trop.
Seul le game master le lit, dans le panneau qu'un clic ouvre, avec le profil « Maître de jeu ».
Il en va de même pour un avion ennemi, sur la carte comme sur le radar.
Une défense aérienne est nommée comme à la radio : son nom OTAN (« SA-11 Gadfly »), ou le nom usuel de son système (« Hawk »).
Suivent, en plus petit, son rôle, le nom OTAN de son radar et son type DCS : « lanceur · Fire Dome · SA-11 Buk LN 9A310M1 ».
De même pour une perte, pour la composition d'une zone renseignée, et pour le tireur ou la cible d'une arme ([d'où viennent ces noms](../../developer/nato-names.md)).
Un clic ouvre le panneau de coordonnées : camp, famille, zone la plus proche, et « Non détecté » pour une unité ennemie que votre camp n'a pas repérée (vue game master).
Une campagne qui tourne sur une mission plus ancienne peut encore montrer une icône générique (camion, bouclier) pour certaines unités.

### Les menaces {#threats}

La couche **Menaces** trace un cercle autour des sites de défense aérienne.
Pour un missile, c'est sa portée maximale à haute altitude, telle que DCS la donne.
Pour un canon, c'est une estimation : 3 km pour tous.
Le cercle a la couleur du camp du site.
Un site ennemi n'a de cercle que si votre vue montre le site : pour un pilote, il faut que votre camp l'ait détecté.

!!! warning "Pas de cercle ne veut pas dire pas de menace"
    La carte ne trace que les sites que votre camp connaît.
    Même un site connu peut ne pas avoir de cercle, tant que la mission n'a pas lu la portée de ses missiles.
    Un navire n'en a jamais.

### Les pertes {#losses}

En vue pilote et game master, la couche **Pertes** montre les unités détruites : l'icône de leur famille, en gris et à demi transparente, à l'endroit de la carcasse.
Les unités vivantes restent dessinées par-dessus.
Le pilote voit les pertes de son camp et les pertes ennemies que son camp connaît : celles d'une zone **détectée** en ce moment, et celles qu'un joueur de son camp a détruites.
Une carcasse ennemie se montre donc là où l'unité vivante se serait montrée : une zone seulement renseignée n'en montre aucune.
Un véhicule de convoi ennemi détecté au moment de sa mort, par un survol ou par un radar, laisse une carcasse visible jusqu'à la fin de la mission, même quand une IA l'a détruit.
Le game master les voit toutes ; le visiteur n'en voit aucune.

Le survol donne le type de l'unité et la mention « Détruit ».
Un clic ouvre le panneau de coordonnées, avec le type, depuis quand l'unité est détruite (« il y a 12 min ») et qui l'a détruite (un nom de joueur, ou « IA ») quand la mission le sait.

Une unité de garnison détruite reste grise d'une soirée à l'autre, jusqu'à ce qu'une livraison la remette en état : elle reprend alors sa couleur.
Un véhicule de convoi ou un avion détruit ne reste que jusqu'à la fin de la mission en cours.

Le curseur **Pertes et impacts depuis**, en bas à droite de la carte, ne garde que les pertes et les impacts récents : aucune, 15 min, 30 min, 1 h, 2 h, 6 h, 24 h, ou toujours.
« Toujours » est le réglage par défaut : il montre tout ce que la sauvegarde garde encore, donc pas plus loin que les règles ci-dessus.
Une perte ou un impact dont l'heure n'est pas connue n'apparaît qu'à « toujours ».
Ce qui devient trop vieux disparaît tout seul, sans attendre la sauvegarde suivante.
Le curseur s'affiche dès que votre vue contient une perte ou un impact, même si leur couche est décochée.
Le navigateur retient la position du curseur, comme le fond de carte et les couches masquées.
La carte d'une copie, dans l'historique des sauvegardes, n'a pas de curseur : elle montre toutes les pertes et tous les impacts de la copie, datés depuis l'heure de la copie.

### Le soutien, les joueurs, les éjectés {#support-players}

- **Ravitailleurs et AWACS** : leur icône, leur hippodrome, leur fréquence, leur TACAN et leur altitude au survol.
  L'hippodrome est celui qu'ils volent maintenant : il suit les déplacements du module SUPPORT et des marqueurs `_move tanker` des joueurs. Une fois déplacé, leur route de l'éditeur n'est plus tracée ; elle revient quand l'avion respawn.
- **Joueurs en vol** : un avion dans la couleur de leur camp, avec leur nom, leur appareil et leur altitude. Le pilote qui parle à la radio s'entoure d'un halo avec un micro, dans la couleur de la radio qui l'entend (vert pour la radio 1), rouge sur la garde (voir [La radio depuis la carte](#radio)).
- **Pilotes éjectés** : un parachute à leur position, avec leur nom et leur altitude.
- **Missions** : l'icône de la sorte de mission et sa récompense, à côté de la zone visée.
- **Bullseye** : le bullseye de chaque camp ; sur la carte d'un serveur, celui de votre camp, et les deux pour le game master.

### Les aérodromes {#airfields}

La couche **Aérodromes** dessine les terrains du théâtre, avec leurs pistes.
Tout le monde peut la cocher, visiteur compris.
Elle est décochée au départ sur une campagne, et cochée au départ sur la carte d'un serveur.

Ce que vous voyez dépend du zoom :

- de loin, sur la carte d'un serveur seulement, une icône par terrain, avec son nom à partir du zoom 8 ;
- plus près (zoom 10), les pistes avec leurs numéros, et l'axe de chaque ILS en cyan, long de 10 NM avec un trait tous les 2 NM ;
- tout près (zoom 13), les places de parking, en points jaunes.

![Un aérodrome de près sur la carte d'un serveur : la piste et ses numéros, l'axe de l'ILS en cyan, la légende en bas à gauche](../../assets/img/mission-maker/site-map-airfields.jpg)

Un clic sur une piste ou sur le nom du terrain ouvre sa fiche : altitude, longueur et largeur des pistes, fréquences, TACAN, ILS.
Les axes d'ILS de la fiche sont en degrés **vrais**.
Quand le terrain est une zone de la campagne, ces lignes sont dans la bulle de la zone.
Sur la carte d'un serveur, la fiche donne aussi la météo du terrain, avec les mêmes lignes que la bulle d'une zone de campagne (voir [Les zones](#zones)) : vent, QNH et QFE, température, piste en service, nuages.

**Quels terrains ?**
Le profil **Maître de jeu** les montre tous.
Les autres profils ne montrent que ceux du camp de la carte.

**Sur la carte d'un serveur**, la couleur dit en plus quel camp tient le terrain : bleu ou rouge.
Le gris veut dire « Neutre, ou camp pas encore connu ».
Une légende le rappelle en bas à gauche.

- Tant que la mission n'a pas dit qui tient quoi, tous les terrains sont gris, et tout le monde les voit.
  C'est toujours le cas d'un visiteur, qui n'a pas le temps réel.
- Pour ne pas encombrer la carte, un terrain gris sans piste dessinée n'apparaît qu'à partir du zoom 10.
  Sur un théâtre dont les pistes ne sont pas dessinées (Kola, Irak, Nevada, Mariannes 1944), tous les terrains apparaissent de loin.

### Les espaces aériens {#airspaces}

La couche **Espaces aériens** est décochée au départ ; tout le monde peut la cocher, visiteur compris.
Elle dessine les espaces aériens réels du théâtre : CTR, TMA, CTA, ATZ (et leurs versions militaires MCTR et MATZ, dessinées de même), zones réglementées (R), dangereuses (D) et interdites (P), TRA et TSA.

| Zone | Dessin |
|---|---|
| CTR | vert, trait plein |
| ATZ | vert, trait en pointillés |
| TMA, CTA | vert, longs tirets, sans fond |
| P (interdite) | orange, trait épais, hachures croisées |
| R (réglementée) | orange, trait plein, hachures simples |
| D (dangereuse) | orange, tirets, fond léger |
| TRA, TSA et les autres | blanc, tirets, sans fond |

- Le bleu et le rouge restent réservés aux deux camps : aucun espace aérien ne les prend.
- Une légende s'affiche en bas à gauche tant que la couche est cochée ; un clic sur son titre la replie.
- Le profil **Maître de jeu** montre tous les espaces aériens.
  Les autres ne montrent que ceux des terrains de votre camp, et toutes les zones R, D et P.
  Sur la carte d'un serveur, un visiteur les voit tous.
- Un clic dans une zone donne toutes les zones superposées en ce point : nom, type, classe, plancher et plafond, fréquences, source.

Les zones viennent d'[openAIP](https://www.openaip.net) (licence CC BY-NC 4.0), sauf en Syrie, au Liban, en Jordanie, en Irak et en Égypte, qu'openAIP ne couvre pas.
Pour la Syrie et le Liban, les CTR d'Alep et de Lattaquié, la CTA de Damas et les zones de Beyrouth sont recopiées de l'AIP syrien (GACA, 2026) et de l'AIP libanais (2021) ; la Jordanie, l'Irak et l'Égypte n'ont pas de zone.
Les terrains militaires syriens n'ont pas de zone : aucune source publiée n'en donne.
La source s'affiche en bas à droite de la carte tant que la couche est cochée.

Ces zones sont celles d'aujourd'hui, pas celles de l'époque de la mission.
La couche ne montre ni les procédures d'approche, ni les points d'entrée VFR, ni les horaires d'activation des zones réglementées.
Les théâtres d'époque (Allemagne de la guerre froide, Normandie, La Manche, Mariannes 1944) n'ont pas cette couche.

## Les coordonnées {#coordinates}

**Sous la souris.**
En bas au milieu de la carte, une barre donne en permanence les coordonnées du point sous la souris.

**D'un objet.**
Un clic sur une zone, une unité, un avion de joueur ou un appareil de soutien ouvre un panneau en bas à gauche.
Il donne :

- ses coordonnées, dans le format choisi dans les réglages ;
- son MGRS, quand la sauvegarde le contient (zones et unités) : c'est la chaîne que DCS a écrite, sans conversion ;
- son altitude pour un avion, ou l'élévation du terrain pour le reste, en pieds et en mètres (la [fiche radar](../../pilot/map-controller.md#flight-level), elle, donne un niveau de vol) ;
- le bouton **Radio**, dans certains cas (voir [La radio sur le site](../../pilot/web-radio.md#map-radio)).

Un clic sur une ligne copie sa valeur dans le presse-papiers.

**D'un point quelconque.**
Pour un pilote, un contrôleur ou un game master, un clic sur un endroit vide de la carte ouvre « Point de la carte ».
Le site demande alors à DCS les coordonnées exactes du point, son MGRS et l'élévation du terrain.
Si le serveur ne répond pas, la carte affiche les coordonnées calculées par le site, et le dit.
Le clic d'un visiteur n'ouvre rien.

**Le format.**
Trois formats au choix, dans les réglages :

| Format | Exemple |
|---|---|
| Degrés, minutes, secondes (par défaut) | `N 36°11'23"` |
| Degrés, minutes décimales | `N 36°11.3880` |
| Degrés décimaux | `N 36.189800°` |

## Les outils {#tools}

Un seul outil est actif à la fois.
La touche Échap le quitte.

### La règle {#ruler}

La règle mesure une route, branche par branche.

1. Cliquez sur l'icône de règle.
2. Cliquez sur la carte pour poser chaque point.
3. Appuyez sur Échap pour arrêter de poser des points : la mesure reste affichée.

![La règle : trois branches sur la carte, et leur distance, leur cap et leur temps de vol dans le panneau](../../assets/img/mission-maker/site-map-ruler.jpg)

Pour chaque branche, la règle donne :

- la distance, en nautiques et en kilomètres (l'unité des réglages vient en premier) ;
- le cap vrai, en degrés, avec le point cardinal ;
- le temps de vol, à la vitesse de croisière des réglages.

La ligne **Total** additionne les branches.
Les caps sont **vrais**, pas magnétiques : appliquez la déclinaison du théâtre avant de les reporter dans le cockpit.
Les boutons **Annuler le dernier point** et **Effacer** corrigent la mesure ; la croix ferme la règle et efface la mesure.

### Les repères {#markpoints}

Un repère est un point à vous, posé sur la carte.

1. Cliquez sur l'icône d'épingle.
2. Cliquez sur la carte : le repère est posé, et le panneau **Repères** s'ouvre.

![Un repère posé sur la carte, et le panneau Repères avec ses coordonnées](../../assets/img/mission-maker/site-map-markpoint.jpg)

Dans le panneau, chaque repère a son nom (modifiable), ses coordonnées, un bouton pour centrer la carte dessus et un bouton pour le supprimer.
**Tout supprimer** efface tous les repères de la campagne, ou du serveur.

Vos repères restent dans **ce navigateur**, pour cette campagne ou ce serveur.
Personne d'autre ne les voit, et ils ne passent pas d'un ordinateur à l'autre.

### Les réglages {#settings}

La roue dentée ouvre les réglages :

- **Coordonnées** : le format des coordonnées (voir plus haut) ;
- **Vitesse de croisière de la règle** : en nœuds, 250 par défaut ;
- **Distances** : l'unité qui vient en premier, nautiques (par défaut) ou kilomètres. Elle choisit aussi l'unité de vitesse du vent qui vient en premier : les nœuds avec les nautiques, les m/s avec les kilomètres. Sur le radar, l'altitude d'un avion est un niveau de vol avec les nautiques, en mètres avec les kilomètres.

Quand le temps réel est allumé, une section **Radar** s'y ajoute (voir [Régler le radar](../../pilot/map-controller.md#radar-settings)).

Le navigateur retient ces réglages, pour toutes les cartes.

## Les panneaux {#panels}

Une colonne de boutons, à droite de la carte, ouvre les panneaux.
Un seul panneau est ouvert à la fois ; un second clic sur son bouton le ferme.
Dans chaque panneau, un clic sur une ligne centre la carte sur l'objet.

![Le panneau Objectifs ouvert : les zones de votre camp et leur garnison en pourcentage](../../assets/img/mission-maker/site-map-objectives.jpg)

| Bouton | Panneau | Ce qu'il contient |
|---|---|---|
| Objectifs | Objectifs | les zones de chaque camp, avec leur garnison en pourcentage et une capture en cours ; chaque colonne se trie |
| Missions | Missions | les missions proposées : sorte, zone visée, récompense en crédits ; pour une tâche du game master, son ordre, et le temps qui reste à une défense ; avec le profil **Maître de jeu**, les boutons **Supprimer** et **Terminer et payer** sur ses tâches |
| Campagne | Campagne : boutique et ordres | le menu de campagne des joueurs : crédits, boutique, améliorations, ordres d'assaut (pilote et au-dessus, voir plus bas) |
| Pilotes | Pilotes et classement | les joueurs en vol, le tableau d'honneur, puis le classement de la campagne |
| Éjectés | Pilotes éjectés | les pilotes qui attendent un sauvetage, leur position, et les crédits que l'éjection leur a coûtés |
| Ravito | Ravitaillement | les routes, les usines et les livraisons de votre camp (pilote et game master seulement) |
| Repères | Repères | vos repères (voir plus haut) |
| Météo | Météo | la météo de la mission, telle que son ATIS la donne au niveau de la mer (voir plus bas) |
| Tableaux | Tableaux de la campagne | les zones, les joueurs en vol et les missions, sous forme de tableaux triables |
| Notes | Notes tactiques | les notes des contrôleurs, sur la carte d'un serveur seulement (voir [La carte temps réel d'un serveur](#server-map)) |
| Radar | Radar | la liste des contacts, les filtres et les lignes BRAA, tant que le radar est allumé (voir [Le radar](#radar)) |

Sur la carte d'un serveur, il ne reste que Pilotes, Notes, Repères, Météo et Radar.

**Le panneau Météo** est ouvert à tous les profils sur la carte d'une campagne.
Il donne ce que l'ATIS de la mission dirait en un point au niveau de la mer :

- le vent au sol, d'où il vient, en degrés **magnétiques** (« 270°M / 12 kt (6 m/s) »), ou « Calme » ;
- le QNH, en hPa et en inHg ;
- la température au niveau de la mer ;
- les nuages, avec leur base en pieds **au-dessus du niveau de la mer** (« FEW 3000 ft MSL »), ou « CAVOK » ;
- la visibilité (« 10 km ou plus » au-delà).

Les nuages du panneau sont donc en MSL, ceux de la bulle d'un aérodrome en AGL : chaque ligne dit sa référence.
Pour la météo d'un terrain, ouvrez la bulle de sa zone, ou sa fiche sur la carte d'un serveur.
Tant que la mission n'a pas écrit sa météo, le panneau dit « La mission ne donne pas encore sa météo. ».

Sur la carte d'un serveur, la météo vient de la mission en cours, avec les mêmes valeurs que `/atis` en jeu :

- Il faut une mission construite avec une version récente de VMCT.
  Une mission plus ancienne ne donne pas de météo : le panneau le dit, et la fiche d'un aérodrome n'a pas de lignes de météo.
  Reconstruisez la mission.
- La mission lit sa météo une seule fois, quand quelqu'un ouvre la carte pour la première fois.
  Elle ne la relit plus : la météo statique de DCS ne change pas.
- La météo dynamique de DCS n'est donc pas suivie : la carte garde les valeurs de cette première lecture.
  En jeu, demandez l'ATIS.
- Elle arrive avec le temps réel : tous ceux qui l'ont la voient, pour tous les aérodromes affichés, quel que soit leur camp.
  Un visiteur, qui n'a pas le temps réel, ne la voit pas.

**Le classement** range les pilotes par points ; à égalité de points, ils partagent le même rang.
Les colonnes donnent leurs victoires par catégorie (avions, hélicos, SAM, sol, infanterie, navires, bâtiments, livraisons) et leurs morts.
Un clic sur un pilote ouvre sa fiche ; s'il est en vol, la carte se centre sur son avion.

**Le tableau d'honneur** nomme le meilleur pilote de chaque catégorie : meilleur pilote (points), as, chasseur de voilures tournantes, Wild Weasel, tueur de chars, appui rapproché, démolisseur, logisticien, et le survivant (le moins de morts parmi ceux qui ont marqué).

## Agir dans la mission depuis la carte {#actions}

Un pilote, un contrôleur ou un game master agit dans la mission en cours depuis la carte ([qui est pilote](#who)).
C'est vrai sur une campagne comme sur la carte d'un serveur.
Un visiteur ne voit rien de tout ça : la barre du haut lui dit comment entrer : « Rejoignez la VEAF » sur un serveur privé, « Inscrivez-vous sur le site » sur un serveur public.

**Un clic droit sur la carte** (un appui long sur un écran tactile) ouvre « Commandes en ce point » :

| Rôle | Commandes en ce point |
|---|---|
| Pilote, contrôleur | fumigènes (rouge, vert, bleu, blanc, orange) ; fusées de signalisation (rouge, verte, blanche, jaune) |
| Contrôleur, game master | en plus, sur la carte d'un serveur, avec le profil **Contrôleur** ou **Maître de jeu** : notes tactiques (voir [Les notes tactiques](../../pilot/map-controller.md#notes)) |
| Game master | en plus, avec le profil **Maître de jeu** : obus éclairants et tir d'artillerie, après confirmation ; sur une campagne, tâches (attaque, prise, ravitaillement ou défense de la zone la plus proche, et tâche libre avec son ordre, voir [Les tâches du game master](admin.md#game-master-tasks)) |

Un champ, en bas du menu, accepte n'importe quelle autre commande de marqueur VEAF.
Échap ou un clic ailleurs sur la carte ferme le menu.

**Un clic sur l'icône d'une tâche du game master**, avec le profil **Maître de jeu**, ouvre le panneau **Missions** sur cette tâche.
Il y termine sa tâche, avec ou sans récompense (voir [Terminer une tâche depuis la carte](admin.md#close-from-map)).

**Le panneau Campagne**, sur une campagne seulement, reprend le menu de campagne des joueurs :

- les crédits du camp ;
- la boutique, avec ses prix, et la destination de chaque achat qui en a une ;
- les améliorations de zone ;
- les ordres d'assaut, quand les joueurs volent bleu.

Chaque achat demande une confirmation, avec son prix.

**Ce qui se passe dans la mission.**
La mission fait la commande comme si un pilote l'avait posée au même endroit, avec votre niveau en jeu :

- un pilote ou un contrôleur a le niveau que ses rôles sur le Discord VEAF lui donnent sur les serveurs, le même que dans DCS (la liste `veaf-pilots.txt`, exceptions comprises) ;
- sans compte Discord lié au site, il a le niveau de base : la boutique et les commandes ouvertes à tous, comme le fumigène et la fusée de signalisation ;
- le game master a le niveau d'un administrateur.

Les règles sont les mêmes qu'en jeu : une commande au-dessus de ce niveau, ou réservée dans une campagne persistante, est refusée.
Le camp des joueurs lit dans DCS qui a agi depuis le site : « Zip (site) : Fumigène rouge ».
Le menu affiche « Envoi en cours… », puis dit si c'est fait, ou pourquoi c'est refusé ; ensuite, la carte se relit.
Pour un achat du panneau Campagne, ou si vous avez fermé le menu, la réponse s'affiche en bas de l'écran.
« Ce serveur doit être relancé » veut dire que DCS tourne encore avec une ancienne version du plugin du bot.

Le serveur doit tourner.
Chaque utilisateur a droit à 6 actions par minute ; la mission répond en 10 secondes au plus.
Le détail côté bot est dans le README du plugin `campaign` de DCSServerBot.

## La langue {#language}

La liste **FR** / **EN** de la barre du haut passe la carte en français ou en anglais.
Le navigateur retient ce choix.
Le panneau de la radio reste en français.

## Ce que chaque profil voit {#profiles}

Ce que le serveur vous envoie dépend de qui vous êtes ([qui est pilote](#who)).

Sur une campagne :

| Profil | Qui | Ce qu'il voit |
|---|---|---|
| Public | tout le monde, même sans compte | les zones, le front, le territoire, les liaisons, les convois, les joueurs en vol, le soutien, les missions, les éjectés, le classement ; les crédits et le stock de votre camp seulement |
| Pilote | un pilote de la campagne | en plus : les unités de votre camp, les unités ennemies **détectées**, ce que votre camp sait des zones ennemies (renseignée ou détectée, composition), le ravitaillement de votre camp, le temps réel, le radar et les armes en vol de votre camp |
| Contrôleur | rôle « contrôleur » | la même chose que Pilote, avec les [outils de contrôle](../../pilot/map-controller.md#controller-profile) |
| Maître de jeu | rôle « game master » de campagne | tout : les unités ennemies non détectées, le ravitaillement et les ressources de l'ennemi, la raison du réveil des zones, les armes en vol des deux camps et les impacts |

Sur la carte d'un serveur, les mêmes profils s'appliquent à ce que cette carte montre (voir [La carte temps réel d'un serveur](#server-map)).

### Qui est pilote {#who}

C'est le serveur DCS qui décide, comme en jeu.
Un serveur est **privé** quand il a un mot de passe ; sa campagne et sa carte temps réel le sont alors aussi.

| Qui | Serveur privé | Serveur public |
|---|---|---|
| Visiteur sans compte | Public, et « Rejoignez la VEAF » | Public, et « Inscrivez-vous sur le site » |
| Compte connecté, ni cadet ni membre | Public, et « Rejoignez la VEAF » | Pilote |
| Cadet, membre VEAF | Pilote | Pilote |
| Contrôleur | Contrôleur | Contrôleur |
| Game master | Maître de jeu | Maître de jeu |

Un administrateur du site donne les rôles « contrôleur » et « game master », à la main ou à partir de vos rôles sur le Discord VEAF.
Les outils de contrôle sont les fiches de contact, les zones de contrôle, et, sur la carte d'un serveur, le choix du camp et les notes tactiques.
Un contrôleur les a avec le profil **Contrôleur**, un game master avec **Contrôleur** et **Maître de jeu**.
L'ancien rôle « pilote avancé » ne sert plus : être cadet ou membre suffit.

**La carte d'une campagne s'ouvre sur le profil Public**, même pour un pilote.
Pour un game master, elle s'ouvre sur **Maître de jeu** et montre tout de suite les ennemis non détectés : attention si vous partagez votre écran.
La carte d'un serveur s'ouvre sur le profil de votre rôle.
Pour un contrôleur, les deux s'ouvrent sur le profil **Contrôleur**, ou sur le dernier profil qu'il a choisi dans la liste.
Pour voir plus, choisissez votre profil dans la liste **Profil** de la barre du haut.
Cette liste n'apparaît que si votre rôle vous donne plus que la vue publique.

Le profil sert aussi à voir ce que voit un niveau plus bas : un game master peut afficher la vue d'un contrôleur, celle d'un pilote ou la vue publique, avec les outils et les commandes de ce niveau seulement.
Le profil ne donne jamais plus que votre rôle : il ne fait que filtrer ce que le serveur a envoyé.

Le bouton **Personnalisation**, à droite de la liste des profils, décoche une à une les informations du profil (unités de votre camp, unités ennemies détectées, ravitaillement de votre camp…), pour alléger la carte.
Ni le profil ni la personnalisation ne sont retenus : ils repartent de zéro à chaque chargement de la page.
Seule exception : le navigateur d'un contrôleur retient le profil qu'il a choisi.

**Pour un game master, sur la carte d'un serveur**, la case « Unités ennemies non détectées » est décochée au départ.
Il voit donc d'abord les mêmes avions et les mêmes unités que le camp choisi ; il coche la case pour tout voir.

## Le temps réel {#realtime}

La carte d'une campagne suit la sauvegarde : un avion y avance par bonds d'une minute environ.
Les pilotes, les contrôleurs et les game masters ont un bouton de plus dans la barre du haut : **Temps réel** (une antenne).
Sur la carte d'un serveur, et avec le profil **Contrôleur**, il s'allume tout seul quand la page s'ouvre.
Un pilote ne voit que ce que sa vue montre : son camp, les pilotes humains des deux camps et les unités ennemies détectées.

Allumé, il demande à la mission d'envoyer :

- les avions des joueurs et ceux de l'IA, chaque seconde (sur une campagne, seulement les avions IA de l'ennemi) ;
- les unités au sol et les navires, toutes les 3 secondes.

L'antenne passe au rouge quand les positions arrivent.
Sur une campagne, une zone prise change aussi de couleur sans attendre la relecture suivante.

Le temps réel s'arrête de lui-même quand on l'éteint, quand on quitte la page, ou quand l'onglet n'est plus visible.
Rien n'est retenu d'une visite à l'autre.
Si rien n'arrive de la mission pendant quelques secondes, un bandeau le dit.
Si le serveur n'est pas lancé, le bouton s'éteint et un bandeau dit pourquoi.

Le détail côté serveur est dans [Le temps réel](../PERSISTENT_CAMPAIGN.md#realtime).

## Le radar {#radar}

Le radar transforme la carte en écran de contrôleur.
Il est ouvert à tous ceux qui ont le temps réel, pilotes compris, et ne montre rien de plus que ce que votre vue contient.

1. Allumez le temps réel, s'il ne l'est pas.
2. Cliquez sur la parabole, juste à droite de l'antenne.

Chaque avion prend alors son cap, un vecteur vitesse, une traînée et une étiquette.
Un clic sur un avion ouvre sa fiche radar.
Une ligne BRAA donne le relèvement et la distance d'un symbole de la carte à un autre : avion, unité, aérodrome, repère…
Le panneau **Radar** donne la liste des contacts et les filtres.

Le mode d'emploi complet est dans [Lire le radar](../../pilot/map-controller.md#radar) et [Mesurer un BRAA](../../pilot/map-controller.md#braa).

**Ce que le contrôleur change sur votre carte :**

- l'indicatif qu'il vous donne remplace votre nom DCS à côté de votre avion ;
- ses zones de contrôle s'affichent en violet ;
- votre icône clignote en jaune quand vous appuyez sur IDENT.

## La radio depuis la carte {#radio}

Qui a le droit d'écouter la radio du serveur voit un casque dans les outils de la carte : la règle est celle de la [radio du site](../../pilot/web-radio.md#requirements).
Il ouvre la radio en direct sur le serveur SRS de la mission, sans quitter la carte.

Quand la radio écoute le serveur de la carte, le pilote qu'elle entend est mis en évidence sur la carte : un halo qui pulse autour de son avion, et un micro.
Le halo prend la couleur de la radio qui l'entend (vert pour la radio 1, voir [Une couleur par radio](../../pilot/web-radio.md#colours)) ; il est rouge quand il parle sur la garde.
Seules les fréquences réglées dans la page sont entendues : un pilote qui parle sur une autre fréquence n'a pas de halo.
La carte rapproche le nom affiché par SRS du nom du pilote dans DCS ; un pilote qui a changé son nom dans SRS n'est pas reconnu.

Tout est décrit dans [La radio sur le site](../../pilot/web-radio.md#map-radio).
