# VEAF Mission Creation Tools — 6.44.0

**La carte de veaf.org devient l'outil de la campagne et de chaque mission : SITAC en direct sur toutes les missions VMCT, profil contrôleur, espaces aériens réels et enregistrement des vols ; la campagne se durcit et paie ses avions sur un stock à part.**

---

## ⚠️ À savoir

- **AIEN n'est plus livré.**
- **Le build coche l'option « Probe Refuelling Adapter » sur chaque A-10C II.** Pour la garder décochée : `mission.probe_refueling_adapter: false` dans le `mission.yaml`. Le ravitaillement au boom avec l'adaptateur n'a pas encore été vérifié en jeu.
- **Deux règles de campagne changent.** Le renseignement ennemi a maintenant deux niveaux, « informé » et « détecté » ; et ce que l'IA fait voler se paie sur un stock air, séparé du stock sol (détails plus bas).

---

## 🗺️ La SITAC en direct, sur toutes les missions

- **Chaque mission VMCT a sa carte en direct sur le site VEAF, campagne ou pas.** Le nouveau module `veafLive`, chargé dans toutes les missions, envoie les joueurs, les avions IA en vol, les unités au sol et les navires. Sans personne pour regarder la carte, la mission n'envoie rien.
- **Un pilote voit la carte du camp de son slot** : rouge dans un slot rouge, bleu dans un slot bleu.
- **La carte donne la météo**, campagne ou pas : météo de chaque aérodrome telle que son ATIS l'annonce, piste en service et nuages.
- **La carte sait qui tient chaque aérodrome**, et elle montre les notes tactiques des contrôleurs.
- **L'altitude d'un contact est celle que lit son altimètre.**

## 🎧 Contrôleurs et game masters

- **Le contrôleur a son propre profil sur la carte**, entre Pilote et Maître de jeu : les mêmes données que le pilote, avec les outils de contrôle, le temps réel et le radar.
- **Il choisit par des cases à cocher ce que montrent l'étiquette et la fiche d'un avion**, et il peut régler toutes les fiches de contact d'un coup. Chaque radio web a sa couleur.
- **Le game master poste ses propres tâches** par un marqueur `_task` (`attack`, `capture`, `resupply`, `air`, `intercept`, `defend`, `free`), et les utilisateurs de la carte agissent dans la mission depuis le site.
- **Une campagne de game master s'ouvre sur le profil « Maître de jeu ».**
- **Les missiles, bombes et roquettes tirés vont sur la carte du game master**, et leurs impacts restent affichés pendant la mission.

## ✈️ Données DCS pour la carte

- **Diagrammes d'aérodromes tirés des données de DCS** : pistes numérotées, mesurées et bien placées, ILS et TACAN (`veaf-tools dcs capture-map --runways`, `veaf-build airfield-diagrams`).
- **Espaces aériens réels par théâtre** (`veaf-build airspaces`, données openAIP) : CTR, TMA, zones R, D et P… sur Caucase, Syrie, Sinaï, golfe Persique, Afghanistan, Nevada, Kola, Malouines et Mariannes.
- **Les noms OTAN des défenses aériennes DCS**, et l'altitude du terrain de chaque position au sol.
- **La base des unités DCS connaît le F-104G.**

## 📼 Enregistrement de la SITAC

- **La SITAC garde les deux dernières heures de chaque vol** : on remonte le temps sur la carte (« −30 s », barre, « DIRECT »), on pose des marques, on garde un enregistrement et on le rejoue avec la radio.
- **Les commandes `-rec` (chat DCS) et `/rec` (Discord)** pilotent l'enregistrement.
- **Les replays Tacview se réécoutent avec la radio du vol.**
- **Les joueurs sont prévenus quand un serveur enregistre ses radios.**

---

## 🎖️ Campagne persistante

- **Un ennemi plus dur** : un Tor M2 ou un Pantsir dans chaque garnison rouge, une CAP par chasseur sur MiG-29S avec R-77, et des pilotes IA « Excellent ». Merci à Rex pour ce retour.
- **Deux stocks par camp.** Le stock sol paie garnisons, réseau et convois ; le nouveau stock air, produit par les aérodromes tenus, paie tout ce que l'IA fait voler. Prendre ou détruire les bases ennemies réduit donc ses avions en l'air.
- **Renseignement à deux niveaux** : le renseignement acheté et l'équipe d'espions « informent » une zone ; un passage bas, un drone ou un JTAC la « détectent ». Un passage bas détecte aussi un convoi ennemi, et le menu F10 Tasks liste les convois ennemis.
- **Les sauvegardes de la campagne sont gardées**, et un game master ou un admin de campagne peut revenir à l'une d'elles depuis le site.
- **Une CAP amie décolle d'elle-même**, et les avions ennemis n'apparaissent plus sous le nez d'un joueur qui survole leur terrain.
- **Un vol acheté bloqué au sol est retiré et remboursé**, comme un hélicoptère perdu près de son départ ; chaque achat refusé est inscrit dans le log.
- **Un pilote qui arrive en retard entend quand même parler des colonnes ennemies sur la route.**
- **La campagne connaît l'heure réelle sur les serveurs VEAF**, et la carte dessine l'orbite que volent vraiment les ravitailleurs et les AWACS.

---

## 🔧 Corrections

- Un `-cap`, un vol `zone_defense` et un `-escort` ne gardent plus les tâches d'engagement de leur template ; une commande alias avec `delayed` respecte enfin le délai.
- Un ravitailleur déplacé par `veafMove` est orienté sur son hippodrome.
- Un FARP posé autour d'un hélicoptère au sol apparaît tout de suite dans son menu de troupes CTLD ; CTLD 2.2.2 suit un nouveau FOB et un aérodrome qui change de camp.
- L'ATIS annonce la bonne piste sur les terrains à plusieurs pistes, et garde la base des nuages dans la plage du preset.
- `mission build` et `mission validate` signalent un AWACS dont la liaison de données ne s'allume jamais.
- `convert v5` convertit, ou signale dans son rapport, neuf éléments qu'il perdait ou changeait sans rien dire.
- L'épave d'un camion tué au moment où son convoi se sépare reste sur la carte.

---

## 📚 Documentation

- **Nouvelle page « L'enregistrement de la SITAC »** dans le guide du pilote, et la carte de veaf.org documentée pour les pilotes et les contrôleurs.
- **Toute la documentation a été relue avant cette version**, en français et en anglais.
