# Comment fonctionne une campagne persistante

> Cette page explique ce que la campagne fait pendant qu'on vole, mécanisme par mécanisme.
> Elle donne le principe et les valeurs par défaut qui comptent.
> Chaque mécanisme renvoie à la [référence](../PERSISTENT_CAMPAIGN.md) pour ses clés.
> Les valeurs par défaut sont celles du code ; elles se règlent dans le bloc `dynamic:` de `campaign.yaml`.

## Les zones et leur camp {#zones}

Une campagne est un réseau de **zones** : aérodromes, avant-postes, usines, dépôts.
Chaque zone a un camp (bleu, rouge ou neutre), une garnison, et des liaisons avec ses voisines.

- Une zone dont la garnison est détruite devient **neutre**. Elle ne change jamais de camp d'un coup.
- On prend une zone neutre en y tenant le terrain : unités au sol d'un seul camp, sans ennemi dans la zone.
  Le temps de prise est de `capture_seconds` (120 s). Avec des hélicoptères posés seuls, il est de `helicopter_capture_seconds` (600 s), et la garnison reste symbolique.
- En ère moderne, chaque garnison rouge tirée au sort compte un Tor M2 ou un Pantsir S1 (`garrison.point_defense`), avant-postes compris.
- La nouvelle garnison apparaît aussitôt, et un aérodrome pris passe au camp du preneur, avec ses slots.
- Les véhicules d'une garnison se déplacent dans leur zone de temps en temps, par pelotons, et se dispersent quand on les attaque. L'infanterie, la défense sol-air et les bâtiments restent en place.
- Un pilote éjecté n'est l'ennemi de personne : il ne tient ni ne conteste une zone, et n'arrête aucun convoi.

Le détail est dans [Ce que voient les joueurs](../PERSISTENT_CAMPAIGN.md#players).

## Le sommeil et le réveil {#dormancy}

Loin des joueurs, une zone n'a aucune unité dans le monde : sa garnison n'est qu'une ligne de la sauvegarde, avec ses pertes.
Cela garde le serveur léger.
Elle réapparaît exactement comme elle était.

| Ce qui réveille une zone | Distance |
|---|---|
| Elle est proche de la ligne de front, reliée à une zone d'un autre camp, ou visée par une sortie | toujours éveillée (`front_depth`, 40 km) |
| Un avion de joueur ennemi | 60 km (`wake_radius`), ou la portée de sa défense plus 20 km si elle va plus loin |
| Un avion ennemi en vol, IA comprise | la portée de sa défense antiaérienne plus 20 km |
| Un groupe au sol ennemi qui n'est pas une garnison | 10 km (`ground_wake_radius`) |
| Un joueur de son camp, posé ou en vol bas (moins de 300 m du sol) et lent (moins de 150 km/h) | 5 km (`friendly_wake_radius`) : un hélicoptère qui vient charger trouve sa base gardée |

Une zone se rendort quand personne n'est venu depuis 10 minutes (`sleep_seconds`), sauf près du front.
Au plus 12 zones de l'arrière sont éveillées à la fois (`max_awake_zones`).
Une seule zone se réveille à chaque battement de 10 secondes, et sa garnison arrive groupe par groupe : jamais un lanceur séparé de son radar.

Voir [Les zones en sommeil](../PERSISTENT_CAMPAIGN.md#dormancy).

## L'IA et le front qui bouge {#front}

Le camp rouge joue seul (réglable par `attacks`) :

- **Contre-attaques.** Toutes les 15 minutes (`attack_seconds`), un convoi d'assaut part contre la zone ennemie la plus faible qui borde le camp. Il roule à 55 km/h (`assault_speed`) et l'autre camp en est prévenu aussitôt, avec son axe sur la carte.
- **Autant de convois que de joueurs pour les arrêter.** Un convoi par tranche de 4 joueurs armés pour l'air-sol (`players_per_convoy`), au plus 3 (`max_convoys`). Un chasseur armé pour l'air-air seulement ne compte pas.
- **Elle vise là où personne ne défend.** Une zone est défendue quand un de ces joueurs est à moins de 30 km de son centre.
- **Elle prend les zones neutres en hélicoptère**, et ravitaille ses zones abîmées par hélicoptère toutes les 10 minutes (`supply_seconds`).
- **Elle retient ses échecs.** Après deux hélicoptères ou convois ratés de suite vers la même zone, elle n'y envoie plus rien pendant une heure.

Avec `attacks: [red, blue]`, les convois d'assaut des joueurs partent aussi d'eux-mêmes, et une tâche demande de les escorter : voir [Les assauts amis](../PERSISTENT_CAMPAIGN.md#friendly-assaults).
Un convoi attaqué qui demande du soutien et un drone JTAC qui rejoint une attaque sont décrits dans [Les événements](../PERSISTENT_CAMPAIGN.md#events).

Voir [Un front qui bouge tout seul](../PERSISTENT_CAMPAIGN.md#front).

## L'économie : ressources, usines, crédits {#economy}

Chaque camp a **deux stocks**.
Le stock sol paie ce que l'IA engage au sol : convois, garnisons, renforts.
Le stock air paie tout ce qui vole : CAP, frappes, raids, hélicoptères.

- **Les usines** remplissent le stock tant que leurs bâtiments tiennent (`factory.per_hour`, 180 par heure, plus une petite production de fond de 60 par heure).
- **Détruire une usine** réduit donc ce que l'ennemi peut engager au sol.
- **Les bases aériennes** remplissent le stock air : 120 points par heure chacune (`air.per_base_per_hour`). Prendre ou détruire une base ennemie réduit ce qu'il peut faire voler ; à court d'avions, il concentre sa défense sur une seule base. Le détail est dans [Le stock air](../PERSISTENT_CAMPAIGN.md#air-stock).
- **Les zones abîmées** se remettent en état aux frais de leur camp : voir [Ravitaillement et reconstruction](supply.md).

Les **pilotes** ont un compte de **crédits** pour toute la coalition, sauvegardé avec la campagne : 500 au départ (`economy.start_credits`).
Ils en gagnent en détruisant des unités, en prenant des zones, en livrant, en accomplissant des tâches.
Ils les dépensent à la boutique.
Les gains par défaut sont ceux de Foothold : une unité au sol 10, un SAM 30, un aéronef 50, un bâtiment 100, une zone prise 200, une livraison 100.
La moitié du gain d'une victoire n'est acquise qu'à l'atterrissage sur un terrain, une FARP ou un porte-avions ami (`economy.landing_share`).

La boutique, les tâches et « Mes gains » sont décrits dans le [Guide du pilote](pilot-guide.md).
Les tables complètes sont dans [Crédits et boutique](../PERSISTENT_CAMPAIGN.md#shop) et [Les ressources de l'IA](../PERSISTENT_CAMPAIGN.md#resources).

## L'aviation ennemie {#air}

- **La CAP se règle sur nos chasseurs.** Elle compte les joueurs en l'air qui emportent un missile air-air à guidage radar : une CAP par joueur (`air.cap_per_players`), un MiG-29S armé de R-77 par défaut. Hélicoptères et avions d'attaque (A-10, Su-25, AV-8B) ne comptent pas : s'ils sont seuls en l'air, aucune CAP ne décolle.
- **Elle se place face à nos chasseurs**, au-dessus de la première zone du front qui n'est pas sous nos SAM. Son cercle s'arrête 15 km avant leur portée : elle ne se jette pas dans nos défenses.
- **Hélicoptères et A-10 sont rarement pris pour cible** : un tirage à 25 % (`air.cap_helicopter_chance`), fait une fois par appareil.
- **Balayages légers.** Quand aucun chasseur n'est en l'air, un avion léger peut partir (20 % de chance par minute, `air.sweep_chance`).
- **Frappes.** Toutes les 15 minutes (`air.strike_seconds`), une frappe CAS ou SEAD, en alternance, sur une zone qui borde le territoire ennemi. La CAS laisse de côté une zone couverte par une défense de 15 km de portée ou plus : c'est le travail de la SEAD.
- **Raids de bombardiers.** Toutes les heures (`bombers.seconds`), un raid combiné vise d'abord une de nos usines ou un de nos dépôts qui a encore un bâtiment debout, sinon notre zone qui a le plus d'unités, depuis une base à plus de 80 km. Tout décolle de la piste. La SEAD part en premier et tire tous ses missiles antiradar d'une salve, le bombardier la suit 30 secondes derrière, puis repart par où il est venu. C'est la fenêtre d'interception des joueurs.
- **L'escorte** s'achète à la boutique : deux chasseurs pour son propre groupe.

Tout décolle d'un aérodrome ennemi, jamais de nulle part : un pilote peut l'intercepter au sol ou au décollage.
Voir [L'aviation ennemie](../PERSISTENT_CAMPAIGN.md#air) et [Les bombardiers stratégiques](../PERSISTENT_CAMPAIGN.md#bombers).

## L'AWACS et les ravitailleurs {#support}

Une campagne persistante tient un AWACS et deux ravitailleurs, une perche et un panier.
Le module `veafSupport` les place seul :

- **Dès qu'une menace atteint leur orbite, ils partent**, tout de suite et avec de la marge.
- **Ils ne se rapprochent qu'après 30 minutes de calme**, et par petits pas.
- **L'AWACS reste à 100 km au moins de chaque zone ennemie**, même gardée par des MANPADS seuls.
- Leurs marques F10 suivent l'orbite, et chaque déplacement est annoncé à leur camp.
- Racheté à la boutique ou remis en place, un appareil repart de son orbite d'origine et se replace aussitôt.

Voir [AWACS et ravitailleurs](../PERSISTENT_CAMPAIGN.md#support).

## La défense sol-air {#air-defence}

Les SAM des deux camps passent sous Skynet : un site rouge s'éteint sous un missile antiradar, puis se rallume.
Les SAM longue portée sont rares (deux par camp au plus, par défaut), et la CAP comme les frappes les contournent.
Voir [Les SAM sous Skynet](../PERSISTENT_CAMPAIGN.md#skynet).

## Le renseignement {#intel}

La garnison d'une zone ennemie est **inconnue** (« force inconnue » sur la carte) jusqu'à ce qu'elle soit reconnue pour une heure : par un survol à moins de 1 500 m du sol, par un drone JTAC ou du renseignement acheté, ou par l'équipe espion « Spy » déposée à moins de 5 km.
Un survol à moins de 3 km d'un convoi ennemi, sous 1 500 m du sol, le **détecte** pendant 10 minutes : ses véhicules sont sur la carte du site, et le menu « Tâches » les détaille.
Voir [Le renseignement](../PERSISTENT_CAMPAIGN.md#intel).

## La sauvegarde {#save}

La mission note son état chaque minute (`save_seconds`) et l'écrit sur le disque par petits lots de 50 éléments (`save_batch_units`), jamais en une image.
Elle écrit tour à tour dans l'un de deux fichiers, toujours le plus ancien : si le serveur s'arrête au milieu d'une écriture, l'autre reste entier.
Un fichier entier finit par une ligne `-- VEAF-STATE-COMPLETE <n>`.
Au démarrage, la mission lit le plus récent des deux fichiers **entiers**.

Le **décor détruit** (les bâtiments et les poteaux tombés) a son propre fichier, écrit seulement quand un objet tombe.
Sur la campagne « Bouclier de l'Oronte », l'état est passé de 972 Ko à 204 Ko.

Après un redémarrage, les zones et leurs garnisons reviennent telles quelles.
Les avions, hélicoptères et convois en route au moment de l'arrêt sont perdus, et leur prix retourne aux ressources de leur camp.

Les noms des fichiers, leur copie de secours et la remise à zéro sont dans [Administrer](admin.md#save-files).

## La fin de partie {#end}

Sans objectif, la partie se termine quand un camp ne tient plus aucune zone : victoire si c'est l'ennemi, défaite si c'est nous.
Avec des [objectifs](../PERSISTENT_CAMPAIGN.md#objectives), la partie se termine quand chaque objectif est atteint ou manqué : victoire si aucun n'est manqué ou si un objectif autre qu'une zone à épargner est atteint, défaite sinon ; un objectif manqué seul ne termine rien.
La défaite vient aussi quand nous ne tenons plus aucune zone.
C'est annoncé à tous, et la campagne repart de zéro au prochain chargement de la mission.

## Comprendre ce que fait l'IA : le journal {#debug-log}

Toutes les décisions de l'IA sont écrites dans le `dcs.log`, avec leur raison : `[CAMPAIGN DECISION]`, `[CAMPAIGN FLIGHT]`, `[CAMPAIGN SUPPLY]`, `[CAMPAIGN STATUS]`…
Les gains de crédits s'écrivent toujours, avec un bilan de fin de session (`CREDITS SUMMARY`, `ECONOMY SUMMARY`).
Voir [Le journal de mise au point](../PERSISTENT_CAMPAIGN.md#debug-log).
