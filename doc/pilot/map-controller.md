# La carte pour les contrôleurs et les game masters

Cette page apprend à contrôler une mission depuis la carte du site VEAF : guider des avions, suivre les contacts, tracer des zones, laisser des consignes aux pilotes.
Elle s'adresse à un contrôleur ou à un game master qui n'a jamais ouvert cette carte.

Tout se fait dans le navigateur, sur la carte du site.
DCS n'a pas besoin de tourner sur votre ordinateur, et LotATC ne sert pas.

Ce que la carte affiche pour tout le monde (couches, coordonnées, règle, repères) est décrit dans [La carte sur veaf.org](../mission-maker/persistent-campaign/site-map.md).

Les captures d'écran montrent une mission de démonstration : les pilotes, les unités et les fréquences sont inventés.

## Ce qu'il faut {#requirements}

- **Un compte sur le site**, avec le rôle « contrôleur » ou « game master ».
  Un administrateur du site le donne, à la main ou à partir de vos rôles sur le Discord VEAF.
- **Un serveur DCS lancé**, avec une mission construite avec VMCT.
- **Une souris.**
  Un écran tactile marche aussi : l'appui long remplace le clic droit.
- **Pour parler aux pilotes, un micro** (voir [Parler aux pilotes](#radio)).

Vos outils sont dans un **profil** de la carte : **Contrôleur** pour un contrôleur, **Maître de jeu** pour un game master.
Le profil Contrôleur montre les mêmes informations que le profil Pilote : ce sont les outils et les réglages de départ qui changent.

Ce que chacun peut faire, avec son profil :

| Fonction | Pilote | Contrôleur | Game master |
|---|---|---|---|
| Temps réel, radar, lignes BRAA | oui | oui | oui |
| Fumigènes, fusées de signalisation, commande VEAF | oui | oui | oui |
| Choisir le camp, sur la carte d'un serveur | non | oui | oui |
| Fiches de contact, zones de contrôle | non | oui | oui |
| Notes tactiques, sur la carte d'un serveur | lecture | oui | oui |
| Obus éclairants, tir d'artillerie | non | non | oui |
| Tâches, sur une campagne | non | non | oui |
| Armes en vol | celles de son camp | celles de son camp | toutes |
| Impacts, sur une campagne | non | non | oui |
| Ennemis non détectés | non | non | oui |

## Premiers pas {#first-steps}

### Sur un serveur {#open-server}

1. Connectez-vous au site.
2. Ouvrez la page des serveurs : <https://www.veaf.org/servers>.
3. Cliquez sur la parabole à côté du serveur (au survol : « Carte temps réel »).
   La carte s'ouvre, centrée sur les aérodromes du théâtre.
4. Regardez l'antenne, dans la barre du haut : elle est rouge quand la mission envoie ses positions.
5. Choisissez votre camp (voir [Choisir son camp](#side)).
6. Si vous êtes game master, cliquez sur la parabole de la barre du haut, juste à droite de l'antenne : le radar s'allume.
   Le navigateur le retient pour la prochaine fois.
   Avec le profil **Contrôleur**, le radar est déjà allumé.

### Sur une campagne {#open-campaign}

1. Connectez-vous au site.
2. Ouvrez <https://www.veaf.org/campaign>, puis cliquez sur la campagne.

**Si vous êtes contrôleur**, la carte s'ouvre sur le profil **Contrôleur**, temps réel et radar allumés : vous pouvez travailler.

**Si vous êtes game master**, la carte s'ouvre sur le profil **Maître de jeu**, avec tous vos outils :

1. Cliquez sur l'antenne : le temps réel s'allume, et l'antenne passe au rouge.
2. Cliquez sur la parabole, juste à droite : le radar s'allume.

!!! warning "Game master : ne partagez pas votre écran avant d'ouvrir la carte"
    La carte d'une campagne montre tout de suite les ennemis que personne n'a détectés.
    Choisissez d'abord **Pilote** ou **Public** dans la liste **Profil**, puis partagez votre écran.
    Refaites ce choix à chaque ouverture : il n'est pas retenu.

### Le profil Contrôleur {#controller-profile}

Quand la carte s'ouvre sur ce profil :

- le temps réel s'allume tout seul, sauf si le serveur de la campagne est arrêté ;
- le radar est allumé ;
- les couches **Territoire**, **Liaisons** et **Ravitaillement** sont masquées, et la couche **Aérodromes** est affichée.

Tout se change comme d'habitude, avec les mêmes boutons.
Le navigateur retient vos couches et votre radar pour ce profil, à part de ceux des autres profils.

Vous pouvez choisir **Pilote** ou **Public** dans la liste **Profil**.
Les fiches de contact, le tracé des zones, l'écriture des notes et le choix du camp disparaissent alors : choisissez **Contrôleur** pour les retrouver.
Le navigateur d'un contrôleur retient le dernier profil choisi, et la carte s'ouvre dessus la fois suivante.

!!! tip "Donnez de la place à la carte"
    Le dernier bouton de la barre du haut agrandit la carte à toute la fenêtre, sous le menu du site.

!!! warning "Gardez l'onglet visible"
    Le temps réel s'arrête quand l'onglet est caché.
    Pour garder la carte sous les yeux pendant que vous faites autre chose, mettez-la dans sa propre fenêtre.

## Choisir son camp {#side}

Sur la carte d'un serveur, la liste **Camp**, dans la barre du haut, propose **Bleu** et **Rouge**.
Elle est là avec les profils **Contrôleur** et **Maître de jeu**.
Elle est sur Bleu à chaque ouverture, quel que soit votre slot.

![La barre du haut de la carte d'un serveur avec le profil Contrôleur : l'antenne du temps réel, la parabole du radar, la liste du camp et celle du profil](../assets/img/pilot/map-controller-top-bar.png)

Un pilote n'a pas cette liste : sa carte suit [le camp de son slot](../mission-maker/persistent-campaign/site-map.md#map-side).

Le camp choisi décide de ce que vous voyez :

- les avions, les unités et les navires de ce camp ;
- les ennemis que ce camp détecte, à leur [dernière position connue](../mission-maker/persistent-campaign/site-map.md#ground-contacts), et les cibles des [zones d'entraînement](../mission-maker/scripts/veafCombatZone.md#training-mode) actives ;
- ses aérodromes ;
- ses zones de contrôle et ses notes tactiques.

Il décide aussi de ce que vous faites : vos commandes sont exécutées pour ce camp.

Changer de camp ferme les fiches radar ouvertes et efface vos lignes BRAA.

Les pilotes humains des deux camps s'affichent toujours.
Un contrôleur ne voit jamais le carburant, l'armement ni le transpondeur d'un pilote ennemi.

Sur la carte d'une campagne, il n'y a pas de choix : c'est le camp des joueurs.
Si une campagne tourne sur le serveur que vous avez ouvert, la carte passe d'elle-même sur ce camp, et un message le dit.

## Lire le radar {#radar}

Le radar dessine chaque avion et chaque hélicoptère du temps réel :

- l'**icône**, dans la couleur du camp ; celle d'un avion est tournée dans le sens du cap, celle d'un hélicoptère reste droite ;
- le **vecteur vitesse**, devant l'icône, montre où l'avion sera dans 60 secondes s'il garde son cap et sa vitesse ;
- la **traînée**, derrière l'icône, montre les 60 dernières secondes ;
- l'**étiquette** donne le nom et l'altitude, en niveau de vol (voir [L'altitude d'un avion](#flight-level)).

Passez la souris sur l'avion : l'étiquette donne aussi la vitesse sol, le cap, le transpondeur, le carburant et l'armement.
Deux lignes peuvent passer au rouge :

- le carburant, sous 20 % ;
- l'armement, quand l'avion a tiré tous les missiles que la page lui a vus.
  Passez la souris sur la ligne pour lire « Winchester : plus de missile ».

Si deux étiquettes se gênent, faites-en glisser une avec la souris.
Vous choisissez ce que dit l'étiquette (voir [Choisir ce qu'affichent l'étiquette et la fiche radar](#sheet-content)).

Un avion ennemi piloté par l'IA porte le nom de son type, jamais celui de son groupe.

### La fiche radar d'un avion {#contact-sheet}

Cliquez sur un avion : sa fiche radar s'ouvre en haut à gauche de la carte.

![Le radar allumé : les étiquettes à côté des avions, et la fiche radar de l'avion cliqué en haut à gauche](../assets/img/pilot/map-controller-radar.jpg)

Elle donne son nom, son type, son camp, son altitude, sa vitesse, son cap, puis son carburant et son armement quand votre vue les contient.
En milles nautiques, l'altitude est un niveau de vol (`FL200`) : celui que le pilote lit sur son altimètre calé sur 1013.
La mission le calcule avec la pression et la température du jour.
Une mission construite avec une version plus ancienne de VMCT ne l'envoie pas : le niveau est alors l'altitude au-dessus de la mer, avec un écart d'environ 300 pieds pour 10 hPa.
En kilomètres, l'altitude est en mètres au-dessus de la mer.
Elle donne aussi sa position par rapport au bullseye de votre camp.

| Bouton | Effet |
|---|---|
| **Suivre** | la carte reste centrée sur l'avion. Déplacer la carte à la main arrête le suivi |
| **Cercles de distance** | trois cercles autour de l'avion, à 5, 10 et 20 NM |
| **Radio : suivre ce pilote** | règle votre radio sur les fréquences du pilote, si la radio est connectée à ce serveur |
| **Étiquette** | le réglage de tous les avions, une étiquette masquée, ou une étiquette à part pour cet avion |
| la punaise | épingle la fiche radar : elle reste ouverte quand vous cliquez sur un autre avion |

Pour un pilote de votre camp, la fiche radar contient aussi une [fiche de contact](#contact-cards), que vous remplissez.

### Choisir ce qu'affichent l'étiquette et la fiche radar {#sheet-content}

Ce sont deux choses différentes :

- l'**étiquette** est le petit texte à côté de l'avion, toujours sur la carte ;
- la **fiche radar** s'ouvre quand vous cliquez sur l'avion.

Des cases à cocher choisissent ce que chacune affiche, pour tous les avions d'un coup.
Leur place dépend de votre profil :

| Profil | Où sont les cases |
|---|---|
| **Contrôleur** ou **Maître de jeu** | le bouton **Radar** de la colonne de droite, onglet **Fiches** : parties **Étiquette sur la carte** et **Fiche de l'avion** |
| **Pilote** ou **Public** | la roue dentée de la barre du haut, section **Radar** |

Le tableau vaut radar allumé.
Radar éteint, le panneau Radar n'existe pas : toutes les cases sont alors dans la section **Radar** de la roue dentée, quel que soit le profil.

Les cases ne sont jamais aux deux endroits.
Sous Contrôleur, radar allumé, la section **Radar** des réglages dit où elles sont, avec un lien vers l'onglet **Fiches**.

**Sur la fiche radar**, vous pouvez masquer le groupe, le carburant, l'armement, le bullseye et les lignes BRAA.
Sur une fiche de contact, vous pouvez aussi masquer le transpondeur, la position, la mission, la zone, les réglages de compte rendu (distance, coordonnées, cercle) et vos notes.
Le nom, l'indicatif, le type, le camp, l'altitude, la vitesse, le cap, « Non détecté », les boutons, le choix de l'étiquette et la question du respawn restent toujours.
Au départ, tout est coché.

**Masquer un champ ne l'efface pas.**
Un champ masqué garde sa valeur, et l'enregistrement d'une fiche de contact n'y touche pas : la mission qu'un autre contrôleur a écrite reste.
Cochez la case : la valeur revient.

Une fiche qui masque quelque chose le dit en bas : « Des champs sont masqués ».
Cliquez sur la ligne pour ouvrir les cases.

Votre navigateur retient ces choix, pour toutes les campagnes et tous les serveurs.
Les autres contrôleurs ne les voient pas.

Le menu **Étiquette** d'une fiche radar règle l'étiquette de cet avion seulement.
La fiche radar, elle, n'a pas de réglage avion par avion.

### L'altitude d'un avion {#flight-level}

L'étiquette, la fiche radar et la liste **Contacts** donnent l'altitude en niveau de vol : FL100 pour 10 000 pieds, FL045 pour 4 500 pieds.
Si vous avez choisi les kilomètres dans les réglages, elles la donnent en mètres.

- C'est ce que lit un altimètre calé sur 1013 hPa (29.92), avec la pression et la température du jour.
  Si le pilote a un autre calage, il lit une autre valeur.
- Une mission construite avec une version plus ancienne de VMCT n'envoie pas cette mesure.
  Le niveau vient alors de l'altitude au-dessus de la mer, donc il peut s'écarter de l'altimètre.
- Un avion au sol affiche l'altitude de son terrain : FL002 à Incirlik.
- Les lignes BRAA et les filtres ne donnent jamais un niveau de vol : l'altitude y est en pieds, ou en mètres si vous avez choisi les kilomètres.

### La liste et les filtres {#filters}

Le bouton **Radar** de la colonne de droite ouvre un panneau à trois onglets, et un quatrième si vous avez les fiches de contact.

- **Contacts** : la liste des avions.
  Cherchez un nom ou un type, triez en cliquant sur le titre d'une colonne.
  Un clic sur une ligne centre la carte sur l'avion et ouvre sa fiche radar.
- **Filtres** : l'altitude, la vitesse sol, le type de contact (avions, hélicoptères, unités au sol) et le camp.
  Ce qui est hors du filtre est **Estompé**, ou **Masqué** si vous le choisissez.
  **Tout afficher** enlève les filtres.
- **BRAA** : la liste de vos lignes (voir [Mesurer un BRAA](#braa)).
- **Fiches** : ce qu'affichent l'étiquette et la fiche radar (voir [Choisir ce qu'affichent l'étiquette et la fiche radar](#sheet-content)), et un réglage pour toutes vos fiches de contact (voir [Régler toutes les fiches d'un coup](#common-card-settings)).

!!! warning "Un filtre oublié cache des contacts"
    Avec **Masqué**, un avion hors du filtre disparaît de la carte.
    S'il vous manque un contact, cliquez d'abord sur **Tout afficher**.

### Les portées des défenses {#threat-circles}

La couche **Menaces** trace la portée de chaque site de défense aérienne que votre vue montre.
Elle marche avec ou sans le radar, et elle a ses limites (voir [Les menaces](../mission-maker/persistent-campaign/site-map.md#threats)).

### Régler le radar {#radar-settings}

Ouvrez la roue dentée de la barre du haut.
La section **Radar** s'y trouve tant que le temps réel est allumé.

| Réglage | Au départ | Choix |
|---|---|---|
| Vecteur vitesse | 60 s | 30, 60 ou 120 s |
| Repères de minute sur le vecteur | coché | visibles avec un vecteur de 120 s |
| Traînée | 60 s | aucune, 30, 60, 120, 180 ou 300 s |
| Un point toutes les | 5 s | 1, 2, 5 ou 10 s |
| Carburant bas sous | 20 % | le seuil de la ligne rouge |
| Relèvements magnétiques (BRAA, bullseye) | coché | décoché : relèvements vrais |
| Étiquette au repos | nom, altitude | les lignes de l'étiquette |
| Étiquette au survol | nom, altitude, vitesse sol, cap, transpondeur, carburant, armement | les lignes de l'étiquette sous la souris |
| Fiche de l'avion | tout coché | les champs de la fiche radar |

Sous Contrôleur et Maître de jeu, radar allumé, les trois dernières lignes sont dans l'onglet **Fiches** du panneau Radar, pas ici (voir [Choisir ce qu'affichent l'étiquette et la fiche radar](#sheet-content)).

Le navigateur retient ces réglages.

## Mesurer un BRAA {#braa}

Une ligne BRAA donne le relèvement et la distance d'un symbole de la carte à un autre, et elle les suit quand ils bougent.

1. Allumez le radar, s'il ne l'est pas.
2. Placez la souris sur le symbole de départ, par exemple l'avion que vous guidez.
   Un anneau et un nom montrent le symbole que la ligne va prendre.
3. Maintenez la touche **Ctrl** et le **bouton droit** de la souris.
4. Glissez jusqu'au symbole visé, puis relâchez.

Sur un écran tactile : gardez le doigt appuyé sur le premier symbole, puis glissez jusqu'au second.
Si vous relâchez sans glisser, c'est le menu de la carte qui s'ouvre.

La ligne affiche le relèvement, la distance et, pour un avion visé, son altitude, en pieds ou en mètres au-dessus de la mer.
Quand un des deux bouts est au sol, la distance est donnée au dixième sous 10 NM ; entre deux avions, elle est arrondie au mille.
Si le premier avion peut rattraper le second en moins d'une heure, elle donne aussi le temps qu'il lui faut : « interception en 3:20 ».
Vers un symbole au sol, elle donne le temps de vol jusqu'à lui : « arrivée dans 5:30 ».

![Une ligne BRAA entre un F-16 et un MiG-29 : relèvement magnétique, distance, altitude et temps d'interception](../assets/img/pilot/map-controller-braa.jpg)

**D'où à où ?**

- Entre deux symboles que la carte affiche : avions, unités au sol, navires, aérodromes, repères.
- Sur la carte d'un serveur : aussi les notes tactiques.
- Le bullseye de votre camp.
- Sur une campagne : aussi les zones de la campagne.

Un symbole masqué ne se prend pas : cochez sa couche, ou zoomez jusqu'à le voir.

!!! warning "Magnétique ou vrai : lisez la lettre après le relèvement"
    **M** veut dire magnétique, **V** veut dire vrai (**T**, *true*, quand la carte est en anglais).
    Les relèvements sont magnétiques au départ ; ils passent en vrai quand la mission n'a pas de vent, car la carte tire la déclinaison de la météo.
    C'est vrai aussi sur la carte d'un serveur, dont la mission envoie sa météo ; une mission construite avec une version plus ancienne de VMCT ne l'envoie pas, et les relèvements y restent **vrais**.
    Quand vous lisez **V**, appliquez la déclinaison du théâtre avant de donner un cap à un pilote.

Si un avion ou une unité disparaît, la ligne passe en pointillés avec « contact perdu », puis s'efface au bout d'une minute.
Si vous supprimez un repère ou une note, sa ligne s'efface tout de suite.
Pour effacer une ligne vous-même, utilisez la fiche radar de l'avion ou l'onglet **BRAA** du panneau Radar.

**Le bullseye sous la souris.**
Quand le radar est allumé, la barre du bas donne aussi la position de la souris depuis le bullseye de votre camp : « B 037/42 NM ».
Sur la carte d'un serveur, le bullseye vient de la mission en cours (voir [ci-dessous](#server-weapons-bullseye)).

## Remplir une fiche de contact {#contact-cards}

La fiche de contact garde ce que vous savez d'un pilote de votre camp : son indicatif, sa mission, sa zone.
Les autres contrôleurs la lisent aussi, donc vous pouvez vous relayer.

1. Le radar allumé, cliquez sur l'avion du pilote.
   La **Fiche de contact** est en bas de sa fiche radar.
2. Choisissez l'**Indicatif** : un vol VEAF avec son numéro, ou **Saisie libre**.
   L'indicatif du slot est proposé au départ.
3. Choisissez ou tapez la **Mission** : CAP, SEAD, CAS…
4. Tapez la **Zone** où il travaille.
   Le champ propose les noms de vos [zones de contrôle](#control-zones).
5. Vérifiez la **Distance de compte rendu** et le format des **Coordonnées** : ils sont déjà remplis, selon l'appareil ou selon [votre réglage commun](#common-card-settings).
6. Cliquez sur **Enregistrer**.

![Une fiche de contact remplie : indicatif Enfield 1-1, mission CAP, zone CAP Ouest et une note](../assets/img/pilot/map-controller-contact-card.jpg)

Ce qui se passe ensuite :

- Sur la carte, l'indicatif remplace le nom DCS du pilote, pour tous ceux qui voient l'avion.
  Les listes **Contacts** et **Pilotes** gardent le nom DCS.
- La mission, la zone et la distance ne sont lues que par les contrôleurs et les game masters.
- **Mes notes** n'est lu que par vous.
- La position du pilote s'affiche sur la fiche de contact dans le format choisi, prête à lire à la radio.

**Le cercle de compte rendu** trace autour de l'avion un cercle jaune en pointillés, à la distance de compte rendu.
Cocher ou décocher la case enregistre la fiche de contact tout de suite.

Les valeurs proposées au départ :

| Appareil | Distance | Coordonnées |
|---|---|---|
| A-10, AV-8B | 10 NM | MGRS |
| AH-64, Ka-50, Mi-24, UH-1H, Gazelle | 5 NM | MGRS |
| F-14, F-15, F-16, F/A-18, M-2000 | 20 NM | degrés, minutes décimales |
| les autres | 20 NM | degrés, minutes, secondes |

### Régler toutes les fiches d'un coup {#common-card-settings}

Vous voulez 40 NM pour tous les avions de la soirée ?
Réglez-le une seule fois.

1. Le radar allumé, cliquez sur le bouton **Radar** de la colonne de droite.
2. Ouvrez l'onglet **Fiches**.
3. Dans la partie **Comptes rendus**, réglez la **Distance de compte rendu**, les **Coordonnées** ou le **Cercle de compte rendu**.
   Réglez seulement ce dont vous avez besoin : le reste suit l'appareil.

Le réglage s'applique tout de suite à tous les pilotes de votre camp, même sans fiche enregistrée.
Les avions qui arrivent plus tard le prennent aussi.
Pour l'enlever, cliquez sur **Revenir aux valeurs des avions**.

**Ce réglage est à vous.**
Votre navigateur le retient, pour toutes les campagnes et tous les serveurs.
Les autres contrôleurs ne le voient pas, et rien ne change sur leur carte.

**Quelle valeur l'emporte ?**
Pour chacun des trois réglages, la fiche prend la première valeur qui existe :

1. la valeur réglée à la main sur cette fiche, partagée avec les autres contrôleurs ;
2. votre réglage commun ;
3. la valeur de l'appareil, dans le tableau ci-dessus.

La fiche dit d'où vient chaque valeur : « à la main », « réglage commun » ou « selon l'avion ».
Pour enlever une valeur réglée à la main, cliquez sur la flèche à côté de « à la main ».
La fiche reprend alors votre réglage commun, et le changement vaut pour tous les contrôleurs.

### Quand un pilote respawn ou s'en va {#card-respawn}

**Quand un pilote respawn**, sa fiche de contact pose la question : « Reprendre sa fiche » ou « Repartir de zéro ».
La première réponse vaut pour tous les contrôleurs.
Pour vos notes personnelles, seule votre réponse compte.
Une fiche reprise garde ses valeurs réglées à la main ; le reste suit votre réglage commun.

**Quand un pilote part**, sa fiche de contact reste dans la liste **Pilotes partis**.
Toutes les fiches de contact s'effacent au redémarrage de la mission.

## Identifier un pilote : mode 3 et IDENT {#ident}

Le site lit le transpondeur de chaque pilote dans SRS.

1. Demandez au pilote d'afficher un code en mode 3, par exemple 4201.
2. Passez la souris sur son avion : l'étiquette affiche « M3 4201 ».
3. Demandez-lui d'appuyer sur IDENT.
   Son icône clignote en jaune pendant au moins 5 secondes, et sa fiche de contact affiche « IDENT ».

Si la fiche de contact dit « Transpondeur : éteint ou inconnu », le pilote n'est pas dans SRS, ou son transpondeur est éteint.

## Tracer une zone de contrôle {#control-zones}

Une zone de contrôle est un cercle ou un polygone que vous dessinez : une zone de CAP, un secteur d'attente, un couloir.
Le radar n'a pas besoin d'être allumé.

L'outil **Zones de contrôle** est en bas au milieu de la carte.

**Un cercle :**

1. Cliquez sur **Cercle**.
2. Cliquez sur le centre, puis sur un point du bord.
3. Donnez un nom à la zone.
4. Cliquez sur **Terminer**.

![L'outil Zones de contrôle, en bas de la carte, avec un cercle dessiné et son nom](../assets/img/pilot/map-controller-zones.jpg)

**Un polygone :**

1. Cliquez sur **Polygone**.
2. Cliquez sur chaque sommet, trois au moins.
3. Donnez un nom à la zone.
4. Cliquez sur **Terminer**.

La zone s'affiche en violet, en pointillés, avec son nom.
Les pilotes la voient aussi ; les visiteurs, non.
Sur la carte d'un serveur, un pilote ne voit que les zones de son camp.

**Modifier une zone.**
Cliquez dessus : l'outil, en bas de la carte, dit qui l'a tracée et propose **Renommer**, **Déplacer** et **Supprimer**.
Pour la déplacer, cliquez ensuite sur son nouveau centre.

Une page déjà ouverte ne relit pas les zones toute seule : demandez aux autres de recharger la page s'ils ne voient pas la vôtre.

## Parler aux pilotes {#radio}

1. Cliquez sur le casque, dans les outils de la barre du haut.
2. Cliquez sur **Se connecter**.
3. Réglez une radio, puis cliquez sur **Appliquer**.
4. Maintenez la barre d'espace pour parler.

Le pilote que vous entendez s'entoure d'un halo dans la couleur de la radio qui l'entend, rouge sur la garde (voir [Une couleur par radio](web-radio.md#colours)).
Le casque n'apparaît que si vous avez le droit d'utiliser la radio de ce serveur.

Les réglages, les touches et les limites sont dans [La radio sur le site VEAF](web-radio.md).

## Donner une commande sur la carte {#commands}

1. Faites un clic droit à l'endroit voulu (un appui long sur un écran tactile).
   Le menu « Commandes en ce point » s'ouvre.
2. Choisissez la commande : un fumigène ou une fusée de signalisation, avec sa couleur.
3. Lisez la réponse dans le menu : le message de la mission ou « Fait », sinon la raison du refus.

![Le menu « Commandes en ce point » : fumigènes, fusées de signalisation, notes tactiques et commande VEAF](../assets/img/pilot/map-controller-menu.jpg)

Le champ **Commande VEAF**, en bas du menu, accepte une commande de marqueur, comme sur la carte F10.

Le menu ne s'ouvre pas tant que la règle ou l'outil de repère est actif : appuyez d'abord sur Échap.

Les droits, les limites et ce que les pilotes lisent dans DCS sont dans [Agir dans la mission depuis la carte](../mission-maker/persistent-campaign/site-map.md#actions).

## Laisser une note tactique {#notes}

Une note tactique est une consigne posée sur la carte pour les pilotes de votre camp.
Elle existe sur la carte d'un serveur ; sur une campagne, les [tâches du game master](../mission-maker/persistent-campaign/admin.md#game-master-tasks) la remplacent.

1. Faites un clic droit à l'endroit voulu.
2. Sous **Notes tactiques**, choisissez la sorte : **Attaquer**, **Capturer**, **Ravitailler**, **Défendre** ou **Note libre**.
3. Écrivez le texte, en 200 caractères au plus.
4. Cliquez sur **Enregistrer**.
5. Lisez la réponse : elle dit si la note est aussi sur la carte F10.

Les pilotes de votre camp lisent la note sur la carte F10.
Ils la lisent aussi sur le site, tant qu'ils ont un slot dans ce camp.
Sans slot, un pilote a la carte du camp bleu : il lit donc les notes bleues.
L'IA n'en fait rien : une note « Attaquer » n'envoie personne.

**Si la réponse dit que la note n'est que sur le site**, la mission ne peut pas l'afficher : le serveur est arrêté ou doit être relancé, la mission est trop ancienne, ou une campagne tourne.
La note est quand même enregistrée.
Elle s'affichera sur la carte F10 au prochain démarrage d'une mission récente sur ce théâtre, hors campagne.

**Si la réponse dit que la note n'est pas enregistrée**, vous avez ouvert la page alors qu'aucune mission ne tournait sur le serveur.
Laissez le menu ouvert jusqu'au lancement d'une mission, puis cliquez sur **Autre commande** : votre texte est toujours là.
Cliquez de nouveau sur **Enregistrer**.

**Modifier ou supprimer une note.**
Ouvrez le panneau **Notes**, à droite : le crayon modifie, la corbeille supprime.
Tout contrôleur du camp et tout game master peut le faire, même sur la note d'un autre.
Celui qui modifie une note en devient l'auteur affiché.

![Le panneau Notes : chaque note, son auteur, le crayon pour la modifier et la corbeille pour la supprimer](../assets/img/pilot/map-controller-notes.jpg)

À savoir :

- Une note reste après un redémarrage de la mission, jusqu'à ce que quelqu'un la supprime.
- Une note appartient à un serveur et à un théâtre.
  Si le serveur charge une mission sur une autre carte, la note ne s'affiche plus ; elle revient avec son théâtre.
- Un camp a 50 notes au plus par serveur et par théâtre.
- Les autres pages ouvertes reçoivent une nouvelle note en une dizaine de secondes.

## Voir les armes en vol et les impacts {#weapons}

Deux couches montrent les tirs : **Armes en vol**, sur toutes les cartes, et **Impacts**, sur une campagne seulement.

- **Armes en vol** : chaque missile, bombe ou salve de roquettes, dans la couleur du tireur, avec une courte traînée.
  Le temps réel doit être allumé.
  Un pilote et un contrôleur voient les armes que leur camp a tirées ; le game master voit celles des deux camps.
- **Impacts**, pour le game master seul : le point de chute de chaque arme, dans la couleur du tireur.
  Cette couche vient de la sauvegarde, donc elle a environ une minute de retard.
  Le curseur [Pertes et impacts depuis](../mission-maker/persistent-campaign/site-map.md#losses) ne garde que les plus récents.

Un clic donne le camp, la sorte d'arme et le tireur ; pour un impact, ce qui a été touché et depuis quand.

Une arme d'un mod que le serveur n'a pas n'apparaît jamais en vol, car DCS ne signale pas son tir au serveur.
Quand elle touche quelque chose, son impact apparaît avec le nom « Arme inconnue ».

!!! warning "Un missile ennemi ne s'affiche pas"
    Un pilote et un contrôleur ne voient jamais une arme ennemie, même quand elle les vise.
    Elle trahirait un tireur que personne n'a détecté.

### Sur la carte d'un serveur {#server-weapons-bullseye}

Une mission sans campagne envoie aussi ses armes en vol, le bullseye de chaque camp et sa météo (voir [Le panneau Météo](../mission-maker/persistent-campaign/site-map.md#panels)).

- Vous voyez le bullseye de votre camp ; le game master voit ceux des deux camps.
- Une arme tirée avant que quelqu'un ouvre la carte n'apparaît pas : la mission ne suit les tirs que si quelqu'un regarde.
- La mission suit 100 armes à la fois au plus. Une salve de roquettes compte pour une.
- Il n'y a pas d'impacts.

La couche **Armes en vol** n'est dans la liste des couches que si une arme vole en ce moment.
Pas de couche **Bullseye** ? Soit la mission a été construite avec une version de VMCT trop ancienne, et il faut la reconstruire, soit le serveur fait tourner une campagne : le bullseye est alors sur la carte de la campagne.

## En plus pour le game master {#game-master}

### Voir ce que personne n'a détecté {#undetected}

Sur la carte d'un serveur, vous voyez d'abord les mêmes avions et les mêmes unités que le camp choisi.
Pour voir aussi le reste :

1. Cliquez sur **Personnalisation**, à droite de la liste des profils.
2. Cochez **Unités ennemies non détectées**.

Quand le radar est allumé, un avion que personne n'a détecté s'affiche estompé, et sa fiche radar dit « Non détecté ».
La case se décoche à chaque visite, et chaque fois que vous choisissez un profil.

Sur une campagne, le profil **Maître de jeu** montre tout dès le départ.

Avec ce profil, vous avez toujours en plus :

- tous les aérodromes et tous les espaces aériens ;
- le nom du groupe d'un ennemi, dans la fiche radar ou le panneau qu'un clic ouvre ;
- sur la carte d'un serveur, le carburant, l'armement et le transpondeur des pilotes ennemis.

### Voir ce que voient les autres {#preview}

Choisissez **Contrôleur**, **Pilote** ou **Public** dans la liste **Profil** : la carte montre les unités et les terrains de ce niveau.
Elle n'offre aussi que ses outils et ses commandes : obus éclairants, tir d'artillerie et tâches n'existent qu'avec **Maître de jeu**.
Avec **Pilote** et **Public**, vous n'avez ni fiches de contact, ni tracé de zones, ni écriture de notes, ni choix du camp.
La carte garde le camp que vous aviez choisi, et la barre du haut le donne.
Les pilotes humains des deux camps restent affichés.
Avec **Contrôleur** et **Pilote**, un pilote ennemi n'a ni carburant, ni armement, ni transpondeur, comme pour un vrai pilote.
Avec **Public**, aucun pilote n'en a.
Avec **Contrôleur** et **Pilote**, vous ne voyez que les armes en vol du camp des joueurs, et aucun impact.
L'aperçu garde le temps réel, alors qu'un vrai visiteur ne l'a pas.

### Tirer et donner des tâches {#fires-and-tasks}

Avec le profil **Maître de jeu**, le menu du clic droit a des entrées de plus :

- **Tirs** : **Obus éclairants** et **Tir d'artillerie**, après confirmation ;
- **Tâches**, sur une campagne seulement : attaque, capture, ravitaillement ou défense de la zone la plus proche, et tâche libre (voir [Les tâches du game master](../mission-maker/persistent-campaign/admin.md#game-master-tasks)).

Pour terminer une de vos tâches, cliquez sur son icône : le panneau **Missions** s'ouvre dessus, avec **Supprimer** et **Terminer et payer** (voir [Terminer une tâche depuis la carte](../mission-maker/persistent-campaign/admin.md#close-from-map)).

## Quand quelque chose manque {#trouble}

| Ce que vous voyez | Pourquoi | Que faire |
|---|---|---|
| Pas de parabole à côté du serveur | le serveur n'est ni lancé ni en pause | attendez qu'il soit lancé |
| Pas d'antenne dans la barre du haut | votre compte n'a que la vue publique | connectez-vous, ou vérifiez votre rôle auprès d'un administrateur |
| Pas de liste **Camp** | vous n'êtes ni contrôleur ni game master, ou c'est la carte d'une campagne | demandez le rôle à un administrateur |
| Pas de parabole dans la barre du haut | le temps réel est éteint | cliquez sur l'antenne |
| L'onglet **Fiches**, les fiches de contact, le tracé des zones ou la liste **Camp** ont disparu, sans message | la carte est sur le profil **Pilote** ou **Public** | choisissez **Contrôleur** (ou **Maître de jeu**) dans la liste **Profil** |
| Un champ manque sur la fiche radar | vous l'avez masqué | cliquez sur « Des champs sont masqués », en bas de la fiche |
| Pas de bouton **Radar** à droite | le radar est éteint | cliquez sur la parabole de la barre du haut |
| « Temps réel : cette mission n'envoie rien. » | les scripts VEAF de la mission sont sans doute trop anciens | prévenez l'auteur de la mission |
| « Temps réel : rien reçu de la mission depuis quelques secondes. » | la mission n'envoie plus rien | attendez ; vérifiez que le serveur n'est pas en pause |
| Le réglage commun ne change pas une fiche | une valeur y est réglée à la main | cliquez sur la flèche à côté de « à la main » |
| Pas de fiche de contact pour un avion | c'est un avion de l'IA, ou un pilote de l'autre camp | vérifiez le camp choisi |
| « Cette mission ne dit pas quand elle a démarré… » | la mission est trop ancienne pour les fiches de contact | prévenez l'auteur de la mission |
