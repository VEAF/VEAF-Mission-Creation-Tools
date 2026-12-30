# Préréglages radio

## Ce que c'est {#what-it-is}

`src/presets.yaml` décrit les canaux radio **une fois par coalition**, et le build les projette sur
les radios physiques de chaque appareil joueur. Il en produit aussi une planchette PNG par type
d'appareil, embarquée dans le `.miz`.

Fini le réglage canal par canal, appareil par appareil, dans l'éditeur DCS.

## Le plus petit exemple qui marche {#minimal-example}

```yaml
channels_collection:
  common:
    Guard:
      title: Guard
      freqs:
        uhf: 243.0
        vhf: 121.5

channel_lists:
  blue:
    primary_1:
      01: Guard
```

- `channels_collection` donne un **nom** à une fréquence, avec une valeur par bande.
- `channel_lists` déclare, par coalition et par **rôle de radio**, quel canal va sur quel numéro.

Une fréquence littérale se passe de `channels_collection` :

```yaml
channel_lists:
  blue:
    primary_1:
      01: 251.0
```

## Les rôles de radio {#radio-roles}

| Rôle | Bande | Sert à |
|---|---|---|
| `primary_1` | UHF | la première radio V/UHF |
| `primary_2` | VHF | la seconde V/UHF ; aussi la radio unique des warbirds |
| `fm_supplement` | FM | la FM en plus de deux V/UHF (A-10C…) |
| `fm_substitute` | FM | la FM à la place d'une V/UHF |
| `fm_secondary` | FM | une seconde FM |

Le build regarde les radios réelles de chaque type d'appareil et leur attribue le rôle qui
correspond. Un rôle inconnu fait échouer le build.

## Le piège {#gotcha}

**Un canal sans fréquence dans la bande du rôle est retiré.** Un canal qui ne déclare
qu'une `uhf:` placé dans `primary_2` (VHF) disparaît de la liste projetée — le numéro de canal reste
vide sur la radio. Une fréquence littérale, elle, n'est jamais retirée.

Le build donne un warning par canal retiré, et `validate` le donne aussi, avant tout build.
Le même constat va dans `presets-validation-report.md`, à la racine du dossier de mission.
Ce fichier n'est écrit que s'il y a un problème, et supprimé quand il n'y en a plus.

## Une radio a une capacité {#capacity}

Une radio de cockpit ne tient qu'un nombre fixe de presets, et une liste plus longue est **coupée à la fin, avec un warning au build**.
La coupe se fait au numéro de canal : un canal écarté d'une liste (hors bande) laisse sa place vide, pour que le canal N d'un pilote reste le N, donc ce sont les canaux au-delà du dernier emplacement qui partent, et les autres gardent leur numéro.
Le build donne un seul warning pour toutes les radios coupées, qui nomme pour chacune le type, la radio, sa capacité et le nombre de canaux retirés : ce sont des canaux qu'un pilote ne trouvera pas dans le cockpit.
La coupe vaut aussi pour les presets affectés à la main dans `presets_assignments` : la radio FM du CH-47F tient 20 presets, et la liste `radio_fm_30` des défauts en a 20. Un `presets.yaml` créé avant la 6.45.0 en a encore 30 : supprimez les canaux 21 à 30 pour éteindre le warning.

Exemple : les deux radios FM de l'OH-58D Kiowa tiennent 21 presets, `C`, `M` puis 1 à 19.
Un `fm_supplement` de 30 entrées leur en donnait 32, et le client DCS plantait au spawn en multijoueur ; le build les arrête à 21.
Pour que le Kiowa ait toute la liste, gardez les listes FM à 20 entrées au plus.

Chaque radio de chaque appareil a sa capacité : le nombre de canaux que le module de l'appareil déclare lui-même, dans sa table `panelRadio`.
Les radios des warbirds en tiennent peu (4 pour le P-51D, 5 pour le Spitfire), l'AH-64D 10 par radio : une liste partagée par toute la coalition y est coupée, et le build le dit.
Ces nombres sont relevés dans le datamine DCS (`dcs-radio-specs.yaml`, champ `channels`) et se rafraîchissent avec le reste des données radio après une mise à jour de DCS, par `veaf-build update-dcs-data --radio`.
Quelques appareils n'en déclarent pas (les Flaming Cliffs, le La-7, le MiG-15bis) : leurs listes passent entières.

## La planchette {#kneeboard}

Chaque type d'appareil reçoit sa page `KNEEBOARD/<type>/IMAGES/presets.png` : une colonne par radio, titrée avec le poste du cockpit (`1. COMM 1 · ARC-210`) et sa bande, puis le numéro de canal, le nom et la fréquence.
Une radio s'arrête à son dernier canal ; une page qui ne suffit pas continue sur `presets_2.png`.
Un type qui vole dans les deux camps reçoit une page par camp : `presets-blue.png` et `presets-red.png`.

DCS **étire l'image pour remplir la fenêtre de la planchette**, quelles que soient ses proportions.
Les pages sont dessinées au format 2:3, celui de la planchette du cockpit et de la fenêtre par défaut.
Un pilote qui a redimensionné sa fenêtre voit les pages déformées : la page `00-veaf-calibration.png`, ajoutée à toute mission qui a des planchettes, lui sert de mire — il ajuste la fenêtre jusqu'à ce que ses cercles soient ronds.

## Sur le site VEAF {#website}

Une mission reconstruite avec ces scripts envoie à DCSServerBot les canaux nommés de son plan : ceux que `channel_lists:` met sur les radios de chaque camp.
La radio du site VEAF les propose alors par leur nom, rangés par rubrique : un membre choisit « Magic » au lieu de taper 282.200.

- Une entrée est un canal par bande : `Archer` sur la radio UHF et sur la radio VHF donne deux canaux.
- La bande donne la modulation : `fm` donne FM, `uhf` et `vhf` donnent AM. Un `mod:` dans l'entrée l'emporte (0 = AM, 1 = FM).
- Une fréquence nue (`01: 30`) n'a pas de nom : elle n'est pas envoyée.
  Une entrée sans alias mais avec un titre (`01: {freq: 251, title: Tower}`) est envoyée sous ce titre, dans la rubrique de son `kind:`, sinon « Autres ».
- Une fréquence écrite entre guillemets (`uhf: "282.2"`) compte, comme dans le build.
- La rubrique vient de la collection : `flights` donne « Patrouilles », `bases` et `airports-*` « Aérodromes », les autres « Autres ».
  Un canal peut la donner lui-même avec `kind:` (`support`, `carrier`, `jtac`, `flight`, `beacon`, `airfield`, `other`) :

  ```yaml
  channels_collection:
    tactical:
      Magic:
        title: Magic
        kind: support
        freqs:
          uhf: 282.2
  ```

Sans DCSServerBot, rien ne change : la mission n'envoie rien.

## Aller plus loin {#more}

- Une affectation explicite par type d'appareil, dans `presets_assignments:`, **l'emporte toujours**
  sur la projection automatique — y compris `none`, qui laisse les radios du groupe intactes.
- Pour ne garder que l'injection radio, sans les planchettes :

  ```yaml
  pipeline:
    presets:
      enabled: true
      kneeboards: false
  ```

  Les planchettes d'un build précédent sont alors retirées de la mission construite ; vos propres pages de `KNEEBOARD/` restent.

- [Référence Pipeline — étape 1, préréglages radio](../../PIPELINE_REFERENCE.md#pipeline-step-1-presets)
- [Référence Pipeline — les deux formats d'auteur](../../PIPELINE_REFERENCE.md#two-authoring-formats)
- [Spécifications radio DCS](../dcs-radio-specs.md) — ce que chaque appareil possède réellement
