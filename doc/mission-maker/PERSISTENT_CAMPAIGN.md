# Campagne persistante

> Une seule mission qui tourne sur un serveur des semaines durant, dans l'esprit de Foothold : des zones qui changent de camp, un front qui bouge tout seul, l'aviation ennemie, des crédits à dépenser, et une sauvegarde qui reprend là où le serveur s'est arrêté.
> Tout est bâti sur les outils et les scripts VEAF, sans Moose.
> C'est l'autre mode de la [campagne multi-missions](CAMPAIGN.md) : même `campaign.yaml`, mêmes zones, mêmes garnisons, mais la campagne avance pendant le vol et non entre deux missions.

> Cette page est la **référence** : toutes les clés et tous les détails.
> Pour une lecture guidée, partez de la [vue d'ensemble](persistent-campaign/overview.md) : [mettre en place](persistent-campaign/setup.md), [comment ça marche](persistent-campaign/how-it-works.md), [ravitaillement et reconstruction](persistent-campaign/supply.md), [guide du pilote](persistent-campaign/pilot-guide.md), [administrer](persistent-campaign/admin.md).

## Ce que voient les joueurs {#players}

- **La carte F10** montre chaque zone en cercle de la couleur de son camp, son nom, le numéro de son [waypoint](#waypoints) et l'état de sa garnison, et les liaisons entre zones.
  Une zone ennemie affiche « force inconnue » tant qu'elle n'a pas été [reconnue](#intel).
- **Une zone ne change jamais de camp directement** : quand sa garnison est détruite, elle devient **neutre** (grise).
  Une zone neutre se prend en y tenant le terrain : des unités au sol d'un seul camp y restent `capture_seconds` (120 s par défaut) — troupes ou caisse CTLD 2, convoi, groupe `_spawn`, véhicule Combined Arms, hélicoptère **posé**.
  Des hélicoptères posés, seuls, mettent `helicopter_capture_seconds` (600 s), et ne laissent qu'une garnison symbolique : ce qu'emporte un hélicoptère, `helicopter_garrison` fantassins (6) et aucun véhicule, quelle que soit la classe de la zone.
  La carte F10 et la situation montrent le temps qui reste avant la prise.
  La situation (*Campagne* → *Situation*) donne aussi le temps qui reste avant la reconstruction des bâtiments d'un dépôt (« dépôt reconstruit dans 23 min »), avant qu'une livraison puisse reconstruire un bâtiment d'usine détruit, et avant le départ d'une colonne d'assaut du camp qui la lit (« colonne d'assaut du camp rouge au départ de Senaki dans 6 min ») : les assauts ennemis restent inconnus tant que leur colonne n'est pas sur la route.
  La nouvelle garnison apparaît aussitôt.
  Son infanterie tient une seule position, à moins de `infantry_radius` (600 m) du centre de la zone, hors du béton et des bâtiments ; blindés et défense sol-air gardent toute la zone.
  Une garnison déjà dans la sauvegarde garde ses positions : seule une garnison tirée de nouveau (une prise, un nouveau tirage) se place ainsi.
- **Les véhicules d'une garnison bougent** : blindés, artillerie et camions se déplacent dans leur zone de temps en temps, par pelotons, et se dispersent quand ils sont attaqués. Ils ne bougent pas tant qu'un raid de bombardiers est en route contre leur zone.
  L'infanterie, la défense sol-air et les sites SAM sous Skynet restent en place, ainsi que les bâtiments.
  Un véhicule ne s'éloigne jamais de plus de 80 % du rayon de sa zone : la prise de la zone se joue sur le terrain tenu dans ce rayon.
  Le réglage `garrison.behaviour` choisit `wander` (par défaut) ou `static`, pour un créateur qui veut une cible prévisible.
  Ce que la campagne enregistre ne dépend pas de l'endroit où un véhicule se trouve : une zone qui se rendort, se réveille ou se répare retrouve ses véhicules à leur place de tirage.
- **Un pilote au sol après une éjection n'est l'ennemi de personne** : le rescapé que pose le module CSAR ne tient ni ne conteste une zone, ne réveille aucune zone et n'arrête aucun convoi, dans tous les scripts VEAF.
- **Les slots suivent les bases** : un aérodrome pris passe dans le camp du preneur, avec ses slots dynamiques.
  Tous les aérodromes de la campagne ont leurs slots prêts dès la construction, même ceux que le camp des joueurs ne tient pas encore (voir [Construire la mission](#build)).
  La campagne décide seule du camp d'un aérodrome : la prise native de DCS, par les unités qui l'entourent, est coupée sur tous les aérodromes de la carte.
- **Le front bouge tout seul** : l'ennemi [contre-attaque](#front), renforce ses zones par hélicoptère, et envoie CAP, frappes et [bombardiers](#bombers).
- **L'ennemi paie ce qu'il envoie** sur [deux stocks](#air-stock) : ses usines et ses dépôts paient ses troupes au sol, ses bases aériennes tout ce qui vole. Détruire ses [usines](#zone-kinds) ou couper son [réseau d'approvisionnement](#network) affaiblit ses troupes ; prendre ou détruire ses bases aériennes vide son ciel. À court d'avions, il [replie sa défense](#concentration) sur une seule base.
- **La carte est teintée** par camp, chaque zone tenant le [territoire](#territory) le plus proche d'elle, et le front se lit entre les deux couleurs.
- **Chaque annonce dit qui parle** : « Commandement bleu : » (ou rouge) pour ce que fait ou subit un camp, « Renseignement : » pour ce qu'on apprend de l'ennemi — un convoi ou un hélicoptère qui part, un raid qui arrive.
- **Une colonne ennemie est rappelée aux pilotes qui arrivent** : un joueur qui prend un slot reçoit, pour son seul groupe, les colonnes ennemies déjà signalées à son camp et encore en route, avec leur distance à leur cible. Une colonne d'assaut signalée qui passe sous `intel_close_km` (15 km) de sa cible est annoncée une fois au camp visé (« Une colonne ennemie est à 14 km de Jisr al-Shughur. ») ; la distance est mesurée toutes les `convoy_report_seconds`, l'alerte peut donc tomber un peu plus près.
- **Le menu F10 → Autres → VEAF → Campagne** donne la situation, les crédits, [mes gains](#my-earnings), les tâches, le renseignement et la boutique ; les commandes « (admin) » viennent en dernier.
- **La partie se termine** quand un camp ne tient plus aucune zone : victoire si c'est l'ennemi, défaite si c'est nous. Une mission qui a des [objectifs](#objectives) se gagne par eux seuls.
  C'est annoncé à tous, et la campagne repart de zéro au prochain chargement de la mission.

## Avec une IA {#with-an-ai}

L'assistant IA construit une campagne persistante de bout en bout, sans terminal et sans le dépôt des outils : il lui faut les outils VEAF installés et l'assistant branché ([installer l'assistant](AI_ASSISTANT_INSTALL.md#for-an-ai-assistant)).
Il connaît les règles de cette page et celles apprises sur la première campagne ; vous apportez le théâtre, le front et vos choix.

1. **Demandez la campagne.**
   > « Crée une campagne persistante sur la Syrie : les bleus tiennent la côte, les rouges l'intérieur. »

   L'assistant charge ses consignes, puis pose ses questions une par une : la carte et l'époque, votre camp, le nom de la campagne et celui du fichier de la mission.
2. **Validez le front.** Il propose un tableau des zones : les aérodromes de chaque camp, les avant-postes entre eux, les zones neutres, les liaisons.
   Corrigez-le en langage courant, puis validez-le.
   > « Ajoute un avant-poste au col de Bab al-Hawa, et rends Hama neutre. »
3. **Choisissez usines, dépôts et SAM.** Il recommande une usine et un dépôt par camp, et deux SAM longue portée par camp au plus.
   > « D'accord pour ta reco, mais mets le SAM rouge sur l'usine. »
4. **Donnez-lui un dossier.** Il y pose l'exemple livré, le réécrit pour votre campagne, prépare la mission modèle (`template\`) avec son AWACS et ses deux ravitailleurs, et vérifie la campagne jusqu'à zéro avertissement.
   > « Crée-la dans Documents\VEAF\Campagnes\Levant. »
5. **Relisez les axes d'effort.** Il écrit le briefing des pilotes dans `briefing.yaml` : le nom de l'opération, la situation, les priorités du moment.
   > « Mets en premier la prise des ponts de l'Oronte. »
6. **Laissez-le construire.** Il démarre la campagne, prépare la mission, la construit et la contrôle.
   Il vous rend le `.miz` à mettre sur le serveur, le [dossier de théâtre et la planchette](#theatre-dossier) à donner aux pilotes, et ce que le serveur doit avoir pour la [sauvegarde](#save).
7. **Plus tard, demandez les changements.** Il modifie la campagne, la vérifie, reconstruit la mission, et vous redéployez le même fichier.
   > « Ajoute une zone à Idlib et reconstruis la mission. »

   Une campagne déjà en cours garde ce que sa sauvegarde a tiré : l'assistant vous dit ce qui changera tout de suite, et ce qui attend une remise à zéro.

**Une zone ajoutée après le démarrage est refusée** par la vérification, tant que le fichier `campaign-state.yaml` du dossier existe.
Pour une campagne persistante, ce fichier ne garde rien d'utile : supprimez-le dans l'Explorateur, et l'assistant redémarre la campagne.
La partie en cours, elle, vit dans la sauvegarde du serveur, et ne change pas.

## Déclarer une campagne persistante {#declare}

C'est un `campaign.yaml` de [campagne multi-missions](CAMPAIGN.md#declare) avec `mode: persistent`, et, au besoin, un bloc `dynamic:`.
Le nombre de missions n'y sert pas. Les objectifs, au choix, décident de la victoire : voir [les objectifs de la mission](#objectives). Sans objectif, la victoire, c'est de tenir toutes les zones.

```yaml
campaign:
  name: Front de Géorgie
  theatre: Caucasus
  era: MODERN
  mode: persistent
  player_side: blue

zones:
  - { name: Kobuleti, at: { airfield: Kobuleti }, size: airfield, side: blue, radius: 3000 }
  - { name: Poti, at: { lat: 42.155, lon: 41.705 }, size: outpost, side: neutral }
  - { name: Senaki, at: { airfield: Senaki-Kolkhi }, size: airfield, side: red, radius: 3000 }

connections:
  - [Kobuleti, Poti]
  - [Poti, Senaki]

dynamic:            # tout est facultatif : chaque clé a sa valeur par défaut, ci-dessous
  wake_radius: 60000
  economy:
    start_credits: 500
```

Un exemple complet, prêt à copier, est livré avec les outils : [`src/defaults/campaign-folder-persistent/campaign.yaml`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/src/defaults/campaign-folder-persistent/campaign.yaml).

Sans bloc `sides:`, un camp ne compte pas de réserve : ses garnisons se tirent sans limite.
Avec une réserve, elle se vide comme en campagne multi-missions, et un camp à sec n'aligne plus que des garnisons symboliques.

### Construire la mission {#build}

```powershell
.\veaf-tools.exe campaign init C:\Campagnes\Georgie
.\veaf-tools.exe campaign next C:\Campagnes\Georgie
```

Puis on construit la mission du dossier `missions\mission-01\mission` comme n'importe quelle mission, et on la met sur le serveur.
`campaign next` relancé sur le même dossier la met à jour sans toucher au reste du travail fait dedans.
Le [briefing DCS](#dcs-briefing) en fait partie : il se réécrit avec `--refresh-briefing`.

**Des slots sur chaque aérodrome de la campagne.** `campaign next` écrit, dans le `src\warehouses.yaml` de la mission, la liste `airports:` du camp des joueurs avec **chaque aérodrome de la campagne**, quel que soit son camp au départ.
Sans cette liste, la construction n'ouvre les slots dynamiques que sur les aérodromes que le camp tient au moment de construire : un aérodrome pris en vol n'avait aucun slot à offrir (Minakh, le 19/11/2026).
Un aérodrome déjà présent dans la liste garde ses réglages ; une base que la mission donne au camp hors des zones de la campagne (une base arrière posée dans le modèle) y est ajoutée par son numéro, pour garder ses slots ; un camp que le fichier ne déclare pas reste sans slots.
`campaign apply` n'a pas d'usage ici : il n'y a pas de « entre deux missions ».

**La météo et l'heure viennent du serveur.** Une campagne persistante tourne des semaines : `campaign next` ne fixe ni date, ni heure de départ, ni météo, et le nom de la mission ne porte pas `_NoMizedit` (`Campaign_<campagne>_Mission_01_<titre>`), si bien que le preset MizEdit du serveur (avec RealWeather) les règle à chaque chargement. Une [campagne multi-missions](CAMPAIGN.md#squadron-settings) garde ses conditions fixées et son `_NoMizedit`.

### Le nom du fichier de la mission {#mission-file}

Le navigateur de serveurs de DCS affiche le nom du fichier, et `Campaign_<campagne>_Mission_01_<titre>_<AAAAMMJJ>.miz` y est trop long pour se lire.
La date change aussi le nom à chaque redéploiement, et il faut alors reprendre la configuration du serveur.
`mission_file` donne au fichier un nom fixe, sans date :

```yaml
campaign:
  name: Northern Syria
  mode: persistent
  mission_file: Campagne_Oronte     # le build écrit Campagne_Oronte.miz
```

`campaign next` écrit ce nom dans `mission.name` et ajoute `mission.date_suffix: false` au `mission.yaml` : le build écrit alors `Campagne_Oronte.miz` dans le dossier de la mission, et un redéploiement remplace simplement le fichier.
Le nom se compose de lettres ASCII, de chiffres, de tirets et de soulignés, sans extension ou en `.miz` ; `campaign validate` refuse tout autre nom.
Sans la clé, le nom reste `Campaign_<campagne>_Mission_01_<titre>`, daté par le build.
La clé est refusée sur une [campagne multi-missions](CAMPAIGN.md#squadron-settings) : chacune de ses missions a besoin de `_NoMizedit` dans son nom de fichier, et d'un fichier à elle.

Les briefings sont ceux d'une campagne sans mission du jour : le [dossier de théâtre et la planchette](#theatre-dossier) remplacent le briefing de campagne et le briefing de mission.

`campaign next` ajoute aussi au `ctld-config.yaml` de la mission ce que les joueurs transportent pour la campagne : la caisse **« Zone supplies »** (une par camp), le groupe de troupes **« Spy »** (un homme) et le groupe **« Sappers »** (deux hommes, l'[équipe de démolition](#demolition)).
Il écrit les [waypoints](#waypoints) des joueurs, un par zone, et, quand il crée le dossier de la mission, son [plan radio](#radio-plan) et son [briefing DCS](#theatre-dossier) tiré de `briefing.yaml` — un dossier de mission recréé le garde donc ; écrivez-le là, pas dans la seule mission.
Il impose enfin la vue F10 « fog of war » (`mission.forced_options.f10_view: fog_of_war`) : un pilote ne voit que les ennemis que son camp a détectés, et la force d'une garnison s'apprend par la [reconnaissance](#intel). Une vue déjà choisie dans `mission.yaml` est gardée.

**Pas de commande d'interpréteur dans une campagne persistante.**
Une unité nommée `#veafInterpreter["…"]` dans l'éditeur refait apparaître ses unités à chaque démarrage de la mission : en campagne persistante, elles reviennent neuves après chaque redémarrage du serveur, leurs pertes oubliées, sans que personne les paie.
Ce que la campagne doit tenir se déclare dans `campaign.yaml`, en zone avec sa garnison (une liste explicite `garrison:` si la composition compte) : la zone est sauvegardée avec ses pertes, et le [réseau](#network) la reconstruit aux frais de son camp.
`campaign next` signale les commandes d'interpréteur qu'il trouve dans la mission.

**Ce dont `campaign validate` et `campaign next` avertissent**, chaque fois un défaut du premier soir joué :

- une zone posée par coordonnées à moins de 4 km d'un aérodrome, sans `kind:` : posez-la sur l'aérodrome (`at: { airfield: … }`), sinon DCS et la campagne prennent chacun leur objet ;
- aucun AWACS ni ravitailleur dans `dynamic.support.assets`, pas de `dynamic.economy.tanker`, ou l'un d'eux qui n'est aucun groupe de la mission template : les joueurs volent sans, et la boutique n'a pas de ravitailleur ;
- aucun ravitailleur à boom (KC-135, KC-10A) ou aucun à panier (KC-135MPRS, KC-130, KC-130J, S-3B, IL-78M, KC-10A) parmi `dynamic.support.assets` : les F-16 et F-15 (et l'A-10 quand le template désactive `mission.probe_refueling_adapter`, la perche (probe) de l'A-10C II), ou les F/A-18 et AV-8B, ne peuvent pas ravitailler ;
- un canal du `src/presets.yaml` du template nommé d'après un aérodrome d'un autre théâtre : écrivez le plan de fréquences de la campagne pour son théâtre ;
- un AWACS ou un ravitailleur dont l'indicatif n'est pas celui que dit son nom (« AWACS Magic » qui répond « Overlord 1-1 ») : donnez-lui le bon indicatif dans le Mission Editor ;
- plus de [SAM longue ou moyenne portée](#long-range-sams) que permis, ou trop proches, est une erreur.

### Un waypoint par zone {#waypoints}

`campaign next` écrit dans `src/waypoints.yaml` un waypoint par zone de la campagne, en son centre, au sol, pour les avions et les hélicoptères des joueurs, les plus stratégiques d'abord : les zones du front (reliées à une zone d'un autre camp), puis les aérodromes, les usines, les dépôts et le reste, les plus proches de nos zones d'abord.
Un module qui tient moins de points qu'il n'y a de zones garde les premiers.
Chaque zone garde son numéro, celui qui suit le point de départ : l'étiquette F10, la situation, la boutique, le renseignement et chaque annonce la nomment « Taftanaz (WP 7) ».
L'ordre est celui de l'état de la campagne au moment de `campaign next` ; le build ajoute BULLSEYE après eux.
Un `waypoints.yaml` modifié à la main est laissé tel quel, comme pour une [campagne multi-missions](CAMPAIGN.md), et les numéros que lisent les joueurs sont ceux qu'il porte : une zone qu'il ne contient pas n'en affiche aucun.

### Le plan radio {#radio-plan}

Quand il crée le dossier de la mission, `campaign next` écrit le plan radio des joueurs dans `src/presets.yaml` ; modifié ensuite, il appartient au créateur de la mission.

| Radio | Canaux |
|---|---|
| VHF, la radio des aérodromes | 1 **Home Base**, que chaque pilote règle sur le terrain d'où il a décollé ; puis les aérodromes du camp des joueurs, avec les fréquences que DCS leur donne sur ce théâtre ; puis ses bases arrière, les aérodromes que le template lui donne hors des zones de la campagne ; puis les vols VEAF, sur leur fréquence VHF : un vol branché sur l'UHF d'un ravitailleur se parle encore sur la VHF |
| UHF | l'AWACS, puis les ravitailleurs de `dynamic.support.assets` et `economy.tanker`, sur la fréquence de leur groupe, chacun nommé avec son type de ravitaillement (« Tanker Texaco (boom) », « Tanker Arco (panier) ») ; **Air-Sol**, la fréquence air-sol commune (305,0) ; puis les vols VEAF, Archer en tête |

Un canal a besoin d'une fréquence pour que le build le garde sur la radio et la planchette : Home Base porte une fréquence d'attente qu'aucun aérodrome de DCS n'utilise (VHF 118,025, UHF 230,025), que le pilote remplace.
L'AWACS et les ravitailleurs doivent donc être dans le template avant le premier `campaign next`.
Une radio garde 20 canaux : quand une liste est plus longue, ses derniers canaux sautent, et `campaign next` nomme chaque canal laissé de côté.
Les vols VEAF sont en fin de liste : ils sautent les premiers.
Un aérodrome ou un soutien ne saute que si les aérodromes, ou les soutiens, dépassent à eux seuls la place de la radio.
Sur un serveur tenu par DCSServerBot, la mission envoie aussi ces canaux nommés à la radio du site VEAF : voir [Sur le site VEAF](concepts/radio-presets.md#website).

### Le dossier de théâtre et la planchette {#theatre-dossier}

Une campagne persistante n'a pas de mission du jour : à la place du [briefing de campagne](CAMPAIGN.md#briefing-deck) et du [briefing de mission](CAMPAIGN.md#mission-briefing), `campaign next` et `campaign briefing` écrivent dans `missions\mission-01\` le **dossier de théâtre**, `<opération>_dossier-de-theatre.pptx`, avec ses deux cartes (`carte-du-reseau.png`, `carte-des-defenses.png`).
C'est un état de la situation, daté (« État au 17/11/2026 »), pas un ordre d'opération : ni objectifs du jour, ni ATO, ni météo.
Le même dossier s'écrit aussi en PDF à côté, `<opération>_dossier-de-theatre.pdf`, lisible sans PowerPoint ([comme chaque briefing](CAMPAIGN.md#briefing-deck)).

| Page | Ce qu'elle dit |
|---|---|
| Couverture | l'opération, le théâtre, la date de l'état |
| Situation stratégique | `briefing.yaml` : `mission` et `situation` (politique, économique, mode d'action ennemi, forces amies) |
| Intention du commandement | `intent:` de `briefing.yaml`, s'il est écrit |
| Objectifs de la campagne | `objectives:` de `briefing.yaml` (politiques, militaires, économiques), s'il est écrit |
| Carte du réseau | chaque zone dans la couleur de son camp, un symbole par sorte (carré aérodrome, rond avant-poste, triangle usine, losange dépôt), son numéro de [waypoint](#waypoints), les liaisons, le territoire teinté par camp et le front, avec ses petites hachures de chaque côté, comme sur la carte F10 |
| Le réseau ennemi | quelle usine alimente quelles zones, ce que chaque dépôt accélère, les zones déjà coupées, et les **nœuds critiques** : les zones ennemies dont la prise isole d'autres zones de leur usine |
| Défenses aériennes connues | les [SAM longue et moyenne portée](#long-range-sams) avec leur portée en cercle, et ce que le renseignement en sait (« probable » tant qu'aucune reconnaissance ne l'a confirmé) ; les nôtres aussi |
| Axes d'effort | `axes:` de `briefing.yaml`, présentés comme indicatifs : la situation évolue, adaptez-vous |
| Concept d'opération | `concept:` de `briefing.yaml`, s'il est écrit : les phases et les points de vigilance |
| Nos moyens | nos zones, nos aérodromes, l'AWACS et les ravitailleurs |
| Plan radio | les canaux UHF et VHF du [plan radio](#radio-plan), lus dans `src/presets.yaml` |
| Guide du joueur | le menu F10 Campagne, la règle de prise d'une zone, les prix de la [boutique](#shop) |
| Règles d'engagement | `briefing.yaml` |

Les **axes d'effort** s'écrivent dans `briefing.yaml`, sous une clé `axes:`, chacun avec un titre et un texte :

```yaml
axes:
  - title: Prendre Menagh et Afrin
    text: Déposer troupes ou caisses de ravitaillement dans les deux localités neutres et les tenir deux minutes.
  - title: Couper le réseau rouge
    text: Les nœuds critiques du dossier de théâtre isolent des zones de leur usine ; les prendre affaiblit tout ce qu'elles tiennent.
```

Un `briefing.yaml` écrit avant `axes:` reste valable : sans cette clé, les tâches de `missions: 1:` en tiennent lieu.
Le dossier ne montre ni `subtitle`, ni les tâches des autres missions, ni celles d'aucune mission quand `axes:` est écrit : `campaign validate` avertit de chaque texte que les pilotes ne liraient pas.

**La planchette.** `campaign next` écrit aussi quatre sortes de pages dans `src/mission/KNEEBOARD/IMAGES` de la mission, que le build met dans le `.miz` et que chaque appareil affiche :

1. la carte du réseau, au format de la planchette ;
2. le tableau des zones : waypoint, nom et sorte, coordonnées (DDM et MGRS), altitude en pieds, fréquences VHF/UHF de l'aérodrome ;
3. le plan radio ;
4. un aide-mémoire : le menu F10 Campagne, la règle de prise, les prix de la boutique.

Pas de page météo (c'est le serveur qui la fait) ni d'objectifs.
Ces pages s'appellent `NN-briefing-campaign-….jpg` : `campaign next` les remplace à chaque passage et laisse les autres pages du dossier telles quelles.
Elles montrent l'état au moment de `campaign next`, pas celui de la sauvegarde du serveur : relancez `campaign next` puis le build pour les rafraîchir.

#### Le briefing DCS {#dcs-briefing}

**Le briefing DCS** se réduit à la situation (l'opération, l'énoncé de mission, la situation stratégique), aux axes d'effort, et à un renvoi vers la planchette pour la carte, les coordonnées, les fréquences et l'aide-mémoire.

`campaign next` l'écrit quand il crée le dossier de mission, puis le garde : ce que vous y avez tapé vous appartient.
Après un changement de `briefing.yaml` ou du nom de la campagne, il avertit donc que ce briefing n'est plus à jour, et nomme les champs en cause (`sortie`, `situation`, `blue_task`).
Pour l'amener dans la mission :

```powershell
.\veaf-tools.exe campaign next C:\Campagnes\Georgie --refresh-briefing
```

Cette option réécrit ces champs et **efface ce qui y a été tapé à la main**.
Un champ que `briefing.yaml` ne donne plus (les tâches bleues, sans axe d'effort) garde son texte : effacez-le dans le Mission Editor.
Elle est refusée tant que `briefing.yaml` a une erreur.

### Les SAM longue portée {#long-range-sams}

Un SAM longue portée appartient à une zone : `long_range_sam: true` sur la zone.
Deux SA-5 à 17 nautiques l'un de l'autre ont mis tout un front sous 240 km de portée de missile le premier soir joué ; `campaign validate` refuse donc plus de `long_range_sams.per_side` (2) par camp, et deux d'un même camp à moins de `long_range_sams.min_spacing` (120 km).
Réservez-les aux points clés du réseau : une grande base, une usine, un dépôt.

```yaml
long_range_sams: { per_side: 2, min_spacing: 120000 }
zones:
  - { name: Alep, at: { airfield: Aleppo }, size: airfield, side: red, long_range_sam: true }
```

Un SAM moyenne portée se pose de la même façon : `medium_range_sam: true` sur la zone ajoute à sa garnison une batterie `<zone> medium-range SAM`.
Le rouge tire un SA-11, un SA-6 ou un SA-3 (un SA-6 ou un SA-3 en guerre froide), le bleu un Hawk ou un NASAMS (un Hawk en guerre froide).
`medium_range_sams` en limite le nombre par camp (`per_side`, 3) et l'écart (`min_spacing`, 60 km) ; ce sont des estimations, à régler après une soirée.
Une zone endormie qui en a une est supposée porter à 40 km : l'IA tient ses CAP et ses frappes hors de ce cercle, comme elle le fait à 75 km pour une batterie longue portée.
Une zone prise perd sa batterie et le nouveau propriétaire tire la sienne, comme pour la longue portée.

```yaml
medium_range_sams: { per_side: 3, min_spacing: 60000 }
zones:
  - { name: Hama, at: { airfield: Hama }, size: airfield, side: red, medium_range_sam: true }
```

### La défense rapprochée {#point-defence}

Chaque garnison tirée d'une zone rouge reçoit en plus un lanceur de défense rapprochée : un Tor M2 ou un Pantsir S1 en ère moderne, un SA-8 (Osa) en guerre froide, rien en WW2.
Chaque lanceur porte son propre radar et tire seul.
Avant, seuls les niveaux de défense les plus hauts (4 et 5) pouvaient tirer un Tor ou un Pantsir : les avant-postes du front, en défense 3, n'avaient que des Strela, des Shilka et des HQ-7, et Rex ne trouvait « ni Tor M2 ni Pantsir » (12/12/2026).
`garrison.point_defense` en règle le nombre par camp, `{ red: 1, blue: 0 }` par défaut ; un nombre seul vaut pour les deux camps.
Le bleu tire un Roland.
Une garnison déclarée (`garrison_list`), la garnison symbolique d'une prise par hélicoptère et la garnison minimale d'un camp au stock de réserve vide n'en reçoivent pas.
Quand un camp [se concentre](#concentration), seule sa base prioritaire en reçoit.
Le lanceur coûte au camp comme toute unité de défense antiaérienne de la garnison.

```yaml
dynamic:
  garrison:
    point_defense: { red: 2, blue: 1 }
```

## Les objectifs de la mission {#objectives}

Une mission persistante peut avoir des objectifs, en plus de ses zones.
Sans objectif, elle se gagne quand l'ennemi ne tient plus aucune zone.
Avec des objectifs, elle se termine quand chaque objectif est atteint ou manqué : elle est gagnée si aucun n'est manqué, ou si au moins un objectif autre qu'un `spare` est atteint ; sinon elle est perdue.
Un `spare` intact est une contrainte : il ne suffit pas à gagner une campagne dont tous les autres objectifs sont manqués.
Il n'est pas annoncé comme atteint, et le rapport de situation le montre par `[-]`, tenu jusqu'ici, jusqu'à la fin.
Une mission a besoin d'au moins un objectif autre qu'un `spare` : `campaign validate` refuse une liste qui n'en a pas.
Un objectif manqué reste manqué, mais la campagne continue : une soirée calme ne doit pas mettre fin à une campagne prévue pour durer des semaines.
Elle se perd aussi quand vous ne tenez plus aucune zone.

```yaml
campaign:
  objectives:
    - destroy: { zone: Tkibuli, kind: factory }   # tous les bâtiments de l'usine
    - capture: [Senaki]                           # la zone est tenue par les joueurs
    - intercept_convoys: 3                        # trois convois ennemis détruits
    - intercept_raids: 1                          # un raid de bombardiers abattu
    - destroy_battery: Kutaisi                    # la batterie longue portée de la zone
    - spare: Poti                                 # aucune perte à causer dans cette zone
    - capture: { zones: [Zugdidi], hold_minutes: 30 }              # la zone tenue 30 minutes d'affilée
    - destroy_group: Radar du Hermon                               # un groupe déclaré sous groups:
    - defend_site: { zone: Camp, hold_minutes: 60, max_losses: 1 } # un site civil
    - escort_convoy: { convoy: ONU 1, arrive: 3 }                  # un convoi humanitaire
    - deny_area: { area: Golan, hold_minutes: 45, max_entries: 0, ceiling: 300 } # une zone interdite
```

| Objectif | Atteint quand | Définitif ? |
|---|---|---|
| `destroy` | Tous les bâtiments de l'usine ou du dépôt sont détruits (`kind: factory` ou `depot`) | Oui : une usine reconstruite ne reprend pas l'objectif |
| `capture` | Les joueurs tiennent chaque zone nommée | Non : une zone reprise par l'ennemi n'est plus tenue |
| `intercept_convoys` | Le nombre de convois ennemis détruits est atteint | Oui |
| `intercept_raids` | Le nombre de raids ennemis abattus est atteint | Oui |
| `destroy_battery` | Le groupe de la batterie longue portée est détruit, ou la zone a perdu toute sa garnison | Oui |
| `spare` | Aucune unité ni aucun bâtiment de la zone n'est perdu | L'échec est définitif |
| `capture` avec `hold_minutes` | Les joueurs tiennent les zones nommées pendant ce temps d'affilée ; une zone perdue remet le compte à zéro | Oui, une fois le temps atteint |
| `destroy_group` | Toutes les unités du [groupe déclaré](#directed) sont détruites | Oui |
| `defend_site` | Le site civil (`kind: civilian`) est tenu `hold_minutes` d'affilée, avec au plus `max_losses` bâtiments détruits (0 par défaut) | Oui ; le site pris, ou un bâtiment de trop détruit, et l'objectif est manqué |
| `escort_convoy` | Le [convoi humanitaire](#directed) arrive avec au moins `arrive` véhicules (1 par défaut) | Oui ; le convoi détruit, trop entamé pour arriver avec assez de véhicules, ou en retard, et l'objectif est manqué |
| `deny_area` | Aucune [zone interdite](#directed) n'a reçu plus de `max_entries` entrées ennemies (0 par défaut) pendant `hold_minutes` | Oui ; une entrée de trop, et l'objectif est manqué |

`campaign validate` refuse un objectif que la mission ne sait pas mesurer.
Un `destroy` sans `kind: factory` ou `depot` est refusé : la mission ne mesure pas la destruction d'une garnison.
Un `destroy_battery` sur une zone sans `long_range_sam: true` est refusé aussi, de même que sur une zone qui liste sa propre `garrison` : cette liste ne tire aucune batterie, l'objectif ne pourrait jamais être atteint.
Les objectifs `intercept_convoys`, `intercept_raids`, `destroy_battery` et `spare` n'existent que dans une campagne persistante, comme `capture` avec `hold_minutes`, `destroy_group`, `defend_site`, `escort_convoy` et `deny_area`.
Un objectif qui nomme un groupe, un convoi, une zone interdite ou un site civil que la campagne ne déclare pas est refusé.
Un `defend_site` sur un site que les joueurs ne tiennent pas au départ est refusé, de même qu'un `escort_convoy` qui attend plus de véhicules que le convoi n'en emmène : l'un et l'autre seraient manqués dès le départ.
Un objectif manqué ne fait pas perdre la mission : il est compté manqué, et la campagne continue.

Un objectif atteint ou manqué est annoncé aux joueurs par un message radio.
Le menu radio *Campagne*, rubrique *Situation*, liste les objectifs : `[x]` atteint, `[ ]` à faire, `[!]` manqué, avec le compte des convois et des raids, le temps déjà tenu, les bâtiments perdus d'un site et les entrées dans une zone interdite.
L'état des objectifs est écrit dans la [sauvegarde](#save) : un redémarrage du serveur ne les remet pas à zéro.
Le briefing de la mission liste les objectifs.

Limites connues : l'objectif n'est pas encore dessiné sur la carte F10, et un pont ou un bâtiment précis n'est pas un objectif possible (son identifiant DCS ne se trouve qu'en jeu).

## Ce que la campagne place et vise {#directed}

Quatre blocs de `campaign.yaml`, à côté de `zones:`, servent les objectifs nommés.
Ils n'existent que dans une campagne persistante.

```yaml
groups:
  - { name: Radar du Hermon, lat: 33.41, lon: 35.86, heading: 90, units: [55G6 EWR, Ural-375] }
  - { name: Avions de Ramat David, lat: 32.66, lon: 35.18, static: true, units: [MiG-21Bis, MiG-21Bis] }

humanitarian_convoys:
  - { name: ONU 1, from: Haïfa, to: Camp, at_minutes: 20, vehicles: 4, deadline_minutes: 60 }

areas:
  - { name: Golan, lat: 33.00, lon: 35.75, radius_km: 15 }
  - name: Couloir
    points: [[32.9, 35.5], [33.1, 35.5], [33.1, 35.7]]

directed_attacks:
  - { target: { zone: Camp }, by: [convoy, strike], at_minutes: 30, every_minutes: 60 }
  - { target: { convoy: ONU 1 }, by: [strike], at_minutes: 10 }
  - { target: { area: Golan }, by: [strike], at_minutes: 45 }
```

**`groups:`** pose un groupe nommé : un site radar, un poste de commandement, des avions au sol, des navires au port.
Ses unités s'alignent à 40 m l'une de l'autre, en travers de son cap, autour de sa position.
Un groupe de véhicules apparaît comme un groupe DCS ; un groupe d'avions, d'hélicoptères ou de navires doit dire `static: true`, et devient des statics.
Le camp est rouge par défaut (`side: blue` sinon).
Ce qui est détruit reste détruit d'un redémarrage à l'autre : un véhicule ne revient pas, un static revient en épave.
C'est la cible de l'objectif `destroy_group`.

**`humanitarian_convoys:`** fait partir un convoi du camp des joueurs d'une zone vers une autre, `at_minutes` après le début de la mission.
`vehicles` donne un nombre de camions (6 par défaut) ou la liste de leurs types.
Le convoi roule à `supply_speed`, son axe est tracé sur la carte et son départ annoncé.
Il prend le drapeau des casques bleus de l'ONU (pays 82 de DCS, `UN_PEACEKEEPERS`, ou le pays que donne `country:`) quand la mission met ce pays dans la coalition des joueurs ; sinon, celui du premier pays de la coalition, et `dcs.log` le dit.
Il arrive dès qu'un de ses véhicules entre dans sa zone d'arrivée.
Il est en retard après `deadline_minutes` sur la route.
Sans `deadline_minutes`, il est en retard après une fois et demie le temps que demande sa route, démarrage compris, et jamais avant `convoy_timeout` (45 minutes).
Il n'est pas un convoi de l'IA : `convoy_timeout` ne le retire pas, et un redémarrage du serveur le remet sur la route là où il était, avec les véhicules qui lui restaient.
C'est la cible de l'objectif `escort_convoy`.

**`areas:`** déclare une zone interdite : un cercle (`lat`, `lon`, `radius_km`) ou un polygone (`points`, trois coins au moins).
L'objectif `deny_area` y compte chaque entrée d'un groupe ennemi : au sol si `ground` est vrai (par défaut), en vol sous `ceiling` mètres au-dessus du sol s'il est donné.
Une entrée, c'est un groupe vu hors de la zone puis dedans : un groupe qui reste dans la zone n'entre qu'une fois, un groupe qui en sort et revient entre une seconde fois.
Un groupe vu dedans dès le premier regard ne compte pas : la garnison d'une zone qui chevauche la zone interdite, une zone qui se réveille, le premier regard après un redémarrage.
Chaque entrée est annoncée aux joueurs avec sa position MGRS, et un convoi de la campagne qui entre est détecté comme par un passage bas : ses véhicules vont sur la carte web.

**`directed_attacks:`** envoie l'IA contre une cible que la campagne choisit, plutôt que celle que l'IA aurait prise : une zone, un convoi humanitaire ou une zone interdite.
`by` dit les moyens, un ou plusieurs parmi `convoy` (le convoi d'assaut, depuis la zone la plus proche du camp), `strike` (une frappe CAS) et `raid` (des bombardiers, sur une zone seulement).
Un convoi humanitaire ne se vise qu'avec `strike`, et une zone interdite pas avec `raid`.
L'attaque part `at_minutes` après le début de la mission, ou après le départ du convoi visé, puis toutes les `every_minutes` si c'est donné.
`players_only` (vrai par défaut) la retient tant qu'aucun joueur du camp des joueurs n'est sur le serveur.
Une attaque s'arrête quand chaque objectif qui porte sur sa cible est réglé, atteint ou manqué : un site défendu n'est plus harcelé, et l'ennemi ne paie plus pour rien.
Un `spare` encore intact et un `capture` sans `hold_minutes` ne sont jamais réglés.
Une cible qu'aucun objectif ne vise est attaquée jusqu'au bout.
`stop_when_settled: false` fait continuer l'attaque.
Une frappe sur un convoi humanitaire cherche dans un rayon de `directed.strike_radius` (10 km) autour du convoi.
Une frappe sur une zone interdite cherche dans la zone : son `radius_km`, ou pour un polygone la distance de son centre au coin le plus éloigné.

Ces attaques obéissent à la même règle que toutes les sorties automatiques de l'IA : elles ne vident pas les stocks.
Chacune est payée sur le stock du camp, et refusée si elle ferait passer le stock sous sa réserve (`resources.reserve`).
En une heure, elles ne dépensent pas plus de `resources.auto_share` % (25 %) de ce que le camp a eu à dépenser : son stock, plus ce qu'il a déjà dépensé et ce qu'il produit dans l'heure.
Ce plafond se compte à part pour le stock sol et pour le stock air.
Après deux sorties perdues de suite contre une cible, l'IA la laisse de côté pendant `route_failure_seconds` (une heure).
Chaque moyen d'une attaque est une sortie : une attaque `by: [convoy, strike]` dont les deux moyens sont perdus suffit.
Une sortie est perdue quand le convoi n'a plus de survivant, quand le vol perd un avion sans rien abattre, ou quand le raid est abattu.
Une attaque ne repart pas tant que la précédente est en route.
Une attaque sur une zone que le camp attaquant tient déjà ne part pas.
Deux attaques déclarées sur la même cible ne partent jamais ensemble : la seconde attend que la sortie de la première soit finie.
Une attaque refusée est revue `directed.retry_seconds` (300 s) plus tard, et `dcs.log` dit pourquoi.

## Des missions enchaînées {#chain}

Une campagne persistante peut se jouer en **plusieurs missions persistantes qui se suivent**.
Chaque mission est un secteur du théâtre : elle a ses zones et ses objectifs, et elle se termine quand chacun de ses objectifs est atteint ou manqué.
Vous déclarez tout le théâtre une seule fois dans `campaign.yaml`, puis vous le découpez en `sectors`.

```yaml
campaign:
  mode: persistent
  missions: 2            # le nombre de secteurs
sectors:
  - name: Côte
    zones: [Kobuleti, Senaki]
    objectives:
      - capture: [Senaki]
  - name: Nord
    zones: [Tkibuli]
    bridgehead: [Kobuleti, Senaki]     # 2 à 4 zones des secteurs précédents
    objectives:
      - destroy: { zone: Tkibuli, kind: factory }
```

- Les objectifs sont déclarés dans chaque secteur, pas en tête de `campaign`.
- Le **bridgehead** est la tête de pont : 2 à 4 zones des secteurs précédents, que la mission suivante fait démarrer du côté des joueurs. Vous les choisissez, l'outil ne les calcule pas. Le premier secteur n'en a pas.
- Une zone ne figure que dans un seul secteur. Les zones d'un secteur doivent être reliées entre elles, avec la tête de pont.
- `campaign validate` avertit d'une zone dans aucun secteur, et d'un secteur de plus de 14 zones.

Quand une mission est gagnée ou perdue, le serveur écrit le fichier `persistent.result` à côté de la sauvegarde.
Récupérez-le, puis lancez la mission suivante :

```powershell
.\veaf-tools.exe campaign next . --result "C:\chemin\vers\persistent.result"
```

`campaign next --result` inscrit la mission finie dans `campaign-registry.yaml` (dans le dossier de la campagne, hors du serveur : un reset ne le touche pas), puis construit la mission suivante.
Sans `--result`, il reconstruit la mission en cours.

- Une **défaite** n'est pas inscrite : la même mission est rejouée.
- Un résultat d'une autre campagne ou d'une autre mission est refusé, et rien n'est écrit. Un résultat de victoire dont un objectif n'est pas atteint est refusé aussi. Après une victoire, le même résultat donné deux fois est refusé, puisque la mission suivante est attendue. Après une défaite, la même mission se rejoue : le résultat suivant est accepté.
- Quand le dernier secteur est gagné, `campaign next` dit qu'il n'y a plus de mission suivante.
- La mission suivante repart de l'état déclaré dans `campaign.yaml` : seule la tête de pont garde ce que les joueurs ont pris. C'est vous qui arrêtez la mission finie et lancez la suivante sur le serveur.
- Le fichier de mission porte le numéro de la mission : `Campagne_02` pour `mission_file: Campagne`.

### L'économie de la nation {#national-economy}

Une mission d'un enchaînement ne tient que les usines de son secteur, mais l'ennemi a toutes celles de la campagne.
À chaque `campaign next`, l'outil **calcule** le stock de départ et la production de fond de l'ennemi d'après les usines qu'il lui reste.
Avec `F` les usines que l'ennemi déclare dans toute la campagne, `D` celles que le registre dit détruites, `b` la production de fond par heure, `p` ce qu'une usine produit par heure (`factory.per_hour`) et `s` le stock de départ :

| Grandeur | Calcul |
|---|---|
| Capacité de la nation | `b + p × F` |
| Ce qu'elle produit maintenant | `b + p × (F − D)` |
| Cible | le plus grand de « ce qu'elle produit maintenant » et `floor` × la capacité |
| Stock de départ de la mission | `s` × cible ÷ capacité, arrondi |
| Production de fond de la mission | cible − `p` × les usines ennemies de la mission, arrondi |

La production de fond d'une mission porte les usines de la nation que la mission ne contient pas : le runtime ajoute, lui, la production des usines du secteur.
Sans usine détruite, l'économie est celle que la campagne déclare, quel que soit le secteur.

```yaml
economy:
  floor: 0.3        # 30 % de la capacité au minimum, par défaut
```

- Le plancher (`floor`, de 0 à 1) ne joue que si les joueurs ont détruit presque toute la nation : la mission reste jouable.
- Chaque mission doit contenir au moins une usine ennemie : `campaign validate` refuse un secteur sans usine, parce que les joueurs doivent avoir une usine à détruire.
- `resources.start` et `resources.background_per_hour` acceptent aussi un nombre par camp : `{ blue: 800, red: 300 }`. Le camp des joueurs garde ce que la campagne déclare.
- `campaign next` affiche l'économie calculée, et l'action MCP la renvoie dans son champ `economy`.
- Le [stock air](#air-stock) ne passe pas d'une mission à l'autre : le runtime calcule son départ et suit les bases qui changent de main. `campaign next` dit seulement combien de bases aériennes l'ennemi tient au départ et ce qu'elles produisent (`airbases`, `air_per_hour` dans le champ `economy`).

## La sauvegarde {#save}

La mission écrit son état toutes les `save_seconds` (60 s) et en fin de mission, tour à tour dans l'un de deux fichiers :

```text
<Saved Games>\DCS\Missions\Saves\<nom de la campagne>\persistent.state
<Saved Games>\DCS\Missions\Saves\<nom de la campagne>\persistent.state.b
```

Dans le nom du dossier, chaque apostrophe devient `_` et chaque lettre accentuée `__` (« Bouclier de l'Oronte » donne `Bouclier de l_Oronte`).

Une sauvegarde ne part jamais d'un coup : la mission note l'état en mémoire à un instant, puis l'écrit petit à petit, `save_batch_units` éléments par tick (50 ; une unité, un bâtiment détruit ou une unité de garnison d'une zone est un élément).
Sur une grosse campagne, l'écriture dure quelques secondes.
Une sauvegarde va toujours dans le **plus ancien** des deux fichiers : l'autre reste entier si le serveur s'arrête au milieu.
Un fichier entier finit par une ligne `-- VEAF-STATE-COMPLETE <n>`, où `<n>` est le numéro de la sauvegarde, écrit aussi en tête du fichier ; un fichier sans cette ligne a été coupé.
La fin de la campagne et la fin de la mission écrivent leur sauvegarde d'un seul coup, de la même façon.

Le **décor détruit** (les bâtiments et les poteaux tombés) a son fichier à part, lui aussi en deux exemplaires :

```text
<Saved Games>\DCS\Missions\Saves\<nom de la campagne>\persistent.scenery
<Saved Games>\DCS\Missions\Saves\<nom de la campagne>\persistent.scenery.b
```

Sur une campagne qui a duré, c'est l'essentiel du poids de la sauvegarde (plus de dix mille objets, près de 800 Ko), et il ne change que lorsqu'un objet tombe.
La mission ne l'écrit donc **que si un objet est tombé** depuis la dernière écriture, sans attendre les 60 s : l'écriture commence au tick suivant (10 s au plus) et dure quelques secondes.
Une rafale dans un même tick coûte une seule écriture ; sous destruction continue, le fichier est entier une vingtaine de secondes après la chute, et la mission en réécrit un autre dès qu'un objet de plus est tombé.
Il suit les mêmes règles que l'état : deux fichiers tour à tour, le plus ancien réécrit, une ligne `-- VEAF-STATE-COMPLETE <n>` pour dire qu'un fichier est entier, et la fin de la mission l'écrit d'un seul coup.
`persistent.state` ne le porte plus : sur la sauvegarde de la campagne Bouclier de l'Oronte, il tombe de 972 Ko à 204 Ko.
L'état le porte encore tant que le fichier du décor n'est pas connu entier : à la reprise, il faut qu'un fichier entier contienne tout ; sinon, il faut qu'une écriture de cette mission ait abouti, sans échec depuis.
Un fichier d'une autre campagne, ou qui ne contient pas tout, ne compte pas.
L'état regrossit donc quelques secondes après une chute, le temps que le fichier du décor soit entier : l'état est de nouveau petit à la sauvegarde suivante.

Au démarrage, la mission lit le plus récent des deux fichiers **entiers**, et le journal dit lequel.
Un `persistent.state` écrit avant cette version, sans cette ligne, n'est lu que si aucun des deux fichiers n'est entier ; la sauvegarde suivante le remplace.
Le `persistent.state.tmp` laissé par ces versions reste le dernier recours tant qu'aucun des deux fichiers n'est entier ; la mission repart alors de lui et écrit d'abord dans `persistent.state.b`. Dès qu'un fichier est entier, il n'est plus lu : on peut le supprimer.

Au même démarrage, la mission lit le plus récent des deux fichiers **entiers** du décor.
Un `persistent.state` d'avant ces fichiers, qui porte encore le décor, est lu une fois et fusionné par identifiant avec eux ; la première écriture le met dans `persistent.scenery`.
Une campagne qui repart de son état déclaré (remise à zéro, aucun état, autre campagne, état illisible) ignore ces fichiers : elle repart du décor déclaré.
Si les fichiers existent, la mission les réécrit tout de suite, d'un seul coup, au chargement, avec ce décor ; ce qui tombe ensuite s'y ajoute comme d'habitude.

**Sauvegarder une campagne** : copiez **les quatre** fichiers, `persistent.state`, `persistent.state.b`, `persistent.scenery` et `persistent.scenery.b`.
Remettez-les côte à côte dans le dossier de la campagne ; la mission choisit elle-même ceux qui sont entiers.

Ce que la sauvegarde relue rend : chaque zone reprend son camp, sa garnison avec ses pertes et sa capture en cours, une usine ses bâtiments debout ou détruits, un aérodrome ses stocks d'armement ; les crédits, les ressources de chaque camp et le renseignement en cours reviennent aussi.
Une zone ajoutée à `campaign.yaml` depuis part de son état déclaré ; une zone retirée est ignorée, et le journal le dit.

Ce qui **n'est pas** repris après un redémarrage : les avions, hélicoptères et convois en route. Ils sont perdus, les zones et les garnisons non ; les survivants d'un convoi payé sur une réserve y retournent.
Ce qui survit rentre au bercail : un convoi d'assaut, un spawn payé encore debout ou une livraison du réseau en route au moment de l'arrêt rendent leur prix aux ressources de leur camp au chargement suivant.

Le fichier est un tableau Lua lu sans aucun accès : il ne peut rien exécuter.
Il faut que `io` et `lfs` soient ouverts dans le `MissionScripting.lua` du serveur, ce qui est le cas sur les serveurs VEAF.
Sans eux, la campagne tourne quand même, mais ne se sauvegarde pas, et le dit une fois.

**Remettre à zéro** : F10 → Autres → VEAF → Campagne → **Remettre la campagne à zéro (admin)**.
La campagne repart de son état déclaré au prochain chargement de la mission ; une victoire ou une défaite fait la même chose.

### Le bloc pour la carte web {#sitac}

Chaque sauvegarde ajoute au même fichier un bloc `sitac`, fait pour une carte lue hors de DCS : le plugin `campaign` du bot DCSServerBot le lit et le site VEAF en tire la [carte de la campagne](#site-map).
La mission ne relit jamais ce bloc : il est recalculé à chaque sauvegarde.

```lua
sitac = {
  theatre = "Syria", campaign = "Bouclier de l'Oronte", updated = 5432.1, -- temps de simulation, en secondes
  started = 1765648800, -- heure réelle du démarrage de la mission
  player_side = "blue",
  zones = {
    { name = "Minakh", waypoint = 3, kind = "airfield", lat = 36.52, lon = 37.04, owner = "blue",
      garrison = { alive = 9, total = 12 }, awake = true,
      weather = { qnh_hpa = 1016, qnh_inhg = 30.00, qfe_hpa = 1003, qfe_inhg = 29.62, temperature_c = 15,
        wind_from_true = 90, wind_from_mag = 85, wind_kt = 15, wind_mps = 8, calm = false } },
    { name = "Tal Rifaat", kind = "outpost", lat = 36.47, lon = 37.10, owner = "neutral",
      capture = { side = "blue", seconds = 42 }, awake = false },
    { name = "Kafr Naya", kind = "factory", lat = 36.41, lon = 37.02, owner = "red",
      garrison = { alive = 5, total = 6 }, structures = { standing = 2, total = 3 }, awake = false },
  },
  connections = { { "Minakh", "Tal Rifaat" }, { "Tal Rifaat", "Kafr Naya" } },
  front = { { { 36.46, 37.02 }, { 36.46, 37.20 } } }, -- [lat, lon] of the two ends of each border segment
  territory = {
    { zone = "Minakh", owner = "blue", polygon = { { 36.60, 36.90 }, { 36.60, 37.20 }, { 36.46, 37.20 }, { 36.46, 36.90 } } },
  },
  convoys = { { side = "blue", from = "Minakh", to = "Tal Rifaat", units = 4, group = "convoy 1" } },
  sides = { blue = { credits = 1915, resources = 600 }, red = { resources = 250 } },
  players = {
    { coalition = "blue", unitType = "A-10C_2", playerName = "Zip", latitude = 36.50, longitude = 37.01, altitude = 3048,
      callsign = "Enfield11", spawnedAt = 1260 },
  },
  playerStats = {
    Zip = { Points = 420, Air = 1, SAM = 2, ["Ground Units"] = 7, Infantry = 3, Helo = 0, Structure = 1, Deaths = 1,
      ["Warehouse delivery"] = 2 },
  },
  ejectedPilots = { { playerName = "Paluche", latitude = 36.45, longitude = 37.08, altitude = 412, lostCredits = 15 } },
  missions = {
    { title = "Prendre Tal Rifaat (300 cr.)", description = "", isRunning = true, isEscortMission = false,
      kind = "capture", zone = "Tal Rifaat", reward = 300 },
    { title = "Supériorité aérienne (200 cr.)", description = "1/3", isRunning = true, isEscortMission = false,
      kind = "air", reward = 200 },
  },
  support = {
    { name = "Arco", kind = "tanker_boom", side = "blue", latitude = 36.20, longitude = 36.60, altitude = 7620,
      frequency = 252.5, tacan = "51Y", alive = true,
      route = { { latitude = 36.0, longitude = 37.0, altitude = 3000, speed = 150 } },
      orbit = { pattern = "Race-Track", altitude = 7620, speed = 210,
        points = { { latitude = 36.1, longitude = 37.2 }, { latitude = 36.1, longitude = 37.6 } } } },
    { name = "Overlord", alive = false },
  },
  bullseye = { blue = { latitude = 36.5, longitude = 37.2 }, red = { latitude = 35.9, longitude = 37.3 } },
  losses = {
    { side = "red", kind = "garrison", type = "T-72B", role = "heavy_armor", group = "Kafr Naya garrison", lat = 36.41,
      lon = 37.03, mgrs = "37S BV 12345 67890", zone = "Kafr Naya", at = 4810.5, time = 1765648800, by = "Zip",
      detected = true },
  },
  impacts = {
    { lat = 36.43, lon = 37.05, mgrs = "37S BV 12345 67890", altitude = 312, elevation = 310, at = 4805.2,
      time = 1765648795, firedAt = 4771.0, type = "AGM_88", name = "AGM-88C HARM", category = "missile", shooter = "Zip",
      shooterType = "F-16C_50", side = "blue", count = 1, target = { type = "Kub 1S91 str", side = "red" } },
  },
}
```

- `zones` suit l'ordre de `campaign.yaml` ; `kind` vaut `airfield`, `outpost`, `factory` ou `depot` ; `lat`/`lon` sont le centre de la zone, en degrés décimaux.
- `label` est le nom à montrer aux joueurs (`display_name` de `campaign.yaml`), absent quand la zone n'en a pas ; `name` reste la clé, celle des liaisons, des convois et des ordres.
- `garrison` ne donne que des **nombres** d'unités vivantes et totales, jamais leur type : la composition reste cachée tant que la zone n'est pas reconnue, et la carte est publique. Une zone neutre n'en a pas.
- `capture` n'apparaît que pendant une capture ; `structures`, que pour une usine ou un dépôt qui a des bâtiments.
- `started` est l'heure réelle (secondes depuis 1970, UTC) à laquelle la mission a démarré : une nouvelle valeur veut dire que la mission a redémarré, et le site efface alors les fiches de contact du contrôleur. Sans `os`, la mission lit l'heure dans la date d'un fichier (voir [Le fichier d'état](CAMPAIGN.md#state-file)) ; absent quand l'environnement de script n'a ni `os`, ni `io` et `lfs`.
- Les **minuteurs en cours** donnent l'heure de mission à laquelle ils finissent, en secondes, sur la même horloge que `updated` (un compte à rebours, c'est cette heure moins `updated`, moins le temps écoulé depuis la lecture du bloc) ; chacun est absent quand il ne tourne pas :
  `capture_ends`, la zone prise si le camp qui la tient seul y reste ;
  `rebuilt_at` avec `rebuild_kind` : `depot`, ses bâtiments reconstruits d'eux-mêmes (`network.depot_rebuild_seconds`), ou `factory`, le premier bâtiment détruit qu'une livraison peut reconstruire (`factory.rebuild_seconds`) ;
  `assaults`, chaque colonne d'assaut annoncée sur la zone, `{ side, from, at }`, `at` son heure de départ : seul son camp peut la connaître ;
  `bans`, chaque sorte de sortie qu'un camp a renoncé à envoyer vers la zone après ses échecs, `{ kind, side, ends }` (`kind` vaut `convoy`, `helicopter` ou `cap`, la [CAP amie](#friendly-cap)) : pour le game master.
- `awake` est faux pour une zone en sommeil.
- `wake_reason` dit pourquoi la zone est tenue éveillée : `always` (zone de front, ou cible d'une sortie), `player` (un joueur ennemi s'approche), `ai` (un appareil ou un véhicule ennemi s'approche), `friendly` (un joueur de son camp s'y est posé ou arrive bas et lent). Absent quand rien ne l'appelle. Une zone endormie peut l'avoir : elle attend une place parmi les zones éveillées (`max_awake_zones`). Le bot ne le donne qu'à la vue maître de jeu.
- `weather` n'existe que sur un aérodrome (une zone dont l'aérodrome a une piste ; pas une FARP, pas une ville) : la météo que l'ATIS donne au point de référence de l'aérodrome, recalculée à chaque écriture du bloc, arrondie comme l'ATIS l'affiche. `qnh_hpa` et `qfe_hpa` sont en hPa entiers, `qnh_inhg` et `qfe_inhg` en inHg à deux décimales. `temperature_c` est en °C entiers, mesurée au niveau de la mer comme le QNH : c'est celle de l'ATIS, pas celle du sol. Le vent est le vent de surface, à 10 m du sol : `wind_from_true` et `wind_from_mag` sont la direction **d'où il vient**, en degrés vrais et magnétiques (l'ATIS donne le magnétique), `wind_kt` sa force en nœuds entiers, `wind_mps` en m/s entiers ; `calm` est vrai quand l'ATIS dit « calme » (0,5 m/s ou moins). `runway` est la piste en service telle que l'ATIS la recommande (« 09 »), calculée sur le même vent que lui, vent calme compris ; absente si l'ATIS n'en donne pas. `clouds` donne les nuages comme l'ATIS : `coverage` (`FEW`, `SCT`, `BKN`, `OVC`) et `base_ft` (pieds **au-dessus du sol**, arrondis à 500 ft, comme la ligne de nuages de l'ATIS) ; `{ coverage = "CAVOK" }` quand l'ATIS dit CAVOK avec des nuages plus haut ; absente sans nuages, même quand l'ATIS dit CAVOK.
- `weather` (au niveau du bloc, pas d'une zone) porte la météo de la mission, seule source du panneau météo du site : ce que l'ATIS donnerait en un point **au niveau de la mer**, arrondi comme la météo d'un terrain. `qnh_hpa`, `qnh_inhg`, `temperature_c`, `wind_from_true`, `wind_from_mag`, `wind_kt`, `wind_mps` et `calm` comme pour un terrain (le vent à 10 m au-dessus de la mer) ; `visibility_m` (arrondie comme l'ATIS l'arrondit, `10000` voulant dire 10 km ou plus) ; `clouds`, avec `coverage` (`FEW`, `SCT`, `BKN`, `OVC`) et `base_ft` (pieds **au-dessus du niveau de la mer**, arrondis à 500 ft), ou `{ coverage = "CAVOK" }` quand l'ATIS dirait CAVOK avec des nuages plus haut, absent sans nuages, même quand l'ATIS dirait CAVOK. Un preset de nuages DCS garde sa couverture (la densité de la mission est alors 0, et le bot ne le sait pas), et sa base est lue dans la plage du preset, comme l'éditeur de mission la garde.
- `front` est la **ligne de front** telle que la carte F10 la trace : une liste de segments, chacun `{ { lat, lon }, { lat, lon } }`, les arêtes entre les cellules de zones de camps différents. La liste est vide quand un seul camp tient toutes les zones.
- `territory` donne la **cellule** de chaque zone (le territoire teinté de la carte F10) : `zone`, `owner` et `polygon`, une liste de points `{ lat, lon }` (l'ordre de Leaflet). Les cellules viennent du même calcul que le front ; leur bord extérieur est la boîte qui entoure les zones, élargie de `territory.margin`.
- `convoys` liste les convois encore en route, d'assaut comme de ravitaillement (sans dire lequel) ; `units` compte leurs véhicules vivants ; `group` est le nom du groupe du convoi, le même que le `group` de ses véhicules dans `units`. Le site s'en sert pour poser le camion de chaque convoi à son véhicule de tête, même quand deux convois d'un camp vont vers la même zone.
- `player_side` dit quel camp est celui des joueurs (`"blue"` ou `"red"`, le `player_side` de `campaign.yaml`) : le bot et le site s'en servent pour choisir le stock, les unités et le ravitaillement qu'ils montrent au public ; absent, ils prennent le bleu.
- `sides` donne les crédits du camp des joueurs et les ressources de chaque camp, quand elles sont comptées : `resources` le stock sol, `air` le [stock air](#air-stock), et `priority_base` la base sur laquelle le camp [se concentre](#concentration), quand il le fait.
- `units` liste les unités que la carte peut placer : `{ side, kind, type, role, group, lat, lon, mgrs, zone, detected, heading, speed }`, `elevation` sur une unité au sol, et en plus `route` sur le premier véhicule de chaque convoi et `threat` sur une unité de défense aérienne.
  `kind` vaut `garrison` (unité vivante de la garnison d'une zone tenue par un camp, à sa position **actuelle** dans le monde quand sa zone est réveillée ; à son point enregistré quand la zone dort ou que l'unité n'est pas encore dans le monde ; une zone neutre n'en a pas) ou `convoy` (un véhicule d'un convoi en route ; `zone` est sa destination, `route` les deux extrémités de l'axe que trace la carte F10, en paires `[lat, lon]`) ou `aircraft` (un avion IA ennemi en vol, [plus bas](#sitac-aircraft)).
  Une unité détruite n'y est plus : elle passe dans `losses` ([plus bas](#sitac-losses)).
  `role` est la famille de l'unité, que la carte du site dessine par une icône : `sam` (toute pièce d'un système sol-air à missiles : lanceur, radar, poste de commandement, et le soldat MANPADS), `aaa` (artillerie antiaérienne), `heavy_armor` (chars), `light_vehicle` (blindé léger, véhicule armé, camion, voiture), `infantry` (soldats) ou `other` (artillerie, radar d'alerte avancée, train, type inconnu). La mission la lit dans les attributs DCS du type : un type nouveau est classé sans rien mettre à jour.
  `detected` est vrai pour le camp des joueurs ; pour l'autre camp, c'est une unité d'une zone [détectée](#intel) ou d'un convoi [détecté](#convoy-intel) au moment de la sauvegarde ; une unité ennemie qu'un radar du camp des joueurs voit est détectée aussi. Le fichier n'est pas public : c'est le bot qui filtre selon le niveau d'accès.
  `contacts` accompagne une unité au sol ennemie détectée ainsi : `{ blue = { age, left, lat, lon, mgrs, elevation, heading } }`, sous le camp des joueurs, `age` en secondes depuis qu'il l'a vue et `left` avant qu'elle quitte la carte ; la position, celle où il l'a vue, n'y est qu'une fois l'unité perdue de vue. `lat` et `lon` de l'unité restent sa position réelle : c'est le bot qui montre l'autre au pilote.
  `heading` est le cap de l'unité, en degrés depuis le nord **vrai** (de 0 à 360), et `speed` sa vitesse sol en m/s : une unité à son point enregistré (zone endormie) est à l'arrêt, `speed = 0`, tournée comme elle a été posée.
  La mission convertit le cap de la carte en cap vrai : le nord de la carte DCS s'écarte du nord vrai d'un degré ou deux sur un théâtre, et une carte web tracerait un vecteur de travers.
  `threat` est la portée d'engagement d'une unité de défense aérienne, en mètres (rôle `sam` ou `aaa`) : la plus grande portée maximale des missiles de son type (`getAmmo`, `rangeMaxAltMax`), lue une fois sur une unité vivante de ce type ; une unité qui n'a que des canons reçoit 3 000 m (`veafCampaign.GUN_THREAT`, une estimation : DCS ne donne aucune portée pour un obus).
  Un radar, un poste de commandement, et un lanceur dont aucune unité du type n'a été lue réveillée pendant la mission n'ont pas de `threat`.
- `mgrs`, sur chaque unité et chaque entrée de `zones`, est la chaîne que DCS calcule avec `coord.LLtoMGRS` au mètre (zone de grille, carré de 100 km, puis easting et northing sur 5 + 5 chiffres), par exemple `37S BV 12345 67890` : le site l'affiche sans rien convertir.
- `elevation` est l'altitude du terrain, en mètres entiers au-dessus du niveau de la mer, telle que DCS la donne (`land.getHeight`) et que la carte F10 l'affiche sous le curseur. Elle est sur chaque zone (à son centre, lue une fois par mission : une zone ne bouge pas), sur chaque unité qui n'est pas un avion, sur chaque perte (à l'endroit de la carcasse) et sur chaque pilote éjecté (sous lui, en plus de son `altitude`).
  Un avion n'a pas d'`elevation` : il a son `altitude`, en mètres au-dessus du niveau de la mer, et sa [`pressure_altitude`](#sitac-aircraft). Le flux en temps réel porte `elevation` avec les unités au sol qu'il déplace.
  Pour un point quelconque de la carte, le site demande l'altitude du terrain au bot, qui la lit dans DCS (route `/campaign/point` du plugin `campaign`).
- `supply` donne, **par camp** (`blue`, `red`), le réseau d'approvisionnement : `{ stock, per_hour, factories, routes, deliveries }`.
  `stock` et `per_hour` sont les points du stock sol et sa production par heure, `air_stock` et `air_per_hour` ceux du stock air ; `sides[camp].resources` reste tel quel pour les autres lecteurs.
  `factories` liste les usines du camp : `{ zone, standing, total }` (bâtiments debout et total).
  `routes` donne, pour chaque zone du camp, `{ zone, source, kind, delay }` : la zone qui l'approvisionne, son type (`factory` ou `depot`) et le délai en **secondes** ; une zone qu'aucune source n'atteint est `{ zone, cut_off = true }`, sans source.
  `deliveries` liste ce qui est en route : `{ zone, source, how, phase, eta, cost, route }`.
  `how` vaut `convoy` (un convoi routier existe), `staged` (un convoi statique se tient en vue), `timer` (rien de physique n'existe, seulement le délai : zone isolée, ou zone qui se ravitaille elle-même avant que son convoi n'apparaisse) ou `helicopter` (hélicoptère de ravitaillement ; un hélicoptère de capture n'est pas listé).
  `phase` vaut `waiting_calm` (la zone ne peut pas être approvisionnée : attaquée, convoi ennemi proche, ennemi au sol), `waiting_delay` (le délai court), `staged`, `on_road`, ou `in_the_air` / `landed` pour un hélicoptère.
  `eta` est le temps restant en **secondes**, quand on peut le dire (sur la route, c'est la ligne droite jusqu'à la zone à `supply_speed` : une sous-estimation ; pour un hélicoptère, la distance restante jusqu'à son point d'atterrissage à sa vitesse de croisière, 0 une fois posé) ; `cost` est le nombre de points de ressources que la livraison a coûté.
  `route` est le chemin, en paires `[lat, lon]` : un convoi sur la route suit le même axe que son entrée dans `units` ; un hélicoptère, la ligne de son point de décollage exact à son point d'atterrissage dans la zone qu'il ravitaille ; un convoi statique, le point où il se tient ; une livraison qui attend la fin du calme ou du délai, la ligne de sa source à la zone (un seul point pour une zone qui se ravitaille elle-même).
  Les listes n'ont **aucun trou**, pour rester des listes une fois converties en JSON par le bot.

#### Un avion ennemi {#sitac-aircraft}

La liste `units` porte aussi les avions et hélicoptères IA du camp ennemi **en vol**, quel que soit ce qui les a fait apparaître (CAP de campagne, raid, bombardier, QRA, groupe de l'éditeur de mission).
Restent dehors : un avion au sol, un groupe pas encore activé, une unité pilotée par un humain (la liste `players` l'a déjà), et un AWACS ou un ravitailleur du module SUPPORT (la liste `support` l'a déjà).
Les avions IA amis ne sont pas listés.

| Champ | Type | Unité, valeurs |
|---|---|---|
| `side` | chaîne | le camp ennemi : `"red"` quand les joueurs volent bleu, `"blue"` quand ils volent rouge |
| `kind` | chaîne | toujours `"aircraft"` |
| `type` | chaîne | le type DCS, par exemple `"MiG-29A"` |
| `role` | chaîne | la famille, lue dans les attributs DCS du type, premier trouvé dans cet ordre : `awacs`, `tanker`, `uav`, `helicopter`, `bomber`, `attack`, `fighter`, `transport`, `other` |
| `group` | chaîne | le nom du groupe DCS |
| `lat`, `lon` | nombre | degrés (WGS 84) |
| `mgrs` | chaîne | comme pour toute unité, par exemple `"37S BV 12345 67890"` |
| `altitude` | nombre | mètres au-dessus du niveau de la mer |
| `pressure_altitude` | nombre | l'altitude-pression, en mètres entiers : ce que lit un altimètre calé sur 1013,25 hPa, donc le niveau de vol. La mission la calcule avec la pression que DCS donne là où vole l'avion : la pression et la température du jour comptent toutes les deux. Absent quand DCS ne donne pas de pression |
| `heading` | nombre | degrés depuis le nord vrai, de 0 à 360 : le champ des avions des joueurs dans le flux temps réel |
| `speed` | nombre | vitesse sol en m/s (la montée n'y est pas) : le champ des avions des joueurs dans le flux temps réel |
| `detected` | booléen | vrai quand un radar du camp des joueurs le voit en ce moment, directement ou par liaison de données |
| `name` | chaîne | le nom de l'unité DCS : **flux temps réel seulement**, comme pour les unités au sol |

Il n'y a ni `zone` ni `route`.
`detected` vient de `Controller:getDetectedTargets(Controller.Detection.RADAR, Controller.Detection.DLINK)`, demandé une fois à chaque groupe du camp des joueurs qui contient un radar en état de marche : un AWACS, un EWR, un radar de veille ou de poursuite d'un SAM, un navire de guerre, un chasseur ou un hélicoptère IA équipé d'un radar.
La mission lit dans DCS quels types portent un radar (`Unit:hasSensors`, ou les attributs `AWACS`, `EWR`, `SAM SR`, `SAM TR` quand DCS ne le dit pas), jamais dans une liste de types.
Le radar d'un avion ne compte qu'en vol, et celui d'un pilote humain jamais : DCS ne donne pas accès à ce qu'il voit. La détection visuelle ou optique ne compte pas non plus : elle n'apparaît pas sur l'écran d'un contrôleur.
Un passage de ces radars vaut 10 s (`veafCampaign.DETECTION_SECONDS`) et rien ne reste acquis : un avion qu'aucun radar ne voit plus repasse à `false` au passage suivant.
Sans aucun radar du camp des joueurs en vie, tous les avions ennemis sont `detected = false`.
Un radar éteint ne voit rien : un SAM que Skynet IADS garde éteint tant qu'il n'est pas alerté, ou un SAM en état d'alerte vert, ne marque aucun avion.
Même allumé, un radar de SAM peut ne rien signaler : mesuré le 2026-12-12, un radar de veille Patriot seul, puis avec son poste de commande, n'a signalé aucun chasseur à 100 km pendant 5 min, quand un EWR au même endroit le voyait.
Dans une campagne, un SAM bleu peut donc ne rien ajouter à ce que voit le pilote confirmé ; sans EWR bleu (Syrie du Nord), la carte ne montre plus aucun avion ennemi une fois l'AWACS abattu.

Qui le voit, selon le filtre du bot : le **game master** (`full`) voit tous les avions ennemis ; le **pilote** (`advanced`) et le contrôleur ne voient que ceux qui ont `detected = true`, avec leurs `altitude`, `pressure_altitude`, `heading` et `speed` ; la vue **publique** ne porte pas de `units`.

#### Une unité détruite {#sitac-losses}

La liste `losses` porte les unités détruites, que la carte du site dessine en gris sur la couche « Pertes ».
Elle a les mêmes champs qu'une unité de `units` (`side`, `kind`, `type`, `role`, `group`, `lat`, `lon`, `mgrs`, `elevation`, `zone`, `detected`), plus :

| Champ | Type | Unité, valeurs |
|---|---|---|
| `at` | nombre | le temps de simulation de la perte, en secondes ; absent quand la mission ne le sait pas |
| `time` | nombre | l'heure réelle de la perte, en secondes depuis 1970 (UTC), qui sert à la frise du site ; absent quand l'environnement des scripts de DCS ne donne ni `os`, ni `io` et `lfs` |
| `by` | chaîne | le nom du joueur qui l'a détruite, ou `"ai"` pour une IA ; absent quand aucun événement de destruction ne l'a dit |

`kind` dit d'où vient la carcasse, et combien de temps elle reste :

- `garrison` : une unité morte de la garnison d'une zone, à l'endroit de sa carcasse (son point enregistré si la mission ne l'a pas su). Elle reste d'une mission à l'autre, comme la mort qu'enregistre la sauvegarde, et quitte la liste quand une livraison la ramène : l'unité reprend sa couleur sur la carte. Une perte d'une mission précédente n'a ni `at` ni `by`, mais garde son `time` : la sauvegarde l'écrit dans la fiche de l'unité (`diedAt`).
  Une zone qui perd toute sa garnison devient neutre et oublie ses unités : ses carcasses restent alors jusqu'à la fin de la mission en cours.
- `convoy` : un véhicule de convoi détruit ; `zone` est la destination du convoi.
- `aircraft` : un avion ou hélicoptère IA du camp ennemi abattu, sans `zone`. Comme dans `units`, un appareil d'un humain, un AWACS ou un ravitailleur du module SUPPORT, et les appareils du camp des joueurs n'y sont pas.

Une carcasse de convoi ou d'avion ne reste que jusqu'à la fin de la mission en cours : la sauvegarde ne la garde pas, pour que la carte ne se remplisse pas de gris au fil des soirées.

`detected` est vrai pour une perte du camp des joueurs.
Pour une perte du camp ennemi, il est vrai quand sa zone est **détectée** au moment de la sauvegarde (une carcasse se montre là où l'unité vivante se serait montrée : une zone seulement renseignée n'en montre aucune), ou quand un joueur du camp des joueurs l'a détruite : il sait ce qu'il a touché.
Il est vrai aussi pour un véhicule de convoi que le camp des joueurs détectait au moment de sa mort, par un survol ou par un radar : il le reste jusqu'à la fin de la mission, même après les dix minutes du survol.
Il est faux dans les autres cas, par exemple une unité ennemie qu'une IA a détruite dans une zone que les joueurs ne voient pas.

Qui la voit, selon le filtre du bot : le **game master** (`full`) voit toutes les pertes ; le **pilote** (`advanced`) ne voit que celles qui ont `detected = true` ; la vue **publique** ne porte pas de `losses`.

#### Un impact {#sitac-impacts}

La liste `impacts` donne où ont fini les missiles, les bombes et les salves de roquettes de la mission en cours : la carte du site les dessine sur la couche « Impacts », pour le game master seul.
Une arme finit quand DCS ne l'a plus : elle a touché quelque chose, elle est arrivée au sol, ou elle s'est détruite en l'air.

| Champ | Type | Unité, valeurs |
|---|---|---|
| `lat`, `lon`, `mgrs` | nombre, texte | le lieu : là où l'arme a été vue pour la dernière fois, ou là où elle était quand elle a touché |
| `altitude` | nombre | mètres au-dessus de la mer ; au-dessus de `elevation` pour une arme qui a fini en l'air |
| `elevation` | nombre | l'altitude du terrain à cet endroit, en mètres |
| `at` | nombre | le temps de simulation où la mission a vu l'arme disparaître, en secondes |
| `time` | nombre | l'heure réelle de l'impact, en secondes depuis 1970 (UTC) ; absent quand l'environnement de script de DCS ne donne ni `os`, ni `io` et `lfs` |
| `firedAt` | nombre | le temps de simulation du tir, en secondes ; absent pour une [arme inconnue](#unknown-weapons) |
| `type` | texte | le type DCS de l'arme (`AGM_88`) ; absent pour une arme inconnue |
| `name` | texte | son nom affiché (`AGM-88C HARM`) ; absent quand DCS n'en donne pas |
| `category` | texte | `missile`, `bomb`, `rocket`, ou `unknown` pour une arme inconnue |
| `shooter` | texte | le nom du joueur qui a tiré, sinon le nom de l'unité |
| `shooterType` | texte | le type du tireur (`F-16C_50`) |
| `side` | texte | le camp du tireur, `blue` ou `red` |
| `count` | nombre | les roquettes d'une salve ; 1 pour toute autre arme |
| `target` | table | ce que l'arme a touché, quand DCS l'a dit (`S_EVENT_HIT`) : `type`, `side`, et `player` pour l'avion d'un joueur ; absent sinon |

Ce que la mission suit :

- Les missiles, les bombes et les roquettes. Les obus, les rafales de canon et les torpilles n'y sont pas. Les sous-munitions d'une bombe à sous-munitions ne sont pas suivies : seul le conteneur apparaît, et il garde la première cible qu'elles touchent.
- Les roquettes qu'un même appareil tire à moins de `shots.salvo_seconds` (1 s) d'écart forment une salve : une seule arme, la première roquette, avec leur nombre (`count`). Un panier de 19 roquettes donne un seul impact.
- La mission regarde les armes en vol toutes les `shots.poll_seconds` (1 s). Une arme qui n'a rien touché finit là où elle a été vue pour la dernière fois, jusqu'à une seconde avant sa fin : un missile rapide peut finir quelques centaines de mètres plus loin.
- La mission suit au plus `shots.max_in_flight` (100) armes à la fois : au-delà, une nouvelle arme n'est pas suivie. Elle garde au plus `shots.max_impacts` (300) impacts, les plus récents.
- Les impacts restent jusqu'à la fin de la mission en cours, jamais d'une mission à l'autre, comme les épaves des convois et des avions. Ils sont relevés avec ou sans le [temps réel](#realtime).

Qui la voit, selon le filtre du bot : le **game master** (`full`) seul ; les vues pilote et publique ne portent pas d'`impacts`.

##### Une arme inconnue {#unknown-weapons}

Un pilote peut tirer une arme d'un mod que le serveur n'a pas, par exemple un AGM-88F.
DCS ne signale alors pas le tir au serveur : la mission ne peut pas suivre l'arme, et la carte ne la montre pas en vol.
DCS signale seulement les coups au but, sans dire quelle arme a touché.
La mission en fait un impact de catégorie `unknown`, à la place de la cible touchée.

- Les coups d'un même tireur, à moins de 2 s et de 150 m, font un seul impact.
- Une arme inconnue qui ne touche rien ne laisse aucun impact : DCS n'en dit rien.
- DCS ne nomme pas non plus certains coups d'armes ordinaires tirées par un joueur : un missile, des sous-munitions, les obus de son canon. La mission les rattache au missile ou à la bombe qu'elle suit, et ignore ceux du canon.
- Un coup sans tireur, ou dont le tireur n'est d'aucun camp (une explosion voisine), et une collision ne donnent pas d'impact. La mission prend pour une collision un tireur à moins de 100 m de ce qu'il touche.
- Une arme inconnue qui touche pendant que son tireur tire au canon, ou moins de 5 s après, passe pour des obus : elle ne laisse pas d'impact.
- Une arme inconnue qui touche à moins de 2 km d'une bombe du même tireur, dans les 30 s qui suivent, passe pour des sous-munitions de cette bombe. Ce n'est pas le cas quand DCS a nommé ce que la bombe a touché.
- Au-delà de `shots.max_in_flight` armes en vol, la mission n'en suit pas de nouvelle : un coup que DCS ne nomme pas est alors celui d'une arme inconnue, même pour une arme ordinaire.

Les cinq listes suivantes reprennent les **noms de champs de la sauvegarde Foothold**, pour que la sitac les affiche comme elle affiche Foothold.
Elles sont aussi fraîches que la sauvegarde : une toutes les `save_seconds` (60 s) de simulation, et rien pendant une pause du serveur.

- `players` : chaque joueur dans un slot, des deux camps, avec son camp, son appareil et sa position (`altitude` en mètres), et sa [`pressure_altitude`](#sitac-aircraft).
  `callsign` est l'indicatif de son slot tel que DCS le donne (`Unit.getCallsign`, « Enfield11 »), absent quand DCS n'en donne pas.
  `spawnedAt` est l'heure de mission, en secondes entières, de sa naissance dans cet appareil : un respawn dans le même slot en donne une nouvelle. La fiche de contact du site appartient à la paire « joueur + spawn ». Quand le script n'a pas vu sa naissance, c'est l'heure à laquelle il l'a vu pour la première fois.
- `playerStats` : le classement, par nom de pilote. `Points` est le total des crédits qu'il a gagnés ; `Air`, `Helo`, `SAM` (toute la défense sol-air), `Ground Units`, `Infantry` et `Structure` comptent ses destructions ; `Deaths` ses morts, `Warehouse delivery` ses livraisons d'armement.
  Ces chiffres sont gardés dans la sauvegarde et repartent de zéro avec la campagne. Une capture n'est attribuée à aucun pilote : elle n'apparaît pas au classement.
  Un pilote du camp des joueurs y figure dès qu'il prend un slot, à zéro s'il n'a encore rien gagné.
- `ejectedPilots` : les pilotes du camp des joueurs au sol qu'attend le CSAR, IA comprise ; `lostCredits` donne les crédits qu'il transportait, perdus à l'éjection (un sauvetage ne les rend pas) ; `elevation` l'altitude du terrain sous lui. Un pilote récupéré quitte la liste.
- `missions` : le [tableau des tâches](#tasks), avec le titre que donne le menu F10 ; `description` donne l'avancement d'une tâche de supériorité aérienne ; `kind`, `zone` et `reward` en plus de Foothold.
- `support` : les [AWACS et ravitailleurs](#support) du camp des joueurs, là où ils volent, avec leur sorte (`awacs`, `tanker_boom`, `tanker_basket`, `tanker_both`, `tanker`), leur fréquence en MHz, leur TACAN et leur [`pressure_altitude`](#sitac-aircraft) ; un appareil détruit n'a que son nom et `alive = false`.
  Un appareil en vol porte aussi `route`, ses waypoints **prévus** dans l'éditeur (`latitude`, `longitude`, `altitude` en mètres, `speed` en m/s), et `orbit` quand un waypoint porte une tâche Orbit : `pattern` (`Race-Track` ou `Circle`), `altitude`, `speed` et `points`, un seul point pour un `Circle`, deux pour un `Race-Track` (le waypoint de la tâche et le suivant : DCS vole le tronçon entre les deux). C'est le plan de l'éditeur, statique : il ne suit ni l'appareil, ni une orbite que le module de soutien a déplacée. Il est lu une fois par appareil, limité à 40 waypoints ; absent quand la mission n'en a pas.
- `bullseye` : le bullseye de chaque camp que la mission en déclare un, `{ latitude, longitude }` ; un camp sans bullseye est absent.

Les unités ennemies, zone par zone, n'y sont jamais : c'est la règle du [renseignement](#intel).

## La carte sur le site {#site-map}

La carte de la campagne est une page du site : <https://www.veaf.org/campaign>.
Le plugin `campaign` du bot lit `persistent.state` et `persistent.state.b` sur le serveur, garde le plus récent des deux qui soit entier, et sert son bloc `sitac` au site.
Le site rafraîchit la carte toutes les 30 secondes ; elle est aussi fraîche que la sauvegarde (voir plus bas).

**Trois niveaux, selon le serveur de la campagne.**
Le site déduit le niveau du serveur DCS de la campagne, comme en jeu : une campagne est privée quand son serveur a un mot de passe ([qui est pilote](persistent-campaign/site-map.md#who)).

| Niveau | Qui | Ce qu'on voit |
|---|---|---|
| Visiteur | tout le monde ; sur une campagne privée, un compte ni cadet ni membre | zones, front, territoire, liaisons, convois, crédits, joueurs, soutien (ravitailleurs et AWACS, avec leur hippodrome), et les seules ressources du camp des joueurs |
| Pilote | un cadet ou un membre sur une campagne privée, tout compte connecté sur une campagne publique, le contrôleur (même vue, avec ses outils, dans un profil **Contrôleur**) | en plus : les unités détectées (`units` avec `detected`), leurs pertes et les pertes ennemies détectées (`losses`), et le réseau de ravitaillement (`supply`) du camp des joueurs |
| Game master | `ROLE_CAMPAIGN_GAMEMASTER` | tout : les unités ennemies non détectées, toutes les pertes, les ressources et le ravitaillement des deux camps |

Le filtre est double : le bot ne donne `units`, `losses` et `supply` qu'aux niveaux qui y ont droit, et le site retire à nouveau ce que le niveau de l'utilisateur ne permet pas, quoi que le bot ait répondu.
`player_side` dit au bot et au site de quel camp parler en vue publique et avancée.

**Sur la carte.**

- Un clic sur une unité ou une zone ouvre un panneau avec ses coordonnées en degrés, minutes, secondes (découpées depuis `lat`/`lon`) et en MGRS, la chaîne `mgrs` que DCS a écrite, sans conversion.
- Un bouton de la barre du haut agrandit la carte dans le même onglet ; la [page de la carte](persistent-campaign/site-map.md) décrit tout ce que voit le pilote.
- Les fonds de carte sont Satellite, Plan, Relief et, selon le théâtre du bloc, Olympus ; les couches (zones, convois, joueurs, soutien, et pour les niveaux qui les voient, unités et ravitaillement) se cochent.
  Le navigateur retient le fond et les couches décochées, d'une visite à l'autre.
- Un sélecteur de **profil** (Public, Pilote, Contrôleur, Maître de jeu) permet de voir ce que voit un niveau plus bas, jusqu'au niveau réel de l'utilisateur.
  La page s'ouvre sur Public (sur Contrôleur pour un contrôleur, sur Maître de jeu pour un game master), et le menu **Personnalisation** décoche capacité par capacité (unités, ravitaillement, ressources de l'autre camp…).
  Le profil ne donne aucun droit de plus : il ne fait que filtrer ce que le serveur a envoyé.
  Le bot ne connaît pas le profil Contrôleur : il donne au contrôleur la vue `advanced`, comme au pilote.
- Avec le niveau pilote, la couche **Ravitaillement** trace chaque livraison le long de sa `route`, et le panneau liste les routes avec leur délai, et les livraisons avec leur mode (`convoy`, `staged`, `helicopter`, `timer`), leur phase, leur coût et leur durée restante : ce sont les champs de `supply` décrits plus haut, et les règles du [réseau](#network) (convoi statique visible `network.staging_seconds`, bâtiment d'usine relevé après au moins `factory.rebuild_seconds`, zone attaquée non ravitaillée).

**Pour l'administrateur du site.**
Un rôle de campagne se donne à la main (Administration, Utilisateurs) ou depuis Discord : dans Administration, Rôles Discord, une ligne associe un identifiant de rôle Discord à un rôle du site. Un même rôle Discord peut avoir plusieurs lignes, donc donner plusieurs rôles du site ; seul le doublon exact est refusé.
Les rôles sont alors posés ou retirés à la connexion puis toutes les heures, d'après les rôles du membre sur le Discord de VEAF ; il faut un compte Discord lié.
Côté serveur, le Caddyfile de `VEAF-Servers` laisse passer vers le bot, depuis l'adresse du site seulement, `/serverapi/campaign/list`, `/serverapi/campaign/sitac` et `/serverapi/campaign/live` en GET, et `/serverapi/campaign/live/lease` en POST.
Les deux dernières servent au [temps réel](#realtime).

### Le temps réel {#realtime}

La sauvegarde n'est réécrite que toutes les `save_seconds` (60 s) : rafraîchir la carte plus vite ne montre rien de neuf.
Pour suivre les avions au plus près, la mission envoie aussi les positions directement au bot, mais seulement à la demande.

- Le plugin `campaign` du bot ouvre un **bail** en appelant `veafLive.lease(secondes)` dans la mission (le module de VMCT qui porte le temps réel de [toute mission](GUIDE.md#live-map), campagne ou pas) : 60 s par défaut, 300 s au plus.
  Le site renouvelle ce bail tant qu'un pilote, un contrôleur ou le game master garde le bouton « Temps réel » allumé, et tant que la SITAC enregistre le vol (sa [mémoire des deux dernières heures](../pilot/sitac-recording.md#memory), dès qu'un joueur est sur le serveur) ; sans renouvellement, la mission s'arrête d'elle-même à la fin du bail.
  Le site lit les positions une fois par seconde pour tous ceux qui regardent la même campagne : dix navigateurs ouverts font autant de lectures qu'un seul.
  Il transmet le bail au bot au plus une fois toutes les 20 s : toutes les 30 s pour un navigateur seul, toutes les 20 s pendant que la SITAC enregistre.
- Pendant le bail, la mission envoie au bot les avions des joueurs toutes les `realtime.players_seconds` (1 s) : position, cap, altitude et vitesse ; les avions IA ennemis partent avec eux, au même rythme, avec leur drapeau `detected`.
- Elle envoie aussi les unités au sol toutes les `realtime.ground_seconds` (3 s), par lots de `realtime.batch_units` (50) par tick, pour qu'un tick ne parcoure jamais toutes les unités.
- Les missiles, les bombes et les salves de roquettes en vol partent avec les avions des joueurs, au même rythme (le `weapons` du message, plus bas). Le bot les donne toutes au game master ; au pilote et au contrôleur, il ne donne que celles de leur camp.
- Sans bail, la mission n'envoie rien. Sans DCSServerBot, elle n'envoie rien non plus et ne signale aucune erreur.
- À chaque capture, la mission lance une sauvegarde puis, une fois le fichier écrit, demande au bot de le relire (`campaignRefresh`) : la zone change de couleur sur la carte sans attendre la lecture suivante. Ce push part avec ou sans bail.

Les messages envoyés au bot, par `dcsbot.sendBotTable` :

| `command` | Contenu |
|---|---|
| `campaignLivePlayers` | `time`, `started` (le début de la partie, en temps réel), `side` (le camp des joueurs ; absent hors campagne, où les deux camps jouent), `players` : la forme de `players` dans le bloc `sitac` (`coalition`, `unitType`, `playerName`, `latitude`, `longitude`, `altitude`, `pressure_altitude`), plus `name` (l'unité), `heading` (degrés depuis le nord vrai) et `speed` (vitesse sol, m/s), `callsign` et `spawnedAt` comme dans le bloc, et `objectId`, l'identifiant d'objet DCS de l'appareil, celui que SRS donne comme `unitId` à ses clients ; un avion du camp des joueurs porte aussi `fuel` (son carburant interne, en fraction d'un plein interne, au-delà de 1 avec des bidons) et `weapons` (une liste de `{ name, count, kind }`, `kind` parmi `missile`, `rocket`, `bomb`, `torpedo`, sans les canons ; une liste vide quand il n'emporte rien), jamais un avion ennemi ; `aircraft` : les avions IA ennemis en vol, chacun [au format d'un avion ennemi](#sitac-aircraft) avec son `name` ; `weapons` (celui du message, pas celui d'un joueur) : les missiles, les bombes et les salves de roquettes en vol, chacun avec `id` (le même pendant tout son vol), `latitude`, `longitude`, `altitude`, `heading` (degrés depuis le nord vrai), `speed` (m/s), et `type`, `name`, `category`, `shooter`, `shooterType`, `side` et `count` comme dans [un impact](#sitac-impacts) |
| `campaignLiveUnits` | `time`, `pass` (numéro du passage), `first` (rang de la première unité du lot dans le passage), `count`, `total` (unités du passage), `last` (vrai sur le lot qui finit le passage), `units` : la forme de `units` dans le bloc `sitac`, plus `name` ; aucun avion (ils partent avec `campaignLivePlayers`) |
| `campaignLiveAirfields` | `time`, `airfields` : une liste de `{ id, name, side }`, le camp qui tient chaque aérodrome ; hors campagne, aussi `bullseye` : celui de chaque camp, dans la forme du bloc `sitac`. Il part à l'ouverture du bail, à chaque renouvellement et à chaque changement de camp d'un aérodrome |
| `campaignRefresh` | `time`, `captures` : la liste des `{ zone, side }` que la sauvegarde qui vient d'être écrite contient |

## Les zones en sommeil {#dormancy}

Loin des joueurs, une zone n'a aucune unité dans le monde : sa garnison n'est qu'une ligne de la sauvegarde, avec ses pertes.
Elle réapparaît exactement comme elle était :

- **toujours**, si elle est à moins de `front_depth` (40 km) de la ligne de front tracée sur la carte, ou si elle est reliée à une zone d'un autre camp, ou si une sortie la vise : l'ennemi qui contourne trouve du monde ;
- quand un **avion de joueur ennemi** arrive à moins de `wake_radius` (60 km), ou à portée de sa défense antiaérienne plus `reach_wake_margin` (20 km) quand cette portée va plus loin ;
- quand un **avion ennemi en vol**, IA comprise, arrive à portée de sa défense antiaérienne plus `reach_wake_margin` : un SAM longue portée se réveille donc bien plus tôt qu'une zone qui n'a que des canons ;
- quand un **groupe au sol ennemi** qui n'est pas une garnison (convoi, troupes déposées, spawn) arrive à moins de `ground_wake_radius` (10 km) ;
- quand un **joueur de son camp** est à moins de `friendly_wake_radius` (5 km) de son centre, posé, ou en vol à moins de `friendly_wake_altitude` (300 m) du sol et à moins de `friendly_wake_speed` (150 km/h) : un hélicoptère qui vient charger trouve sa base gardée. Un ami qui passe haut ou vite ne réveille rien.

Parmi les avions IA et les groupes au sol, seuls les ennemis d'une zone la réveillent ; les véhicules posés dans l'éditeur et les avions pas encore activés ne réveillent rien.
La portée d'une défense est celle de ses missiles, lue dans DCS pendant que la zone est éveillée et retenue dans la sauvegarde ; une zone jamais vue éveillée a une portée supposée (75 km avec un SAM longue portée, 40 km avec un SAM moyenne portée, 20 km sinon).
Elle disparaît quand personne n'est venu depuis `sleep_seconds` (600 s), sauf près du front.
Éveillée, une zone garde sa garnison `sleep_margin` (20 km) plus loin qu'elle ne se réveille : un joueur qui oscille autour de 60 km ne la fait pas disparaître et réapparaître.
Endormie depuis moins de `wake_rest_seconds` (300 s), elle ne se réveille que pour le front, une sortie ou un joueur, pas pour un avion IA qui passe.

Au plus `max_awake_zones` (12) zones de l'arrière sont éveillées à la fois ; le front et les cibles de sorties ne comptent pas.
Quand la limite est atteinte, une zone voulue par un joueur prend la place d'une zone voulue seulement par une IA, ou d'une zone voulue par un joueur plus lointain ; une zone voulue par un joueur ami passe après toutes les autres ; entre zones voulues par des IA, la première garde sa place, pour que des avions qui passent ne fassent pas apparaître et disparaître les zones en boucle.
Une seule zone se réveille à chaque battement de 10 s, pour ne pas faire apparaître tout le front d'un coup.
Sa garnison arrive groupe par groupe, environ `wake_units_per_beat` (10) unités à chaque battement, la batterie longue portée en dernier, sans jamais couper un groupe (un lanceur séparé de son radar ne tire pas) : les 42 unités de Hama d'un coup gelaient le serveur ; la garnison d'une zone prise arrive de la même façon.

## Un front qui bouge tout seul {#front}

- **Contre-attaques** : toutes les `attack_seconds` (900 s), un camp listé dans `attacks` (le rouge par défaut) envoie un convoi d'assaut contre la zone ennemie la plus faible qui le borde.
  Seuls ces camps envoient aussi d'eux-mêmes des convois vers une zone neutre ; le camp des joueurs achète les siens (F10 → Autres → VEAF → Campagne → Assauts), sauf s'il est listé lui aussi (voir [Les assauts amis](#friendly-assaults)), et aucun convoi automatique ne part vers une zone qu'un convoi du même camp vise déjà.
- **Autant de convois que de joueurs pour les arrêter** : un camp a sur la route un convoi d'assaut par tranche de `players_per_convoy` (4) joueurs adverses armés pour en arrêter un, arrondi au-dessus, au moins 1, au plus `max_convoys` (3) ; les assauts vers une zone neutre comptent aussi, et attendent qu'une place se libère.
  Compte un joueur dans un slot, en vol ou au sol, qui emporte des bombes, des roquettes ou des missiles air-sol (Maverick, Hellfire, APKWS…) ; un chasseur armé pour l'air-air seulement, ou un avion SEAD qui n'emporte que des missiles antiradar, ne compte pas, et le canon non plus.
  Un convoi déjà sur la route y reste quand des joueurs partent : le compte ne décide que du départ d'un nouveau convoi. Le 20/11/2026, à trois joueurs, le rouge gardait trois convois sur la route toute la soirée.
- **Une contre-attaque va là où les joueurs ne sont pas** : une zone est défendue quand un de ces joueurs est à moins de `defended_radius` (30 km) de son centre ; la contre-attaque prend la zone non défendue la plus faible, et la plus faible tout court seulement si toutes sont défendues.
  Les joueurs entendent parler du convoi comme avant et peuvent faire demi-tour : la règle les fait choisir entre défendre et attaquer, elle ne cache pas l'attaque.
- **Un convoi d'assaut roule à `assault_speed` (55 km/h)**, un convoi de ravitaillement à `supply_speed` (70 km/h), sans se disperser sous le feu ; à son départ, `dcs.log` donne la longueur de sa route, le temps qu'il lui faut et quand il sera retiré, puis toutes les `convoy_report_seconds` (300 s) sa distance à sa cible et s'il avance, s'arrête ou fait demi-tour.
  Sous des avions il poursuit sa route ; s'il se replie devant plus fort que lui au sol pendant `fall_back_seconds` (120 s) sans reprendre sa route, son assaut est fini : il est retiré.
- **Un convoi qui n'arrivera pas libère sa place** : dès que sa cible est à son camp (un hélicoptère l'a prise avant lui), quand il se replie, ou après le temps que demande sa route (une fois et demie le temps prévu, `convoy_timeout`, 2 700 s, au moins), il est retiré de la carte et le prix de ses survivants retourne à son camp ; le 17/11/2026, à 20 km/h sur des routes de 40 à 60 km, les 45 minutes retiraient chaque convoi avant son arrivée.
  **Jamais sous les yeux des joueurs** : un convoi à retirer reste en jeu tant qu'un joueur est à moins de `wake_radius` de lui, ou qu'il a été au contact dans les `retire_quiet_seconds` (300 s) — un coup tiré ou reçu, un ennemi nouvellement en vue, mais pas ses propres tentatives de foncer sur un ennemi qu'il n'atteint pas ; ses pertes comptent, et seuls ses survivants au moment où il part sont rendus. Le 19/11/2026, l'assaut d'Alep sur Menagh disparaissait sous les tirs d'un joueur.
- **L'autre camp est prévenu aussitôt** du départ d'un convoi, et voit son axe sur la carte.
- **Ravitaillement** : une livraison dans une zone amie abîmée ramène les unités mortes de son premier groupe touché, **payées sur le stock de [ressources](#resources) du camp** au prix que coûterait leur spawn, les moins chères d'abord ; ce que le stock ne peut pas payer reste mort (un camp dont les ressources ne sont pas comptées récupère tout le groupe).
  Livrent : une caisse « Zone supplies » posée dans la zone, des troupes CTLD 2 déposées dans la zone (sauf l'équipe espion et les équipes JTAC), un hélicoptère de ravitaillement posé.
- **Hélicoptères IA** : toutes les `supply_seconds` (600 s), un camp listé dans `supply` (le rouge par défaut) envoie un hélicoptère (`helicopter`, Mi-8MT rouge, UH-1H bleu) vers une zone neutre qui le borde, qu'il prend en s'y posant, ou à défaut vers sa zone la plus abîmée, qu'il ravitaille ; `max_helicopters` (2) en vol au plus, et un hélicoptère qui ne s'est pas posé à temps est retiré : le temps de sa route à 40 m/s, une fois et demie, plus 5 minutes pour la mise en route et le poser, et au moins `helicopter_timeout` (1 200 s) ; `dcs.log` le dit à son départ (`… leaves [Bassel Al-Assad] to resupply [Jisr al-Shughur], 57 km, timeout 41 min`). Le 22/11/2026, les 20 minutes fixes retiraient en route chaque Mi-8 envoyé à 57 km, et le suivant partait aussitôt.
  L'autre camp est prévenu à son départ, pour l'intercepter.
  Un hélicoptère qui se repose loin de sa zone a échoué aussitôt, et `dcs.log` dit où il s'est posé.
  Dans une zone d'aérodrome, il se pose sur le terrain ; dans une autre zone (une ville, un point), sur l'endroit dégagé le plus proche du centre, dans les 60 % de son rayon : envoyés au centre d'Afrin, quatre Mi-8 ont fait demi-tour aussitôt.
- **L'IA retient ce qui échoue** : après `route_failures` (2) hélicoptères ou convois d'assaut d'un camp ratés de suite vers la même zone, ce camp n'y envoie plus rien de ce genre pendant `route_failure_seconds` (3 600 s) ; un succès efface le compte.

## L'aviation ennemie {#air}

- **CAP** : l'ennemi tient en l'air une CAP par tranche de `air.cap_per_players` (1) joueurs du [niveau d'opposition](scripts/veafQraManager.md#opposition-level), au-dessus de sa zone du front la plus proche de nos chasseurs.
  Ce niveau suit les **chasseurs** en l'air : les joueurs qui emportent un missile air-air à guidage radar (le suivi `air_to_air`, mis d'office quand la mission ne suit rien d'autre). Hélicoptères et avions d'attaque (A-10, Su-25, AV-8B…) ne comptent pas : quand aucun chasseur ne vole, aucune CAP ne décolle.
  Son cercle de patrouille (40 km au plus) s'arrête 15 km avant la portée des défenses antiaériennes de nos zones ; quand même un cercle de 5 km serait à leur portée, elle prend la zone du front suivante, et ne part pas si aucune ne convient : elle ne vient pas se jeter dans nos SAM.
  Elle engage nos avions de combat ; un hélicoptère ou un avion d'attaque qu'elle détecte n'est engagé que sur un tirage de `air.cap_helicopter_chance` (25 %), fait une fois par appareil, comme l'option `InvisibleA10` de Foothold.
  Depuis le 13/12/2026, il en tient une par chasseur (une pour deux avant) : Foothold en tient deux pour un joueur, trois pour deux. Sa CAP par défaut est un MiG-29S armé de quatre R-77, comme celle de Foothold : le 12/12/2026, les MiG-29A de la CAP n'ont tiré que des R-60 et des R-73 avant que le F-15E de Rex les abatte à 30 km.
  Elle **va aussi chercher** un joueur qu'elle engagerait, hors de son cercle mais à moins de 30 km (`CAP_COMMIT_MARGIN`), et le lâche quand il s'éloigne ; elle ne le suit pas sous la défense antiaérienne de nos zones. Avant le 2026-12-01, elle n'engageait que ce que son radar montrait dans le cercle (22 km sur Hama), et un joueur à 40 km n'était jamais rencontré. Au plus `air.max_flights` (6) vols sont en l'air en même temps, frappes et CAP ensemble.
- **Balayages légers** : quand aucun chasseur n'est en l'air, chaque minute un tirage de `air.sweep_chance` (20 %) peut envoyer un avion léger (`air.<camp>.sweep` : un L-39ZA avec deux R-60M par défaut ; un Su-25 demande un loadout de la liste livrée) sur l'hélicoptère ou l'avion d'attaque le plus proche à moins de 50 km d'une zone du camp ennemi, depuis son terrain utilisable le plus proche. Il est payé sur le [stock air](#air-stock) du camp comme toute sortie, et `air.sweep_cooldown_seconds` (1 800 s) doivent s'écouler avant le suivant. Il n'attaque que le groupe de ce joueur.
- **Frappes** : toutes les `air.strike_seconds` (900 s), une frappe CAS (sur la zone qui a le plus d'unités) ou SEAD (sur celle qui a le plus de défense antiaérienne), en alternance, sur une zone qui borde le territoire ennemi.
  Une frappe CAS laisse de côté une zone sous une défense antiaérienne mesurée de 15 km ou plus (un Hawk, un SA-6), la sienne ou celle d'une voisine : c'est le travail de la SEAD.
  Une frappe n'ouvre le feu que sur les unités au sol de sa zone (ROE *open fire*, pas *weapons free*), même armée de missiles air-air : le 22/11/2026, un Su-25 en *weapons free* avait abattu l'AWACS avec ses R-60M.
- Elles **décollent** de l'aérodrome ennemi le plus proche, moteur chaud sur des parkings libres (les abris d'abord, les places ouvertes ensuite ; un gros avion, bombardier ou transport, jamais dans un abri), ou de la piste quand il n'y en a pas assez ; sans aérodrome, pas de sortie. Il en va de même pour la CAP, la BARCAP et le Hunter ; les vols d'un [raid de bombardiers](#bombers), eux, partent de la piste, sauf un bombardier qui ne sait rouler sur aucun terrain à portée.
  Rien ne décolle d'un aérodrome à moins de `takeoff_threat_range` (40 km) d'une défense antiaérienne ennemie dont la portée a été mesurée (un Patriot abattrait les avions pendant qu'ils montent) ; la portée que donne DCS est celle du missile contre une cible haute, bien plus longue que celle à laquelle le SAM voit un avion qui décolle, d'où ce plafond, une estimation à régler.
  Aucun avion de l'IA ne part d'un terrain dont la plus longue piste fait moins de `min_runway_length` (1 500 m), et un seul vol à la fois part de la piste d'un terrain : le 17/11/2026, quinze avions envoyés de Taftanaz se sont empilés sur un même point de sa piste sans jamais décoller.
  Un vol encore au sol `takeoff_timeout` (600 s) après son apparition est retiré, son prix rendu au stock, et son terrain n'envoie plus d'avion pendant `grounded_seconds` (3 600 s).
  Rien ne décolle d'un aérodrome qu'un joueur du camp adverse survole à moins de 10 km : le 12/12/2026, des MiG-29 sont apparus sous le nez de Rex, au-dessus du terrain qu'il attaquait. Le terrain le plus proche après lui envoie le vol, et aucun ne part quand le camp n'en a pas d'autre.
  Une **SEAD** décolle quand même : éteindre cette défense est son travail, et ce qu'elle détruit libère le terrain pour les frappes.
  Sinon la sortie part d'un autre aérodrome, ou ne part pas, et `dcs.log` le dit (`[CAMPAIGN DECISION] nothing of red takes off from [Senaki]: it is under the air defence of [Kobuleti]`).
  `air.max_flights` (6) vols en l'air au plus par camp.
- **Niveau des pilotes** : tous les avions que la campagne fait voler (CAP, frappes, raids, balayages, Hunter de l'IA, et les vols achetés à la boutique) ont le niveau `air.skill`, `Excellent` par défaut (`High` avant le 13/12/2026) ; les valeurs de DCS sont `Average`, `Good`, `High`, `Excellent` et `Random`.
- **Hunter** : un joueur en chasseur qui enchaîne les victoires (entre 8 et 16 au sol, ou entre 4 et 8 en l'air, tiré une fois par vie) a ensuite 10 % de chances à chaque victoire de voir décoller deux chasseurs ennemis contre ce joueur ; son camp est prévenu.

Les avions se déclarent par type et chargement **par son nom** dans l'éditeur de mission ; les outils vérifient l'un et l'autre et en tirent les pylônes, si bien que la mission n'a besoin d'aucun modèle d'avion.

```yaml
dynamic:
  air:
    red:
      cap:  { type: MiG-29S, loadout: "R-77*4,R-73*2,Fuel-1500", count: 2 }
      cas:  { type: Su-25, loadout: "FAB-250*4,UB-13*2,R-60M*2,Fuel*2", count: 2 }
      sead: { type: MiG-27K, loadout: "Kh-25MPU*2,R-60M*2,Fuel", count: 2 }
    blue:
      cap:  { type: F-15C, loadout: "AIM-9*2,AIM-120*2,AIM-7*4,Fuel*3", count: 2 }
```

Ce sont les valeurs par défaut, faites pour l'ère `MODERN` : une campagne d'une autre ère déclare les siens.
Une campagne `COLD_WAR` garde d'office pour la CAP rouge le MiG-29A avec `R-73*2,R-60M*2,R-27R*2` : le R-77 est entré en service dans les années 1990.
Un chargement inconnu est refusé par `campaign validate`, avec la liste des chargements du type.

## La CAP amie {#friendly-cap}

Un camp listé dans `cap` tient une CAP en l'air de lui-même, sans passer par la [boutique](#shop).
Par défaut, `cap: [red]` : seul l'ennemi en tient une.
Pour une campagne où les joueurs volent bleu, `cap: [red, blue]` ajoute la CAP amie.
L'ennemi des joueurs garde sa CAP quoi que dise la liste : elle se règle sur les joueurs (voir [l'aviation ennemie](#air)).

- **Quand** : une CAP amie décolle dès qu'un chasseur ennemi est en l'air : une CAP, un balayage, ou un joueur adverse armé pour le combat aérien.
  Une seule vole à la fois.
  Elle est remplacée quand elle tombe, tant que le camp peut la payer.
- **Où** : au-dessus de notre zone du front la plus proche des chasseurs ennemis, au départ de notre aérodrome le plus proche.
  Son cercle s'arrête 15 km avant la portée des défenses ennemies, comme celui de la CAP ennemie.
  Elle va chercher un chasseur ennemi à moins de 30 km de son cercle.
- **Qui paie** : le [stock air](#air-stock) du camp, au prix de ses avions (`air.<camp>.cap`, deux F-15C par défaut pour le bleu).
  Les crédits des joueurs n'y servent pas.
  Un vol resté au sol est retiré, et son prix revient au stock.
- **Les joueurs sont prévenus** de son départ : « CAP amie en l'air : 2 F-15C décollent de Kobuleti pour couvrir Poti dans un rayon de 30 km. »
  Elle n'apparaît pas encore sur la carte web.

Trois garde-fous l'empêchent de vider le stock, l'IA de DCS perdant souvent ses avions :

- **Un budget par heure** : les sorties automatiques d'un camp dépensent au plus `resources.auto_share` (25 %) de son stock air sur une heure glissante ; ce stock compte aussi une heure de production de ses bases, sans quoi 25 % des 220 points de départ ne paieraient pas une CAP de 60.
  Au-delà, `dcs.log` le dit une fois : `blue sends no CAP: its automatic sorties spent their 25% of the stock this hour (… points left, a CAP costs …)`.
- **La réserve** : comme toute sortie de l'IA, elle ne part pas si le stock air passait sous `resources.reserve` (100).
- **Le recul après un échec** : une CAP abattue, ou restée au sol, sans avoir rien abattu compte comme un échec.
  Après `route_failures` (2) échecs de suite sur une zone, le camp n'y envoie plus de CAP pendant `route_failure_seconds` (3 600 s), et prend sa zone du front suivante s'il en a une.
  Une CAP qui a abattu un avion efface le compte ; une CAP rentrée sans perte ne compte pas.

## Les assauts amis {#friendly-assaults}

Ajoutez le camp des joueurs à `attacks` pour que ses convois d'assaut partent d'eux-mêmes : les joueurs ont alors des convois à protéger, sans passer par la boutique.

```yaml
dynamic:
  attacks: [red, blue]
```

- **Quand et où** : comme les contre-attaques de l'ennemi, toutes les `attack_seconds` (900 s), contre la zone ennemie la plus faible qui nous borde, et vers une zone neutre voisine.
  Face à une IA sans joueur, un seul de nos convois d'assaut roule à la fois ; un convoi acheté compte aussi.
- **Les joueurs sont prévenus** : un message au départ, une [tâche](#tasks) « Escorter le convoi d'assaut » dont le marqueur suit le convoi, un rappel à chaque pilote qui prend un slot, puis un message à `intel_close_km` (15 km) de la cible.
- **Qui paie** : le stock sol du camp, pas les crédits des joueurs.

Les mêmes garde-fous que pour la CAP amie protègent ce stock :

- **Un budget par heure** : au plus `resources.auto_share` (25 %) du stock sol, compté à part du stock air.
- **La réserve** : aucun convoi ne part si le stock sol passait sous `resources.reserve` (100).
- **Le recul après un échec** : après `route_failures` (2) convois perdus de suite vers une zone, le camp n'y envoie plus rien pendant `route_failure_seconds` (3 600 s).

`dcs.log` dit chaque départ, et une fois chaque refus : `blue sends no assault on [Senaki]: …`.
Les assauts achetés ne sont pas limités par ces règles.

## Les événements {#events}

Deux événements surviennent d'eux-mêmes, seulement quand au moins un joueur du camp est en vol :

- **Un convoi demande du soutien** : un de nos convois, d'assaut ou de ravitaillement, qui tire ou se fait tirer dessus appelle les joueurs, une seule fois par convoi.
  Une [tâche](#tasks) « Soutenir le convoi attaqué » apparaît.
  Elle rapporte 200 crédits si le convoi arrive, ou si plus rien n'est tiré pendant `retire_quiet_seconds` (300 s).
  Elle coûte `events.support_penalty` (150) crédits au camp si le convoi est détruit ; le solde ne descend jamais sous zéro.
  Si plus aucun joueur ne vole quand le convoi est détruit, ou si le convoi est retiré avant d'arriver, la tâche est retirée sans rien rapporter ni coûter.
- **Un drone JTAC rejoint une attaque** : quand une zone ennemie vient de perdre une unité ou un bâtiment et qu'un joueur vole à moins de `events.jtac_range` (30 km), un MQ-9 arrive au-dessus d'elle et désigne ses cibles au laser, code 1687.
  La zone est alors [détectée](#intel).
  Il reste `events.jtac_seconds` (1 800 s), ou jusqu'à la chute de la zone.
  Un seul drone d'événement vole à la fois, et le suivant attend `events.jtac_cooldown_seconds` (1 800 s).
  Il est payé par le stock air du camp, avec les mêmes garde-fous que la CAP amie.
  Quand le camp des joueurs est dans `cap`, le drone ne part que si le budget de l'heure peut encore payer une CAP après lui : une petite campagne avec CAP amie peut donc ne jamais le voir, sauf à monter `resources.auto_share`.
  Il ne vient pas au-dessus d'une zone qui a déjà un drone acheté à la boutique.

`events.convoy_support: false` et `events.jtac: false` coupent chacun le leur.

## Crédits et boutique {#shop}

La coalition des joueurs a un compte, sauvegardé avec la campagne : `economy.start_credits` (500) au départ.

| Gain | Réglage | Par défaut |
|---|---|---|
| un joueur détruit une unité au sol | `economy.kill_ground` | 10 |
| un joueur détruit un SAM (une unité que le classement compte comme `SAM` : attribut DCS `SAM related` ou `Air Defence` ; un tireur MANPAD (Igla, Stinger) ou son poste de commandement en fait partie, bien qu'ils soient aussi de l'infanterie) | `economy.kill_sam` | 30 |
| un joueur abat un avion ou un hélicoptère | `economy.kill_air` | 50 |
| un joueur détruit un bâtiment d'une zone ennemie (une [usine](#zone-kinds), un dépôt) | `economy.kill_building` | 100 |
| un pilote ramène au MASH des pilotes éjectés que le module CSAR a posés, par pilote, à ce pilote | `economy.rescue` | 200 |
| une zone prise | `economy.capture` | 200 |
| une livraison dans une zone amie | `economy.delivery` | 100 |
| une [tâche](#tasks) accomplie | `tasks.rewards` | 200 à 400 |

Ces gains sont ceux de Foothold, éprouvés sur ses serveurs (20/11/2026).
Une victoire d'un joueur — unité, SAM, aéronef ou bâtiment — paie en deux temps : `economy.landing_share` (50 %) en est gardé jusqu'à ce que le pilote se pose sur un aérodrome, une FARP ou un porte-avions ami, et perdu s'il s'éjecte, meurt ou s'écrase ; le reste est gagné aussitôt.
Les deux parts vont au compte de la coalition.
Une unité au sol détruite compte même quand DCS ne la trouve plus par son nom au moment du kill : son camp est demandé à l'objet DCS, sinon aux garnisons, convois d'assaut et appareils de la campagne.
Les autres gains, qu'aucun pilote seul ne porte, sont payés en entier.

### Mes gains {#my-earnings}

F10 → Autres → VEAF → Campagne → **Mes gains** → Afficher : chaque pilote lit ses propres chiffres, à lui seul.
Dans un groupe de plusieurs slots joueurs, l'entrée a un sous-menu par pilote, à son indicatif.

- **Cette session** : ce qu'il a gagné, par raison (victoires, bonus encaissé à l'atterrissage, sauvetages, livraisons d'armement).
  La session est celle du bilan `CREDITS SUMMARY` du journal : elle repart de zéro quand plus personne n'est en slot, jamais sous un pilote en vol.
- **À bord** : la part de ses victoires que son appareil garde jusqu'à l'atterrissage sur un terrain, une FARP ou un porte-avions ami.
- **Campagne** : son total depuis le début de la campagne, et son rang parmi les pilotes.
- **Tableau de chasse** : ses victoires par catégorie (avions, hélicoptères, défense sol-air, véhicules, infanterie, bâtiments), ses livraisons d'armement et ses morts, seulement ce qui n'est pas à zéro.
- **L'équipe** : ce que les prises, les tâches et les ravitaillements du réseau ont rapporté à tout le camp pendant la session.

Un pilote qui n'a encore rien gagné lit « rien encore cette session ».

F10 → Autres → VEAF → Campagne → **Boutique** : chaque article donne la liste des zones auxquelles il s'applique.
Un achat refusé (plus de cible, rien à portée) ne coûte rien.

| Article | Effet | Prix |
|---|---|---|
| Drone JTAC | un MQ-9 au-dessus d'une zone ennemie, qui désigne au laser (code 1688) ; la zone est aussi reconnue | 300 |
| Éclairage | des fusées éclairantes au-dessus d'une zone | 50 |
| Fumigènes sur cibles | de la fumée rouge sur trois unités d'une zone ennemie | 50 |
| Renseignement | la composition d'une zone ennemie pour une heure | 150 |
| CAP amie | une CAP de notre camp au-dessus d'une de nos zones | 400 |
| BARCAP | une CAP de notre camp tenue devant une zone ennemie, hors de portée de ses défenses, pour couvrir les hélicoptères et les avions qui vont la frapper | 400 |
| Hélico de capture | un hélicoptère qui va prendre une zone neutre | 250 |
| Hélico de ravitaillement | un hélicoptère qui va ravitailler une de nos zones abîmées | 200 |
| Raid de bombardiers escorté | un [raid combiné](#bombers) — BARCAP, SEAD, bombardier — sur une zone ennemie, ses bâtiments d'abord | 1300 |
| Raid de bombardiers sans escorte | le bombardier seul, sans BARCAP ni SEAD : il passe ou se fait abattre | 600 |
| Vol CAS | un vol d'attaque de notre camp (`air.<camp>.cas`) qui frappe les unités au sol d'une zone ennemie, puis rentre ; un seul en l'air à la fois | 500 |
| Vol SEAD | un vol SEAD de notre camp (`air.<camp>.sead`) qui frappe la défense antiaérienne d'une zone ennemie, puis rentre ; un seul en l'air à la fois | 600 |
| Escorte de mon groupe | deux chasseurs pour le groupe de l'acheteur, qui partent en l'air au-dessus de notre aérodrome le plus proche : un avion reçoit la tâche d'escorte de DCS ; un hélicoptère, trop lent pour des chasseurs, une CAP de 15 km au-dessus de lui, déplacée quand il a avancé de 8 km. Dans le menu de chaque pilote | 300 |
| Ravitailleur | un article par ravitailleur que nomme `economy.tanker` — un nom, ou une liste : la perche et le panier —, qu'il fait réapparaître (un asset de la mission) puis [replace](#support) hors de portée ; absent sans aucun | 300 |

Le **convoi d'assaut** s'achète aussi en crédits, mais ailleurs : F10 → Autres → VEAF → Campagne → **Assauts (300 cr.)**, une entrée par zone à nous et voisine que nous ne tenons pas.
Un convoi blindé part aussitôt de la première vers la seconde ; il est ouvert à tous les pilotes du camp des joueurs, sans mot de passe VEAF, comme la boutique.
Il est remboursé si aucun convoi ne part (plus rien en réserve), et refusé sans rien débiter si la zone de départ n'est plus à nous, si la cible l'est déjà ou si un convoi y va déjà.
Le plafond de convois (`max_convoys`) ne retient que les convois que l'IA envoie d'elle-même, jamais un assaut acheté.
Hors d'une campagne persistante, l'ordre est gratuit et reste réservé aux pilotes confirmés.
La BARCAP se tient sur l'axe entre la zone ennemie et notre aérodrome le plus proche, au premier point où son cercle de 15 km reste à 15 km hors de portée de **toutes** les défenses ennemies (pas seulement celles de la zone visée), son centre étant donc 30 km au-delà ; quand aucun point de l'axe n'est hors de portée, elle tient au-dessus de son aérodrome.
La portée se mesure sur les missiles que portent les unités de la zone quand elle est éveillée ; une zone endormie est supposée porter à 75 km si elle a un [SAM longue portée](#long-range-sams), 40 km si elle a un SAM moyenne portée, 20 km sinon, et le message le dit.

Les vols CAS et SEAD sont les frappes de l'[aviation ennemie](#air), avec les avions de notre camp : ils décollent de notre aérodrome le plus proche de la zone d'où un avion peut partir (piste assez longue, pas sous une défense antiaérienne ennemie, sauf pour la SEAD), et le message dit d'où.
La SEAD part tout de suite : elle n'attend pas d'ordre du joueur (« push on command » de Foothold, pas fait).

Les prix se changent dans `economy.prices` (`jtac`, `illumination`, `smoke`, `intel`, `cap`, `barcap`, `capture`, `resupply`, `bomber` (raid escorté), `bomber_alone` (bombardier seul), `cas`, `sead`, `escort`, `tanker`, les [renforts de zone](#upgrades) par leur nom, et `assault` pour l'ordre d'assaut de F10 → Autres → VEAF → Campagne → Assauts, 300).
Ce que les joueurs achètent se paie en crédits, jamais sur les [ressources](#resources).
Le vol qu'un achat fait partir aussitôt (le bombardier d'un raid, la CAP, la frappe), encore au sol `takeoff_timeout` (600 s) après son apparition, est retiré comme ceux de l'IA : l'achat est remboursé en crédits, une seule fois, son raid s'arrête avec tous ses vols, et le camp reçoit un message qui le dit (« Raid de bombardiers sans escorte n'a pas pu décoller de Hatay : retiré, 600 crédits rendus, solde … »).
L'escorte, la SEAD et la BARCAP d'un raid escorté partent ensuite : restées au sol, elles sont retirées de la même façon, sans remboursement, puisque le bombardier, lui, est parti.
Le terrain n'envoie plus d'avion pendant `grounded_seconds` (3 600 s), pour que l'achat suivant ne reste pas bloqué au même endroit.
Un hélico acheté (capture ou ravitaillement) perdu avant de s'être éloigné de plus de 5 km de son départ (`veafCampaignOps.HELICOPTER_REFUND_RADIUS`) est remboursé de la même façon, une seule fois ; perdu plus loin, abattu ou non, il ne rend rien.
Le 12/12/2026, un UH-1H de capture acheté a avorté 5 s après son décollage, sans tir ni coup reçu, et ses 250 crédits étaient perdus.
Chaque achat refusé est aussi écrit dans `dcs.log` avec sa raison (`refused [capture] for [Bassel Al-Assad]: …`), et la ligne d'un hélico perdu dit ce que DCS en répond encore : unité encore présente ou non, sa vie, en vol ou au sol, sa distance au départ.

### Renforcer une zone {#upgrades}

F10 → Autres → VEAF → Campagne → Boutique → **Renforcer une zone** → une de nos zones : un groupe acheté qui rejoint la garnison de la zone, comme les « Zone Upgrades » de Foothold.

| Renfort | Nom dans `economy.prices` | Groupe | Époques |
|---|---|---|---|
| Batterie Hawk | `hawk` | `hawk` de `veaf-units.yaml` | guerre froide, moderne |
| Batterie NASAMS | `nasams` | `nasams` | moderne |
| Batterie IRIS-T SLM | `iristslm` | `iristslm` (pack Currenthill, livré avec DCS) | moderne |
| Batterie Patriot | `patriot` | `patriot` ; une seule par zone | moderne |
| Section Avenger | `avenger` | `avenger_squad` | moderne |
| Batterie Rapier | `rapier` | `rapier_radar` (avec son radar Blindfire) | guerre froide, moderne |
| Section Gepard | `gepard` | trois Gepard et un camion | guerre froide, moderne |
| Section d'infanterie | `infantry` | tirée comme celles des garnisons | toutes |
| Peloton blindé | `armor` | tiré comme ceux des garnisons | toutes |

- Le groupe est posé comme la garnison, hors du béton et des bâtiments, puis il en fait partie : sauvegardé, endormi et réveillé avec la zone, renforcé par les livraisons au prix de ses unités, perdu avec la zone.
- Une zone tient `economy.upgrades_per_zone` (2) renforts achetés ; la boutique refuse le suivant, et une deuxième batterie Patriot sur la même zone, en disant pourquoi. Un achat refusé ne coûte rien.
- Un renfort coûte le prix de ses unités au [spawn payant](#paid-spawns), en crédits (`economy.credits_per_point`, 6) : une batterie Hawk coûte ce que coûte son spawn.
  Sa composition est tirée une fois par mission, si bien que le prix du menu est celui du groupe posé.
- Les [prix par type](#resources) des éléments de SAM mettent les renforts de défense aérienne près des prix de Foothold (20/11/2026, sur 8 tirages) :

  | Renfort | Prix | Foothold |
  |---|---|---|
  | Batterie Hawk | 1 970 à 2 030 | 2 000 |
  | Batterie NASAMS | 1 980, ou 2 970 quand son groupe tire un second Avenger | 2 000 |
  | Batterie IRIS-T SLM (22/11/2026) | 2 040 à 2 050 | — |
  | Batterie Patriot | 4 960 à 5 060 | 5 000 |
  | Section Avenger | 1 000 | 1 000 |
  | Batterie Rapier (22/11/2026) | 1 060 à 1 070 | — |
  | Section Gepard | 750 | 750 |
  | Section d'infanterie | 40 à 60 | 500 |
  | Peloton blindé | 70 à 145 | 1 000 |

  L'infanterie et les blindés restent au prix de leurs unités : les amener aux prix de Foothold multiplierait par 7 à 10 le prix des fantassins et des blindés, donc celui des garnisons, des convois et des renforts du rouge.
- `economy.prices` fixe le prix d'un renfort à la main.
- `dcs.log` dit chaque achat (`bought the upgrade [hawk] for [Hatay]`, et `[CAMPAIGN SHOP]` avec le [journal de mise au point](#debug-log)).

### Tester l'équilibrage sans serveur {#economy-simulator}

Le simulateur d'économie joue la campagne Oronte avec le vrai code de la campagne (les quatre modules), sans DCS, comme le rapport de rythme d'Iron Gall.
Il fait avancer le temps par passages de la boucle ; les combats ne sont pas simulés : ce que fait une équipe de joueurs virtuels est tiré de taux (victimes par heure, captures par soirée, éjections), réglés sur les journaux du serveur des 17 et 19/11/2026.
L'IA rouge joue avec son vrai code de décision : production, CAP et frappes, hélicoptères, convois, renforts au prix des unités.

Depuis le dépôt :

```powershell
poetry run campaign-sim report 9 5 --csv economie.csv
```

Il fait jouer 9 h (trois soirées de 3 h), sur 5 graines, trois équipes (occasionnelle, moyenne, experte) avec quatre stratégies d'achat : ne rien acheter, acheter le moins cher pas encore acheté, économiser pour un Hawk, pour un Patriot.
Pour chacune, la partie médiane donne l'heure du premier achat de chaque article, les crédits gagnés et dépensés heure par heure, le stock rouge, et l'heure à partir de laquelle le rouge ne peut plus payer une SEAD ou un raid ; `--csv` écrit les lignes heure par heure.
`poetry run campaign-sim calibrate` vérifie le réglage des taux : l'équipe moyenne doit gagner environ 2 000 crédits par soirée avec les gains d'avant le 20/11/2026, ce que le serveur a mesuré.

Le test `test/lua/test_campaignEconomySim.lua` garde trois bornes, mesurées le 20/11/2026 : l'équipe moyenne achète sa première CAP entre 1 h et 3 h de jeu (2 h 30 mesurées), son Hawk entre 1 h 30 et 6 h en économisant (2 h 50), et le rouge peut payer une SEAD pendant 45 minutes au moins (1 h). Un prix ou un gain qui casse ce rythme fait rougir la CI.
Ce que le simulateur ne joue pas est écrit dans `test/lua/campaign_sim.lua` : les zones des joueurs ne subissent aucun dégât, rien ne passe entre deux soirées.

## Le tableau des tâches {#tasks}

F10 → Autres → VEAF → Campagne → **Tâches** : `tasks.count` (3) tâches à la fois, tirées de la situation et complétées toutes les `tasks.refresh_seconds` (300 s), chacune marquée sur la carte de notre camp.
Le même menu liste ensuite les [convois ennemis](#convoy-intel) connus, qui ne sont pas des tâches.

| Tâche | Accomplie quand | Récompense |
|---|---|---|
| Attaquer la zone ennemie la plus faible du front | elle n'est plus à l'ennemi | 300 |
| Prendre une zone neutre qui nous borde | elle est à nous | 300 |
| Ravitailler notre zone la plus abîmée | elle est au complet | 200 |
| Supériorité aérienne | `tasks.air_kills` (2) aéronefs abattus | 200 |
| Intercepter les bombardiers ennemis en route | le bombardier est abattu ; retirée s'il rentre | 400 |
| Escorter un [convoi d'assaut ami](#friendly-assaults) parti de lui-même | la zone visée est à nous ; retirée si le convoi n'arrive pas | 300 |
| Soutenir un [convoi attaqué](#events) | il arrive, ou plus rien n'est tiré pendant 300 s ; sa perte coûte 150 crédits | 200 |

Les tâches d'un convoi s'ajoutent aux autres sans prendre leur place, et ne sont pas reprises après un redémarrage.

Une tâche dont la cible est passée à l'ennemi est retirée, sans récompense.

## Le renseignement {#intel}

La garnison d'une zone ennemie est **inconnue** des joueurs (« force inconnue » sur la carte) jusqu'à ce qu'elle soit reconnue, pour `intel.seconds` (une heure) :

- par un **survol** : un avion de joueur dans le cercle de la zone, à moins de `intel.overflight_altitude` (1 500 m) du sol ;
- par une **nacelle de désignation** : un avion de joueur qui en porte une, à une distance du centre de la zone de deux fois sa hauteur au-dessus du sol au plus, 15 km au maximum, pendant 60 secondes ;
- par un **JTAC** de CTLD à moins de 10 km du centre de la zone ;
- par un **drone JTAC** ou du **renseignement** acheté à la boutique ;
- par une **équipe espion** : le groupe de troupes CTLD 2 « Spy » déposé à moins de `intel.spy_range` (5 km) d'une zone ennemie y marche tout seul, et la révèle en y entrant.

Une zone reconnue affiche sa force sur la carte, et F10 → Autres → VEAF → Campagne → **Renseignement** donne sa composition, défense antiaérienne en tête.
Un survol, une nacelle ou un JTAC mettent aussi chaque unité sur la carte du site, à sa [dernière position connue](persistent-campaign/site-map.md#ground-contacts) ; tant qu'ils voient la zone, l'heure repart.
Ni la nacelle ni le relief ne sont vérifiés : la nacelle est supposée présente sur les types qui peuvent en porter une (`veafLive.POD_AIRCRAFT`).
Après un redémarrage de la mission, une zone détectée le reste pour le temps qui lui restait, ses unités là où la mission les place.
`intel.hidden: false` montre toutes les garnisons à tout le monde.

### Les convois ennemis {#convoy-intel}

Un convoi ennemi en route est **renseigné** dès que son départ est annoncé : on connaît son trajet, pas ses véhicules.

Il devient **détecté** quand un joueur passe à moins de `intel.convoy_range` (3 000 m) d'un de ses véhicules, à moins de `intel.overflight_altitude` (1 500 m) du sol.
Une nacelle de désignation ou un JTAC le détectent aussi, comme une zone, la distance comptée jusqu'à un de ses véhicules.
Tous ses véhicules apparaissent alors sur la carte du site pendant `intel.convoy_seconds` (600 s) après le dernier passage, à leur [dernière position connue](persistent-campaign/site-map.md#ground-contacts).
Un nouveau passage relance ce délai et les remet à leur position réelle.
Le camp reçoit un seul message, quand le convoi devient détecté.
Le passage est jugé sur tout le trajet de l'avion, donc un passage rapide compte aussi.
Un joueur au sol près du convoi compte également, comme dans le cercle d'une zone.

Un radar du camp des joueurs détecte aussi un véhicule de convoi, tant qu'il le voit.

Le menu F10 → Autres → VEAF → Campagne → **Tâches** liste les convois ennemis renseignés, sous les tâches : type, départ, arrivée et distance restante, comme le rappel à l'arrivée d'un pilote.
Pour un convoi détecté, il ajoute ses véhicules par type, la position du premier (bullseye et MGRS) et, après un survol, les minutes restantes.
Ce ne sont pas des tâches : ils ne rapportent rien de plus.

Avec `intel.hidden: false`, un survol ne détecte pas les convois, et le menu n'en donne que la ligne de rappel, sauf si un radar voit un véhicule.
Un convoi en route ne survit pas au redémarrage de la mission, et sa détection non plus.

## Usines et dépôts {#zone-kinds}

Une zone se déclare d'une sorte, `kind:`, en plus de son emplacement :

| Sorte | Comment elle se joue |
|---|---|
| aucune, sur un aérodrome | un **aérodrome** : il se prend, ses slots suivent |
| aucune, sur un point | un **avant-poste** : une garnison |
| `factory` | une **usine** : quelques bâtiments et une petite garnison ; elle fait les [ressources](#resources) de son camp tant que ses bâtiments tiennent |
| `depot` | un **dépôt** : quelques bâtiments ; il accélère le [réseau d'approvisionnement](#network) et en garde une réserve tant que ses bâtiments tiennent |
| `civilian` | un **site civil**, camp de réfugiés ou hôpital : quelques bâtiments qui ne produisent rien et ne se relèvent jamais ; la cible de l'objectif `defend_site` |

```yaml
zones:
  - { name: Tkibuli, at: { lat: 42.350, lon: 42.998 }, size: outpost, side: red, kind: factory }
  - { name: Samtredia, at: { lat: 42.165, lon: 42.335 }, size: outpost, side: red, kind: depot }
```

Les bâtiments d'une usine se tirent une fois, au premier démarrage : `factory.buildings` (3) parmi `factory.types` (`Workshop A`, `Tech combine`, `Tech hangar A`), alignés à 60 m l'un de l'autre sur un terrain dégagé de la zone.
Ce sont des statics : ils restent dans le monde même quand la zone dort.
La carte compte ceux qui tiennent, « usine 2/3 ».
On les détruit à la bombe ou avec l'[équipe de démolition](#demolition) ; une usine se prend aussi comme n'importe quelle zone, et ce qui en tient travaille alors pour son nouveau camp.
Une livraison (caisse, troupes, hélicoptère) dans une usine dont la garnison est complète relève un bâtiment, **mais pas avant que celui-ci soit détruit depuis `factory.rebuild_seconds` (1800 s)** de temps de mission : le compte est propre à chaque bâtiment, sauvegardé avec la zone, et repart de zéro à la capture. Un hélicoptère qui se pose avant ce délai ravitaille la garnison et rien d'autre, et aucun n'est envoyé pour un bâtiment qui ne peut pas encore être relevé. Un bâtiment par livraison. Passé le délai, l'usine devient une cible d'hélicoptère **même si sa garnison est intacte** : l'IA en envoie un, le joueur peut en acheter un et la tâche « ravitailler » est proposée, tous trois par le même test. L'ordre des cibles : une zone neutre à prendre, puis la garnison la plus abîmée, puis une usine dont un bâtiment peut être relevé ; le bâtiment suivant attend son propre délai.

Un dépôt a lui aussi ses bâtiments, tirés de la même façon : `network.depot_buildings` (3) parmi `network.depot_types` (`Warehouse`, `Fuel tank`, `Tank`) ; la carte dit « dépôt 2/3 ».
Tant qu'un de ses bâtiments tient, c'est un dépôt : il garde sa réserve, raccourcit les sauts et peut se ravitailler lui-même.
**Ses bâtiments tous détruits**, sa réserve brûle avec eux et il n'est plus qu'un nœud ordinaire du réseau : ravitaillé comme une autre zone, depuis une usine ou un autre dépôt.
Il ne redevient dépôt qu'au bout de `network.depot_rebuild_seconds` (2 700 s), tous ses bâtiments relevés d'un coup pour le camp qui tient la zone : de quoi détruire sa garnison et le prendre.
Aucune livraison ne relève un bâtiment de dépôt.
Pour prendre un dépôt : détruire ses bâtiments d'abord, sinon il répare sa garnison lui-même ; puis sa garnison, avant la reconstruction.

Un site civil a ses bâtiments, tirés de la même façon : `civilian.buildings` (4) parmi `civilian.types` (`FARP Tent`, `Small house 1A`, `Container white`, `Small house 2C`) ; la carte dit « site civil 3/4 ».
Il ne produit rien, et un bâtiment détruit ne se relève jamais.

## Les ressources de l'IA {#resources}

Chaque camp a **un stock de points de ressources** (`resources.start`, 1 000), sauvegardé avec la campagne, et **tout ce que l'IA met en jeu au sol se paie dessus** au prix de ses unités : la garnison d'une zone prise, un renforcement par le [réseau](#network), un convoi d'assaut.
Ce qui vole (un hélicoptère de ravitaillement, une CAP, une frappe, le Hunter, un [raid de bombardiers](#bombers)) se paie sur un second stock, le [stock air](#air-stock), que font les bases aériennes.
Un stock vide n'envoie plus rien : une sortie ne part que si le stock reste au-dessus de `resources.reserve` (100) une fois payée, pour que l'IA garde de quoi relever ses zones.
Une zone prise que son camp ne peut pas payer reçoit une garnison symbolique, et une zone prise par des hélicoptères seuls aussi.
Un [spawn payé](#paid-spawns) peut faire passer le stock sous zéro : l'IA ne paie alors plus rien, sortie ni renfort, jusqu'à ce que la production le remonte.

**La production** s'ajoute à chaque battement : une production de fond, `resources.background_per_hour` (60 points par heure), même sans usine, de quoi tenir tout juste une base ; et chaque usine, `factory.per_hour` (180) multiplié par la part de ses bâtiments debout.
Ces trois valeurs ont été relevées après le premier soir joué : avec 500, 30 et 120, le rouge n'avait plus rien au bout d'1 h 20, ni CAP, ni frappe, ni raid.

**Le prix d'une unité** se lit dans la base des unités de DCS, d'après ce qu'elle est :

| Unité | Points |
|---|---|
| fantassin | 1 |
| véhicule non armé | 2 |
| blindé de transport, véhicule de combat d'infanterie | 4 |
| char | 6 |
| artillerie | 5 |
| AAA, défense courte portée | 8 |
| SAM courte portée | 25 |
| élément de SAM moyenne ou longue portée (attribut `MR SAM` ou `LR SAM`) | 40 |
| lanceur de SAM (attribut `SAM LL`) | 15 |
| poste de commande de SAM (attribut `SAM CC`) | 10 |
| hélicoptère | 15 |
| avion | 30 |
| bombardier | 100 |
| tout le reste | 5 |

Jusqu'au 20/11/2026, un lanceur et un poste de commande de SAM étaient comptés comme des canons (8 points) : une batterie Patriot coûtait moins qu'une batterie Hawk.
Un lanceur ne porte pas la portée de son système : un lanceur Patriot et un lanceur Hawk ont le même attribut, `SAM LL`.
Les éléments que les attributs ne distinguent pas ont donc un prix par type (`veafCampaign.TYPE_PRICES`), qui met les renforts de la boutique près des prix de Foothold :

| Type | Points | Pourquoi |
|---|---|---|
| `M1097 Avenger` | 165 | la section Avenger, un Avenger et un camion : 1 000 crédits |
| `Gepard` | 41 | la section Gepard, trois Gepard et un camion : 750 crédits |
| `Hawk sr`, `Hawk cwar`, `Hawk tr` | 14 | le groupe `hawk`, six radars, neuf lanceurs, un poste, un Avenger, des Vulcan et des camions : 2 000 crédits, Avenger compris |
| `Hawk ln` | 5 | idem |
| `NASAMS_LN_B`, `NASAMS_LN_C` | 28 | le groupe `nasams`, un radar (40), un poste, quatre lanceurs, un Avenger et des camions : 2 000 crédits |
| `CHAP_IRISTSLM_LN` | 72 | le groupe `iristslm`, un radar (40), un poste (10), quatre lanceurs de 8 missiles et des camions, sans défense rapprochée : 2 000 crédits comme le Hawk et le NASAMS (au seul `SAM LL`, 680 crédits, moins qu'une section Avenger) |
| `Patriot str` | 93 | le groupe `patriot`, un radar, quatre postes, huit lanceurs, des Vulcan et des camions : 5 000 crédits |
| `Patriot ln` | 85 | idem |
| lanceurs S-300 (`S-300PS 5P85C ln`, `5P85D ln`) | 85 | le système longue portée rouge, comme le Patriot |
| radars S-300 (`40B6M tr`, `5H63C 30H6_tr`, `64H6E sr`, `40B6MD sr`, `40B6MD sr_19J6`) | 93 | idem |

Le SA-11 n'en a pas besoin : son lanceur et son radar portent `MR SAM` (40 points), son poste `SAM CC` (10).
Les Strela, Tor, Osa, Tunguska et Shilka du rouge gardent leur prix (25 et 8).
Ce prix vaut partout : la boutique, les spawns payants des joueurs (un `-sam` Patriot ou NASAMS coûte autant que le renfort), les garnisons et les renforts de l'IA.

`resources.prices` change le prix d'un type : `{ "T-72B": 7 }`, et l'emporte sur ces deux tables.
La défense sol-air a été renchérie le 19/11/2026 (de 4, 8 et 15) : un Tor perdu valait à peu près un BMP, et une sortie SEAD 25 Tor. Une garnison d'aérodrome tirée au hasard coûte désormais 190 points en moyenne (370 au plus), une d'avant-poste 130 (210 au plus), contre 100 et 75 avant ; une garnison que le camp ne peut pas payer est remplacée par une garnison symbolique.
Ce sont des valeurs de départ, qui se régleront sur un serveur : une usine paie à peu près une contre-attaque et une CAP par heure.

Les crédits restent ceux des joueurs : ce qu'ils achètent ne sort pas des ressources, et ce qui survit d'un achat s'y ajoute au chargement suivant.
`resources.enabled: false` rend l'IA gratuite et illimitée, comme avant.

### Le stock air {#air-stock}

Depuis le 14/12/2026, chaque camp a **deux stocks** :

| Stock | Ce qui le produit | Ce qu'il paie |
|---|---|---|
| **sol** (`resources`) | la production de fond, les usines, acheminées par les dépôts | les garnisons, les renforts du réseau, les convois, les spawns payés au sol |
| **air** | les bases aériennes que le camp tient | tout ce que l'IA fait voler : CAP, frappes, SEAD, balayages, Hunter, raids de bombardiers, hélicoptères de l'IA |

Un stock ne paie jamais pour l'autre, et la réserve (`resources.reserve`) vaut pour chacun.
Prendre ou détruire les bases ennemies vide donc son ciel ; ses usines et ses dépôts ne nourrissent plus que ses troupes au sol.

- **La production** : chaque zone d'aérodrome que tient un camp fait `air.per_base_per_hour` (120) points par heure, multipliés par la part de ses bâtiments debout quand elle en a.
  Une base prise produit pour le preneur dès la prise ; la ligne d'état suivante le montre.
- **Le départ** : `air.start`, ou s'il manque, la réserve plus le plus cher de deux CAP du camp et de sa SEAD.
  Sur Oronte, le rouge part avec 100 + 200 = 300 points : sa SEAD (200) coûte plus que deux CAP (120).
- **Le plafond** : `air.stock_max`, ou s'il manque, la réserve plus le plus cher de trois CAP (ou de toutes les CAP que le camp entretient, quand il en veut plus) et d'un raid complet (bombardier, BARCAP et SEAD), quand les bombardiers volent.
  Ce qui dépasse le plafond est perdu, et compté : un camp n'amasse pas de points pendant que personne ne joue, pour lâcher dix vols à l'arrivée des joueurs.
  Le bilan de la session l'écrit sur une ligne `lost`.
- **Une ancienne sauvegarde**, d'avant les deux stocks, n'a qu'un nombre par camp : au chargement, `resources.air_share` (40 %) en part au stock air, le reste au stock sol, et `dcs.log` le dit.

Chaque réglage `air` ci-dessus accepte un nombre pour les deux camps, ou un nombre par camp : `{ blue: 400, red: 250 }`.

La ligne d'état de `dcs.log` donne les deux stocks : `red: 10 zones, ground 861 (+240/h), air 300 (+720/h), …`.

### Un camp à court d'avions se concentre {#concentration}

Un camp dont le stock air ne tient plus ses CAP **concentre sa défense** sur une base prioritaire :

- **Quand** : le prix des CAP qu'il veut tenir (une au moins) dépasse son stock air, moins la réserve, plus ce que ses bases font en `air.concentrate_horizon_minutes` (15) minutes.
  Il en sort quand son stock air seul paie ces CAP au-dessus de la réserve.
- **Quelle base** : sa base aérienne qui produit le plus ; à égalité, la plus proche d'une zone ennemie.
  Il la garde tant qu'il la tient.
- **Ce qui change** :
  1. sa CAP ne patrouille qu'au-dessus de cette base ;
  2. il n'envoie plus de frappe, de balayage ni de raid (un raid acheté part quand même) ;
  3. son réseau ravitaille cette base en premier ;
  4. seule cette base tire sa défense rapprochée ; ses autres zones s'en passent.
- **Comment le lire** : `dcs.log` écrit `[CAMPAIGN DECISION] red concentrates its defence on [Hama]: …` puis `red no longer concentrates its defence …` ; la ligne d'état ajoute `, concentrated on [Hama]` ; le bloc de la carte web donne `priority_base`, que la carte du game master marque.

Les valeurs (120, 15, et le départ et le plafond calculés) viennent d'une simulation sur la sauvegarde d'Oronte du 13/12/2026 (`poetry run campaign-sim air`) : voir le ticket 07 du lot `FEAT-CAMPAIGN-AIR-ECONOMY`.

## Le réseau d'approvisionnement {#network}

> Une explication pas à pas, avec des schémas : [Ravitaillement et reconstruction](persistent-campaign/supply.md).

Les usines d'un camp alimentent ses zones de proche en proche, le long des liaisons, et seulement à travers les zones du camp : une zone ennemie ou neutre coupe le chemin, et le reste du réseau est servi par un détour, plus tard.

- **Un saut** d'une zone à la suivante prend `network.hop_seconds` (600 s) ; **un saut qui touche un dépôt** la moitié : usine → base → base fait deux sauts pleins, usine → dépôt → base un seul.
- **Un dépôt** garde une réserve de `network.depot_store` (4) livraisons, pleine tant qu'une usine l'atteint : coupé de ses usines, il alimente encore les zones autour de lui le temps de la vider. Ses [bâtiments](#zone-kinds) détruits, il ne garde plus rien et ne raccourcit plus aucun saut.
- **Une zone abîmée**, d'un camp comme de l'autre, commande une livraison, payée sur les ressources à la commande au prix des unités qu'elle porte ; `network.max_deliveries` (3) livraisons d'un camp en route à la fois.
  **La livraison est un convoi** : il part de l'usine ou du dépôt qui alimente la zone, roule jusqu'à elle (même départ, même route et même surveillance qu'un convoi d'assaut, sans compter dans le plafond des assauts), et les unités ne reviennent qu'à son arrivée, une fois la zone hors du feu et du siège. Un convoi qui ne passe pas dans le temps imparti est retiré et ses points retournent au stock.
  **Les joueurs peuvent l'arrêter** : un convoi détruit ne ramène rien et ses points sont perdus (le journal le dit), et la zone n'est pas recommandée tout de suite : elle attend `network.hop_seconds` avant une nouvelle commande ; un convoi touché apporte la part de ses véhicules encore là. Le convoi rouge est annoncé au camp bleu comme une colonne ennemie, avec sa ligne sur la carte.
  Un convoi porte au plus `network.convoy_units` (6) véhicules, **les moins chers d'abord** des morts du premier groupe touché ; un groupe de défense antiaérienne part **entier**, en un seul convoi, pour qu'un lanceur ne soit jamais séparé de son radar. Les fantassins montent dans des camions, un pour quatre. Un besoin plus grand fait plusieurs convois l'un après l'autre, par vagues. Fixer `convoy_units` à 0 garde, pour les zones desservies par la route, l'ancienne livraison : un minuteur de `network.hop_seconds` par saut, puis les unités qui reviennent sur place.
  Ce que le convoi paie, il le ramène **à hauteur de ce qu'il a payé** : une unité tuée depuis la commande reste morte.
  Avant qu'une unité revienne, sa **carcasse est effacée** (`world.removeJunk`, une sphère de 15 m centrée sur l'endroit réel de sa mort, jamais sur toute la zone : les bâtiments détruits d'une usine et les épaves des joueurs restent) et l'unité reprend **sa place enregistrée** ; le journal dit combien de carcasses ont été effacées. Si rien n'a été effacé, les unités ramenées apparaissent à côté de leur carcasse, à 12 m au moins, comme avant ; les vivantes ne bougent pas.
  **Une zone sous le feu** — une unité **ou un bâtiment** perdu il y a moins de `network.under_fire_seconds` — n'est pas renforcée : le convoi attend à sa porte.
  **Une zone assiégée** — un véhicule vivant d'un convoi d'assaut ennemi à moins de `network.threat_radius` (5 000 m) de son centre — non plus : le convoi attend que l'assaut soit parti ou détruit. Un convoi de ravitaillement ennemi ne compte pas : il n'est pas armé.
  **Une zone où un ennemi se tient au sol** — un véhicule ou des troupes, pas un avion de passage ni un hélicoptère posé — n'est pas renforcée non plus. Cette règle unique (`canBeSupplied`) vaut pour les quatre circuits : le réseau, l'hélicoptère, les caisses et les troupes. Un hélicoptère posé dans une zone refusée attend au sol et réessaie à chaque battement jusqu'à son délai ; une caisse ou des troupes restent en place, non consommées. L'hélicoptère de capture de l'IA ne vise plus une zone neutre où un ennemi se tient.
  **Rien ne réapparaît par un minuteur dans une zone.** Une zone qui s'alimente elle-même (une usine ou un dépôt), ou réparée malgré tout faute de source (`network.isolated_seconds`), reçoit, une fois calme et le délai écoulé, un **convoi statique de camions à côté de ses bâtiments** et le camp des joueurs lit « Ravitaillement de X dans 2 min : convoi repéré » (sans la composition de la garnison, et **sans marqueur F10** : il faut le chercher). Au bout de `network.staging_seconds` (120 s) le convoi est retiré, sans que cela compte comme une perte, et la zone est renforcée à hauteur des camions qui restent ; tous détruits, la livraison est perdue et la zone attend `network.hop_seconds` avant une nouvelle commande. **Les joueurs peuvent le détruire.** Une zone attaquée entre-temps attend un nouveau calme, le convoi restant en place, toujours une cible. Aucun convoi n'est sauvegardé : un redémarrage rembourse la livraison. *Non vérifié en jeu* : que les camions aient le moteur en marche, donc visibles en infrarouge dans une nacelle de désignation (voir les limitations connues).
  **Le délai commence quand la zone est calme** : il ne court plus en parallèle de `network.under_fire_seconds` (300 s), il s'y ajoute. **Une usine abîmée démarre plus tard** : `network.damaged_factory_seconds` (300 s) par bâtiment détruit s'ajoute au départ de toutes ses livraisons, pour elle-même comme pour ses voisines. Une zone qui s'alimente elle-même ajoute `network.staging_seconds` (120 s). Après la dernière perte d'une usine qui s'alimente elle-même : 7 min (3 bâtiments sur 3), 12 min (2 sur 3), 17 min (1 sur 3). La pente de 5 min est une première valeur, à régler sur le serveur.
  Une zone perdue entre-temps ne reçoit rien et le convoi fait demi-tour ; une livraison qui n'a plus rien à réparer, ou ce qu'elle n'a pas dépensé, retourne au stock.
  Les joueurs qui font de la logistique vont plus vite : une caisse, des troupes ou un hélicoptère renforcent sur-le-champ, sans attendre le réseau ; les unités ramenées se paient sur le stock, au prix de leur spawn (voir **Ravitaillement** dans [Un front qui bouge tout seul](#front)).
- **Une zone coupée** de toute usine et de tout dépôt n'est **plus réparée** par le réseau : aucun convoi ne part pour elle. Les ravitaillements des joueurs (caisses, troupes, hélicoptère) fonctionnent toujours, et l'hélicoptère de ravitaillement de l'IA aussi : il se paie sur le [stock air](#air-stock) du camp, sans usine, tant que ce stock couvre son prix et la réserve. Détruire l'usine ne laisse donc pas la zone abîmée : il faut aussi abattre l'hélicoptère, ou vider le stock air, en prenant ou en détruisant les bases aériennes du camp. Fixer `network.isolated_seconds` (absent par défaut) rend la réparation, au bout de ce délai et sur la production de fond.
- **L'usine qui alimente un groupe de zones se lit** : le menu du réseau dit « usine, alimente X, Y » sur sa ligne et « N min depuis l'usine de Z » sur celle de chaque zone ; la carte F10 ajoute « alimente X, Y » à l'étiquette de l'usine.

F10 → Autres → VEAF → Campagne → **Réseau d'approvisionnement** donne aux joueurs leur stock, leur production, et pour chacune de leurs zones son délai ou « coupée du réseau ».

## Les spawns payants {#paid-spawns}

Dans une campagne persistante, toute commande de spawn VEAF qu'une personne pose en marqueur — `_spawn`, `-armor`, `-cap`, un convoi, une caisse, game masters compris — se paie :

- **en crédits** quand elle fait apparaître des unités pour le camp des joueurs ;
- **sur les ressources** de l'autre camp sinon ;
- au prix **des unités qu'elle a fait apparaître**, une par une, au [barème des ressources](#resources) : une section blindée tirée au hasard coûte ce qu'elle a tiré, deux chars et un VCI font 6 + 6 + 4 = 16 points ;
- le camp des joueurs paie `economy.credits_per_point` (6) crédits par point : ces 16 points font 96 crédits ; un `-sam` coûte plus cher depuis le 19/11/2026, un SAM courte portée valant 25 points (150 crédits) au lieu de 8 ;
- le prix n'est connu qu'une fois les unités tirées : le spawn passe donc toujours **en entier** — multiplicateur compris — et se paie au prix exact, quitte à faire passer le camp **dans le rouge** ;
- un camp à zéro ou dans le rouge ne fait plus apparaître rien : la commande est refusée avant le spawn, avec son solde, jusqu'à ce que le solde repasse au-dessus de zéro ; un gain rembourse d'abord la dette.

Fumigènes, fusées, dessins, destruction, téléportation et mission master restent gratuits : ils ne mettent aucune unité en jeu.
Un alias en lot (`-arty1`) se paie comme ses alias : sa batterie est facturée, même si le mot de passe n'est vérifié qu'une fois.
Ce qu'un script fait apparaître (une combat zone, une commande que l'interpréteur lit dans un nom posé dans l'éditeur, les sorties de la campagne elle-même) n'est pas l'action d'une personne et ne se paie pas ici.

### Les commandes réservées {#reserved-commands}

Certaines commandes seraient de la triche dans une campagne persistante : elle les réserve au niveau **admin** (celui du fichier des pilotes VEAF), quel que soit leur niveau ailleurs.

| Réservées aux admins | Ce qu'elles font |
|---|---|
| `-shell`, `-cesar`, `-flak`, `_spawn bomb` | des explosions où l'on veut |
| `-destroy`, `_destroy` | détruire les unités autour du marqueur |
| `-tanker`, `-tankerhere`, `_teleport`, `_move … teleport` | téléporter un groupe ou le ravitailleur |
| `-zonestart`, `-zonestop`, `-airstart`, `-airstop` | activer ou arrêter une combat zone ou une vague aérienne |
| `-send`, `-play`, `_radio` | diffuser un message ou un son à tout le serveur |
| `-light`, `_spawn flare` | de l'éclairage gratuit, que la boutique vend |

**`-cas` est désactivée** : une zone CAS d'entraînement n'a pas de sens dans une campagne.
Le reste garde le niveau de son module : fumigènes, signaux, points nommés, balises, dessins, altitude du ravitailleur, commandes de l'artillerie posée.
La même règle vaut pour une commande qu'un pilote passe à distance.
Une mission dont la sécurité est coupée (une copie de test) laisse tout passer, sauf `-cas`.

## L'équipe de démolition {#demolition}

Le groupe de troupes CTLD 2 **« Sappers »** (`demolition.troops`), déposé par le camp des joueurs, marche vers l'usine ennemie dont les bâtiments sont à moins de `demolition.range` (5 km) de son point de dépose.
Arrivé à 200 m des bâtiments, il pose ses charges sur tous ceux qui tiennent, le dit, et repart vers son point de dépose.
Les charges sautent `demolition.fuse` (120 s) plus tard, même si l'équipe a été tuée entre-temps.
Chaque bâtiment détruit rapporte `economy.demolition` (100) crédits, autant qu'un pilote pour un bâtiment, et l'usine produit d'autant moins.
Sans usine ennemie à portée, l'équipe le dit et reste sur place.

## Les stocks d'armement {#warehouses}

Les stocks d'armement de chaque aérodrome de la campagne, lus à chaque sauvegarde, sont remis à l'identique au redémarrage ; un stock illimité est laissé tel quel.
La campagne ne rend aucun entrepôt limité ni illimité : c'est le choix de l'éditeur de mission.

Les joueurs déplacent du stock d'un terrain à l'autre, en hélicoptère ou en avion de transport :

1. posé sur un aérodrome de la coalition, F10 → Autres → VEAF → Campagne → Entrepôt → **Charger de l'armement** prend `warehouse.load` (10) de chaque arme de l'entrepôt (moins s'il en a moins) ;
2. posé sur un **autre** aérodrome de la coalition, **Décharger l'armement** dépose exactement ce qui est à bord, et rapporte `economy.warehouse_delivery` (50) crédits, une fois par terrain pour chaque vol ;
3. **Armement à bord** dit ce qu'on transporte.

Le chargement est perdu quand l'appareil est détruit.
Si le serveur redémarre pendant le transport, ou après que le pilote a quitté son appareil sans décharger, les armes à bord reviennent dans l'entrepôt où elles ont été chargées, ou dans un autre aérodrome de la coalition si l'ennemi a pris celui-là.
`warehouse.enabled: false` retire le menu et la remise des stocks.

## Les bombardiers stratégiques {#bombers}

Toutes les `bombers.seconds` (3 600 s), l'ennemi envoie un **raid combiné** sur la zone des joueurs qui a le plus à frapper : une usine ou un dépôt qui a encore un bâtiment debout d'abord (celui qui en a le plus), sinon la zone qui a le plus d'unités, parmi celles qu'un de ses aérodromes peut atteindre.
Un site civil (`kind: civilian`) n'est jamais la cible de ce raid ; une [attaque dirigée](#directed) peut le viser exprès.
Un raid qui ne peut pas partir à son heure, faute de stock air au-dessus de la réserve, est réexaminé `bombers.retry_seconds` (300 s) plus tard, et non une heure plus tard : le stock touche son plafond entre deux CAP, rarement pile à l'heure du raid.
Le prix et la réserve ne changent pas, et un seul raid est en vol à la fois.
Tout **décolle de la piste** de l'aérodrome ennemi le plus proche de la cible qui en est au moins à `bombers.min_distance` (80 km), pour laisser aux joueurs le temps d'intercepter, comme tous les avions de la campagne.
Le bombardier apparaît le premier, les autres vols 30 s l'un après l'autre (escorte, SEAD, BARCAP) ; DCS fait attendre chacun que la piste soit libre : le 08/12/2026, un B-1B a décollé 106 s après son apparition, et chaque vol suivant environ 65 s après le précédent.
Depuis un parking, ils roulaient plusieurs minutes avant de décoller.

1. une **BARCAP** tient l'axe, hors de portée de toutes les défenses antiaériennes ennemies (voir la [BARCAP](#shop)) ;
2. un vol **SEAD**, contre la zone dont la défense antiaérienne couvre la cible (s'il y en a une), et le **bombardier** se retrouvent sur un point d'attente, sur l'axe de la cible, au premier point hors de portée des défenses plus 15 km (au-dessus de leur aérodrome s'il n'y en a pas) ;
3. quand les deux y tournent, montés à leur altitude (à 1 000 m près) et à moins de 15 km du point (le rayon d'un cercle d'attente), la SEAD repart vers la cible, et le bombardier `bombers.package_delay` (30 s) derrière elle, sur le même axe ; si la SEAD a été abattue en route, le bombardier repart seul. Aucun ne tourne plus de 20 minutes au point d'attente.

La SEAD tire **tous** ses missiles antiradar d'une salve sur les radars de recherche et de poursuite de cette zone, partagés entre eux, dès qu'elle est à portée, puis rentre à sa base sans passer sur la défense.
Le 08/12/2026, deux F/A-18C ont tiré leurs huit AGM-88 en 12 s, à 65 km d'un Kub, puis ont fait demi-tour.

Le bombardier vole à la vitesse de la SEAD, pour rester derrière elle ; il ne réagit pas à la menace et ne largue pas ses bombes en secours : il va jusqu'à la cible.
Il vise le **noyau le plus dense de la garnison** (les véhicules à 300 m les uns des autres), pas le milieu de la zone : celui d'un aérodrome est sa piste, où aucune unité de la garnison ne se tient. Une usine ou un dépôt reste visé sur ses bâtiments.

- **Bombes guidées** (le B-1B et ses 84 GBU-38, par défaut) : une fois monté à son altitude (à 1 000 m près), et la zone visée entière dans le monde, il reçoit chaque véhicule vivant de ce noyau, une bombe pour chacun, et chaque bâtiment debout, quatre bombes pour chacun (le 08/12/2026, douze GBU-38 ont abattu deux bâtiments d'usine sur trois ; le plus solide, un atelier, est resté debout). Il ne tire que sur ces cibles, largue à 25 km environ, et ne passe jamais au-dessus : il fait demi-tour, revient pour une seconde passe s'il lui reste des cibles, puis rentre. Le 08/12/2026, huit GBU-38 sont tombées à moins de 20 m de leurs huit véhicules ; le B-1B n'est jamais passé à moins de 10 km de la cible.
- **Bombes lisses** (le Tu-22M3 et ses FAB-500, par défaut) : il largue tout son emport d'une passe, en tapis de 100 m, survole la cible, puis repart sur 20 km par l'axe d'où il est venu, celui que sa SEAD a dégagé, avant de rentrer à sa base.

En mode debug, le journal dit où chaque bombe tombe (distance au point visé et à l'unité la plus proche) et, à la fin du raid, combien d'unités de la garnison restaient avant et après.
Sans défense à éteindre, pas de SEAD ni d'attente : le bombardier monte vers un point situé à 50 km sur l'axe de la cible (à mi-chemin au plus), et part de là vers la cible.
Le 08/12/2026, avec sa cible donnée dès le décollage, un B-1B a fait tout son raid à 930 m sans jamais monter.

Pas d'escorte par défaut : la BARCAP tient l'approche, et la fin du trajet est la fenêtre d'interception des joueurs ; `bombers.escort: true` lui en rend une.
Le paquet se paie tout entier, sur le [stock air](#air-stock), ou ne part pas.
Les joueurs en sont prévenus aussitôt, et le [tableau des tâches](#tasks) affiche une tâche d'interception.
Un seul raid d'un camp en l'air à la fois.

Les joueurs achètent le même paquet à la [boutique](#shop) : **Raid de bombardiers escorté**, sur une zone ennemie, ou le bombardier seul, moins cher : **Raid de bombardiers sans escorte**, sans BARCAP, sans SEAD, sans escorte.

Sur Syria, un B-1B ne part que d'un terrain où DCS sait le faire rouler : Akrotiri ou Gaziantep, les deux où il a décollé (`veafCampaignOps.BOMBER_RUNWAY_FIELDS`), le plus proche de la cible, à 396 km au plus, ou plus loin s'il est de toute façon le terrain le plus proche.
Sans terrain de la liste à portée, il démarre en vol, à son altitude, au-dessus du terrain le plus proche, et son escorte démarre en vol à côté de lui.
Le 10/12/2026, deux B-1B posés sur la piste de Hatay n'ont jamais bougé : DCS ne leur trouvait pas de taxiway assez large pour leur envergure (`No path found … width=41.670 m` dans `dcs.log`).
Un autre type de bombardier, ou un B-1B sur une autre carte, part du terrain le plus proche, sur sa piste.

Les bombardiers se déclarent comme les autres avions, rôle `bomber` :

```yaml
dynamic:
  air:
    red:
      bomber: { type: Tu-22M3, loadout: "FAB-500*33", count: 1 }
    blue:
      bomber: { type: B-1B, loadout: "GBU-38*84", count: 1 }
```

## AWACS et ravitailleurs {#support}

Les AWACS et ravitailleurs nommés dans `support.assets` (des assets de la mission, avec une orbite dans l'éditeur) sont tenus hors des défenses ennemies par le [module `veafSupport`](scripts/veafSupport.md), que `campaign next` active dans `mission.yaml` avec ces réglages ; la campagne lui donne la portée de ses zones, endormies ou éveillées, et son front :

- sur la ligne entre leur orbite de l'éditeur et la zone ennemie la plus proche, au premier point hors de portée de **toutes** les défenses antiaériennes ennemies plus `support.margin` (30 km), jamais en avant de la zone de leur camp la plus proche de cet ennemi ;
- un AWACS, en plus, à au moins `support.awacs_standoff` (100 km) de **chaque** zone ennemie, même gardée par des MANPADS seuls : le 22/11/2026, une zone à 4 km de portée le laissait à 35 km d'elle ; les ravitailleurs restent aussi près du front que la portée le permet ;
- repliés aussitôt, avec `support.retreat_margin` (50 km), quand une portée atteint leur orbite ; rapprochés seulement après 30 minutes de calme et d'un pas de 30 km au moins (`support.advance_seconds`, `support.min_advance`), si bien qu'un SAM qui se réveille et se rendort ne les fait pas faire d'allers-retours ; leur branche (`support.leg`, 30 nautiques) posée en travers de l'axe ;
- leurs marques F10 (branche et étiquette, pour leur camp) redessinées à chaque déplacement ;
- chaque déplacement annoncé à leur camp : la nouvelle orbite en relèvement et distance du bullseye, fréquence inchangée.

Une campagne persistante tient **deux ravitailleurs**, une perche (un KC-135) et un panier (un KC-135MPRS ou un KC-130 côté bleu), chacun placé hors de portée comme l'AWACS, et tous deux vendus à la boutique.

```yaml
dynamic:
  support:
    assets: [ "AWACS Magic", "Tanker Texaco", "Tanker Arco" ]
  economy:
    tanker: [ "Tanker Texaco", "Tanker Arco" ]
```

La portée est celle qu'utilise [la BARCAP](#shop) : mesurée sur les missiles quand une zone est éveillée, supposée pour une zone jamais vue éveillée.

## Les SAM sous Skynet {#skynet}

Les SAM des deux camps sont commandés par [Skynet](scripts/veafSkynetIadsHelper.md), le réseau de défense antiaérienne de VEAF : `campaign next` active le module `SKYNET` dans `mission.yaml`, et la campagne déclare chaque groupe SAM qu'elle fait apparaître au réseau de son camp.

Ce qu'un pilote voit :

- un site qui voit arriver un missile antiradar coupe souvent son radar, puis le rallume une fois le missile passé ;
- un site éteint garde un petit rayon de défense à lui (la « dernière ligne de défense » de Skynet) : il s'allume quand un avion entre dans ce rayon ;
- sans radar d'alerte avancée (EWR), aucun dans la campagne, un site garde son propre radar allumé, comme avant.

Ce qui est sous Skynet :

- le SAM d'une garnison fait de plusieurs véhicules (un lanceur qui tire sur le radar d'un autre véhicule, ses radars, son poste de commande) : il est tiré dans un groupe à lui, `<zone> SAM` (par exemple `Hatay SAM`, le Hawk d'une zone bleue de niveau 5) ;
- les batteries longue et moyenne portée (`<zone> long-range SAM`, `<zone> medium-range SAM`) ;
- les [renforts de zone](#upgrades) qui portent un lanceur de missiles : Hawk, NASAMS, IRIS-T SLM, Patriot, Rapier.

Les armes courte portée (Gepard, Avenger, Stinger, Shilka, Tunguska…) restent dans le groupe principal de la garnison, à l'IA de DCS : Skynet commande un groupe entier, et éteindrait tout le groupe avec son SAM.
Une sauvegarde d'avant ce changement est coupée de la même façon au chargement, sans nouveau tirage : chaque unité garde son type, sa position, son cap et son état, et la coupure est écrite à la sauvegarde suivante.
Le groupe SAM se réveille entier, en dernier, comme les batteries.

`dcs.log` dit chaque déclaration, qu'il y ait `debug` ou non : `[CAMPAIGN SKYNET] [Hatay SAM] declared to blue iads`.
Un groupe qui réapparaît sous son nom (zone réveillée, SAM ramené par une livraison) remplace son ancien site dans le réseau (`its old site replaced`).
`skynet.enabled: false` laisse les SAM à l'IA de DCS, comme avant.

```yaml
dynamic:
  skynet:
    enabled: false
```

## La logistique CTLD des bases et des objectifs {#ctld-logistics}

La campagne dit à la logistique CTLD qui tient chacune de ses zones, au chargement comme à chaque prise.
Une base donnée à un camp ouvre sa zone logistique `AB_` tout de suite pour lui, sans attendre de troupes au sol, et la garde tant que la campagne la lui donne.
Un objectif sans piste (une ville, un dépôt, un FARP) tenu par un camp reçoit une zone logistique `OBJ_<nom de la zone>` à son centre, de rayon `airbase_logistics_radius`, avec son cercle vert sur la carte F10.
Au chargement, elle est ouverte tout de suite ; après une prise, elle s'ouvre après deux minutes continues de troupes au sol du nouveau propriétaire, sans ennemi, dans le rayon de l'objectif.
Elle se ferme quand le camp perd l'objectif.
Le détail est dans le [guide du mission maker](GUIDE.md#ctld-airbase-logistics).

## Le territoire {#territory}

Chaque zone tient la part de la carte plus proche d'elle que de toute autre zone (sa cellule de Voronoï), teintée sur la carte F10 de la couleur de son camp, gris pour une zone neutre ; une ligne sombre court entre deux cellules de camps différents : c'est le front, souligné de chaque côté par de petites hachures obliques de la couleur du camp, bien visibles là où la teinte est pâle.
La carte ne se redessine que quand une zone change de camp.
`territory.margin` (70 km) prolonge les cellules au-delà des zones du bord ; `territory.hatch_spacing` (3 000 m) et `territory.hatch_length` (2 500 m) règlent l'écart et la longueur des hachures ; `territory.enabled: false` retire la teinte.

## Le journal de mise au point {#debug-log}

Pendant la mise au point, `dynamic.debug` (activé par défaut) écrit dans `dcs.log` ce que fait la campagne, en lignes faciles à chercher :

| Repère | Ce qu'il dit |
|---|---|
| `[CAMPAIGN DECISION]` | chaque décision de l'IA et sa raison : sortie envoyée, ou non (pas de cible, pas de terrain, plus de place, pas de quoi payer — avec le prix et le stock) ; composition d'un raid ; un refus réexaminé à chaque battement n'est dit qu'une fois, tant que sa raison ne change pas |
| `[CAMPAIGN FLIGHT]` | le sort de chaque avion de la campagne, et de chaque bombe ou missile tiré par n'importe qui (joueurs compris) : où il finit, la cible de la campagne la plus proche (bâtiment, unité de garnison ou de convoi) et la distance, ou la zone la plus proche au-delà de 300 m ; et pour un avion de la campagne : largage (avec sa distance au point visé, la zone la plus proche et ce qu'il lui reste), victoire ou perte et par qui, atterrissage (sur un aérodrome, ou en campagne près d'une zone), départ d'un raid de son point d'attente ; une épave qui écrase le décor n'est pas une victoire |
| `[CAMPAIGN AIRDEF]` | toutes les `debug_status_seconds` (300 s) : pour chaque zone, ses unités de défense antiaérienne et les missiles qui leur restent, lanceurs vides compris |
| `[CAMPAIGN SUPPLY]` | livraisons du réseau commandées, arrivées, perdues |
| `[CAMPAIGN ZONE]` | zones prises et neutralisées |
| `[CAMPAIGN SHOP]` | chaque achat de la [boutique](#shop) : l'article, la zone, le prix et le solde ; pour un [renfort de zone](#upgrades), le groupe posé et ses unités |
| `[CAMPAIGN STATUS]` | toutes les `debug_status_seconds` (300 s) : par camp, zones, stock et production, livraisons en route, vols en l'air, raid en cours, et les crédits des joueurs |

En mode debug, une seconde ligne `[CAMPAIGN FLIGHT]` suit chaque impact de bombe ou de missile : `… fired by X, life after the blast: Tech hangar A in [Al-Safira] 47 m 30% of 500 (table), T-72B in [Poti] 80 m dead`. Elle liste tous les bâtiments, unités de garnison et unités de convoi à 300 m ou moins du point d'impact, du plus proche au plus loin, avec leur vie restante en pourcentage de leur vie initiale, lue **une seule fois, 2 s après la fin de l'arme** (le dégât d'un souffle n'est pas appliqué à l'instant de la fin). La liste s'arrête à **12 cibles**, puis `… and N more` : un CBU sur une garnison en touche des dizaines. `dead` : l'unité n'existe plus ou n'a plus de vie ; `life ?` : sa vie ne se lit pas. DCS ne donne pas la vie initiale d'un bâtiment : son pourcentage est calculé sur la vie mesurée de son type (`(table)`), et un type inconnu affiche `life ? (N left)`. Aucune ligne n'est écrite sans cible à 300 m, et rien n'est envoyé aux joueurs.

Après chaque largage d'un bombardier de la campagne, une ligne `[CAMPAIGN FLIGHT]` par seconde le suit pendant **15 s** après son dernier largage : `… #1, 6 s after its release: 8147 m, heading 152, climbing 0.4 m/s, 221 m/s; nearest of 2 bomb(s): 310 m ahead, 4 m left, 95 m below`. Elle donne son altitude, son cap, sa vitesse verticale et sa vitesse, et la place de sa bombe la plus proche par rapport à sa route (devant ou derrière, à droite ou à gauche, au-dessus ou en dessous). Un B-1B a été touché par sa propre GBU-38 6 s après ses premiers largages (2026-12-08) : ces lignes diront, au prochain raid, s'il vire, monte ou pique vers ses bombes, ou si une bombe remonte jusqu'à lui.

`debug: false` l'éteint, une fois la campagne sûre.

Les gains de crédits s'écrivent, eux, que `debug` soit activé ou non :

- une ligne `CREDITS <pilote> +<montant> (<raison>)` par gain — `kill`, `kill_held`, `landed`, `rescue`, `warehouse` pour un pilote ; `capture`, `delivery`, `task`, `demolition` au nom de `team` ;
- un bilan `CREDITS SUMMARY` à la fin de la mission, et quand le dernier joueur quitte son slot (il le quitte, quitte le serveur depuis son cockpit, meurt, s'éjecte ou s'écrase) : ce que chacun a gagné depuis le bilan précédent, et le total du camp ;
  DCS met la mission en pause dans la seconde où le dernier joueur quitte le serveur, d'où ce bilan écrit sur l'événement ; à défaut, il l'est au premier passage de la boucle où plus personne n'est dans un slot ;
- au même moment, un bloc `ECONOMY SUMMARY` qui couvre la session, du premier passage de la boucle où un joueur est dans un slot jusqu'au bilan, pour régler les prix sur ce qui se gagne et se dépense vraiment :
  la durée de la session ; puis, pour les crédits des joueurs et les ressources de chaque camp (quand elles sont comptées), le solde au début et à la fin, ce qui a été gagné et ce qui a été dépensé, par sorte, chacune avec son montant et son nombre ;
  côté crédits, les gains (`kill_ground`, `kill_sam`, `kill_air`, `kill_building`, `rescue`, `capture`, `delivery`, `task`…) et les dépenses (`shop <article>`, `upgrade <renfort>`, `spawn`, `shop assault`) ;
  côté ressources, la production, les remboursements (`refund`) et les dépenses (`flight`, `helicopter`, `convoy`, `garrison`, `reinforcement` au prix des unités, `raid`, `spawn`) ;

  ```text
  ECONOMY SUMMARY (nobody left in a slot): 180 min of play
  ECONOMY SUMMARY blue credits: 1200 at the start, 950 at the end
  ECONOMY SUMMARY blue credits earned 2000: capture 1200 (x6), kill_air 500 (x10), kill_ground 300 (x30)
  ECONOMY SUMMARY blue credits spent 2250: upgrade hawk 2250 (x1)
  ECONOMY SUMMARY red resources: 900 at the start, 640 at the end
  ECONOMY SUMMARY red resources earned 760: production 720, refund 40 (x2)
  ECONOMY SUMMARY red resources spent 1020: flight 480 (x8), convoy 300 (x3), reinforcement 240 (x12)
  ```

- le cumul de chaque pilote sur toute la campagne, dans la sauvegarde (`parts.economy.pilots`), pour le débriefing.

## Contrôler une mission en jeu {#self-check}

F10 → Autres → VEAF → Campagne → **Auto-contrôle (admin)** affiche une ligne `OK` ou `KO` par mécanisme : zones placées, sauvegarde relue et écrite, issue, dormance, captures, usines, territoire, ressources des deux camps, réseau (livraisons et zones coupées), spawns payants, sapeurs, entrepôts, hélicoptères, aviation, bombardiers, crédits, tâches, renseignement.
Une ligne `KO` suffit à dire où regarder.

## Une armée qui n'est pas celle du runtime {#garrison-types}

Le runtime tire la garnison d'une zone dans des tables écrites par camp et par époque : le camp bleu est occidental, le camp rouge est de l'ex-Pacte de Varsovie.
Une campagne dont le camp rouge est Israël, ou une autre armée occidentale, déclare ses propres tables dans `garrison_types`.
Le bloc est lu comme `dynamic.air` : `campaign validate` refuse un type que le runtime ne sait pas faire apparaître.

```yaml
garrison_types:
  red:
    armor:                              # par niveau de blindage, de 1 à 5
      3: [Merkava_Mk4]
      5: [Merkava_Mk4, "M-1 Abrams"]
    infantry_ifv: { 0: [Land_Rover_109_S3] }   # le véhicule de l'infanterie, niveaux de 0 à 5
    infantry: ["Soldier M4 GRG"]
    long_range_sam: [patriot]           # alias de groupes de veaf-units.yaml
    medium_range_sam: [hawk, nasams]
    air_defense_like: blue              # la défense sol-air courte portée du camp bleu
```

| Clé | Contenu | Remplace |
|---|---|---|
| `armor` | Une liste de types par niveau (1 à 5) | Les blindés des garnisons et des escortes |
| `infantry_ifv` | Une liste de types par niveau (0 à 5) | Le véhicule qui accompagne l'infanterie |
| `infantry` | Une liste de types | Les fantassins |
| `long_range_sam` | Des alias de groupes | Les batteries longue portée (`long_range_sam: true` d'une zone) |
| `medium_range_sam` | Des alias de groupes | Les batteries moyenne portée (`medium_range_sam` d'une zone) |
| `air_defense_like` | `blue` ou `red` | La défense courte portée : le camp tire les lignes de l'autre camp |

- Seule l'époque de la campagne (`era`) est remplacée. Ce que le bloc ne nomme pas reste comme le runtime l'a écrit.
- Le bloc ne vaut que pour une campagne `persistent`. Une campagne épisodique reçoit un avertissement.
- Un camp qui n'a pas d'équivalent exact doit le dire aux joueurs : DCS n'a ni Iron Dome, ni David's Sling, ni Arrow. Le Patriot, le Hawk ou le NASAMS les remplacent, et le briefing le précise.
- Limite : la défense courte portée est écrite dans le code par camp. `air_defense_like` choisit les lignes de l'autre camp, il ne permet pas de nommer chaque type.

## Tous les réglages {#settings}

| Clé de `dynamic:` | Par défaut | Ce qu'elle règle |
|---|---|---|
| `save_seconds` | 60 | intervalle entre deux sauvegardes |
| `save_batch_units` | 50 | éléments écrits par tick d'une sauvegarde (unités, bâtiments détruits, unités de garnison d'une zone) : une estimation, pas encore mesurée en jeu |
| `realtime.players_seconds` | 1 | secondes entre deux envois des avions des joueurs au bot, pendant le [temps réel](#realtime) |
| `realtime.ground_seconds` | 3 | secondes entre deux passages sur les unités au sol, pendant le temps réel |
| `realtime.batch_units` | 50 | unités au sol envoyées par tick d'un passage |
| `shots.poll_seconds` | 1 | secondes entre deux regards sur les [armes en vol](#sitac-impacts) |
| `shots.salvo_seconds` | 1 | secondes : les roquettes qu'un appareil tire à moins de cet écart forment une salve |
| `shots.max_in_flight` | 100 | armes suivies à la fois ; au-delà, une nouvelle arme n'est pas suivie |
| `shots.max_impacts` | 300 | impacts gardés pour la mission en cours, les plus récents |
| `wake_radius` | 60000 | mètres : un joueur ennemi aussi près réveille une zone |
| `ground_wake_radius` | 10000 | mètres : un groupe au sol ennemi qui n'est pas une garnison, aussi près, réveille une zone ; les véhicules posés dans l'éditeur ne réveillent rien |
| `reach_wake_margin` | 20000 | mètres : un avion ennemi aussi loin au-delà de la portée de la défense d'une zone la réveille |
| `takeoff_threat_range` | 40000 | mètres : rien d'autre qu'une SEAD ne décolle aussi près d'une défense ennemie mesurée |
| `min_runway_length` | 1500 | mètres : aucun avion de l'IA ne part d'un terrain dont la plus longue piste est plus courte |
| `takeoff_timeout` | 600 | un vol encore au sol au bout de ce temps est retiré, son prix rendu : au stock pour l'IA, en crédits pour un achat |
| `grounded_seconds` | 3600 | un terrain qui a gardé un vol au sol n'envoie plus d'avion pendant ce temps |
| `front_depth` | 40000 | mètres : une zone aussi près de la ligne de front tracée sur la carte est toujours éveillée |
| `sleep_seconds` | 600 | une zone sans joueur près d'elle depuis ce temps se rendort |
| `sleep_margin` | 20000 | mètres ajoutés aux distances de réveil d'une zone éveillée, avant qu'elle se rendorme |
| `wake_rest_seconds` | 300 | une zone endormie depuis moins longtemps ne se réveille pas pour un avion IA |
| `wake_units_per_beat` | 10 | unités d'une garnison qui apparaissent à chaque battement, au réveil ou après une prise ; un groupe n'est jamais coupé |
| `max_awake_zones` | 12 | zones de l'arrière éveillées à la fois (le front et les cibles de sorties ne comptent pas) |
| `friendly_wake_radius` | 5000 | mètres : un joueur du camp d'une zone, posé ou bas et lent, aussi près de son centre la réveille |
| `friendly_wake_altitude` | 300 | mètres au-dessus du sol sous lesquels un joueur ami en vol compte |
| `friendly_wake_speed` | 150 | km/h sous lesquels un joueur ami en vol compte |
| `attacks` | `[red]` | les camps qui contre-attaquent seuls ; avec celui des joueurs, voir [les assauts amis](#friendly-assaults) |
| `attack_seconds` | 900 | intervalle entre deux contre-attaques d'un camp |
| `max_convoys` | 3 | convois d'assaut d'un camp sur la route, au plus |
| `players_per_convoy` | 4 | joueurs adverses armés pour arrêter un convoi qui valent un convoi de plus sur la route |
| `defended_radius` | 30000 | mètres : une zone avec un de ces joueurs aussi près de son centre est défendue, une contre-attaque la laisse de côté |
| `infantry_radius` | 600 | mètres : l'infanterie d'une garnison tirée tient une seule position aussi près du centre de la zone |
| `garrison.behaviour` | `wander` | `wander` : les véhicules d'une garnison se promènent dans leur zone et se dispersent sous le feu ; `static` : ils restent où ils ont été tirés |
| `garrison.wander_range` | 400 | mètres : un peloton se promène aussi loin de son lieu de tirage, jamais au-delà de 80 % du rayon de la zone |
| `garrison.pause` | 600 | secondes entre deux déplacements d'un peloton, entre la moitié et une fois et demie ce temps |
| `garrison.disperse_seconds` | 90 | secondes pendant lesquelles un peloton attaqué se disperse (l'option « disperse on attack » de DCS) ; 0 : il ne se disperse pas |
| `garrison.point_defense` | `{ red: 1, blue: 0 }` | lanceurs de [défense rapprochée](#point-defence) ajoutés à chaque garnison tirée, par camp ; un nombre seul vaut pour les deux |
| `cap` | `[red]` | les camps qui tiennent une [CAP](#friendly-cap) d'eux-mêmes ; l'ennemi des joueurs garde la sienne de toute façon |
| `supply` | `[red]` | les camps dont les hélicoptères IA capturent et ravitaillent |
| `supply_seconds` | 600 | intervalle entre deux hélicoptères d'un camp |
| `max_helicopters` | 2 | hélicoptères de ravitaillement d'un camp en vol |
| `helicopter_timeout` | 1200 | le moins de temps qu'a un hélicoptère pour se poser avant d'être retiré ; une route longue lui en donne plus (une fois et demie son vol, plus 5 minutes) |
| `helicopter_capture_seconds` | 600 | une zone neutre tenue par des hélicoptères posés, seuls, est prise au bout de ce temps |
| `helicopter_garrison` | 6 | les fantassins que laisse une capture par des hélicoptères posés, seuls ; aucun véhicule |
| `convoy_timeout` | 2700 | le moins de temps qu'a un convoi d'assaut avant d'être retiré de la carte, sa place libérée ; sinon une fois et demie le temps que demande sa route |
| `assault_speed` | 55 | km/h : la vitesse d'un convoi d'assaut |
| `supply_speed` | 70 | km/h : la vitesse d'un convoi de ravitaillement |
| `convoy_report_seconds` | 300 | intervalle entre deux lignes de `dcs.log` sur l'avancée d'un convoi d'assaut |
| `intel_close_km` | 15 | distance (km) à sa cible sous laquelle une colonne d'assaut ennemie signalée est annoncée une fois au camp visé |
| `fall_back_seconds` | 120 | combien de temps un convoi d'assaut doit se replier sans reprendre sa route pour que son assaut soit fini |
| `retire_quiet_seconds` | 300 | un convoi à retirer ne part qu'après ce temps sans contact (coup tiré ou reçu, ennemi nouvellement en vue), et sans joueur à moins de `wake_radius` |
| `route_failures` | 2 | hélicoptères ou convois ratés de suite vers une zone avant que le camp y renonce |
| `route_failure_seconds` | 3600 | combien de temps il y renonce |
| `helicopter` | `{red: Mi-8MT, blue: UH-1H}` | le type de l'hélicoptère de chaque camp |
| `supply_crate` | `Zone supplies` | le nom de la caisse CTLD 2 qui ravitaille |
| `hunter` | `{enabled: true, ground_kills: 8, air_kills: 4, chance: 10}` | le Hunter |
| `air` | voir [l'aviation ennemie](#air) et [le stock air](#air-stock) | `strike_seconds` (900), `max_flights` (6), `cap_per_players` (1), `cap_helicopter_chance` (25), `sweep_chance` (20), `sweep_cooldown_seconds` (1800), `skill` (`Excellent`), `start` (calculé), `per_base_per_hour` (120), `stock_max` (calculé), `concentrate_horizon_minutes` (15), et les avions de chaque camp (`cap`, `cas`, `sead`, `bomber`, `sweep`) |
| `economy` | voir [la boutique](#shop) | `start_credits`, `kill_ground`, `kill_sam` (30), `kill_air` (50), `kill_building` (100), `rescue` (200), `capture`, `delivery`, `prices`, `tanker`, `credits_per_point` (6), `demolition` (100), `warehouse_delivery` (50), `landing_share` (50), `upgrades_per_zone` (2) |
| `tasks` | voir [les tâches](#tasks) | `count`, `refresh_seconds`, `air_kills`, `rewards` (`attack`, `capture`, `resupply`, `air`, `intercept`, `escort`, `support`) |
| `events` | voir [les événements](#events) | `convoy_support` (true), `support_penalty` (150), `jtac` (true), `jtac_range` (30000 m), `jtac_seconds` (1800), `jtac_cooldown_seconds` (1800) |
| `intel` | voir [le renseignement](#intel) | `hidden`, `seconds`, `overflight_altitude`, `convoy_range` (3000 m), `convoy_seconds` (600), `spy_troops`, `spy_range` |
| `resources` | voir [les ressources](#resources) | `enabled` (true), `start` (1000), `background_per_hour` (60), `reserve` (100), `auto_share` (25), `air_share` (40), `prices` |
| `factory` | voir [les usines](#zone-kinds) | `buildings` (3), `per_hour` (180), `types`, `rebuild_seconds` (1800) |
| `network` | voir [le réseau](#network) | `hop_seconds` (600), `convoy_units` (6), `isolated_seconds` (absent), `depot_store` (4), `max_deliveries` (3), `under_fire_seconds` (300), `damaged_factory_seconds` (300), `staging_seconds` (120), `threat_radius` (5000), `depot_buildings` (3), `depot_types`, `depot_rebuild_seconds` (2700) |
| `demolition` | voir [la démolition](#demolition) | `troops` (`Sappers`), `range` (5000), `fuse` (120) |
| `warehouse` | voir [les stocks](#warehouses) | `enabled` (true), `load` (10) |
| `bombers` | voir [les bombardiers](#bombers) | `enabled` (true), `seconds` (3600), `retry_seconds` (300), `min_distance` (80000), `escort` (false), `package_delay` (30) |
| `civilian` | voir [les sites civils](#zone-kinds) | `buildings` (4), `types` |
| `directed` | voir [ce que la campagne vise](#directed) | `retry_seconds` (300), `strike_radius` (10000) |
| `debug` | voir [le journal de mise au point](#debug-log) | `true` pendant les essais |
| `debug_status_seconds` | 300 | intervalle entre deux lignes d'état du journal |
| `territory` | voir [le territoire](#territory) | `enabled` (true), `margin` (70000), `hatch_spacing` (3000), `hatch_length` (2500) |
| `skynet` | voir [les SAM sous Skynet](#skynet) | `enabled` (true) |
| `support` | voir [AWACS et ravitailleurs](#support) et le [module `veafSupport`](scripts/veafSupport.md#settings) | `assets` (aucun), `margin` (30000), `retreat_margin` (50000), `seconds` (60), `advance_seconds` (1800), `min_advance` (30000), `leg` (30, nautiques), `awacs_standoff` (100000), `sam_reach_floor` (15000) |

Les plafonds sont prudents par défaut ; ils se règleront d'après ce que tiennent les serveurs.

## Ce qui reste à vérifier en jeu {#to-verify}

Ces points sont écrits et testés hors de DCS, pas encore mesurés en jeu :

- un convoi humanitaire sous le drapeau des casques bleus de l'ONU (`UN_PEACEKEEPERS`, pays 82), quand la mission met ce pays dans la coalition des joueurs ;
- la destruction d'un static d'un groupe déclaré (avions au sol, navires), reconnue par son nom ;
- un hélicoptère IA qui se pose dans une zone (les pièges connus de DCS sur un poser scripté sont dans [les pièges du runtime DCS](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/agents/dcs-runtime-traps.md)) ;
- les frappes CAS et SEAD et leur retour ;
- l'équipe espion qui marche jusqu'à sa zone ;
- la disparition et la réapparition d'une garnison au passage d'un joueur ;
- les bâtiments d'une usine posés sur un terrain dégagé, et relevés sous le drapeau du preneur ;
- la tâche `CarpetBombing` du bombardier à bombes lisses, les attaques `AttackUnit` du bombardier à bombes guidées, ses options « pas de réaction à la menace » et « pas de largage de secours », et le point d'attente commun du raid combiné (drapeaux `campaign raid <n> sead` / `bomber`) ;
- les charges des sapeurs, assez fortes pour un bâtiment, et l'équipe hors de leur souffle ;
- les stocks d'un entrepôt illimité, que `getInventory` rapporte peut-être sans les compter ;
- la teinte du territoire, faite de triangles, sur la carte F10 ;
- un AWACS ou un ravitailleur déplacé hors de portée, et sa branche en travers de l'axe ;
- un hélicoptère de ravitaillement à qui il est dit de ne pas abandonner sa tâche sous une menace (deux fois le 16/11/2026, un Mi-8 envoyé d'Alep vers Afrin s'est reposé à Alep trois minutes après son départ : une cause probable, pas mesurée) ;
- les numéros des waypoints, tels que chaque module les montre ;
- un aérodrome neutre ou ennemi au départ, pris en vol, qui offre ses slots dynamiques au preneur (Foothold compte dessus ; pas encore mesuré sur la nôtre) ;
- un bâtiment détruit compté au classement : il faut que DCS envoie un `S_EVENT_KILL` pour un objet statique ;
- une unité au sol détruite par un joueur, comptée et payée : `CREDITS <pilote> +<montant> (kill_held)` dans `dcs.log` (si l'objet DCS de la cible répond encore à `getCoalition` au moment du kill, ou si la campagne doit le reprendre de ses registres, reste à mesurer) ;
- le bilan de la soirée écrit quand le dernier joueur quitte le serveur depuis son cockpit : `grep "SUMMARY" dcs.log`, à l'heure de son départ ;
- un renfort de zone acheté (une batterie Hawk sur Hatay) : posé dans la zone, présent après un redémarrage, et le troisième refusé ;
- les véhicules d'une garnison qui se promènent dans leur zone et se dispersent quand on les touche, une zone qui se répare et se prend comme avant ;
- les SAM sous Skynet : une ligne `[CAMPAIGN SKYNET]` par groupe SAM au réveil de sa zone, `Hatay SAM` dans son propre groupe, le Gepard et l'Avenger de Hatay qui tirent toujours, et un site rouge qui s'éteint sous un missile antiradar puis se rallume ;
- un vol SEAD acheté sur Alep : il décolle de Hatay ou de Gaziantep et engage la défense antiaérienne d'Alep, et une deuxième SEAD est refusée tant qu'il vole ;
- les [deux stocks](#air-stock) : la ligne d'état les donne au bout de 5 minutes, une base prise fait baisser la production air du camp qui la perd, et un camp à court d'avions écrit sa ligne de [concentration](#concentration).

Voir aussi la [référence du module `veafCampaign`](scripts/veafCampaign.md).
