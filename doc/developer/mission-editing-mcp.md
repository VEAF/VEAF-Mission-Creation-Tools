# `veaf-mission-mcp` — serveur MCP d'édition de mission assistée par LLM

> **Public visé** : les développeurs qui font évoluer le serveur MCP d'édition de mission, ou
> qui branchent un client MCP (Claude Code, un agent) dessus.
>
> 🇬🇧 [`mission-editing-mcp.en.md`](mission-editing-mcp.en.md).
>
> 🎯 Côté Mission Maker (catalogue en langage courant) :
> [`mission-maker/AI_ASSISTANT_CATALOG.md`](../mission-maker/AI_ASSISTANT_CATALOG.md).

## Pourquoi ce serveur

Première phase de **NL-MISSION-GEN** (voir `ROADMAP.md` §4) : permettre à un LLM d'éditer une
mission DCS pour le compte d'un Mission Maker — et à terme, d'en générer une entière depuis un
prompt détaillé. Voir [ADR 0014](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0014-mission-editor-mcp-editor-parity-layer.md) pour la
décision d'architecture, et `CONTEXT.md` (section « LLM-assisted mission editing ») pour le
vocabulaire.

Deux familles d'actions, volontairement séparées :

- **Action editor-parity** — modifie directement les tables Lua brutes du `.miz` source, exactement
  comme un Mission Maker le ferait à la main dans l'éditeur DCS (ajouter un groupe, un trigger,
  une zone). Ne passe jamais par `mission.yaml`. C'est tout le périmètre de ce serveur en v1.
- **Action VMCT** — passe par le pipeline déclaratif `mission.yaml` existant (`inject_presets`,
  `aircraft_groups`...). Depuis la **vague 4**, le serveur en expose une première brique : éditer
  le `mission.yaml` source (voir plus bas), en plus du pipeline CLI/config habituel.

## Lancer le serveur localement

```powershell
poetry install
poetry run veaf-mission-mcp   # en dev
# ou, depuis le binaire livré (ce que `veaf-tools ai-setup` déclare dans les clients IA) :
.\veaf-tools.exe mcp
```

Démarre un serveur MCP sur `stdio` (transport par défaut du SDK `mcp`). Aucune configuration :
chaque action reçoit le chemin du `.miz` à éditer en paramètre. La sous-commande `veaf-tools mcp`
embarque le serveur dans le binaire `veaf-tools` déjà livré (pas de binaire séparé à builder) — c'est
elle que `veaf-tools ai-setup` déclare dans Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode et Cherry Studio.

Lancé depuis le binaire livré, le serveur **se met aussi à jour tout seul** : dans un thread d'arrière-plan, au plus
une fois toutes les 4 heures, seulement si `check_updates` est actif et qu'aucune pré-release n'est épinglée (`VEAF_MCP_UPDATER_TAG`), il compare sa version à la release
`published-latest` et, quand elle est plus récente, lance `veaf-tools-updater` dans son propre dossier, dans une
console cachée (`veaf_mission_mcp/self_update.py`). L'updater met de côté le `veaf-tools.exe` en cours
d'exécution au lieu de l'écraser, ce que Windows refuse ; la nouvelle version sert au démarrage suivant du client.

## Catalogue d'actions (v1)

!!! note "La mission se nomme `mission_path`, partout (FIX-OPEN-TRAINING-PROMPT-FINDINGS, ticket 05)"

    42 des 47 actions prenaient la mission sous cinq noms : `miz_path` (17), `target` (9),
    `folder_path` (6), `mission_path` (4) et `mission_yaml_path` (6). Le catalogue publie désormais
    **`mission_path`** (un dossier de mission ou un `.miz`) pour toutes, et le traduit vers la clé que
    le gestionnaire lit : les trois anciens noms restent acceptés comme alias, les exemples ci-dessous
    qui les emploient restent valides. `mission_yaml_path` est gardé, puisqu'il désigne un autre fichier ;
    un `mission_path` donné à sa place (un dossier) est lu comme `<dossier>/mission.yaml`. Un test du
    catalogue échoue si une nouvelle action introduit un sixième nom.

!!! note "`miz_path` accepte aussi un **dossier** de mission (lot FIX-MCP-AUTHORING-GAPS, ticket 03)"

    Toutes les actions d'édition — `edit_route`, `set_group_properties`, `set_unit_properties`,
    `edit_zone`, `add_trigger_zone`, `add_map_drawing`, `edit_map_drawing` — prennent soit un `.miz`,
    soit un **dossier de mission**, exactement comme le `target` de `add_group`. Le compromis est le
    même : une édition dans un dossier est **durable** (elle va dans `src/mission/`, donc elle survit
    au `veaf-tools build` suivant), une édition dans un `.miz` est transitoire (le build suivant
    l'écrase). Chaque action renvoie désormais `durable` pour le dire. Sauvegarde horodatée dans les
    deux cas.

    Avant, elles n'acceptaient qu'un `.miz` : un groupe pouvait être **créé** durablement mais pas
    **modifié** durablement, et pointer `edit_route` sur le dossier échouait sur un
    `[Errno 13] Permission denied` (lire un répertoire comme une archive zip). Un dossier qui n'est pas
    un dossier de mission est maintenant refusé avec un message qui le dit.

Le serveur n'expose **pas** un outil MCP par action métier. Il expose une surface de découverte
fixe, à l'image du serveur MCP `dcs-bridge` (pont vers une mission qui tourne) :

| Outil MCP | Rôle |
|-----------|------|
| `capabilities()` | Identité du serveur (nom, version). |
| `list_catalog(full=False, offset=0)` | Liste les actions enregistrées en `{name, summary}` — la première phrase de la description, une quinzaine de ko pour toutes ; `full=true` renvoie chaque `description` et `parameters_schema`. En profil compact : un seul objet `{name: summary}`, résumés coupés à 60 caractères (6 458 caractères en tout pour 77 actions ; une liste de `{name, summary}` en faisait 7 921, et l'action suivante l'aurait coupée), et `full=true` par pages, `{actions, total, next_offset}`. `describe_action` en donne une en entier. |
| `describe_action(name)` | Détaille le schéma JSON des paramètres d'une action. |
| `run_action(name, params)` | Exécute une action enregistrée. |

Les actions elles-mêmes sont enregistrées par
`veaf_mission_mcp.actions.register_default_actions` (`src/python/veaf-tools/veaf_mission_mcp/actions.py`).

### Budget de contexte (lot MCP-CONTEXT-BUDGET) {#context-budget}

Une réponse d'outil reste dans le contexte du modèle jusqu'à la fin de la session.
Le 2026-11-25, la chaîne de référence (guide, limitations, catalogue, scaffold, adaptation du squelette, zone de combat, validation, build, inspection) renvoyait 177 186 caractères : un modèle local à 65 000 tokens de contexte débordait avant le build.
Le serveur a deux **profils de réponse**, choisis par la variable d'environnement `VEAF_MCP_PROFILE` de sa configuration MCP :

- `standard`, le défaut : le serveur répond comme il l'a toujours fait, pour Claude et tous les clients à grand contexte. Le guide et un prompt arrivent entiers, une réponse n'est jamais coupée.
- `compact`, pour un modèle local : le guide et les prompts se lisent par sections, toute réponse est coupée au-delà de 8 000 caractères, les listes sont plus courtes.

Une économie coûte des allers-retours à un client qui a la place : elle est donc choisie, jamais imposée.
La configuration `llama-server` du tutoriel porte `"env": {"VEAF_MCP_PROFILE": "compact"}`, et le pilote n'a rien à régler.
En profil compact, la chaîne tient en 38 826 caractères, une QRA comprise, schéma des outils compris ; `test_context_budget.py` vérifie qu'elle reste sous 50 000.
Le gros du gain vient de la section `recipe` du guide : les appels d'une mission simple, chacun avec son JSON exact. Sans elle, un modèle local lisait le schéma de chaque action qu'il envisageait : 19 `describe_action`, 30 555 des 106 857 caractères d'un essai.

Dans les deux profils :

- `list_catalog`, `describe_action` et `run_action` répondent par un seul bloc texte de JSON compact, sans copie `structuredContent` : `mcp` indentait chaque objet et rendait une liste en un bloc par élément. Le contenu est le même.
- `adapt_scaffold` adapte le squelette en un appel : le modèle ne lit plus `src/presets.yaml` (48 777 octets).
- `build_mission` renvoie son journal sans les lignes de progression ni le chemin du dossier ; la sortie brute est dans `build.log`.

En profil compact seulement :

- Une réponse de plus de 8 000 caractères (un schéma : 16 000) est remplacée par `{truncated, total_chars, shown_chars, how_to_read_the_rest, head}` : son début, et la façon propre à l'action de lire la suite. À 16 000, un seul `describe_units` sans filtre ajoutait 9 500 tokens et faisait déborder 65 536 tokens de contexte juste après le build. Sous 8 000, la réponse par défaut du guide (7 515) et sa section `combat-zone-vs-qra` (7 549) seraient coupées elles-mêmes.
- Une demande explicite de tout n'est pas coupée : `describe_authoring_guide` avec `section: all`, `describe_mission_prompt` avec `part: all`.
- Le guide et les prompts de mission se lisent par sections, la liste des limitations par identifiants, et `read_mission_file` par tranches de 6 000 caractères au plus.
- La réponse par défaut du guide s'ouvre sur `start_here` : une demande qui dit ce que la mission contient est une mission simple, quel que soit le mot employé (« entraînement »…), et suit la recette ; un prompt de mission ne se charge que si l'utilisateur le veut, avec son poids. Le mot « entraînement » avait fait charger le prompt Open Training (77 622 caractères) sans rien construire.
- `list_catalog` résume `describe_mission_prompt` et `describe_authoring_guide` pour orienter le modèle vers la recette, et `list_payloads` donne les noms d'armement sans les CLSID (464 caractères au lieu de 6 424 pour le MiG-29A).
- `build_mission` retire aussi de son journal les lignes d'étape sans information (fichier lu, écrit, YAML valide), reconnues par leurs clés de traduction ; `inspect_built_mission` compte les types de slots et les jeux de presets au lieu de les lister (`detail: true` les liste). Trois builds et trois inspections d'un essai répétaient ces listes.
- Dans les deux profils, un paramètre inventé courant est lu comme celui que l'action publie : `type_contains` pour `name_contains`, `which` pour `file`.

### Prompts MCP (lot FEAT-MCP-PROMPTS) {#mcp-prompts}

Le serveur publie, en plus de ses outils, **quatre prompts** (`prompts/list`, `prompts/get`), un par type de mission : le guide commence par demander « quel genre de mission ? », l'invite répond à la place de l'utilisateur.
Un client comme Cherry Studio les propose dans son sélecteur ; au choix d'un prompt, il ouvre une fenêtre qui liste les arguments (nom, description), puis insère le texte renvoyé dans la zone de saisie, que l'utilisateur relit et envoie.
Les prompts sont les mêmes dans les deux profils (`VEAF_MCP_PROFILE`) : ils ne coûtent rien au modèle tant que l'utilisateur n'en choisit pas un.

Une invite **ne recopie pas** le prompt de mission : elle renvoie un court message qui donne les réponses déjà connues et dit au modèle de lire le guide, de charger le prompt de son type avec `describe_mission_prompt` (`lang` à `fr` par défaut) et de le suivre dès sa première section. Le guide et les prompts de mission restent la source unique.

| Prompt | Type (`kind`) | Arguments obligatoires | Arguments facultatifs |
|---|---|---|---|
| `mission_one_shot` | `objective` | `carte` | `appareils`, `duree` (2 h), `genre`, `opposition`, `langue` (`fr`), `dossier` |
| `open_training` | `open-training` | `carte` | `epoque` (moderne), `gabarit` (`standard`), `langue`, `dossier` |
| `mission_dynamique` | `persistent-campaign` | `carte`, `nom` | `epoque` (moderne), `camp` (bleu), `fichier`, `langue`, `dossier` |
| `campagne_persistante` | aucun | `carte`, `nom` | `epoque` (moderne), `camp` (bleu), `histoire`, `langue`, `dossier` |

- **`mission_dynamique`** (titre *Campagne persistante*) est **une seule mission** sur une carte, dans l'esprit de Foothold : le moteur de campagne en mode `persistent` (zones qui changent de camp, front qui avance, sauvegarde). C'est le prompt `persistent-campaign`.
- **`campagne_persistante`** (titre *Campagne multi-missions*) est une **vraie campagne** de plusieurs missions, jouées soir après soir, chacune une étape (`campaign_next`). Aucun prompt de mission ne décrit ses étapes : le message porte lui-même le déroulé (`campaign_init` avec l'exemple `multi-mission`, `campaign_validate`, `campaign_next`) et demande une mission à la fois. C'est le seul des quatre sans prompt de mission derrière.
- Les deux noms datent d'avant le renommage des titres (FIX-MCP-PROMPT-NAMES) et ne changent pas : un client qui a gardé un nom reçoit toujours le même prompt. Échanger les noms aurait fait recevoir à ce client, sans erreur, l'autre type de campagne.

- Un argument est une réponse **fermée** que le prompt de mission pose **en premier** (la carte, l'époque, le gabarit, le camp, le nom). Ce qui demande une discussion ou un tableau à valider reste au prompt : le scénario et les objectifs, le front et les zones d'une campagne persistante, les escortes, la mission dont s'inspirer.
- **Ni date, ni heure, ni météo** : aucun des quatre prompts ne les demande (le scénario les propose ; l'Open Training tire la date de l'époque ; une campagne persistante n'en fixe aucune, le serveur la règle à chaque chargement).
- Les descriptions d'arguments sont en français, un pilote les lit. `langue` vaut `fr` ou `en` (une autre valeur est refusée) et choisit la langue du prompt de mission et de la mission.
- Un champ facultatif laissé vide (chaîne vide ou espaces, ce que certains clients envoient) vaut un champ absent. Sans `dossier`, le message dit au modèle de demander où créer la mission : rien n'est inventé.
- Un argument obligatoire absent est refusé par le serveur (erreur interne côté client).
- Les actions citées par le texte existent dans le catalogue et le guide les enseigne : `test_prompts.py` le vérifie, dans les deux profils (`campaign_init` et `campaign_validate`, que seul le message de `campagne_persistante` nomme, sont vérifiées dans le catalogue seulement).

#### Prompts d'édition (lot FEAT-MCP-EDIT-PROMPTS) {#mcp-edit-prompts}

Neuf autres prompts **ajoutent une chose à une mission qui existe déjà**, un par famille ; ils suivent les quatre premiers dans la liste.
Chacun prend `mission`, le dossier de la mission (celui qui contient `mission.yaml`), et `lieu` : un nom de lieu, que le modèle résout avec `geocode`, ou le `x`/`y` du tableau de mission en mètres (`x` vers le nord, `y` vers l'est, voir `docs/agents/dcs-coordinates.md`).
Le message renvoyé nomme les actions de la famille et laisse leurs paramètres au guide, qu'il fait lire d'abord.
Il dit au modèle de ne rien changer d'autre, de chercher une valeur qu'un pilote ne connaît pas (type d'unité, emport, alias VEAF, pays) avec l'action prévue pour ça, sinon de la demander, et de finir par un seul `validate_mission` puis un seul `build_mission`.

| Prompt | Actions nommées | Arguments obligatoires | Arguments facultatifs (valeur à vide) |
|---|---|---|---|
| `ajouter_qra` | `create_qra`, `list_payloads` | `mission`, `lieu` | `rayon_km` (40), `appareils`, `base`, `renfort`, `delai_s` (décollage immédiat), `camp` (rouge) |
| `ajouter_zone_de_combat` | `create_combat_zone`, `list_shortcuts` | `mission`, `lieu`, `contenu` | `nom`, `rayon_km` (6), `camp` (rouge), `active` (non) |
| `ajouter_jtac` | `add_group`, `set_mission_module` (`ASSETS`), `describe_mission_config` | `mission`, `lieu` | `code_laser` et `frequence` (1511 et 35.55), `modulation` (FM), `nom`, `camp` (bleu) |
| `ajouter_groupe_au_sol` | `add_group`, `list_unit_types` | `mission`, `lieu`, `unites`, `camp` | `pays`, `nom`, `tir` (oui) |
| `ajouter_ravitailleur_ou_awacs` | `add_air_group`, `edit_route` | `mission`, `lieu`, `role` | `fin`, `altitude_ft`, `indicatif`, `frequence`, `tacan` (plan radio VEAF), `camp` (bleu) |
| `ajouter_farp` | `add_farp` | `mission`, `lieu` | `nom`, `type` (FARP), `frequence` (127.5 AM), `camp` (bleu) |
| `ajouter_groupe_aeronaval` | `add_carrier_group` | `mission`, `lieu` | `porte_avions` (Stennis), `cap_deg` (0), `tacan` (74X), `icls` (1), `tour` (127.5), `nom`, `camp` (bleu) |
| `ajouter_cap_a_la_demande` | `create_cap_mission`, `list_payloads` | `mission`, `lieu` | `fin`, `appareils`, `nom`, `menu`, `altitude_ft` (20000), `camp` (bleu) |
| `ajouter_statique` | `add_group` (catégorie `static`), `list_unit_types` | `mission`, `lieu`, `objet`, `camp` | `nom` |

Chaque message nomme aussi `describe_authoring_guide`, `geocode`, `list_countries`, `validate_mission` et `build_mission`.

- **QRA** : `delai_s` compte depuis la **première intrusion** dans la zone, pas depuis le début de la mission (la clé `delay_before_activating`) ; `renfort` est le nombre d'intrus qui fait décoller un second groupe.
- **JTAC** : le code laser et la fréquence vont ensemble. Vides tous les deux, ils valent 1511 et 35.55 FM ; un seul donné, le message demande l'autre au lieu de garder la moitié de la valeur par défaut.
- `camp` vaut `rouge` ou `bleu` (`red` ou `blue` aussi) ; `active` et `tir` valent `oui` ou `non` ; `role` est un ravitailleur à perche, à panier ou un AWACS. Une autre valeur est refusée.
- Pas de prompt pour déplacer, renommer ou régler un groupe : il faudrait le nom exact du groupe, qu'un pilote ne connaît pas (David, 2026-11-30). Les réglages (aérodromes, météo, briefing, modules) et la campagne restent une demande libre au modèle.
- Aucun texte d'un prompt ne garde une valeur d'une mission : `test_edit_prompts.py` y cherche chaque pays DCS (sauf `USA` et `Russia`) et chaque type d'unité (sauf ceux que la famille elle-même propose), comme le fait le test du guide.

### `describe_mission`

Lecture seule. Liste les groupes (nom, coalition, pays, catégorie) et zones de déclenchement
(nom, position, rayon) déjà présents dans le `.miz` — pour que l'appelant vérifie l'état courant
avant d'écrire, comme un humain consulterait l'arborescence de l'éditeur avant d'ajouter quelque
chose. Réutilise le parseur pur-Python existant (`mission_tools.miz_tools.read_miz`) — aucun
nouveau parsing.

```json
{"miz_path": "chemin/vers/mission.miz"}
```

### `describe_units` (lot FEAT-MCP-MUTATION-ACTIONS)

Lecture seule. Le niveau de détail que `describe_mission` ne donne pas : les **unités** de chaque
groupe (type, `skill`, livrée, indicatif, numéro de flanc, position, cap, altitude, carburant,
leurres/canon), leur **emport** et la **route** du groupe avec les tâches de chaque point.

Trois choix de forme, chacun pour une raison mesurée sur une mission réelle (Foothold Caucasus
4.4.1, 357 unités armées) :

- **`pylons` est indexé par numéro de pylône, jamais positionnel.** DCS numérote les stations et
  les numéros ne sont **pas contigus** : un FA-18C réel porte les pylônes 1, 4, 5, 6 et 9. Dans
  cette mission, 170 unités sur 357 ont une disposition à trous, et le parseur Lua rend celles-ci
  en `dict` alors qu'il aplatit les contiguës en `list`. Un lecteur qui traiterait les pylônes
  comme une liste ordonnée aurait donc raison une fois sur deux et tort en silence le reste du
  temps — c'est ainsi qu'un futur *setter* accrocherait une arme sur la mauvaise station.
- **Les tâches automatiques de l'éditeur sont signalées et allégées.** Une tâche de point de
  passage est un `ComboTask` qui mélange la tâche voulue par l'auteur et les options que l'éditeur
  écrit tout seul (ROE, usage du radar, formation), toutes marquées `auto = true` : 1093 entrées
  automatiques contre 189 voulues sur cette mission. Les deux sont rapportées — les masquer
  fausserait la description — mais seules les tâches voulues portent leurs `params`.
- **Un plafond dont l'appelant est informé.** La mission entière fait 1,9 Mo de JSON, et un seul
  groupe de 62 points de passage en fait 18 ko. D'où les filtres (`group_name` par fragment,
  `coalition`, `category`), la limite par défaut de 50 groupes avec `truncated`/`matched` dans la
  réponse, et `include_route: false` qui **omet la clé** au lieu de renvoyer une liste vide (« pas
  demandé » n'est pas « ce groupe n'a pas de route »).

Les booléens sont rendus comme des booléens : DCS **omet** une clé qui vaut faux, et un appelant
qui lit `null` ne peut pas distinguer « désactivé » de « le lecteur n'a pas regardé ».

```json
{"miz_path": "chemin/vers/mission.miz", "group_name": "Colt", "include_route": false}
```

### `set_unit_properties` (lot FEAT-MCP-MUTATION-ACTIONS)

> Depuis `FIX-SCRATCH-MISSION-FINDINGS` ticket 19, elle **renomme** (`new_name`, refusé si une autre
> unité porte déjà ce nom : DCS les veut uniques dans toute la mission) et **déplace** (`position`)
> une unité seule ; l'ancre et la route du groupe ne bougent pas. Pour un avion, dont la place tient
> à la route, un avertissement le signale.

Écriture. La **première** action qui modifie un objet déjà présent dans la mission : toutes les
`set_*` livrées avant elle agissent sur la *configuration* (modules, sécurité, logs, coalition d'une
base). Sauvegarde horodatée avant écriture, comme ses sœurs.

Adresse l'unité par **nom exact** de groupe et **nom exact** d'unité — pas par fragment, contrairement
à `describe_units` : un fragment fait porter la modification au premier groupe qui correspond, ce qui
n'est pas rattrapable. Un nom introuvable liste ce qui existe, pour qu'un appelant réessaie sans
relire toute la mission.

Trois formes ont été **mesurées** sur de vraies missions plutôt que déduites, et deux contredisent le
ticket qui les demandait :

- **`skill` a sept valeurs, pas quatre.** `Average`, `Good`, `High`, `Excellent` et `Random` sont des
  niveaux d'IA ; `Client` et `Player` sont des **slots humains**. Franchir cette limite dans un sens
  ajoute une place à la liste multijoueur, dans l'autre la supprime — le bug pour lequel
  `FIX-TEMPLATE-SLOTS-VISIBLE` a été ouvert. Les deux sens sont donc refusés en nommant la raison,
  au lieu d'être acceptés comme un réglage de compétence.
- **L'indicatif d'un appareil n'est pas un champ simple.** C'est une table
  `{1: famille, 2: vol, 3: numéro, name: "Colt11"}` où `name` est le mot de la famille suivi des deux
  indices (`{1:1, 2:1, 3:2}` se lit `Enfield12`). Écrire `name` seul désynchronise ce que DCS annonce
  à la radio de ce que montre l'éditeur : l'action modifie donc les indices et **reconstruit** `name`
  à partir du préfixe déjà présent. Changer la *famille* exige la table famille→mot de DCS, que ce
  dépôt n'embarque pas : c'est refusé sauf si l'appelant fournit lui-même le `name` résultant.
- **`heading` est en radians** alors qu'un créateur de mission parle en degrés — le piège que
  `resolve_coordinates` masque ailleurs. Le paramètre s'appelle `heading_deg` pour que l'unité soit
  impossible à confondre, et la valeur est normalisée sur un tour (−90 vaut 270). **Sur un appareil en
  vol** (catégorie avion/hélico, route de 2+ points, premier waypoint en l'air), l'action **avertit** :
  DCS recalcule le cap depuis le premier segment de la route à la sauvegarde, donc le cap posé a une
  durée de vie d'une sauvegarde (`FIX-MCP-EDITOR-ROUNDTRIP`, mesuré 2026-08-15). Pour orienter un
  appareil en vol, on règle la route, pas le cap. Le cap est **quand même écrit** — l'avertissement
  informe, il ne refuse pas ; un appareil garé ou une unité au sol ne déclenchent pas l'avertissement.

Ce que l'action **ne valide pas**, faute des données pour le faire : le CLSID d'une arme face à
l'appareil qui la porte, et une livrée face aux peintures installées. DCS retire silencieusement une
arme impossible et affiche silencieusement la peinture par défaut, donc les deux limites sont
renvoyées comme `warnings` plutôt que sous-entendues par leur absence.

`pylons` est indexé **par numéro de station**, jamais positionnel, pour la raison mesurée dans
`describe_units`. `pylons` absent = « ne touche pas à l'emport » ; `{}` en mode `replace` = « ne porte
rien » ; en mode `merge`, un CLSID vide vide cette station.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "group_name": "Colt 1-1",
  "unit_name": "Colt 1-1-1",
  "skill": "Excellent",
  "heading_deg": 270,
  "pylons": {"4": ""},
  "pylons_mode": "merge"
}
```

La réponse porte `changed`, qui donne pour chaque champ touché sa valeur **précédente** et la
nouvelle : un appelant qui ne peut pas dire ce qu'il a remplacé ne peut pas le défaire.

### `set_group_properties` (lot FEAT-MCP-MUTATION-ACTIONS)

Écriture. Agit sur le groupe entier : déplacement, renommage, fréquence, modulation, et les trois
booléens (`lateActivation`, `hidden`, `uncontrolled`). Sauvegarde horodatée avant écriture.

**Le déplacement porte toute la conception de ce module, et ce n'est pas « écrire x et y ».** Un
groupe, ce sont des unités **en formation** plus éventuellement une **route**. La translation
s'applique donc à *toutes* les unités, *tous* les points de passage **et** l'ancre `x`/`y` du groupe,
d'un seul vecteur : autrement la formation se déforme, ou la route se détache des unités auxquelles
elle appartient — et aucun des deux ne se voit avant qu'on vole la mission. Le test du cisaillement
(déplacer les unités en laissant les points de passage) est écrit pour échouer avec toute
implémentation qui l'oublierait, et ça a été vérifié en cassant volontairement la translation.

Le vecteur vient de **l'offset géodésique** de `FEAT-GEO-PLACEMENT`
([ADR 0015](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0015-coordinate-projection-port.md)), pas d'une addition de mètres sur `x` : un théâtre
DCS est le monde réel projeté, donc « 5 km à l'est » est une question de latitude/longitude. Un
théâtre sans projection fait **refuser** la forme cap + distance, en invitant à passer `move_to`.

`frequency_mhz` est contrôlée face au `HumanRadio` de l'appareil, en réutilisant le validateur de
l'injecteur de presets plutôt qu'en le redérivant : `FIX-PRIMARY-FREQ-HUMANRADIO` a établi que
l'éditeur DCS **refuse d'enregistrer** une mission dont la fréquence primaire sort de cette plage.
**Tous** les types d'unités du groupe sont vérifiés, pas seulement le premier — un groupe hétérogène
passerait sinon sur son premier membre pour être refusé par l'éditeur à cause d'un autre.

Le renommage lance la vérification des conventions VEAF réservées (`validate_group_name`) et
**refuse par défaut** : un groupe renommé avec le nom de la zone de déclenchement d'une combat zone
est *despawné au démarrage*, en silence. Renommer *vers* une convention est une intention légitime,
d'où `acknowledge_conventions` — l'important est que ce soit délibéré. Les noms d'**unités** ne
suivent jamais : ils portent leurs propres marqueurs (`#command=`, `#veafInterpreter[...]`), qu'une
cascade réécrirait à l'aveugle.

Ce que l'action **ne peut pas** faire, mesuré et non oublié : vérifier la nature du sol à l'arrivée.
Il n'y a aucune donnée de terrain côté Python — `land.getSurfaceType` est une API d'exécution, seul
son schéma est livré ici — et c'est exactement pour cette raison que `FEAT-SCENERY-AWARE-SPAWN` a
résolu le problème à l'exécution. Le déplacement **avertit** donc qu'il n'a pas pu regarder, au lieu
de valider et de mentir.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "group_name": "Red SAM Battery",
  "move_bearing": 90,
  "move_distance_m": 5000,
  "late_activation": true
}
```

### `edit_route` (lot FEAT-MCP-MUTATION-ACTIONS)

Écriture. Deux couches : la **route** (`add`, `insert`, `remove`, `reorder`, `set`) est pour l'essentiel
une opération de liste sur `route.points` ; les **tâches** d'un point de passage (`add_task`,
`clear_tasks`) sont ce qui fait qu'un vol fait quelque chose.

**Route ou hors route.** Sur un groupe **terrestre**, `road: true` écrit l'action `On Road` d'un `Turning Point` (les véhicules suivent les routes), `road: false` écrit `Off Road` ; pour `add`, `insert` et `set`.
Refusé sur un autre groupe et sur un autre type de point.
Tous les points étaient écrits `Turning Point`, et le convoi de la mission de démo coupait à travers champs (FIX-DEMO-MISSION-FINDINGS 07).

**Route d'un convoi à la création.** Un groupe terrestre créé par `add_group` ou `create_combat_zone` avec au moins deux points part **sur la route** (`On Road`, comme ses étapes) et roule à **16,4 m/s** (59 km/h) ; un point peut donner sa propre vitesse (`speed`, en m/s). Mesuré le 2026-10-13 sur les 126 groupes de véhicules de 14 missions faites à la main dont la route a une étape `On Road` : premier point `On Road` dans 85, `Off Road` dans 37 ; vitesse des étapes de médiane 16,4 m/s, 5,6 m/s dans 11 % seulement (`FIX-OPEN-TRAINING-FALKLANDS-FINDINGS` ticket 04). Un point isolé reste `Off Road`, un navire garde ses `Turning Point` et sa vitesse. Que le départ soit **sur** une route n'est vérifié par rien hors du jeu (ticket 06).

**L'invariant qui en fait de la chirurgie et pas de l'édition de liste.**
`FIX-WAYPOINTS-ETA-LOCKED` a établi que DCS **refuse d'enregistrer** une mission dont une route n'a
aucun point de passage à heure verrouillée (« Route has no waypoints with locked time! »), et que sa
propre réparation consiste à verrouiller le premier. Supprimer ou réordonner peut donc produire une
mission que l'éditeur rejette, loin de l'édition qui l'a causée. Chaque opération rétablit l'invariant
et **le signale** quand elle a dû le faire.

**Unités.** La table de mission contient des mètres et des mètres par seconde ; un créateur de mission
parle en pieds et en nœuds. Comme pour le `heading_deg` de `set_unit_properties`, les paramètres portent
leur unité dans leur nom (`altitude_ft`, `speed_kt`) et la réponse donne les deux, pour que l'appelant
n'ait jamais à reconvertir.

**Les tâches sont un jeu nommé à signatures vérifiées, pas une table libre** — choix explicite du
ticket : une action générique « écris cette table de tâche » est un piège, parce qu'un agent produit une
table plausible, DCS l'ignore en silence, et le créateur de mission le découvre une heure plus tard.
L'échappatoire démarre **fermée**.

Chaque signature a été lue dans une vraie mission, et trois sont des pièges :

- **`SetFrequency` prend des hertz** (`31000000` pour 31 MHz) alors que la fréquence d'un *groupe* —
  `set_group_properties` — est en MHz. Deux unités pour la même notion, dans le même fichier. L'action
  prend des MHz et convertit.
- **`EngageTargetsInZone` duplique sa liste de cibles** dans une chaîne sérialisée `value`
  (`"Air;Cruise missiles;"`) à côté du tableau `targetTypes` ; n'écrire que le tableau laisse la mission
  porter deux versions de la même décision.
- **`SetFrequency` et `SwitchWaypoint` ne sont pas des tâches** mais des *actions*, portées dans une
  enveloppe `WrappedAction`. Si elle est écrite comme une tâche nue, DCS l'ignore.

Deux détails mesurés qui n'étaient pas dans le ticket : `type` et `action` d'un point de passage sont
une **paire** (« Land » va avec « Landing »), et un point ajouté **hérite** de l'altitude et de la
vitesse de son voisin — sinon il s'écrit à l'altitude 0 et le vol plonge au sol pour l'atteindre —
**sauf si `altitude_ft`/`speed_kt` sont fournis à `add`/`insert`**, auquel cas ils sont écrits
(`FIX-MCP-EDITOR-ROUNDTRIP` : ils étaient acceptés puis silencieusement ignorés, l'héritage écrasant la
valeur demandée).

**Les tâches d'attaque doivent porter le jeu de champs complet que l'éditeur conserve.**
`FIX-MCP-EDITOR-ROUNDTRIP` a mesuré (2026-08-15) qu'un `Bombing` écrit sans `weaponType` est **jeté par
l'éditeur à la sauvegarde** — un dispositif d'attaque qui ne largue rien. `Bombing` et `AttackGroup`
portent donc désormais `weaponType` (défaut « Auto » mesuré : 2032 pour Bombing, 9659482112 pour
AttackGroup, surchargeable via `weapon_type`), les paires `altitude`/`altitudeEnabled` et
`direction`/`directionEnabled` **présentes mais désactivées** par défaut (activées si l'appelant passe
`altitude_ft`/`direction_deg`), et l'ensemble `expend`/`attackQty`/`groupAttack`. `EngageTargetsInZone`
porte aussi `noTargetTypes` (liste d'exclusion, vide par défaut).

**L'ordre des tâches compte.** DCS les exécute par `number`, et une tâche placée après une orbite sans
fin n'est jamais atteinte. `add_task` ajoute à la fin par défaut ; `task_position` (1-based) l'insère à
une place donnée et renumérote les autres — pour mettre un engagement **avant** l'orbite
(`FIX-SCRATCH-MISSION-FINDINGS` ticket 17).

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "group_name": "Colt 1-1",
  "operation": "add_task",
  "index": 2,
  "task": "orbit",
  "task_params": {"pattern": "Race-Track", "altitude_ft": 20000, "speed_kt": 300}
}
```

### `edit_zone` (lot FEAT-MCP-MUTATION-ACTIONS)

Écriture. `add_trigger_zone` ne crée que des zones **circulaires** et rien n'en modifiait une ensuite,
donc ajuster une combat zone VEAF — qui *est* une zone de déclenchement — imposait de la supprimer et
de la refaire.

**Deux mesures avant toute ligne de code**, comme le ticket l'exigeait :

- **La forme réelle d'une zone polygonale**, lue dans `veaf-demo-mission.miz` (`czBatumi`) : `type: 2`
  plus une liste `verticies` — l'orthographe de DCS, conservée telle quelle parce que corriger la
  coquille écrirait un champ que DCS ignore — tandis que `x`, `y` et `radius` **restent présents**. Un
  polygone n'est donc pas un cercle avec des champs en plus.
- **Ce que le runtime VEAF gère.** À l'époque, `veafCombatZone.lua` ne testait que deux types : `0` →
  `mist.getUnitsInZones`, `2` → `mist.getUnitsInPolygon(triggerZone.verticies)`. Il n'y avait **pas de
  `else`**, donc une zone d'un autre type ne contenait aucune unité, en silence — pire que de ne pas
  proposer la forme. L'action n'écrit donc que 0 et 2. Depuis `DROP-MIST`, le test vit dans
  `veaf.getUnitsInTriggerZone` et appelle les fonctions VEAF `veaf.getUnitsInCircularZone` /
  `veaf.getUnitsInPolygon` ; il n'accepte toujours que 0 et 2, mais un type inattendu journalise
  désormais une erreur et renvoie `nil` au lieu d'une liste vide : le silence a disparu. La règle de
  l'action est inchangée.

**Décision de David sur le nombre de sommets (2026-08-12)** : accepter trois ou plus, puisque « suivre
la ligne de crête » est le cas d'usage réel et que mist gère un polygone quelconque — mais **avertir**
dès que le compte n'est pas quatre, l'éditeur DCS n'ayant aucun outil pour dessiner ou remodeler une
zone non quadrilatère. La question ouverte de savoir s'il **préserve** une telle zone a été tranchée en
jeu le 2026-08-15 (`FIX-MCP-EDITOR-ROUNDTRIP`) : une zone à 6 sommets est revenue identique après
sauvegarde. L'action **ne refuse donc pas** au-delà de quatre ; l'avertissement énonce une limite
connue (on ne peut pas éditer la forme à la main dans l'éditeur), plus un risque inconnu.

Deux refus que le ticket laissait ouverts, décidés ici : un **lien vers une unité inexistante** est
refusé plutôt que signalé (une zone liée à rien ne suit simplement jamais rien, sans bruit), et une
**collision de nom** est refusée (les zones sont référencées par nom depuis `mission.yaml`).

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "zone_name": "czBatumi",
  "vertices": [
    {"x": -359753.0, "y": 614918.0},
    {"x": -355602.0, "y": 622688.0},
    {"x": -352849.0, "y": 617192.0},
    {"x": -358731.0, "y": 614282.0}
  ]
}
```

### `add_map_drawing` / `edit_map_drawing` (lot FEAT-MCP-MUTATION-ACTIONS)

Écriture. Rien dans VMCT ne touchait aux dessins de la carte F10, donc une ligne de briefing, un couloir
d'entrée ou une boîte interdite se dessinait à la main dans l'éditeur — **et disparaissait dès que la
mission était reconstruite depuis son dossier**. C'est tout l'argument : un dessin posé par un agent
fait partie de la recette, un dessin fait à la main non.

**La mesure qui gouverne la conception**, lue dans les fixtures du dépôt :

> Les `points` sont **relatifs à l'ancre `mapX`/`mapY`** du dessin, le premier valant `{0, 0}`.

Un dessin écrit en coordonnées absolues atterrit à des centaines de kilomètres et **rien ne lève
d'erreur** — la même classe de panne silencieuse que confondre le `{x=nord, y=est}` de la table de
mission avec un vec3 d'exécution (voir `docs/agents/dcs-coordinates.md`). Les actions prennent donc les
coordonnées **absolues** dont l'appelant dispose et font l'ancrage elles-mêmes. Le bénéfice apparaît
dans `edit_map_drawing` : déplacer un dessin, c'est déplacer son ancre, et la forme suit d'elle-même.

**Six formes sont livrées parce que six formes ont été mesurées** : `Line` (avec `lineMode`
`segment` ou `segments`, et `closed` pour une forme qui se referme), `Polygon` en mode `rect`
(`width`/`height`/`angle`, **aucun** point), `TextBox` (`text`, `font_size` écrit en `fontSize` ; la police n'est pas un paramètre, elle est reprise
d'un vrai dessin, une police absente de DCS ne s'affichant pas du tout), et — ajoutés le 2026-08-15
depuis `bridge-Syria-editeur.miz` (ticket 10) — `Polygon` en mode `circle` (`radius`, aucun point ni
angle), `oval` (`r1`/`r2`/`angle`) et `free` (des `points` relatifs à l'ancre comme une `Line`, une
zone libre remplie, au moins trois points).

`arrow` et `icon` ont été mesurés mais restent **refusés, avec une raison** plutôt qu'une supposition :
un `arrow` stocke un contour calculé de 8 points **en plus** de ses `length`/`angle`, donc écrire les
seuls paramètres demande un aller-retour en jeu pour savoir si DCS recalcule le contour (son propre
ticket) ; un `icon` réclame un `file` du jeu d'icônes de l'éditeur (p. ex. `P91000007.png`), qu'aucune
donnée du dépôt n'énumère, et un nom non validé ne s'affiche pas. `chevron` a été retiré : il n'existe
pas dans l'éditeur DCS.

**Style de trait** (`style`, FIX-OPEN-TRAINING-CAUCASUS-FINDINGS) : l'un des seize styles de DCS — `solid` (défaut), `solid2`, `dot`, `dot2`, `dotdash`, `dash`, `cross`, `square`, `strongpoint`, `triangle`, `wirefence`, `boundry1` à `boundry5`, orthographe de DCS comprise.
Il vaut pour toutes les formes sauf `textbox`, qui le refuse ; un nom hors liste est refusé avec la liste.
Mesuré dans `me_draw_panel.lua` de l'éditeur : la mission ne stocke que le nom du style, l'éditeur en déduit la texture au chargement — un nom inconnu l'y ferait échouer.

La **couche** est un paramètre à part entière, jamais une valeur par défaut : un dessin sur la
mauvaise couche est invisible pour les pilotes qui en ont besoin et visible pour ceux qui ne devraient
pas le voir.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "layer": "Blue",
  "shape": "line",
  "name": "FSCL",
  "points": [{"x": -300000.0, "y": 600000.0}, {"x": -290000.0, "y": 610000.0}]
}
```

### `add_group`

Écriture. Insère un groupe terrestre/véhicule dans le `.miz` source, **en place**, avec une
sauvegarde horodatée systématique avant l'écriture
(`mission_tools.miz_backup.backup_before_write`, ex. `mission.20260712-143012.miz`). Une
collision sur la même seconde est désambiguïsée (`-2`, `-3`, ...), jamais silencieusement
écrasée.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "coalition": "red",
  "country_id": 0,
  "country_name": "Russia",
  "category": "vehicle",
  "name": "Red Armor Section",
  "position": {"x": 1000.0, "y": 2000.0},
  "units": [{"type": "T-72B", "count": 2}],
  "route": [{"x": 1000.0, "y": 2000.0}, {"x": 1200.0, "y": 2000.0}],
  "patrol": true
}
```

- `units` — le serveur ne fait **aucune** sélection dans le catalogue d'unités : les types DCS
  concrets (`T-72B`, `BTR-80`...) sont la décision de l'appelant (LLM), pas de cette action.
  Chaque unité peut porter un `name` explicite (sinon auto-nommée). C'est **là** qu'on pose un
  marqueur de combat zone (le runtime les lit sur le **nom d'unité**) : `#command`, `#spawngroup`,
  `#spawnradius`, `#spawncount`, `#spawnchance`, `#spawndelay`, `#alarm`. Le procédé classique = un groupe
  « fausse unité » dont le nom est `#command="-armor ..."` (alias `list_shortcuts`) : à
  l'activation de la zone, il spawne le groupe décrit. Ex. `units: [{"type": "Soldier M4",
  "name": "#command=\"-armor, spawnRadius 300\""}]`.
- `route` — optionnelle ; par défaut un unique point stationnaire à `position`. Avec
  `patrol: true` (et au moins 2 points), le dernier point boucle sur le premier via une tâche
  `GoToWaypoint` — une patrouille terrestre DCS classique.
- **Un nom déjà pris est refusé**, nom de groupe comme nom d'unité, en citant le groupe qui le porte.
  DCS ne refuse pas deux objets du même nom : `Group.getByName` en renvoie un des deux sans rien dire, et tout ce qui désigne un groupe par son nom (QRA, combat zone, `remove_group`) se trompe de groupe.
  Vaut pour toutes les actions qui créent un groupe (`add_air_group`, `add_player_slot`, `create_qra`…), qui passent par la même insertion.
- Les `groupId`/`unitId` sont toujours neufs (`mission_tools.group_insertion.max_ids`), y compris
  sur une mission aux plages d'ids déjà trouées.

**Intentions de nommage (vague 6).** L'appelant exprime l'*intention* et `add_group` produit un
nom conforme aux conventions VEAF lui-même (`veaf_mission_mcp.group_naming.resolve_group_name`) :

- `for_combat_zone: <zone>` — préfixe le nom par le nom de la trigger-zone (règle d'appartenance
  combat zone), idempotent et insensible à la casse ;
- `late_activation: true` — pose le drapeau DCS `lateActivation` (intercepteurs QRA, templates CAP) ;
- `as_spawn_template: true` — préfixe `veafSpawn-` (template d'avion spawnable).

`add_group` renvoie aussi un champ `warnings` (voir `validate_group_name` ci-dessous) : il **écrit
quand même**, mais signale toute collision de convention pour que l'appelant la relaie.

**Terrain dégagé (lot FEAT-CLEAR-GROUND-AT-AUTHORING).** Quand c'est l'outil qui choisit la position,
un groupe de véhicules **immobile** (sans `route`) est posé sur un terrain mesuré dégagé des arbres et
des bâtiments, à 1 km au plus de la position demandée, en translatant le groupe d'un bloc. La mesure
vient du **catalogue de terrain dégagé** du théâtre, balayé une fois dans DCS avec
`veaf-tools dcs clear-ground-sweep` (le Caucase est livré ; sinon, celui balayé sur le poste). La place
nécessaire est l'étendue des unités écrites ; pour un **marqueur** `#command`, c'est le pire cas du
groupe que le runtime dessinera (calculé depuis `veaf-units.yaml`, rayon d'apparition compris : environ
214 m pour `-sa10`). Un `warnings` dit toujours ce qui s'est passé : déplacé de N m, rien d'assez grand
dans le rayon cherché, zone non couverte par le catalogue (avec la commande pour la balayer), ou groupe
dont la taille n'est connue qu'à l'apparition (`-armor`, `-infantry`…), laissé au runtime. Le groupe
n'est **jamais refusé** : faute de mieux, il reste où il était demandé.

- `keep_position: true` — la position est celle que **l'utilisateur** a donnée : le groupe n'est
  jamais déplacé. Même paramètre sur les groupes de `create_combat_zone`.

### `add_player_slot` (lot FIX-SCRATCH-MISSION-PLAYABLE)

Écriture. Crée une **place joueur** — un groupe avion jouable — que `add_group` (terrestre) ne sait
pas produire et sans laquelle une mission bâtie de zéro n'est pas jouable. Sauvegarde horodatée avant
écriture. Cible un **dossier** (durable) ou un `.miz` (transitoire).

```json
{
  "target": "chemin/vers/dossier-mission",
  "coalition": "blue",
  "country_id": 2,
  "country_name": "USA",
  "name": "Player Viper",
  "unit_type": "F-16C_50",
  "position": {"x": 1000.0, "y": 2000.0},
  "start": "ground-cold",
  "parking": "43",
  "parking_id": "16",
  "airdrome_id": 24
}
```

- **`skill: Client`** — la compétence de slot multijoueur, jouable aussi en solo. Cette action ne
  modifie **pas** la compétence d'une unité existante : `set_unit_properties` refuse `Client`/`Player`
  et ceci n'en est pas une porte dérobée.
- **`dynSpawnTemplate` est mis à `false`.** Ce drapeau marque un template de spawn dynamique, qui
  exige une base configurée pour ça ; laissé actif (comme sur une copie d'un template) le slot existe
  dans le fichier mais n'apparaît **pas** dans la liste des places — le défaut trouvé en jeu le
  2026-08-14.
- `start` — `"air"` (position + `altitude_ft` + `speed_kt` + `heading_deg`, aucune donnée runtime ; DCS oriente un départ en vol vers son deuxième point de route, donc le slot en reçoit un à 10 km dans l'axe de `heading_deg` — avec un seul point, il partait plein nord quel que soit le cap, FIX-AIR-SLOT-HEADING),
  `"ground-cold"` ou `"ground-hot"`. Un départ au sol **exige** `parking`, `parking_id` et
  `airdrome_id` ; sans eux il est **refusé** (message nommant la donnée capturée par
  `FEAT-MCP-MUTATION-ACTIONS` ticket 09), jamais deviné. La paire `type`/`action` du premier waypoint
  est écrite selon le mode.
- **`frequency_mhz`** est écrite (radio de groupe active) plutôt qu'héritée d'un `communication: false`.
- **Le plein interne par défaut.** `fuel` (kg) et `fuel_fraction` (]0, 1]) laissent choisir la
  charge ; sans eux, l'appareil reçoit la capacité interne de son type, lue dans la base d'unités
  livrée (`dcsUnits.yaml`, champ `fuel_capacity` issu du `M_fuel_max` du datamine). Ces deux actions
  écrivaient `fuel = 0` jusqu'à la 6.15.1, ce qui veut dire **aucun carburant** : mesuré en jeu le
  2026-08-18, un KC-135 et ses deux F-15C d'escorte créés à 20 000 ft piquaient au sol dès leur
  apparition, réacteurs éteints. Un départ au parking masquait le défaut, DCS remplissant les
  réservoirs d'un appareil garé depuis le stock de la base. Un type inconnu de la base — un mod tiers
  — est créé **sans clé `fuel`** (DCS applique alors son propre défaut) et l'appelant est **averti**,
  plutôt que de se voir inventer un chiffre.
- Assigne le pays à son camp dans `coalitions` (voir `add_group`), donc la mission reste chargeable.

### `add_air_group` (lot FEAT-MCP-MUTATION-ACTIONS, ticket 09)

Écriture. Pose un **vol** (un ou plusieurs appareils) au parking en **résolvant lui-même les places**
depuis un **nom** d'aérodrome — le cas *« une patrouille de deux F-16 à Incirlik »* que `add_player_slot` (un
appareil, place fournie) ne couvre pas. Sauvegarde horodatée avant écriture. Cible un dossier (durable)
ou un `.miz` (transitoire).

```json
{
  "target": "chemin/vers/dossier-mission",
  "coalition": "blue", "country_id": 2, "country_name": "USA",
  "name": "Viper", "unit_type": "F-16C_50", "count": 2,
  "start": "parking-cold", "airfield": "Kobuleti"
}
```

- **Résolution des places.** Le nom d'aérodrome est résolu en id (`veaf_libs.dcs_airdromes`), puis en
  places libres via la capture allégée embarquée (`veaf_libs.dcs_parking`, générée par
  `veaf-build update-dcs-data --parking`). L'action prend `count` places libres, **les plus proches de
  la piste d'abord**, et pose chaque appareil à la **position exacte** du stand.
- **`parking_id` = `parking`.** Établi en jeu le 2026-08-15 : `parking` est le `Term_Index` de la
  capture, l'appareil se cale sur la position exacte, et le `parking_id` propre à l'éditeur — absent de
  la capture — n'a **pas** d'effet. Il est donc écrit égal à `parking`.
- **Seuls les types de terminal 68, 72 et 104** sont proposés comme parking — le masque
  `FighterAircraft` (244) de DCS lui-même. Le `100` (SmallSizeFighter) est exclu volontairement : DCS
  le documente comme une place étroite réservée aux petits appareils, et il ne débloque aucun
  aérodrome que les trois autres ne couvrent pas déjà. Un aérodrome sans place d'aucun de ces trois
  types est **refusé** plutôt que de poser un appareil sur un seuil de piste ou une hélisurface. La
  mesure qui fonde cet ensemble, et les sept aérodromes qu'elle a débloqués, sont consignées à côté de
  `AIRCRAFT_STAND_TYPES` dans `veaf_libs/dcs_parking.py`.
- **Collision refusée.** Une place déjà occupée dans la mission (un groupe avion dont le premier
  waypoint vise cet aérodrome et dont une unité déclare cette place) est refusée **en nommant** le
  groupe qui la tient ; la sélection automatique **saute** les places occupées.
- **Départs.** `parking-cold` / `parking-hot` (exigent `airfield`), `runway` (exige `airfield`, ancré
  sur le terrain, pas de place consommée), `air` (exige `position`). La paire `type`/`action` et le
  verrou `ETA_locked` du premier waypoint sont écrits pour l'appelant.
- **`skill`** vaut un niveau d'IA par défaut (`High`) — un vol au parking est IA sauf demande de
  `Client`/`Player`. `parking` accepte une liste explicite de places qui court-circuite la sélection.
- **Le plein interne par défaut.** `fuel` (kg) et `fuel_fraction` (]0, 1]) laissent choisir la
  charge ; sans eux, l'appareil reçoit la capacité interne de son type, lue dans la base d'unités
  livrée (`dcsUnits.yaml`, champ `fuel_capacity` issu du `M_fuel_max` du datamine). Ces deux actions
  écrivaient `fuel = 0` jusqu'à la 6.15.1, ce qui veut dire **aucun carburant** : mesuré en jeu le
  2026-08-18, un KC-135 et ses deux F-15C d'escorte créés à 20 000 ft piquaient au sol dès leur
  apparition, réacteurs éteints. Un départ au parking masquait le défaut, DCS remplissant les
  réservoirs d'un appareil garé depuis le stock de la base. Un type inconnu de la base — un mod tiers
  — est créé **sans clé `fuel`** (DCS applique alors son propre défaut) et l'appelant est **averti**,
  plutôt que de se voir inventer un chiffre.
- Un théâtre sans capture, un aérodrome inconnu, ou trop peu de places libres sont refusés en nommant
  la cause. Assigne le pays à son camp dans `coalitions`.
- **Un AWACS a son datalink allumé.** Avec `task: "AWACS"`, le premier point reçoit en tête l'action
  `EPLRS` activée, avec le `groupId` du groupe, comme l'éditeur de mission le fait pour tout nouvel avion.
  Sans elle, l'AWACS n'envoie aucun contact au datalink des F-16C et F/A-18C (mesuré sur DCS 2.9.33,
  lot FEAT-AWACS-EPLRS-IN-EDITOR).
  Les composites passent par le même code (`insert_air_group_into_content`), mais aucun ne pose d'AWACS : le groupe aéronaval n'a qu'un ravitailleur S-3B et un hélicoptère de sauvetage.
  Pour l'éteindre, une action `eplrs` à `value: false` avec `edit_route`.

### `remove_group` (lot FIX-MCP-AUTHORING-GAPS, ticket 02)

Écriture. **Retire un groupe** de la mission — la seule édition au niveau groupe qui manquait au
catalogue, alors qu'`edit_zone` et `edit_map_drawing` ont tous deux un `remove: true`. Cible un
dossier (durable) ou un `.miz` (transitoire), sauvegarde horodatée avant écriture.

```json
{"target": "chemin/vers/dossier-mission", "group_name": "Texaco"}
```

- **Renumérote ce qu'il laisse derrière lui.** C'est la raison d'être de l'action : supprimer un bloc Lua
  à la main laisse la liste englobante numérotée `1,3,4`, ce que Lua charge sans broncher et sur quoi
  le **build** meurt (`AttributeError: 'int' object has no attribute 'get'`), à une ligne qui ne
  désigne pas l'édition. Trois builds corrompus le 2026-08-18 venaient de là — et la rustine de
  l'époque, une regex de renumérotation calée sur la seule indentation, a aussi renuméroté `units` et
  `route.points`. Les survivants gardent leur ordre et sont ré-indexés à partir de 1.
- **Le dernier groupe d'une catégorie fait disparaître la clé `group`**, au lieu de laisser un
  conteneur vide — la forme exacte qu'un lecteur en aval prend pour une liste
  (`FIX-GROUP-CONTAINER-SHAPE`).
- **Nom exact exigé.** Un fragment est refusé, comme pour `set_group_properties` : une suppression
  qui atterrit sur le premier groupe correspondant n'est pas rattrapable. Un nom introuvable liste ce
  qui existe, et **rien n'est écrit**.
- **Un nom porté par plusieurs groupes est refusé**, en listant leurs `groupId` : `group_id` désigne celui à retirer, l'autre reste.
  Avant, l'action les retirait tous et n'en annonçait qu'un.
- **Nomme ce qu'il casse, sans refuser** — le créateur de mission veut peut-être précisément ça :
  une combat zone qui capture le groupe par préfixe de nom, une tâche `Escort` qui pointe vers son
  `groupId` (y compris imbriquée dans un `ComboTask`, la forme réelle de DCS), et une entrée
  `modules.ASSETS.assets` de `mission.yaml` qui le nomme. Cette dernière n'est vérifiable que sur une
  cible **dossier** : un `.miz` ne porte pas de `mission.yaml`.

### `validate_group_name` (vague 6)

Lecture seule. Confronte un nom proposé aux motifs réservés (préfixes
`veafSpawn-`/`OnDemand-`/`VEAF-placeholder-`, marqueurs `#veafInterpreter[...]`/`#command=`,
syntaxe de déploiement QRA, noms CAS fixes) et, avec `miz_path`, le **piège de capture combat
zone** (nom commençant par une trigger-zone existante). `expected_combat_zone` supprime
l'avertissement pour la zone intentionnellement visée. Partage le module
`veaf_mission_mcp.group_naming` avec `add_group`.

```json
{"name": "combatZone_North-tanks", "miz_path": "chemin/vers/mission.miz"}
```

### `add_trigger_zone` (vague 2)

Écriture. Insère une **zone de déclenchement circulaire** nommée dans `mission.triggers.zones`,
avec un `zoneId` neuf, en place et sauvegardée d'abord. C'est la zone qu'une combat zone VEAF
référence : combinée à `add_group`, elle permet de poser une combat zone complète (la trigger
zone que `group_validation` exige + les groupes à l'intérieur). Pas de déduplication.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "name": "combatZone_North",
  "position": {"x": 1000.0, "y": 2000.0},
  "radius": 3000,
  "hidden": false
}
```

### `add_startup_script_trigger` (vague 2)

Écriture. Ajoute un trigger **« au démarrage de la mission »** qui exécute un script — pour
outiller une mission **vanilla ou CTLD** avec du scripting sans passer par l'onglet Triggers de
l'éditeur DCS. Généralise `inject_dcs_bridge_trigger` et le chargement static/dynamic VEAF
([ADR 0004](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0004-dynamic-script-loading.md)). Contrairement à ce helper (qui insère en
position 1 et renumérote tout), cette action **ajoute à la fin** (index libre suivant) — aucun
trigger existant n'est renuméroté. Trois modes :

- **`inline`** — exécute du Lua fourni (`inline_lua`) via `a_do_script`.
- **`file_static`** — embarque un fichier `.lua` (`source_path`) dans le `.miz`
  (`l10n/DEFAULT/<nom>.lua` + entrée `mapResource`) et le charge via `a_do_script_file`.
- **`file_dynamic`** — charge un `.lua` depuis un chemin disque à l'exécution (`runtime_path`)
  via `loadfile`, sans rien embarquer.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "mode": "file_static",
  "comment": "load my script",
  "source_path": "C:/scripts/myscript.lua"
}
```

Sauvegarde horodatée avant écriture ; pas de déduplication.

## Édition des fichiers Lua embarqués (vague 3)

Troisième famille d'actions : éditer le **texte** des fichiers `.lua` embarqués dans le
`.miz` (`l10n/DEFAULT/**/*.lua`), **sans rebuild** — ni les tables brutes `mission.lua`
(editor-parity), ni le pipeline `mission.yaml` (action VMCT). Brique commune :
`mission_tools.miz_tools.rewrite_miz_members` recopie l'archive verbatim et ne remplace que les membres
ciblés (aucune re-sérialisation des tables Lua). Sauvegarde horodatée avant chaque écriture.

### `replace_in_mission_files` — search/replace générique

Remplacement texte ou regexp, **restreint à `l10n/DEFAULT/**/*.lua`** (jamais `mission`/
`options` ni les binaires). `files` est un glob appliqué au chemin relatif sous
`l10n/DEFAULT/`.

```json
{
  "miz_path": "chemin/vers/mission.miz",
  "search": "debug",
  "replace": "info",
  "files": "veaf-*.lua",
  "regex": false
}
```

Retourne `{files_changed, total_replacements}`.

### Réglages VMCT (`veaf-config.lua`)

Actions sémantiques qui éditent `l10n/DEFAULT/veaf-config.lua` (config VEAF générée au build).
Chacune **remplace la ligne si elle existe, sinon l'insère** en tête (avant l'init des
modules) :

- `set_log_level(level)` → `veaf.ForcedLogLevel = "<level>"` (parmi error/warning/info/debug/trace).
- `set_module_enabled(module_id, enabled)` → `veaf.setConfig("<MOD>", "enable", <bool>)`.
- `set_security_disabled(disabled)` → `veaf.SecurityDisabled = <bool>`.
- `set_veaf_config(key, value)` → `veaf.config.<key> = <scalaire Lua>`.

### Coalition d'un aérodrome

- `set_airbase_coalition(folder_path, name, coalition, dynamic_spawn=True)` — assigne durablement un
  aérodrome DCS à une coalition, dans un **dossier de mission** ; `dynamic_spawn=False` laisse ses
  slots dynamiques fermés (une base ennemie).
- `list_airfield_aircraft(mission_path, airfield, coalition?)` — lecture seule : les types d'appareils
  qu'un aérodrome peut offrir en slots dynamiques, **tels que le build les écrit** (`F-16C_50`, `AV8BNA`),
  chacun avec son gabarit. Source : le catalogue que le build injecte (`src/dynamic-slot-templates.yaml` du
  dossier, sinon celui livré, réduit à `mission.era` pour une mission WW2 ou COLD_WAR), pour la coalition qui possède la base ou celle
  demandée, et seulement les types que la base peut garer (`parkable_kinds`). Le build garnit une base de
  son camp avec tous ces types, sauf si `src/warehouses.yaml` donne pour elle une liste `aircrafts:`, qui les
  remplace et que l'action ne lit pas ; une base neutre n'en offre aucun, et sa réponse porte une `note` qui
  le dit. La recette n'édite plus `src/warehouses.yaml` à la main.

> ⚠️ La coalition d'un aérodrome vit dans `warehouses.airports[<id>].coalition`, **pas** dans
> `mission.coalition`. Poser une unité à côté d'une base ne la fait donc jamais changer de camp :
> c'est cette action qu'il faut. Elle résout le nom de l'aérodrome en identifiant via le théâtre de
> la mission, pose la coalition, et **active les slots Dynamic Spawn** de la base (le build les
> approvisionne ensuite), sauf si `dynamic_spawn` est faux. Sauvegarde préalable, comme les autres
> actions d'édition.
>
> `dynamic_spawn: false` inscrit aussi la base sous `<camp>.exclude_airports` dans
> `src/warehouses.yaml`, et `true` l'en retire : le build ouvrait toute base d'un camp déclaré sans
> liste `airports:`, `dynamicSpawn = false` ou pas (`FIX-SCRATCH-MISSION-FINDINGS` ticket 15). Rien
> n'est écrit si le fichier manque (l'étape ne tourne pas) ou si le camp n'y est pas déclaré (le
> déclarer ouvrirait toutes ses bases).

### Campagne multi-missions

- `campaign_status(campaign_folder)` — où en est la campagne : missions appliquées, propriétaire, force de garnison, type et voisins de chaque zone, réserves, objectifs atteints ou non, changements de la dernière mission. Lecture seule.
- `campaign_apply(campaign_folder, state_file)` — fusionne le fichier d'état d'une mission jouée, joue le tour entre les missions, juge les objectifs, écrit et rend le débriefing FR/EN ; refuse un fichier déjà appliqué, d'une autre campagne ou qui saute une mission, sans rien écrire.
- `campaign_next(campaign_folder, players?, result?, refresh_briefing?)` — crée (copie de `template/`) ou rafraîchit `missions/mission-NN/mission` : aérodromes à leur propriétaire par `set_airbase_coalition`, `src/campaign-data.yaml`, module `CAMPAIGN` dans `mission.yaml`, et, sur un dossier qu'il crée, la situation stratégique comme briefing et la date, l'heure et la météo fixées dans la mission (une seule mission, sans variante ; date du lendemain de la mission précédente, heure solaire calculée sur le terrain de la campagne, météo tirée sol visible) ; écrit à côté le document de briefing stratégique, et le briefing de mission si la mission est construite ; rend le dossier, `conditions`, les documents et la partie factuelle du briefing stratégique en FR et EN. Sa description demande à Claude de fixer date et heure selon l'avancée de la campagne et de garder le sol visible, et de demander combien de joueurs sont attendus ce soir : `players` (un nombre, ou une fourchette `"5-7"`, qui prime sur le `players` de `campaign.yaml`) écrit le bloc `opposition:` de la mission. `result` (campagne de missions enchaînées, `sectors` dans `campaign.yaml`) : le `persistent.result` de la mission gagnée, inscrit dans `campaign-registry.yaml` avant de construire le secteur suivant ; une défaite est rejouée. `refresh_briefing` réécrit le briefing DCS d'un dossier qui existe ; sans lui, `stale_briefing` nomme les champs gardés qui ne sont plus à jour.
- `campaign_briefing(campaign_folder)` — écrit `missions/mission-NN/<opération>_mission-NN_briefing-campagne.pptx` et sa carte stratégique à partir de la campagne (les faits) et de `briefing.yaml` (la prose) ; rend les chemins, le nombre de pages, si la prose était là, si la carte a dû se passer de tuiles, les sections que `briefing.yaml` peut contenir, et `mission_deck` : le briefing de mission (`<opération>_mission-NN_briefing-mission.pptx`, cartes tactiques), lu dans la mission construite — `None` et un avertissement qui dit comment construire tant qu'il n'y a pas de `.miz`. Sa description porte les règles d'écriture : un briefing de situation militaire, aucune mécanique de jeu hors de l'annexe, l'ennemi réduit à un renseignement inégal.

- `campaign_init(campaign_folder, example?)` — avec `example` (`persistent` ou `multi-mission`), sur un dossier sans `campaign.yaml` : copie l'exemple livré (`published/src/defaults/campaign-folder-persistent` ou `campaign-folder`, sinon celui du dépôt) en créant le dossier, sans tirer d'état, et rend `{started: false, copied}`. Sans `example` : `campaign init`, l'état de départ tiré de `campaign.yaml`, et rend `{started: true, state_file, warnings}`. N'écrase jamais un `campaign.yaml` ni un état (lot FEAT-PERSISTENT-CAMPAIGN-AI).
- `campaign_validate(campaign_folder)` — `campaign validate` : rend `{valid, errors, warnings}`, sans lever d'erreur sur une campagne invalide.

Chacune est la commande `veaf-tools campaign` correspondante (`campaign_manager.CampaignWorker`), qui rend des données au lieu de les afficher ; la copie de l'exemple est `CampaignWorker.scaffold`, que la ligne de commande n'expose pas. Voir [Campagne multi-missions](../mission-maker/CAMPAIGN.md) et [Campagne persistante](../mission-maker/PERSISTENT_CAMPAIGN.md#with-an-ai).

### FARP

- `add_farp(target, name, position, coalition, country_id, country_name, farp_type="FARP",
  frequency_mhz=127.5, modulation="AM", callsign_id=1, ammo_dump=True, keep_position=False)` — un
  FARP **complet** : le statique
  d'héliport (`category = "Heliports"`, `shape_name` du type), sa radio et son indicatif, et l'entrée
  d'entrepôt `warehouses.warehouses[<unitId>]` qui permet de s'y ravitailler. `add_group` en `static`
  ne posait que l'objet (ticket 19). Forme mesurée sur les 372 héliports des missions de
  `D:\dev\_VEAF`. Le `farps:` de `warehouses.yaml` l'approvisionne ensuite au build, comme une base.
  Par défaut, son **dépôt de munitions** (`FARP Ammo Dump Coating`, `<nom> - Ammo`, 120 m à l'est,
  `Fortifications` / `SetkaKP` comme les 68 des missions OT) que CTLD prend comme point de chargement ;
  `ammo_dump=False` s'en passe (`FIX-OPEN-TRAINING-SYRIA-FINDINGS` ticket 05). Un héliport en mer
  (sol à 0 m sur la grille d'altitude) est signalé (ticket 04).
  Le pad est vérifié (`FIX-FARP-PLACEMENT` ticket 01) : là où le catalogue de sol dégagé couvre l'endroit, un pad dans les arbres ou les bâtiments est déplacé avec son dépôt sur le sol dégagé le plus proche, à 1 km au plus (`keep_position=True` refuse le déplacement et se contente d'avertir) ; là où la grille d'altitude le couvre, plus de 3 m de dénivelé entre le centre et un anneau à 40 m est signalé comme une pente.
  Là où ni l'un ni l'autre ne couvre l'endroit, l'avertissement dit ce qui n'a pas été vérifié et donne la commande [`veaf-tools dcs farp-spot`](../CLI_REFERENCE.md#farp-spot), qui cherche dans DCS une place plate et dégagée ; `position` dans le résultat dit où le pad est allé.
  Ni la grille ni le catalogue ne voient un lac ou une rivière (la grille ne connaît que la mer) : le résultat porte toujours `surface_check`, qui le dit et redonne cette commande (`FIX-OPEN-TRAINING-FALKLANDS-FINDINGS` ticket 03). Une fréquence qui est celle d'une tour d'un aérodrome du théâtre, dans la même bande (`AM` : `vhf` et `uhf` ; `FM` : `fm`), est signalée avec le nom de l'aérodrome.
  Retirer les arbres autour du pad par un trigger (ticket 02) a été essayé puis retiré : l'action DCS « SCENERY REMOVE OBJECTS ZONE » n'a enlevé aucun arbre, ni sur MarianaIslands ni sur Caucasus (limitation connue `scenery-remove-objects-zone-leaves-the-forest`).

### Groupe aéronaval, slots sur le pont, sons (FIX-OPEN-TRAINING-PROMPT-FINDINGS)

- `add_carrier_group(mission_path, coalition, country_id, country_name, name, position, heading_deg,
  speed_kt, carrier_type="Stennis", carrier_name, escorts, tower_mhz, tacan_channel, tacan_callsign,
  icls_channel, link4_mhz, recovery_tanker, tanker_*, rescue_helicopter)` — le porte-avions (et ses
  escorteurs) en route, sa radio sur l'unité (hertz), `ActivateBeacon` (TACAN, `system` 3),
  `ActivateICLS`, et sur un pont à brins d'arrêt `ActivateLink4` + `ActivateACLS` ; les groupes
  `<unité> S3B-Tanker` (tâche `Tanker` + TACAN Y) et `<unité> Pedro` que `veafCarrierOperations`
  cherche par leur nom ; l'entrée `warehouses.warehouses[<unitId>]`. Les tâches ATC sont écrites **au
  premier point de route et dans le `tasks` du groupe** : sur 218 groupes mesurés, 120 les rangent au
  groupe, 55 sur la route, 43 aux deux, et `veafCarrierOperations` ne lit que le groupe ; lequel des
  deux DCS exécute n'a pas été mesuré.
- `add_air_group(..., start="deck-cold"|"deck-hot", carrier=<unité navire>)` — premier point lié au
  navire (`linkUnit` = `helipadId` = son `unitId`), places de pont numérotées à la suite ; refusé si
  l'appareil ne peut pas à la fois décoller de ce pont et y apponter (`TakeOffRWCategories` /
  `LandRWCategories`, capturés dans `dcsUnits.yaml`).
- `add_sound(mission_path, sound_path, resource_name)` — copie un `.ogg`/`.wav` dans `l10n/DEFAULT` et
  le déclare dans `mapResource` sous `MCP_Sound_<nom>` ; `edit_route` `transmit_message` le diffuse
  (`TransmitMessage` enveloppé, `file` = la clé, `loop`, `duration`, `subtitle` écrit au dictionnaire).
- `set_briefing_picture(mission_path, source_path, side, resource_name)` — copie un `.png`/`.jpg` dans `l10n/DEFAULT`, le déclare dans `mapResource` sous `MCP_Picture_<nom>` et ajoute la clé au `pictureFileNameB` / `R` / `N` du camp, en gardant les images qu'il avait (FIX-DEMO-MISSION-FINDINGS 07).
- `build_mission_briefing(mission_path, title, strategic_situation, context, mission_bullets, objectives, threats, air_opposition, air_defences, other, deployment, waypoint_notes, flights, code_words, recon_folder, diversions, kneeboard, kneeboard_only, sheets, pilots, loadouts, basemap, side)` — le briefing VEAF d'une mission à objectifs, sans script (FEAT-MCP-MISSION-BRIEFING) : `docs/<mission>_briefing.pptx`, son PDF `docs/<mission>_briefing.pdf` (dessiné par `fpdf2` avec la police DejaVu embarquée : mêmes pages et mêmes mots, mise en page propre, aucun Office requis ; `pdf_pages` dans le résultat), `docs/maps/` et les images de briefing DCS, dans le dossier **et** le `.miz` construit, en tête de `pictureFileNameB` / `N` sous des clés `MCP_Briefing_*` remplacées à chaque appel. L'assistant passe les mots ; le reste est lu dans le `.miz` construit (`mission_briefing/`), dont les presets injectés (`Radio[n].channelsNames`) pour le plan de fréquences. `basemap: topo` prend les tuiles OpenTopoMap, avec leur crédit et leur dossier de cache.
  FEAT-OPEN-TRAINING-KNEEBOARD : `kneeboard_only` n'écrit que le kneeboard — ni deck, ni PDF, ni image de briefing DCS, celles de la mission laissées telles quelles, `deck` et `pdf` à `null` — et fait le kneeboard d'une Open Training : ni carte de vol ni route (les routes des templates de slots dynamiques n'en sont pas), les zones nommées par leur titre, aucune rotation sur l'axe d'attaque (chaque carte prend son cadre le plus serré), et la liste des cibles devient la liste des zones — sous chaque titre, la tâche (le chemin du menu F10 qui démarre la zone), puis le centre de la zone en DDM, MGRS et bullseye : 5 pages pour les 26 zones de l'OT Caucase, au lieu de 19 avec une ligne par unité. `sheets` (`title`, `paragraphs`) ajoute des fiches de texte libre en tête du kneeboard, dans les deux modes, mises en page par `text_pages` ; le deck et le PDF ne les reprennent pas. Le prompt Open Training s'en sert (section 4.15).
  FEAT-OBJECTIVE-BRIEFING-QUALITY : `strategic_situation` et `deployment` font chacun leur page, omise vide ; une chaîne est de la prose, ses paragraphes séparés par une ligne vide (`mission_bullets` en chaîne perd ses tirets) ; `flights` nomme les vols d'un package en slots dynamiques, listés sous leur base au lieu des types qu'elle offre ; `waypoint_notes` (par nom de waypoint) va sur les fiches « étape par étape » du plan de vol.
  La carte générale est cadrée par `MapCanvas(width=…, rotation=…)` : au moins 2000 px, symboles à l'échelle, tournée par `best_rotation` quand le cadre 2:1 y gagne 15 %, flèche nord, clé dessinée dans la carte ; les zooms portent un encart (`Inset`). Les cibles et les étapes sont des `CardSection` (`mission_briefing/briefing_cards.py`), dessinées dans le deck et le PDF ; le deck et le PDF embarquent les cartes en JPEG.
  FEAT-OBJECTIVE-MISSION-V2 : une carte « zone des combats » (`render_overview_map(combat_area=True)`, `docs/maps/combat-area.png`, aussi image de briefing DCS) suit la carte générale ; les cartes du kneeboard sont tournées axe d'attaque vers le haut (`attack_axis_rotation`, cap vrai de la base aux objectifs), flèche nord sur chacune ; `code_words` (`word`, `meaning`, `who`) fait une page « Mots-codes » après le déploiement, et une page de kneeboard.
  FIX-BRIEFING-PARITY-MARTEAU : la carte générale cadre le théâtre (bases, ravitailleurs, AWACS, centres des QRA, lignes dessinées sur la carte par le camp des joueurs), les QRA en tirets orange, la portée d'un SAM en contour sur une teinte légère ; un objectif porte le nom du point du plan de vol qui le couvre (`objective_waypoint`), la route hélicos est verte en tirets ; la zone des combats ajoute les unités au sol alliées, le JTAC (groupe nommé `JTAC…`), les axes des groupes routés et la portée sur l'étiquette de chaque menace (`ground_picture`). Une cible est une unité quand ses unités portent un nom donné par l'auteur, sinon son type ou la famille de sa commande de spawn VEAF, avec son rôle (attributs DCS) et son bullseye ; `objectives[].flights` donne le « Pour : » d'un objectif. Avec une opération dans `mission.yaml`, ses tâches sont les objectifs principaux, les autres secondaires, une zone enchaînée nulle part. Avec `flights`, le plan de fréquences et la carte de vol des planchettes suivent les types que volent les vols, un bloc par plan radio. PDF aligné à gauche ; ATO, déploiement (`<quand> — <qui> : <quoi>`) et mots-codes en tableaux. `waypoint_notes` accepte `{"plane": {…}, "helicopter": {…}}` ; `kneeboard_replace` retire les pages de planchette qui ne sont pas de l'outil (dossier → `.veaf-backups/kneeboard-<date>/`, et chaque `.miz`).
  FIX-BRIEFING-PARITY-MARTEAU-2 : la carte générale dessine et cadre les bases de départ (en slots dynamiques, celles des vols de `flights`, positions de `airdrome-positions.yaml`) et les terrains ennemis, le niveau de vol des ravitailleurs, et laisse de côté une ligne dessinée qui ne fait que retracer une route ; chaque route part de la base de ses vols. La zone des combats nomme les objectifs comme le plan de vol et n'a plus les arcs QRA ; une clé plus haute que 40 % de la carte passe sur deux colonnes, dans le coin que les étiquettes laissent libre, au-dessus de l'échelle et du crédit. Un bloc de fréquences dit quels vols le portent sur quelle radio. `objectives[].status` (`main`, `secondary`, `prerequisite`) l'emporte sur l'opération. La carte de vol des planchettes est un tableau avec l'altitude. L'ATO donne le niveau des ravitailleurs ; `support` (`callsign`, `role`, `frequency`, `details`) y ajoute un JTAC, le fat cow, un GCI.
  FIX-BRIEFING-MAGNETIC-HEADINGS : tous les caps et gisements bullseye que le briefing imprime sont magnétiques, `°M`, comme les lisent les cockpits (le manuel du F-16C donne le bullseye « in degrees magnetic » ; le F/A-18C affiche du magnétique sauf TRUE choisi sur le HSI) : le cap vrai sur l'ellipsoïde WGS84 moins la déclinaison du World Magnetic Model au mois et à l'année de la mission, le modèle qu'utilise DCS (`veaf_libs/magnetic.py`). Ils étaient pris sur la grille DCS, qui n'est ni l'un ni l'autre : 6,9 degrés d'écart sur le Golan. Le cap d'un porte-avions et celui d'une photo de reco sont sur la grille dans la mission et dans la fiche, comme les tiennent l'éditeur de mission et la caméra DCS : ils sont tournés en magnétique là où ils se trouvent, dans les légendes et sur le bandeau de la photo (dont la rose pointe le nord vrai, comme les cartes). Les distances sont mesurées sur l'ellipsoïde WGS84, et non plus sur la grille, qui les gonflait de son échelle (0,1 % sur le Golan, 1 % à Tbilissi).
  **Photos de reconnaissance** (`mission_briefing/briefing_recon.py`) — l'interface que le lot en jeu remplit : un dossier (`recon_folder`, relatif au dossier de mission ou absolu ; `docs/recon/` par défaut, ignoré s'il n'existe pas) de paires `<stem>.jpg` (ou `.jpeg`) + `<stem>.json`, UTF-8 :
- `build_mission_promotion(mission_path, title, event, tagline, pitch, program, practical, aircraft, closing, calendar_url, briefing_url, recon_folder, side)` — l'annonce d'une mission construite (FEAT-OBJECTIVE-MISSION-V2) : `docs/poster.jpg` (1920 × 1080), `docs/calendar-banner.jpg` (2400 × 432, le 5,55:1 du calendrier VEAF) et `docs/discord-post.md`, refusé au-delà des 2 000 caractères de Discord (`mission_briefing/mission_promotion.py`). Fond : la première photo de reco (par `order`) étalonnée, ou la carte ; la carte « zone des combats » de `build_mission_briefing` et la photo épinglées. Les lignes pratiques du message viennent du `.miz` construit (théâtre, moment de la journée, ciel, bases à slots dynamiques ou vols). `event` (date et heure locales) et les liens sont des paramètres, jamais inventés : absents, c'est dit dans `warnings`. Le résultat rend le texte (`discord_post`, `discord_chars`).

  | clé | requise | sens |
  |---|---|---|
  | `zone` | oui | la zone de combat de l'objectif, comme `objectives[].zone` (casse ignorée) |
  | `title` | oui | la légende, dans la langue de la mission |
  | `heading` | non | cap de la caméra, en degrés sur la grille de la mission comme la caméra DCS le tient (ce qu'écrit `veaf-tools dcs recon-shoot`) : l'axe de la photo ; imprimé magnétique, `°M` |
  | `pitch` | non | inclinaison, degrés, négative vers le bas |
  | `x`, `y` | non | position de la caméra, coordonnées carte DCS (x nord, y est) ; imprimée en DMS |
  | `altitude_m` | non | altitude de la caméra, mètres ; imprimée en pieds |
  | `order` | non | tri dans la zone (puis nom de fichier), 0 par défaut |

  Après le zoom de chaque objectif, ses photos deux par diapositive (deck et PDF) et deux par page de kneeboard, légendées « titre — cap 095°, piqué -12°, depuis <DDM>, <ft> » selon ce que la fiche donne. Dans le kneeboard d'une Open Training (`kneeboard_only`), la photo unique d'une zone se place sous son zoom, sur la même page. L'index `recon.json` que `veaf-tools dcs recon-render` écrit à côté est ignoré. Une photo sans fiche, une fiche sans photo, sans `zone` ou `title`, ou d'une zone qui n'est pas un objectif : ignorée, dans `warnings`.
  **Deux photos par objectif au plus** (une par défaut) : au-delà, les suivantes dans l'ordre (`order`, puis le nom) sont ignorées, dans `warnings` — *Marteau du Golan* en avait six pour un seul objectif. Le résultat liste les photos prises dans `recon`.

### Open Training Syrie (FIX-OPEN-TRAINING-SYRIA-FINDINGS)

- **Indicatif tiré du nom** : un vol occidental nommé comme son indicatif (`Texaco 2`, `Magic 1`) reçoit
  cet indicatif (`Texaco21`) si la famille convient à la tâche et que le vol est libre ; sinon la règle
  d'avant (première famille libre) et un avertissement qui dit pourquoi. Un vol d'IA à tâche de combat
  (`Escort`, `CAP`, `CAS`, `SEAD`…) sans `pylons` est signalé (ticket 01).
- `set_unit_properties` : `callsign.name` sans chiffres est complété (`Texaco` → `Texaco21`) ; `pylons`
  prend `{station: CLSID}` comme `{station: {CLSID: …}}` et refuse toute autre valeur en nommant la
  station (ticket 02).
- `create_qra` n'écrit plus `simple_groups` quand `groups_by_enemy_count` est donné : à côté de paliers,
  ils ne décollent jamais (ticket 03, mesuré dans `test_veafQraManager.lua`).
- **Contrôle de surface** : `add_group`, `create_combat_zone`, `add_farp` et le déplacement de
  `set_group_properties` signalent un véhicule, un statique ou un FARP à 0 m (en mer) et un navire au-dessus
  de 0 m (à terre), là où le théâtre a une grille d'altitude ; sinon « surface not checked ». 3 m est de la
  terre : DCS ne descend jamais sous 0 (ticket 04).
- `add_air_group(task="AFAC")` — un **drone laser** comme ceux de GermanyCW-v6 : premier point avec
  `SetUnlimitedFuel` puis une orbite `Circle` à l'altitude et la vitesse du groupe, **seulement pour un départ en l'air** (`start: "air"`) ; sur un autre départ, aucune orbite n'est écrite et l'action rend un avertissement. Le marquage est celui de
  CTLD, par l'entrée `modules.ASSETS` (`jtac`, `freq`, `mod`) ; CTLD le remonte à `JTAC_droneAltitude`, il ne
  désigne que des véhicules, à 10 km (ticket 06).
- `geocode` : une requête par seconde au plus (Nominatim) ; un 429 attend ce que demande `Retry-After`
  (30 s au plus) une fois, puis le refus revient en `found: false` dit en clair. Cinq candidats demandés, un
  lieu nommé préféré à une route ou une région ; `osm_class` / `osm_type` dans la réponse, et un
  avertissement quand c'est une route ou une région (« Al-Kiswah » → une rue d'Amman) (ticket 07).
- `list_unit_types` donne `threat_range_m` / `detection_range_m` (mètres, `ThreatRange` / `DetectionRange`
  du datamine, les cercles de l'éditeur) pour chaque unité qui en a ; `dcsUnits.yaml` les porte, régénéré
  par `veaf-build update-dcs-data --units` (ticket 08).
- **Emports DCS par nom** : `add_air_group`, `create_qra` (par groupe) et `create_cap_mission` prennent
  `payload`, le nom d'un emport que l'éditeur propose (`list_payloads`), à côté de `pylons` et
  `loadout_from` — un seul des trois. Source : `MissionEditor/data/scripts/UnitPayloads` d'une
  installation (613 emports, 45 types), le datamine n'ayant pas ces fichiers (ticket 09).
- `repair_static_shapes(target)` — complète le `shape_name` de chaque statique posé sans (avant 6.26)
  depuis la base d'unités, dit ce qu'il a complété et les statiques dont le type n'a pas de forme connue ;
  n'écrit rien s'il n'y a rien à compléter. Le message de `validate` le nomme (ticket 17).
- Les sauvegardes d'un fichier de `src/mission/l10n/DEFAULT/` vont dans `.veaf-backups/` (elles restaient
  à côté et partaient dans le `.miz`), et une sauvegarde de dossier réécrit `mapResource` (tickets 15, 16).

### Open Training Mariannes (FIX-OPEN-TRAINING-MARIANAS-FINDINGS)

- `create_qra` : un groupe ne porte **aucune tâche** sur son point, quelle que soit sa `task` (`CAP` comme `Intercept`).
  Avec `task: "CAP"`, l'`EngageTargets` automatique de l'éditeur faisait voler la route telle quelle : un point, pas d'orbite, et l'intercepteur se posait au lieu de défendre sa zone (ticket 01).
- `add_carrier_group` : le ravitailleur embarqué prend la famille `Shell` en partant du vol 9 (`Shell91`, puis `Shell81` pour le porte-avions suivant), et `tanker_callsign` (`"Arco 5"`) en impose un ; le résultat le dit dans `tanker_callsign`.
  Les ravitailleurs nommés `Texaco 1`, `Arco 1` posés ensuite gardent le leur (ticket 02).
- `add_air_group` prend `loadout_from`, comme les composites : un groupe de la mission, puis des catalogues du dossier, puis des catalogues livrés (un template `veafSpawn-*`).
  C'est le seul emport sourcé d'un avion de module sans emport DCS nommé (J-11A, F-16C) ; un seul de `pylons`, `payload` et `loadout_from` (ticket 03).
- Catalogue livré des slots dynamiques : les templates J-11A portent l'emport air-air de l'Open Training Mariannes v5 (`veafSpawn-J-11A - FOX3 - ECM ON - Radar ON - HARD X1`), donc `loadout_from: "J-11A Template Red"` arme un vol.
  Les templates `A-4E-C`, `OV-10A` et `T-45`, trois mods, en sortent, et le build avertit quand un template nomme un type que la base d'unités DCS ne connaît pas (ticket 04).
- `describe_mission` lit un dossier de mission ; `describe_units` donne le `group_id` de chaque groupe et le `unit_id` de chaque unité (`edit_route add_task attack_group` prend le premier) ; `terrain_elevation` prend `mission_path` et y lit le théâtre (`theatre` reste possible) (ticket 05).
- `geocode` avertit quand il rend une île ou une zone pour un lieu qui s'y trouve : « Umatac, Guam » rendait le centre de Guam sans un mot (ticket 05).
- `add_group` et chaque groupe de `create_combat_zone` prennent `roe` (`weapons_free`, `return_fire`, `weapons_hold`) et `disperse`, écrits sur le premier point comme l'éditeur les écrit (`Option` 0 ; `Option` 8 sans valeur pour « ne se disperse pas »).
  `roe: "weapons_hold"` et `disperse: false` font une cible inerte (ticket 06).
- Sans grille d'altitude ou sans catalogue de terrain dégagé, l'avertissement de placement dit ce qui n'a pas été vérifié (la mer, les arbres, les bâtiments) et comment le vérifier : `veaf-tools dcs clear-ground-check` sur la mission construite.
  Sur MarianaIslands, rien n'est vérifié tant que les balayages n'ont pas été faits (limitation connue `marianas-placement-checks-nothing`, ticket 07).

### Réglages de la mission (FIX-SCRATCH-MISSION-FINDINGS ticket 07)

Ce que l'éditeur règle hors de tout groupe, et que GermanyCW-v6 a dû patcher par un sérialiseur Lua.
Chaque action vise un dossier de mission (durable) ou un `.miz`, sauvegardé avant écriture.

- `set_mission_date(target, date?, start_time?)` — `mission.date` (`AAAA-MM-JJ`) et
  `mission.start_time` (`HH:MM[:SS]`, l'horloge du théâtre). Les variantes météo gardent la main sur
  les deux.
- `set_bullseye(target, coalition, position)` — `mission.coalition.<camp>.bullseye`, d'où vient le
  waypoint BULLSEYE de chaque plan de vol.
- `set_route(mission_path, plan, points, coalition?, category?, aircraft_type?, country?)` — un plan
  de vol des joueurs dans le `src/waypoints.yaml` du dossier : les points dans l'ordre (x/y ou lat/lon),
  chacun posé au sol depuis la grille du théâtre, un nom répété au même endroit accepté (un retour au point de départ : HOME, IP, TGT, HOME) et refusé à un autre endroit, le plan remplacé avec ses
  anciens points ; les commentaires du fichier sont gardés. Rend le cap (magnétique, à la date de la mission) et la distance (sur l'ellipsoïde) de chaque branche,
  et nomme un plan qui l'emporterait encore (`WaypointsManager.get_flight_plan_for` : le plus
  spécifique, puis le premier déclaré).
- `set_briefing(target, sortie?, situation?, blue_task?, red_task?, neutrals_task?)` — les textes du
  briefing. Quand la table de mission porte une référence `DictKey_…`, le texte va dans
  `l10n/DEFAULT/dictionary` derrière elle, et la référence reste valide ; `write_mission_folder`
  réécrit désormais ce dictionnaire, seulement s'il change.
- `set_weather(target, metar?, temperature?, wind_speed?, wind_direction?, visibility?, cloud_type?,
  cloud_height?, precipitation?, fog_enabled?, clearsky?, reference_airfield?, wind_gust?, turbulence?,
  wind_veer?, wind_speed_2000?, wind_direction_2000?, wind_speed_8000?, wind_direction_8000?)` — la météo
  de la mission **de base**, dans les champs que DCS lit (ticket 19 : la mission vierge a ses nuages au
  sol, `Preset1` à 0 m). Même vocabulaire et même convertisseur que `versions[].weather`, donc un METAR
  marche aussi ; les variantes gardent la main au build.
  `wind_speed` est le vent **voulu à 10 m au-dessus du terrain de référence**, pas un réglage de DCS
  (FEAT-MISSION-WIND-CHECK) : la réponse donne `reference_airfield` (nom, altitude, comment il a été
  choisi), `simulated_wind` (le vent que DCS simulera au-dessus, par couche : sol, 1 000 et 3 000 ft sol,
  FL100, FL250) et des `warnings` — niveau de la mer pris faute de terrain, jet dans la couche basse, et
  avec un slot hélico, chaque endroit où le vent simulé dépasse 20 kt entre 0 et 600 m sol
  ([le vent](../mission-maker/concepts/weather-variants.md#wind)).
  Une direction `wind_direction_2000` ou `wind_direction_8000` donnée sans sa vitesse est appliquée à la vitesse par défaut de son niveau ; un seul réglage de vent (`wind_veer`, une de ces directions, `reference_airfield`) suffit à l'appel.

> Les **hashes de mot de passe** (`veafSecurity.password_L9[...]` / `password_MM[...]`) — un cas
> multi-lignes — ne sont pas couverts pour l'instant : seul le drapeau `SecurityDisabled` l'est.

## Actions VMCT sur `mission.yaml` (vague 4)

Quatrième famille — la première vraiment **VMCT** : éditer le **source déclaratif**
`mission.yaml` (ce que le build consomme pour *générer* le `.miz`), au lieu de patcher un
artefact déjà construit. Brique commune : `mission_tools.mission_yaml_editor` (mode round-trip
`ruamel.yaml`) qui **préserve commentaires, ordre des clés et mise en forme** — indispensable
pour un fichier source très commenté, édité à la main et tenu aligné sur le défaut livré.
Sauvegarde horodatée avant chaque écriture.

### `describe_mission_config`

Lecture seule. Liste le bloc `modules:` et, par module, son état : `mandatory` (clé nue),
`scalar` (booléen `MODULE: true/false`) ou `extended` (bloc de config imbriqué type
`COMBATZONE`/`CTLD`). Le pendant VMCT de `describe_mission`.

```json
{"mission_yaml_path": "chemin/vers/mission.yaml"}
```

### `set_mission_module`

Écriture. Active/désactive un module ou pose son bloc de config étendu, en préservant les
commentaires. `value` est soit un booléen (forme scalaire), soit un objet (bloc étendu). La clé
est **remplacée si présente, insérée sinon**. Pas de déduplication.

```json
{
  "mission_yaml_path": "chemin/vers/mission.yaml",
  "module_id": "COMBATZONE",
  "value": {"enabled": true, "combat_zones": [{"type": "zone", "zone_name": "CZ-Alpha"}]}
}
```

> Périmètre volontairement **générique** (toggle + pose de mapping) — pas de validateur de
> schéma par module : la forme du bloc de config passé reste la responsabilité de l'appelant
> (LLM), comme les types d'unités pour `add_group`.

### Parité recette / construit (vague 7)

Chaque réglage éditable sur le `veaf-config.lua` construit (vague 3) a son pendant **source**
`mission.yaml`, pour que les deux cibles soient accessibles. Actions séparées (cohérent avec
`set_mission_module`), sur la brique `mission_yaml_editor` :

| Réglage | Recette (`mission.yaml`) | Construit (`veaf-config.lua`) |
|---------|--------------------------|-------------------------------|
| Niveau de log | `set_mission_log_level` → `global_log_level` | `set_log_level` |
| Sécurité | `set_mission_security` → bloc `security:` (**+ hash de mots de passe**) | `set_security_disabled` |
| Paramètre arbitraire | `set_mission_setting` → `settings.<clé>` | `set_veaf_config` → `veaf.config.<clé>` |
| Activation de module | `set_mission_module` (vague 4) | `set_module_enabled` |
| Options imposées aux joueurs | `set_forced_options` → `mission.forced_options` | — (le build les écrit dans `forcedOptions` de la mission) |

## Oracle de connaissance métier (vague 5)

Les actions ci-dessus sont les **mains** (écriture) et les **yeux** (`describe_*`) du LLM. La
vague 5 lui donne un **cerveau** : des actions de **lecture seule** exposant la connaissance
DCS + VEAF nécessaire pour éditer correctement. Toutes lisent depuis les **sources canoniques**
que le build utilise déjà, donc **sans dérive possible** :

- Données DCS générées (`update-dcs-data` → `veaf_libs/data/dcsUnits.yaml`, publiées sur le
  GitHub VEAF) ;
- alias VEAF (`veaf_libs/data/veaf-units.yaml`) ;
- artefacts vendorisés (`vendored.yaml`, `check-vendored`) ;
- repos de datamining en amont (provenance).

Implémentation : `veaf_mission_mcp/oracle.py`. Le pendant « prose / comment raisonner » est le guide de création,
`veaf_mission_mcp/data/authoring-guide.md`, servi par `describe_authoring_guide` — le serveur = les mains, le guide
= le cerveau.

### `list_unit_types`

Lecture seule. Types d'unités DCS depuis la base générée, filtrables par `category` et/ou
`name_contains`. Pour que le LLM choisisse des types concrets.

```json
{"category": "Plane", "name_contains": "su-27"}
```

### `list_countries` (lot FIX-OPENCODE-TEST-FINDINGS)

Lecture seule, sans mission. Les pays DCS en `{id, name, short?}`, par id, depuis `veaf_libs/data/dcs-countries.yaml` : le `country_id` et le `country_name` que prennent `add_group`, `add_air_group`, `add_farp` et les composites.
`name_contains` cherche dans le nom, le nom de l'éditeur de mission et le code court.
Faute d'action, une IA lisait le fichier dans le dossier décompressé de l'exécutable.

```json
{"name_contains": "turk"}
```

### `list_payloads`

Lecture seule. Les emports par défaut que l'éditeur de mission propose pour un type d'avion d'IA, par
nom (« R-40T*2,R-33*4 » pour un MiG-31), avec leurs pylônes — ce que prend `payload` dans
`add_air_group`, `create_qra` et `create_cap_mission`. Sans `unit_type`, la liste des types qui en ont.
Lus dans `veaf_libs/data/payloads.yaml`, généré depuis une installation DCS
(`veaf-build update-dcs-data --payloads --dcs-path <DCS>`) : le datamine n'a pas ces fichiers.
Le générateur lit le dossier `UnitPayloads` de l'éditeur **et** celui de chaque module
(`CoreMods/**/UnitPayloads`) : les avions de module (P-51D, P-47D, Fw 190, F-16C, FA-18C…) y sont. Il
liste les rares fichiers qui sont du vrai Lua et non des données (un CLSID calculé depuis un `local`) et
laisse leurs types de côté — le Spitfire n'a aucun fichier dans l'installation. Les deux bombardiers IA
d'une mission WW2 n'en ont pas non plus : leurs emports par défaut (`Ju-88A4` « SC500*2,SC50*10 »,
`B-17G` « M64*12 ») sont écrits à la main dans `veaf_libs/data/payloads-ai-bombers.yaml`, lus dans le
`db.Units.lua` de l'installation.

```json
{"unit_type": "MiG-31"}
```

### `list_shortcuts`

Lecture seule. Le vocabulaire d'alias VEAF (`shilka`, `sa8`…) — alias d'unités
(`_spawn unit <alias>`) et de groupes composites (`_spawn group <alias>` : sites SAM, convois),
plus les raccourcis `#command` (`-samLR`, `-armor`…) avec `randomParameters` : la plage
`{min, max}` de chaque paramètre tiré à chaque usage — `-samLR` et `-samSR` lancent la même
commande et ne diffèrent que par leur plage `defense`. Filtrable par `name_contains`.

Chaque entrée porte une `era`, lue dans ce qu'elle fait apparaître et jamais saisie à côté
(`veaf_libs/shortcut_eras.py`) : `follows_era` (`-aaa`, `-samSR`, `-samLR`, `-samVLR`, `-armor`,
`-infantry`, `-transport`, `-combat`, `-convoy`, `-cas` : les unités viennent de tables indexées par
`mission.era`), `ww2` (`-freya`, `-wurzburg`, `-flak88`, `-lefh`, `-pak40`, `-wespe`), `post_ww2` (du
matériel fixe d'une époque postérieure : `-ewr`, `-arty`, `-sa6`…), `era_free` (rien n'apparaît) ou
`unknown` (`-jtac`, `-afac`, `-cargo` : non mesuré, donc non affirmé). `era` (`WW2`, `COLD_WAR`, `MODERN`)
garde ce qui vaut d'être proposé dans une mission de cette époque. `validate` avertit d'un `#command` ou
d'un `#veafInterpreter` à raccourci `post_ww2` dans une mission WW2.

### `describe_known_limitations`

Lecture seule. Pour la version de veaf-tools en cours, les entrées de
`veaf_libs/data/known-limitations.yaml` : les limites des outils pas encore corrigées
(`kind: tool`, retirées à partir de la version de leur `fixed_in`) et les comportements de DCS qui
ne lèvent aucune erreur (`kind: dcs`, toujours renvoyés, avec la date de leur mesure). Chaque
entrée : `id`, `kind`, `area`, `title`, `symptom`, `workaround`, éventuellement `cost` et `theatres`. Le
fichier est la seule source : `docs/agents/dcs-runtime-traps.md` en est généré.

Le texte entier fait environ 74 000 caractères, plus qu'un résultat d'outil n'en porte. **Sans argument,
l'action renvoie une liste courte** — `id`, `kind`, `area` et `theatres` s'il y en a, sans titre, environ 13 000 caractères — et le nombre d'entrées de chaque `area`. En profil compact, les identifiants seuls, groupés par `area` (`by_area`), environ 4 700 caractères (MCP-CONTEXT-BUDGET). `area` (`spawning`, `air-defence`, `players`, `radio`, `ground-ai`, `scripting`, `mcp`, `pipeline`, `runtime`),
`kind` et `theatre` resserrent cette liste et la gardent courte ; `theatre` écarte les entrées qui ne concernent que d'autres théâtres
(une entrée sans `theatres` vaut partout). Lisez en entier celles dont vous avez besoin avec `id` ou `ids` (une liste) ; `full: true` renvoie
tout ce qui est retenu. Une `area` revenait en entier : trois d'entre elles faisaient 46 000 caractères en un appel, portés jusqu'à la fin de la session (FIX-OPENCODE-TEST-FINDINGS).

```json
{"ids": ["ai-ground-start-needs-a-parking-capture"]}
```

### `describe_authoring_guide` (lot FEAT-AI-ASSISTANT-ANY-CLIENT)

Lecture seule. Le guide de création, `veaf_mission_mcp/data/authoring-guide.md`.
Sans paramètre, l'action le renvoie entier, `{"guide": …}`.
En profil compact, il fait 41 555 caractères d'un bloc ; sans paramètre, l'action renvoie alors `{"start_here", "guide", "sections", "read_more"}` (MCP-CONTEXT-BUDGET) : quand charger un prompt de mission, les sections dont toute mission a besoin (`recipe` — les appels d'une mission simple avec leurs paramètres, AWACS et ravitailleurs compris —, `report-back`), sans le préambule du guide, que `start_here` redit, et l'index des autres, `{id: when}` : chaque `id` avec quand lire sa section. La section `more` donne, avec leurs paramètres, les appels des paliers et du délai d'une QRA, des groupes au sol à des positions données, d'un statique, d'un JTAC et du briefing.
`section` lit une section ou une liste de sections ; `section: all` rend le guide entier, sans coupure.
Chaque titre `##` du fichier porte son identifiant (`{#combat-zone-vs-qra}`) et, juste dessous, une ligne `<!-- when: … -->` ; le serveur retire les deux avant de servir le texte.
Le build embarque tout le dossier `veaf_mission_mcp/data/` dans l'exe ; en développement l'action lit le fichier du paquet.

Les **consignes du serveur** (`instructions` du protocole MCP, envoyées au client à la connexion) demandent d'appeler cette action en premier, puis `describe_known_limitations`.
Elles tiennent en quelques lignes exprès : un client les met dans le prompt de chaque session, elles désignent donc le guide au lieu de le contenir.
Tous les clients n'en tiennent pas compte ; [la page d'installation](../mission-maker/AI_ASSISTANT_INSTALL.md#other-mcp-client) fait donc commencer la conversation par la demande explicite.

```json
{"section": "combat-zone-vs-qra"}
```

### `read_mission_file` / `edit_mission_file` (lot FEAT-AI-ZERO-SETUP)

Les sources YAML d'un dossier de mission — `mission.yaml` et `src/*.yaml`, rien d'autre, ni `..` ni chemin absolu — pour une IA sans accès direct aux fichiers.
En mode chat de Claude Desktop, une IA à qui l'on demandait de renommer une mission a répondu qu'aucune action ne le pouvait ; `mission.name`, `mission.era` et les fichiers `src/*.yaml` que la liste du guide lui demande d'adapter n'avaient aucune action.
`read_mission_file` renvoie `{file, first_line, last_line, total_lines, content}`, 400 lignes par défaut (`start_line`, `line_count`) : le catalogue de slots en compte 11 000.
En profil compact, une tranche s'arrête aussi avant 6 000 caractères, une ligne au moins : 400 lignes de `src/presets.yaml` en faisaient jusqu'à 13 823 (MCP-CONTEXT-BUDGET). On reprend à `last_line + 1`.
Ses lignes finissent par `\n`, quel que soit le fichier.
Sans `mission_path`, elle lit le gabarit livré avec les outils — ce que `scaffold_mission` pose : les templates de slots dynamiques, le plan de presets, `mission.yaml` avec l'exemple commenté de chaque module — et le dit par `shipped: true`, pour vérifier un plan avant qu'un dossier existe.
`edit_mission_file` remplace un passage exact (`search` / `replace`), refusé s'il apparaît zéro ou plusieurs fois, ou si le résultat ne se relit plus en YAML ; sauvegarde avant écriture.
Un `search` vide crée un fichier atteignable qui n'existe pas encore (rend `{file, created: true}`), et n'en écrase jamais un.
Un dossier de campagne — `campaign.yaml` sans `mission.yaml` — donne `campaign.yaml` et `briefing.yaml`, rien d'autre : sans eux, une IA partie de l'exemple de `campaign_init` ne pouvait pas le réécrire (lot FEAT-PERSISTENT-CAMPAIGN-AI).
Les fins de ligne sont comparées après normalisation, et le fichier garde les siennes : un passage recopié avec `\n` depuis un fichier CRLF était « introuvable » (FIX-OPENCODE-TEST-FINDINGS).
Implémentation : `veaf_mission_mcp/mission_files.py`.

```json
{"mission_path": "C:/VEAF/missions/convoi", "file": "mission.yaml", "search": "name: My-Mission", "replace": "name: helico_convoi_Montagnes"}
```

### `describe_mission_prompt` (lot FEAT-AI-ZERO-SETUP)

Lecture seule. Renvoie `{"kind", "lang", "prompt"}` : les consignes qui construisent une sorte de mission de bout en bout — les questions à poser, les règles de conception, l'ordre de construction.
`kind` vaut `objective` (une mission jouée une fois, en une séance), `open-training` (une mission d'entraînement VEAF sur une carte entière) ou `persistent-campaign` (une campagne persistante, fichier `new-persistent-campaign.<lang>.md`) ; `lang` vaut `en` (par défaut) ou `fr`.
Les prompts vivent dans `veaf_mission_mcp/data/mission-prompts/`, embarqués avec le guide ; ils étaient dans le `.prompts/` du dépôt, à coller par l'utilisateur.
Le guide de création envoie ici un utilisateur qui demande une nouvelle mission : « crée une mission » suffit.
Le prompt objectif vient en deux parties, coupées à une ligne `<!-- part: build -->` : `part: scenario` (par défaut, environ 13 000 caractères, qui finit en disant comment charger la suite) et `part: build`, une fois un scénario approuvé ; `part: all` renvoie les deux, d'un bloc et sans coupure.
Une partie vient entière. En profil compact, ou quand `section` est donné, elle vient par pages de sections numérotées entières, 7 000 caractères au plus mais une section au moins : le prompt Open Training faisait 55 635 caractères d'un bloc (MCP-CONTEXT-BUDGET).
Chaque page donne `sections` (l'index de sa partie : `id` et titre) et `next_section` tant que la partie continue ; `section` (`0`, `2.1`, `4.6`…, ou `intro`, le même numéro en français et en anglais) fait commencer une page n'importe où, et la page reste dans la partie de cette section.
`next_part: build` vient sur la dernière page du scénario.
Les sections 4 à 9, 21 000 de ses 34 000 caractères, ne servent qu'après l'approbation, et étaient portées à chaque tour de la discussion du scénario (FIX-OPENCODE-TEST-FINDINGS).

```json
{"kind": "objective", "lang": "fr"}
```

### `offer_clear_ground_check` (lot FEAT-CLEAR-GROUND-AT-AUTHORING)

Lecture seule, et **ne lance rien**. Sur un `.miz` construit, renvoie de quoi **proposer** à
l'utilisateur une vérification en jeu : la commande `veaf-tools dcs clear-ground-check` à lancer (elle
demande DCS), ce qu'elle fera, le nombre de véhicules et de marqueurs, et le critère de comptage. La
vérification sonde la position de chaque véhicule sur la mission d'arpentage **vide** : aucun véhicule
n'y existe, donc aucun n'est compté comme bloqué par ses voisins — le piège qui a faussé trois chiffres
publiés. Elle compare ensuite chaque réponse à ce que le catalogue avait prédit.

```json
{"miz_path": "chemin/vers/mission.miz"}
```

### `offer_scenery_lookup` (lot FEAT-OBJECTIVE-MISSION-PROMPT)

Lecture seule, et **ne lance rien**. Pour prendre un objet de la carte (un pont, un bâtiment de la
carte elle-même) comme objectif d'une zone de combat, il faut son identifiant DCS — le
`scenery_targets` de la zone n'accepte que ça, et ces identifiants n'existent que dans DCS. L'action
renvoie de quoi **proposer** à l'utilisateur la commande `veaf-tools dcs scenery-objects` (elle demande
DCS), qui liste les objets autour de chaque point avec leur identifiant, leur type et leur distance.
Rayon par défaut : 150 m.

```json
{"theatre": "Syria", "points": [{"x": -64230.0, "y": 352140.0, "radius": 100}]}
```

### `terrain_elevation` (lot FEAT-TERRAIN-ELEVATION)

Lecture seule, **sans DCS** : répond depuis la grille d'altitudes du théâtre, relevée une fois par
[`veaf-tools dcs terrain-sweep`](../CLI_REFERENCE.md#terrain-sweep) ou téléchargée parmi les grilles publiées au premier usage ([données de terrain](terrain-data.md)). Quatre questions, combinables
dans un même appel :

- `points` — l'altitude du sol en chaque point, en mètres et en pieds (l'altitude d'une cible) ;
- `route` — le sol le plus haut de chaque branche (le plancher d'une route basse altitude) ;
- `route` + `observers` — combien de mètres de chaque branche chaque radar ou SAM voit au-dessus du
  relief, dans sa portée, horizon radar de la Terre aux 4/3. Chaque point de la route doit alors
  porter son `alt` : une branche entre deux points `RADIO` (au-dessus du sol) suit le relief, toute
  autre va en ligne droite entre les deux altitudes ;
- `area` — le sol le plus haut par carré MGRS de 10 km (la grille F10) ou par quadrilatère de 30′.

**Relief seul** — ni bâtiments, ni pylônes, ni arbres — et interpolé entre deux échantillons : chaque
réponse porte le pas de la grille et cette mise en garde. Un point hors de la grille vaut `null`,
jamais 0. Sans grille pour le théâtre, la réponse est `available: false` avec la commande qui la
relève.

```json
{"theatre": "Caucasus",
 "route": [{"x": -281000, "y": 647000, "alt": 60, "alt_type": "RADIO"},
           {"x": -262000, "y": 690000, "alt": 60, "alt_type": "RADIO"}],
 "observers": [{"name": "SA-6 Kutaisi", "x": -284500, "y": 683500, "range": 25000}]}
```

### `describe_naming_conventions`

Lecture seule. Les **8 motifs de nommage réservés** (appartenance combat zone, préfixes
`veafSpawn-`/`OnDemand-`, marqueurs `#veafInterpreter[…]`/`#command=`, entrées de déploiement
QRA, noms CAS fixes…) avec, pour chacun, la règle et le module qui la consomme. À vérifier avant
un `add_group`.

### `describe_module`

Lecture seule. **Localisateur** (pas un validateur de schéma) : vérifie qu'un module VEAF existe
(via la liste canonique `lua_module_scanner`), renvoie sa page de doc, et — si `mission_yaml_path`
est fourni — son état activé. Les clés de config de chaque module vivent dans sa page de doc.
Il connaît aussi les scripts communautaires que le build embarque (CTLD, CSAR, STTS, TUM, MIST, Skynet) : `kind` vaut `veaf` ou `community`.

```json
{"module_id": "QRA", "mission_yaml_path": "chemin/vers/mission.yaml"}
```

## Composites — une passe, deux mondes (vague 8)

Actions haut niveau qui posent une **fonctionnalité complète** en un appel, sur un **dossier de
mission** : elles éditent la **source durable** (le `src/mission/` décompressé — zones/groupes — via
`mission_folder`, **et** `mission.yaml`), sans déclencher de build (un `veaf-tools mission build` ultérieur
produit le `.miz`). Elles orchestrent les primitives des vagues 1-7 (`insert_trigger_zone`,
`insert_group_into_content`, l'éditeur `mission.yaml`). Implémentation : `veaf_mission_mcp/composites.py`.

### `create_combat_zone`

Zone de déclenchement + groupes placés dedans (noms auto-préfixés par la zone → capturés au
runtime, coalition indifférente) + bloc `modules.COMBATZONE.combat_zones[]` **ajouté** au yaml.
Chaque groupe accepte `route` et `patrol`, de la même forme qu'`add_group` : un convoi qui traverse la
zone est un groupe de la zone, pas un appel séparé. En catégorie `ship`, les navires sont espacés de
600 m (ceux d'un véhicule, 20 m, les faisaient se percuter à l'apparition).

Un groupe peut porter `command` (un alias de `list_shortcuts`, `-armor`) : l'outil nomme sa première unité `#command="-armor" <nom du groupe>`, le porteur de l'alias VEAF. Sans `units`, il pose lui-même un porteur de la classe que l'alias fait apparaître (`Osa 9A33 ln` pour `-sa8`, `T-72B` pour `-armor`) : un modèle avait mis un T-72B sous `-sa8`. Un marqueur écrit dans le nom du groupe y est déplacé, et des guillemets échappés deux fois (`\"`) sont rétablis : un petit modèle faisait les deux (MCP-CONTEXT-BUDGET).

### `add_combat_operation`

Écrit dans `mission.yaml` seulement une entrée `combat_zones[]` de type `operation` : `tasking_orders` (chaque tâche, ses `dependencies`), `friendly_name`, `briefing`, `active_at_start`.
Le nom d'une opération est une étiquette, pas une zone de déclenchement : rien n'est écrit dans `src/mission/`.
Refuse une tâche ou une dépendance qui ne nomme pas une zone de combat déclarée (ou qui nomme une autre opération) : le `GetZone()` généré vaudrait `nil` au runtime (FIX-DEMO-MISSION-FINDINGS 07).
Activer l'opération fait apparaître toutes ses zones d'un coup ; les `dependencies` ne décident que du moment où une tâche devient l'objectif en cours.

### `create_qra`

Zone + intercepteurs **Late Activation** (coalition significative) + entrée
`modules.QRA.definitions[]` référençant les groupes **par nom exact** (`simple_groups`). La
coalition est passée en minuscule pour le placement, majuscule dans la définition YAML. Chaque intercepteur a **un seul point, sans tâche**, à dessein : au décollage, le module QRA donne à un groupe
`CAP`/`Intercept` dont la route n'engage aucun aéronef une patrouille sur la zone
([ce que fait un groupe décollé](../mission-maker/scripts/veafQraManager.md#scrambled-group-task)).
Sa description demande des paliers par nombre d'intrus jusqu'à la taille attendue de l'escadrille — jamais une seule paire fixe face à cinq joueurs ou plus — et nomme `scale_with_opposition` et `rearm_while_occupied` ([niveau d'opposition](../mission-maker/scripts/veafQraManager.md#opposition-level)).
`scale_with_opposition: true` est écrit par défaut (le `qra` de l'appelant peut le mettre à false), et le bloc racine `opposition: {level: 0}` est ajouté quand la mission n'en a pas : le menu Opposition existe, et la mission démarre sans changement.
Un intercepteur **décolle de la piste** par défaut : celle de `airfield`, sinon l'aérodrome de sa coalition le plus proche de la zone ; `start: air` le met en l'air à `position`, sur demande seulement. Sans aérodrome de sa coalition, ou sans données de parking pour le théâtre, le défaut retombe en l'air avec un avertissement ; un `start` ou un `airfield` demandés et impossibles sont refusés.

### `create_cap_mission`

Groupe template **Late Activation** nommé `OnDemand-<nom>` + entrée `cap_missions[]`
(`group_name: <nom>`, sans préfixe — le build en déduit le groupe `OnDemand-`). Le premier point
porte la tâche `EngageTargets` (cibles `Air`) que l'éditeur ajoute de lui-même à une tâche CAP, numérotée
**avant** l'orbite : sans elle, le vol patrouille et n'engage jamais.

`menu_name` est le nom que montre le menu F10 MISSIONS (le nom de la mission s'il est omis : un nom vide donnait une entrée blanche dont les « Infos » plantaient), `briefing` ce qu'en disent les Infos.
Une clé de `cap` que le build ne lit pas (`friendly_name`, le mot des zones de combat) est signalée dans `warnings`, et `validate_mission` la signale aussi.

## Scaffolding d'un dossier de mission (vague 9)

Toutes les actions ci-dessus supposent qu'un dossier de mission **existe déjà**. La vague 9 fournit
l'amont : créer ce dossier depuis un **dossier vide**, en pilotant les vrais binaires VEAF comme le
ferait un Mission Maker à sa première installation.

### `scaffold_mission`

Écriture. Sur un dossier cible **vide** :

1. Résout l'asset updater de l'OS courant (`veaf-tools-updater.exe` sous Windows,
   `veaf-tools-updater-<os>-<arch>` sous Unix) et le télécharge depuis l'**URL de release stable**
   (`…/releases/download/<tag>/<asset>` — pas d'API GitHub, donc pas de rate-limit).
2. Lance l'updater dans le dossier (il télécharge et installe les outils VEAF + `published/`).
3. Lance `veaf-tools mission prepare --template <tier> --force` dans le dossier.

```json
{
  "target_folder": "chemin/vers/dossier-vide",
  "template": "standard",
  "github_token": "…",
  "tag": "published-latest"
}
```

- **Refuse un dossier non vide** — le scaffolding n'initialise qu'un dossier vide ; les entrées cachées (`.git`, `.claude`…) ne comptent pas.
- `template` — `minimal` / `standard` / `full`. Le tier interactif `custom` n'est **pas** pris en charge
  ici (son sélecteur TUI n'a pas de TTY sous un sous-processus) ; c'est au LLM appelant de **poser
  la question du template** au Mission Maker et de le passer en paramètre.
- `theatre` — optionnel ; relayé à `prepare --theatre` pour déposer une **mission vierge
  synthétique** de cette carte DCS dans `src/mission/` (sans passer par DCS). Omis → `src/mission/`
  reste vide (le maker fournit son propre `.miz`).
- `github_token` — optionnel, relayé à l'updater (`--token`) pour contourner la limite de débit de l'API.
- Un code retour non nul de l'updater ou de `prepare`, ou l'absence de `veaf-tools`/`published/`
  après l'updater, remonte comme une erreur explicite.

C'est l'**étape 0** d'une mission créée de zéro, avant les composites de la vague 8.

### `adapt_scaffold` (lot MCP-CONTEXT-BUDGET)

Écriture. Juste après `scaffold_mission`, adapte le squelette à la mission demandée, en un appel : les étapes 1 à 5 de la section `after-scaffold` du guide.
Un modèle les faisait en lisant les fichiers : 68 759 caractères, et un modèle local à 49 152 tokens de contexte débordait avant d'avoir rien posé.
Chaque valeur est contrôlée avant toute écriture ; ce qui n'est pas donné reste tel que le scaffold l'a posé, sauf deux choses toujours fausses pour une vraie mission.

- `src/presets.yaml` : les listes d'aérodromes des autres théâtres partent toujours (48 777 → environ 8 700 octets sur le Caucase), sauf sur un théâtre qui n'a pas la sienne (Afghanistan, TheChannel, MarianaIslandsWWII), où elles restent toutes ; `airfields` met les aérodromes donnés sur la deuxième radio (`primary_2`), canal 1 en tête, et un nom inconnu du théâtre est refusé avec la liste des siens. Les canaux de vol, ravitailleurs et AWACS restent.
- `src/versions.yaml` : `date` devient `base_date`, `start_time` l'heure de la variante, nommée d'après l'heure (`morning`, `noon`…) sauf `variant` ; `position` (`{x, y}` sur la carte ou `{latitude, longitude}`, `timezone` facultatif : la zone nominale de la longitude par défaut) sert au lever et au coucher du soleil.
- `src/waypoints.yaml` : les points d'exemple du scaffold partent ; une route déjà écrite reste quand `waypoints` n'est pas donné ; `waypoints` (`[{name, x, y, alt?}]`, altitude en mètres, 6 096 par défaut) donne la route de chaque vol joueur, puis le BULLSEYE. Sans eux, le BULLSEYE seul.
- `src/dynamic-slot-templates.yaml` : `dynamic_slot_coalitions` copie le catalogue livré pour ces camps seulement, et `dynamic_slot_aircraft` (`F/A-18C`) pour ces appareils seulement (un nom absent du catalogue est refusé avec ses types) ; omis tous deux, le fichier reste vide et le build prend tout le catalogue. Un modèle à qui l'on demandait des joueurs « en F/A-18C » lisait 31 384 caractères du catalogue pour trouver ce type.
- `mission.yaml` : `mission_name`, `era` (`MODERN`, `COLD_WAR`, `WW2`), `language` (`fr`, `en`) et `skynet`.
- La mission vierge : `date` et `start_time` (`set_mission_date`).

Le résultat rend `{folder, changes}`, une ligne par fichier, à redire à l'utilisateur.
Chaque fichier réécrit est d'abord sauvegardé dans le `.veaf-backups/` du dossier, comme toute écriture du MCP.
Implémentation : `veaf_mission_mcp/adapt_scaffold.py`.

```json
{"folder_path": "chemin/vers/dossier-mission", "mission_name": "Test-Beslan", "era": "MODERN", "date": "2024-06-10", "start_time": "07:30", "position": {"x": -158841, "y": 842000}, "airfields": ["Beslan", "Mozdok"], "dynamic_slot_coalitions": ["blue"], "skynet": true}
```

## Carte & coordonnées (vague 10)

Les actions de placement prennent des **coordonnées locales DCS** (`x`/`y`, en mètres dans la
projection propre au théâtre) ; un Mission Maker raisonne plutôt en lat/long sur une carte. La vague
10 donne au LLM de quoi se repérer et convertir, en design-time (sans DCS lancé).

Socle : `veaf_libs.coordinates` — Transverse Mercator WGS84 pur-Python (pas de `pyproj`), dont les
constantes par théâtre viennent de la donnée vendorisée `data/dcs-maps.yaml` (export MIT de
[VEAF/dcs-maps](https://github.com/VEAF/dcs-maps), voir [ADR 0015](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/adr/0015-coordinate-projection-port.md))
— **tous les théâtres DCS** (Caucasus, Syria, PersianGulf, MarianaIslands, MarianaIslandsWWII, Normandy, Nevada, SinaiMap,
GermanyCW, Kola, TheChannel, Falklands, Afghanistan, Iraq). Comme les cartes DCS **sont le monde
réel projeté**, ce socle relie `x/y DCS ↔ lat/lon réel`.

### `describe_map`

Lecture seule. Depuis un `.miz` **ou** un dossier de mission : renvoie le **théâtre**, les
**bullseyes** par coalition, et les zones/groupes existants comme **points de repère** — pour que le
LLM s'oriente sans DCS.
Chaque zone porte son `x`/`y`/`radius`, chaque groupe son `x`/`y` et son nombre d'unités (`units`).

```json
{"mission_path": "chemin/vers/mission.miz-ou-dossier"}
```

### `list_airfields`

Lecture seule. Liste les bases d'un théâtre — nom, id d'aérodrome DCS, et `x`/`y` DCS en mètres entiers quand
la projection du théâtre est connue (`lat`/`lon` sinon), plus la `coalition` de chaque base avec une mission — depuis la donnée livrée avec les outils
(`veaf_libs/data/airdrome-positions.yaml`, générée avec `airdromes.yaml` depuis la base de référence `dcs-world-schema` par
`veaf-build update-dcs-data --airdromes`). La position est le point de référence de l'aérodrome, au centre des pistes. Avec `mission_path`, le théâtre de la mission ; sans
mission, `theatre`.
`name_contains` garde les bases dont le nom contient un texte ; `details: true` ajoute `lat`/`lon`, `parking` (les places utilisables par des `planes` et par des `helicopters`) et `atc` (`uhf`, `vhf`, `fm` en MHz et `tacan`, tels que DCS les donne).
Court par défaut : tous les champs pour Syria faisaient 37 000 caractères, 21 000 maintenant (FIX-OPENCODE-TEST-FINDINGS).
En profil compact, avec une mission et sans `name_contains`, seules les bases qui ont un camp reviennent, avec `neutral_left_out`, le nombre des autres : un modèle local l'a appelée neuf fois dans un essai pour les 223 bases de Syria, dont deux rouges (MCP-CONTEXT-BUDGET).

```json
{"theatre": "Syria", "name_contains": "incirlik", "details": true}
```

### `describe_airfield_channels`

Lecture seule. Liste, pour un **dossier** de mission, les aérodromes qu'elle utilise — camp (depuis
`warehouses`), slots dynamiques une fois `src/warehouses.yaml` appliqué, slots posés au parking — avec
les fréquences ATC et le TACAN que DCS leur donne (`veaf_libs/data/airfield-frequencies.yaml`), et
l'alias que chacun a déjà dans la collection `bases`. Classés : tenus avec slots, tenus sans, puis
(`include_neutral`) neutres. C'est la proposition à soumettre à l'auteur de la mission avant
`set_airfield_channels` : une radio DCS tient une vingtaine de canaux. Même code que
`veaf-tools content airfield-channels`.

```json
{"folder_path": "…", "include_neutral": false}
```

### `set_airfield_channels`

Écrit les aérodromes choisis dans la collection de canaux `bases` du `src/presets.yaml` du dossier,
avec les fréquences de DCS ; refuse un aérodrome que DCS ne déclare pas. Un aérodrome déjà dans
`bases` garde son alias et l'orthographe de son titre (`Büchel` pour le `Buchel` de DCS), un nouveau prend l'alias `Base-<nom DCS>`, et une entrée qui ne correspond à aucun
aérodrome choisi (un FARP, un navire) est laissée telle quelle et signalée dans `untouched`. Seule
`bases` change ; `not_on_a_radio` liste les canaux écrits qu'aucune entrée de `channel_lists`
n'utilise encore. Idempotent.

```json
{"folder_path": "…", "airfields": ["Batumi", "Kutaisi", 31]}
```

### `resolve_coordinates`

Utilitaire. Convertit une position entre `{x, y}` (local DCS) et `{lat, lon}` (degrés décimaux) pour
le théâtre de la mission (lu depuis la mission — l'appelant ne fournit jamais de paramètres de
projection), ou pour un `theatre` nommé avant qu'une mission existe.

```json
{"mission_path": "…", "position": {"lat": 42.18, "lon": 41.68}}
```

Pour convertir plusieurs points en un appel, `positions` (une liste) à la place de `position` : la
réponse est `{theatre, points}`, dans l'ordre donné, et une position incomplète est nommée par son
index.

### `geocode`

Lecture seule (lot `FEAT-GEO-PLACEMENT`). Résout un **nom de lieu réel** en coordonnées DCS pour le
théâtre de la mission — les cartes DCS étant le monde réel projeté. Géocodeur **interchangeable** :
OpenStreetMap Nominatim par défaut (gratuit, sans clé ; attribution © OpenStreetMap requise), Google
Maps si `GOOGLE_MAPS_API_KEY` est défini. `bearing`+`distance_km` optionnels (« à 10 km au nord de
X »). Renvoie `{found, display_name, latlon, xy, in_theatre_bounds, warnings}` — approximatif, à
confirmer visuellement ; les lieux nommés marchent, un relief sans nom non. Sans mission, `theatre` nomme la carte.

```json
{"mission_path": "…", "query": "Kobuleti", "bearing": 0, "distance_km": 10}
```

## Build & validation (vague 11)

Les actions précédentes créent, orientent et éditent un **dossier de mission**, mais rien ne
produisait le `.miz` jouable — le maker lançait `veaf-tools mission build` à la main. La vague 11 rend le
serveur **autonome de bout en bout** : dossier vide → scaffold → mission vierge du théâtre → composites/placement
→ **validation → build → `.miz` jouable**, sans quitter l'assistant.

### `validate_mission`

Lecture seule. Lint d'un **dossier** avant build : réutilise `veaf_libs.mission_validator` dans
le même processus. Renvoie `{ok, errors[], warnings[]}` (`ok = false` dès qu'il y a une erreur). À lancer avant
`build_mission`.

```json
{"folder_path": "chemin/vers/dossier-mission"}
```

### `inspect_built_mission` (lot FIX-OPENCODE-TEST-FINDINGS)

Lecture seule. Ce que contient une mission **construite**, pour le contrôle d'après build, de façon compacte — une ligne par élément, jamais une table brute :
`dynamic_slot_templates` (les types de templates de chaque camp, une fois), `airbases` et `farps_and_ships` (camp, slots dynamiques, démarrage à chaud, les templates liés — « every blue template linked (61) » plutôt que la liste à nouveau — et combien de types sont en stock sans template), `presets` (par camp et disposition des radios, les types qui la portent, ou `no presets`), `bullseye`, `weather` (heure, ciel, vent au sol et visibilité de la mission et de chaque variante de `missions/`), `support` (ravitailleurs et AWACS, fréquence, TACAN, activation différée) et `counters` (`presets_injected`, `routes_on_player_groups`, `warehouse_links`, `dead_links`, `variants`), pour qu'un zéro se voie.
Une section que la mission n'a pas vaut `absent`. `mission_path` est le dossier (son dernier build) ou un `.miz`.
Le guide demandait d'« ouvrir le `.miz` construit et vérifier » : avec ses seules actions, une IA le dézippait et parsait ses tables Lua en PowerShell.
La mission par défaut livrée, construite, se lit en environ 5 000 caractères.
Implémentation : `veaf_mission_mcp/inspect_built.py`.

```json
{"mission_path": "chemin/vers/dossier-mission"}
```

### `build_mission`

Écriture. Construit le dossier en `.miz` jouable en pilotant **`veaf-tools mission build`** dans le dossier
(le binaire installé par `scaffold_mission`, ou `veaf-tools` du PATH). L'orchestration du build vit
dans la commande CLI, on la réexécute telle quelle. Un échec de build est remonté (`RuntimeError`).
`profile` (optionnel) est passé en `--profile` — `LOCAL_TEST` pour un build de test local.

```json
{"folder_path": "chemin/vers/dossier-mission", "profile": "LOCAL_TEST"}
```

Le résultat liste dans `missions` les `.miz` écrits par le build : celui de la soirée, et ses versions d'entraînement quand `mission.yaml` porte un bloc `training:`.
`log` est la sortie du build, tous ses messages et avertissements, sans les lignes de progression (« ✓ … terminé ! ») ni le chemin du dossier, écrite sans retour à la ligne forcé (`COLUMNS=4000`) ; la sortie brute est dans `build.log` du dossier (`log_file`).
Elle faisait 14 004 caractères, aux deux tiers le chemin du dossier et la progression (MCP-CONTEXT-BUDGET).

### `propose_training_plan`

Lecture. Brouillon du bloc `training:` d'un dossier de mission ([versions d'entraînement par rôle](../mission-maker/TRAINING_VERSIONS.md)) : vols IA ennemis à tâche air-air → `enemy_cap`, `cap_missions` → `enemy_cap`, définitions QRA du camp ennemi → `qra`, groupes portant un type que DCS classe `LR SAM` → `sam_lr`, combat zones → `a2g_target`, autres défenses aériennes dans une combat zone ou à moins de 15 km → `sam_threat`.
Tout est proposé **tel que placé**, chaque élément avec sa raison : le tri entre précis et vague se fait en lisant le briefing, pas dans l'action.
Le camp ennemi est l'opposé de celui qui porte le plus de slots joueurs (bleu par défaut).

```json
{"mission_path": "chemin/vers/dossier-mission"}
```

### `set_training_plan`

Écriture. Écrit le bloc `training:` de `mission.yaml` (commentaires préservés, sauvegarde avant), après les contrôles du build (`mission_builder.training_variants.check_training`) : refusé avec la liste de tous les problèmes, sinon le build suivant produit aussi `_TRAINING_A2G`, `_TRAINING_CAP`, `_TRAINING_SEAD` et `_TRAINING_ALL`.

```json
{"mission_path": "chemin/vers/dossier-mission", "training": {"elements": [{"groups": ["SA-10 *"], "kind": "sam_lr"}], "randomize": []}}
```

## Prochaines vagues (hors périmètre)

- Un éditeur de triggers SI/ALORS générique (conditions/actions DCS arbitraires) — la vague 2
  se limite aux triggers de démarrage chargement-de-script / exécution-Lua.
- Un validateur de schéma par module pour `set_mission_module` (la vague 4 reste générique).
- Composites CAS (pur runtime, pas d'écriture).
  La génération d'une mission entière depuis un prompt, elle, est venue après ce lot : ce sont les prompts de mission (`describe_mission_prompt`, [prompts MCP](#mcp-prompts)).

Voir `.backlog/archive/FEAT-MCP-MISSION-EDITOR.md` pour le détail.
