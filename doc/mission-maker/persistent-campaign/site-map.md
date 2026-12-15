# La carte de campagne sur veaf.org

La carte de campagne montre une campagne persistante en cours, sur le site VEAF.
On la consulte avant de décoller, pendant un vol depuis un second écran, ou pour suivre la campagne sans voler.
Cette page la décrit du point de vue du pilote.
La mise en place côté serveur est dans [La carte sur le site](../PERSISTENT_CAMPAIGN.md#site-map).

## Ouvrir la carte {#open}

1. Allez sur <https://www.veaf.org/campaign>.
   La page **Campagnes dynamiques** liste les campagnes en cours, avec leur serveur, leur théâtre et l'heure de la dernière sauvegarde.
2. Cliquez sur une campagne.

Sur la page des serveurs du site, l'icône de carte à côté d'un serveur, quand il en a une, mène aussi à la carte de sa campagne.

Pas besoin de compte pour voir la carte : un visiteur a la vue publique.
Un compte avec un rôle de campagne voit davantage (voir [Ce que chaque profil voit](#profiles)).

## Deux tailles, une seule carte {#sizes}

La carte s'ouvre à la largeur de la page du site, sous le menu.
Le dernier bouton de la barre du haut (deux flèches) l'agrandit : la carte prend alors toute la fenêtre sous le menu du site.
Le même bouton la remet à la largeur de la page.
Le bouton Précédent du navigateur fait aussi le chemin inverse.

Les deux tailles ont exactement les mêmes outils et les mêmes panneaux.
Passer de l'une à l'autre garde les données, l'outil en cours et le panneau ouvert.

## La barre du haut {#top-bar}

De gauche à droite :

- la flèche de retour vers la liste des campagnes ;
- le nom de la campagne, son théâtre et son serveur ;
- l'œil : votre niveau de vue. Passez la souris dessus pour lire ce qu'il vous montre ;
- les crédits et les deux stocks de votre camp, sol et air (et ceux de l'ennemi en vue game master) ;
- les outils de la carte : règle, repère, réglages, et la radio si vous y avez droit ;
- le bouton **Temps réel**, pour le game master seulement ;
- la fraîcheur des données ;
- la langue ;
- le profil, si votre compte en propose plusieurs ;
- le bouton d'agrandissement.

## La fraîcheur des données {#freshness}

La carte montre l'état de la **dernière sauvegarde** de la campagne.
La mission sauvegarde environ une fois par minute.
La page relit cette sauvegarde toutes les 30 secondes.

Le témoin de fraîcheur, dans la barre du haut, donne l'âge des données (« il y a 40 s ») :

| Pastille | Âge des données |
|---|---|
| verte | moins de 2 minutes |
| orange | de 2 à 5 minutes |
| rouge | plus de 5 minutes |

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
- **Couches** : territoire, ligne de front, liaisons, zones, convois, soutien, joueurs, pilotes éjectés, missions, bullseye ; et pour les niveaux qui les voient, unités, pertes et ravitaillement ; et la couche Espaces aériens, décochée au départ (voir [Les espaces aériens](#airspaces)).

Le navigateur retient le fond de carte et les couches décochées, d'une visite à l'autre.

Le zoom règle ce que disent les marqueurs.
De loin, on ne voit que les icônes.
Plus près, les noms apparaissent.
Tout près, un avion de joueur affiche aussi son type.

### Les zones {#zones}

Une zone est un cercle dans la couleur de son camp, avec l'icône de sa sorte : aérodrome, avant-poste, usine ou dépôt.
Son nom commence par son numéro de waypoint, celui du plan de vol des pilotes : « WP2 - Minakh ».
Une zone sans waypoint garde son nom seul.

Un clic sur son icône ouvre une bulle : sa sorte, son camp, son numéro de waypoint, sa garnison (unités vivantes sur le total), ses bâtiments debout, et une capture en cours avec son chrono.
En vue pilote, la bulle d'une zone ennemie reconnue dit aussi ce que votre camp en sait, et pour combien de minutes encore.
« Renseigné » : la garnison est connue, sa composition s'affiche ligne par ligne, mais ses unités ne sont pas sur la carte (renseignement acheté, équipe espion).
« Détecté » : chaque unité est sur la carte, à sa position (survol bas, drone, JTAC).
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

Le survol donne la famille et le type, et le groupe pour les unités de votre camp.
Le groupe d'une unité ennemie n'est jamais écrit sur la carte : son nom en dirait trop.
Seul le game master le lit, dans le panneau qu'un clic ouvre, avec le profil « Maître de jeu ».
Il en va de même pour un avion ennemi, sur la carte comme sur le radar.
Une défense aérienne est nommée comme à la radio : son nom OTAN (« SA-11 Gadfly »), ou le nom usuel de son système (« Hawk »).
Suivent, en plus petit, son rôle, le nom OTAN de son radar et son type DCS : « lanceur · Fire Dome · SA-11 Buk LN 9A310M1 ».
De même pour une perte, pour la composition d'une zone renseignée, et pour le tireur ou la cible d'une arme ([d'où viennent ces noms](../../developer/nato-names.md)).
Un clic ouvre le panneau de coordonnées : camp, famille, zone la plus proche, et « Non détecté » pour une unité ennemie que votre camp n'a pas repérée (vue game master).
Une campagne qui tourne sur une mission plus ancienne peut encore montrer une icône générique (camion, bouclier) pour certaines unités.

### Les pertes {#losses}

En vue pilote et game master, la couche **Pertes** montre les unités détruites : l'icône de leur famille, en gris et à demi transparente, à l'endroit de la carcasse.
Les unités vivantes restent dessinées par-dessus.
Le pilote voit les pertes de son camp et les pertes ennemies que son camp connaît : celles d'une zone **détectée** en ce moment, et celles qu'un joueur de son camp a détruites.
Une carcasse ennemie se montre donc là où l'unité vivante se serait montrée : une zone seulement renseignée n'en montre aucune.
Le game master les voit toutes ; le visiteur n'en voit aucune.

Le survol donne le type de l'unité et la mention « Détruit ».
Un clic ouvre le panneau de coordonnées, avec le type, depuis quand l'unité est détruite (« il y a 12 min ») et qui l'a détruite (un nom de joueur, ou « IA ») quand la mission le sait.

Une unité de garnison détruite reste grise d'une soirée à l'autre, jusqu'à ce qu'une livraison la remette en état : elle reprend alors sa couleur.
Un véhicule de convoi ou un avion détruit ne reste que jusqu'à la fin de la mission en cours.

Le curseur **Pertes depuis**, en bas à droite de la carte, ne garde que les pertes récentes : aucune, 15 min, 30 min, 1 h, 2 h, 6 h, 24 h, ou toujours.
« Toujours » est le réglage par défaut : il montre tout ce que la sauvegarde garde encore, donc pas plus loin que les règles ci-dessus.
Une perte dont l'heure n'est pas connue n'apparaît qu'à « toujours ».
Le navigateur retient la position du curseur, comme le fond de carte et les couches masquées.
La carte d'une copie, dans l'historique des sauvegardes, n'a pas de curseur : elle montre toutes les pertes de la copie, datées depuis l'heure de la copie.

### Le soutien, les joueurs, les éjectés {#support-players}

- **Ravitailleurs et AWACS** : leur icône, leur hippodrome, leur fréquence, leur TACAN et leur altitude au survol.
  L'hippodrome est celui qu'ils volent maintenant : il suit les déplacements du module SUPPORT et des marqueurs `_move tanker` des joueurs. Une fois déplacé, leur route de l'éditeur n'est plus tracée ; elle revient quand l'avion respawn.
- **Joueurs en vol** : un avion dans la couleur de leur camp, avec leur nom, leur appareil et leur altitude. Le pilote qui parle à la radio s'entoure d'un halo vert avec un micro, rouge sur la garde (voir [La radio depuis la carte](#radio)).
- **Pilotes éjectés** : un parachute à leur position, avec leur nom et leur altitude.
- **Missions** : l'icône de la sorte de mission et sa récompense, à côté de la zone visée.
- **Bullseye** : le bullseye de chaque camp.

### Les espaces aériens {#airspaces}

La couche **Espaces aériens** est décochée au départ ; tout le monde peut la cocher, visiteur compris.
Elle dessine les espaces aériens réels du théâtre : CTR, TMA, CTA, ATZ, zones réglementées (R), dangereuses (D) et interdites (P), TRA et TSA.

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
- Un clic dans une zone donne toutes les zones superposées en ce point : nom, type, classe, plancher et plafond, fréquences, source.

Les zones viennent d'[openAIP](https://www.openaip.net) (licence CC BY-NC 4.0), sauf en Syrie et au Liban, qu'openAIP ne couvre pas : les CTR d'Alep et de Lattaquié, la CTA de Damas et les zones de Beyrouth y sont recopiées de l'AIP syrien (GACA, 2026) et de l'AIP libanais (2021).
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
- le bouton **Radio**, dans certains cas (voir [La radio sur le site](../../pilot/web-radio.md#map-radio)).

Un clic sur une ligne copie sa valeur dans le presse-papiers.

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

Dans le panneau, chaque repère a son nom (modifiable), ses coordonnées, un bouton pour centrer la carte dessus et un bouton pour le supprimer.
**Tout supprimer** efface tous les repères de la campagne.

Vos repères restent dans **ce navigateur**, pour cette campagne.
Personne d'autre ne les voit, et ils ne passent pas d'un ordinateur à l'autre.

### Les réglages {#settings}

La roue dentée ouvre les réglages :

- **Coordonnées** : le format des coordonnées (voir plus haut) ;
- **Vitesse de croisière de la règle** : en nœuds, 250 par défaut ;
- **Distances** : l'unité qui vient en premier, nautiques (par défaut) ou kilomètres. Elle choisit aussi l'unité de vitesse du vent qui vient en premier : les nœuds avec les nautiques, les m/s avec les kilomètres.

Le navigateur retient ces réglages, pour toutes les campagnes.

## Les panneaux {#panels}

Une colonne de boutons, à droite de la carte, ouvre les panneaux.
Un seul panneau est ouvert à la fois ; un second clic sur son bouton le ferme.
Dans chaque panneau, un clic sur une ligne centre la carte sur l'objet.

| Bouton | Panneau | Ce qu'il contient |
|---|---|---|
| Objectifs | Objectifs | les zones de chaque camp, avec leur garnison en pourcentage et une capture en cours ; chaque colonne se trie |
| Missions | Missions | les missions proposées : sorte, zone visée, récompense en crédits ; pour une tâche du game master, son ordre, et le temps qui reste à une défense |
| Campagne | Campagne : boutique et ordres | le menu de campagne des joueurs : crédits, boutique, améliorations, ordres d'assaut (pilote et au-dessus, voir plus bas) |
| Pilotes | Pilotes et classement | les joueurs en vol, le tableau d'honneur, puis le classement de la campagne |
| Éjectés | Pilotes éjectés | les pilotes qui attendent un sauvetage, leur position, et les crédits que l'éjection leur a coûtés |
| Ravito | Ravitaillement | les routes, les usines et les livraisons de votre camp (pilote et game master seulement) |
| Repères | Repères | vos repères (voir plus haut) |
| Météo | Météo | la météo de la mission, telle que son ATIS la donne au niveau de la mer (voir plus bas) |
| Tableaux | Tableaux de la campagne | les zones, les joueurs en vol et les missions, sous forme de tableaux triables |

**Le panneau Météo** est ouvert à tous les profils.
Il donne ce que l'ATIS de la mission dirait en un point au niveau de la mer :

- le vent au sol, d'où il vient, en degrés **magnétiques** (« 270°M / 12 kt (6 m/s) »), ou « Calme » ;
- le QNH, en hPa et en inHg ;
- la température au niveau de la mer ;
- les nuages, avec leur base en pieds **au-dessus du niveau de la mer** (« FEW 3000 ft MSL »), ou « CAVOK » ;
- la visibilité (« 10 km ou plus » au-delà).

Les nuages du panneau sont donc en MSL, ceux de la bulle d'un aérodrome en AGL : chaque ligne dit sa référence.
Pour la météo d'un terrain, ouvrez la bulle de sa zone.
Tant que la mission n'a pas écrit sa météo, le panneau dit « La mission ne donne pas encore sa météo. ».

**Le classement** range les pilotes par points ; à égalité de points, ils partagent le même rang.
Les colonnes donnent leurs victoires par catégorie (avions, hélicos, SAM, sol, infanterie, navires, bâtiments, livraisons) et leurs morts.
Un clic sur un pilote ouvre sa fiche ; s'il est en vol, la carte se centre sur son avion.

**Le tableau d'honneur** nomme le meilleur pilote de chaque catégorie : meilleur pilote (points), as, chasseur de voilures tournantes, Wild Weasel, tueur de chars, appui rapproché, démolisseur, logisticien, et le survivant (le moins de morts parmi ceux qui ont marqué).

## Agir dans la mission depuis la carte {#actions}

Un pilote de la campagne, un contrôleur ou un game master agit dans la mission en cours depuis la carte ([qui est pilote](#who)).
Un visiteur ne voit rien de tout ça : la barre du haut lui dit comment entrer : « Rejoignez la VEAF » sur une campagne privée, « Inscrivez-vous sur le site » sur une campagne publique.

**Un clic droit sur la carte** (un appui long sur un écran tactile) ouvre « Commandes en ce point » :

| Rôle | Commandes en ce point |
|---|---|
| Pilote, contrôleur | fumigènes (rouge, vert, bleu, blanc, orange) ; fusées de signalisation (rouge, verte, blanche, jaune) |
| Game master | en plus : obus éclairants et tir d'artillerie, après confirmation ; tâches (attaque, prise, ravitaillement ou défense de la zone la plus proche, et tâche libre avec son ordre, voir [Les tâches du game master](admin.md#game-master-tasks)) |

Un champ, en bas du menu, accepte n'importe quelle autre commande de marqueur VEAF.
Échap ou un clic ailleurs sur la carte ferme le menu.

**Le panneau Campagne** reprend le menu de campagne des joueurs :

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

| Profil | Qui | Ce qu'il voit |
|---|---|---|
| Public | tout le monde, même sans compte | les zones, le front, le territoire, les liaisons, les convois, les joueurs en vol, le soutien, les missions, les éjectés, le classement ; les crédits et le stock de votre camp seulement |
| Pilote | un pilote de la campagne, un contrôleur | en plus : les unités de votre camp, les unités ennemies **détectées**, ce que votre camp sait des zones ennemies (renseignée ou détectée, composition), le ravitaillement de votre camp, le bouton Temps réel |
| Game master | rôle « game master » de campagne | tout : les unités ennemies non détectées, le ravitaillement et les ressources de l'ennemi, la raison du réveil des zones |

### Qui est pilote {#who}

C'est le serveur DCS de la campagne qui décide, comme en jeu.
Une campagne est **privée** quand son serveur DCS a un mot de passe.

| Qui | Campagne privée | Campagne publique |
|---|---|---|
| Visiteur sans compte | Public, et « Rejoignez la VEAF » | Public, et « Inscrivez-vous sur le site » |
| Compte connecté, ni cadet ni membre | Public, et « Rejoignez la VEAF » | Pilote |
| Cadet, membre VEAF | Pilote | Pilote |
| Contrôleur | Pilote, avec le radar | Pilote, avec le radar |
| Game master | Game master | Game master |

Un administrateur du site donne les rôles « contrôleur » et « game master », à la main ou à partir de vos rôles sur le Discord VEAF.
L'ancien rôle « pilote avancé » ne sert plus : être cadet ou membre suffit.

**La page s'ouvre toujours sur le profil Public**, quel que soit votre rôle.
Pour voir plus, choisissez votre profil dans la liste **Profil** de la barre du haut.
Cette liste n'apparaît que si votre rôle vous donne plus que la vue publique.

Le profil sert aussi à voir ce que voit un niveau plus bas : un game master peut afficher la vue d'un pilote ou la vue publique.
Un bandeau « Aperçu : profil … » le rappelle tant que le profil choisi est sous votre niveau réel.
Le profil ne donne jamais plus que votre rôle : il ne fait que filtrer ce que le serveur a envoyé.

Le bouton **Personnalisation**, à droite de la liste des profils, décoche une à une les informations du profil (unités de votre camp, unités ennemies détectées, ravitaillement de votre camp…), pour alléger la carte.
Ni le profil ni la personnalisation ne sont retenus : ils repartent de zéro à chaque chargement de la page.

## Le temps réel {#realtime}

La carte normale suit la sauvegarde : un avion y avance par bonds d'une minute environ.
Les pilotes de la campagne, le contrôleur et le game master ont un bouton de plus dans la barre du haut : **Temps réel** (une antenne ; le mot ne s'affiche que sur un écran large).
Un pilote n'y voit que ce que sa vue montre : son camp, et les avions ennemis détectés.

Allumé, il demande à la mission d'envoyer :

- les avions des joueurs, chaque seconde ;
- les unités au sol, toutes les 3 secondes.

L'antenne passe au rouge quand les positions arrivent.
Une zone prise change aussi de couleur sans attendre la relecture suivante.

Le temps réel s'arrête de lui-même quand on l'éteint, quand on quitte la page, ou quand l'onglet n'est plus visible.
Rien n'est retenu d'une visite à l'autre.
Si rien n'arrive de la mission pendant quelques secondes, un bandeau le dit.
Si le serveur n'est pas lancé, le bouton s'éteint et un bandeau dit pourquoi.

Le détail côté serveur est dans [Le temps réel](../PERSISTENT_CAMPAIGN.md#realtime).

## La radio depuis la carte {#radio}

Qui a le droit d'écouter la radio du serveur de la campagne voit un casque dans les outils de la carte : la règle est celle de la [radio du site](../../pilot/web-radio.md#requirements).
Il ouvre la radio en direct sur le serveur SRS de la campagne, sans quitter la carte.

Quand la radio écoute le serveur de la campagne, le pilote qu'elle entend est mis en évidence sur la carte : un halo vert qui pulse autour de son avion, et un micro.
Le halo est rouge quand il parle sur la garde.
Seules les fréquences réglées dans la page sont entendues : un pilote qui parle sur une autre fréquence n'a pas de halo.
La carte rapproche le nom affiché par SRS du nom du pilote dans DCS ; un pilote qui a changé son nom dans SRS n'est pas reconnu.

Tout est décrit dans [La radio sur le site](../../pilot/web-radio.md#map-radio).
