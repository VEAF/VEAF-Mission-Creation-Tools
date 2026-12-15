# Routes et tables

Deux petites familles qui partagent une propriété : elles parlent de données que **DCS lui-même**
refuse ou digère mal. Vous n'avez donc aucun moyen de deviner la règle depuis l'éditeur — elle ne
s'exprime nulle part dans l'interface.

## Aucun waypoint n'a d'heure verrouillée {#validate-route-no-locked-time}

> groupe « Patrouille-Nord » : aucun waypoint n'a de temps verrouillé — l'éditeur de mission DCS
> refuse d'enregistrer cette route. Verrouillez l'heure d'arrivée du premier waypoint.

**Dans l'éditeur.** Chaque waypoint d'une route porte deux cases à cocher qui nous intéressent :
l'**heure d'arrivée verrouillée** (l'ETA) et la **vitesse verrouillée**. L'éditeur DCS exige qu'au
moins un waypoint de la route ait son heure verrouillée. Sans ça, il affiche un encadré rouge et
refuse d'enregistrer la mission :

> *Route has no waypoints with locked time!*

**L'issue.** Verrouiller l'heure d'arrivée du **premier** waypoint. C'est le choix le plus sûr :
il fixe le départ, et laisse la suite se calculer.

**Ce que ce n'est pas.** Ce n'est pas VMCT qui a écrit ça. Ces routes arrivent telles quelles dans
votre mission — d'un copier-coller de waypoint, d'un modèle réutilisé, ou d'un outil tiers. Le
message est un avertissement, pas une erreur, précisément parce que DCS a déjà accepté ce fichier :
refuser de le construire serait pire que de vous le dire.

## Une vitesse verrouillée coincée entre deux heures {#validate-route-contradictory-locks}

> groupe « Patrouille-Nord » : le waypoint 2 a une vitesse verrouillée entre des waypoints à temps
> verrouillé — l'éditeur de mission DCS refuse d'enregistrer cette route. Retirez ETA_locked sur
> les waypoints après le premier, ou speed_locked sur celui-ci.

**Dans l'éditeur.** La contradiction est simple à énoncer : vous demandez à la fois d'arriver à une
heure précise et de voler à une vitesse précise, sur le même segment. DCS ne peut pas satisfaire
les deux, et le dit — en nommant la **route**, pas la case à cocher, ce qui rend le message d'origine
difficile à relier à quoi que ce soit :

> *All waypoints (2-2) have locked speed and surrounded by waypoints 1 and 2 with locked time!*

**Les deux issues, et ce qu'elles coûtent :**

| Issue | Effet |
|---|---|
| Décocher l'heure verrouillée sur les waypoints **après le premier** | La route part à l'heure, la suite s'enchaîne librement |
| Décocher la vitesse verrouillée sur le waypoint incriminé | La vitesse s'ajuste pour tenir les horaires |

**Comment on l'a trouvé.** Le 2026-08-22, `validate` a déclaré une mission saine quelques secondes
avant que l'éditeur DCS refuse de l'ouvrir. Le défaut venait d'un waypoint recopié à la main, pas
d'un outil — mais le vrai problème était le **silence** : une mission qui ne s'ouvre pas coûte une
session, et l'outil dont c'est le métier de le dire disait que tout allait bien.

**Ce que ce n'est pas.** Pas une histoire de carburant, de vitesse irréaliste ou de distance : la
contradiction est formelle, et elle se produit même sur une route parfaitement volable.

## Une table de mission est trouée {#validate-holed-sequence}

> La table de mission « coalition.blue.country[1].plane.group » est numérotée 1, 3, 4 au lieu de
> 1..3 — une retouche à la main ou un outil tiers y a laissé un trou. Le build le referme, mais
> mieux vaut vérifier que c'est bien ce que vous vouliez.

Au build, la même chose s'annonce plus brièvement :

> table de mission renumérotée : coalition.blue.country[1].plane.group

**Ce que ça veut dire.** Les tables Lua de DCS sont des listes numérotées `1, 2, 3…` sans trou.
Supprimer une entrée à la main laisse `1, 3, 4` : Lua charge le fichier sans broncher, mais tout
lecteur qui parcourt la liste s'arrête au trou — ou meurt dessus.

**D'où ça vient.** Une édition à la main de `src/mission/mission`, ou un outil tiers qui a retiré
un groupe sans renuméroter.

**Ce que le build en fait.** Il referme le trou tout seul, et vous prévient plutôt que de le faire
en silence. Le faire en silence a déjà coûté cher : le 2026-08-18, trois trous ont fait échouer
trois sous-systèmes sans rapport entre eux, sous un message (`'int' object has no attribute 'get'`)
qui n'en nommait aucun.

**Ce qu'il faut vérifier.** Que l'entrée disparue l'a bien été volontairement. Le build renumérote,
il ne ressuscite rien : si vous avez supprimé un groupe par erreur, il ne reviendra pas.

**Ce que ce n'est pas.** Pas une corruption du `.miz`, et pas un blocage : la mission se construit.

## Des préréglages radio sans appareil joueur {#validate-presets-no-aircraft}

> presets.yaml est configuré mais la mission n'a aucun aéronef joueur auquel appliquer les
> préréglages radio.

**Dans l'éditeur.** Les préréglages radio s'appliquent aux appareils dont une unité est en
compétence **Client** ou **Player** — les places que des pilotes occupent. Les modèles de slots dynamiques comptent aussi.
Votre mission n'a ni l'un ni l'autre, donc l'étape n'a rien à faire.

**Les issues.** Ouvrir des places joueur dans l'éditeur, ouvrir des [slots dynamiques](../concepts/dynamic-slots.md), ou couper l'étape dans `mission.yaml` :

```yaml
pipeline:
  presets: false
```

**Ce que ce n'est pas.** Pas une erreur de votre `presets.yaml`, dont le contenu n'a même pas été
examiné. Et pour une mission de serveur ou une bibliothèque de modèles, c'est une situation
parfaitement normale.

## Un canal de préréglage n'a pas la bande de sa liste {#presets-dropped-channel}

> presets : le canal 12 (S-3B Stennis) de channel_lists.blue.primary_2 n'a pas de fréquence VHF, donc
> aucun avion ne le reçoit. Déplacez-le dans une liste d'une bande qu'il a, ou donnez-lui une
> fréquence VHF.

**Ce que ça veut dire.** Chaque liste de `channel_lists` sert une bande : `primary_1` l'UHF, `primary_2` la VHF, les listes `fm_*` la FM.
Un canal qui n'a pas de fréquence dans cette bande est écarté de la liste, et donc d'**aucun** avion.
`validate` le dit avant le build, le build le redit et le rapport `presets-validation-report.md` le liste.

**Les issues.** Déplacer le canal dans une liste dont il a la bande (un AWACS en UHF va dans `primary_1`), ou ajouter à sa définition une fréquence de la bande qui lui manque.
Pensez au README ou au briefing de la mission : s'ils annoncent ce canal aux pilotes, ils annoncent un canal qu'aucun avion n'a.

## Des waypoints sans groupe d'aéronefs {#validate-waypoints-no-aircraft}

> waypoints.yaml est configuré mais la mission n'a aucun groupe d'aéronefs où injecter des
> waypoints.

Le jumeau des [préréglages sans appareil joueur](#validate-presets-no-aircraft), avec un critère plus large : ici il suffit d'un **groupe** d'avions ou
d'hélicoptères, joueur ou IA, ou un modèle de slot dynamique. N'en avoir aucun veut dire que la mission n'a rien qui vole.

**Les issues.** Les mêmes : poser des groupes aériens, ou couper `pipeline.waypoints`.

## Un AWACS sans EPLRS {#awacs-without-eplrs}

> Le groupe AWACS 'Magic' n'allume pas son datalink : son premier waypoint n'a pas d'action « EPLRS » activée. Sans elle, ses contacts n'arrivent jamais sur le datalink des F-16C et F/A-18C. Ajoutez l'action « EPLRS » (activée) à son premier waypoint dans l'éditeur de mission.

**Ce que ça veut dire.** L'action « EPLRS » allume le datalink d'un avion IA.
Sans elle, l'AWACS vole, parle à la radio et répond au « Picture », mais il n'envoie aucun contact sur le datalink.
Le F-16C n'affiche rien sur son HSD, le F/A-18C rien sur sa page SA.
Mesuré le 2026-12-15 sur DCS 2.9.33 : sans « EPLRS », aucun contact en deux minutes ; avec, les contacts arrivent en 3 secondes.

**D'où ça vient.** L'éditeur de mission ajoute cette action tout seul à chaque nouveau groupe d'avions.
Un AWACS en manque quand quelqu'un l'a supprimée, ou quand un outil a écrit le groupe sans elle : un script, un générateur, ou les actions de l'assistant IA (`add_air_group`, puis `edit_route` sans action `eplrs`).
Un AWACS que VEAF fait apparaître (`-awacs`, la commande `awacs` de la campagne) l'a déjà.

**L'issue.** Dans l'éditeur, sélectionnez le groupe, ouvrez les actions avancées de son premier waypoint, et ajoutez « Effectuer la commande » > « EPLRS activé/désactivé », case cochée : la liste des actions affiche alors « EPLRS(on) ».
Le build et `validate` vérifient le premier waypoint seulement : une action posée plus loin laisse le datalink éteint pendant toute la première branche.

**Ce que ce n'est pas.** Pas un problème de radio ni de fréquence : la voix de l'AWACS marche, seul son datalink se tait.

## Pour aller plus loin {#more}

- [Les messages du build](README.md) — les autres familles
- [Préréglages radio](../concepts/radio-presets.md)
- [Le build — les étapes du pipeline](../concepts/build.md#pipeline-steps)
