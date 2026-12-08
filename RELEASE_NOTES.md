# VEAF Mission Creation Tools — 6.43.0

**La campagne persistante s'enchaîne en missions à objectifs, se ravitaille pour de vrai et se suit en direct sur le site VEAF ; les missions parlent sur SRS par DCSServerBot.**

---

## 🎖️ Campagne persistante : des missions qui s'enchaînent

- **Une mission persistante a des objectifs, et elle est gagnée quand ils sont tous remplis.** Aux objectifs `capture` et `destroy` s'ajoutent `intercept_convoys`, `intercept_raids`, `destroy_battery` et `spare` (une zone à épargner : une perte, et la mission est perdue). Chaque objectif rempli est annoncé, et le point de situation radio les liste.
- **`campaign next` enchaîne les missions par secteurs.** Le `campaign.yaml` déclare des `sectors` ; la mission finie laisse un fichier `persistent.result`, et `campaign next --result persistent.result` construit le secteur suivant. Une défaite se rejoue.
- **L'économie ennemie suit les usines détruites** d'une mission à l'autre, avec un plancher pour que la mission suivante reste jouable.
- **Un camp peut avoir ses propres garnisons et sa propre défense aérienne** (`garrison_types`) : c'est ce qui permet un camp rouge israélien face à des joueurs bleus.

---

## 🚚 Ravitaillement et reconstruction

- **Une zone qui se ravitaille reçoit un convoi de camions garé près de l'usine**, qu'on peut aller détruire pendant deux minutes ; le message « convoi repéré » prévient le camp des joueurs. Plus il reste de camions, plus la zone est renforcée ; tous détruits, la livraison est perdue.
- **Un bâtiment d'usine détruit le reste au moins 30 minutes**, et une usine endommagée livre plus lentement. Quand un bâtiment est reconstruit, l'ennemi en est informé.
- **Une unité remise en place reprend sa position, et son épave est retirée.**
- **Les convois de ravitaillement roulent à 70 km/h**, les convois d'assaut à 55 km/h : les convois de quatre heures, c'est fini.
- **Une base donnée à un camp par la campagne a tout de suite sa logistique CTLD**, même si la `.miz` la donne à l'autre camp. Un objectif sans piste (ville, dépôt, FARP) tenu par un camp reçoit sa zone logistique `OBJ_<zone>`. Merci à Rex, qui a trouvé Taftanaz sans logistique.

---

## 💣 Raids et combats

- **Un raid de bombardement frappe enfin sa cible.** Le SEAD tire tous ses missiles antiradar d'une seule salve sur les radars, puis rentre. Le B-1B bleu emporte des GBU-38 et attaque chaque véhicule et chaque bâtiment de la cible, au lieu d'étaler ses Mk-84 sur 5 km. La boutique vend le raid complet, avec chasse et SEAD (1 300 crédits), ou le bombardier seul (600).
- **Un site SAM n'est plus placé sans son radar ou son poste de commandement**, et chaque unité écartée au placement est inscrite dans le log.
- **Un MANPAD détruit rapporte comme un SAM**, plus comme de l'infanterie.
- **Le groupe caché que le build ajoute pour garder un pays dans la mission n'est plus vu comme un ennemi** : il bloquait un convoi bleu sur la campagne de l'Oronte.

---

## 🗺️ La campagne en direct sur le site VEAF

- **La carte de campagne de <https://www.veaf.org/campaign>** reçoit tout de la mission : frontières et territoires, bullseye, routes des ravitailleurs et des AWACS, unités avec leur MGRS et leur famille (SAM, AAA, blindé…), réseau de ravitaillement de chaque camp.
- **Quand un game master le demande, la mission envoie les positions en direct** : avions des joueurs chaque seconde, unités au sol toutes les trois secondes. Sans demande, elle n'envoie rien.
- **La sauvegarde de la campagne s'écrit par petits morceaux**, jamais d'un bloc, pour éviter la saccade du serveur au moment d'une sauvegarde. Un serveur arrêté pendant une sauvegarde redémarre sur la précédente.

---

## 📻 Radio

- **Sur un serveur géré par DCSServerBot, la mission parle sur SRS par le bot**, sans lancer d'exe : plus de fenêtre de commande à chaque message. Sans DCSServerBot, rien ne change.
- **La mission envoie au bot les canaux nommés de son plan radio** : la radio du site VEAF propose alors « Magic » ou « Archer » par leur nom.
- **Les canaux propres à une campagne sont rangés sous leur rubrique** sur la radio du site : AWACS et ravitailleurs sous « Soutien », Home Base sous « Aérodromes », au lieu de « Autres ».

---

## 🚁 CTLD 2.2.1

- **Le FARP d'un Fat Cow continue de servir avec un ennemi à proximité** : un pilote éjecté qui attend son CSAR à moins de 1,5 km ne bloque plus l'équipe au sol.
- **Le JTAC se commande depuis son menu F10** : choix de la cible (**Target Selection**), `Request 9-Line` qui affiche la fiche et la lit sur SRS, fréquence de nouveau affichée dans `JTAC Status`.
- **Les troupes sont « Excellent » par défaut** (elles étaient « High ») ; `mission validate` signale un `ctld-config.yaml` ancien, et `ctld-upgrade` ajoute le réglage `troopSkill`.
- Depuis la 2.2.0 : parachutage sous un vrai parachute avec le mod ParaSim, un groupe largué marche avec son mortier et son JTAC, un FARP en cours d'installation ne peut plus être remballé, les caisses en transport natif DCS ne se perdent plus, et les balises ne sont plus dessinées sur la carte F10.

---

## 📚 Documentation

- **La campagne persistante a sa documentation complète** : six pages guidées, en français et en anglais (présentation, mise en place, fonctionnement, ravitaillement, guide du pilote, administration).
- **Le pilote a deux nouvelles pages** : la carte de campagne du site (règle, coordonnées, markpoints, panneaux, ce que voit chaque profil, le Temps réel du game master) et la radio du site (page Radio, bouton casque de la carte, touche pour parler).
- **Toute la documentation a été vérifiée d'après le code, en français et en anglais** : menus F10, valeurs par défaut, commandes et options corrigés là où la doc s'était écartée des outils.

---

## ⚠️ À savoir

- **Une mission persistante avec objectifs ne se gagne plus en prenant toutes les zones** : seuls ses objectifs comptent.
- **SRS par DCSServerBot demande le fork VEAF du bot** (plugin `srsgateway`) et la passerelle SRS VEAF. Sur un serveur dont le bot n'a pas ce plugin, la mission se tait : mettez `veafRadio.SRS_VIA_DCSSERVERBOT = false` pour revenir à l'exe.
- **La sauvegarde change de format** : deux fichiers en alternance (`persistent.state` et `persistent.state.b`), plus `persistent.scenery` et `persistent.scenery.b` pour le décor détruit. Une sauvegarde de la version précédente est encore relue. Déployez-la avec la version du bot qui lit les deux fichiers, et sauvegardez désormais ces quatre fichiers.
- **Les délais de ravitaillement changent** : une zone se ravitaille 5 minutes après sa dernière perte (au lieu de 10). Le délai de livraison s'ajoute maintenant à ces 5 minutes au lieu de s'y fondre, avec 5 minutes de plus par bâtiment d'usine détruit. Une zone qui se ravitaille elle-même attend 7, 12 ou 17 minutes, selon qu'il lui reste 3, 2 ou 1 bâtiment debout.
- **Les troupes CTLD sont plus dures** : « Excellent » par défaut au lieu de « High », dans toutes les missions qui ne fixent pas `troopSkill`.
- **Pas encore vérifié en vol** : le convoi garé près de l'usine, les nouveaux raids, les positions en direct. Dites-nous ce que vous voyez.
