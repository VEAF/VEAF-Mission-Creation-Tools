# La radio sur le site VEAF

Le site VEAF sait écouter et parler sur SRS, depuis le navigateur, sans DCS ni client SRS.
On s'en sert pour suivre ce qui se dit sur un serveur, pour tenir une fréquence depuis le sol (contrôleur, game master), ou pour envoyer un message lu par une voix de synthèse.
Les pilotes en vol vous entendent sur leur radio SRS, comme n'importe quel autre joueur.

Les captures d'écran montrent une mission de démonstration : les pilotes et les fréquences sont inventés.

## Ce qu'il faut {#requirements}

- **Un compte sur le site, connecté.** Sans compte, la page vous invite à vous inscrire sur le site pour les serveurs publics, et à rejoindre la VEAF pour les serveurs privés.
- **Le droit d'utiliser la radio de ce serveur.** C'est le serveur DCS qui décide, comme en jeu :
  - sur un serveur **privé** (il a un mot de passe), les cadets et les membres VEAF écoutent et parlent ;
  - sur un serveur **public**, tout compte connecté écoute et parle.

  Un administrateur du site peut ouvrir tous les serveurs à un invité, à la main ou à partir de ses rôles sur le Discord VEAF : rôle « écouter » seul, ou « écouter et parler ».
  La page ne liste que les serveurs que vous pouvez écouter ; quand un serveur privé n'y est pas, elle vous invite à rejoindre la VEAF.
  Sur un serveur où vous n'avez pas le droit de parler, le formulaire de message ne le propose pas, et la radio en direct n'a pas de bouton pour parler.
  Un administrateur peut aussi vous bannir de la radio : vous gardez l'écoute, vous perdez la parole.
- **Un navigateur récent.** La page vérifie elle-même que le navigateur sait faire de la radio en direct ; sinon elle le dit et conseille un Chrome, Edge ou Firefox récent.
- **Un micro, pour parler seulement.** Écouter n'en demande pas.
  Le navigateur demande l'accès au micro à la première émission, pas à la connexion.
  Cette première pression n'émet pas : autorisez le micro, puis appuyez de nouveau pour parler.
  S'il est refusé, la page affiche « Le micro n'est pas accessible : autorisez-le dans le navigateur. » : autorisez le micro pour veaf.org dans les réglages du navigateur, puis réessayez.
- **Un serveur DCS démarré, avec un serveur SRS connu du site.**

## Où la trouver {#where}

La radio a deux entrées, qui partagent la même connexion :

- **la page Message radio** (<https://www.veaf.org/radio>), par le menu du site, ou par l'icône d'antenne à côté d'un serveur sur la page des serveurs ;
- **le casque de la carte du site**, campagne ou serveur, dans les outils de la barre du haut (voir [La radio depuis la carte](#map-radio)).

![La page Message radio : le formulaire de message en haut, la radio en direct en bas](../assets/img/pilot/web-radio-page.jpg)

L'entrée du menu et l'icône d'antenne ne s'affichent que si vous avez le droit de parler.
Avec le rôle « écouter » seul, ou banni de la radio, ouvrez directement <https://www.veaf.org/radio>, ou passez par le casque de la carte.

La connexion reste ouverte quand on passe de la page radio à la carte, et inversement.
Elle se ferme dès qu'on va sur une autre page du site.

## Se connecter et écouter {#listen}

1. Sur la page Message radio, choisissez le serveur DCS dans la liste **Serveur DCS**.
2. Dans le cadre **Radio en direct**, cliquez sur **Se connecter**.
3. Choisissez la **Coalition** sous laquelle vous apparaissez dans SRS : Bleu, Rouge ou Neutre.
4. Réglez la radio : tapez la fréquence en MHz et choisissez AM ou FM, ou prenez un canal dans la liste **Canal**.
   **Ajouter une radio** en ajoute une autre, jusqu'à dix.
5. Cliquez sur **Appliquer**.

Vous entendez alors les fréquences réglées.
Le nom de celui qui parle s'affiche sous la radio, qui s'encadre de sa couleur pendant son émission (rouge sur la garde).

![La radio en direct connectée à Public 1, avec deux radios réglées : Pilote 1 parle sur la radio 1, encadrée en vert](../assets/img/pilot/web-radio-connected.png)

Dans SRS, les pilotes vous voient sous l'indicatif **WEB** suivi de votre pseudo du site.

**La liste Canal** propose :

- les canaux que la mission publie pour la coalition choisie, rangés par rubrique (patrouilles, soutien, aérodromes…) ;
- la fréquence VHF de chaque aérodrome, telle que DCS la donne.

![La liste Canal ouverte : aérodromes, soutien, JTAC, patrouilles, puis les fréquences VHF des aérodromes](../assets/img/pilot/web-radio-channels.png)

Une mission qui ne publie aucun canal laisse seulement les aérodromes et la saisie à la main.
Le nom du canal s'affiche au-dessus de la radio ; « Manuel » veut dire que la fréquence n'est pas celle d'un canal.

**Toute modification demande Appliquer.**
Tant qu'elle n'est pas appliquée, on ne peut ni parler ni envoyer de message sur la radio modifiée.

### Une couleur par radio {#colours}

Chaque radio a sa couleur, dans la pastille ronde à côté de « Radio 1 », « Radio 2 »…
Au départ, la radio 1 est verte, la radio 2 orange, la radio 3 violette, et ainsi de suite.
Pour en changer, cliquez sur la pastille, puis sur une des dix couleurs : elle change tout de suite, sans **Appliquer**.

La couleur sert à savoir quelle radio entend qui :

- la radio qui reçoit s'encadre de sa couleur, et le nom de celui qui parle s'écrit dans cette couleur ;
- sur la carte, le pilote qui parle s'entoure d'un halo de la même couleur (voir [La radio depuis la carte](#map-radio)).

La palette n'a ni rouge ni bleu : ce sont les couleurs des camps, et le rouge est celui de la garde.
Un pilote entendu sur la garde reste en rouge, quelle que soit la radio.

Le navigateur retient la couleur de chaque radio.
Retirer une radio fait remonter les suivantes avec leur couleur et leur touche.

## Les réglages d'écoute {#audio}

| Réglage | Effet |
|---|---|
| Effets radio | les filtres, le souffle et les clics de début et de fin d'émission, comme dans le client SRS |
| Gain automatique | ramène chaque voix à un niveau régulier, comme le client SRS |
| Annulation d'écho (haut-parleurs) | retire du micro le son des haut-parleurs ; inutile au casque, coupée par défaut |
| Volume, G / D | le volume de chaque radio et sa place entre l'oreille gauche et l'oreille droite |

Le navigateur retient les trois cases (effets, gain, écho) ; le volume et la place gauche-droite ne sont pas retenus d'une visite à l'autre.

## Parler {#talk}

Il y a trois façons de parler sur une radio :

- maintenir le bouton **Parler** de la radio ;
- maintenir la **touche pour parler** (push-to-talk), qui émet sur la radio choisie ;
- maintenir la **touche d'une radio**, si vous lui en avez donné une, qui émet sur cette radio.

![Une radio : son rond de choix, sa pastille de couleur, le bouton « touche », les boutons Parler et Synthèse, le volume et la place gauche-droite](../assets/img/pilot/web-radio-talk.png)

La radio choisie est celle dont le rond est coché devant « Radio 1 », « Radio 2 »…
Les touches **1** à **9** et **0** choisissent les radios 1 à 10, comme dans SRS.

**La touche pour parler** est la barre d'espace, au départ.
Pour en prendre une autre, cliquez sur **Changer** à côté de « Touche pour parler », puis appuyez sur la touche voulue.
Échap annule.
Les chiffres, Échap, Tab et la touche Windows ne peuvent pas servir.
Le navigateur retient votre touche.

**Une touche par radio.** Chaque radio peut aussi avoir sa propre touche, en plus de la touche pour parler.
Cliquez sur le bouton **touche** à côté de « Radio 2 », puis appuyez sur la touche voulue.
Tant que vous la tenez, elle émet sur la radio 2, même si une autre radio est choisie, et la radio choisie ne change pas.
La croix à côté de la touche la retire.
Une touche n'a qu'un rôle : touche pour parler, ou touche d'une seule radio.
Une touche déjà prise est refusée, avec son rôle.
Si vous tenez deux touches en même temps, la première émet ; la seconde ne fait rien.
Le navigateur retient les touches de chaque radio.

Les touches marchent même quand le panneau radio de la carte est fermé.
Elles ne font rien pendant la saisie dans un champ de texte.

!!! warning "La touche ne marche que dans la fenêtre du site"
    Le navigateur ne reçoit les touches que quand sa fenêtre est au premier plan.
    Si vous êtes dans DCS, la touche pour parler du site ne fait rien.
    En vol, gardez votre client SRS habituel : la radio du site sert à ceux qui ne sont pas dans le cockpit.

Quitter la fenêtre du navigateur pendant une émission la coupe.

**Simultané.**
Cochez **Simultané** sur une radio pour qu'elle émette aussi quand une autre parle, comme l'émission simultanée de SRS.
Une même émission part sur 4 fréquences au plus : la radio choisie et 3 radios en simultané.

**Veille garde.**
Cochez **Veille garde** pour entendre aussi la garde de la bande : 243,0 sur une radio UHF, 121,5 sur une radio VHF.
Ce qui arrive sur la garde s'affiche en rouge.
Il n'y a pas de veille de garde en FM.
Parler sur la garde est réservé aux administrateurs.

**Durée.**
Une émission est coupée au bout d'une durée maximale, rappelée sous les radios.
Le nombre d'émissions par minute est aussi limité, sauf pour les administrateurs ; au-delà, la page affiche « Trop d'émissions en une minute, patientez un peu. ».

**Enregistrement.**
Sur un serveur qui enregistre ses radios, ce que vous dites depuis le site est enregistré aussi, comme la voix des pilotes : voir [L'enregistrement des radios](radio-recording.md).

## Suivre un pilote {#follow}

La liste **Suivre un pilote** donne les pilotes connectés à SRS, rangés en Bleus, Rouges et Autres.
Choisissez un pilote : vos radios prennent ses fréquences, et suivent ses changements de fréquence.
La coalition passe sur la sienne.

Changer une radio à la main arrête le suivi ; le bouton **Ne plus suivre** aussi.
Si le pilote quitte SRS, le suivi s'arrête et la page le dit.

## Envoyer un message en synthèse vocale {#tts}

Deux formulaires envoient un texte lu par une voix de synthèse :

- **le formulaire du haut de la page Message radio** : un serveur DCS, une ou plusieurs fréquences (10 au plus), une coalition, le texte (1 000 caractères au plus) et la voix ;
- **le bouton Synthèse de chaque radio**, une fois connecté : il envoie le texte sur la fréquence de cette radio.

Chaque message est journalisé avec son auteur.
Le nombre de messages par minute est limité de la même façon ; au-delà, la page affiche « Trop de messages, réessayez dans une minute. ».
L'option « Émettre aussi sur la garde » est réservée aux administrateurs.

## La radio depuis la carte {#map-radio}

Sur la [carte du site](../mission-maker/persistent-campaign/site-map.md), le casque des outils ouvre la radio du **serveur de la carte**, qu'il fasse tourner une campagne ou une autre mission.

1. Cliquez sur le casque.
2. Cliquez sur **Se connecter**.
3. Réglez les radios comme sur la page radio, puis **Appliquer**.

![La radio ouverte par le casque de la carte : le pilote qui parle sur la radio 1 a un halo vert sur la carte](../assets/img/pilot/web-radio-map.jpg)

Le panneau se ferme et se rouvre sans couper la radio.
Une pastille sur le casque montre l'état : verte quand la radio est connectée, rouge pendant que vous émettez.
Si la radio écoute déjà un autre serveur (choisi sur la page radio), le panneau propose de passer sur celui de la carte.

**Le pilote qui parle.**
Tant que la radio écoute le serveur de la carte, le pilote qu'elle entend a un halo et un micro sur la carte, dans la couleur de la radio (voir [Une couleur par radio](#colours)), rouge sur la garde.
Entendu sur deux radios, il a deux anneaux, un par couleur, celle de la radio au plus petit numéro à l'intérieur.
Seules les fréquences réglées sont entendues ; le nom SRS doit être celui du pilote dans DCS.

**Le bouton Radio d'un objet de la carte.**
Tant que la radio écoute le serveur de la carte, le panneau de coordonnées de certains objets offre un bouton **Radio**.
Sur la carte temps réel d'un serveur, seuls les avions des joueurs en ont un.

| Objet cliqué | Bouton | Ce qu'il fait |
|---|---|---|
| un aérodrome | Radio : VHF de cet aérodrome | règle la radio choisie sur la fréquence VHF de l'aérodrome |
| l'avion d'un joueur | Radio : suivre ce pilote | suit ce pilote dans SRS (voir [Suivre un pilote](#follow)) ; s'il n'est pas dans SRS, règle la radio choisie sur l'UHF de sa patrouille |
| un ravitailleur ou un AWACS | Radio : sa fréquence | règle la radio choisie sur la fréquence de cet appareil |

Le bouton règle la radio tout de suite, sans Appliquer, si les radios ajoutées ont déjà été appliquées.
Pendant une émission, il est refusé.
Un message dit ce qui a été fait, ou pourquoi rien n'a été fait : par exemple, pas de fréquence VHF connue pour cet aérodrome, ou un pilote absent de SRS dont la mission ne publie pas le canal de patrouille.
L'UHF de patrouille d'un pilote absent de SRS n'est trouvée qu'avec le [temps réel de la carte](../mission-maker/persistent-campaign/site-map.md#realtime) allumé : sans lui, la carte ne connaît pas le nom de son avion.

## Les limites {#limits}

- **Une session par personne.** Ouvrir la radio dans un second onglet ferme la première (« La radio a été ouverte dans un autre onglet. »).
- **Des places limitées.** Le nombre d'auditeurs est borné, par serveur et au total ; au-delà, la page répond « Trop d'auditeurs sur la radio en direct : réessayez plus tard. ».
- **Dix radios au plus.**
- **Une session dure 2 heures au plus** ; la page se reconnecte alors d'elle-même.
- **Pas d'écoute hors des pages radio** : changer de page sur le site coupe la radio, sauf entre la page Message radio et la carte.
- **La page radio est en français seulement**, même quand la carte est en anglais.
- **Une exclusion de la radio** coupe tout de suite la session en cours.
  Un rôle retiré ne prend effet qu'à la reconnexion suivante, au plus tard 2 heures après.
