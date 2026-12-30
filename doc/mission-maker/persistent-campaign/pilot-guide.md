# Guide du pilote d'une campagne persistante

> Cette page dit ce que vous voyez et ce que vous pouvez faire quand vous volez dans une campagne persistante.
> Elle s'adresse aux pilotes, pas aux mission makers.
> Les prix et les délais sont ceux par défaut : un serveur peut les régler autrement.

## Rejoindre {#join}

- **Dans DCS** : Multijoueur, cherchez « VEAF » et prenez le serveur de la campagne. Pour la campagne « Bouclier de l'Oronte », c'est **VEAF (www.veaf.org) [fr] - Campagne**.
- **La radio** : SRS est obligatoire, et la connexion se fait toute seule en entrant sur le serveur.
- **La carte** : [veaf.org/campaign](https://www.veaf.org/campaign), à jour en permanence, sans compte.
- **Un bug, une idée** : le forum de la campagne sur le Discord VEAF. Un fil par sujet, avec l'heure et ce que vous faisiez.
- **Quand** : à toute heure. Le serveur se met en pause quand il n'y a personne, et la campagne reprend où elle en était.

## Ce que vous voyez {#what-you-see}

- **La carte F10** montre chaque zone en cercle de la couleur de son camp, avec son nom, son numéro de waypoint et l'état de sa garnison, et les liaisons entre zones. Le territoire est teinté par camp, et le front se lit entre les deux couleurs.
- **Une garnison ennemie est « inconnue »** tant qu'elle n'a pas été reconnue : un survol bas, un drone, une équipe espion, ou du renseignement acheté.
  La reconnaissance a deux niveaux, qui durent chacun le temps du renseignement.
  Le renseignement acheté et l'équipe espion rendent la zone **renseignée** : on connaît sa garnison et sa composition, mais pas la place de chaque unité.
  Un survol bas, une nacelle de désignation, un drone ou un JTAC rendent la zone **détectée** : chaque unité apparaît sur la carte du site, à sa [dernière position connue](site-map.md#ground-contacts).
  Une unité ennemie (garnison ou convoi) qu'un radar de votre camp voit est aussi **détectée**, quel que soit le niveau de sa zone : AWACS, EWR, SAM, navire ou avion piloté par l'IA, et ce qu'ils reçoivent en datalink.
  La vue d'un pilote et le radar d'un joueur ne comptent pas.
  Un convoi ennemi annoncé est renseigné : on connaît son axe, pas ses véhicules.
  Passez à moins de 3 km d'un de ses véhicules, à moins de 1 500 m du sol : le convoi est **détecté** pendant 10 minutes.
  Tous ses véhicules apparaissent sur la carte du site et y bougent.
  Un nouveau passage relance les 10 minutes.
- **Chaque annonce dit qui parle** : « Commandement bleu » ou « Commandement rouge » pour ce que fait un camp, « Renseignement » pour ce qu'on apprend de l'ennemi : un convoi qui part, un raid qui arrive.
- **Une colonne ennemie n'est annoncée qu'une fois, à son départ.**
  En prenant un slot, vous recevez la liste des colonnes ennemies déjà signalées et encore en route : assaut ou ravitaillement, d'où, vers où, à combien de kilomètres de leur cible.
  Et quand une colonne d'assaut arrive à 15 km de sa cible, tout votre camp est prévenu une fois.
- **Le dossier de théâtre** et la **planchette** donnent la situation du jour, le réseau, l'ennemi, vos moyens et la radio.

## Le menu F10 {#f10-menu}

F10 → Autres → VEAF → **Campagne** donne :

| Entrée | Ce qu'elle fait |
|---|---|
| Situation | l'état de la campagne : zones, stock, production |
| Crédits | votre solde, celui de la coalition |
| Mes gains | vos propres chiffres : session, à bord, campagne, tableau de chasse |
| Tâches | trois tâches à la fois, marquées sur la carte, puis les convois ennemis connus |
| Renseignement | la composition des zones ennemies reconnues |
| Boutique | les achats (voir plus bas) |
| Assauts | un convoi d'assaut payant |
| Réseau d'approvisionnement | votre stock, votre production, le délai de chacune de vos zones |
| Entrepôt | charger et décharger de l'armement |

Les commandes marquées « (admin) » viennent en dernier : elles sont réservées aux administrateurs.

## Gagner des crédits {#credits}

La coalition a **un seul compte**, sauvegardé avec la campagne : 500 crédits au départ.
Vous en gagnez en détruisant, en prenant, en livrant :

| Gain | Crédits |
|---|---|
| une unité au sol détruite | 10 |
| un SAM détruit | 30 |
| un avion ou un hélicoptère abattu | 50 |
| un bâtiment d'une zone ennemie détruit (usine, dépôt) | 100 |
| un pilote éjecté ramené au MASH | 200 |
| une zone prise | 200 |
| une livraison dans une zone amie | 100 |
| une tâche accomplie | 200 à 400 |

**La moitié d'une victoire n'est acquise qu'à l'atterrissage.** Elle est gardée à bord jusqu'à ce que vous vous posiez sur un aérodrome, une FARP ou un porte-avions ami, et perdue si vous vous éjectez ou mourez avant.

**Mes gains** (F10 → Autres → VEAF → Campagne → Mes gains) vous montre vos chiffres, à vous seul :

- **Cette session** : ce que vous avez gagné, par raison.
- **À bord** : la part de vos victoires que votre appareil garde jusqu'à l'atterrissage.
- **Campagne** : votre total depuis le début, et votre rang parmi les pilotes.
- **Tableau de chasse** : vos victoires par catégorie, vos livraisons d'armement, vos morts.
- **L'équipe** : ce que les prises, les tâches et les ravitaillements ont rapporté à tout le camp pendant la session.

## La boutique {#shop}

F10 → Autres → VEAF → Campagne → **Boutique**. Chaque article donne la liste des zones où il s'applique, et un achat refusé ne coûte rien.

| Article | Effet | Prix |
|---|---|---|
| Drone JTAC | un MQ-9 au-dessus d'une zone ennemie, qui désigne au laser (code 1688) ; la zone est aussi reconnue | 300 |
| Éclairage | des fusées éclairantes au-dessus d'une zone | 50 |
| Fumigènes sur cibles | de la fumée rouge sur trois unités d'une zone ennemie | 50 |
| Renseignement | la composition d'une zone ennemie pour une heure | 150 |
| CAP amie | une CAP de votre camp au-dessus d'une de vos zones | 400 |
| BARCAP | une CAP devant une zone ennemie, hors de portée de ses défenses, pour couvrir ceux qui vont la frapper | 400 |
| Hélico de capture | un hélicoptère qui va prendre une zone neutre | 250 |
| Hélico de ravitaillement | un hélicoptère qui va ravitailler une de vos zones abîmées | 200 |
| Raid de bombardiers escorté | BARCAP, SEAD et bombardier sur une zone ennemie, ses bâtiments d'abord | 1300 |
| Raid de bombardiers sans escorte | le bombardier seul sur une zone ennemie | 600 |
| Vol CAS | un vol d'attaque qui frappe les unités au sol d'une zone ennemie, puis rentre | 500 |
| Vol SEAD | un vol qui frappe la défense antiaérienne d'une zone ennemie, puis rentre | 600 |
| Escorte de mon groupe | deux chasseurs pour votre groupe, au-dessus de l'aérodrome le plus proche | 300 |
| Ravitailleur | un ravitailleur (perche ou panier) remis en l'air hors de portée des défenses | 300 |

Un seul vol CAS et un seul vol SEAD sont en l'air à la fois.
Si l'avion acheté (le bombardier d'un raid, la CAP, la frappe) n'a pas décollé 10 minutes après son apparition, il est retiré et le camp récupère ses crédits : un message le dit.
Un hélico de capture ou de ravitaillement acheté qui est perdu avant d'avoir fait 5 km depuis son départ rend aussi ses crédits ; abattu plus loin, il ne rend rien.
Un achat refusé dit toujours pourquoi, et rien n'est débité.
Le **convoi d'assaut** (300) s'achète ailleurs : F10 → Autres → VEAF → Campagne → Assauts, ouvert à tous les pilotes du camp des joueurs.

**Renforcer une zone.** Boutique → Renforcer une zone → une de vos zones : un groupe acheté (Hawk, NASAMS, IRIS-T, Patriot, Avenger, Rapier, Gepard, infanterie, blindés) rejoint la garnison de la zone.
Une zone tient 2 renforts achetés au plus.
Voir [Renforcer une zone](../PERSISTENT_CAMPAIGN.md#upgrades).

## Les tâches {#tasks}

Trois tâches à la fois, tirées de la situation et renouvelées toutes les 5 minutes, chacune marquée sur la carte :

| Tâche | Accomplie quand | Récompense |
|---|---|---|
| Attaquer la zone ennemie la plus faible du front | elle n'est plus à l'ennemi | 300 |
| Prendre une zone neutre qui vous borde | elle est à vous | 300 |
| Ravitailler votre zone la plus abîmée | elle est au complet | 200 |
| Supériorité aérienne | 2 aéronefs abattus | 200 |
| Intercepter les bombardiers ennemis en route | le bombardier est abattu | 400 |

Une tâche dont la cible est passée à l'ennemi est retirée, sans récompense.

Deux autres tâches peuvent s'ajouter, chacune avec un marqueur qui suit le convoi :

- **Escorter un convoi d'assaut** : dans les campagnes qui le prévoient, nos convois partent d'eux-mêmes attaquer l'ennemi ; 300 crédits quand la zone est prise.
- **Soutenir un convoi attaqué** : un de nos convois est sous le feu pendant que vous volez ; 200 crédits s'il s'en sort, 150 crédits perdus s'il est détruit.

Quand vous attaquez une zone ennemie, un drone JTAC peut aussi vous rejoindre pour une demi-heure : le message donne son code laser.

Le game master peut poster d'autres tâches, en plus de ces trois : défendre une de vos zones, ou une tâche libre, un ordre écrit sur un groupe ou en un point.
Leur ordre s'affiche dans le menu F10 « Tâches » et sur la carte.

Sous les tâches, le menu liste les convois ennemis annoncés : départ, arrivée, distance restante.
Pour un convoi détecté, il donne aussi ses véhicules, sa position (bullseye et MGRS) et le temps de détection restant après un survol.

## Prendre et tenir une zone {#capture}

Quand la garnison d'une zone est détruite, elle devient neutre.
Pour la prendre, tenez le terrain **sans ennemi dans la zone** :

- **2 minutes** avec des troupes CTLD (une caisse ou des troupes déposées dans la zone), un convoi, un groupe `_spawn`, un véhicule Combined Arms, ou un hélicoptère posé avec d'autres unités au sol ;
- **10 minutes** avec des hélicoptères posés seuls, qui n'y laissent qu'une petite garnison.

Tous les hélicoptères comptent, pas seulement ceux de transport : un Apache, une Gazelle ou un Ka-50 posé tient la zone comme un Huey. En vol, ils ne comptent pas.
La carte F10 montre le temps qui reste avant la prise.

## Ravitailler {#resupply}

Vous ravitaillez une zone amie abîmée avec :

- une **caisse « Zone supplies »** posée dans la zone ;
- des **troupes CTLD** déposées dans la zone (sauf l'équipe espion et les équipes JTAC) ;
- un **hélicoptère de ravitaillement** posé ;
- ou l'achat « Hélico de ravitaillement » à la boutique.

Ces livraisons agissent tout de suite, sans attendre le réseau, et rapportent 100 crédits.
Elles obéissent à la même règle que l'IA : une zone sous le feu, avec un convoi d'assaut ennemi à moins de 5 km ou un véhicule ennemi dedans, ne reçoit rien.
Les détails, avec les délais, sont dans [Ravitaillement et reconstruction](supply.md).

**Pour une usine** : un bâtiment détruit ne se reconstruit pas avant 30 minutes, quoi que fasse l'ennemi. Passé ce délai, une livraison en reconstruit un à la fois.

## Détruire ce qui fait vivre l'ennemi {#hit-the-enemy}

- **Les usines.** Détruire leurs bâtiments, à la bombe ou avec les sapeurs, prive l'ennemi de production. Il engage moins de convois, de renforts et de garnisons.
- **Les bases aériennes.** Tout ce que l'ennemi fait voler (CAP, frappes, SEAD, raids, hélicoptères) se paie sur ce que produisent ses bases aériennes. Prenez-les ou détruisez leurs bâtiments : son ciel se vide. À court d'avions, il replie sa chasse au-dessus d'une seule base, et laisse le reste du front sans couverture.
- **Les sapeurs.** Déposez le groupe CTLD « Sappers » à moins de 5 km des bâtiments d'une usine ennemie : il y marche, pose ses charges, et elles sautent 2 minutes plus tard. Chaque bâtiment détruit rapporte 100 crédits.
- **Les convois.** Un convoi ennemi est annoncé à son départ, avec son axe sur la carte : c'est une cible. Détruit en route, il ne ravitaille rien.
- **Les hélicoptères de ravitaillement et de capture ennemis** sont annoncés aussi : interceptez-les. Quand l'un d'eux reconstruit un bâtiment d'usine, l'annonce « Renseignement » vous le dit à son arrivée.
- **Les raids de bombardiers** sont annoncés. Tout décolle de la piste. La SEAD part la première et tire tous ses missiles antiradar d'une salve, le bombardier la suit, puis repart par l'axe dégagé : c'est votre fenêtre d'interception.

## Transporter de l'armement {#warehouse}

En hélicoptère ou en avion de transport :

1. Posé sur un aérodrome de votre camp : F10 → Autres → VEAF → Campagne → Entrepôt → **Charger de l'armement**.
2. Posé sur un **autre** aérodrome de votre camp : **Décharger l'armement** dépose ce qui est à bord et rapporte 50 crédits.
3. **Armement à bord** dit ce que vous transportez.

Le chargement est perdu avec l'appareil et avec le serveur.

## Ce qui est interdit {#reserved}

Certaines commandes seraient de la triche dans une campagne persistante : `-shell`, `-destroy`, `_teleport`, `-zonestart`, `-send`, `-light` et leurs semblables sont réservées aux administrateurs, et `-cas` est désactivée.
Le reste (fumigènes, signaux, points nommés, balises) garde son niveau habituel.
Voir [Les commandes réservées](../PERSISTENT_CAMPAIGN.md#reserved-commands).

## La carte du site {#site-map}

[veaf.org/campaign](https://www.veaf.org/campaign) montre la campagne : zones, front, convois, joueurs en vol, ravitailleurs et AWACS, missions, pilotes éjectés et classement.
Elle donne aussi une règle (distance, cap et temps de vol), des repères à vous, et les coordonnées des objets qu'on clique.
La bulle d'un aérodrome donne sa météo comme l'ATIS : vent, QNH et QFE, piste en service, nuages.
Le panneau **Météo** donne celle de la mission.
Elle se met à jour avec la sauvegarde de la campagne, environ une fois par minute.

Tout est décrit dans [La carte sur veaf.org](site-map.md).
Pour écouter et parler sur SRS depuis le site, voir [La radio sur le site](../../pilot/web-radio.md).
