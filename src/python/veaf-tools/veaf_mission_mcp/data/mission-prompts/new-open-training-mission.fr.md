# Prompt — construire une mission VEAF Open Training sur une carte DCS

> Servi par l'action `describe_mission_prompt` quand un utilisateur demande une mission.
> La mission se construit dans un **dossier vide** : celui de la session s'il est vide, sinon demander à l'utilisateur où la créer (par exemple `Documents\VEAF\Missions\<nom>`).

---

Tu vas construire **de zéro** une mission **VEAF Open Training** pour DCS World, avec les outils
VEAF Mission Creation Tools v6 (`veaf-tools`) et le serveur MCP `veaf-mission-mcp` (plugin Claude
`veaf-mission-editor`).

Une Open Training tourne sur les serveurs VEAF, ouverte à tous : des bases où l'on prend un avion
librement (slots dynamiques), du soutien (ravitailleurs, AWACS), des zones d'entraînement graduées,
de vraies zones de combat réparties sur le théâtre, des CAP et des QRA, une défense aérienne
crédible, et une météo de base plausible (le serveur VEAF fixe la météo et l'heure de chaque session).
Les pilotes ne connaissent pas la mission : tout ce qu'ils lisent doit être juste.

## 0. Avant tout

1. **Lis le guide de création VEAF** (`describe_authoring_guide`) et suis-le : il est la source de
   vérité pour les conventions VEAF (noms réservés, `#command`, `#veafInterpreter`, zones, QRA).
2. Appelle `capabilities` et `list_catalog` : note la version de `veaf-tools` et les actions
   disponibles. Lis les **limitations connues** (`describe_known_limitations`) et tiens-en compte :
   l'appel sans argument rend une **liste courte** (le texte entier est trop long pour un résultat), `area` et `theatre` resserrent cette liste sur ce que ta mission touche ; lis ensuite en entier, avec `id` ou `ids`, les seules entrées que ta mission rencontre vraiment.
3. **Ce qui manque ou ne marche pas dans les outils, tu le signales.** Une action absente, un
   résultat faux, une doc qui dit autre chose que le comportement : tu contournes proprement pour
   avancer, et tu le notes dans un bloc **« Retours pour VMCT »** de ton rapport final (quoi, où,
   comment tu l'as vu, ce que tu as fait à la place). C'est ainsi qu'on améliore les outils.
   Les deux commandes qui exigent une session DCS, `terrain-sweep` et `capture-map --parking`, se lancent **ensemble**, avec `dcs-serve` démarré une seule fois : une seule session DCS, pas deux.
4. Réponds en français, concis. Pose tes questions **une par une**, avec des choix et ta reco.

## 1. Les questions à poser (et seulement celles-là)

Une par une :

1. **La carte** (un théâtre supporté par `scaffold_mission`).
2. **L'époque** : moderne, Guerre froide (précise une année) ou WW2. Elle décide des matériels, des
   bases actives, de la date de mission et **du gabarit** (question suivante) : pose-la avant lui.
   Sans ravitailleur, sans hélicoptère ou sans SAM, la section 4.14 dit quoi laisser de côté.
   Propose celle qui colle à la carte.
3. **Le gabarit de départ** de `scaffold_mission`. Présente-le ainsi :
   - `minimal` — l'infrastructure et le cœur (menu radio, spawn, raccourcis, interpréteur,
     sécurité). Pour une mission très simple ou un banc d'essai.
   - `standard` — le cœur, plus CTLD et CSAR, déplacement des ravitailleurs, météo, points nommés,
     missions CAS et transport ; les zones de combat et les QRA y sont en **exemples commentés**, que
     `create_combat_zone` et `create_qra` activent à leur premier appel. **Reco** : c'est la base
     d'une Open Training ; on y ajoute ce qu'il manque (assets, missions CAP, Skynet).
   - `full` — tout, dont Skynet, assets, missions CAP, sanctuaires, vagues aériennes, TUM,
     avec la configuration avancée en exemples commentés. Plus lourd à relire.
   (Vérifie ces contenus dans le `mission.yaml` généré : ils peuvent avoir évolué.)
4. **Une mission existante dont s'inspirer ?** Si oui, section 3.
5. **Les escortes** des ravitailleurs et de l'AWACS, seulement pour ceux dont l'orbite est proche du
   front (voir 4.4).

Tout le reste, tu le décides avec les règles ci-dessous, et tu l'annonces.

## 2. Méthode

- **Rien de mémoire.** Types d'unités → `list_unit_types` ; alias → `list_shortcuts` ; lieux →
  `geocode` (affiche le point trouvé) ; coordonnées → `resolve_coordinates`. Un chiffre de briefing
  se **calcule** ; une enveloppe d'arme ne s'écrit que si elle est sourcée.
- **Ne te fie pas à la description d'un alias** : vérifie ce qu'il génère réellement (composition,
  époque des matériels) avant de le choisir.
- **Travaille dans le dossier** (`src/mission/` + `mission.yaml`, monde durable), pas dans un `.miz`.
- **Relis ce que chaque action écrit**, au moins une fois par type d'action et de catégorie (avion,
  véhicule, statique, navire) : un fichier valide peut produire des unités qui ne marchent pas.
- Si tu dois modifier `src/mission/mission` sans action dédiée : script qui charge la table Lua, la
  modifie et la réécrit — jamais de remplacement de texte — et tu le notes dans « Retours pour VMCT ».
- **Contrôle, puis affirme** : « c'est prêt » ne se dit qu'après la section 8.
- **Arrête-toi avant tout commit / push** et demande le feu vert.

## 3. S'inspirer d'une mission existante (si question 1.4 = oui)

On **s'en inspire, on ne la recopie pas.** Elle a été faite avec d'autres outils, souvent par
accumulation ; la nouvelle mission suit les règles de ce prompt.

- **Lis-la en entier** : groupes **et noms d'unités** (un groupe d'apparence inerte porte souvent un
  `#veafInterpreter["…"]` qui crée une batterie entière), zones, triggers, dessins, coalitions de
  tous les aérodromes, slots, bullseye, date, briefing, configuration, presets, météo.
- Retiens-en **les intentions** : quelles bases, quel soutien, quelles défenses, quelles zones, quel
  esprit. Reprends ce qui est voulu et bon ; corrige ce qui est incohérent (et prouve-le) ; laisse ce
  qui ne sert à rien ; **signale ce que tu ne comprends pas** au lieu de l'effacer ou de le copier.
- **Une mission convertie (`convert-v5`) n'est pas la source** : lis la v5 d'origine (le dossier
  `backup_v5/` que laisse la conversion, ou le dépôt v5), puis compare-la à la version convertie. Une
  conversion perd du contenu sans le dire (des missions scénarisées entières), et le dossier converti
  peut porter des retouches manuelles faites depuis : signale chaque écart dans un sens ou dans l'autre.
- **Inventorie les ressources récupérables** : kneeboard (cartes d'approche, plan de fréquences),
  sons (balises, messages), images. Elles ne se voient que dans les fichiers.
- Rends un tableau **repris / adapté / écarté / inconnu**, avec la raison de chaque ligne.

## 4. Conception — règles et quantités

Les quantités dépendent de la **taille de la carte et du front**. Avant de poser quoi que ce soit,
mesure et annonce : la longueur du front (nm), la profondeur de chaque camp, le nombre d'aérodromes
utilisables de chaque côté. Les ordres de grandeur ci-dessous sont des points de départ ; ajuste-les
à ces mesures et dis pourquoi.

### 4.1 Front et aérodromes

- **Trace le front de l'époque** : quels pays / régions sont bleus, rouges, neutres (réalité
  historique ou scénario usuel de la carte). Une phrase avant de commencer.
- **Bases bleues avec slots dynamiques** (souvent 8 à 12). Dans l'ordre :
  1. bases **militaires réelles de l'époque** ; la principale devient la « base mère » (nom ICAO,
     ravitailleur arrière) ;
  2. réparties **en profondeur** : quelques bases avancées, le reste en arrière ;
  3. une **enclave** si l'histoire en offre une.
- **Bases rouges** : tous les aérodromes du côté rouge prennent la couleur rouge. **Quelques-unes
  ont des slots dynamiques** (nombre selon le front, souvent 2 à 4, réparties comme en bleu) : des
  joueurs volent rouge, pour le combat aérien entre joueurs. Pas de zone de combat côté rouge, mais
  des **QRA et CAP bleues** (4.8, 4.9) pour leur donner de l'opposition.
- **Neutres** : le reste. Jamais un aérodrome neutre avec des slots.
- **Si le rouge est jouable, écris la règle du combat entre joueurs** : où il est permis, où il est
  interdit, et dis-le dans le briefing. Deux outils, à proposer à l'utilisateur :
  - une **arène** dédiée, loin du théâtre : slots en départ en vol pour les deux camps, par type de
    missile (Fox 1, Fox 3), avec un AWACS de chaque camp ;
  - une **zone de sanctuaire** (module `SANCTUARY`, `sanctuary_zones`) qui protège les arrières d'un
    camp : un intrus est prévenu puis détruit, et `protect_from_missiles` détruit les missiles tirés
    sur les défenseurs. Autour d'une base, un cercle tiré d'une zone de déclenchement
    (`trigger_zone`) ; un polygone tracé par des unités en activation différée (`polygon_units`,
    jamais activées) seulement pour une forme qu'un cercle ne couvre pas.
- **FARP** : une bonne pratique à généraliser — un FARP bleu près du front et près de chaque zone
  destinée aux hélicoptères (réarmement, CTLD, CSAR). `add_farp` le pose complet, avec son **dépôt de
  munitions** (statique `FARP Ammo Dump Coating`, `<FARP> - Ammo`) que CTLD reconnaît comme point
  logistique (`manage_logistics`, actif par défaut) ; le chargement de troupes au FARP est ouvert
  (`troopPickupAtFARP` dans `ctld-config.yaml`).
- **`ctld-config.yaml`** : vide les listes d'exemple que CTLD reprend de ses valeurs par défaut
  (`extract1`…`extract25`, `logistic1`…`logistic10`) — aucun de ces noms n'existe dans la mission, et
  ils font 35 avertissements au démarrage.
- **Logistique des aérodromes** : chaque aérodrome tenu devient un point de chargement CTLD de
  `modules.CTLD.airbase_logistics_radius` mètres (250 par défaut), une seule valeur pour tous les
  terrains. Règle-la sur le **plus grand** terrain d'où partent les hélicoptères et les avions de
  transport : sur une grande base, 250 m ne couvrent presque aucun parking gros porteur (mesuré à
  Ramstein : un C-130 garé à 997 m, **1 100 m** pour le couvrir). Dis la valeur choisie et pourquoi
  (`describe_known_limitations`, `airfield-logistics-is-one-250m-zone`).
- `set_airbase_coalition` pour chaque aérodrome, avec `dynamic_spawn: false` sur ceux qui ne doivent
  pas offrir de slots. `src/warehouses.yaml` : carburant et munitions illimités, départ moteur chaud.
  `src/dynamic-slot-templates.yaml` : modèles des deux coalitions qui ont des slots, **de l'époque de la
  mission seulement** — le catalogue livré propose aussi des appareils WW2 et Guerre froide : retire ceux
  d'une autre époque (ils encombrent la liste et leurs radios ne prennent pas le plan de fréquences).
  Le catalogue livré ne propose plus de mod ; si le build avertit d'un template dont le type est inconnu de la base d'unités DCS, c'est un mod : retire-le (4.2, aucun mod exigé).

### 4.2 Identité et sécurité

- **Nom** : `VEAF_OpenTraining_<Carte>_ICAO_<code>`, `<code>` = aérodrome de la base mère **s'il a une
  station METAR vivante** (vérifie
  `https://tgftp.nws.noaa.gov/data/observations/metar/stations/<ICAO>.TXT`, jour du jour dans
  `JJHHMMZ`) ; sinon le grand aérodrome du théâtre le plus proche qui en a une.
- `mission.era` et **date de mission** cohérentes avec l'époque.
- **Langue** : `mission.language: fr` et briefing en français, sauf mention contraire.
- `silence_atc_on_all_airbases: true`.
- **Slots sans avion, comme en v5** : `mission.ground_control` à 5 par rôle et par camp (`game_master`, `tactical_commander`, `jtac`, `observer`) et `pilot_control_vehicles: true`. Sans ce bloc, la mission n'a aucun slot game master.
- **Sécurité active par défaut** : la mission tourne sur les serveurs VEAF. Pas de
  `security.disabled: true` dans la configuration de base. Demande à l'utilisateur s'il faut des
  hash de mot de passe, ou si le niveau des pilotes du serveur suffit, en expliquant ce que ça veut dire :
  Elle verrouille les commandes F10 et par marqueur sensibles : spawn, téléportation, destruction.
  Sur les serveurs VEAF, les pilotes que le serveur connaît passent sans mot de passe ; sur tout autre serveur personne n'est connu, donc seul un mot de passe les ouvre.
  Le mot de passe livré avec les outils est public : « active, sans hash » ne protège rien hors des serveurs VEAF.
  Un mot de passe devient un hash avec `.\veaf-tools.exe mission password-hash`, que **l'utilisateur lance** dans PowerShell (la saisie est masquée) et dont il te donne le hash : ne demande jamais le mot de passe lui-même.
  `password_hashes` reçoit celui du niveau SENIOR_PILOT (spawn, marqueurs), `password_mm_hashes` celui du Mission Master.
  **Jamais un mot de passe en clair** dans un fichier, même en commentaire à côté de son hash : les sources se publient.
- **Aucun mod exigé** : la table `requiredModules` de la mission reste vide, sauf demande explicite.
  Un seul mod y suffit à interdire le serveur aux joueurs qui ne l'ont pas. Elle se remplit sans
  bruit quand on pose une unité d'un mod, ou quand on reprend une mission existante.
- **Deux usages, deux configurations** dans `mission.yaml` :
  - **par défaut** = serveur : sécurité active, logs `info`, **pas de variantes météo** (`pipeline.weather: false`).
    Le serveur VEAF fixe la météo et l'heure de chaque session : une Open Training n'a ni `src/versions.yaml` ni variantes (décision de David du 12/10/2026).
  - **profil `LOCAL_TEST`** (`veaf-tools mission build --profile LOCAL_TEST`) : sécurité désactivée,
    logs `debug`, noms des groupes lisibles (`hide_names_from_spawned_groups: false`), et ce qui rend
    un test local plus rapide.
- **Date et heure** de mission : `set_mission_date`.
- **Météo de base** (`set_weather`) : plausible pour la date et le lieu, puisque c'est la seule que la mission porte.
  Le squelette du scaffold a sa base de nuages au plus bas que son preset permet (Preset1 à 840 m) : à remplacer.
  **Avec des hélicoptères, peu de turbulence et un vent modéré** — sur le vent que DCS *simule*, pas sur le réglage. `set_weather` prend le vent voulu à 10 m au-dessus d'un terrain de référence et écrit le réglage qui le donne ; sa réponse (`simulated_wind`, et `inspect_built_mission` après le build) donne le vent par couche. La règle : de 0 à 600 m au-dessus de chaque départ, objectif et point de route des hélicos, le vent simulé reste à 20 kt au plus, et pas plus de 15 kt au-dessus du vent au sol à cet endroit — `set_weather`, `inspect_built_mission` et `veaf-tools dcs mission-check` alertent sinon. Turbulence proche de 0. Le 29/10/2026, la météo réelle a rendu les AH-64 de *Marteau du Golan* presque impilotables ; le 31/10, 17 kt réglés au sol sont devenus 24 kt au sol et 36 kt à 1 000 ft.
  **Le vent du briefing est le vent simulé**, lu couche par couche dans la réponse de `set_weather` ou d'`inspect_built_mission` — jamais le réglage recopié. Une rotation du vent en altitude se règle avec `wind_veer` (30° au plus), jamais avec un vent d'altitude opposé à celui du sol : DCS fait entre les deux une couche sans vent.
- **Bullseye** (`set_bullseye`) : un **repère que les pilotes peuvent nommer**, au centre du front, le
  même pour les deux camps, **pas sur une zone** (il la masquerait sur la carte).
- **Briefing** (`set_briefing` : titre, situation, tâches bleue et rouge) : le contexte en deux
  phrases, les bases, le soutien (fréquences, TACAN, altitudes), les zones par menu F10, les QRA, les
  commandes VEAF utiles.

### 4.3 Soutien aérien

- **Ravitailleurs : au moins 2** (un à perche, un à panier), **plus si le front est long** : une paire
  par secteur de front, chaque secteur couvrant ses zones de combat. Pistes **séparées**, **altitudes
  différentes**. `add_air_group` (départ en vol), puis `edit_route` `add_task` : `orbit` race-track à
  l'altitude du point, `tanker`, `activate_beacon` (TACAN Y), `set_unlimited_fuel`.
- **AWACS : au moins 1**, plus si le front dépasse ce qu'un seul couvre en restant en retrait (vérifie
  la distance entre son orbite et les zones les plus lointaines). Tâches `awacs`, `eplrs`,
  `set_unlimited_fuel`, `orbit`.
- **Côté rouge**, s'il a des slots : au moins un ravitailleur et un AWACS rouges, mêmes règles.
- **Un nom partout** : nom de groupe = indicatif (familles tanker Texaco 1 / Arco 2 / Shell 3 ;
  AWACS Overlord 1 / Magic 2 / Wizard 3…) = libellé de preset = texte `ASSETS`. Même fréquence
  partout. Déclare-les dans `modules.ASSETS`, avec `coalition: BLUE` ou `RED` quand le rouge a des slots :
  chaque camp ne voit que ses moyens.
- **Drones de guidage laser** (option) : un MQ-9 dont la **tâche de groupe est `AFAC`**, en orbite en
  cercle au-dessus de sa zone, déclaré dans `modules.ASSETS` avec son code laser et sa fréquence (`jtac`,
  `freq`, `mod`) : CTLD le prend comme JTAC et les pilotes le trouvent dans le menu (vérifié en jeu sur
  GermanyCW v6). Trois choses à savoir, à dire au briefing :
  - CTLD le remonte à `JTAC_droneAltitude` (3 000 m sol par défaut) quelle que soit l'altitude écrite :
    l'artillerie antiaérienne lourde d'une zone difficile l'abat (le menu `ASSETS` le relance) ;
  - le JTAC ne désigne que des **véhicules**, pas des statiques ;
  - il ne marque qu'à **10 km** : pas de drone sur une zone dont les SAM portent plus loin.
- **Groupe aéronaval ami** (option, si la carte a la mer et que les joueurs ont des appareils
  embarqués) : `add_carrier_group` pose le porte-avions avec son TACAN, son ICLS et son Link 4, le
  ravitailleur embarqué et l'hélicoptère de sauvetage que le module `CARRIER` cherche, et l'entrepôt
  du navire ; les slots sur le pont sont des `add_air_group` en `start: deck-cold` ou `deck-hot`, avec
  `carrier` = l'unité porte-avions qu'il a rendue. TACAN, ICLS et Link 4 dans le texte `ASSETS`,
  module `CARRIER` activé.
  **Toujours deux porte-avions, le Stennis et le Roosevelt** (un `add_carrier_group` chacun, TACAN,
  ICLS, Link 4 et fréquences distincts) : décision de David du 02/10/2026, valable pour toute mission
  générée qui a un groupe aéronaval.
  Le ravitailleur embarqué prend la famille `Shell` en partant du vol 9 (`Shell91`, puis `Shell81`), donc les ravitailleurs `Texaco 1`, `Arco 1` posés ensuite gardent leur indicatif ; `tanker_callsign` en impose un autre.

### 4.4 Escortes

- Orbite **loin du front** (hors d'atteinte d'une CAP ou d'une QRA ennemie) : **escorte** (un vol de
  chasse avec la tâche `escort` vers le groupe escorté).
  Arme-la avec `loadout_from` : un template `veafSpawn-*` du catalogue, ou le template de slot dynamique du type (`J-11A Template Red`) quand l'appareil n'a pas d'emport DCS nommé (`list_payloads`).
- Orbite **proche du front** : **demande à l'utilisateur** (question 1.5). Une escorte protège l'actif,
  mais elle abat aussi les cibles que les joueurs font apparaître à côté.

### 4.5 Défense aérienne des bases et des arrières

- **Chaque base avec slots** (bleue et rouge) : de la **courte portée et de la moyenne portée**.
- **Quelques batteries longue portée**, judicieusement réparties pour couvrir les zones clés sans
  fermer tout le ciel (SA-10, SA-11, Patriot… **selon l'époque et le camp** ; lis dans
  `list_shortcuts` quel alias pose vraiment de la longue portée — le nom d'un alias ne suffit pas).
- **Aucune défense permanente ne couvre une base adverse qui a des slots.** « Permanente » compte
  les batteries `#veafInterpreter` **et** les zones de combat activées au démarrage
  (`active_at_start`). Mesure la distance de chaque batterie moyenne et longue portée à chaque base
  adverse avec slots, et compare-la à la portée de l'arme — `list_unit_types` donne le `threat_range_m`
  du lanceur, celui de DCS (les cercles de l'éditeur de mission) ; sinon, donne la distance en point
  ouvert. Un pilote qui décolle sous un SA-10 ne s'entraîne pas.
- **Des radars d'alerte avancée (EWR) derrière les lignes**, des deux côtés.
- Posés en permanent via `#veafInterpreter["-<alias>, country <pays>, hdg <cap>"]`.
  **Porteur = une unité de la classe générée** (le lanceur de l'alias), pour que l'éditeur montre le
  cercle de portée. **Noms d'unités uniques** : suffixe après la balise (`… #<base>-01`).
  **Le pays est un pays de la coalition** (`thirdreich` pour un rouge Troisième Reich, pas `germany`) : un pays d'aucune coalition fait apparaître le groupe neutre, sans réseau Skynet.

### 4.6 Zones d'entraînement — 3 familles de 3 niveaux

Chaque famille = **3 zones imbriquées sur le même cercle** (facile ⊂ moyen ⊂ difficile) : les noms ne
se recouvrent pas (`combatZone_<Lieu>_Easy`, `…_Medium`, `…_Hard`), chaque zone ne contient **que
ses ajouts**, et chaque niveau inclut celui d'en dessous (clé `includes:` de `combat_zones[]`).

1. **Hélicoptères** : près d'une base bleue, ou d'un **FARP** posé à côté.
   Facile = cibles inertes (groupes d'un véhicule, plus bas) ; moyen = AAA légère et courte portée infrarouge (SA-13, SA-18) ; difficile = moyen + deux systèmes courte portée à guidage radar, tirés au sort (SA-15, SA-19, SA-8), dans le cercle de la zone.
2. **Avions d'attaque** : peut être plus loin, tant qu'elle reste **à plus de 75 nm du front** et
   n'est dans la portée d'aucune défense réelle. Même progression, avec plus de blindés.
3. **SEAD / DEAD** : assez à l'écart pour que ses SAM n'atteignent ni une base, ni une piste de
   ravitailleur, ni une autre zone (4.7) — mais **pas plus loin que ça**. Facile = une batterie
   moyenne portée seule ; moyen = moyenne + courte portée ; difficile = moyenne, courte et EWR en
   réseau Skynet.

   **Pas de longue portée dans une zone d'entraînement.** Un SA-10 porte à 65 nm : interdire qu'il
   atteigne une base amie le repousse au-delà de 65 nm de tout ce qui est bleu, et sur une carte
   étroite il n'y a plus de terrain praticable à cette distance. Mesuré sur l'Open Training Caucase
   de septembre 2026 : la zone SEAD avait atterri en péninsule de Taman, à **24 minutes de vol** de
   la base bleue la plus proche et à 243 nm du premier ravitailleur, contre 1 minute pour la famille
   hélicoptères et 9 pour la famille attaque. Un pilote qui se fait descendre refait les 24 minutes.
   La décision de David (01/10/2026) tient en une phrase : *« on peut faire une CZ d'entraînement
   SEAD moins violente, et si on veut s'entraîner avec un SA-10 c'est pas ce qui manque sur la
   map »* — la longue portée vit dans les défenses permanentes (4.5) et dans les vraies zones (4.7),
   où personne ne vient la refaire dix fois.

   **Règle générale, valable pour les trois familles** : le temps de trajet depuis la base la plus
   proche fait partie de la conception. Vise le même ordre de grandeur pour les trois (quelques
   minutes), et quand un contenu impose un éloignement impraticable, **c'est le contenu qu'on
   réduit**, pas la distance qu'on subit.

**Graduer la difficulté avec `defense N`.** Les commandes de spawn de groupes (`_spawn samgroup`,
`armorgroup`, `combatgroup`, `transportgroup`, `convoy`…) acceptent `defense 0` à `5`, qui choisit
une batterie antiaérienne type de plus en plus forte (AAA à 0, SAM courte portée IR puis radar vers le
haut). Tu peux donc écrire un même porteur à chaque niveau avec une valeur croissante :
`#command="_spawn samgroup, defense 1"` / `… defense 3` / `… defense 5`. Les niveaux suivent
`mission.era`. Deux précautions :
- le tirage **ajoute un aléa** (un niveau de plus ou de moins de temps en temps) ;
- **vérifie la composition de chaque niveau** pour l'époque de la mission (`list_shortcuts`) avant de
  t'y fier ; si elle ne convient pas, prends des alias explicites.

**Faire varier un site d'une activation à l'autre** avec les balises de tirage, sur les noms
d'unités : tous les éléments qui portent le même `#spawngroup="<nom>"` forment un ensemble,
`#spawncount=` dit combien en sortent à coup sûr, `#spawnchance=` la probabilité de chacun. Exemple :
quatre SA-15 posés, `#spawngroup="SA15" #spawncount=2` → deux d'entre eux, jamais les mêmes. Un
pilote qui revient ne retrouve pas le site qu'il a appris. Vaut aussi pour les vraies zones (4.7).

**Cibles inertes des niveaux faciles : des groupes d'un véhicule, pas des statiques.** Un statique est
**froid au pod** (pas de moteur, aucun script ne le réchauffe) et le drone laser ne le désigne pas. Pose
chaque cible comme un groupe d'un seul véhicule, à sa place exacte, **chaud au départ**
(`coldAtStart = false`), **tir interdit** (ROE `weapon hold`) et **sans dispersion sous le feu** : il
reste immobile et muet, et un pod le voit (vérifié en jeu sur GermanyCW v6). Les statiques restent pour
ce qui ne vit pas : bâtiments, dépôts, avions au parking.
`add_group` le pose chaud au départ ; donne-lui `roe: "weapons_hold"` et `disperse: false` (les mêmes clés sur un groupe de `create_combat_zone`).
`training: true`, un menu radio par famille.

**Aucun véhicule dans les arbres.** Chaque véhicule posé dans l'éditeur de mission (les cibles inertes ci-dessus, les groupes natifs des zones ; les navires exceptés) passe `veaf-tools dcs clear-ground-check` sur le `.miz` construit avant la livraison, et se déplace (`set_unit_properties`) quand il échoue.
Les marqueurs (`#command`) en sont exemptés : le runtime pose lui-même leur groupe hors du décor.
La vérification demande DCS lancé sur ce poste (même déroulé que `clear-ground-sweep` : `dcs-serve`, mission d'arpentage vide, consignes, attente) ; sans DCS, elle va dans ce qui reste à vérifier (8).
Signalé sur l'OT Syrie, lu le 12/11/2026 : la famille d'entraînement Akamas (A1 à A3) est posée sur une péninsule boisée, et ses cibles — des groupes de l'éditeur, que le runtime ne déplace jamais — sont dans les arbres.
Le théâtre n'a pas de catalogue de terrain dégagé, mais `clear-ground-check` interroge DCS lui-même, sur n'importe quelle carte.
**Une vérification propre n'est pas une preuve partout** : la sonde de DCS ne voit pas toutes les forêts.
Mesuré sur Syria le 12/11/2026, elle n'a vu aucun arbre sur la péninsule d'Akamas, où un T-72 qu'elle jugeait dégagé était en plein bois (limitation connue `disposition-blind-to-akamas-forest`).
Dans une zone boisée, les véhicules se regardent aussi en jeu (vue F10, ou une fumée sur chaque position) ; sans DCS, ce coup d'œil va dans ce qui reste à vérifier (8).

**En option, une zone hélicoptère hors combat** : navigation ou recherche d'un équipage abattu,
avec des balises radio sur l'itinéraire (sons joués en boucle, fréquences FM données au briefing) et
un signal de détresse sur le lieu. `training: true`, `completable: false`. Les sons doivent exister
dans la mission : `add_sound` embarque chacun, puis sur le premier point de chaque unité-balise
`edit_route` `add_task` `set_frequency` (FM) suivi de `transmit_message` (le son, `loop`, un
`subtitle`).

### 4.7 Vraies zones de combat — au moins 6 de plus que les zones d'entraînement

Avec 9 zones d'entraînement : **au moins 15 vraies zones**, plus si le front est long. Varie les types :

| Type | Nombre indicatif |
|---|---|
| Front — blindés, artillerie | 2-3 |
| SEAD — sites radar ou SAM isolés | 2 |
| Convois **en mouvement** | 2-3 |
| Frappe dans la profondeur — état-major, missiles sol-sol, dépôts, ponts, logistique | 3-4 |
| Base aérienne ennemie (OCA) | 1-2 |
| Antinavire (si la carte a la mer) | 1-2 |

Règles :
- **Lieux réels et plausibles pour l'époque** (terrains d'exercice, bases, sièges, axes routiers),
  cherchés pour cette carte-ci (`geocode`), réparties sur tout le front et en profondeur.
- **Défense d'époque cohérente avec la cible** (une grande unité blindée a sa défense de division, une
  base aérienne sa défense de base, un convoi sa propre AAA), via les alias, porteurs de la classe
  générée, noms d'unités uniques.
- **Chaque camp se défend de son côté du front.** Dans une zone qui met les deux camps face à face, les blindés de chaque camp sont de son côté de la ligne et sa défense antiaérienne derrière eux : la courte portée avec ses blindés, **la moyenne portée en profondeur**, jamais entre les deux lignes ni au-delà des unités adverses.
  Les marqueurs ne se posent pas en motif géométrique autour du centre de la zone (une croix, un cercle) : chacun a sa place sur le terrain de son camp.
  Mesuré sur `combatZone_Beslan` de l'OT Caucase (rayon 8 km), après un signalement lu le 12/11/2026 : blindés rouges au nord, Abrams bleus au sud, et les marqueurs rouges posés en croix autour du centre — le SA-8 `Bes-o2` à 2,5 km **au sud**, à environ 1 km des Abrams de `allies-2`, la Shilka `Bes-a1` à 1,5 km au sud.
  Le SAM qui devait se tenir loin du front apparaissait dans les lignes bleues.
- **Aucun véhicule de l'éditeur dans les arbres** : la vérification `clear-ground-check` de 4.6 vaut pour les vraies zones.
- **Cibles** : statiques pour bâtiments, bunkers, avions au sol ; groupes natifs pour ce qui vit ;
  convois = **un groupe natif** avec une route sur route, sa défense antiaérienne dans le même groupe.
  **Chaque point d'un convoi, départ compris, est sur une route** : prends le point que DCS donne (`land.getClosestPointOnRoads` par le pont dcs-bridge), et mets **tous** les points en « On Road ».
  Mesuré sur l'OT Golfe Persique le 12/10/2026 : des départs posés à l'œil étaient à 3 et 7 km de la route, et le premier tronçon, parti d'un point « Off Road », se faisait à travers champs ; recalés sur la route, les trois convois y roulaient dès la première minute.
  Le **point de départ est sur la terre ferme**, pas sur un pont ni dans l'eau : VEAF replace au hasard un groupe dont la position est sur un terrain invalide.
- **Navires d'un même groupe espacés d'au moins 150 m** : collés, ils s'abordent et se gênent.
- **Portée des SAM des zones actives** : aucun ne doit atteindre une base amie, une piste de
  ravitailleur ou une zone d'entraînement. Une zone activée au démarrage est une défense permanente :
  la règle de 4.5 s'y applique.
- Menus radio par type, `training: false`.
- **Briefing de chaque zone** : quoi, où (**bullseye cap/distance calculés** depuis les x/y : x vers
  le nord, y vers l'est, cap = atan2(Δy, Δx)), quoi détruire, quelle défense (sans chiffre non sourcé),
  quel ravitailleur est proche et à quelle distance.

### 4.8 QRA — rouges, et bleues si le rouge est jouable

- **Couvrir certains endroits, pas tout** : une QRA partout rend le théâtre injouable. Protège les
  zones sensibles (grande base près du front, cible stratégique), laisse des couloirs praticables, et
  dis dans les briefings lesquels sont couverts.
- **Cercle dans le territoire du camp qui défend** (il se déclenche sur sa distance, pas sur une
  frontière).
- **Réponse graduée** (`groups_by_enemy_count`) : peu d'intrus → une paire légère ; davantage → plus.
- **Plusieurs variantes par niveau, tirées au hasard** : chaque niveau liste plusieurs groupes
  (chasseurs de menaces différentes) et `random_pick: 1` en fait sortir un. Les pilotes ne savent
  pas ce qui décolle.
- **Délai et hélicoptères, décidés et écrits** : `delay_before_activating` (le temps de réaction
  entre l'entrée du premier intrus et le décollage) et `react_on_helicopters` (une QRA qui
  réagit aux hélicoptères ferme la zone aux missions héliportées). Dis les deux dans le briefing.
- **Pas de menu radio de QRA ouvert à tous** : `radio_menu` seulement avec
  `radio_menu_restrict_to_group`. Chaque niveau tire entre des **appareils différents**, jamais entre des
  copies du même.
- `create_qra`, intercepteurs d'époque avec **emport** (dans chaque groupe : `pylons`, `payload` un
  emport de DCS par son nom — `list_payloads` —, ou `loadout_from` un groupe `veafSpawn-*` du même type),
  `airport_link` sur la base.
- Si le rouge a des slots : **QRA bleues** sur quelques bases bleues, mêmes règles.

### 4.9 CAP à la demande

- **Rouges : 2 à 4**, de menaces différentes (chasseur IR, Fox 1 moyen, intercepteur haut et rapide,
  éventuellement un bombardier à intercepter), race-track **dans le territoire rouge**, virages compris.
- **Bleues** si le rouge a des slots, même logique.
- `create_cap_mission` avec une `route` (le second point donne l'hippodrome) et un emport (`pylons`,
  `payload` ou `loadout_from`), et un nom de menu qui dit type, secteur, altitude.

### 4.10 Radio, météo, waypoints

- **Préréglages complets** : le build liste chaque AWACS, ravitailleur ou porte-avions qu'aucun
  préréglage ne porte (journal et `presets-validation-report.md`) ; la mission n'est pas prête tant que
  cette liste n'est pas vide.
  Seuls peuvent y rester les moyens écartés exprès de la radio UHF (AWACS de l'arène comme Darkstar, drones) : dis-le à l'utilisateur.
- **`src/presets.yaml` à finir pour la carte** (`adapt_scaffold` met ses aérodromes sur la radio VHF et retire les listes des autres cartes), avec la convention du gabarit :
  **la radio VHF (`primary_2`) porte les aérodromes** (leur fréquence de tour, collection `bases`) et les FARP ;
  **la radio UHF (`primary_1`) porte les moyens, puis les patrouilles** : AWACS et ravitailleurs d'abord (S-3B des porte-avions compris), puis les porte-avions, puis les patrouilles (Archer, Bengal…) dans les canaux qui restent.
  Ne mélange jamais les deux : avec 20 canaux par radio, un aérodrome ou une patrouille posé sur l'une ou l'autre au hasard n'est que sur une des deux, et le pilote le cherche sur la mauvaise (OT Syria, 11/11/2026 : Ramat David absent de la VHF, Archer absent de l'UHF).
  Pas de drones ni de moyens exotiques (Darkstar…).
  Au-delà de 20 canaux : en UHF, retire les dernières patrouilles de la liste ; en VHF, garde les aérodromes qui ont des slots et ceux proches des zones de combat ; dis à l'utilisateur ce que tu as laissé de côté.
  Pas de Guard (le canal 1 est la fréquence de départ du vol) ; FM 30-59 ; plan rouge selon la même convention si le rouge vole.
  **Les canaux de base portent les fréquences que DCS donne à l'aérodrome**, même ATC
  coupé : ce sont celles que le pilote lit sur la vue F10, et une série inventée le trompe. Ne tape
  jamais une fréquence d'aérodrome : `describe_airfield_channels` liste les bases de la mission avec
  leurs fréquences DCS, propose-les à l'utilisateur (une radio tient une vingtaine de canaux), puis
  `set_airfield_channels` écrit celles retenues dans la collection `bases` ; place-les ensuite dans
  les `channel_lists`.
- **Les canaux qui ne sont pas des aérodromes se choisissent hors de la bande des tours** (AWACS,
  ravitailleurs, porte-avions, patrouilles). Relève d'abord la bande qu'occupent les tours du
  théâtre — `describe_airfield_channels` les donne toutes — et place le reste en dehors : sur le
  Caucase elles prennent **250.0 à 270.0 sans un seul trou**, une par MHz, et y poser un ravitailleur
  crée un doublon que rien ne signale. Mesuré le 01/10/2026 : huit canaux VEAF vivaient dans cette
  bande, invisibles tant que les canaux de base portaient une série inventée ; avec les vraies
  fréquences, quatre se sont retrouvés en doublon, dont Magic 1 et Nalchik sur 265.0 **aux canaux 2
  et 16 de la même radio** — un pilote qui passait sur Nalchik se retrouvait sur l'AWACS. Garde la
  mnémonique quand il y en a une (le TACAN 51Y du ravitailleur Arco 1 donne 291.0).
- **Vérifie ensuite qu'aucune fréquence n'apparaît deux fois** dans une même liste de canaux, et
  qu'aucun canal non-aérodrome ne tombe sur une tour du théâtre. C'est ce contrôle qui manquait.
- **Pas de variantes météo** : supprime `src/versions.yaml` et mets `pipeline.weather: false` (4.2).
  Mesuré sur l'OT Golfe Persique le 12/10/2026 : un METAR sans nuage rend chaque variante « dégagée » identique à sa jumelle réelle, et le serveur remplace de toute façon la météo.
- **`src/waypoints.yaml`** : `adapt_scaffold` retire les exemples du gabarit ; un plan par catégorie et par camp jouable,
  avec le bullseye.

### 4.11 Modules

`COMBATZONE`, `QRA`, `COMBATMISSION` (CAP, missions scénarisées), `ASSETS`, `MOVE`, `CTLD`, `CSAR`,
`STTS`, et **`SKYNET` avec le réseau de guetteurs** (`spotter_network: true`, vue F10 désactivée :
`spotter_view: "off"`, ni affichage ni interrupteur radio). Selon les options retenues : `SANCTUARY`
(4.1), `CARRIER` (4.3). Un son cité dans les réglages CSAR / CTLD doit exister dans la mission.

### 4.12 Missions scénarisées (option, 1 à 3)

Des scénarios à déclencher par menu radio, au-delà des CAP (module `COMBATMISSION`). Exemples qui
ont marché :
- **défendre une base** : une vague d'attaque (SEAD puis bombardiers) vers une base amie, mission
  ratée si des bâtiments nommés de la base sont détruits ;
- **vague de bombardiers chronométrée** : une formation à abattre en un temps donné ;
- **intercepter un transport VIP escorté** entre deux bases ennemies ;
- **protéger un avion de soutien** (ELINT, transport) le long de sa route.

`combat_missions:` de `mission.yaml` ne porte que les éléments et leurs groupes : **ni objectifs**
(temps limité, bâtiments à protéger, taux de pertes), **ni niveau des pilotes**. Une mission qui en a
besoin s'écrit en Lua (`VeafCombatMission`) dans `src/scripts/mission-script.lua`, et tu le notes
dans « Retours pour VMCT ».

### 4.13 Carte du briefing et dessins F10

Un pilote qui découvre la mission doit voir le théâtre d'un coup d'œil, puis pouvoir lire le détail
de la zone où il va. **Une carte générale et des zooms, deux usages** : `docs/carte.jpg` en tête du
README et les zooms dans `docs/cartes/`, **chacun dans la section du README qu'il illustre** ; les mêmes
images dans le briefing de la mission, la carte générale d'abord.

- **Générée depuis les données de la mission, jamais dessinée à la main** : un script lit
  `src/mission/`, `mission.yaml` et les fichiers de `src/`, convertit les x/y en lat/lon
  (`resolve_coordinates`, ou `veaf_libs.coordinates`), et la redessine à chaque changement.
- **Ce qu'elle montre** : les bases avec slots (couleur du camp), les FARP, les hippodromes des
  ravitailleurs et des AWACS, les CAP à la demande, les cercles des QRA à leur rayon réel, les zones
  de combat **numérotées comme dans le briefing**, les zones d'entraînement (une lettre par
  famille), les sanctuaires, la ligne de front (dite approximative), le porte-avions, le bullseye.
  Ce qui sort du cadre (une arène au loin) est signalé par une flèche en bordure. Plus une légende,
  une échelle en nautiques et le titre de la mission.
- **Les zooms** : moins de dix, un par zone du théâtre (un groupe de bases, un secteur du front, les
  abords d'une capitale, l'arène). Le panneau de briefing de DCS **ajuste chaque image à sa taille** :
  la carte générale y devient illisible, c'est le zoom qui se lit. Chaque zoom porte **un titre** qui
  nomme la zone et ce qu'elle contient (« Front nord : Lübtheen, Ludwigslust, Parchim »). Il se
  déclare par la **liste des objets à cadrer** — le cadre en découle, rayons compris (un cercle de
  QRA entier), avec une marge — jamais par des coordonnées tapées. Les tuiles viennent du niveau de
  zoom OpenStreetMap le plus proche de la résolution de sortie, pour que les noms de lieux restent
  lisibles. Ce qui s'y ajoute : le **nom de chaque zone de combat à côté de son numéro**, l'étendue de
  la zone de sauvetage, le cercle de l'arène, le nom des lignes qui traversent le cadre (front,
  sanctuaire), une échelle ronde lue au centre. Un zoom ne recopie pas la légende.
- **Fond de carte** : les tuiles OpenStreetMap conviennent, à condition de suivre leur politique
  d'usage. Un `User-Agent` qui identifie l'outil par son URL, **jamais une donnée personnelle**
  (pas d'e-mail). Les tuiles en cache local, pour ne pas les retélécharger à chaque rendu. La mention
  « © OpenStreetMap contributors » sur l'image.
- **Images de briefing DCS** : les mêmes cartes en JPEG d'environ 1600 px de large (compte
  environ 0,5 Mo par image dans le `.miz`). Elles sont copiées dans `src/mission/l10n/DEFAULT/`,
  déclarées dans `mapResource`, et listées, carte générale en tête, dans **`pictureFileNameB` et
  `pictureFileNameN` seulement ; `pictureFileNameR` reste vide**. Quand DCS ne connaît pas le camp du
  joueur — slot `Client`, slot dynamique, spectateur — il affiche la liste rouge puis la bleue : une
  image présente dans les deux s'affiche deux fois (`describe_known_limitations`,
  `briefing-pictures-red-then-blue`). Le prix : un pilote rouge que DCS identifie peut n'avoir aucune
  carte (en multijoueur, à confirmer) ; ne le paie que si les slots rouges classiques n'en ont pas besoin
  (l'arène), et dis-le. Le script qui dessine les cartes **écrit lui-même ces listes et
  `mapResource`**, et retire les images qu'il ne dessine plus : la mission liste toujours ce qui a été
  dessiné. Si le MCP n'a pas d'action pour le faire, note-le dans « Retours pour VMCT ».
- **Dessins F10** (`add_map_drawing`, pour qu'ils survivent au build) : la ligne de front, les
  sanctuaires, les hippodromes de soutien, et **chaque zone avec son contour autant qu'avec son
  nom** — un cercle au rayon réel pour chaque zone de combat, chaque zone d'entraînement et chaque
  QRA, plus son étiquette ; l'arène en pointillés (`style: dash`) si la carte de briefing la dessine ainsi. Une zone réduite à un nom posé au centre ne dit pas où elle commence :
  l'Open Training Caucase de septembre 2026 avait 38 dessins, 10 traits et 28 étiquettes, **pas un
  seul contour**. Chacun sur la **couche du camp qui doit le voir** (`Blue`, `Red`, ou `Common` pour
  ce que les deux partagent).
- **Lisibilité d'une étiquette F10** : donne-lui un `fill_color` **opaque et clair**. Sans lui,
  l'action applique son fond par défaut — `0x00000080`, noir à moitié transparent — et le texte,
  qui porte la couleur sombre de son camp, devient illisible sur la carte. Signalé en vol sur le
  Caucase le 29/09/2026.
- **Relis chaque image** avant de la livrer, zooms compris : aucune étiquette ne doit en chevaucher
  une autre, chaque numéro de zone doit correspondre à celui du briefing, et un trait en tirets doit
  rester en tirets sur les petits cercles.

### 4.14 Époques sans ravitailleur, sans hélicoptère ou sans SAM

Cette section vaut pour la **WW2** et, là où elle diffère, pour la **Guerre froide**.
Elle remplace les quantités des sections 4.1 à 4.13 qui supposent du matériel moderne.
Le reste ne change pas : la forme 3 × 3 et les `includes:`, les zones de combat, les QRA, les CAP, les missions scénarisées (un raid de Ju 88, une escorte de B-17G, une interception de reconnaissance), les dessins F10 et les cartes OSM.

| Ce que le prompt demande | En WW2 | Ce que tu fais |
|---|---|---|
| Au moins 2 ravitailleurs, au moins 1 AWACS (4.3) | 1944 n'en a pas, et DCS n'a ni ravitailleur ni AWACS de l'époque | N'en place aucun (ni E-3 ni KC-135), dis-le dans le briefing ; les escortes de soutien (4.4) tombent |
| FARP, CTLD, CSAR, `ctld-config.yaml`, drones laser (4.1, 4.11) | Aucun hélicoptère de l'époque | Désactive les modules (`CTLD: false`, `CSAR: false`) plutôt que de les laisser pour personne |
| « Toujours deux porte-avions » (4.1) | Aucun porte-avions de l'époque dans la liste des modules | `CARRIER: false`, aucun porte-avions |
| Skynet et EWR (4.5) | N'ont pas de sens | `SKYNET: false` ; les radars Freya et Würzburg se posent en groupes natifs de leur type, ou avec `-freya` et `-wurzburg` |
| SAM courte, moyenne et longue portée (4.5, 4.6) | La flak (20, 37, 88 mm) | `-aaa`, `-samSR`, `-samLR` et `-samVLR` suivent `mission.era`, `-flak88` pose une batterie de 88 |
| Famille SEAD (4.6) | Pas de radar à détruire | Elle devient l'antiflak |
| Famille hélicoptères (4.6) | Aucun hélicoptère | Elle devient l'appui rapproché (CAS) |
| Artillerie | `-arty` est un M-109 | `-lefh`, `-pak40`, `-wespe` |
| Emport des QRA et des CAP (4.8, 4.9) | Un chasseur à canons n'a pas de pylône | Ni `pylons`, ni `payload` : `add_air_group` ne l'avertit pas d'être « sans arme ». Les bombardiers ont leurs emports dans `list_payloads` |
| Missiles | Aucun appareil de 1944 n'en tire | Une arène « canons seulement » |

**Ne pose aucun alias `post_ww2`** (`-ewr`, `-arty`, `-sa6`…) : `list_shortcuts` avec `era: WW2` donne ce qui convient, et `validate_mission` avertit des autres.
Le gabarit de départ s'en ressent : en WW2, prends `standard` puis désactive ce que ce tableau écarte, `full` apporte Skynet.
Quand une question de la section 1 n'a pas de réponse dans ce tableau, décide, annonce-le, et note-le dans « Retours pour VMCT ».

### 4.15 Le kneeboard

Le `README.md` reste le briefing complet ; le kneeboard en est la version de cockpit, dans le `.miz` : quelques pages que le pilote ouvre en vol.
Il ne double ni le README ni les images de briefing de la section 4.13 : **pas de deck, pas de PDF, pas d'image de briefing DCS**.

Un seul appel, **après le build** : `build_mission_briefing` avec `kneeboard_only: true`.
L'outil ne touche alors qu'au kneeboard (dossier `src/mission/KNEEBOARD/IMAGES/` et chaque `.miz` construit) ; les images de briefing de la mission restent les siennes.
Ce que tu lui passes :

- `title` : le nom de la mission.
- `sheets`, dans cet ordre, en tête du kneeboard ; `paragraphs` en **liste**, un élément par ligne (une chaîne recolle ses lignes en un paragraphe) :
  1. **Mission** — tu la condenses depuis le README, qui reste la source : ce qu'est l'Open Training, la base mère et les autres bases, le soutien (ravitailleurs avec TACAN, fréquence et niveau, AWACS, porte-avions), l'arène, le bullseye. Dix lignes au plus, chaque chiffre recopié du README, jamais recalculé.
  2. **Conduite** — le texte ci-dessous, **recopié tel quel**.
  3. **Commandes** — le texte ci-dessous, **recopié tel quel** : la liste est arrêtée, ne la recompose pas d'une mission à l'autre.
- `objectives` : **chaque zone de `COMBATZONE.combat_zones` de `mission.yaml`**, entraînement compris, dans l'ordre du fichier.
  `zone` = son `zone_name`, `title` = son `friendly_name`, `task` = le chemin du menu F10 qui la démarre : `F10 › VEAF › ZONES DE COMBAT › <radio_group_name> › <friendly_name> › Activer la zone` (sans `radio_group_name`, ce niveau disparaît).
  Ne regroupe pas les niveaux facile / moyen / difficile d'un même site : une zone par objectif.
  Ni `threats`, ni `flights`, ni `code_words` : une Open Training n'a ni plan de vol ni mot de code.
- Les photos de reconnaissance sont lues dans `docs/recon/` quand il y en a (`veaf-tools dcs recon-photos`, qui demande DCS) ; une zone sans photo a quand même sa page.

Le kneeboard se range ainsi : les trois fiches, la carte d'ensemble, pour chaque zone son zoom et ses photos, puis la liste des zones avec, pour chacune, son chemin de menu et ses coordonnées.

**Garde ce que tu passes à l'outil** dans `docs/kneeboard.json`, les paramètres de l'appel sans `mission_path`, et committe-le avec la mission.
À chaque rebuild qui change une zone, une base ou le soutien : mets ce fichier à jour, puis rappelle `build_mission_briefing` avec lui.
Sans changement, rien à refaire : les pages sont dans `src/mission/KNEEBOARD/IMAGES/` et le build les reprend.

**Fiche « Conduite »** (premier jet, que David corrige) :

```text
Décollez de la piste, jamais d'un taxiway.
L'ATC de DCS est coupé : annoncez-vous sur la VHF de l'aérodrome au roulage, au décollage et en tour de piste (fréquences dans le README et le plan radio).
Ne vous alignez pas derrière un avion qui décolle ; dégagez la piste dès l'atterrissage.
Une zone de combat activée par un autre pilote est la sienne : demandez avant de la désactiver ou de la nettoyer.
Nettoyez VOS zones de combat en les désactivant avant de partir.
Retirez VOS spawns avant de partir : menu F10 › VEAF › APPARITION › Page suivante › Mes spawns.
```

**Fiche « Commandes »** :

```text
Marqueur : carte F10, clic droit, « Ajouter un marqueur », tapez la commande, validez.
Paliers : [ouvert] tout le monde · [pilote VEAF] pilote que le serveur connaît · [confiance] membre de confiance. Un pilote que le serveur ne connaît pas ajoute « , password <mot de passe du palier> » à son marqueur.

-cas : une zone d'appui aérien rapproché, des groupes dispersés autour du marqueur, terminée par le menu F10 [pilote VEAF]
-shilka, -manpads, -sa6, -sa11, -sa15, -samSR, -samLR : une défense aérienne à neutraliser ou à éviter [pilote VEAF]
-armor, -infantry : une cible au sol [pilote VEAF]
-convoy, dest <point> : une cible mobile [pilote VEAF]
-cap <type> (ex. -cap Su-27) : une cible aérienne [pilote VEAF]
-tankerlow, -tankerhigh : le ravitailleur le plus proche au FL120 / FL220 [pilote VEAF]
-farp <nom>, -fob : une base avancée [pilote VEAF]
-jtac (laser 1688), -smoke (option color), -tacan : désignation, marque visuelle, balise [ouvert]
-point <nom> : nommer un point (la destination d'un convoi) [ouvert]
-destroy : retire ce qui est à moins de 100 m du marqueur [confiance]
F10 › VEAF › APPARITION › Page suivante › Mes spawns : retirer ce que vos marqueurs ont fait apparaître, tout ou un par un [ouvert]
_spawn unit, name <type DCS>, multiplier 4 : un type précis, là où -armor tire au hasard [pilote VEAF]

Options : side red/blue, defense 0-5, armor 0-5, size.
Le reste passe par le menu F10 › VEAF : ZONES DE COMBAT, MOYENS, OPS PORTE-AVIONS.
```

Les paliers sont ceux du code au 10/11/2026 (`veafShortcuts.lua`, puis la commande que l'alias lance) ; **aucun mot de passe** sur aucune fiche, ni dans `docs/kneeboard.json`.
Une mission en anglais prend les fiches du prompt anglais.

## 5. Ordre de construction

1. `scaffold_mission` dans le dossier vide, puis `adapt_scaffold` (guide, section `after-scaffold`) : nom, époque, date et heure, position, les aérodromes, les camps aux slots dynamiques, SKYNET.
2. Mesure du front et plan chiffré (bases, soutien, zones, QRA, CAP), **présenté à l'utilisateur**
   avant de construire.
3. `mission.yaml` : identité, sécurité et profils, modules.
4. Aérodromes et FARP (4.1), soutien (4.3-4.4), défense aérienne (4.5).
5. Zones d'entraînement (4.6), vraies zones (4.7), QRA (4.8), CAP (4.9), missions scénarisées
   (4.12).
6. Radio, météo, waypoints (4.10) ; date, bullseye, briefing ; carte du briefing et dessins F10
   (4.13).
7. `validate_mission`, `build_mission` (et le profil `LOCAL_TEST`), puis la section 8.
8. **`README.md` = le briefing des pilotes**, en français, un seul fichier, **généré depuis la mission** par
   un script (comme la carte), jamais tapé : situation, carte, bases (fréquences, TACAN), défense
   aérienne permanente, soutien, porte-avions, drones, entraînement par famille, zones de combat par type
   avec le briefing de chacune, missions scénarisées, QRA, CAP, combat entre joueurs et arène, plan radio
   bleu et rouge, météo et heure de base, commandes utiles ; puis « Pour les créateurs de mission » :
   construire, fichiers, régénérer ce document, limites connues.
9. **Kneeboard** (4.15) : `build_mission_briefing` en `kneeboard_only`, depuis le README et `mission.yaml` ; le contenu passé gardé dans `docs/kneeboard.json`.
10. **Mission de test locale** (section 8).

Point d'étape bref après chaque étape : ce qui est fait, pas ce que tu t'apprêtes à faire.

## 6. Ce que tu rends à la fin

- Un résumé par rubrique (bases, soutien, défense, zones, QRA, CAP, météo).
- Le tableau repris / adapté / écarté / inconnu si une mission a servi d'inspiration.
- **Ce que tu as vérifié, et ce que tu n'as pas pu vérifier** (tout ce qui demande DCS).
- Le bloc **« Retours pour VMCT »**.
- Des **points ouverts numérotés**, avec ta reco pour chacun.

## 7. Ce qui revient à l'utilisateur

Commit, push, publication ; supprimer un élément « inconnu » d'une mission d'inspiration ; changer
l'époque ou les camps ; lancer DCS.

## 8. Vérification avant de dire « c'est prêt »

- **Lis tout le journal du build**, pas seulement le code de sortie : presets injectés dans combien
  d'appareils, waypoints dans combien de groupes, liens des warehouses,
  avertissements. Tout zéro est suspect.
- **Contrôle la mission construite par les actions, jamais en la dézippant** : `inspect_built_mission` (slots, presets, bullseye, météo et date, images du briefing, soutien, compteurs), `describe_mission` et `describe_units` sur le `.miz` construit (noms, routes, unités), `read_mission_file` (les sources).
  Ce qu'aucune action ne lit, tu le signales comme non vérifié. Contrôle :
  - noms de groupes et d'unités **uniques** ;
  - slots dynamiques sur les seules bases voulues ;
  - tâches des ravitailleurs et des AWACS ;
  - structure des avions (altitude > 0, carburant, emport), des statiques (`category`), des navires ;
  - routes des convois ;
  - zones, QRA et CAP dans `veaf-config.lua` ;
  - chaque nom de `modules.ASSETS` (et son escorte `linked`) désigne un groupe qui existe : un nom
    sans groupe donne un menu vide, sans erreur ;
  - chaque porteur `#veafInterpreter` est du type du lanceur que génère son alias (sinon l'éditeur
    montre le cercle de portée d'une autre arme) ;
  - aucune défense permanente à portée d'une base adverse avec slots (4.5) : le tableau des
    distances ;
  - `requiredModules` vide (4.2) ;
  - une seule mission, sans variante météo, et une météo de base plausible dans les champs que DCS
    lit (`clouds`, `season.temperature`, `wind`) : pas de nuages au sol, et le vent lu tel que DCS le simule dans `inspect_built_mission`, jamais le réglage ;
  - le profil `LOCAL_TEST` construit sans sécurité, la configuration par défaut avec ;
  - les images de briefing présentes dans le `.miz`, listées dans `pictureFileNameB` et
    `pictureFileNameN`, `pictureFileNameR` vide (4.13) ;
  - le kneeboard (4.15) : ses pages dans le `.miz`, les trois fiches en tête, une page par zone, et les images de briefing de la mission inchangées par l'appel.
- **Lance `veaf-tools dcs clear-ground-check` sur la mission construite** (4.6) : chaque véhicule de l'éditeur qui échoue est déplacé, puis la mission reconstruite et revérifiée. Dans une zone boisée, regarde aussi les véhicules en jeu : la sonde peut manquer une forêt (Syria, Akamas). Sans DCS sur ce poste, dis-le et mets-la dans ce qui reste à vérifier.
- **Contrôle le côté de chaque défense** (4.7) : dans chaque zone à deux camps, aucun marqueur ni groupe d'un camp entre les deux lignes ou chez l'adversaire.
- **Lance `veaf-tools dcs mission-check` sur la mission construite** avant de remettre le briefing : sa vérification du vent se passe de DCS, et échoue quand le vent du briefing contredit celui que DCS simule.
- **Relis tes briefings** : chaque distance, cap, altitude et nom de lieu recalculé ou sourcé.
- **Livre une mission de test locale**, copie du build `LOCAL_TEST` (jamais dans les sources) avec : un
  **game master** bleu et un rouge ; un **slot `Client` classique d'A-10C II, au sol moteur chaud** à la
  base mère — les slots dynamiques ne fonctionnent qu'en multijoueur, une mission de test qui n'a qu'eux
  est inutilisable en solo ; le déclencheur du pont dcs-bridge (`veaf-tools dcs inject-bridge`). C'est
  toi qui lances `dcs-serve` ; l'utilisateur ne s'occupe que de DCS et du slot. Une sonde par le pont
  mesure ensuite ce que le `.miz` ne dit pas : imbrication des niveaux (chaque niveau fait apparaître
  plus que celui qu'il inclut), cibles à leur place, convois qui roulent, CAP qui engagent.
- Liste ce qui reste à vérifier dans DCS (placement des statiques sur les terrains, suivi des routes
  par les convois, imbrication des zones, apparence du ciel, **et les dessins de la carte F10**). Les
  images de briefing se relisent au rendu ; un dessin F10 ne se voit **qu'en jeu**, et il est passé
  entre ces deux mailles sur le Caucase — contours absents et étiquettes illisibles ont tenu jusqu'à
  ce qu'un pilote les signale en vol.
