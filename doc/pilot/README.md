# Guide du pilote

Vous volez dans une mission DCS qui utilise les scripts VEAF. Cette section couvre tout ce que vous pouvez faire en jeu.

---

## Démarrage rapide — 2 minutes

1. **Appuyez sur F10** → cherchez le sous-menu **VEAF** sous **Autre**
2. **Explorez les sous-menus** : MOYENS (ravitailleurs, AWACS, porte-avions), MISSIONS, MISSION CAS, APPARITION
3. **Placez un marqueur** sur la carte F10, tapez `-sa6` et validez — une batterie SAM apparaît

C'est tout. Vous utilisez les VEAF Mission Creation Tools.

---

## Que pouvez-vous faire ?

| Fonctionnalité | Comment | Description |
|----------------|---------|-------------|
| **Spawner des unités** | Marqueur F10 : `-alias` (ex : `-sa6`, `-armor`, `-farp`) | Créer des unités à la position du marqueur — voir [liste des raccourcis](../mission-maker/scripts/veafShortcuts.md) |
| **Entraînement CAS** | Marqueur F10 : `_cas` | Cibles au sol aléatoires avec difficulté configurable ; le menu radio **MISSION CAS** sert ensuite à les renseigner et à demander de la fumée |
| **Activer des missions** | Menu F10 → MISSIONS → [Nom] → Activer la mission | Scénarios de combat pré-construits (CAP, strike, SEAD…) |
| **Zones de combat** | Menu F10 → ZONES DE COMBAT → [Zone] → Activer la zone | Zones de combat persistantes avec objectifs |
| **Gérer les assets** | Menu F10 → MOYENS | Infos ravitailleur/AWACS, réapparition, retrait ; les opérations porte-avions ont leur propre menu, **OPS PORTE-AVIONS** |
| **Checklists guidées** | Menu F10 → Assistance → [procédure] | La mission encadre le bon interrupteur dans votre cockpit et coche la ligne dès qu'il est dans la bonne position — voir [checklists guidées](../mission-maker/scripts/veafAssist.md#for-pilots) |
| **Élever son groupe** | Marqueur F10 : `_auth elevate` | Monter le groupe à votre propre niveau pendant 2 minutes (le menu F10 agit au niveau du membre le moins gradé du groupe) |
| **Carte du site** | <https://www.veaf.org/servers>, puis la parabole à côté du serveur | La situation en direct dans votre navigateur : avions, unités, aérodromes — voir [la carte sur veaf.org](../mission-maker/persistent-campaign/site-map.md). Contrôleurs et game masters : [leur mode d'emploi](map-controller.md) |
| **Radio du site** | <https://www.veaf.org/radio> | Écouter et parler sur SRS sans DCS — voir [la radio sur le site](web-radio.md) |
| **Enregistrement de la carte** | Bouton « Enregistrement » de la carte, `-rec` dans le chat de DCS | Revenir en arrière, poser une marque, garder un passage et le revoir avec la radio — voir [l'enregistrement de la SITAC](sitac-recording.md) |

---

## Référence complète

Le [guide pilote complet](GUIDE.md) couvre toutes les commandes, options, menus radio, et conseils par rôle d'appareil.
