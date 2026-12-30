# Référence mission.yaml

`mission.yaml` est le fichier de configuration facultatif que veaf-tools lit au moment du build. Placez-le à la racine de votre dossier mission, à côté de `veaf-tools-updater.exe`. S'il est absent, `veaf-tools mission build` fonctionne avec les paramètres par défaut.

Cette page couvre les **sections de premier niveau** de `mission.yaml`. La configuration des modules Lua individuels est documentée dans la page de chaque module (voir l'[index par module](#index-by-module) ci-dessous).

---

## Les deux familles de fichiers YAML d'une mission

Un dossier de mission VEAF utilise **deux catégories distinctes** de fichiers YAML. Comprendre cette distinction vous aide à savoir quel fichier modifier pour une tâche donnée.

### Catégorie A — Fichiers de pipeline de build

Ces fichiers pilotent les étapes **d'injection au moment du build** que `veaf-tools mission build` effectue avant d'écrire le `.miz` final. Chaque étape lit son propre fichier YAML et injecte des données dans la mission. Ils sont listés sous la section `pipeline:` de `mission.yaml`.

| Fichier (dans `src/`) | Étape de pipeline | Rôle |
|-----------------------|---------------|------|
| `waypoints.yaml` | `waypoints` | Injecte les waypoints nommés dans la mission |
| `presets.yaml` | `presets` | Configure les presets radio de chaque groupe d'avions |
| `spawnables.yaml` | `spawnable_aircrafts` | Groupes d'avions spawnables (préfixe `veafSpawn-`) |
| `dynamic-slot-templates.yaml` | `dynamic_slot_templates` | Templates de slots dynamiques (`dynSpawnTemplate=true`) |
| `warehouses.yaml` | `warehouses` | Warehouses Dynamic-Slot : `dynamicSpawn`, stock, carburant, liens de modèle |
| `spawn-groups.yaml` | `spawn_data` | Base de données de spawn pour `_spawn unit` / `_spawn group` — **optionnel** : l'étape s'exécute toujours, les données du framework étant embarquées, et ce fichier ne fait que les compléter |
| `versions.yaml` | `weather` | Génère une variante `.miz` par preset météo |

Ces fichiers **ne sont pas** chargés à l'exécution dans DCS — ils sont lus par `veaf-tools mission build` puis compilés dans le `.miz`.

### Catégorie B — Configuration des modules runtime (ce fichier)

`mission.yaml` lui-même configure **le comportement des modules Lua VEAF lors de l'exécution dans DCS**. Il est traduit au moment du build en `veaf-config.lua`, injecté dans la mission et exécuté au chargement par DCS.

La section `modules:` décrit le comportement des modules à l'exécution (la configuration QRA, assets ou shortcuts vit sous le module concerné, ex. `modules.QRA`).

```
dossier mission/
├── mission.yaml          ← config des modules runtime (CE FICHIER)
│   └── pipeline:
│       ├── waypoints: true  ──► src/waypoints.yaml       (injection build-time)
│       ├── presets:  true   ──► src/presets.yaml          (injection build-time)
│       ├── spawnable_aircrafts: true     ──► src/spawnables.yaml
│       ├── dynamic_slot_templates: true  ──► src/dynamic-slot-templates.yaml
│       ├── warehouses: true  ──► src/warehouses.yaml
│       ├── spawn_data: true  ──► src/spawn-groups.yaml  (optionnel)
│       └── weather:  true   ──► src/versions.yaml
└── src/
    ├── waypoints.yaml
    ├── presets.yaml
    ├── spawnables.yaml
    ├── dynamic-slot-templates.yaml
    ├── warehouses.yaml
    ├── spawn-groups.yaml
    └── versions.yaml
```

---

## Exemple minimal fonctionnel

```yaml
# mission.yaml — configuration minimale viable
global_log_level: debug           # supprimer avant de déployer aux joueurs

mission:
  name: "Ma-Mission"

security:
  disabled: true

modules:
  RADIO:
    enabled: true
  ASSETS:
    enabled: true
    assets:
      - sort: 1
        name: "Texaco"
        description: "Texaco (KC-135)"
        information: "Tacan 51Y\nU251.00 (21)"
```

---

## Erreurs de syntaxe

Si `mission.yaml` contient une erreur de syntaxe YAML (mauvaise indentation, deux-points manquants, caractère de tabulation…), `veaf-tools mission build` s'arrête immédiatement et affiche un message clair indiquant le nom du fichier, la ligne et la colonne du problème, ainsi qu'une aide en langage courant pour corriger l'erreur :

```
Erreur de syntaxe dans mission.yaml, ligne 81, colonne 4.
  L'erreur débute vers la ligne 34, colonne 3.
  → Vérifiez l'indentation autour de ces lignes. YAML utilise uniquement des espaces (jamais de tabulations).
    Tous les éléments d'un même bloc doivent être alignés à la même colonne.
```

Causes fréquentes :

| Symptôme | Cause | Correction |
|----------|-------|------------|
| astuce `indentation` | Un bloc est indenté différemment du reste | Aligner la clé avec ses voisines |
| astuce `tabulation` | Un caractère de tabulation a été utilisé à la place d'espaces | Remplacer toutes les tabulations par des espaces dans l'éditeur |
| astuce `deux-points` | Il manque le séparateur `:` après une clé | Écrire `clé: valeur` et non `clé valeur` |

!!! tip
    La plupart des éditeurs de texte peuvent visualiser les caractères d'espacement — activez cette option pour repérer rapidement les mélanges tabulations/espaces.

---

## Sections de premier niveau

### `global_log_level`

Force un niveau de log sur tous les modules VEAF. À supprimer avant de livrer la mission aux joueurs.

```yaml
global_log_level: debug     # error | warning | info | debug | trace
```

| Valeur | Description |
|--------|-------------|
| `error` | Erreurs uniquement |
| `warning` | Erreurs et avertissements |
| `info` | Messages opérationnels standard *(défaut en production)* |
| `debug` | Activité détaillée des modules — utiliser pendant le développement |
| `trace` | Extrêmement verbeux — utiliser pour tracer des problèmes spécifiques |

---

### `mission:`

Identité de la mission (nom, chemin d'export, ère) **et** options globales de la mission (ex. `silence_atc_on_all_airbases`) — utilisées dans les menus radio, les messages de log et les chemins d'export. Ce bloc regroupe les réglages qui valent pour toute la mission, pas seulement son identité.

```yaml
mission:
  name: "Ma-Mission"          # affiché dans les menus radio et les messages de log
  export_path: null           # null = chemin DCS Saved Games par défaut
  era: MODERN                 # MODERN | COLD_WAR | WW2
  language: fr                # langue des messages VEAF en jeu : fr | en (défaut : langue des outils)
  silence_atc_on_all_airbases: false  # option globale : coupe l'ATC DCS sur tous les aérodromes
  third_party_mods: []        # mods DCS tiers à rendre non bloquants (voir ci-dessous)
  ground_control:             # slots game master, JTAC… et conduite des véhicules (voir ci-dessous)
    game_master: 5
  forced_options:             # options imposées à tous les joueurs (voir ci-dessous)
    labels: none
```

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| `name` | string | — | Non | Nom de la mission affiché dans les menus et les logs, **et nom du `.miz` construit** — voir la note de nommage ci-dessous |
| `export_path` | string \| null | `null` | Non | Surcharge le chemin d'export DCS Saved Games |
| `era` | string | *déduit* | Non | `MODERN` \| `COLD_WAR` \| `WW2` — affecte les groupes disponibles au spawn. **Absent, il est déduit à chaque build** depuis le contenu de la mission de base : un type d'unité WW2 ou une année ≤ 1945 donne `WW2`, une année ≤ 1991 `COLD_WAR`, sinon `MODERN` (`era_detector.py`). Les groupes que le build injecte lui-même (templates de slots dynamiques, templates de spawn) ne comptent pas : le catalogue livré met aussi des warbirds dans une mission moderne. La valeur déduite n'est **pas** écrite dans votre `mission.yaml` — elle est recalculée ; renseignez la clé pour la figer. |
| `date_suffix` | booléen | `true` | Non | `false` : le `.miz` construit s'appelle `<nom>.miz`, sans date — voir la note de nommage ci-dessous |
| `silence_atc_on_all_airbases` | booléen | `false` | Non | Option globale : coupe l'ATC DCS sur tous les aérodromes (émet `veaf.silenceAtcOnAllAirbases()`). `convert-v5` la migre depuis un appel actif et annote sa provenance |
| `hide_names_from_spawned_groups` | booléen | `true` | Non | Le nom d'un groupe spawné ne dit rien de son type. `false` garde le type dans le nom. Remplace `veaf.HideNamesFromSpawnedGroups` dans `module_settings:` |
| `language` | string | *langue des outils* | Non | Langue des messages VEAF affichés en jeu (`fr` \| `en`) ; émise dans `veaf-config.lua` comme `veaf.config.language` et lue par `veaf.t()`. Si absent, le build utilise la langue des outils (`--lang` > `VEAF_LANG` > config utilisateur > locale OS > `en`) |
| `third_party_mods` | liste de strings | `[]` | Non | Mods DCS **tiers** (avions payants/communautaires) à rendre **non bloquants** : leurs identifiants sont retirés de la table `requiredModules` du `.miz` au build, si bien qu'un pilote qui ne possède pas le mod peut quand même **charger** la mission (le slot correspondant est simplement indisponible). La liste est **fusionnée** avec une liste VEAF par défaut couvrant les mods courants (Hercules, UH-60L, A-4E-C, T-45, AM2, SU-30/FlankerEx, Bronco-OV-10A) — n'y déclarer que les mods non déjà pris en charge. À ne pas confondre avec les *Modules* VEAF (bloc `modules:`, qui sont des capacités, pas des add-ons DCS) |
| `ground_control` | dictionnaire | *absent* | Non | Slots des rôles sans avion et conduite des véhicules — voir [ci-dessous](#ground-control) |
| `forced_options` | dictionnaire | *absent* | Non | Options imposées à tous les joueurs (étiquettes, vue F10…) — voir [ci-dessous](#forced-options) |
| `probe_refueling_adapter` | booléen | `true` | Non | Le build coche l'adaptateur de ravitaillement par perche (PRA) sur chaque A-10C II — voir [ci-dessous](#probe-refueling-adapter) |

#### Le nom du `.miz` est une interface — `_ICAO_<code>` et la météo réelle {#icao-naming}

`mission.name` devient le nom du fichier construit : `<nom>_<AAAAMMJJ>.miz`, plus un suffixe
`_<VARIANTE>` si [`build_variants:`](#build-variants) est utilisé. Donnez plutôt un nom
terminé par `.miz` et il est repris **tel quel**, sans date.

Pour garder le nom dans le dossier de la mission sans la date, posez `date_suffix: false` : le build écrit `<nom>.miz`.
C'est ce que fait une [campagne persistante](mission-maker/PERSISTENT_CAMPAIGN.md#mission-file) qui nomme son fichier : un serveur qui remplace le fichier à chaque redéploiement garde le même nom.

C'est important parce que **l'outillage serveur lit le nom du fichier**. Sur les serveurs VEAF,
l'extension RealWeather de [DCSServerBot](https://github.com/Special-K-s-Flightsim-Bots/DCSServerBot)
cherche **`_ICAO_<code>`** dans le nom du `.miz` et récupère le METAR réel de cet aérodrome au
démarrage de la mission — la météo suit donc la réalité sans reconstruire. Nommez la mission en
conséquence :

```yaml
mission:
  name: VEAF_Foothold_Caucasus_ICAO_URSS   # -> VEAF_Foothold_Caucasus_ICAO_URSS_20260728.miz
```

Deux règles pour choisir le code :

- ce doit être **un aérodrome du théâtre** (n'importe lequel ; un grand vaut mieux) ;
- il doit avoir une **station METAR active**. Vérifiez-le avant de vous y fier : une station peut
  exister *et* être périmée, ce qui est pire que pas de météo réelle du tout, puisque la mission
  annonce alors une météo « réelle » vieille de plusieurs jours. Contrôle en une ligne :

```bash
curl -s https://tgftp.nws.noaa.gov/data/observations/metar/stations/URSS.TXT
```

Les deux premiers chiffres du groupe `JJHHMMZ` sont le jour de l'observation — comparez-les à la
date du jour.

Quand tout un théâtre est dégradé, deux réponses se défendent, et le choix revient à qui exploite
le serveur. Mesuré sur l'Afghanistan, **toutes** les stations retardent (Kaboul un mois, Herat
seize jours, Bagram un jour ; six aérodromes n'ont aucune station) : soit on **omet** le marqueur,
ce qui laisse RealWeather tranquille et conserve la météo choisie, soit on **prend la moins
mauvaise** en sachant ce qu'on obtient. Le Foothold Afghanistan de VEAF utilise `OAIX` (Bagram,
environ un jour de retard) — un choix assumé, pas un oubli.

#### `ground_control` : slots game master, JTAC, observateur, et conduite des véhicules {#ground-control}

DCS garde dans la mission combien de joueurs peuvent prendre chaque rôle qui ne vole pas, dans chaque camp, et si un pilote peut conduire les véhicules au sol.
Une mission v6 naît sans aucun de ces slots : pas de game master tant qu'on ne les ouvre pas.
Le bloc les fixe à chaque build :

```yaml
mission:
  ground_control:
    game_master: 5             # « Game Master » (instructor dans la mission)
    tactical_commander: 5      # « Tactical Commander » (artillery_commander)
    jtac: {blue: 5, red: 0}    # « JTAC/Operator » (forward_observer), par camp
    observer: 5                # « Observer »
    pilot_control_vehicles: true  # un pilote peut prendre le contrôle des véhicules
```

- Un nombre vaut pour les deux camps ; `{blue: n, red: m}` les règle séparément.
- Un rôle, un camp ou `pilot_control_vehicles` absent du bloc garde la valeur de la mission.
- **Bloc absent : le build ne touche à rien**, une mission réglée dans l'éditeur garde ses slots.
- Un rôle ou un camp inconnu, un nombre négatif : `validate` le signale et le build s'arrête.
- Les mots de passe des rôles restent hors de portée : écrits dans `mission.yaml`, ils seraient committés en clair.

Les Open Training VEAF ouvrent 5 slots par rôle et par camp, véhicules pilotables, comme en v5.

#### `forced_options` : les options imposées à tous les joueurs {#forced-options}

Le panneau *Options de mission* de l'éditeur impose à chaque joueur certaines options, quels que soient ses propres réglages : étiquettes, vue de la carte F10, vues externes, turbulence de sillage…
Le bloc les fixe à chaque build, dans la table `forcedOptions` de la mission.
Une mission créée par VMCT part déjà avec le trafic civil coupé, sans oiseaux et sans pannes aléatoires, comme les Foothold VEAF ; le bloc reprend la main sur ces trois-là aussi :

```yaml
mission:
  forced_options:
    labels: none               # full | abbreviated | symbol_only | dot_neutral | none
    f10_view: fog_of_war       # all | fog_of_war | allies_only | map_only | my_aircraft
    external_views: false
    f10_marks: true            # marques F10 des joueurs (les commandes VEAF par marqueur en ont besoin)
    wake_turbulence: true
    civil_traffic: off         # off | low | medium | high
```

| Nom | Libellé de l'éditeur | Valeurs |
|-----|----------------------|---------|
| `labels` | Labels | `full`, `abbreviated`, `symbol_only`, `dot_neutral`, `none` |
| `spotting_dot` | Spotting dot | `off`, `auto`, `one_pixel`, `two_pixels` |
| `f10_view` | F10 View Options | `all`, `fog_of_war`, `allies_only`, `map_only`, `my_aircraft` |
| `f10_view_by_role` | F10 View Options → Extended | voir ci-dessous |
| `f10_marks` | F10 Map User Marks | `true` / `false` |
| `external_views` | External views | `true` / `false` |
| `padlock` | Padlock | `true` / `false` |
| `permit_crash` | Permit crash recovery | `true` / `false` |
| `easy_flight` | Easy flight | `true` / `false` |
| `easy_communication` | Easy communication | `true` / `false` |
| `radio_assist` | Radio assist | `true` / `false` |
| `mini_hud` | Mini HUD | `true` / `false` |
| `cockpit_visual_recon_mode` | Cockpit visual recon mode | `true` / `false` |
| `cockpit_status_bar` | Cockpit Status Bar | `true` / `false` |
| `battle_damage_assessment` | Battle Damage Assessment | `true` / `false` |
| `unlimited_fuel` | Unlimited fuel | `true` / `false` |
| `unlimited_weapons` | Unlimited weapons | `true` / `false` |
| `immortal` | Immortal | `true` / `false` |
| `g_effects` | G-effect | `none`, `reduced`, `realistic` |
| `g_warm_up` | G warm up in air | `true` / `false` |
| `wake_turbulence` | Wake turbulence | `true` / `false` |
| `unrestricted_satnav` | Unrestricted SATNAV | `true` / `false` |
| `birds` | Birds | nombre de 0 à 1000 |
| `civil_traffic` | Civ traffic | `off`, `low`, `medium`, `high` |
| `random_failures` | Random System Failures | `true` / `false` |

- Une option absente du bloc garde la valeur de la mission ; le bloc n'en retire jamais. Pour ne plus imposer une option, décochez-la dans l'éditeur.
- **Bloc absent : le build ne touche à rien**, une mission réglée dans l'éditeur garde ses options.
- Une option ou une valeur inconnue : `validate` le signale et le build s'arrête.
- DCS n'applique pas les options imposées à un joueur qui a coché le preset global de l'onglet GAMEPLAY de ses options (note du panneau de l'éditeur).
- En campagne, mettez le bloc dans le `mission.yaml` du dossier `template/` : `campaign next` le recopie dans chaque mission.

**La vue F10 par rôle.** `f10_view_by_role` remplace `f10_view` (les deux ensemble sont refusés) et règle la carte de chaque rôle :

```yaml
mission:
  forced_options:
    f10_view_by_role:
      pilot: {view: fog_of_war, hide: [enemies_weapons]}
      jtac: all
      spectator: all
```

- Rôles : `pilot`, `jtac`, `tactical_commander`, `observer`, `spectator`, `airboss` ; un rôle absent voit tout.
- Une vue seule, ou `{view: …, hide: […]}` avec les couches à masquer : `<camp>_<catégorie>`, camp `allies`, `enemies` ou `neutral`, catégorie `planes`, `helicopters`, `ground`, `naval` ou `weapons`.
- Ce que DCS en fait en jeu n'a pas encore été vu : la forme vient du code de l'éditeur, aucune mission enregistrée ne l'utilisait.

#### `probe_refueling_adapter` : l'adaptateur de ravitaillement par perche de l'A-10C II {#probe-refueling-adapter}

DCS 2.9.34 ajoute à l'A-10C II une case de l'éditeur, « Probe Refueling Adapter (PRA) ».
L'adaptateur se monte dans le réceptacle du boom et permet à l'A-10C II de ravitailler en vol auprès d'un ravitailleur à panier ([lettre d'information d'ED du 18 décembre 2026](https://www.digitalcombatsimulator.com/en/news/newsletters/313d146ba278b73449cf17aa08d10b82/)).
ED ne dit pas lesquels.
Il pèse 45 kg.

Le build coche cette case sur chaque A-10C II de la mission, slot joueur ou IA, quel que soit le camp :

- les A-10C II posés dans l'éditeur de mission ;
- ceux que le build injecte depuis `dynamic-slot-templates.yaml` et `spawnables.yaml`.

Pour le désactiver :

```yaml
mission:
  probe_refueling_adapter: false
```

- Avec `false`, le build laisse chaque avion comme l'éditeur ou le catalogue l'a écrit : cochez alors la case avion par avion dans l'éditeur.
- Avec l'interrupteur actif, le build coche tous les A-10C II : l'éditeur ne distingue pas une case jamais cochée d'une case décochée exprès.
- Une valeur autre que `true` ou `false` : `validate` le signale et le build s'arrête.
- **Pas encore vérifié en jeu** : un A-10C II équipé de l'adaptateur peut-il encore se ravitailler au boom (KC-135, KC-10) ? Sur l'avion réel, l'adaptateur remplace le boom. Si votre mission n'offre qu'un ravitailleur à boom aux A-10, mettez `false`.

---

### `security:`

Contrôle le système de sécurité VEAF. **La sécurité est active par défaut** (`veaf.SecurityDisabled = false` dans `veaf.lua`) : sans bloc `security:`, rien n'est émis et les commandes sensibles exigent un niveau de pilote ou un mot de passe. `disabled: true` la coupe pour toute la mission.

```yaml
security:
  disabled: false                   # false = un mot de passe est requis
  password_hashes:                  # hashes SHA-1 donnant l'accès joueur/JTF
    - "2a4efd2397e081bcacb82b3e447c584c65cc83ee"
  password_mm_hashes:               # hashes SHA-1 donnant l'accès Mission Master
    - "99685b3c7cb1fb08a829fc97d4a8564fc5f9435a"
```

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| `disabled` | booléen | `false` | Non | `true` = aucun mot de passe requis |
| `password_hashes` | string[] | *(hashes publics VEAF)* | Non | Hashes **SHA-1** donnant l'accès joueur. Émis aux niveaux **L1 et L9**, pour que le mot de passe ouvre l'authentification par marqueur et les spawns sensibles, pas seulement les contrôles L9. Ils **remplacent** les hashes publics livrés dans `veafSecurity.lua` (niveaux L0 et L1), qui ne marchent plus sur cette mission. Aucun mot de passe ne donne alors le niveau ADMIN (L0) : il vient du niveau du pilote dans `veaf-pilots.txt` |
| `password_mm_hashes` | string[] | `[]` | Non | Hashes **SHA-1** donnant l'accès Mission Master (table dédiée, sans cascade de niveaux) |

> **SHA-1, pas SHA-256.** `veafSecurity._checkPassword` hashe ce que tape le joueur avec
> `sha1.hex(password)` puis cherche le résultat dans la table : un hash SHA-256 ne correspondra
> donc jamais et le mot de passe ne fonctionnera **jamais**, en silence.
>
> Pour en générer un : `echo -n "votremotdepasse" | sha1sum` (Linux/macOS), ou
> `python -c "import hashlib,sys; print(hashlib.sha1(sys.argv[1].encode()).hexdigest())" votremotdepasse`.

---

### `settings:`

Paires clé-valeur arbitraires injectées dans la mission sous forme `veaf.config.CLÉ = valeur`. Elles servent à passer des constantes spécifiques à la mission aux scripts Lua.

```yaml
settings:
  MON_FLAG_MISSION: 42
  ACTIVER_CONVOI: true
  PHASE_MISSION: "alpha"
```

Chaque clé devient `veaf.config.MON_FLAG_MISSION = 42` dans le `veaf-config.lua` généré.

---

### `module_settings:` {#module-settings}

Réglages scalaires posés **directement sur la table d'un module VEAF**, écrits tels quels dans le `veaf-config.lua` généré. Là où `settings:` ne sait écrire que `veaf.config.CLÉ`, cette section vise n'importe quelle table VEAF.

```yaml
module_settings:
  veafSkynet.DelayForStartup: 150     # temporisation de démarrage de l'IADS
  veafSkynet.DynamicSpawn: true
  veafRadio.RadioMenuName: "BFR"      # nom du menu radio racine, visible par les joueurs
  veaf.DEFAULT_GROUND_SPEED_KPH: 25
```

Chaque entrée devient l'affectation Lua correspondante, ici `veafSkynet.DelayForStartup = 150`.

| Champ | Type | Défaut | Requis | Description |
|-------|------|--------|--------|-------------|
| *(clé)* | string | — | — | La cible Lua complète, `veafXxx.Champ`. Une clé qui ne commence pas par `veaf` est **refusée à la génération** : cette section est un chemin de migration pour les réglages VEAF, pas un moyen d'écrire n'importe où dans le runtime |
| *(valeur)* | booléen \| nombre \| string | — | — | Un scalaire. Les tables et les fonctions ne sont pas exprimables ici |

> **Un champ documenté l'emporte sur un reliquat de migration.** Si un réglage a désormais son propre
> champ dans `mission.yaml` **et** qu'une entrée de `module_settings:` vise la même variable Lua,
> c'est le **champ documenté** qui s'applique : l'entrée `module_settings:` est ignorée, et le build
> vous le dit en nommant les deux. Cette section est un chemin de migration, pas une surcharge
> permanente — retirez la ligne devenue inutile.
>
> Aujourd'hui, un seul réglage est dans ce cas : `veaf.HideNamesFromSpawnedGroups`, remplacé par
> `mission.hide_names_from_spawned_groups`.

> **D'où ça vient.** `convert-v5` remplit cette section automatiquement : en v5, la moitié de ces
> réglages n'arrivaient ni dans `mission.yaml` ni dans le Lua généré, et rien ne le signalait.
> Ce que la conversion ne sait toujours pas porter — une table, une fonction — est désormais listé
> en commentaire dans le `mission-script.lua` généré, sous « Settings NOT migrated ».

---

### Modules tiers : `SKYNET` / `CTLD` / `CSAR` (sous `modules:`) {#third-party-modules}

> **Changement v6 (rupture)** : les sections `external_modules:` et `qra:` n'existent plus. Toute leur configuration vit désormais sous le bloc `modules:`, source unique de vérité. Voir [ADR 0001](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0001-modules-single-source-of-truth.md).

Skynet IADS, CTLD et CSAR se configurent comme n'importe quel module, directement sous `modules:` :

```yaml
modules:
  SKYNET:
    enabled: true
    include_red_in_radio: false      # ajouter l'état IADS ROUGE au menu F10
    debug_red: false                 # debug Skynet verbeux pour ROUGE
    include_blue_in_radio: false     # ajouter l'état IADS BLEU au menu F10
    debug_blue: false                # debug Skynet verbeux pour BLEU
  CTLD: true                         # configuré dans ctld-config.yaml, pas ici
  CSAR:
    enabled: true
    settings:                        # paires csar.xxx = valeur
      enableAllslots: true
```

#### Champs de `modules.SKYNET`

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `enabled` | booléen | `true` si le bloc est présent | Activer l'intégration Skynet IADS. Un bloc `SKYNET:` sans `enabled` est activé ; `SKYNET: false` ou `enabled: false` le coupe |
| `include_red_in_radio` | booléen | `false` | Ajouter l'état IADS ROUGE au menu radio F10 |
| `debug_red` | booléen | `false` | Activer le debug Skynet verbeux pour la coalition ROUGE |
| `include_blue_in_radio` | booléen | `false` | Ajouter l'état IADS BLEU au menu radio F10 |
| `debug_blue` | booléen | `false` | Activer le debug Skynet verbeux pour la coalition BLEU |
| `dynamic_spawn` | booléen | `false` | Intégrer au réseau IADS les groupes de défense aérienne spawnés en cours de mission. `campaign next` l'écrit pour une mission de campagne |
| `spotter_network` | booléen | `false` | Réseau de guetteurs : les unités au sol voient les avions et relaient le contact |
| `spotter_radio_range_km` | nombre | `20` | Portée d'un relais radio, en kilomètres |
| `spotter_propagation_speed_kmh` | nombre | `3600` | Vitesse de l'alerte sur le réseau, en km/h (période d'un bond = portée ÷ vitesse) |
| `spotter_view` | `"off"` \| `"on"` \| `"radio"` | `"off"` | Vue carte F10 du réseau de guetteurs ; `"radio"` pose l'interrupteur dans le menu F10. Mettre entre guillemets : YAML lit un `on`/`off` nu comme un booléen |
| `last_line_of_defence` | booléen | `true` | Un site éteint garde un rayon court et s'y allume seul — voir [Dernière ligne de défense](mission-maker/scripts/veafSkynetIadsHelper.md#last-line-of-defence) |
| `last_line_of_defence_min_radius_km` | nombre | `10` | Borne basse de ce rayon, en kilomètres |
| `last_line_of_defence_max_radius_km` | nombre | `15` | Borne haute de ce rayon, en kilomètres |
| `last_line_of_defence_persistence_s` | nombre | `45` | Durée pendant laquelle le site reste allumé après le dernier passage, en secondes |
| `coverage_refresh_interval_s` | nombre | `10` | Intervalle entre deux balayages du graphe de couverture, en secondes (`0` = jamais) |
| `setup_warnings_on_screen` | booléen | `false` | Afficher à l'écran de tous les joueurs les avertissements de mise en place de Skynet. Ils vont toujours dans `dcs.log` |

#### Champs de `modules.CSAR`

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `enabled` | booléen | `true` si le bloc est présent | Activer l'intégration CSAR. Un bloc `CSAR:` sans `enabled` est activé ; `CSAR: false` ou `enabled: false` le coupe |
| `settings` | dictionnaire | — | Paires `csar.xxx` (ex: `enableAllslots: true`) |

VEAF génère les affectations `csar.xxx = value` et l'appel `csar.initialize()` dans `veaf-config.lua`. À la conversion `convert-v5`, ces réglages sont extraits automatiquement de `missionConfig.lua`. Pour les réglages complexes comme `aircraftType` (table par appareil), continuez d'utiliser le motif de callback Lua dans `mission-script.lua`.

#### `modules.CTLD` : un interrupteur, quelques clés VEAF, pas de `settings:`

CTLD 2 se configure **hors de `mission.yaml`**, dans un fichier `ctld-config.yaml` placé à côté et édité avec `ctld-tools.exe`. Un bloc `settings:` sous `CTLD` est **refusé par `validate`** : il n'était plus lu, et le laisser passer en silence est précisément le défaut que ce changement supprime. En dehors de l'interrupteur, `mission.yaml` ne porte que des clés lues par **VEAF au runtime**, jamais par le moteur CTLD :

- `manage_logistics` (booléen, défaut `true`) — quand elle est active, le build **ajoute** les porte-avions et dépôts de munitions FARP que VEAF a toujours reconnus aux listes `logisticUnitTypes` / `troopZoneShipTypes` de votre `ctld-config.yaml` ; il ajoute, il ne remplace pas.
- `manage_airbase_logistics` (booléen, défaut `true`) — VEAF enregistre **chaque aérodrome de la carte** comme zone logistique CTLD et la tient à jour (deux classes, deux minutes d'occupation au sol pour un terrain neutre ou capturé). À `false`, rien n'est enregistré et le journal dit que la fonctionnalité a été explicitement désactivée.
- `airbase_logistics_radius` (nombre supérieur à 0, défaut `250`) — rayon, en mètres, de la zone logistique et du cercle vert dessinés autour de chaque aérodrome. Une seule valeur pour tous les terrains : à régler sur le plus grand terrain d'où partent les transports (1 100 m pour une grande base comme Ramstein, mesuré le 2026-10-03).
- `airbase_occupation_radius` (nombre supérieur à 0, défaut `2000`) — rayon, en mètres, sondé autour de l'aérodrome pour l'occupation au sol.
- `airbase_logistics_tick` (nombre supérieur à 0, défaut `30`) — période de réévaluation, en secondes.

```yaml
modules:
  CTLD:
    enabled: true
    manage_logistics: true
    manage_airbase_logistics: true   # défaut
    # airbase_logistics_radius: 250
    # airbase_occupation_radius: 2000
    # airbase_logistics_tick: 30
```

Voir [Intégration CTLD et CSAR](mission-maker/GUIDE.md#ctld-and-csar-integration) — dont [où récupérer `ctld-tools`](mission-maker/GUIDE.md#getting-ctld-tools), qui n'est pas livré avec VEAF MCT, [les FARP posées dans l'éditeur](mission-maker/GUIDE.md#ctld-manage-logistics), et [les aérodromes devenus zones logistiques](mission-maker/GUIDE.md#ctld-airbase-logistics).

> **Sons.** CTLD et CSAR jouent leurs sons par nom de fichier au runtime (`beacon.ogg`, `beaconsilent.ogg`, `radiobeep.ogg`, `CSAR.ogg`). Quand CTLD ou CSAR est activé, le build injecte automatiquement les sons requis qu'il embarque (`src/scripts/community/sounds/`) dans le `l10n/DEFAULT/` de la mission, sans écraser un son déjà fourni par votre mission. Un son requis qui n'est fourni ni par les outils ni par votre mission est signalé par un avertissement de build — ajoutez-le dans `src/mission/l10n/DEFAULT/`.
>
> Le build **déclare** ensuite chaque son de la mission dans le `mapResource`, via un déclencheur « Declare mission sounds » qui le joue vers un pays qu'aucune coalition n'utilise — donc inaudible. Sans cette déclaration, l'éditeur de mission DCS considère ces fichiers comme orphelins (il ne peut pas savoir qu'un script les joue par leur nom) et **les supprime dès que vous enregistrez la mission dans l'éditeur**, sans le moindre message.

---

### `veaf_tools:`

Contrainte de compatibilité de version pour `veaf-tools-updater.exe`. L'outil de mise à jour ignore les versions qui ne correspondent pas.

```yaml
veaf_tools:
  version: "6"          # accepter tout 6.x.x
```

| Format | Exemple | Signification |
|--------|---------|--------------|
| Majeur uniquement | `"6"` | Tout `6.x.x` |
| Majeur.Mineur | `"6.1"` | Tout `6.1.x` |
| Exact | `"6.1.3"` | Exactement `6.1.3` |
| Compatible | `"^6.1.3"` | `>=6.1.3, <7.0.0` |
| Approximatif | `"~6.1.3"` | `>=6.1.3, <6.2.0` |

---

### `modules:` {#modules}

Le bloc unifié `modules:` permet d'activer, de désactiver ou de configurer chaque module Lua VEAF **et** chaque script communautaire au même endroit. Un module VEAF absent de `modules:` n'est pas démarré, sauf les modules d'infrastructure obligatoires et ceux qu'un module listé requiert : le build ajoute ces derniers lui-même, avec un avertissement.

> **Note de migration.** `modules:` remplace les anciennes clés `lua_modules:` + `community_scripts:`. Les clés héritées fonctionnent toujours mais émettent un avertissement de dépréciation au build. `enabled:` remplace l'ancienne clé `enable:`.

Chaque entrée peut prendre **trois formes** :

```yaml
modules:
  # 1. Raccourci — activer un module optionnel avec ses réglages par défaut :
  RADIO: true

  # 2. Bloc — activer et configurer :
  SPAWN:
    enabled: true
    logLevel: debug           # surcharge optionnelle du niveau de log par module
    init:
      help_menus: true

  # 3. Null nu — module d'infrastructure obligatoire, configuration seule :
  UNITS:
    logLevel: debug
```

> **Les modules d'infrastructure sont toujours actifs.**
> `UNITS`, `TIME`, `CACHE`, `EVENTS`, `MARKERS` et `COMMANDS` sont obligatoires et toujours chargés. Ne définissez **pas** `enabled:` dessus — c'est une erreur de build. Ils peuvent toutefois apparaître dans `modules:` pour configurer d'autres champs comme `logLevel`.

**Champs communs (tous les modules) :**

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `enabled` | booléen | `true` | Activer ou désactiver ce module *(modules optionnels uniquement — interdit sur les modules d'infrastructure)* |
| `logLevel` | string | *(global)* | Surcharger le niveau de log pour ce module uniquement |
| `initialized_by_mission` | booléen | `false` | `true` : le script du module est chargé et sa configuration appliquée, mais le build n'appelle pas son `initialize()` — vos propres scripts le font. Pour une mission qui démarre elle-même un module (sinon il est initialisé deux fois) ; accepté aussi sous `SKYNET`, `CTLD` et `CSAR`, pour qui `false` retirerait le script. Voir [Porter une mission à couche de scripts maison](mission-maker/custom-script-layer.md#initialized-by-mission) |

Les champs supplémentaires `init:` ou de données sont spécifiques à chaque module — voir la page de documentation de chaque module.

**Champs `init:` du module `RADIO` :**

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `help_menus` | booléen | `false` | `true` affiche les entrées "Aide" intégrées dans les menus radio ; transmis inversé au `skipHelpMenus` de `veafRadio.initialize` |
| `create_menus` | booléen | `true` | `false` ne construit **aucun menu F10 VEAF** (`dontCreateMenus`). Combiné à `security:`, c'est ainsi qu'une mission publique garde les commandes VEAF accessibles uniquement via des marqueurs protégés par mot de passe. Omettez la clé pour conserver le comportement actuel |

```yaml
modules:
  RADIO:
    enabled: true
    init:
      create_menus: false       # pas de menu radio VEAF ; commandes via marqueurs
```

**Champs `init:` du module `CARRIER` :**

| Champ | Type | Défaut | Description |
|-------|------|--------|-------------|
| `include_carrier_operations_radio` | booléen | `true` | `false` : pas de menu porte-avions au F10 |
| `operations_scheduler` | booléen | `true` | `false` : pas de boucle VEAF des opérations (toutes les 60 s), pour une mission qui pilote ses porte-avions — voir [veafCarrierOperations](mission-maker/scripts/veafCarrierOperations.md) |

**Option de diagnostic du module `RADIO`** (hors `init:`) : `menu_stats: true` écrit dans `dcs.log`, à chaque rafraîchissement, la taille du menu F10 et ce qui a changé. À activer temporairement sur une mission réelle pour surveiller le menu en multijoueur — voir [Surveiller le menu F10](mission-maker/scripts/veafRadio.md#menu-stats).

**Les scripts communautaires** se déclarent dans le même bloc, via leurs IDs (la casse est indifférente : `CTLD:` et `ctld:` sont équivalents). Lorsqu'un script est absent de `modules:`, il garde son état par défaut — inclus pour les scripts *opt-out*, exclu pour les deux *opt-in* (`MIST` et `TUM`, voir plus bas). Mettez un script à `false` pour l'exclure :

Comme ce défaut se lit mal, les fichiers générés (`prepare --template`, `convert-v5`) et le `mission.yaml` livré écrivent **toujours** les quatre scripts *opt-out* (`STTS`, `CTLD`, `CSAR`, `SKYNET`), à `true` ou à `false` : l'état d'un script communautaire ne se déduit jamais d'un silence.

```yaml
modules:
  CTLD: true
  CSAR: true
  SKYNET: false               # exclu de cette mission
```

| ID communautaire | Script |
|----|--------|
| `MIST` | MIST (Mission Scripting Tools) — **opt-in**, et activé tout seul si l'un de vos scripts appelle `mist.` |
| `STTS` | DCS-SimpleTextToSpeech |
| `CTLD` | CTLD (Combat Transport & Logistics Dispatcher) |
| `CSAR` | CSAR (Combat Search and Rescue) |
| `SKYNET` | Skynet IADS |
| `TUM` | The Universal Mission (TUM) |

> Un identifiant inconnu dans `modules:` est une **erreur bloquante** : le build s'arrête avec un message indiquant la clé fautive.
>
> Deux identifiants retirés font exception : `AIEN` (retiré en 6.44.0) et `HERCULES` (retiré en 6.18.0).
> Une ligne qui les porte encore n'arrête pas le build : `validate` et le build l'ignorent avec un avertissement, et vous pouvez la supprimer.

> **`MIST` — opt-in, et injecté seulement si quelque chose en a besoin.** MiST était injecté dans
> **toutes** les missions, parce que les scripts VEAF s'en servaient partout. Ils ne l'appellent plus
> du tout : il est donc **éteint par défaut**, et les 336 Ko qu'il pèse ne partent plus dans votre
> `.miz`. Avant l'empaquetage, le build parcourt vos propres `src/scripts/*.lua` ; si l'un d'eux
> appelle `mist.`, MiST est injecté et le log du build nomme le fichier qui l'a réclamé. Un
> `MIST: false` ne l'emporte **pas** sur cette détection — un script qui appelle MiST reçoit MiST,
> sans quoi il casserait en vol. Ne mettez `MIST: true` que si quelque chose atteint MiST
> indirectement, ce que la détection ne peut pas voir (via `_G["mist"]`, ou depuis un script chargé
> par un autre script). Une ligne `MIST:` sans valeur héritée d'un ancien `mission.yaml` se lit
> désormais « désactivé », ce qui est la bonne réponse pour presque toutes les missions. Voir
> [MiST : injecté seulement si vous en avez besoin](mission-maker/GUIDE.md#mist-injection).

> **`TUM` (The Universal Mission) — prérequis de mission.** TUM est un générateur de mission PvE autonome (script communautaire tiers) qui prend le contrôle de toute la carte à l'initialisation : il rend tous les aérodromes neutres, puis attribue les zones et aérodromes aux camps d'après les **zones de déclencheur** (*trigger zones*) de l'éditeur de mission. Si vous activez `TUM: true` sur une mission qui n'a pas été conçue pour TUM, le script s'interrompt au démarrage avec une erreur du type :
>
> `Coalition red has no territory zones and/or controls no airfields. Please add zone with a name starting with REDFOR…`
>
> Ce n'est **pas un bug VEAF** : c'est un prérequis de conception de TUM. Pour l'utiliser, créez dans l'éditeur de mission une zone dont le nom commence par `BLUFOR` et une autre commençant par `REDFOR`, chacune contenant **au moins un aérodrome**, plus au moins une autre zone de mission. N'activez `TUM` que pour une mission de type TUM.
>
> **Opt-in (comme `MIST`, contrairement aux autres scripts communautaires).** TUM est **désactivé par défaut** : une mission standard, une mission fraîchement convertie depuis la v5, ou un bloc `modules:` qui ne mentionne pas `TUM` le laissent **éteint**. Seul un `TUM: true` explicite l'active. `MIST` est opt-in lui aussi, pour une autre raison (voir la note ci-dessus) ; les autres scripts communautaires sont *opt-out* (actifs sauf si vous les passez à `false`). Quand `TUM: true`, le build appelle automatiquement `TUM.initialize()` au démarrage — vous n'avez rien à ajouter dans `mission-script.lua`.

**IDs de modules VEAF :**

| ID | Module | Page doc |
|----|--------|----------|
| `RADIO` | veafRadio | [veafRadio](mission-maker/scripts/veafRadio.md) |
| `SHORTCUTS` | veafShortcuts | [veafShortcuts](mission-maker/scripts/veafShortcuts.md) |
| `NAMEDPOINTS` | veafNamedPoints | [veafNamedPoints](mission-maker/scripts/veafNamedPoints.md) |
| `ASSETS` | veafAssets | [veafAssets](mission-maker/scripts/veafAssets.md) |
| `CARRIER` | veafCarrierOperations | [veafCarrierOperations](mission-maker/scripts/veafCarrierOperations.md) |
| `ASSIST` | veafAssist | [veafAssist](mission-maker/scripts/veafAssist.md) |
| `SANCTUARY` | veafSanctuary | [veafSanctuary](mission-maker/scripts/veafSanctuary.md) |
| `COMBATZONE` | veafCombatZone | [veafCombatZone](mission-maker/scripts/veafCombatZone.md) |
| `AIRWAVES` | veafAirWaves | [veafAirWaves](mission-maker/scripts/veafAirWaves.md) |
| `QRA` | veafQraManager | [veafQraManager](mission-maker/scripts/veafQraManager.md) |
| `CASMISSION` | veafCasMission | [veafCasMission](mission-maker/scripts/veafCasMission.md) |
| `SUPPORT` | veafSupport | [veafSupport](mission-maker/scripts/veafSupport.md) |
| `COMBATLOG` | veafCombatLog | [veafCombatLog](mission-maker/scripts/veafCombatLog.md) |
| `CAMPAIGN` | veafCampaign | [veafCampaign](mission-maker/scripts/veafCampaign.md) |
| `COMBATMISSION` | veafCombatMission | [veafCombatMission](mission-maker/scripts/veafCombatMission.md) |
| `SPAWN` | veafSpawn | [veafSpawn](mission-maker/scripts/veafSpawn.md) |
| `MOVE` | veafMove | [veafMove](mission-maker/scripts/veafMove.md) |
| `SECURITY` | veafSecurity | [veafSecurity](mission-maker/scripts/veafSecurity.md) |
| `GRASS` | veafGrass | [veafGrass](mission-maker/scripts/veafGrass.md) |
| `WEATHER` | veafWeather | [veafWeather](mission-maker/scripts/veafWeather.md) |
| `INTERPRETER` | veafInterpreter | [veafInterpreter](mission-maker/scripts/veafInterpreter.md) |
| `MISSILEGUARDIAN` | veafMissileGuardian | [veafMissileGuardian](mission-maker/scripts/veafMissileGuardian.md) |
| `TRANSPORTMISSION` | veafTransportMission | [veafTransportMission](mission-maker/scripts/veafTransportMission.md) |
| `AIRBASES` | veafAirbases | [veafAirbases](mission-maker/scripts/veafAirbases.md) |
| `GROUNDAI` | veafGroundAI | [veafGroundAI](mission-maker/scripts/veafGroundAI.md) |
| `REMOTE` | veafRemote | [veafRemote](mission-maker/scripts/veafRemote.md) |
| `SKYNET_MONITOR` | veafSkynetMonitor | — |
| `I18N` | veafI18n | [veafI18n](mission-maker/scripts/veafI18n.md) |

Les clés propres à un module sont décrites sur sa page. Deux exemples souvent cherchés ici : `WEATHER.welcomeBrief` coupe le message d'accueil à la prise de slot ([Accueil à la prise de slot](mission-maker/scripts/veafWeather.md#welcome-brief)) ; le `radio_menu_coalition` d'une zone de combat choisit le camp à qui son menu F10 est proposé ([À qui le menu F10 est-il proposé ?](mission-maker/scripts/veafCombatZone.md#f10-menu-audience)).

---

### `modules.RADIO.user_menus` — menus radio F10 en YAML {#radio-user-menus}

Depuis l'ADR 0011, un créateur de mission peut déclarer un menu radio F10 personnalisé (notamment pour le Mission Master) **entièrement en YAML**, sans écrire de Lua, sous `modules.RADIO.user_menus`.

```yaml
modules:
  RADIO:
    user_menus:
      restrict_to_group: "MM Ctrl"   # optionnel : nom d'un groupe DCS ; menu réservé à ce groupe. Absent = global.
      tree:
        - menu: "Contrôle QRA"
          items:
            - { command: "Démarrer QRA Nord", action: qra.start, qra: "QRA-Nord" }
            - { command: "Arrêter QRA Nord",  action: qra.stop,  qra: "QRA-Nord" }
        - { command: "Message global", action: message, text: "La mission commence !" }
        - { command: "Fonction custom", action: lua, function: "maMission.demarrerTout", args: ["alpha", 3] }
```

Chaque nœud de `tree` est soit un sous-menu (`{ menu: "...", items: [...] }`, récursif) soit une commande (`{ command: "...", action: <verbe>, <clés> }`). Le vocabulaire d'actions est fermé (`qra.start`/`qra.stop`, `airwave.start`/`airwave.stop`/`airwave.reset`, `flag.on`/`flag.off`/`flag.set`/`flag.increment`/`flag.decrement`, `message`, `lua`). Une action `lua` référence une fonction définie dans `mission-script.lua` : si la fonction est absente, le build échoue.

Voir le schéma complet, le tableau des actions et un exemple détaillé dans [veafRadio → Menus radio en YAML](mission-maker/scripts/veafRadio.md#radio-menus-in-yaml).

---

### `modules.CAMPAIGN` — mission d'une campagne {#campaign-module}

Activé et rempli par `veaf-tools campaign next`, jamais à la main : il fait de la mission un épisode d'une [campagne multi-missions](mission-maker/CAMPAIGN.md).

```yaml
modules:
  CAMPAIGN:
    enable: true
    data_file: src/campaign-data.yaml
```

| Clé | Rôle |
|---|---|
| `data_file` | le fichier, relatif au dossier de mission, dont le build fait la table `veafCampaign.data` (zones, garnisons, réserves, décor détruit) ; lu au build, jamais transmis au runtime tel quel |

---

### `modules.QRA`, `cap_missions:`, `combat_missions:` {#qra-and-combat-missions}

Les définitions QRA vivent sous `modules.QRA` (`silence_all` + `definitions:`). Les sections `cap_missions:` / `combat_missions:` restent de premier niveau ; elles appartiennent au module `COMBATMISSION`. Toutes nécessitent les modules correspondants activés dans `modules:`.

Voir les pages respectives pour le schéma complet :
- [`modules.QRA`](mission-maker/scripts/veafQraManager.md#configuration-missionyaml) — définitions Quick Reaction Alert
- [`cap_missions:` et `combat_missions:`](mission-maker/scripts/veafCombatMission.md#configuration-missionyaml) — définitions de missions CAP et de combat

> **Raccourci menu radio (QRA / AirWaves).** Une définition QRA (`modules.QRA.definitions[]`) ou une zone AirWave (`modules.AIRWAVES.airwave_zones[]`) accepte `radio_menu: true` (et l'option `radio_menu_restrict_to_group: "<groupe DCS>"`) pour générer automatiquement un sous-menu F10 de contrôle (démarrer/arrêter, plus réinitialiser pour AirWaves). Voir [veafQraManager](mission-maker/scripts/veafQraManager.md#configuration-missionyaml) et [veafAirWaves](mission-maker/scripts/veafAirWaves.md#configuration-missionyaml).

---

### `community_scripts:` *(hérité)* {#community-scripts}

> **Déprécié.** Les scripts communautaires se configurent désormais dans le bloc unifié [`modules:`](#modules) via leurs IDs en majuscules (ex. `CTLD: true`). La section séparée `community_scripts:` fonctionne toujours mais émet un avertissement de dépréciation. Voir [`modules:`](#modules) pour la syntaxe actuelle et la liste des IDs communautaires.

---

### `custom_scripts:` {#custom-scripts}

Déclare les scripts Lua custom présents dans `src/scripts/` qui ne font pas partie du jeu standard VEAF v6.  
Un script déclaré ici est inclus dans le `.miz` **sans** déclencher de warning. `validate` et le build vérifient qu'il est du Lua 5.1 valide : DCS refuserait sinon le fichier entier, sans rien afficher. Par défaut, un trigger DCS de chargement est généré automatiquement pour lui ; positionner `generate_load_trigger: false` désactive ce trigger (utile quand le script est chargé manuellement depuis `mission-script.lua`).

| Champ | Type | Défaut | Description |
|-------|------|---------|-------------|
| `generate_load_trigger` | `bool` | `true` | Défaut global : générer un trigger DCS pour tous les scripts de la liste |
| `scripts[].path` | `string` | *(requis)* | Chemin vers le fichier, relatif au dossier de mission (ex : `src/scripts/FgMission.lua`) |
| `scripts[].generate_load_trigger` | `bool` | *(défaut global)* | Surcharge par script ; si absent, le défaut global s'applique |
| `scripts[].delay_seconds` | `number` | *(aucun)* | Charge ce script **après** ce délai (en secondes) au lieu du chargement groupé. Voir ci-dessous |

**Comportement de chargement**

- `generate_load_trigger: true` (défaut) → le script est chargé au démarrage de la mission, dans les **deux** modes de chargement : en build **statique** il est embarqué dans le `.miz` et chargé par le trigger VEAF de chargement des scripts de mission ; en build **dynamique** il est chargé depuis le disque par le `veafDynamicConfig.lua` généré. Le même flag pilote les deux modes — il n'y a pas de flag par mode.
- `generate_load_trigger: false` → le script est tout de même injecté dans le `.miz` mais **aucun** chargement n'est généré dans l'un ou l'autre mode ; c'est `mission-script.lua` (ou un autre script) qui doit le charger via `dofile`.

**Ordre de chargement** : les scripts de mission se chargent toujours dans l'ordre `veaf-config.lua` → `mission-script.lua` → vos `custom_scripts` (dans l'ordre de déclaration). Un script custom peut donc compter sur la config VEAF et sur `mission-script.lua` déjà chargés.

> Exemple : [charger dcs-hotload](developer/hotload.md) avec un script custom, pour exécuter du Lua dans la mission qui tourne.

```yaml
custom_scripts:
  generate_load_trigger: true       # défaut global pour tous les scripts ci-dessous
  scripts:
    - path: src/scripts/FgMission.lua
    - path: src/scripts/FgTools.lua
      generate_load_trigger: false  # chargé manuellement depuis mission-script.lua
```

> Tout fichier `.lua` présent dans `src/scripts/` mais **absent** de cette section (et ne faisant pas partie des fichiers standards) déclenche un warning au build avec un rappel pour le déclarer ici.

**Charger un script après un délai : `delay_seconds`**

Par défaut, tous les scripts de mission sont chargés d'un bloc au démarrage. Certains scripts ont besoin
qu'un délai s'écoule avant de démarrer — typiquement parce qu'ils **inventorient le monde une seule
fois** et doivent laisser aux scripts précédents le temps de créer leurs unités. C'est le cas d'AIEN dans
Foothold, chargé 12 secondes après les autres.

```yaml
custom_scripts:
  scripts:
    - path: src/scripts/Moose.lua
    - path: src/scripts/zoneCommander.lua
    - path: src/scripts/AIEN.lua
      delay_seconds: 12          # son propre déclencheur, 12 s après le début
```

- **Absent** (le défaut) → chargement groupé, exactement comme avant.
- **Présent** → le script quitte le déclencheur commun pour un déclencheur `triggerOnce` qui lui est
  propre, conditionné à `c_time_after`. Les scripts partageant le **même** délai partagent un
  déclencheur, dans leur ordre de déclaration.
- Le délai doit être **strictement positif**. Une valeur nulle, négative ou non numérique est refusée
  avec un avertissement au build, et le script est alors chargé dans le déclencheur commun — il n'est
  jamais perdu.

> **C'est le délai qui décide de l'ordre, pas la position dans la liste.** Un script à `delay_seconds: 12`
> se charge après **tous** les scripts sans délai, où qu'il soit écrit. Si un script différé est déclaré
> avant un script non différé, le build vous avertit — la liste se lit alors dans un ordre différent de
> celui d'exécution.

Le comportement est **le même en build dynamique** : `veafDynamicConfig.lua` planifie le chargement au
lieu de le faire immédiatement. `generate_load_trigger` pilotant les deux modes, un délai ne pouvait pas
n'exister que dans l'un des deux.

`convert-other` **détecte** ces délais dans la mission d'origine et écrit `delay_seconds:` tout seul :
une mission adoptée reproduit donc l'étalement de l'amont sans que vous ayez à le remarquer.

**Un script dans une seule variante (ex. un script de debug réservé au mode dynamique)**

`generate_load_trigger` est un flag unique — il ne distingue pas statique et dynamique. Pour charger un script dans une seule variante (un utilitaire de debug que vous voulez **uniquement** dans votre build dynamique local de dev, jamais dans la distribution statique), utilisez un [profil de build](#profiles) plutôt qu'un flag par script :

```yaml
custom_scripts:
  scripts:
    - path: src/scripts/FgMission.lua   # toujours chargé (les deux variantes)
    - path: src/scripts/FgDebug.lua
      generate_load_trigger: false     # déclaré, mais pas chargé par le build par défaut

profiles:
  DEV:
    custom_scripts:
      scripts:
        - path: src/scripts/FgMission.lua    # ⚠️ doit répéter les scripts de base
        - path: src/scripts/FgDebug.lua      # sans le flag : chargé en DEV
```

Construisez la variante dev avec `veaf-tools mission build --profile DEV` (elle charge `FgMission.lua` + `FgDebug.lua`) ; le build par défaut ne charge que `FgMission.lua`.

> ⚠️ **Déclarer le script dans le profil seulement ne suffit pas** : un fichier `.lua` de `src/scripts/` que `custom_scripts:` ne déclare pas est chargé quand même, avec un warning au build. C'est pourquoi la base déclare `FgDebug.lua` avec `generate_load_trigger: false`. Le build par défaut l'embarque quand même dans le `.miz`, mais ne le charge dans aucun des deux modes.

> ⚠️ **Piège** : le deep-merge des profils **remplace les listes, il ne les concatène pas** (voir [`profiles:`](#profiles)). Le `custom_scripts.scripts` du profil doit donc **répéter** les scripts de base et ajouter celui qui est propre à la variante — sinon les scripts de base sont perdus dans ce profil.

---

### `pipeline:` {#pipeline}

Contrôle les étapes optionnelles du pipeline de build. Voir la [Référence Pipeline](PIPELINE_REFERENCE.md) pour le schéma complet des fichiers de configuration de chaque étape.

Chaque étape accepte soit une valeur **scalaire** (`true`/`false` pour activer ou ignorer l'étape), soit un **mapping** d'options détaillées.

```yaml
pipeline:
  presets: false
  waypoints: true
  spawnable_aircrafts:
    file: src/my-spawnables.yaml
    mode: replace
  dynamic_slot_templates: false
  weather: false
```

L'étape `presets` accepte, en plus de la forme scalaire, un mapping permettant de conserver l'injection radio tout en supprimant les planchettes (kneeboards) PNG globalement :

```yaml
pipeline:
  presets:
    enabled: true       # défaut true — injecte les préréglages radio ; false = désactive toute l'étape
    kneeboards: false   # défaut true — si false, aucune planchette PNG (KNEEBOARD/<type>/IMAGES/presets[-<coalition>].png) n'est générée
```

Le catalogue livré de l'étape `dynamic_slot_templates` n'injecte que les templates des coalitions qui ont au moins une base à slots dynamiques (une base dont l'entrepôt dit `dynamicSpawn`, ou une coalition que `warehouses.yaml` déclare) : les autres ne serviraient à personne.
Quand le build ne sait pas lire les entrepôts de la mission, il n'écarte rien.
Votre propre fichier, lui, est injecté tel quel.
Une coalition qui prend une base en jeu (capture) a besoin de ses templates dès le départ :

```yaml
pipeline:
  dynamic_slot_templates:
    all_sides: true     # défaut false — garde les templates des deux coalitions
```

L'étape `waypoints` accepte le même genre de mapping, pour l'injection automatique du bullseye de la
mission (voir [Le bullseye, injecté tout seul](mission-maker/GUIDE.md#automatic-bullseye)) :

```yaml
pipeline:
  waypoints:
    enabled: true       # défaut true — injecte les plans de vol ; false = désactive toute l'étape
    bullseye: false     # défaut true — si false, aucun waypoint BULLSEYE n'est ajouté automatiquement
```

---

### `build:` {#build}

Contrôle la façon dont `veaf-tools mission build` résout le bundle de scripts VEAF.
Ces paramètres sont normalement définis via la CLI (`--dev-mode`, `--scripts-path`) puis persistés automatiquement.

| Champ | Type | Défaut | Description |
|-------|------|---------|-------------|
| `dev_mode` | `bool` | `false` | Si `true`, les scripts sont chargés depuis `<scripts_path>/build/veaf-scripts.lua` au lieu de la copie publiée |
| `scripts_path` | `string` | *(config utilisateur)* | Chemin vers un clone local de VEAF-Mission-Creation-Tools ; requis quand `dev_mode: true` |
| `dynamic_loading` | `bool` | `false` | Si `true`, les scripts VEAF **et** de mission sont chargés depuis le disque au runtime (mode dynamique, dev/test) au lieu d'être embarqués dans le `.miz`. Surchargeable par profil. CLI : `--dynamic-mode` / `--no-dynamic-mode` (prioritaire) |

Ordre de résolution de `scripts_path` (premier trouvé appliqué) :
1. Option CLI `--scripts-path <chemin>`
2. `mission.yaml build.scripts_path`
3. `~/veafmct.yaml scripts_path`

`dynamic_loading` se résout : `--dynamic-mode`/`--no-dynamic-mode` (CLI) > `build.dynamic_loading` (surchargé par profil) > `false`.

**Chargement dynamique — DEV vs PROD.** Quand `dynamic_loading: true`, les scripts sont chargés depuis le disque au runtime (donc non exposés dans le `.miz`/`.trk`) :

- **DEV** (`dev_mode: true`) — `scripts_path` doit pointer vers un clone de VEAF-Mission-Creation-Tools ; le framework charge les `veaf/*.lua` **individuels** via `VeafDynamicLoader.lua` (éditer et retester sans rebuild).
- **PROD** (`dev_mode: false`) — le framework charge le **bundle** concaténé `veaf/veaf-scripts.lua` depuis `scripts_path` (défaut `<mission>/published`, installé par l'updater).

Dans les **deux** modes, les scripts de mission — y compris vos `custom_scripts:` — sont chargés depuis le disque via un `src/scripts/veafDynamicConfig.lua` **généré** (ne pas l'éditer à la main ; déclarez vos scripts dans `custom_scripts:`). Le build échoue avec une erreur claire si le loader framework est absent sous `scripts_path`.

```yaml
build:
  dev_mode: true
  scripts_path: C:/dev/VEAF-Mission-Creation-Tools
  dynamic_loading: false

profiles:
  test:
    build:
      dynamic_loading: true   # chargement dynamique pour le profil de test
```

> Voir la section [Mode développeur](developer/GUIDE.md#developer-mode) du Guide du développeur pour le workflow complet.

---

### `profiles:` {#profiles}

Profils de build nommés. Chaque profil est un ensemble de surcharges qui fusionnent en profondeur sur le `mission.yaml` de base lorsque vous passez `--profile <nom>` à `veaf-tools mission build`. Les clés absentes du profil conservent leur valeur de base. Les listes sont remplacées intégralement, pas concaténées. La clé `profiles:` elle-même n'est jamais transmise au générateur Lua ni au pipeline.

| Champ | Type | Description |
|-------|------|-------------|
| `profiles.<nom>` | `dict` | N'importe quelle clé de premier niveau de `mission.yaml` (ex : `global_log_level`, `security`, `pipeline`) |

**Règles de fusion**
- Les dictionnaires imbriqués sont fusionnés récursivement (seules les clés spécifiées sont surchargées).
- Les valeurs scalaires et les listes sont remplacées en totalité ; pour les zones de combat, voir [`zone_edits`](#profile-zone-edits).
- `profiles:` est retiré de la config effective — il n'est jamais passé au générateur Lua ni au pipeline.

```yaml
profiles:
  TEST:
    global_log_level: debug
    security:
      disabled: true
    pipeline:
      weather: false
  SERVER:
    global_log_level: info
    pipeline:
      weather: true
```

Utilisation :

```powershell
.\veaf-tools.exe mission build --profile TEST
.\veaf-tools.exe mission build --profile SERVER
```

> Si le profil nommé n'existe pas dans `mission.yaml`, un avertissement est émis et la config de base est utilisée sans modification.

#### Modifier une zone de combat sans recopier la liste {#profile-zone-edits}

`combat_zones` est une liste : un profil qui la donne la remplace en entier. Pour changer deux zones, un profil donne plutôt `modules.COMBATZONE.zone_edits`, qui associe un `zone_name` (sans tenir compte de la casse) aux clés à poser sur cette entrée.
La clé `"*"` pose ses clés sur **toutes** les entrées ; les modifications nommées passent après elle.
Le reste de chaque entrée est gardé, et `zone_edits` n'est jamais transmis au générateur Lua.
Un nom qu'aucune zone ne porte est signalé au build et ne fait rien.

Exemple : une version entraînement de la mission, sans QRA, deux batteries SAM éteintes au démarrage, toutes les zones en entraînement.

```yaml
profiles:
  TRAINING:
    modules:
      QRA:
        enabled: false
      COMBATZONE:
        zone_edits:
          "*": { training: true }
          SA6Sasa: { active_at_start: false }
          SA11Kiswah: { active_at_start: false }
```

#### Retirer des groupes de l'éditeur {#profile-remove-groups}

Un profil ne change que la configuration, sauf `remove_groups:` : une liste de noms de groupes, exacts ou en motif (`"SA-10 *"`), que le build retire du `.miz` de ce profil — qu'ils soient posés à la main, porteurs d'un `#veafInterpreter`, membres d'une combat zone ou statiques.
Un motif qui ne correspond à aucun groupe est signalé au build.

```yaml
profiles:
  SANS_SA10:
    remove_groups: ["SA-10 *", "EWR Gudauta"]
```

---

### `build_variants:` {#build-variants}

Liste de profils de build à **émettre ensemble** : un seul `veaf-tools mission build` produit alors **un `.miz` par variante** (objectif « moulinette » — typiquement Modern et Cold-War d'un même dossier de mission, la variante n'étant qu'une différence de **config**). Chaque variante construit le pipeline complet avec son profil fusionné (voir [`profiles:`](#profiles)) et son `.miz` est suffixé du nom de variante (`<base>_<VARIANT>.miz`).

| Champ | Type | Description |
|-------|------|-------------|
| `build_variants` | `list[str]` | Noms de profils (déclarés sous `profiles:`) à émettre chacun comme un `.miz` distinct. |

**Règles**
- Sans `build_variants:` (ou liste vide) → un seul `.miz`, comportement inchangé.
- `--profile <nom>` est l'**échappatoire** : il force la construction d'une seule variante (ce profil), suffixée de son nom comme une variante — `build_variants:` est ignoré.
- Les variantes sont construites dans l'ordre déclaré ; chaque nom doit correspondre à un profil de `profiles:` (sinon avertissement + config de base, comme `--profile`).

```yaml
profiles:
  MODERN:
    mission:
      era: MODERN
  COLD_WAR:
    mission:
      era: COLD_WAR

build_variants:
  - MODERN
  - COLD_WAR
```

```powershell
.\veaf-tools.exe mission build          # produit <base>_MODERN.miz ET <base>_COLD_WAR.miz
.\veaf-tools.exe mission build --profile MODERN   # ne produit que la variante MODERN (<base>_MODERN.miz)
```

---

### `training:` {#training}

Les versions d'entraînement par rôle de la mission : avec ce bloc, le build produit aussi `<base>_TRAINING_A2G.miz`, `_TRAINING_CAP`, `_TRAINING_SEAD` et `_TRAINING_ALL`, sur le même cadre et avec le même briefing.
`elements` classe ce que la mission contient (`enemy_cap`, `qra`, `sam_lr`, `a2g_target`, `sam_threat`) ; `randomize` déclare les éléments vagues du briefing, tirés au sort à chaque lancement.
Les règles, les exemples et ce qui est refusé : [Versions d'entraînement par rôle](mission-maker/TRAINING_VERSIONS.md).

- Ne se combine pas avec `build_variants:`.
- `--profile TRAINING_SEAD` ne construit que cette version.

---

## Clés documentées ailleurs {#keys-documented-elsewhere}

Cinq clés de premier niveau sont lues par le build mais expliquées sur la page qui les a
introduites. Elles sont listées ici pour qu'une lecture de cette référence ne les manque pas.

| Clé | Ce qu'elle fait | Page qui la documente |
|-----|-----------------|-----------------------|
| `conversion_profile` | Nomme le profil d'adoption appliqué à une mission tierce (modules imposés, incompatibilités refusées à la validation) | [`convert-other`](mission-maker/CONVERT_OTHER.md) |
| `config_override` | Injecte des valeurs de configuration brutes par-dessus celles que le profil a décidées | [`convert-other`](mission-maker/CONVERT_OTHER.md) |
| `strip_native_triggers` | Liste les triggers de chargement de la mission d'origine à retirer, pour que les scripts VEAF ne soient pas chargés deux fois | [`convert-other`](mission-maker/CONVERT_OTHER.md) |
| `dcs_bridge` | Injecte le pont `dcs-bridge.lua` dans le `.miz` (`enabled`, `lua_path`) — c'est ce qui permet la capture de données depuis un DCS en cours | [Guide du créateur de mission](mission-maker/GUIDE.md) |
| `opposition` | Dimensionne l'opposition aérienne pour un nombre d'avions joueurs (`level`, `follow`, `lower_after`, `players_coalition`). `campaign next` l'écrit pour une mission de campagne | [veafQraManager](mission-maker/scripts/veafQraManager.md#opposition-level) |

---

## Index par catégorie

Les six domaines sont les mêmes que dans la version anglaise, et chaque section de premier niveau de
cette page y figure exactement une fois.

### Cœur

| Section / Champ | Description |
|-----------------|-------------|
| [`global_log_level`](#global_log_level) | Forcer un niveau de log sur tous les modules |
| [`mission:`](#mission) | Nom, ère, chemin d'export |
| [`settings:`](#settings) | Constantes mission → `veaf.config.XXX` |
| [`veaf_tools:`](#veaf_tools) | Contrainte de version |
| [`modules:`](#modules) | Activer, désactiver et configurer chaque module Lua |
| [`module_settings:`](#module-settings) | Variables Lua brutes, chemin de migration depuis la v5 |
| [Clés documentées ailleurs](#keys-documented-elsewhere) | `conversion_profile`, `config_override`, `strip_native_triggers`, `dcs_bridge`, `opposition` |

### Sécurité

| Section / Champ | Description |
|-----------------|-------------|
| [`security:`](#security) | Activer/désactiver la sécurité, hashes de mots de passe |
| `modules.SECURITY` | [veafSecurity](mission-maker/scripts/veafSecurity.md) |

### Combat

| Section / Champ | Description |
|-----------------|-------------|
| [`modules.QRA`](#qra-and-combat-missions) | Définitions de QRA |
| [`cap_missions:`](#qra-and-combat-missions) | Définitions de missions CAP |
| [`combat_missions:`](#qra-and-combat-missions) | Définitions de missions de combat |
| `modules.COMBATZONE` | [veafCombatZone](mission-maker/scripts/veafCombatZone.md) |
| `modules.AIRWAVES` | [veafAirWaves](mission-maker/scripts/veafAirWaves.md) |
| `modules.CASMISSION` | [veafCasMission](mission-maker/scripts/veafCasMission.md) |

### Défense aérienne

| Section / Champ | Description |
|-----------------|-------------|
| [`modules.SKYNET`](#third-party-modules) | Intégration Skynet IADS |
| `modules.SANCTUARY` | [veafSanctuary](mission-maker/scripts/veafSanctuary.md) |
| `modules.MISSILEGUARDIAN` | [veafMissileGuardian](mission-maker/scripts/veafMissileGuardian.md) |

### Assets & soutien

| Section / Champ | Description |
|-----------------|-------------|
| `modules.ASSETS` | [veafAssets](mission-maker/scripts/veafAssets.md) |
| `modules.CARRIER` | [veafCarrierOperations](mission-maker/scripts/veafCarrierOperations.md) |
| `modules.NAMEDPOINTS` | [veafNamedPoints](mission-maker/scripts/veafNamedPoints.md) |
| `modules.RADIO` | [veafRadio](mission-maker/scripts/veafRadio.md) |
| [`modules.RADIO.user_menus`](#radio-user-menus) | Menus radio F10 déclarés en YAML |
| `modules.SHORTCUTS` | [veafShortcuts](mission-maker/scripts/veafShortcuts.md) |
| `modules.ASSIST` | [veafAssist](mission-maker/scripts/veafAssist.md) |
| [`modules.CTLD` / `modules.CSAR`](#third-party-modules) | Transport de cargaison et récupération de pilote (scripts tiers) |

### Pipeline de build

| Section / Champ | Description |
|-----------------|-------------|
| [`pipeline:`](#pipeline) | Contrôle des étapes du pipeline |
| `pipeline.presets` | [schéma presets.yaml](PIPELINE_REFERENCE.md#pipeline-step-1-presets) |
| `pipeline.waypoints` | [schéma waypoints.yaml](PIPELINE_REFERENCE.md#pipeline-step-2-waypoints) |
| `pipeline.spawnable_aircrafts` / `pipeline.dynamic_slot_templates` | [schéma groupes d'aéronefs](PIPELINE_REFERENCE.md#pipeline-step-3-aircraft-groups) |
| `pipeline.weather` | [schéma versions.yaml](PIPELINE_REFERENCE.md#pipeline-step-6-versions) |
| [`custom_scripts:`](#custom-scripts) | Scripts Lua custom à inclure dans la mission |
| [`community_scripts:`](#community-scripts) | Scripts communautaires embarqués *(forme héritée)* |
| [`build:`](#build) | Mode développeur et chemin des scripts |
| `build.dev_mode` | Utiliser le bundle Lua local au lieu des scripts publiés |
| `build.scripts_path` | Chemin vers un clone local de VEAF-Mission-Creation-Tools |
| [`profiles:`](#profiles) | Profils de build nommés (surcharges fusionnées en profondeur, pour `--profile`) |
| [`build_variants:`](#build-variants) | Produire une variante `.miz` par profil nommé |
| [`training:`](#training) | Versions d'entraînement par rôle, construites avec la mission |

---

## Index par module {#index-by-module}

| Module | Clé mission.yaml | Page doc |
|--------|-----------------|----------|
| veafRadio | `modules.RADIO` | [veafRadio](mission-maker/scripts/veafRadio.md#configuration-missionyaml) |
| veafShortcuts | `modules.SHORTCUTS` | [veafShortcuts](mission-maker/scripts/veafShortcuts.md#configuration-missionyaml) |
| veafNamedPoints | `modules.NAMEDPOINTS` | [veafNamedPoints](mission-maker/scripts/veafNamedPoints.md#configuration-missionyaml) |
| veafCarrierOperations | `modules.CARRIER` | [veafCarrierOperations](mission-maker/scripts/veafCarrierOperations.md#configuration-missionyaml) |
| veafAssets | `modules.ASSETS` | [veafAssets](mission-maker/scripts/veafAssets.md#configuration-missionyaml) |
| veafAssist | `modules.ASSIST` | [veafAssist](mission-maker/scripts/veafAssist.md#enable) |
| veafSanctuary | `modules.SANCTUARY` | [veafSanctuary](mission-maker/scripts/veafSanctuary.md#configuration-missionyaml) |
| veafCombatZone | `modules.COMBATZONE` | [veafCombatZone](mission-maker/scripts/veafCombatZone.md#configuration-missionyaml) |
| veafAirWaves | `modules.AIRWAVES` | [veafAirWaves](mission-maker/scripts/veafAirWaves.md#configuration-missionyaml) |
| veafQraManager | `modules.QRA` | [veafQraManager](mission-maker/scripts/veafQraManager.md#configuration-missionyaml) |
| veafCombatMission | `cap_missions:` + `combat_missions:` | [veafCombatMission](mission-maker/scripts/veafCombatMission.md#configuration-missionyaml) |

---

## Voir aussi

- [Référence Pipeline](PIPELINE_REFERENCE.md) — schémas YAML pour presets, waypoints, spawnables, dynamic-slot-templates, warehouses, spawn-groups, versions
- [Guide du créateur de mission](mission-maker/GUIDE.md) — workflow complet
- [Référence API Lua](LUA_API_REFERENCE.md) — API Lua de constructeurs chaînés, pour un usage avancé
