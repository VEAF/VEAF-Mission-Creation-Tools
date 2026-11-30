# VEAF Mission Creation Tools — 6.41.0

**La campagne persistante envoie de vrais convois de ravitaillement, et le MCP sait ajouter des éléments à une mission déjà faite.**

---

## 🚚 Campagne persistante : les convois de ravitaillement

- **Une zone endommagée n'est plus réparée par un minuteur** : un convoi part de l'usine ou du dépôt qui l'alimente, roule jusqu'à la zone, et rend les unités à son arrivée. Si les joueurs le détruisent, rien n'arrive et les points sont perdus.
- Un convoi porte 6 véhicules au plus, les moins chers d'abord : une garnison revient par vagues. Il attend à la porte de la zone tant qu'elle est sous le feu ou qu'un convoi d'assaut ennemi s'en approche, et fait demi-tour si la zone est perdue.
- Le menu du réseau de ravitaillement dit « usine, alimente X, Y » sur la ligne d'une usine, et « N min de l'usine Z » sur chaque zone qu'elle alimente. Une zone qu'aucune usine n'atteint reste endommagée.
- Une unité remise en place ne retombe plus sur son épave.

Merci à Rex pour ses retours sur les réparations.

---

## 🤖 Le MCP

- **Neuf invites pour ajouter un élément à une mission existante** : une QRA, une zone de combat, un JTAC, un groupe au sol, un ravitailleur ou un AWACS, un FARP, un groupe aéronaval, une CAP à la demande, un objet statique. Elles viennent de sortir : dites-nous ce que ça donne.
- Le profil compact garde une marge de 300 caractères sous son plafond : `list_catalog` et le guide ne seront pas coupés à la prochaine action ajoutée.
- Les exemples du guide ne portent plus de valeurs d'une mission précise.

---

## 🗺️ Cartes

- **Kola** : les trois aérodromes ajoutés par DCS 2.9.32 (Honningsvåg, Hasvik, Vardø) sont connus, avec le parking de 40 aérodromes (1 249 emplacements). Merci à Reaper pour la capture.

---

## ⚠️ À savoir

- **Les réparations par convoi n'ont pas encore été vérifiées en vol.** À regarder sur le serveur de campagne : l'arrivée du convoi, la marge de 500 m autour de la zone, les véhicules.
- Une `campaign.yaml` qui garde `isolated_seconds: 3600` conserve l'ancienne règle de réparation : retire la ligne pour passer au convoi.
