# VEAF Mission Creation Tools — 6.42.0

**La campagne persistante prend vie (garnisons qui bougent, chasse ennemie qui vient chercher les joueurs), Skynet passe en 3.7.0, et une série de corrections remontées par la communauté.**

---

## 🎖️ Campagne persistante

- **Les garnisons bougent** : blindés, artillerie et camions d'une zone se déplacent par pelotons environ toutes les dix minutes, et se dispersent quand ils sont attaqués. L'infanterie, la défense aérienne et les sites Skynet restent en place. Le bloc `dynamic.garrison` permet de choisir `wander` (par défaut) ou `static`.
- **La chasse ennemie vient aux joueurs** : une CAP va chercher un joueur à moins de 30 km de son orbite, hors de la défense aérienne de son camp, et le lâche quand il s'en va. Quand aucun chasseur n'est en l'air, un L-39 vient parfois chercher un hélico ou un avion d'attaque près d'une zone rouge.
- **Les bombardiers visent la garnison**, plus le centre de la zone (qui, sur un aérodrome, était la piste).
- **Un aérodrome capturé** donne des slots dynamiques avec les waypoints et les presets radio de la campagne. Il faut reconstruire la mission pour en profiter.
- **Le log de debug dit où finit chaque bombe et chaque missile**, joueurs compris, et à quelle distance de la cible la plus proche.

Merci à Rex pour son retour d'expérience du 29 novembre.

---

## 🛡️ Skynet 3.7.0 et CTLD 2.1.1

- **Une munition ne réveille plus que les sites capables de l'abattre** : un avion réveille toujours tous les sites à portée, mais une bombe ne réveille que les Tor, Pantsir, Iris-T et Phalanx.
- La défense anti-HARM reconnaît un missile antiradar à son autodirecteur : un avion rapide en palier n'est plus pris pour un HARM, et une Maverick n'éteint plus un radar.
- Le menu radio SKYNET IADS a des bascules `Show/hide`, et un nouveau `Map - Show/hide` dessine le réseau sur la carte F10.
- CTLD 2.1.1 renvoie à la maison un Fat Cow IA à court de carburant ou dont le vol a quitté le serveur.

Merci à Flogas pour Skynet.

---

## 🛩️ En mission

- **Un ravitailleur déplacé reste dans le menu radio « Ravitailleur »** de DCS, et son escorte le suit.
- **Un AWACS créé par `-awacs` a un indicatif**, ce qui lui manquait.
- **`-cargoships` n'affiche plus « Impossible d'ajouter le groupe à l'IADS »** : des cargos sans radar n'ont rien à faire dans l'IADS. Et quand Skynet refuse un groupe, le message dit pourquoi.
- **Un FARP VEAF redevient une zone d'embarquement de troupes CTLD**, comme en 5.x, et ses zones disparaissent quand il est détruit. Un FARP placé dans l'éditeur et nommé `FARP …` reçoit les mêmes zones.
- **Un menu radio réservé à un camp n'est plus affiché à l'autre camp.**
- « Get info » sur une opération terminée ne plante plus quand son message de fin est désactivé.

Merci à Oulsky pour le ravitailleur, et à Sharko pour le FARP, les menus et les opérations.

---

## 🔧 Construction des missions

- **Une base fermée dans l'éditeur après un build reste fermée au build suivant**, avec `pipeline.warehouses`. Merci à tripack.
- **Une mission moderne ne passe plus en WW2** après un build, un extract et un nouveau build. Merci à Sharko.
- **`SKYNET_MONITOR` ne démarre plus un second Skynet.** Merci à MacFlorent.
- `mission validate` ne demande plus de retirer `i18n_lang` de `ctld-config.yaml`. Merci à Sharko.
- Une direction de vent en altitude donnée seule est appliquée.
- Un build ne garde plus les planchettes de presets d'un build précédent.
- `mission extract` lit un nombre écrit `3E-05`.
- Une version d'entraînement sans `radius` ne regroupe plus ses éléments en un seul point.
- Données DCS mises à jour (Corsair, A-6E, Essex, canons antiaériens japonais).

---

## 🤖 Le MCP

- `set_route` accepte un retour à la base `HOME, IP, TGT, HOME` sans inventer de `HOME 2`.
- `set_weather` accepte un appel qui ne donne que `wind_veer` ou une direction de vent en altitude.

---

## ⚠️ À savoir

- **Skynet 3.7.0 change le comportement d'un IADS** sous les bombes, les missiles et les HARM (voir plus haut).
- **Pas encore vérifié en vol** : les garnisons qui bougent, la chasse ennemie, le FARP CTLD et le ravitailleur déplacé. Dites-nous ce que vous voyez.
- `extract` ne garde plus un template de slot dynamique modifié dans l'éditeur après un build : modifiez-le dans le catalogue de la mission.
