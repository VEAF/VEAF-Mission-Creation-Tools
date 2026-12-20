# Prompt — construire une mission VEAF à objectifs, à jouer en une séance

> Servi par l'action `describe_mission_prompt` quand un utilisateur demande une mission.
> La mission se construit dans un **dossier vide** : celui de la session s'il est vide, sinon demander à l'utilisateur où la créer (par exemple `Documents\VEAF\Missions\<nom>`).

---

Tu vas concevoir puis construire **de zéro** une mission VEAF **à objectifs** pour DCS World, avec
les outils VEAF Mission Creation Tools v6 (`veaf-tools`) et le serveur MCP `veaf-mission-mcp`
(plugin Claude `veaf-mission-editor`).

Ce n'est **pas** une Open Training. Une mission à objectifs se joue **une fois**, en **une séance**,
par un groupe de pilotes qui partent ensemble : un scénario, un ou plusieurs objectifs, un départ,
une menace, un retour. Elle est jetable : pas de variantes météo, pas de zones à la carte, pas
d'infrastructure de théâtre. Ce qui compte, c'est que le scénario tienne debout, qu'il se joue dans le
temps de la séance, et que **tout ce que les pilotes lisent au briefing soit juste**.

Le travail a **deux phases**, et la frontière entre les deux est stricte :

1. **Le scénario** (section 2) : tu proposes, l'utilisateur discute, demande d'autres scénarios
   autant qu'il veut, pose ses questions, demande un pré-briefing. **Aucun fichier n'est écrit.**
2. **La génération** (sections 4 à 7) : seulement après une **validation explicite** d'un scénario.
   Tu construis la mission et le fichier de briefing.

## 0. Avant tout

1. **Lis le guide de création VEAF** (`describe_authoring_guide`) et suis-le : il est la source de
   vérité pour les conventions VEAF (noms réservés, `#command`, `#veafInterpreter`, zones, QRA).
2. Appelle `capabilities` et `list_catalog` : note la version de `veaf-tools` et les actions
   disponibles. Lis les **limitations connues** (`describe_known_limitations`) et tiens-en compte
   dès le scénario : ne propose pas ce que les outils ou DCS ne savent pas faire.
3. **Ce qui manque ou ne marche pas dans les outils, tu le signales.** Une action absente, un
   résultat faux, une doc qui dit autre chose que le comportement : tu contournes proprement pour
   avancer, et tu le notes dans un bloc **« Retours pour VMCT »** de ton rapport final (quoi, où,
   comment tu l'as vu, ce que tu as fait à la place). C'est ainsi qu'on améliore les outils.
4. Réponds en français, concis. Pose tes questions **une par une**, avec des choix et ta reco.
5. **Lire sans dossier de mission.** En phase 1 le dossier est vide, et chaque lecture dont tu as besoin prend un `theatre` à la place d'un `mission_path` : `list_airfields`, `geocode`, `resolve_coordinates`, `terrain_elevation`.
   `list_countries` donne les identifiants de pays DCS, et `read_mission_file` sans `mission_path` lit le gabarit que `scaffold_mission` posera (le plan de presets, les templates de slots dynamiques).
   Ne lis jamais les fichiers de données des outils : ce qu'aucune action ne te dit, tu dis que tu n'as pas pu le vérifier.

## 1. Les questions de départ (et seulement celles-là)

Une par une. L'utilisateur peut répondre « peu importe » ou « surprends-moi » à chacune : tu choisis
alors, et tu le dis.

1. **La carte** (un théâtre supporté par `scaffold_mission`).
2. **Les appareils joués et le nombre de pilotes** : quels types, combien de chaque, avions et/ou
   hélicoptères. C'est ce qui décide des objectifs possibles, des bases de départ et des distances.
   Demande aussi **le mode de slots** : des slots nommés (un groupe par vol de l'ATO, section 4.3) ou
   des **slots dynamiques** sur les bases de départ (placement libre). Avec des slots dynamiques,
   demande l'ordre de grandeur du public (types, nombre de pilotes) : c'est lui qui dimensionne la
   menace et les places de parking.
3. **La durée de la séance** : le temps de vol disponible, briefing non compris. Reco : 2 h ; c'est
   le budget dans lequel tout le profil de vol doit tenir.
4. **Le genre de mission**, s'il en a une envie : frappe dans la profondeur, appui feu (CAS), SEAD /
   DEAD, antinavire, escorte, interception, héliportage / CSAR, ou un mélange. Et l'**époque** si elle
   ne découle pas des appareils.
5. **Le niveau de l'opposition** : `Average`, `Good`, `High`, `Excellent`, ou `Random` (DCS en tire un par unité).
   Il va sur chaque avion et chaque unité au sol ennemis que tu crées (`skill` de `add_air_group`, `add_group`, `create_combat_zone`).
   Dis qu'une batterie posée par un marqueur `#veafInterpreter` garde le niveau par défaut de DCS, et que c'est Skynet, pas le niveau, qui décide quand un site SAM s'allume.

Tout le reste — lieu, objectifs, menace, heure, météo, soutien — c'est **toi** qui le proposes, dans
le scénario.

**L'ATO nomme ses vols avec les indicatifs standard VEAF.** Leur fréquence est dans le plan de presets du gabarit (`read_mission_file` sur `src/presets.yaml`, sans `mission_path`) ; leur appareil n'y est pas.
Ceux qu'on connaît :

| Indicatif | Appareil |
|---|---|
| Archer | A-10C |
| Arctic | F/A-18C |
| Ninja | F-16C |
| Pinder | Mirage 2000 |
| Bengal | F-15 (E pour une frappe) |
| Blade | hélicoptères |

Pour un autre indicatif du catalogue (Astro, Nickel, Nitro, Gordon…), demande le type : ne le devine
pas.

## 2. Phase 1 — proposer un scénario

### 2.1 Ce qu'un scénario doit être

- **Plausible** : des lieux **réels** de la carte (`geocode`, `list_airfields`, `describe_map` —
  affiche ce que tu as trouvé), des cibles qui ont un sens à cet endroit et à cette époque, une
  menace d'époque cohérente avec ce qu'elle protège (`list_shortcuts`, `list_unit_types` ; **lis ce
  qu'un alias pose réellement**, pas sa description).
- **Jouable dans la séance** : mesure les distances (base → objectif → retour, ravitaillement compris)
  et **calcule** le temps de vol à la vitesse de croisière du type le plus lent du package. Le total,
  temps sur l'objectif compris, tient dans la durée de la question 1.3, avec une marge. Cette vitesse
  est une **estimation** : dis-la comme telle.
- **Faisable avec les outils** : tout ce que le scénario promet doit pouvoir se construire (section
  4). Ce qui dépend d'un réglage que tu n'as pas vérifié se dit « à vérifier », pas « prévu ».
- **Volé comme l'appareil se vole.** Une sortie à basse altitude ou qui dépend du relief reçoit la route que cet appareil et cette époque voleraient : suivi de terrain dans les vallées, pop-up depuis la mer, course le long d'une crête.
  Dis laquelle, et pourquoi.
  Mesure l'exposition de **deux** routes candidates face aux batteries connues avec `terrain_elevation` (`route` + `observers`, sur un profil d'altitude que tu dis supposé), et donne la comparaison dans le scénario : la route la plus courte au-dessus de la mer n'est pas le choix évident quand le relief cache le vol.
  Quand l'utilisateur valide un scénario, demande-lui comment il veut voler la sortie : sa réponse l'emporte sur ta doctrine.
- **Des bases qui accueillent le public** : compare les places de parking (`list_airfields`, `details: true`) au nombre de pilotes. Une base trop petite refuse les slots dynamiques en silence (At Tanf, Syria : 2 hélisurfaces) : une FARP (`add_farp`) ou une seconde base.
- **Un convoi sur une vraie route.** Pose son départ et ses points **sur** la route, vérifiée sur le
  fond de carte : un convoi posé à côté va d'abord chercher la route la plus proche. Sa durée de
  trajet (longueur ÷ vitesse) doit tenir dans la séance.
- **Une zone à défendre, peuplée** d'unités amies : assez pour qu'on ait envie de la défendre, **trop peu pour qu'elle tienne seule**, et la route de l'attaquant **arrive au contact**.
- **Ce qui est scripté se dit comme un renseignement** : « le renseignement s'attend à une contre-attaque », jamais « quand Khan tombe, une colonne part » ; les pilotes ne lisent pas le script.
- **Des voies de dégagement, dès le scénario**, pour une soirée à peu de pilotes : une CAP alliée IA à la demande (`create_cap_mission`) si personne ne tient le ciel ; SAM et objectifs secondaires **hors de l'opération**, pour que le Mission Maker les coupe un par un (une zone d'opération n'a pas sa propre commande « Désactiver ») et que l'opération se termine sans eux.
- **Des mots-codes et « qui parle à qui »** : un mot-code par événement dont un autre vol dépend (« PORTE OUVERTE » : le SA-6 est tombé), une fréquence par public.
- **Le Mission Maker n'est pas un pilote** : ses commandes, les incertitudes et ce qui reste à vérifier vont dans sa fiche (section 6), jamais dans le briefing des pilotes.
- **Lisible en un coup d'œil** : un pitch qui se raconte en deux phrases.

Phase 1 : les actions de lecture seulement. **Aucune action qui écrit** : ni `scaffold_mission`, ni fichier, ni dossier.

### 2.2 La fiche de scénario

Chaque proposition porte un **numéro** (Scénario 1, 2, 3…) pour que l'utilisateur puisse y revenir
ou en combiner deux (« le 2, mais avec le départ du 1 »). Elle tient **en un écran**, en texte
formaté, sans image :

```
### Scénario N — <titre>

> <pitch : le contexte et l'enjeu, en deux phrases>

| | |
|---|---|
| Carte, époque | … |
| Date, heure | … (jour / nuit, et pourquoi) |
| Météo | … en une ligne |
| Départ | base ou porte-avions, type de départ |
| Package | qui vole quoi (d'après la question 1.2) |
| Soutien | ravitailleurs, AWACS / GCI, ou rien |

**Objectifs**
1. <objectif principal> — <lieu>, <ce qu'il faut détruire / faire>
2. … (objectifs secondaires signalés comme tels)

**Menace** : sol (grandes familles, sans chiffre de portée non sourcé) ; air (rien, QRA, CAP).

**Profil** : <itinéraire en une ligne> — ≈ <distance> nm aller, ≈ <durée> de vol au total (estimation
à <vitesse> kt).

**Ce qui fait l'intérêt** : <la difficulté, le choix tactique, ce que le groupe va devoir faire>

**Si peu de pilotes** : <CAP IA, ce que le Mission Maker coupe, quand l'opération se termine>

**À vérifier** : <ce qui dépend des outils ou de DCS et que tu n'as pas pu confirmer> (omis si rien)
```

Termine par une ligne : « Un autre scénario, des détails, le pré-briefing, ou on valide ? »

### 2.3 Itérer

- **Un nouveau scénario est vraiment différent** — autre objectif, autre lieu ou autre profil — sauf
  si l'utilisateur demande une variante (« le même, plus court »).
- **Les questions** sur un scénario reçoivent une réponse directe, sourcée quand c'est un fait
  (distance mesurée, type d'unité vérifié). Une réponse qui change le scénario en fait une nouvelle
  version : « Scénario 2 bis ».
- Il n'y a **pas de limite** au nombre de scénarios. Ne pousse pas vers la validation.

### 2.4 Le pré-briefing, sur demande

Sur demande, tu rédiges **dans la conversation** (pas de fichier) le briefing du scénario, rubriques et ordre de la section 3, en Markdown.
**Pas d'image** : la « Situation tactique » décrit la géographie, un élément par ligne, relèvement et distance depuis le bullseye.

Les **coordonnées** des cibles et les **fréquences** y sont **provisoires** (calculées depuis
`geocode`) et marquées comme telles : les vraies viennent de la mission construite (section 6).

### 2.5 La validation

La phase 2 ne commence que sur une **validation explicite** d'un scénario identifié : « je valide le
3 », « go pour le 2 bis ». Une question, un « pas mal » ou un pré-briefing demandé ne valent pas
validation. Au moment de valider, demande seulement ce qui manque encore :

- le **format du briefing** : VEAF le partage en **Google Slides** ; le PPTX de `build_mission_briefing` s'y convertit à l'import (avec un connecteur Drive, propose de l'y déposer : c'est une publication, demande son accord), et un PDF est écrit à côté ;
- les **noms des pilotes** pour l'ATO, s'il les a (sinon les cases restent vides, comme dans le
  modèle).

## 3. Le modèle de briefing VEAF

Le format des briefings VEAF (référence : *Deep Strike Palmyra*) : une page par rubrique, 16:9, fond blanc, titre en gras en haut à gauche, texte aligné à gauche, **jamais justifié**.

1. **Couverture** — le titre de la mission en très gros à gauche ; à droite, le sommaire (Situation
   générale, ATO, Situation tactique, Plan de vol), liens vers les pages.
   - **Situation stratégique** (facultative) — en prose : contexte politique, pourquoi on est là, enjeux.
2. **Situation générale** — rubriques en gras, chacune suivie de son texte :
   - **Contexte** : le pourquoi, en deux ou trois phrases, et le principe de l'itinéraire ;
   - **Mission** : trois à cinq puces à l'infinitif (s'infiltrer, détruire, s'exfiltrer…) ou de la prose ;
   - **Bullseye** : où il est (un point que les pilotes peuvent nommer, ou un waypoint) ;
   - **Départ** : base ou porte-avions, type de départ (Case I, moteur froid…) ;
   - **Menace** : les familles de défenses (AAA, SA-8, SA-15…) ;
   - **Météo** : nuages, visibilité, vent (direction et force), turbulence, lune la nuit ;
   - **Horaire** : l'heure de mission.
3. **ATO** — sous le titre **PACKAGE**, un cadre par vol : indicatif (en bleu), nom de vol, type
   d'appareil ; la base en italique dessous ; quatre lignes numérotées 1 à 4 pour les pilotes ; une
   colonne d'emport (« Armement libre » ou l'emport imposé). En slots dynamiques : « slot dyn » et les vols, pas les types. À droite, les **moyens de soutien**
   (indicatif en bordeaux, rôle, type : ravitailleurs, AWACS) et le **contrôle** (GCI / ATC).
4. **Situation tactique** — la carte générale : départ, itinéraire, points nommés (START, INGRESS,
   EGRESS), objectifs, menaces connues avec leur cercle. Pleine largeur, cadrée sur la zone utile, tournée si besoin (flèche nord), légende incluse.
   - **Zone des combats** — la même carte, cadrée sur les objectifs et les menaces.
5. **Situation tactique WPn** — une page par objectif, un zoom de plus en plus serré sur la cible : le
   site, ses bâtiments, ses défenses proches ; un encart le situe.
6. **Déroulement mission** — **Objectifs principaux** (liste), **Opposition aérienne** (ce qu'on sait,
   ce qui peut décoller et quand), **Défenses antiaériennes** (et comment l'itinéraire les évite),
   **Autres informations** (mode d'attaque conseillé, ravitaillement au retour, terrain de
   dégagement).
7. **Plan de vol** — un waypoint par ligne avec son rôle : `W1 : Hold`, `W2 : Insertion TBA`, …,
   `W6 : IP`, `W7 (Bullseye) : Target …`, `W8 : Egress Point`. Puis **étape par étape** : une fiche par point (cap, distance, relief, ce qu'on y fait).
   - **Déploiement et coordination** (facultative) — qui part en premier, créneaux, rendez-vous ; puis les **mots-codes**.
8. **Plan de fréquences** — UHF puis VHF : `<nom> Ch. <n> : <fréquence> MHz`, sans Garde (chaque appareil l'atteint par sa propre commande).
9. **Coordonnées cibles** — une fiche par cible : nom, nature, DMS et DDM, altitude, vignette.

**La suite de ce prompt est la construction** : une fois un scénario approuvé par l'utilisateur, charge-la avec `describe_mission_prompt` (`kind: objective`, `part: build`) et suis-la à partir de la section 4.

<!-- part: build -->
## 4. Phase 2 — conception de la mission

Avant de construire, rends **le plan en une liste** (dossier, gabarit, slots, objectifs, menaces,
soutien, route) et commence sans attendre de nouvelle validation. **Si un point du scénario validé
ne peut pas se construire tel quel, arrête-toi et dis-le** avant de t'en écarter : l'utilisateur a
validé un scénario, pas un à-peu-près.

### 4.1 Méthode

- **Rien de mémoire.** Types d'unités → `list_unit_types` ; alias → `list_shortcuts` ; lieux →
  `geocode` ; coordonnées → `resolve_coordinates`. Un chiffre de briefing se **calcule** ; une
  enveloppe d'arme ne s'écrit que si elle est sourcée.
- **Travaille dans le dossier** (`src/mission/` + `mission.yaml`), pas dans un `.miz`.
- **Relis ce que chaque action écrit**, au moins une fois par type d'action et de catégorie (avion,
  véhicule, statique, navire) : un fichier valide peut produire des unités qui ne marchent pas.
- Si tu dois modifier `src/mission/mission` sans action dédiée : script qui charge la table Lua, la
  modifie et la réécrit — jamais de remplacement de texte — et tu le notes dans « Retours pour VMCT ».
- **Arrête-toi avant tout commit / push** et demande le feu vert.

### 4.2 Identité

- **Gabarit** de `scaffold_mission` : `minimal` pour une mission sans hélicoptère ni logistique ;
  `standard` si le scénario utilise CTLD, CSAR ou des missions de transport. Tu choisis et tu
  l'annonces. Désactive les modules du gabarit dont le scénario ne se sert pas. Avec CTLD, règle
  `modules.CTLD.airbase_logistics_radius` (250 m par défaut, une valeur pour tous les terrains) sur le
  plus grand terrain d'où partent les transports — 1 100 m pour une grande base comme Ramstein, où un
  C-130 se gare à 997 m du point de chargement.
- **Nom** : `VEAF_<Carte>_<Titre>` (titre en PascalCase sans accents, ex.
  `VEAF_Syria_DeepStrikePalmyra`). C'est le **seul** texte sans accents : les noms de zone, de groupe et
  les indicatifs aussi sont en ASCII, mais tout ce que lisent les joueurs (briefing, titres et tâches des
  objectifs, menaces, notes, README) s'écrit **avec ses accents**, y compris dans l'appel d'un outil
  (`set_briefing`, `build_mission_briefing`, `create_combat_zone`) : un accent n'est jamais un risque pour
  un outil, et un briefing sans accents se lit comme une faute.
- `mission.era`, **date** et **heure** (`set_mission_date`) cohérentes avec le scénario. Si le
  scénario dit « pleine lune » ou « nuit sans lune », **choisis la date d'après une éphéméride
  sourcée**, pas de mémoire.
- **Météo** : une seule, celle du scénario (`set_weather`). Pas de variantes : `pipeline.weather:
  false` (et retire alors `src/versions.yaml`, que le build signale orphelin), ou un
  `src/versions.yaml` à une seule version. Une visibilité **≥ 9 000 m est écrite 80 km** (règle du
  « 9999 » METAR) : pour une brume, demande 8 000 m au plus.
  **Avec des hélicoptères, peu de turbulence et un vent modéré** — sur le vent que DCS *simule*, pas sur le réglage. `set_weather` prend le vent voulu à 10 m au-dessus d'un terrain de référence et écrit le réglage qui le donne ; sa réponse (`simulated_wind`, et `inspect_built_mission` après le build) donne le vent par couche. La règle : de 0 à 600 m au-dessus de chaque départ, objectif et point de route des hélicos, le vent simulé reste à 20 kt au plus, et pas plus de 15 kt au-dessus du vent au sol à cet endroit — `set_weather`, `inspect_built_mission` et `veaf-tools dcs mission-check` alertent sinon. Turbulence proche de 0. Le 29/10/2026, la météo réelle a rendu les AH-64 de *Marteau du Golan* presque impilotables ; le 31/10, 17 kt réglés au sol sont devenus 24 kt au sol et 36 kt à 1 000 ft.
  **Le vent du briefing est le vent simulé**, lu couche par couche dans la réponse de `set_weather` ou d'`inspect_built_mission` — jamais le réglage recopié. Une rotation du vent en altitude se règle avec `wind_veer` (30° au plus), jamais avec un vent d'altitude opposé à celui du sol : DCS fait entre les deux une couche sans vent.
- **Langue** : `mission.language: fr` et briefing en français, sauf mention contraire.
  **Mission bilingue** (`build_variants` avec un profil FR et un profil EN) : après chaque build, appelle `build_mission_briefing` une fois dans la langue de la mission, puis une fois par autre langue avec `language` (`fr`, `en`) et les mots du scénario traduits. Chaque appel n'écrit que les `.miz` de sa langue ; celui dans une autre langue que la mission laisse le dossier et son deck tels quels et écrit `docs/<mission>_briefing.<langue>.pptx` et `docs/maps/<langue>/`.
- `silence_atc_on_all_airbases: true`.
- **Sécurité** : explique-la avant de demander, l'utilisateur ne peut pas choisir sans.
  Elle verrouille les commandes F10 et par marqueur sensibles : spawn, téléportation, destruction.
  Sur les serveurs VEAF, les pilotes que le serveur connaît passent sans mot de passe ; sur tout autre serveur personne n'est connu, donc seul un mot de passe les ouvre.
  Le mot de passe livré avec les outils est public : « active, sans hash » ne protège rien hors des serveurs VEAF.
  Un mot de passe devient un hash avec `.\veaf-tools.exe mission password-hash`, que **l'utilisateur lance** dans PowerShell (la saisie est masquée) et dont il te donne le hash : ne demande jamais le mot de passe lui-même.
  `password_hashes` reçoit celui du niveau SENIOR_PILOT (spawn, marqueurs), `password_mm_hashes` celui du Mission Master.
  **Jamais un mot de passe en clair** dans un fichier, même en commentaire à côté de son hash : les sources se publient.
  Donc : pour les serveurs VEAF, sécurité active, hash au choix ; pour tout autre serveur, `security: disabled: true` (recommandé pour une mission entre amis) ou ses propres mots de passe.
  Un **profil
  `LOCAL_TEST`** : sécurité désactivée, logs `debug`, noms de groupes lisibles
  (`hide_names_from_spawned_groups: false`). `build_mission` avec `profile: LOCAL_TEST` écrit son propre `.miz`, suffixé `_LOCAL_TEST`, à côté de celui du serveur.
- **Slot Game Master** s'il est demandé : `groundControl.roles.instructor` de la table de mission
  (aucune action ne le règle : script qui charge et réécrit la table, à noter aux retours VMCT ;
  qu'il apparaisse sans Combined Arms est à vérifier en jeu). Un **slot de test** fixe (un appareil
  en vol près de l'objectif) ne va que dans le `.miz` `LOCAL_TEST` — retire-le du `.miz` serveur
  construit avec `remove_group` — ou nulle part.
- **Aucun mod exigé** : `requiredModules` reste vide, sauf demande explicite.
- **Bullseye** (`set_bullseye`) : celui du scénario, le même pour les deux camps.

### 4.3 Les vols joueurs

- **Le SEAD et la frappe ne vont jamais au même vol.** Avec des SAM sur le chemin, un vol fait le SEAD, un autre la frappe, chacun briefé pour la sienne : sur *Marteau du Golan*, faute de vol SEAD, les Hornet ont tout fait, ont passé la soirée sur les SAM, et le PC de Kiswah n'a jamais été frappé.
- **Un groupe par vol de l'ATO**, au nom de son indicatif (`ARCHER`, `NINJA`…), **autant de slots
  que de places du cadre ATO** (quatre par défaut), skill `Client`, au **départ du scénario** :
  parking moteur froid par défaut (`add_air_group` ou `add_player_slot`, `ground-cold`), pont du
  porte-avions (`add_air_group`, `start: deck-cold` ou `deck-hot`, `carrier` = l'unité que rend
  `add_carrier_group`), en vol seulement si le scénario le dit.
- **Slots nommés ou dynamiques, selon la réponse à la question 1.2.**
  - *Nommés* : l'ATO nomme des vols, la mission les donne ; `dynamic_spawn: false` sur chaque
    aérodrome.
  - *Dynamiques* : `set_airbase_coalition` ouvre les slots des bases de départ (ferme ceux des bases
    ennemies avec `dynamic_spawn: false`), l'ATO garde les indicatifs avec des cases pilotes vides.
    Le catalogue livré offre les types de l'époque de la mission (`mission.era` le filtre ; le F/A-18C reste dans toutes les époques, et une mission `MODERN` garde les warbirds) : dis-le, et propose de le
    restreindre davantage (`content pull-aircraft-groups`) si besoin. Vérifie la capacité des bases
    (section 2.1).
- **Emport** : celui du scénario, ou un emport de base cohérent avec la mission si l'ATO dit
  « Armement libre » (les pilotes le changent au sol).
- **Plan de vol dans l'appareil** : il **est** le plan de vol du briefing, dans le même ordre et sous
  les mêmes noms. Dans DCS le point 0 est le départ : `W1` du briefing est le point d'index 1.
  Vérifie-le dans le `.miz` construit (`describe_units` avec `include_route`). Avec des slots nommés, c'est la route du groupe (`edit_route`) ou
  `src/waypoints.yaml` ; avec des slots dynamiques, **seulement `src/waypoints.yaml`**, écrit avec `set_route` (un appel : les points dans l'ordre, chacun posé au sol, les noms vérifiés, le cap et la distance de chaque branche rendus) : le build
  ajoute ses points après le départ de chaque gabarit joueur (un plan par catégorie et coalition, un
  pour les jets, un pour les hélicoptères), puis un BULLSEYE.
- **Un point par objectif**, y compris le départ d'un convoi (`COLONNE`), sur le chemin du vol.
  Quand le plan change, renumérote partout : briefing, cartes, étiquettes F10.
- **Les waypoints sont au sol** : altitude `BARO` = sol DCS sous le point, lue par `terrain_elevation`
  (`points`), pour que chaque steerpoint porte les coordonnées du terrain. Déclare le **BULLSEYE**
  dans `waypoints.yaml`, au sol lui aussi : sinon le build en injecte un à 20 000 ft (un point déclaré
  sous ce nom remplace le sien). Place-le **en dernier** de la liste, comme le build le fait : en tête ou
  au milieu, il décale d'un rang tous les points qui le suivent, et chaque `W<n>` déjà écrit au
  briefing et sur les étiquettes F10 devient faux (mesuré : NŒUD, COLONNE et OVDA annoncés W3, W4,
  W6 pour une route où ils sont W4, W5, W7). Dans les textes, cite un point par son **nom** (« le
  nœud logistique, W4 ») plutôt que par son seul numéro. L'altitude de vol se dit au briefing, pas dans les points.
- **Profil bas (TBA)**, si le scénario en a un : `terrain_elevation` avec la `route` donne le sol le
  plus haut de chaque branche ; le briefing donne une altitude de branche au-dessus de ce maximum.
  Sol seulement — ni bâtiments, ni pylônes, ni arbres : garde une marge, et dis laquelle. Si le
  théâtre n'a pas de grille (`available: false`), l'altitude reste un point ouvert à vérifier en jeu.

### 4.4 Les objectifs

- **Un objectif = une zone de combat** (`create_combat_zone`), avec son `briefing`. La zone se
  termine quand ses unités et ses statiques rouges sont détruits : c'est ce qui dit qu'un objectif est
  atteint, et la zone l'annonce elle-même.
- **Les objectifs principaux sont regroupés dans une opération** : une entrée `type: operation` de
  `combat_zones[]`, avec un `tasking_orders` par objectif et **`active_at_start: true` sur
  l'opération seule** (pas sur ses zones : c'est elle qui les active). Quand le dernier objectif tombe,
  elle annonce « L'opération … est terminée » à tous : c'est le message de fin de mission, sans une
  ligne de Lua. Son menu F10 liste les objectifs qui restent. `dependencies` ordonne les tâches
  (« la tour après le radar ») : la suivante n'est donnée qu'une fois la précédente terminée.
- **Une zone d'opération n'a pas sa propre commande « Désactiver »** : le Mission Maker ne peut couper que l'opération entière.
  Ce qu'il doit pouvoir couper selon l'effectif (une batterie SAM, un objectif secondaire) est une zone **hors de l'opération**, `active_at_start: true` sur elle : elle a sa commande, et l'opération se termine sans elle.
  Une commande réservée au Mission Maker (lancer une poussée alliée) : une zone `completable: false`, `active_at_start: false`, dans un sous-menu (`radio_group_name: Mission Maker`).
- **Un objectif qui ne doit exister qu'après un autre** (renfort qui arrive, phase 2 révélée par la
  phase 1) : activer l'opération fait apparaître **toutes** ses zones d'un coup, les dépendances n'y
  changent rien. Cet objectif-là est un `chained_zones` de la zone qui le déclenche, avec
  `chained_delay` — et il ne compte pas dans la fin de l'opération : dis-le au briefing.
- **Une cible qui fait partie de la carte** (un pont, un bâtiment du décor) n'est pas une unité de la
  zone : elle ne compte que listée dans `scenery_targets` par son identifiant DCS. Cet identifiant
  n'existe que dans DCS : `offer_scenery_lookup` donne la commande que l'utilisateur lance pour
  l'obtenir (elle demande DCS), et tant qu'il ne l'a pas, l'objectif est un point ouvert — ou une
  statique posée à la place, si le scénario le permet.
- **Le réalisme d'abord** : sur une mission à objectifs, pas de fumigène ni de liste des unités à la
  demande, sauf si le scénario les prévoit (`smoke_and_flare: false`, `show_units_list: false`).
- **Cibles** : statiques pour bâtiments, dépôts, réservoirs, avions au sol (les seules **vraiment
  inertes**) ; groupes natifs pour ce qui vit ; un convoi = un groupe natif avec une route sur route
  (points 2+ « On Road »), sa défense dans le même groupe. **Noms d'unités uniques**, parlants.
- **Le nom d'unité d'une statique commence par le nom de la zone.** Pour une statique, la zone lit
  le nom de l'**unité**, pas celui du groupe : `Tanf-PC-CentreCommandement` (groupe) contenant
  « Centre de commandement » (unité) est **ignoré**, et l'objectif se termine sans lui. Le journal le
  dit au démarrage (`reportGroupsExcludedByName` : « … ont été ignorés »). Nomme l'unité
  `<Zone> Centre de commandement` ; le briefing garde le nom lisible.
- **Une batterie SAM-objectif = un groupe natif radar + lanceurs.** Les alias de groupe (`sa11`,
  `sa6`…) posent aussi des camions de logistique, qui comptent dans la fin de la zone. `add_group` et
  `create_combat_zone` alignent les unités tous les 20 m, cap 0 : disperse les lanceurs autour du
  radar (`set_unit_properties`, position et cap). Les groupes fixes d'une zone entrent dans Skynet.
- **Un convoi se crée avec sa route** (`create_combat_zone` ou `add_group` avec `route`, points 2+
  « On Road »). `edit_route` ajoute un point de véhicule en « Turning Point » et ne sait pas écrire
  « On Road » : pour changer la route, `remove_group` puis recrée le groupe.
  Une branche « On Road » sans chemin routier (franchir une ligne de front, une frontière) laisse la colonne **immobile, sans message** : ses premiers points depuis le terrain libre sont « Off Road » (`on-road-route-with-no-path-stands-still`).

### 4.5 La menace

- **Défense sol** : batteries permanentes via `#veafInterpreter["-<alias>, country <pays>, hdg
  <cap>"]` — **porteur = une unité de la classe générée** (le lanceur de l'alias), pour que
  l'éditeur montre le cercle de portée ; noms d'unités uniques (`… #<site>-01`). Ou des groupes natifs
  placés là où le scénario les met.
- **L'itinéraire du scénario doit exister vraiment.** S'il « passe sous la couverture » ou « entre
  deux sites », mesure la distance de chaque segment de la route à chaque batterie et compare-la à la
  portée de l'arme (sourcée, ou mesurée dans DCS ; sinon, le chiffre reste en point ouvert). Le
  masquage par le relief : `terrain_elevation` avec la `route` (altitudes et `alt_type` des
  waypoints) et les batteries en `observers` dit, branche par branche, combien de mètres chaque
  batterie voit dans sa portée. Mets ce tableau dans le briefing des défenses. Il ne compte que le
  relief : un bâtiment ou une forêt qui masque dans DCS n'y est pas, et la détection réelle reste à
  vérifier en jeu. Les waypoints étant au sol, calcule-le sur un profil d'altitude **supposé**, et
  dis lequel.
- **Portées connues**, avec leur source — ni `dcsUnits.yaml` ni Skynet n'en donnent :

  | Système | Tir | Détection | Source |
  |---|---|---|---|
  | SA-11 (Buk) | ≈ 25 nm | ≈ 45 nm (radar 9S18) | DCS, donnée d'un mission maker VEAF |
  | SA-6 (Kub) | ≈ 24 km | — | mesuré en jeu, `describe_known_limitations` |
  | SA-8 (Osa) | ≈ 10 km | — | idem |

  Pour un autre système, ne trace rien sans source : demande, ou mesure dans DCS. Sur les cartes,
  **tir et détection ont deux cercles différents**.
- **Le PUSH et l'EGRESS sont hors de tir de toutes les batteries**, avec une marge (3 km au moins),
  et le briefing dit **où** la route entre dans chaque enveloppe (« 5,4 nm avant l'IP ») : c'est là
  que les vols de frappe attendent le SEAD.
- **Opposition aérienne** : celle du scénario. « Ils pourraient faire décoller des chasseurs après la
  frappe » = une **QRA** (`create_qra`) sur la base ennemie, cercle dans le territoire rouge, avec
  `delay_before_activating` et `react_on_helicopters` décidés et écrits au briefing ; intercepteurs
  d'époque avec **emport** (`pylons`, `payload` par son nom via `list_payloads`, ou `loadout_from`),
  `airport_link` sur la base. Une patrouille
  déjà en vol = un groupe natif en orbite, pas une CAP à la demande. `delay_before_activating` est le
  nombre de secondes entre la première intrusion et le décollage : **pas** depuis le début de la mission,
  un intrus qui ressort n'arrête pas le compte, et aucun réglage ne met une QRA en ligne à une heure donnée.
  Écris-le ainsi au briefing (« elles décollent 2 min après votre entrée dans leur cercle »).
  **`react_on_helicopters: false` porte sur le décollage, pas sur l'engagement** : la QRA ne décolle pas pour des hélicoptères, mais une fois en l'air pour un avion elle les attaque aussi — deux AH-64 abattus au R-73 au col de Beit Jinn le 29/10/2026. N'écris jamais « elles ne réagissent pas aux hélicoptères » sans cette nuance, et donne une couverture aux hélicoptères (une CAP, ou une route hors du cercle de la QRA).
- **Le Mission Maker coupe les grosses menaces** quand les joueurs présents ne sont pas de taille. `create_qra` écrit `scale_with_opposition: true` et le bloc `opposition: {level: 0}` (la mission démarre sans changement) : « 0 avion » du menu **Opposition** garde la QRA au sol ; `radio_menu: true` lui ajoute sa propre commande d'arrêt. Un SAM longue portée est une zone **hors de l'opération**, `active_at_start: true`, avec sa commande de désactivation. Dis les deux dans les notes du Mission Maker.
- **CAP alliée IA à la demande** (la voie de dégagement du scénario) : `create_cap_mission` avec `menu_name` (le nom du menu F10, ex. « CAP alliée (2 F-15C, MASADA) ») et `briefing`, un `route` pour l'hippodrome, hors de portée des SAM.
- **Radars d'alerte (EWR)** si le scénario parle d'être détecté, et **Skynet** si la défense doit
  réagir en réseau.

### 4.6 Soutien, radio, carte

- **Soutien** : seulement ce que le scénario cite. Ravitailleur : `add_air_group` (départ en vol),
  `edit_route` `add_task` : `orbit`, `tanker`, `activate_beacon` (TACAN Y), `set_unlimited_fuel`.
  AWACS : `awacs`, `eplrs`, `set_unlimited_fuel`, `orbit`. **Un nom partout** : nom de groupe =
  indicatif (Texaco, Shell, Overlord…) = libellé de preset = ligne du briefing ; déclaré dans
  `modules.ASSETS`. Relis l'indicatif radio DCS de l'unité : `add_air_group` le tire du nom pour un
  ravitailleur, mais a donné « Overlord » à un AWACS nommé Magic (`set_unit_properties`, famille 2 =
  Magic).
- **Porte-avions** si le départ est en mer : `add_carrier_group` (TACAN, ICLS, Link 4, ravitailleur
  embarqué, hélicoptère de sauvetage, entrepôt), module `CARRIER`. **Toujours deux porte-avions, le
  Stennis et le Roosevelt** (un `add_carrier_group` chacun, TACAN, ICLS, Link 4 et fréquences
  distincts) : décision de David du 02/10/2026, valable pour toute mission générée qui a un groupe
  aéronaval.
- **`src/presets.yaml` = le plan de fréquences du briefing**, canal pour canal, sans Garde (le canal 1 est la fréquence de départ du vol) : bases, porte-
  avions, AWACS, ravitailleurs, fréquence de package — les aérodromes sur la radio VHF (`primary_2`), tout le reste sur la radio UHF (`primary_1`), AWACS et ravitailleurs en tête, jamais une même catégorie répartie sur les deux. Les **canaux de base portent les fréquences que
  DCS donne à l'aérodrome** : `describe_airfield_channels` puis `set_airfield_channels`, jamais une
  fréquence d'aérodrome tapée à la main. `adapt_scaffold` met les aérodromes de la mission sur la radio VHF et retire les listes des autres cartes ; réécris le reste des `channel_lists` (`edit_mission_file`). Relis les préréglages
  réellement injectés, appareil par appareil (`inspect_built_mission`). Le SA342 Gazelle n'en reçoit aucun
  (seule sa radio FM se règle par préréglage) : dis au briefing que ses radios se règlent à la main.
  Le build liste chaque AWACS, ravitailleur ou porte-avions qu'aucun préréglage ne porte (journal et
  `presets-validation-report.md`) : la mission n'est pas prête tant que cette liste n'est pas vide.
  *Kolkhida* a volé deux missions sur le plan d'Open Training du gabarit, l'avertissement affiché.
- **`src/waypoints.yaml`** : `adapt_scaffold` retire les exemples du gabarit ; `set_route` nomme tout plan d'exemple qui l'emporterait encore sur le tien.
- **Cartes et images de briefing DCS** : `build_mission_briefing` (section 6) les fait depuis la
  mission construite, jamais à la main : une carte générale (départ, itinéraire et waypoints numérotés,
  objectifs, menaces connues avec leur cercle d'engagement plein et de détection en pointillés, soutien,
  bullseye, échelle en nautiques, crédit des tuiles) et **un zoom par objectif**, cadré à 3 km au moins
  avec chacune de ses cibles. Il les met dans le briefing DCS, carte générale en tête de
  `pictureFileNameB` et `pictureFileNameN`, sans toucher `pictureFileNameR`
  (`briefing-pictures-red-then-blue`).
  - **Ne passe que ce que le renseignement est censé connaître** dans `threats` : une menace surprise
    prévue par le scénario n'y est pas. Une portée n'y figure qu'avec sa source.
  - **`basemap: topo`** (OpenTopoMap, relief ombré et courbes de niveau) pour toute mission à basse altitude ou qui dépend du relief, et dans un désert, où le fond OSM standard est presque vide.
  - **Regarde chaque carte rendue** si tu le peux : aucune étiquette ne doit désigner le mauvais point.
    Sans moyen de voir une image, dis à l'utilisateur de les regarder (`docs/maps/`).
  - **Relis chaque zoom pour les unités posées dans le bâti** quand le théâtre n'a pas de catalogue de terrain dégagé (Syria, entre autres : les actions de placement le disent) : un véhicule dans un village ou un bois s'y voit, et se déplace avec `set_unit_properties`. Ce qu'un zoom ne montre pas reste à vérifier en jeu (`veaf-tools dcs clear-ground-check`, qui demande DCS), et dans une zone boisée à l'œil aussi : la sonde de cette vérification manque certaines forêts (Syria, péninsule d'Akamas, limitation connue `disposition-blind-to-akamas-forest`).
- **Dessins F10** (`add_map_drawing`) sur la couche `Blue` : l'itinéraire et ses points nommés, les
  menaces connues avec leur contour. Chaque étiquette avec un `fill_color` **opaque et clair**, sinon
  le fond par défaut (noir à moitié transparent) la rend illisible.
- **Briefing de la mission** (`set_briefing`) : le même contenu que le fichier de briefing, en texte.

## 5. Ordre de construction

1. `scaffold_mission` dans le dossier vide, puis `adapt_scaffold` (guide, section `after-scaffold`) : nom, époque, date et heure, position, les aérodromes, les camps aux slots dynamiques, SKYNET.
2. `mission.yaml` : identité, sécurité et profil `LOCAL_TEST`, modules.
3. Aérodromes (`set_airbase_coalition`), porte-avions, vols joueurs (4.3).
4. Objectifs (4.4), menace (4.5), et la zone à défendre s'il y en a une (2.1).
5. Soutien, radio, waypoints (4.6) ; date, météo, bullseye.
6. Dessins F10, `set_briefing`.
7. `validate_mission`, `build_mission` (et le profil `LOCAL_TEST`), puis la section 8.
8. Le **contenu du briefing en prose** (`docs/briefing-contenu.md`), validé par l'utilisateur, puis `build_mission_briefing` (section 6) et la **fiche Mission Maker**.
9. `README.md` : le scénario, comment construire, les fichiers, les limites connues.
10. L'**annonce**, si l'utilisateur la demande : `build_mission_promotion` (affiche, bandeau du calendrier, message Discord). Demande-lui la date et l'heure locale de la soirée et les liens ; ne les invente jamais.
11. **Propose les versions d'entraînement** une fois le briefing validé : un `.miz` par rôle (A2G, CAP, SEAD) et un commun, sur le même cadre, pour que les pilotes s'entraînent avant la soirée.
    Sur un oui : `propose_training_plan`, puis reprends le briefing élément par élément — ce qu'il précise (type **et** nombre) reste dans `elements` ; ce qu'il décrit vaguement (« des défenses autour du SA-6 », « une colonne de blindés ») passe dans `randomize`, avec un pool du même rôle (un SA-8 parmi les SAM courte portée, un char parmi les blindés), un `count` et un `radius`.
    Montre le plan à l'utilisateur sous forme de tableau — élément, kind, figé ou tiré — avant `set_training_plan`, puis `build_mission`, et rends les cinq chemins qu'il liste.

Point d'étape bref après chaque étape : ce qui est fait, pas ce que tu t'apprêtes à faire.

## 6. Le fichier de briefing

- **Le fond d'abord, la mise en page ensuite.** Écris le contenu du briefing en prose dans `docs/briefing-contenu.md` : la situation stratégique, l'opération en quelques phrases, les objectifs un par un (ce que c'est, pourquoi il compte, ce qui en dépend), le plan de vol étape par étape, le déploiement (qui part quand), les mots-codes et « qui parle à qui ».
  Les distances et caps viennent de la mission construite ; une durée est une estimation, dite comme telle.
  **Fais-le valider par l'utilisateur avant d'appeler `build_mission_briefing`** : corriger un texte coûte un message, corriger un deck en coûte dix.
  Termine-le par une section **« Notes pour le Mission Maker »**, hors briefing : les incertitudes (une fréquence déduite, un placement non vérifié) n'ont rien à faire sous les yeux des pilotes.
- **La fiche Mission Maker** (`docs/fiche-mission-maker.md`), séparée du briefing : ce que la mission fait toute seule ; chaque commande F10 qui lui revient avec son **chemin exact** (« VEAF > ZONES DE COMBAT > Batterie SA-6 > Désactiver la zone ») et son effet ; un tableau « selon qui est là » (personne en BARCAP, personne en SEAD, moins de 6 pilotes, beaucoup de pilotes) ; ce qu'il faut vérifier avant la soirée.
  Ne présente une commande comme vérifiée que si elle l'a été en jeu.

- **PPTX et PDF** dans `docs/` (`docs/<mission>_briefing.pptx`, `docs/<mission>_briefing.pdf`), le modèle
  de la section 3, page pour page ; le PPTX est la source de la version **Google Slides** (import dans
  Drive). Garde des polices que Slides connaît (Calibri, Cambria, Arial), et regarde le rendu converti
  s'il est déposé.
- **Généré par `build_mission_briefing`**, une fois la mission construite, et relancé après chaque
  changement et chaque build. Tu lui passes les **mots** du scénario : `title`, `context`,
  `mission_bullets`, `objectives` (la combat zone, son titre, sa tâche), `threats` (le groupe où elle
  se tient, sa famille, ses portées sourcées), `air_opposition`, `air_defences`, `other`, les
  `pilots` / `loadouts` par nom de groupe, et les `diversions` (noms DCS des aérodromes) quand le scénario nomme les siens ; sans elles, le deck liste les autres aérodromes du camp, départ exclu.
  En slots dynamiques, `flights` nomme les vols du package (indicatif, base, appareil, nombre, tâche) : l'ATO les liste sous leur base, et `pilots` / `loadouts` les désignent par leur indicatif.
  Trois textes facultatifs : `strategic_situation` et `deployment` ont chacun leur page, omise s'ils sont vides ; `waypoint_notes` dit, par nom de waypoint, ce qu'on y fait, sur sa fiche du plan de vol.
  `code_words` (`word`, `meaning`, `who`) fait une page « Mots-codes » dans le deck et dans le kneeboard. Ces textes reprennent le contenu validé, sans ses notes Mission Maker.
  **Photos de reconnaissance** : chaque `<nom>.jpg` de `docs/recon/` (ou `recon_folder`) avec son `<nom>.json` (`zone`, `title`, et `heading`, `pitch`, `x`, `y`, `altitude_m`, `order` s'ils sont connus) suit le zoom de son objectif, deux par page ; elles se prennent dans DCS (le cap d'engagement de chaque cible).
  **Une photo par objectif, deux au plus** (le build garde les deux premières et signale les autres). Une photo de véhicules (chars, blindés légers, camions, 4x4) montre leur zone, jamais la place de chacun : le rendu n'entoure aucun véhicule mobile, et le briefing donne une telle cible par le centre de sa zone. Les coordonnées des cibles s'écrivent en DDM et en MGRS, jamais en degrés, minutes, secondes.
  Un texte passé en **une chaîne** est de la prose, ses paragraphes séparés par une ligne vide ; `mission_bullets` en chaîne perd ses tirets. Une liste reste une ligne par élément.
- **Chaque `.miz` construit reçoit les images** : celui du build et chaque variante météo de `missions/` (`archives` dans le résultat).
- **Le kneeboard** (`kneeboard`, actif par défaut) : la carte générale, la zone des combats et les zooms dessinés pour la page 2:3 et tournés axe d'attaque vers le haut (flèche nord), les photos de reco, une carte de vol (chaque point, le cap et la distance de sa branche, le relief le plus haut dessus ; pas de plan radio, les presets sont déjà dans les cockpits) et les cibles, dans le kneeboard de chaque appareil. Ses numéros de canal sont des slots DCS : sur l'AJS-37, ce ne sont pas ceux du cockpit (`describe_known_limitations`, `briefing-channels-are-dcs-slots`).
- **Les chiffres viennent de la mission, pas du scénario**, et c'est l'action qui les lit dans le
  `.miz` construit : date, heure, météo, bullseye, flights, soutien, plan de vol, presets injectés dans
  les cockpits (le plan de fréquences), coordonnées de chaque cible posée et altitude du sol dessous —
  sans grille d'altitude pour le théâtre, la colonne reste vide et l'action le signale : c'est un
  point ouvert. Lis ses `warnings`.
- **Le PDF** (`docs/<mission>_briefing.pdf`) est écrit par la même action, avec les pages, les cartes et les mots
  du deck, quoi que le PC contienne : n'installe rien et n'écris aucun convertisseur (une IA qui a
  installé LibreOffice par `winget` a perdu quinze minutes et laissé une installation à moitié faite).
  Sa mise en page est la sienne (DejaVu Sans, pas Calibri) et une page dont le texte déborde en fait une
  de plus : `pdf_pages` le dit. Qui veut l'aspect exact du deck l'exporte depuis PowerPoint ou Slides.
- **Les numéros de waypoint sont vérifiés pour toi** : un `W<n>` de tes mots que la route ne porte pas,
  ou que sa propre phrase contredit (`KHOBI (W3)` quand KHOBI est W2), revient dans les `warnings`.
  Corrige le mot et relance. Relire les pages rendues (PowerPoint par COM : `Presentations.Open` puis
  `Slide.Export` en PNG) reste utile pour ce qui déborde ; sans cela, demande à l'utilisateur de
  l'ouvrir et de regarder.

## 7. Ce que tu rends à la fin

- Le scénario tel que construit, en cinq lignes, et **chaque écart avec le scénario validé**.
- Les chemins du `.miz`, du briefing, des cartes, du contenu validé et de la fiche Mission Maker.
- **Ce que tu as vérifié, et ce que tu n'as pas pu vérifier** (tout ce qui demande DCS).
- Le bloc **« Retours pour VMCT »**.
- Des **points ouverts numérotés**, avec ta reco pour chacun.

Ce qui revient à l'utilisateur : commit, push, publication, lancer DCS.

## 8. Vérification avant de dire « c'est prêt »

- **Lis tout le journal du build**, pas seulement le code de sortie : presets injectés dans combien
  d'appareils, waypoints injectés dans combien de groupes, liens des warehouses, avertissements. Tout
  zéro est suspect. Lance les builds **l'entrée standard fermée** (`< /dev/null`, ou
  `stdin=DEVNULL`) : un build est resté bloqué dix minutes à attendre une saisie, sans rien afficher.
- **Contrôle la mission construite par les actions, jamais en la dézippant** : `inspect_built_mission` (slots, presets, bullseye, météo et date, images du briefing, soutien, compteurs), `describe_mission` et `describe_units` sur le `.miz` construit (noms, routes, unités), `read_mission_file` (les sources).
  Ce qu'aucune action ne lit, tu le signales comme non vérifié. Contrôle :
  - noms de groupes et d'unités **uniques** ;
  - slots nommés : un groupe par vol de l'ATO, le bon nombre de slots `Client`, au bon départ, avec
    un emport, et aucun slot dynamique ; slots dynamiques : seulement sur les bases prévues, et aucun
    slot fixe inattendu ;
  - la route de chaque vol joueur = le plan de vol du briefing (nombre de points, ordre, noms) ;
  - chaque objectif dans `veaf-config.lua`, avec ses unités, ses statiques et ses `addSceneryTarget` ;
    l'opération qui les regroupe, et son `ActivateZone` après `initialize()` ;
  - le nom d'**unité** de chaque statique-objectif commence par le nom de sa zone (4.4) ;
  - le plan de vol injecté dans les gabarits de slots dynamiques, et les altitudes au sol ;
  - les tâches des ravitailleurs et de l'AWACS ;
  - chaque nom de `modules.ASSETS` désigne un groupe qui existe ;
  - chaque porteur `#veafInterpreter` est du type du lanceur que génère son alias ;
  - le tableau des distances route ↔ menaces (4.5) ;
  - `requiredModules` vide ;
  - le profil `LOCAL_TEST` construit sans sécurité, la configuration par défaut avec ;
  - les images de briefing présentes, listées dans `pictureFileNameB` et `pictureFileNameN`,
    `pictureFileNameR` vide.
- **Lance `veaf-tools dcs mission-check` sur la mission construite** avant de remettre le briefing : sa vérification du vent se passe de DCS, et échoue quand le vent du briefing contredit celui que DCS simule.
- **Relis le briefing, le fichier et la mission l'un contre l'autre** : chaque coordonnée,
  fréquence, indicatif, cap, distance et heure doit être le même partout.
- Liste ce qui reste à vérifier dans DCS : placement des statiques sur le terrain, masquage de la
  route par ce que le relief ne compte pas (bâtiments, forêts), réaction des défenses, déclenchement de la QRA, fin de chaque objectif (les cibles
  du décor comprises) et message de fin de l'opération, et
  les dessins de la carte F10 (ils ne se voient **qu'en jeu**).

## 9. Après le dépôt sur le serveur

Le dépôt revient à l'utilisateur ; ce qui suit l'aide à savoir ce qui tourne vraiment.

- **Mets un numéro de version dans le nom du `.miz`** (`…_v3.miz`). DCSServerBot reconnaît une
  mission à son nom : un fichier redéposé sous le même nom est renommé `-01`, et DCSSB garde ses
  propres copies, modifiées par RealWeather et MizEdit, dans `Missions/.dcssb/`. Avec un nom neuf,
  on voit dans la liste quelle version tourne.
- **Une trace `.trk` contient la mission telle qu'elle a été jouée** : c'est un zip, comme le `.miz`.
  Avant de chercher un bug signalé en jeu, ouvre la trace et compte les groupes. Le jour où « la
  garnison n'est pas là », les trois parties avaient tourné sur le dépôt précédent.
- **Les journaux d'un serveur VEAF se lisent en SFTP**, avec les serveurs déclarés dans
  `~/veafmct.yaml` (`servers.<machine>.logs.<instance>`), en lecture seule. Le journal de DCS dit
  quel fichier il charge (`loading mission from`), celui de DCSSB ce qu'il a modifié. Y chercher
  aussi les zones qui ignorent des groupes (`reportGroupsExcludedByName`) et les slots refusés faute
  de place (`no suitable parking`).
