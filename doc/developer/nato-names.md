# Les noms OTAN des défenses aériennes

La carte de campagne du site VEAF (la SITAC) nomme une défense aérienne comme on la nomme à la radio : « SA-11 Gadfly », et non « SA-11 Buk LN 9A310M1 ».
Le type DCS reste affiché juste après, en plus petit.

Cette page dit d'où viennent les noms, comment le fichier du site est produit, et comment ajouter un type.
Les outils décrits ici sont ceux du dépôt VMCT (Python, hors jeu) ; aucun script de mission n'intervient.

## La table {#table}

La table est écrite à la main dans `src/python/veaf-tools/veaf_libs/data/dcsUnits-nato-names.yaml`.
Elle est rangée à côté de `dcsUnits.yaml`, la base d'unités dont `dcsUnits.lua` est tiré.

Elle a une entrée par type de défense aérienne de `dcsUnits.yaml` : un type de catégorie `Air Defence`, ou qui porte l'attribut `Air Defence` (les équipes SA-18 et Stinger sont de l'infanterie).
Ce sont les lanceurs, les radars, les postes de commandement, l'AAA, les MANPADS, et aussi les groupes électrogènes et projecteurs que DCS classe dans cette catégorie.

```yaml
- type: "SA-11 Buk LN 9A310M1"
  name: "SA-11 Gadfly"
  nato: true
  role: launcher
  radar: "Fire Dome"
  source: dcs
  quote: ["SAM SA-11 Buk \"Gadfly\" Fire Dome TEL"]
```

| Champ | Ce qu'il dit |
|---|---|
| `type` | le type DCS, tel que dans `dcsUnits.yaml` |
| `name` | ce qu'on dit à la radio : le numéro et le nom OTAN (« SA-11 Gadfly »), ou le nom usuel du système quand il n'a pas de nom OTAN (« Hawk », « Bofors 40mm ») |
| `nato` | `true` quand `name` ou `radar` est une désignation OTAN |
| `role` | le rôle de l'unité dans son site, quand ça aide : `search-radar`, `track-radar`, `search-track-radar`, `early-warning`, `launcher`, `command-post`, `gun`, `manpads`, `rangefinder`, `searchlight`, `generator` ; absent pour un système autonome (Tor, Tunguska, Gepard) |
| `radar` | le nom OTAN du radar de l'unité, quand DCS le donne (« Snow Drift », « Flap Lid-A ») |
| `source` | une clé de `sources`, en tête du fichier |
| `quote` | le texte exact de la source qui porte le nom |

Les systèmes occidentaux (Patriot, Hawk, NASAMS, Rapier, Roland, IRIS-T) n'ont pas de nom OTAN : ils gardent leur nom usuel, avec `nato: false`.
L'AAA sans nom OTAN, les canons d'époque et les groupes électrogènes aussi.

### D'où viennent les noms {#sources}

Aucun nom n'est écrit de mémoire : chaque entrée cite le texte qui le porte.

| Source | Ce qu'elle donne |
|---|---|
| `dcs` | le nom d'affichage du type dans DCS (`DisplayName`), lu dans le dump [Quaggles/dcs-lua-datamine](https://github.com/Quaggles/dcs-lua-datamine) à la version figée de VMCT ; les fiches de l'encyclopédie DCS portent les mêmes titres |
| `f14-rwr` | le script du détecteur radar du F-14 de Heatblur, livré avec DCS (`Mods/aircraft/F14/Cockpit/Scripts/RWR/rwr.lua`) |

DCS nomme les deux radars d'alerte avancée 1L13 et 55G6 par leur seule désignation soviétique.
Leurs noms OTAN, Box Spring et Tall Rack, viennent donc du script du F-14.

Pour les SA-18, la table garde le nom que DCS donne, « SA-18 Grouse », y compris pour l'Igla-S.

### Ce que les tests vérifient {#checks}

- chaque type de défense aérienne de `dcsUnits.yaml` a son entrée, et aucune entrée ne vise un autre type ;
- un type n'est listé qu'une fois ;
- chaque entrée a un `name`, un `nato` à `true` ou `false`, au moins une citation, et aucun champ hors du tableau ci-dessus ;
- `role` et `source` prennent une valeur connue ;
- chaque mot de `name` et de `radar` se trouve dans une des citations de `quote`.

Le dernier point est le garde-fou contre un nom écrit de mémoire : un « SA-11 Grizzly » est refusé.
Quand une nouvelle version de DCS ajoute un type de défense aérienne, les tests échouent jusqu'à ce qu'il ait son entrée.

## Ajouter un type {#add}

1. Chercher le nom du type dans DCS : son `DisplayName` dans le dump, ou le titre de sa fiche dans l'encyclopédie (`MissionEditor/data/scripts/Enc/SAM/`).
2. Ajouter l'entrée dans la table, dans l'ordre alphabétique des types, avec ce texte dans `quote`.
3. Si DCS ne donne pas le nom OTAN, trouver une source publiée, l'ajouter sous `sources:` (nom, référence) et la citer.
4. Lancer `poetry run pytest test/python/veaf_build/test_dcs_data_nato_names.py`.

## Produire le fichier du site {#generate}

```powershell
poetry run veaf-build nato-names --output "D:\dev\_VEAF\website-2026\frontend\public\units"
```

La commande vérifie la table comme les tests, puis écrit `nato-names.json` : le nom, `nato`, le rôle et le radar de chaque type, sans les citations.
Sans `--output`, elle écrit dans `build\nato-names\`.
Une faute dans la table arrête la commande, qui n'écrit rien.

Le site [`VEAF/website-2026`](https://github.com/VEAF/website-2026) sert le fichier tel quel, depuis `frontend/public/units/`.
Après un changement de la table, régénérer le fichier dans la copie du site et ouvrir une PR.
