# L'enregistrement des radios

Sur certains serveurs VEAF, ce qui se dit sur SRS est enregistré.
Le but : après un vol, rejouer la mission sur la carte du site en entendant les radios au moment où elles ont parlé.
Cette page dit ce qui est enregistré, combien de temps on le garde, qui peut l'écouter, et comment faire effacer votre voix.

## Sur quels serveurs {#servers}

L'enregistrement se met en marche serveur par serveur.
Il est arrêté partout tant qu'un administrateur ne l'a pas mis en marche sur un serveur.

Un serveur qui enregistre vous prévient :

- dans le message affiché dans le chat de DCS quand vous rejoignez le serveur ;
- sur cette page.

Si le message du serveur ne parle pas d'enregistrement, ce serveur n'enregistre pas.

## Ce qui est enregistré {#what}

- **Chaque émission radio sur SRS** : votre voix quand vous appuyez sur l'alternat, sur la fréquence où vous émettez.
- **Avec elle** : l'heure, la fréquence, votre nom dans SRS, votre coalition, le type de votre avion, et l'heure de la mission.
- **Les messages des missions** (voix de synthèse : ATIS, alertes, contrôleurs automatiques) et **la radio du site** (les membres qui parlent depuis leur navigateur, voir [La radio sur le site](web-radio.md)).

Ce qui n'est **pas** enregistré :

- l'intercom, entre les membres d'un même équipage ;
- les silences entre deux émissions ;
- ce que vous avez entendu : l'enregistrement garde ce qui a été émis, sans la distance, le relief ni les effets radio de votre poste.

## Combien de temps {#retention}

**30 jours.** Ensuite, l'enregistrement est effacé automatiquement.

## Qui peut l'écouter {#who}

- **Les membres qui ont le rôle de la mémoire de la SITAC**, quelques instants après, en revenant en arrière sur la carte du site (voir [L'enregistrement de la SITAC](sitac-recording.md#radio)).
- **Les membres VEAF dont le compte du site est relié à leur pilote**, sur la page Replays : dans l'onglet SITAC, les enregistrements où ils ont volé ; dans l'onglet Tacview, le zip de leur vol (voir [Les replays Tacview, avec la radio](sitac-recording.md#tacview)).
- **Les administrateurs du site et le rôle « Replays : voir tous les vols »**, dans tous les enregistrements de la SITAC et tous les zips Tacview (voir [Qui peut faire quoi](sitac-recording.md#roles)).
- **Le rôle « SITAC : administrer les enregistrements »**, dans tous les enregistrements de la SITAC.
- **Jamais en direct** par ce moyen : pour écouter en direct, il y a la radio du site, qui ne garde rien.
- **Jamais le public** : un visiteur sans compte n'y a pas accès.

## Faire effacer votre voix {#removal}

Vous pouvez demander qu'on efface vos émissions, sans attendre les 30 jours.

1. Écrivez à un administrateur de la VEAF sur le Discord VEAF.
2. Donnez votre nom dans SRS, le serveur, et le jour ou la période.
   Pour la radio du site, votre pseudo sur le site suffit.
3. L'administrateur efface vos émissions. Il vous confirme le nombre d'émissions effacées.

L'effacement est définitif : l'audio et ses informations partent ensemble.

## Pour les administrateurs {#admins}

L'enregistrement est fait par la passerelle SRS (dépôt `VEAF-SRS-Gateway`, voir son README et `docs/API.md`, « enregistrement »).

1. Prévenez d'abord les joueurs du serveur.
   Ajoutez au message d'accueil du plugin MOTD du bot, dans la section de ce serveur (`config/plugins/motd.yaml`, `on_join`), une phrase comme :

   ```text
   Les radios SRS de ce serveur sont enregistrées et gardées 30 jours, pour rejouer les vols sur le site : https://veaf.github.io/documentation/latest/pilot/radio-recording/
   ```

2. Ensuite seulement, mettez `record = true` dans le bloc `[[servers]]` de ce serveur, dans la configuration de la passerelle, et relancez-la.
   Au démarrage, son journal dit en avertissement quels serveurs sont enregistrés.

SRS ne sait pas afficher de message à la connexion : aucun réglage de SRS 2.4.1.0 ne le permet.
Un joueur qui n'utilise que SRS, sans rejoindre le serveur DCS, n'est prévenu que par cette page.

Pour effacer la voix d'une personne, le site appelle `POST /recordings/delete` de la passerelle, avec son nom SRS ou son identifiant de membre.
