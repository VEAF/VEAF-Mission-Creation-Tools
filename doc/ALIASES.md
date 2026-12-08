# Référence des Alias

Référence rapide de tous les alias de marqueur intégrés disponibles dans toute mission VEAF MCT.

Placez un marqueur F10 avec le texte de l'alias (ex : `-sam`) pour faire apparaître le groupe correspondant ou exécuter la commande. Voir [veafShortcuts](mission-maker/scripts/veafShortcuts.md) pour la documentation du module et la création d'alias personnalisés.

Un alias s'exécute au palier de sécurité de la commande qu'il lance, sauf s'il en déclare un : voir [le palier d'un alias](mission-maker/scripts/veafShortcuts.md#alias-level).
Les commandes de ravitailleur et d'AFAC (`-tanker*`, `-afachere`) demandent un pilote VEAF, `-send` et `-play` un membre de confiance.

---

## Groupes SAM génériques

| Alias | Description | Notes |
|-------|-------------|-------|
| `-sam` | Batterie SAM aléatoire | Niveau de défense 1–5 (aléatoire) |
| `-samLR` | Groupe de défense aérienne moyenne portée aléatoire | Niveau de défense 4–5 (aléatoire) — Roland/Hawk côté bleu, Osa/Tor côté rouge, **pas** de longue portée |
| `-samVLR` | Batterie SAM longue portée aléatoire, selon l'époque | `MODERN` : SA-10 ou SA-5 (rouge), Patriot (bleu) ; `COLD_WAR` : SA-2 ou SA-5 (rouge), Hawk (bleu) ; `WW2` : la flak la plus lourde |
| `-samSR` | Batterie SAM courte portée aléatoire | Niveau de défense 2–3 (aléatoire) |
| `-aaa` | Batterie AAA aléatoire | Niveau de défense 1–2 (aléatoire) |

Le niveau tiré est lui-même décalé de ±1 une fois sur cinq dans chaque sens, et les unités posées suivent l'époque de la mission : voir [ce que place un niveau de défense](mission-maker/scripts/veafCasMission.md#defense-levels).

## Défenses aériennes rouges (systèmes spécifiques)

| Alias | Description |
|-------|-------------|
| `-hq7` | Batterie HQ-7 (Red Banner) |
| `-hq7_single` | HQ-7 lanceur unique |
| `-hq7noew` | Batterie HQ-7 sans EWR |
| `-hq7eo` | Batterie HQ-7EO |
| `-hq7eo_single` | HQ-7EO lanceur unique |
| `-hq7eo_noew` | Batterie HQ-7EO sans EWR |
| `-sa2` | Batterie SA-2 Guideline (S-75 Dvina) |
| `-sa3` | Batterie SA-3 Goa (S-125 Neva/Pechora) |
| `-sa5` | Batterie SA-5 Gammon (S-200 Dubna) |
| `-sa6` | Batterie SA-6 Gainful (2K12 Kub) |
| `-sa8` | Escouade SA-8 Osa (9K33) |
| `-sa9` | Véhicule SA-9 Strela-1 |
| `-sa9_squad` | SA-9 Strela-1 avec logistique |
| `-sa10` | Batterie SA-10 Grumble (S-300) |
| `-sa11` | Batterie SA-11 Gadfly (9K37 Buk) |
| `-sa13` | Véhicule SA-13 Strela-10M3 |
| `-sa13_squad` | SA-13 avec logistique |
| `-sa15` | Escouade SA-15 Gauntlet (9K330 Tor) |
| `-sa15m2` | Escouade SA-15M2 Gauntlet (Tor-M2) |
| `-sa19` | Escouade SA-19 Tunguska (2K22) |
| `-sa22` | Escouade SA-22 Greyhound (Pantsir-S1) |
| `-sa18` | Escouade MANPAD SA-18 |
| `-sa18s` | Escouade MANPAD SA-18S |
| `-insurgent_manpad` | Escouade MANPAD SA-18 d'insurgés |
| `-manpads` | Plusieurs SA-18S dispersés sur un large rayon (3–6 unités) |
| `-shilka` | AAA ZSU-23-4 Shilka |
| `-zu23` | ZU-23 sur camion Ural |

## Défenses aériennes bleues

| Alias | Description |
|-------|-------------|
| `-rapier` | Batterie Rapier avec radar (US) |
| `-roland` | Batterie Roland avec EWR (US) |
| `-rolandnoew` | Batterie Roland sans EWR (US) |
| `-nasams` | Batterie NASAMS avec AIM-120C (US) |
| `-nasams_b` | Batterie NASAMS avec AIM-120B (US) |
| `-iristslm` | Batterie IRIS-T SLM (US), du pack Currenthill livré avec DCS |
| `-hawk` | Batterie Hawk (US) |
| `-patriot` | Batterie Patriot (US) |
| `-stinger` | Escouade MANPAD Stinger (US) |
| `-avenger` | Véhicule SAM Avenger (US) |
| `-avenger_squad` | Avenger avec logistique (US) |

## EWR / Radar

| Alias | Description |
|-------|-------------|
| `-ewr` | EWR 55G6 Mast |
| `-dogear` | Radar Dog Ear |
| `-blue_ewr` | EWR AN/FPS-117 sous dôme (US) |

## Matériel de la WW2

Matériel allemand de 1944–45, pour une mission avec `mission.era: WW2`. Les autres alias ci-dessus posent du matériel moderne quelle que soit l'époque (`-ewr` est un 55G6, `-arty` un M-109) : `-aaa`, `-samSR`, `-samLR`, `-samVLR`, `-armor`, `-infantry`, `-transport`, `-combat` et `-convoy` sont ceux qui suivent `mission.era`. L'action MCP `list_shortcuts` donne l'`era` de chaque alias, et `validate` avertit d'un alias moderne dans une mission WW2.

| Alias | Description |
|-------|-------------|
| `-freya` | Radar d'alerte avancée Freya (FuMG-401) (DE) |
| `-wurzburg` | Radar Würzburg-Riese (FuSe-65) (DE) |
| `-flak88` | Batterie de quatre Flak 36 de 8,8 cm (DE) |
| `-lefh` | Batterie d'obusiers de campagne leFH 18 de 105 mm (DE) |
| `-pak40` | Batterie de canons antichars Pak 40 de 75 mm (DE) |
| `-wespe` | Batterie d'obusiers automoteurs Wespe de 105 mm (DE) |

## Naval

| Alias | Description |
|-------|-------------|
| `-burke` | Destroyer USS Arleigh Burke IIa (US) |
| `-perry` | Frégate O.H. Perry (US) |
| `-ticonderoga` | Croiseur Ticonderoga (US) |
| `-rezky` | Frégate FF 1135M Rezky (RU) |
| `-pyotr` | CGN 1144.2 Pyotr Velikiy (RU) |
| `-cargoships` | Cargos (RU) |
| `-escortedcargoships` | Cargos avec escorte (RU) |
| `-combatships` | Navires de combat (RU) |

## Groupes terrestres dynamiques

| Alias | Description | Notes |
|-------|-------------|-------|
| `-armor` | Groupe blindé dynamique | Défense/blindage/taille aléatoires |
| `-infantry` | Section d'infanterie dynamique | Défense/blindage/taille aléatoires |
| `-transport` | Compagnie de transport dynamique | Défense/taille aléatoires |
| `-combat` | Groupe de combat dynamique | Défense/blindage/taille aléatoires |
| `-cas` | Groupe d'entraînement CAS aléatoire | Dispersé |

## Convois

| Alias | Description |
|-------|-------------|
| `-convoy` | Convoi dynamique (nécessite `, dest NOMPOINT`) |
| `-hv_convoy_red` | Convoi d'attaque rouge haute valeur (avec Scud) |
| `-attack_convoy_red` | Convoi d'attaque rouge |
| `-QRC_red` | Convoi de réaction rapide rouge |
| `-civilian_convoy_red` | Convoi civil rouge |
| `-QRC_blue` | Convoi de réaction rapide bleu |

## Artillerie

| Alias | Description |
|-------|-------------|
| `-arty` | Batterie M-109 (US) |
| `-mortar` | Équipe de mortiers (US) |
| `-msta` | Batterie Msta (RU) |
| `-plz05` | Batterie PLZ-05 (CN) |
| `-mlrs` | Batterie MLRS (US) |
| `-smerch_he` | Batterie Smerch HE (RU) |
| `-smerch_cm` | Batterie Smerch CM (RU) |
| `-uragan` | Batterie Uragan (RU) |
| `-grad` | Batterie Grad (RU) |
| `-arty1` | Spawn ARTY-1 avec handler IA |
| `-arty1_aim` | ARTY-1 : tir de réglage sur marqueur |
| `-arty1_fire` | ARTY-1 : tir d'efficacité sur marqueur |
| `-arty1_stop` | ARTY-1 : cesser l'écoute |
| `-arty1_start` | ARTY-1 : reprendre l'écoute |
| `-arty2` | Spawn ARTY-2 avec handler IA |
| `-arty2_aim` | ARTY-2 : tir de réglage sur marqueur |
| `-arty2_fire` | ARTY-2 : tir d'efficacité sur marqueur |
| `-arty2_stop` | ARTY-2 : cesser l'écoute |
| `-arty2_start` | ARTY-2 : reprendre l'écoute |
| `-arty3` | Spawn ARTY-3 avec handler IA |
| `-arty3_aim` | ARTY-3 : tir de réglage sur marqueur |
| `-arty3_fire` | ARTY-3 : tir d'efficacité sur marqueur |
| `-arty3_stop` | ARTY-3 : cesser l'écoute |
| `-arty3_start` | ARTY-3 : reprendre l'écoute |

### Bombardements simulés

Ces trois alias simulent un tir d'artillerie en faisant apparaître des explosions (`_spawn bomb`) :
le nombre d'obus, le rayon et la puissance sont tirés au hasard dans une fourchette.

| Alias | Description |
|-------|-------------|
| `-cesar` | Tir de précision sur une zone, quelques obus HE de faible puissance |
| `-shell` | Pilonnage d'une petite zone avec beaucoup d'obus HE de faible puissance |
| `-flak` | Tir anti-aérien : flak à 6 000 pieds au-dessus du marqueur |

## Support & Utilitaires

| Alias | Description |
|-------|-------------|
| `-jtac` | JTAC humvee |
| `-afac` | AFAC MQ-9 Reaper |
| `-afachere` | Déplacer l'AFAC à la position (nécessite un nom de groupe) |
| `-cargo` | Cargo pour élingage (bleu) |
| `-refuel` | Groupe de ravitaillement US |
| `-tankerhere` | Déplacer le ravitailleur à la position (nécessite un nom de groupe) |
| `-tanker` | Alias pour `-tankerhere` |
| `-tankerlow` | Placer le ravitailleur le plus proche à FL120 / 200 KIAS |
| `-tankerhigh` | Placer le ravitailleur le plus proche à FL220 / 300 KIAS |
| `-tacan` | Balise TACAN portable (bande X, canal 99) |
| `-beacon` | Balise radio ADF/UHF/FM via CTLD ([détails](mission-maker/scripts/veafSpawn.md#beacon)) |
| `-farp` | Créer un FARP (nécessite un nom) |
| `-farpNoMarker` | Créer un FARP invisible (nécessite un nom) |
| `-fob` | Créer un FOB |

## Effets

| Alias | Description |
|-------|-------------|
| `-smoke` | Fumée blanche unique |
| `-longsmoke` | Fumée blanche renouvelée toutes les 5 min pendant 30 min |
| `-signal` | Fusée éclairante verte unique |
| `-light` | Fusées éclairantes au-dessus de la zone |

## Missions aériennes

| Alias | Description |
|-------|-------------|
| `-cap` | CAP dynamique (nécessite un nom d'appareil) |
| `-awacs` | AWACS en hippodrome depuis le marqueur, intégré à Skynet, liaison de données allumée ; `escort <template>` ajoute une escorte |
| `-escort` | Escorte de chasse pour l'avion ami ou neutre le plus proche du marqueur (template en option) |
| `-airstart` | Démarrer une mission de combat (nécessite un nom) |
| `-airstop` | Arrêter une mission de combat (nécessite un nom) |
| `-zonestart` | Activer une zone de combat (nécessite un nom) |
| `-zonestop` | Désactiver une zone de combat (nécessite un nom) |

## Radio

| Alias | Description |
|-------|-------------|
| `-send` | Envoyer un message radio (nécessite `"MESSAGE"`) |
| `-play` | Jouer un fichier son (nécessite `"NOMFICHIER"`) |

## Mission Master

| Alias | Description |
|-------|-------------|
| `-flag` | Obtenir la valeur d'un flag (nécessite un nom) |
| `-flagon` | Mettre un flag à ON (nécessite un nom) |
| `-flagoff` | Mettre un flag à OFF (nécessite un nom) |
| `-run` | Exécuter un runnable (nécessite un nom) |

## Commandes utilitaires

| Alias | Description |
|-------|-------------|
| `-destroy` | Détruire toute unité dans un rayon de 100 m du marqueur |
| `-ai_set` | Configurer un handler IA pour un groupe terrestre |
| `-login` | Déverrouiller le système (demande le mot de passe — voir ci-dessous) |
| `-logout` | Reverrouiller le système |

> 🔐 `-login` et `-logout` pilotent l'authentification VEAF (`_auth`). `-login` attend le mot de
> passe à la suite, **sans virgule** : `-login monmotdepasse`. Ils portent `:setHidden(true)`, ce qui les
> retire de la liste que l'action MCP `list_shortcuts` sert à une IA — on ne propose pas une commande
> d'authentification à un assistant qui construit une mission.

## Outils cartographiques

| Alias | Description |
|-------|-------------|
| `-point` | Nommer un point sur la carte |
| `-draw` | Démarrer/continuer un dessin (nécessite un nom) |
| `-arrow` | Démarrer/continuer un dessin en flèche (nécessite un nom) |
| `-square` | Dessiner un carré (nécessite un nom) |
| `-circle` | Dessiner un cercle (nécessite un nom) |
| `-erasedrawing` | Effacer un dessin (nécessite un nom) |

---

## Voir aussi

- [Module veafShortcuts](mission-maker/scripts/veafShortcuts.md) — documentation du module, création d'alias personnalisés
- [veafSpawn](mission-maker/scripts/veafSpawn.md) — le moteur de spawn sous-jacent
