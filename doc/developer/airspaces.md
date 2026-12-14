# Les espaces aériens réels

La carte de campagne du site VEAF a une couche « Espaces aériens », éteinte par défaut : les CTR, TMA, CTA, ATZ et zones réglementées réelles du théâtre.
Les contrôleurs bleus des serveurs VEAF les retrouvent dans LotATC.
DCS ne connaît aucun espace aérien : ils viennent d'openAIP, et pour la Syrie, de l'AIP dessiné à la main.

Cette page dit d'où viennent les zones, comment les fichiers sont produits, et comment les ajouter ou les corriger.
Les outils décrits ici sont ceux du dépôt VMCT (Python, hors jeu) ; aucun script de mission n'intervient.

## D'où viennent les zones {#sources}

| Source | Ce qu'elle donne | Fichier dans VMCT |
|---|---|---|
| [openAIP](https://www.openaip.net) | les espaces aériens d'un pays, par son API | `veaf_build/dcs_data/airspaces.yaml` (pays par théâtre) |
| un AIP officiel, recopié à la main | les zones des pays qu'openAIP laisse vides | `veaf_build/dcs_data/airspaces-by-hand.yaml` |

openAIP ne couvre ni la Syrie, ni le Liban, ni la Jordanie, ni l'Égypte, ni l'Irak (mesuré le 2026-12-14).
Pour le théâtre Syria, le fichier prend donc les zones turques, chypriotes et israéliennes d'openAIP, plus des zones recopiées de deux AIP :

| Zone | Source |
|---|---|
| CTR d'Alep, CTR de Lattaquié (Bassel Al-Assad), CTA de Damas | AIP de Syrie, GACA, édition initiale du 28/10/2026 (ENR 2.1) |
| CTR et ATZ de Beyrouth | AIP du Liban, AD 2 OLBA, AIRAC AMDT 1/2021 |

Aucune source n'a été trouvée pour les terrains militaires syriens (Hama, Taftanaz, Abu al-Duhur, Minakh, Kuweires, Jirah), ni pour Palmyre, ni pour les limites des CTR de Deir ez-Zor et de Kamishly (l'AIP les nomme sans en donner le tracé).
Ces terrains n'ont donc pas de zone : rien n'est inventé.

Les théâtres d'époque (GermanyCW, Normandy, TheChannel, MarianaIslandsWWII) n'ont pas de zones : les espaces aériens d'openAIP sont ceux d'aujourd'hui.
Pour les autres, ce sont aussi ceux d'aujourd'hui, pas ceux de l'époque d'une mission.

### Ce que les zones ne disent pas {#limits}

- Les procédures d'approche, les points d'entrée VFR, les tours de piste : openAIP ne les donne pas.
- Les horaires d'activation des zones réglementées : la zone est dessinée, active ou non.
- Une zone d'AIP n'est pas centrée sur le point de référence DCS du terrain : le cercle de Lattaquié est centré à 4,6 NM du terrain DCS, comme dans l'AIP.

## La licence et l'attribution {#licence}

Les données d'openAIP sont sous licence [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) : on peut les partager et les redessiner, en citant openAIP, sans usage commercial.
Le site et LotATC affichent « Espaces aériens : openAIP (CC BY-NC 4.0) ».

Les AIP syrien et libanais sont des publications officielles sans licence (« tous droits réservés »).
On recopie leurs limites, qui sont des faits, et on cite la source ; on ne recopie ni ne republie le document.
Chaque source porte son attribution dans `airspaces-by-hand.yaml`, et le site l'affiche avec la couche.

## Produire les fichiers {#generate}

### La clé openAIP

L'API d'openAIP demande une clé, liée à un compte openAIP (gratuit).
La commande la lit, dans l'ordre :

1. l'option `--api-key` ;
2. la variable d'environnement `OPENAIP_API_KEY` ;
3. le fichier `%USERPROFILE%\.openaip-key`.

N'écrivez jamais la clé dans un dépôt, un journal ou une PR : la commande ne l'affiche pas et ne l'écrit nulle part.

### La commande

```powershell
poetry run veaf-build airspaces
```

Pour chaque théâtre de `airspaces.yaml` (`--theatre` pour n'en faire que certains), la commande :

1. demande à openAIP les espaces aériens de chaque pays du théâtre, page par page, avec une pause entre deux appels (l'API limite le débit) ;
2. garde les réponses brutes dans `%USERPROFILE%\.cache\veaf\openaip\`, hors du dépôt : un nouvel appel ne refait pas le travail (`--refresh` redemande tout) ;
3. garde les types utiles à un contrôleur : CTR, CTR militaire, TMA, CTA, ATZ, MATZ, zones réglementées (R), dangereuses (D) et interdites (P), TRA et TSA ; les FIR, UIR, voies aériennes et le reste sont écartés ;
4. découpe chaque zone au cadre du théâtre (`veaf_libs/data/theatre-bounds.yaml`), écarte ce qui tombe dehors, et simplifie les contours trop denses (un point tous les 30 m au plus) ;
5. ajoute les zones dessinées à la main ;
6. écrit `veaf_build/dcs_data/airspaces/airspaces-<Théâtre>.json`, commité.

Les fichiers sont figés : le site et les serveurs n'appellent jamais openAIP.
On les régénère à la main quand on le veut, puis on relit le diff.

Les codes de type viennent du schéma de l'API ([schema.json](https://api.core.openaip.net/api/system/specs/v1/schema.json)), lu le 2026-12-14.

### Ajouter une zone à la main {#by-hand}

1. Trouver une source publiée (AIP, de préférence) et noter son nom, sa date, son adresse et ses conditions d'utilisation.
2. Ajouter la source sous `sources:` dans `airspaces-by-hand.yaml`, avec son `attribution` (le texte que le site affiche).
3. Ajouter la zone sous `zones:`, avec la section de l'AIP où on l'a lue (`reference`).
   Recopier les coordonnées telles que l'AIP les imprime (`362700.78295N`, `0370200.39441E`), en `polygon_dms` ou en `circle_dms`.
4. Mettre la zone dans le fichier du théâtre, sans appeler openAIP :

   ```powershell
   poetry run veaf-build airspaces --merge --theatre Syria
   ```

   La commande dit aussi à quelle distance du terrain DCS (`airfield`) tombe le centre de chaque zone.
   Au-delà de 1 NM, vérifier sur la carte que la zone est bien celle du terrain.

Une zone sans source, ou qui cite une source inconnue, est refusée.

### Le format {#format}

```json
{"theatre":"Syria","sources":{"openaip":{"name":"openAIP","licence":"CC BY-NC 4.0","attribution":"Espaces aériens : openAIP (CC BY-NC 4.0)","date":"2026-12-14"}},"airspaces":[
{"name":"ALEPPO CTR","type":"CTR","class":"B","floor":{"value":0,"unit":"ft","ref":"GND"},"ceiling":{"value":0,"unit":"ft","ref":"UNL"},"frequencies":[{"mhz":"119.100","name":"ALEPPO TOWER"}],"country":"SY","source":"gaca-sy-eaip-2026-10-28","polygon":[[36.4502,37.0334],[36.3667,37.5167]],"remarks":"Class A at and above FL150"}
]}
```

- `unit` vaut `ft`, `m` ou `FL` ; `ref` vaut `GND` (hauteur sol), `MSL`, `STD` (niveau de vol) ou `UNL` (illimité).
- `class` manque (`null`) pour une zone sans classe OACI, comme une zone réglementée.
- `polygon` est une liste de `[lat, lon]`, non fermée, à 4 décimales (une dizaine de mètres).
- Une zone par ligne, pour qu'un diff reste lisible.

## Le site {#website}

Le site [`VEAF/website-2026`](https://github.com/VEAF/website-2026) sert les fichiers tels quels, depuis `frontend/public/airspaces/`.
Après une régénération, copier les fichiers changés dans la copie du site et ouvrir une PR :

```powershell
Copy-Item "veaf_build\dcs_data\airspaces\airspaces-*.json" "D:\dev\_VEAF\website-2026\frontend\public\airspaces\"
```

## LotATC {#lotatc}

LotATC ne livre aucun espace aérien, mais charge tout seul, au démarrage d'une mission, les dessins posés dans `Saved Games\<instance>\Mods\services\LotAtc\userdb\drawings\blue\` (ou `red`).
La commande écrit un fichier de dessin LotATC par théâtre, depuis les fichiers commités, sans clé :

```powershell
poetry run veaf-build airspaces-lotatc --output build\lotatc
```

Chaque fichier `VEAF-Airspaces-<Théâtre>.json` suit le format JSON de dessin de LotATC (annexe « Draw JSON Format » du manuel) :

- une liste de polygones, sans groupe (un client LotATC 2 perd les groupes imbriqués) ;
- l'étiquette de chaque zone donne son type, sa classe, son plancher et son plafond ; sa description, ses fréquences et sa source ;
- le champ `mission` est l'expression régulière que le nom de la mission doit vérifier, prise dans `airspaces.yaml` (`lotatc_mission`) : un contrôleur sur le Caucase ne reçoit pas les zones de la Syrie ;
- le champ `author` porte l'attribution.

Le déploiement sur les serveurs VEAF passe par le dépôt `VEAF-Servers` et sa synchronisation : seul le camp bleu les reçoit.
Les contrôleurs rouges sont des IA ou des maîtres du jeu.
