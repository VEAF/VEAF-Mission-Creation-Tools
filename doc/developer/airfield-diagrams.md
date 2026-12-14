# Les diagrammes d'aérodromes de la SITAC

La carte de campagne du site VEAF a une couche « Aérodromes », éteinte par défaut.
Elle dessine chaque aérodrome à sa place, en vectoriel : les pistes avec leurs numéros et leur longueur, les places de parking, les fréquences, le TACAN, et chaque ILS avec son axe d'approche prolongé.
Tout vient des données de DCS lui-même ; les cartes VAC réelles ne sont pas utilisées.

Cette page dit d'où viennent les données, comment les fichiers du site sont produits, et comment le site les reçoit.
Les outils décrits ici sont ceux du dépôt VMCT (Python, hors jeu) ; aucun script de mission n'intervient.

## D'où viennent les données {#sources}

| Ce qui est dessiné | Source dans VMCT | Comment elle est produite |
|---|---|---|
| Nom, position, altitude du terrain | `veaf_libs/data/airdrome-positions.yaml` | `veaf-build update-dcs-data --airdromes` |
| Fréquences tour (UHF, VHF, FM) et TACAN | `veaf_libs/data/airfield-frequencies.yaml`, la table de l'ATIS | `veaf-build update-dcs-data --airfield-freqs` |
| ILS (fréquence, indicatif, axe) | `veaf_build/dcs_data/airfield_freq_dumps/<Théâtre>.json` | lu dans le `Beacons.lua` de l'install, avec le TACAN |
| Places de parking | `veaf_libs/data/parking/<Théâtre>.json` | `veaf-build update-dcs-data --parking` |
| Pistes | `veaf_build/dcs_data/airbase_dumps/runways/<Théâtre>.json` | capture en jeu, `Airbase:getRunways()` |

Les pistes demandent DCS en marche : la configuration des terrains est chiffrée dans l'install, et seul le jeu la lit.
Elles se capturent avec les fréquences, une carte après l'autre (voir [les données DCS](dcs-data.md)) :

```powershell
poetry run veaf-build update-dcs-data --airfield-freqs --capture --dcs-path "C:\jeux\DCS World"
```

Pour un joueur sans copie du dépôt, le kit de capture fait la même chose : `.\veaf-tools.exe dcs capture-map --runways` écrit `runways/<Carte>.json`, à poser dans `veaf_build/dcs_data/airbase_dumps/runways/`.

Le TACAN et l'ILS, eux, sont des fichiers de l'install : `--airfield-freqs --dcs-path` sans `--capture` les relit sans lancer DCS.

### Ce que DCS ne donne pas {#limits}

- **Les taxiways** : aucune fonction de script ne les donne. L'install les range dans `Mods/terrains/<Carte>/AirfieldsTaxiways/*.rn4`, un format binaire de réseau routier que VMCT ne lit pas.
- Les tours de piste, les points d'entrée VFR, les zones réglementées : DCS ne les connaît pas.

### Ce qu'il reste à mesurer {#to-measure}

Le schéma de l'API livré dans VMCT dit qu'un terrain à plusieurs pistes renvoie, pour l'élément k de `getRunways()`, sa propre position et son propre cap, mais la longueur, la largeur et le nom de la piste ceil(k / 2).
La capture garde donc tout ce que DCS renvoie, plus le périmètre que DCS calcule pour chaque piste (`Disposition.getRunwayPerimetr`).
Le générateur s'en protège ainsi :

- un nom de piste qui ne correspond à aucun des deux sens de la piste est remplacé par le numéro tiré de son cap ;
- quand le périmètre existe, la longueur et la largeur sont mesurées sur lui ;
- un ILS n'est rattaché à une piste que si son axe et son localizer tombent dans l'axe de cette piste.

La première capture des pistes doit confirmer ces règles sur un terrain à plusieurs pistes (Ben Gurion, Nellis, Ramat David).

## Produire les fichiers du site {#generate}

```powershell
poetry run veaf-build airfield-diagrams --output build\airfield-diagrams
```

La commande écrit un fichier `airfields-<Théâtre>.json` par théâtre (`--theatre` pour n'en écrire que certains).
Chaque fichier est compact : coordonnées arrondies à 5 décimales (environ un mètre), longueurs au mètre, et seulement ce que le site dessine.

Les positions passent par la projection du reste de VMCT (`veaf_libs.coordinates`) : le diagramme tombe sur les unités de la SITAC.
Le cap d'un ILS est un cap **vrai**.
Les axes du terrain DCS suivent le nord de la grille, qui s'écarte du nord vrai : 5,8° à Batumi.

Sans pistes capturées, un ILS part du pied de son glide sur l'axe du localizer, quelques centaines de mètres après le seuil.
Avec les pistes, il part du seuil de la piste qu'il dessert.

### Le format {#format}

```json
{
  "theatre": "Caucasus",
  "airfields": [
    {
      "id": 22, "name": "Batumi", "lat": 41.6096, "lon": 41.60024, "elevation": 10,
      "runways": [{"ends": [{"number": "13", "lat": 0, "lon": 0}, {"number": "31", "lat": 0, "lon": 0}], "length": 2400, "width": 60}],
      "parking": [[41.60705, 41.60932, 104]],
      "freqs": {"uhf": 260.0, "vhf": 131.0, "fm": 40.4},
      "tacan": "16X",
      "ils": [{"freq": 110.3, "callsign": "ILU", "course": 131.4, "runway": "13", "threshold": [41.6136, 41.5917]}]
    }
  ]
}
```

- `runways` n'existe que pour un théâtre dont les pistes sont capturées ; une liste vide veut dire « capturé, aucune piste ».
- Le troisième nombre d'une place de parking est le `Term_Type` de DCS : 40 hélipad, 68 abri durci, 72 place ouverte moyenne (avion seulement), 100 place étroite pour petit chasseur, 104 grande place ouverte (référence : `veaf_libs/dcs_parking.py`). Les points de départ sur la piste (16) ne sont pas des places et ne sont pas écrits.
- `freqs`, `tacan` et `ils` manquent quand l'aérodrome n'en a pas.

## Comment le site reçoit les fichiers {#website}

Le site [`VEAF/website-2026`](https://github.com/VEAF/website-2026) sert les fichiers tels quels, depuis `frontend/public/airfields/`.
Ils y sont commités : un aérodrome ne bouge pas, et le site n'appelle rien en direct.

Après une capture qui change un théâtre :

1. Régénérer les fichiers directement dans la copie du site :

   ```powershell
   poetry run veaf-build airfield-diagrams --output "D:\dev\_VEAF\website-2026\frontend\public\airfields"
   ```

2. Ouvrir une PR sur le site avec les fichiers changés.
