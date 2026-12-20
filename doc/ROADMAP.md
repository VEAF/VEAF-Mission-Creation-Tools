# Feuille de route

**La feuille de route vit dans le dépôt, pas ici** :
[`ROADMAP.md`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/ROADMAP.md) donne
l'ordre d'exécution des lots ouverts, et
[`.backlog/`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/tree/develop/.backlog) le
périmètre et l'état de chacun. Ces deux sources sont tenues à jour en même temps que le code ; cette
page ne l'était pas, et affirmait encore que la branche `master` portait une release v5 alors qu'elle
est passée en v6 le 18 juillet 2026.

Ce qui suit est donc volontairement court : les trois axes de fond, sans dates ni statuts, pour
situer le projet. Aucune date de livraison n'est engagée.

## Les trois axes

**Campagne persistante.** Une campagne dynamique et persistante bâtie uniquement sur les outils VEAF.
Le chemin passait par trois étapes : retirer MiST, puis la persistance, puis la campagne.
Les trois sont livrées : les scripts VEAF n'appellent plus MiST et il n'est plus injecté par défaut, et la [campagne persistante](mission-maker/persistent-campaign/overview.md) tourne sur un serveur et reprend là où il s'est arrêté.
L'axe continue sur ce que la campagne sait faire, pas sur ses fondations.

**Outillage assisté par IA.** Décrire une mission en français ou en anglais et obtenir son
`mission.yaml` avec ses spawns et ses zones — au *design-time*, avec l'outillage IA du créateur de
mission plutôt que sur une infrastructure VEAF. Un serveur MCP livre déjà l'édition d'un `.miz` et la
modification de ce qu'il contient. Plus loin sur le même axe, un maître du jeu qui improvise une campagne
en direct pendant que le joueur vole.

**Le pont DCS.** `veaf-dcs-bridge` relie un DCS en cours d'exécution à un programme extérieur.
Les outils s'en servent pour vérifier une mission lancée (`mission-check`, `smoke-test`), prendre les photos de reconnaissance et relever le sol et les aérodromes d'une carte.
La persistance n'en dépend pas, et la carte en direct du site (la [SITAC](mission-maker/persistent-campaign/site-map.md)) passe par DCSServerBot, le bot des serveurs.

## Ce qui est déjà arrivé

Le cycle v6 est complet et publié ; `master` porte la v6. Les changements notables de chaque version
sont dans le
[journal des modifications](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/CHANGELOG.md).
