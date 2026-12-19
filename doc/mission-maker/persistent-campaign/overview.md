# Campagne persistante : vue d'ensemble

> Une seule mission qui tourne des semaines sur un serveur.
> Les zones changent de camp, le front bouge tout seul, l'IA attaque et se ravitaille, et la sauvegarde reprend là où le serveur s'est arrêté.
> Tout est bâti sur les outils et les scripts VEAF, sans Moose.

Cette page dit ce que c'est et à quoi ça sert.
Pour la suite, choisissez selon votre rôle :

| Vous voulez… | Allez à |
|---|---|
| fabriquer une campagne | [Mettre en place](setup.md) |
| comprendre ce que fait la campagne pendant qu'on vole | [Comment ça marche](how-it-works.md) |
| comprendre le ravitaillement | [Ravitaillement et reconstruction](supply.md) |
| voler dans une campagne | [Guide du pilote](pilot-guide.md) |
| tenir un serveur de campagne | [Administrer](admin.md) |
| chercher une clé de réglage ou un détail | [Référence](../PERSISTENT_CAMPAIGN.md) |

## À quoi ça sert {#purpose}

Une mission classique dure une soirée, puis tout repart de zéro.
Une campagne persistante garde tout d'une soirée à l'autre : qui tient quelle zone, ce qui est détruit, les crédits des pilotes, les ressources de chaque camp.

Les pilotes ont donc un but qui dépasse le vol du jour : prendre des zones, détruire les usines qui font vivre l'ennemi, tenir ce qu'ils ont pris.
Le mission maker, lui, décrit le théâtre une fois (zones, liaisons, usines) et laisse la campagne jouer.

## Ce que la campagne fait toute seule {#what-it-does}

- **Elle fait vivre le front.** L'ennemi contre-attaque par convoi, prend les zones neutres en hélicoptère, tient une CAP, frappe en CAS et en SEAD, et lance des raids de bombardiers.
- **Elle fait payer l'IA.** Ce que l'ennemi engage au sol se paie sur un stock que ses usines remplissent, ce qu'il fait voler sur un stock que ses bases aériennes remplissent. Détruire une usine ou couper une route affaiblit ses troupes ; prendre ses bases vide son ciel.
- **Elle remet les zones en état à un rythme lisible.** Les convois, les délais et la reconstruction sont décrits dans [Ravitaillement et reconstruction](supply.md).
- **Elle garde le serveur léger.** Une zone loin des joueurs et du front dort : sa garnison n'est plus qu'une ligne de la sauvegarde.
- **Elle se sauvegarde.** Un redémarrage reprend exactement où on en était.
- **Elle se montre.** La [carte du site](admin.md#site-map) affiche la situation en direct.

## La boucle {#loop}

```mermaid
flowchart LR
    P["Les pilotes\nattaquent, détruisent, capturent"] --> C["Crédits\net tâches"]
    P --> E["L'ennemi perd\nzones, usines, bases, routes"]
    E --> R["Ses ressources\nbaissent"]
    R --> A["Moins de CAP, de frappes\net de renforts"]
    A --> P
    C --> S["Boutique :\nrenseignement, drone, CAP,\nrenforts de zone, ravitaillement"]
    S --> P
    E -.->|"il contre-attaque\net ravitaille"| Z["Les zones\nchangent de camp"]
    Z --> P
```

Chaque victoire des pilotes rapporte des crédits, qu'ils dépensent à la boutique.
Chaque usine détruite fait baisser ce que l'ennemi peut engager au sol, chaque base aérienne perdue ce qu'il peut faire voler.
Un ennemi plus faible laisse plus de place aux pilotes.
L'ennemi, lui, ne reste pas passif : il contre-attaque et ravitaille ses zones.

## Une zone ne change jamais de camp d'un coup {#zone-cycle}

Quand la garnison d'une zone est détruite, la zone devient **neutre**.
On la prend en y tenant le terrain, sans ennemi dans la zone : 2 minutes avec des troupes CTLD ou un convoi, 10 minutes avec des hélicoptères posés seuls (qui n'y laissent alors qu'une petite garnison).
Tous les hélicoptères comptent, pas seulement ceux de transport.
En vol, ils ne comptent pas.

![Une zone rouge devient neutre quand sa garnison est détruite, puis bleue quand des troupes bleues y tiennent le terrain 2 minutes](../../assets/img/mission-maker/campaign-zone-cycle.fr.svg)

Les slots suivent les bases : un aérodrome pris passe au camp du preneur, avec ses slots.

## Les différences avec les autres modes {#differences}

| | Campagne persistante | [Campagne multi-missions](../CAMPAIGN.md) | [Foothold](../FOOTHOLD.md) |
|---|---|---|---|
| Durée | une mission, des semaines | une suite de missions, jouées une fois chacune | une mission, des semaines |
| L'état avance… | pendant le vol | entre deux missions (`campaign apply`) | pendant le vol |
| Fichier de description | `campaign.yaml` (`mode: persistent`) | `campaign.yaml` | script Foothold |
| Base technique | scripts VEAF | scripts VEAF | Moose |
| Briefing | dossier de théâtre et planchette | briefing de campagne et de mission | celui de Foothold |

La campagne persistante et la campagne multi-missions partagent le même `campaign.yaml` (mêmes zones, mêmes garnisons) : seul `mode: persistent` les distingue.
La campagne persistante s'inspire de Foothold pour le jeu (zones, boutique, crédits), mais ne repose pas sur Moose.

## Ce qui a été éprouvé, et ce qui reste à vérifier {#status}

La campagne « Bouclier de l'Oronte » (nord de la Syrie) tourne en permanence depuis novembre 2026 sur le serveur « VEAF (www.veaf.org) [fr] - Campagne ».
Plusieurs soirées de vol ont corrigé le premier jet : l'économie de l'IA, les convois, la défense aérienne, le ravitaillement.
La liste de ce qui n'est écrit et testé que hors de DCS est dans [Ce qui reste à vérifier en jeu](../PERSISTENT_CAMPAIGN.md#to-verify).
