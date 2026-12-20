# veafCommands — Le répartiteur des commandes marqueur

**Module ID:** `COMMANDS` | **Fichier:** `veafCommands.lua`

---

## Objectif

C'est le **point d'entrée unique** de toutes les commandes que les joueurs tapent dans un marqueur
F10. Un seul gestionnaire d'événement DCS est enregistré ; il essaie ensuite chaque module dans un
ordre déterminé jusqu'à ce que l'un d'eux traite la commande.

Page destinée aux **développeurs** et aux créateurs de modules : un créateur de mission n'a rien à y
configurer.

---

## Ce que le module garantit

**Chaque commande déclare son palier de sécurité, et l'oubli est refusé au chargement.** Quatre
gestionnaires sur neuf avaient dérivé vers « aucun contrôle » sans que rien ne le signale
(`SECREV-2`) : le palier est désormais un argument sans valeur par défaut, et un module qui ne le
déclare pas ne s'enregistre pas.

| Valeur déclarée | Signification |
|-----------------|---------------|
| `ADMIN` · `SENIOR_PILOT` · `KNOWN_PILOT` | Le répartiteur applique le contrôle **avant** le gestionnaire, sur l'identité de l'auteur du marqueur |
| `OPEN` | Ouvert à tous — dit explicitement, plutôt qu'obtenu en omettant le palier |
| `veafCommands.SECURITY_HANDLED` | Le gestionnaire vérifie lui-même, parce qu'il lit un mot de passe dans le texte du marqueur ; le répartiteur ne double pas le contrôle |

Les anciens noms `L0` / `L1` / `L9` restent acceptés le temps d'une release et signalent leur dépréciation une
fois par nom. Un nom inconnu déclenche une erreur d'assertion à l'enregistrement.

**Un palier inconnu au moment du dispatch refuse la commande** plutôt que de la laisser passer :
l'enregistrement l'interdit déjà, donc y arriver signifie que la table a été modifiée en cours de
partie.

---

## L'ordre d'essai {#priorities}

Les gestionnaires sont essayés par priorité croissante. Le premier qui renvoie `true` traite
l'événement et le marqueur est retiré.

Un gestionnaire qui déclare son mot-clé (`_move`, `_opposition`…) n'est essayé que si le texte du marqueur le contient.
Le contrôle de sécurité ne vient qu'ensuite : un marqueur « RDV ici » ne déclenche donc aucune demande de mot de passe.

| Priorité | Module |
|----------|--------|
| 10 | `veafShortcuts` — les alias, qui se réécrivent en commandes brutes |
| 20 | `veafSpawn` |
| 30 | `veafNamedPoints` |
| 40 | `veafCasMission` |
| 50 | `veafSecurity` |
| 60 | `veafMove` |
| 62 | `veafGroundAI` |
| 70 | `veafRadio`, `veafOpposition` (`_opposition`), `veafCampaignEconomy` (`_task`, campagne persistante) |
| 80 | réservée à `veafRemote`, qui n'enregistre aucun gestionnaire aujourd'hui |

Les alias passent en premier **par construction** : ils traduisent `-sa6` en `_spawn group, name ...`
avant que les modules ne voient le texte.

---

## Le chemin de contournement {#bypass}

`veafInterpreter` exécute au démarrage les commandes écrites dans les **noms d'unités** par le
créateur de la mission. Ce chemin **contourne le contrôle de sécurité** volontairement : ces
commandes viennent de l'auteur de la mission, pas d'un joueur. Un test verrouille ce comportement, pour
qu'un changement soit délibéré.

---

## La politique de marqueurs d'une mission {#marker-policy}

Une mission peut restreindre des marqueurs au-delà du palier de leur module, avec `veafCommands.markerPolicy`.
C'est une fonction qui reçoit le texte du marqueur et répond `nil` (rien à ajouter), `"ADMIN"` (réservé aux administrateurs) ou `"disabled"` (coupé dans cette mission).
La campagne persistante s'en sert pour réserver ou couper ce qui y serait de la triche.
Seul le marqueur d'un joueur est soumis à cette politique ; les commandes de `veafInterpreter` ne le sont pas.
Un marqueur refusé est signalé à son auteur.

## Une commande tapée hors de la carte F10 {#execute-as}

`veafCommands.executeAs(pos, texte, camp, niveau, auteur)` exécute une commande marqueur venue d'ailleurs que la carte F10, par exemple la carte du site web.
Elle passe par les mêmes gestionnaires, la même politique de marqueurs et les mêmes contrôles de palier qu'un marqueur posé par un joueur ; `niveau` tient lieu de celui de l'auteur.
Elle rend si la commande a tourné, et sinon pourquoi : `policy`, `level`, `unknown`, `not_run`, `refused` ou `error`.

---

## Configuration `mission.yaml`

Aucune. Le module est de l'infrastructure : il se charge toujours.

---

## Voir aussi

- [veafSecurity](veafSecurity.md) — les paliers, et ce qu'un pilote non listé doit faire
- [veafShortcuts](veafShortcuts.md) — les alias, premiers servis
- [veafInterpreter](veafInterpreter.md) — les commandes dans les noms d'unités
