# L'enregistrement de la SITAC

Depuis le 19 décembre 2026, la carte du site VEAF (la SITAC) enregistre ce qu'elle montre.
Vous pouvez revenir quelques minutes en arrière pendant le vol, poser une marque sur un moment, garder un passage, et le revoir plus tard avec la radio.
Cette page s'adresse aux pilotes, aux contrôleurs et aux administrateurs.

Un enregistrement de la SITAC garde ce que chaque camp voyait sur la carte, et ce que voyait le game master.
Il garde aussi les zones de contrôle, les notes, les tâches, les fiches de contact et les indicatifs saisis par les contrôleurs.
C'est ce qui manque à un fichier Tacview pour un debriefing : Tacview montre où étaient vraiment les avions, pas ce que chacun en savait.

## La mémoire des deux dernières heures {#memory}

Un administrateur choisit les serveurs enregistrés, un par un.
Sur un serveur enregistré, la SITAC garde en mémoire les **deux dernières heures de vol**.

- La mémoire tourne tant qu'au moins un joueur est sur le serveur.
- Quand plus personne n'est sur le serveur, elle se met en pause : elle ne perd rien, et reprend à la connexion suivante.
- Une pause apparaît comme un trou sur la barre de temps. Le lecteur saute ces trous.
- Au-delà de deux heures de vol, le plus ancien est effacé au fur et à mesure.

La mémoire ne se garde pas toute seule : pour conserver un passage, il faut le sauvegarder (voir [Garder un passage](#keep)).
Un passage sauvegardé devient un **enregistrement**, gardé 30 jours.

La radio SRS de ces serveurs est enregistrée à part, par la passerelle SRS (voir [L'enregistrement des radios](radio-recording.md)).
La SITAC la relit pour la faire entendre avec la carte.

## Qui peut faire quoi {#roles}

| Ce que vous voulez faire | Ce qu'il faut |
|---|---|
| Voir le point rouge « Enregistrement en cours » sur la carte | Rien : tout le monde le voit quand le magnétoscope ou une programmation tourne |
| Revenir en arrière sur la carte, revoir la mémoire | Le rôle « SITAC : regarder la mémoire des deux dernières heures » |
| Garder un passage, démarrer le magnétoscope, programmer, poser une marque, désactiver l'enregistrement | Le rôle « SITAC : enregistrer » |
| Revoir les enregistrements où vous avez volé | Être membre VEAF, avec votre compte du site relié à votre pilote DCS |
| Revoir tous les enregistrements | Le rôle « Replays : voir tous les vols », ou le rôle d'administration ci-dessous |
| Télécharger, importer, supprimer un enregistrement, le garder au-delà de 30 jours | Le rôle « SITAC : administrer les enregistrements » |
| Ouvrir un fichier d'enregistrement depuis votre PC | Rien : avoir le fichier suffit |

Les administrateurs du site ont tous ces droits.
Les rôles se donnent à partir des rôles du Discord VEAF (voir [Pour les administrateurs](#admins)).

Sans l'un de ces deux rôles, la carte ne montre ni la barre de temps ni le bouton « Enregistrement ».
Vous voyez seulement le point rouge, quand un enregistrement est en cours.
Avec le seul rôle « SITAC : enregistrer », vous avez le bouton « Enregistrement » et son panneau, mais pas la barre de temps.

Un enregistrement ne vous est montré que si l'un de vos avions y vole.
Le site le reconnaît par l'identifiant de votre pilote DCS (l'UCID), jamais par le nom.
Si votre compte n'est pas encore relié à votre pilote, la page Replays vous le dit.
Pour le relier, connectez-vous au site avec Discord, puis tapez `/linkme` sur le Discord VEAF : le lien se fait tout seul dans l'heure.

## Revenir en arrière pendant le vol {#timeshift}

Sur la carte d'un serveur enregistré, ou d'une campagne qui tourne sur un tel serveur, une fine barre de temps apparaît en bas.
Elle représente la mémoire ; son bout de droite porte l'indication « DIRECT ».
Il faut le rôle de la mémoire pour la voir.

Pour revenir en arrière :

1. Cliquez sur **−30 s**, ou appuyez sur la flèche gauche du clavier.
   La carte recule de 30 secondes et continue à vitesse normale, en léger différé.
   Un bandeau indique le retard, par exemple « Différé −0:30 ».
2. Pour aller plus loin, cliquez sur la barre, ou faites glisser son curseur.
3. Pour revenir au temps réel, cliquez sur **DIRECT**.

En différé, la barre devient celle du lecteur : lecture et pause, −30 s et +30 s, vitesses ×1, ×2, ×4 et ×8.
À une vitesse supérieure à ×1, la carte rattrape le direct et y revient d'elle-même.

En différé, tout ce que montre la carte est au moment affiché : avions, zones, notes, fiches, radio.
Rien du direct ne s'y mêle.
Vous ne pouvez pas modifier les objets de la SITAC (zones, notes, fiches de contact) tant que vous êtes en différé.

Le radar et ses outils marchent aussi en différé, sur l'image enregistrée : voir [Les outils de la carte](#replay-tools).

## Poser une marque {#marks}

Une marque est un repère sur la barre de temps : un texte court et le nom de son auteur.
Elle sert à retrouver un moment, par exemple « merge avec les MiG » ou « éjection de Zip ».
Il faut le rôle « SITAC : enregistrer ».

Vous pouvez poser une marque de trois façons :

- **Sur la carte**, avec le bouton **Marquer**, à côté du bouton « Enregistrement ».
  En direct, la marque est posée maintenant.
  En différé, elle est posée au moment affiché ; la fenêtre vous indique lequel.
- **Dans le chat de DCS** : `-rec mark <texte>`.
- **Sur Discord** : `/rec mark server:<serveur> text:<texte>`.

Le texte tient en 80 caractères.
Une marque posée maintenant est refusée quand la mémoire est en pause (personne sur le serveur).
Un moment passé de la mémoire peut toujours être marqué, en différé ou dans le lecteur de la mémoire.
La marque est écrite dans la mémoire du serveur, et dans l'enregistrement en cours s'il y en a un.

Sur la barre de temps, survolez une marque pour lire son texte et son auteur.
Un clic sur une marque vous place 30 secondes avant elle.
Le lecteur liste aussi les marques sous la barre.

## La radio rejouée {#radio}

En différé et dans le lecteur, la radio SRS de la période se fait entendre avec la carte.
Vous entendez la radio du camp que montre la carte.
Dans le lecteur, une liste à côté du menu de profil propose « Radio des bleus » et « Radio des rouges ».
Elle suit le camp affiché, et vous pouvez y prendre l'autre camp.
Avec la vue du game master, choisissez-y la radio à écouter.
En différé sur la carte, cette liste n'existe pas : avec la vue du game master, vous gardez la radio du dernier camp affiché, celle des bleus au départ.

Le panneau **Radio enregistrée** règle l'écoute :

- **Effets radio** : filtres, souffle, tonalité FM et clics de début et de fin d'émission, comme dans le client SRS.
- **Gain automatique** : chaque voix revient à un niveau régulier.
- **Volume**.
- **Fréquences de la période** : la liste des fréquences employées, celle qui parle est allumée.

Comme dans la radio en direct, le nom de celui qui parle s'affiche, et son avion s'allume sur la carte.
Au-delà de ×2, la radio est coupée.

Sous la barre de temps, des traits verts montrent où il y a eu de la radio.
Un trait fin est un message isolé et court.
Une bande est un message long, ou plusieurs messages à moins de 15 secondes l'un de l'autre.
Survolez-les pour savoir combien de messages, qui a parlé et sur quelles fréquences.
Un clic vous place 2 secondes avant le début.

## Le bouton « Enregistrement » {#panel}

Le bouton **Enregistrement** est dans la barre du haut de la carte.
Son point est rouge fixe quand la mémoire tourne, et rouge clignotant quand le magnétoscope ou une programmation enregistre.
Un clic ouvre son panneau.

Avec le seul rôle de la mémoire, le panneau montre ce que la mémoire contient, et deux liens : « Revoir la mémoire » et « Enregistrements de la SITAC » (l'onglet SITAC de la page Replays).
Avec le rôle « SITAC : enregistrer », il permet aussi de garder un passage, de piloter le magnétoscope, de programmer, et de désactiver l'enregistrement.

### Garder un passage {#keep}

Le panneau montre la mémoire sur une barre, avec les périodes de vol et les pauses.

1. Faites glisser les poignées **Début** et **Fin** sur la barre.
   Elles ne se posent que sur du vol, jamais dans une pause.
   Le panneau indique la sélection et sa durée de vol.
2. Cliquez sur **Garder la sélection**.

Pour tout garder, cliquez sur **Garder toute la mémoire**.

Vous pouvez aussi choisir le passage en le regardant, dans le lecteur de la mémoire ou en différé sur la carte :

1. Cliquez sur **Marquer le début** au bon moment.
2. Cliquez sur **Marquer la fin**.
3. Cliquez sur **Sauvegarder la sélection**.

Le passage gardé devient un enregistrement, avec la radio de la période.

### Le magnétoscope {#recorder}

Le magnétoscope enregistre à partir de maintenant, jusqu'à ce qu'on l'arrête.

1. Cliquez sur **Démarrer**.
   Pour inclure un passage de la mémoire, cochez « Commencer au début de la sélection ».
   Si vous n'avez pas déplacé les poignées, la sélection est toute la mémoire.
2. Cliquez sur **Arrêter** à la fin. L'enregistrement est sauvegardé.

Le magnétoscope s'arrête seul 30 minutes après que la personne qui l'a démarré a quitté son slot (passée en spectateur ou partie du serveur).
Si elle n'avait pas de slot, ou si son compte n'est pas relié à son pilote, il s'arrête 30 minutes après son démarrage.

### Les programmations {#schedules}

Une programmation démarre et arrête l'enregistrement à heure fixe, comme un réveil.
Les heures sont à l'heure de Paris.

1. Choisissez les jours de la semaine.
2. Choisissez l'heure de début et l'heure de fin.
   Une fin plus tôt que le début tombe le lendemain.
3. Donnez-lui un nom si vous voulez, puis cliquez sur **Programmer**.

Une programmation s'arrête à son heure de fin, qu'il y ait des joueurs ou non.
Pour arrêter celle qui tourne sans la supprimer, cliquez sur **Arrêter jusqu'à la prochaine**.
La corbeille supprime une programmation.

### Désactiver l'enregistrement {#switch}

**Désactiver l'enregistrement** arrête tout sur ce serveur : la mémoire, le magnétoscope et les programmations.
Ce qui était en cours est sauvegardé.
Le bouton **Réactiver l'enregistrement** remet tout en marche.

## Les commandes dans DCS et sur Discord {#commands}

Le bot du serveur pilote l'enregistrement sans ouvrir le site.
Il agit au nom de votre compte du site, avec vos rôles.

Dans le chat de DCS, les commandes du bot commencent par `-` : le `/` reste réservé aux scripts VEAF.

| Dans le chat de DCS | Ce que ça fait |
|---|---|
| `-rec` | L'état : magnétoscope en marche ou arrêté, qui l'a démarré et quand |
| `-rec save <minutes>` | Garde les dernières minutes de vol de la mémoire comme un enregistrement |
| `-rec start` | Démarre le magnétoscope |
| `-rec start <minutes>` | Démarre le magnétoscope en y incluant les dernières minutes de vol de la mémoire |
| `-rec stop` | Arrête le magnétoscope ; l'enregistrement est sauvegardé |
| `-rec mark <texte>` | Pose une marque à votre nom |

Les minutes comptent le temps de vol, sans les pauses.
`-rec save` garde toute la mémoire si elle contient moins de minutes que demandé.
La réponse arrive dans le chat, à vous seul, en quelques secondes.

| Sur Discord | Ce que ça fait |
|---|---|
| `/rec status server:<serveur>` | L'état |
| `/rec save server:<serveur> minutes:<minutes>` | Garde les dernières minutes de vol |
| `/rec start server:<serveur>` | Démarre le magnétoscope ; `minutes:<minutes>` y inclut les dernières minutes de la mémoire |
| `/rec stop server:<serveur>` | Arrête le magnétoscope |
| `/rec mark server:<serveur> text:<texte>` | Pose une marque |

La réponse sur Discord n'est visible que par vous.

L'état est ouvert à tous ; les autres commandes demandent le rôle « SITAC : enregistrer ».
Si votre compte n'est pas relié, la réponse le dit ; pour les commandes autres que l'état, elle dit aussi comment faire.
Jusqu'au 19 décembre 2026, ces commandes s'appelaient `-sitac` et `/sitac` : ces anciens noms ne marchent plus.

## La page Replays {#replays-page}

Pour revoir un vol, tout est sur une seule page du site : **Replays**, <https://www.veaf.org/replays>.
Elle a trois onglets :

- **Tacview** : les fichiers Tacview des serveurs, gardés 14 jours (voir [Les replays Tacview, avec la radio](#tacview)) ;
- **SITAC** : les enregistrements de la carte, gardés 30 jours (voir [Revoir un enregistrement](#player)) ;
- **Par mission** : les deux ensemble, rangés par mission jouée.

La page s'ouvre sur l'onglet que vous avez choisi la dernière fois, sinon sur Tacview, sinon sur le premier onglet auquel vous avez droit.
L'onglet est dans l'adresse : un lien vers `?tab=sitac` ouvre directement l'onglet SITAC.
Chaque onglet garde ses propres droits ; un onglet auquel vous n'avez pas droit n'apparaît pas.

Dans l'onglet **Par mission**, chaque ligne est une mission jouée sur un serveur, avec son fichier Tacview.
Dessous, l'onglet montre les enregistrements de la SITAC faits pendant cette mission, et si leur radio est disponible.
Un enregistrement à cheval sur deux missions apparaît sous les deux.
Passé 14 jours, le fichier Tacview est effacé : ses enregistrements de la SITAC restent, rangés sous le serveur et le jour.

## Revoir un enregistrement {#player}

Les enregistrements sont dans l'onglet **SITAC** de la page Replays : <https://www.veaf.org/replays?tab=sitac>.
L'ancienne adresse, <https://www.veaf.org/sitac/recordings>, mène toujours à cet onglet.
On y arrive aussi par le panneau « Enregistrement » de la carte.

L'onglet liste les enregistrements que vous pouvez voir, avec leur serveur, leur mission, leur durée, leur origine (mémoire, magnétoscope, programmation, import) et leur radio.
Avec le rôle de la mémoire, il montre aussi la mémoire de chaque serveur, avec un bouton **Revoir**.

Cliquez sur la date d'un enregistrement pour l'ouvrir dans le lecteur.
Le lecteur montre la carte telle qu'elle était, avec :

- la barre de temps, la lecture et la pause (aussi avec la barre d'espace), −30 s et +30 s, les vitesses ×1 à ×8 ;
- un bouton pour sauter au vol suivant, après une pause ;
- le menu de profil, comme sur la carte en direct : **Maître de jeu** montre la vue du game master, les autres profils montrent la vue d'un camp, choisi à côté (Bleu ou Rouge), quel que soit le vôtre ;
- les marques, la radio et ses traits sur la barre, comme en différé.

Dans un enregistrement terminé, le rôle « SITAC : enregistrer » permet d'ajouter une marque au moment affiché.

Un enregistrement est gardé 30 jours, puis effacé.
Une punaise dans la liste signale un enregistrement gardé au-delà.

### Les outils de la carte {#replay-tools}

Dans le lecteur et en différé, la carte garde ses outils du direct.
Ils travaillent sur l'image enregistrée, au moment affiché.
Rien n'est envoyé à DCS.

- **Radar** : le bouton du radar l'allume, avec les vecteurs, les étiquettes et les traînées.
  Après un saut sur la barre, les traînées se refont tout de suite, même en pause.
- **Fiche radar** : cliquez sur un avion pour ouvrir sa fiche radar (voir [La fiche radar d'un avion](map-controller.md#contact-sheet)) ; **Suivre** garde la carte centrée sur lui, à toutes les vitesses.
- **Panneau Radar** : la liste des contacts avec leur position bullseye, et l'onglet BRAA.
  Les lignes BRAA se tracent comme en direct.
- **Alertes** : le carburant sous votre seuil (20 % par défaut) et Winchester (plus de missile) passent au rouge.
- **Point de la carte** : cliquez sur un endroit vide pour lire ses coordonnées (latitude et longitude, MGRS, relèvement et distance depuis le bullseye).
  L'élévation du terrain n'est pas donnée : elle se demande à DCS, et rien n'est demandé à DCS sur un moment passé.
- **Météo** et **Pilotes** : ils montrent ce que la mission donnait au moment affiché.
- **Notes et zones** : vous les lisez, sans pouvoir les modifier.
- **Onglet Fiches** : sous le profil Contrôleur ou Maître de jeu, le panneau Radar a son onglet Fiches, pour choisir ce qu'affichent l'étiquette et la fiche radar.
  Ces réglages restent dans votre navigateur.

Sous le profil Contrôleur ou Maître de jeu, la carte montre ce qu'elle montre en direct (fiches de contact, zones, notes), mais sans aucun outil pour les modifier.

## Télécharger, importer, ouvrir un fichier {#files}

Le rôle « SITAC : administrer les enregistrements » ajoute trois boutons à chaque ligne de la liste :

- **Télécharger (zip)** : le fichier de l'enregistrement, avec sa radio ;
- la **punaise** : garder l'enregistrement au-delà de 30 jours, ou le laisser partir ;
- **Supprimer**.

Le bouton **Importer un enregistrement** remet sur le site un zip téléchargé auparavant.
Il apparaît alors dans la liste, pour tous ceux qui ont le droit de le voir.
Le site vérifie le fichier avant de le garder, et refuse un fichier trop gros ou d'un format plus récent que le sien.

Pour regarder un zip chez vous, sans l'importer :

1. Ouvrez l'onglet SITAC de la page Replays, puis cliquez sur **Ouvrir un fichier de mon PC**.
   Sans compte sur le site, allez directement sur <https://www.veaf.org/sitac/recordings/local>.
2. Choisissez le fichier `.zip`, ou déposez-le dans la page.

Votre navigateur lit le fichier lui-même : rien n'est envoyé au site, rien n'y est gardé.
Il n'y faut aucun rôle.

## Les replays Tacview, avec la radio {#tacview}

L'onglet **Tacview** de la page Replays (<https://www.veaf.org/replays?tab=tacview>) donne les fichiers Tacview des serveurs, gardés 14 jours.
Un membre y voit ses propres vols et télécharge son vol seul.
Le rôle « Replays : voir tous les vols » voit tous les enregistrements et télécharge le fichier entier.

Quand la radio du serveur a été enregistrée, et que vous avez le droit d'écouter la radio de ce serveur (voir [La radio sur le site](web-radio.md)), le téléchargement est un zip :

- le fichier Tacview `.acmi` ;
- une piste audio MP3 par camp qui a parlé, `Radio bleus <heure>.mp3` et `Radio rouges <heure>.mp3` ;
- un `LISEZ-MOI.txt` qui explique comment les écouter.

Dans Tacview (Standard ou plus) :

1. Décompressez le zip et ouvrez le `.acmi`.
2. Ouvrez le menu Analysis, puis Media 1, et choisissez une piste `.mp3`.
   Prenez Media 2 pour l'autre camp.

La piste se cale seule sur l'heure écrite dans son nom : l'heure de la mission dans DCS.
Windows lit le MP3 tel quel : aucun pack de codecs à installer.

Un vol apparaît dans l'onglet Tacview à la fin de la mission, quand le serveur la redémarre.
Il n'apparaît pas quand vous quittez le serveur : DCS écrit le fichier Tacview à la fin de la mission.

## Pour les administrateurs {#admins}

### Enregistrer un serveur {#enable}

1. Ouvrez l'administration du site, page **Serveurs**.
2. Modifiez le serveur et cochez **Enregistrer la SITAC de ce serveur**.

Le serveur doit aussi avoir son « Nom côté DCSServerBot » : les commandes `-rec` et `/rec` le retrouvent par ce nom.
Pour entendre la radio dans le lecteur, la passerelle SRS doit enregistrer ce serveur (voir [L'enregistrement des radios](radio-recording.md#admins)).

### Donner les rôles {#grant-roles}

Les rôles se donnent à partir des rôles du Discord VEAF.

1. Ouvrez l'administration du site, page **Rôles Discord**.
2. Choisissez le **Rôle Discord** dans la liste.
3. Choisissez le **Rôle du site** :
   - « SITAC : enregistrer (garder la mémoire, magnétoscope, programmations, désactiver) » ;
   - « SITAC : regarder la mémoire des deux dernières heures » ;
   - « SITAC : administrer les enregistrements (exporter, importer, supprimer) » ;
   - « Replays : voir tous les vols et télécharger les fichiers entiers (un membre ne voit que les siens) ».
4. Cliquez sur **Ajouter**.

Pour une seule personne, la page **Utilisateurs** donne les mêmes rôles à la main.

Les trois rôles de la SITAC sont indépendants.
Pour enregistrer en voyant ce qu'on garde, donnez à la fois « enregistrer » et « regarder la mémoire ».
