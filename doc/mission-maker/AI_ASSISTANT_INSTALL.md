# Installer l'assistant IA de création de missions

> **Public** : créateurs de missions VEAF qui veulent créer et éditer une mission en langage naturel avec un assistant IA (Claude, Gemini ou une autre IA), branché sur le serveur `veaf-mission-mcp`.

Les outils VEAF contiennent tout ce dont l'assistant a besoin : le serveur MCP qui agit sur vos missions (les « mains »), le guide de création qui lui dit comment s'y prendre (le « cerveau »), les limites connues des outils et de DCS, et les consignes pour construire une mission complète.
Rien à chercher ailleurs, ni sur GitHub ni dans la documentation : une fois les outils installés et l'assistant branché, demandez-lui simplement « crée une mission ».
Le catalogue de ce que vous pouvez lui demander est dans [AI_ASSISTANT_CATALOG.md](AI_ASSISTANT_CATALOG.md).

> **En cinq étapes**
>
> 1. Choisissez une IA dans le tableau [Quelle IA choisir ?](#which-ai), par exemple OpenCode.
> 2. Installez-la sur votre PC, ouvrez-y un compte si elle en demande un, et [choisissez-y un modèle](#which-model) : c'est lui qui fait le travail.
> 3. Lancez-la et dites-lui : « installe les outils IA VEAF : https://veaf.github.io/documentation/latest/mission-maker/AI_ASSISTANT_INSTALL/ ».
>    Avec Claude Desktop en mode chat, qui ne lance pas de commande, tapez plutôt vous-même [les cinq commandes](#for-an-ai-assistant) dans PowerShell.
> 4. Quand elle vous le demande, quittez-la complètement et relancez-la : elle ne lit ses outils qu'au démarrage.
> 5. Dites-lui : « crée une mission DCS ».

## La démo en vidéo {#demo-video}

Les cinq étapes, faites sur un PC Windows vide avec une IA gratuite : l'installation, puis une mission complète avec son briefing.
Six minutes, en anglais avec les sous-titres français ; la construction de la mission, une demi-heure en réalité, y est accélérée.

<iframe src="https://www.youtube-nocookie.com/embed/X3tJr130jSU?cc_load_policy=1&cc_lang_pref=fr&hl=fr" title="Créer une mission DCS World avec une IA gratuite" style="width:100%;aspect-ratio:4/3;border:0" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" referrerpolicy="strict-origin-when-cross-origin" allowfullscreen loading="lazy"></iframe>

## Quelle IA choisir ? {#which-ai}

Il faut une application qui sait lancer un serveur MCP **sur votre PC** : les chats dans le navigateur (ChatGPT web, Le Chat, l'appli Gemini) ne le peuvent pas.
Les offres gratuites changent souvent ; ce tableau date d'octobre 2026, et aucun éditeur ne publie le quota gratuit exact.

| Application | Gratuit | Ce qu'elle fait avec VMCT |
|---|---|---|
| **Claude Desktop** (mode chat) | plan gratuit, quota limité ; Anthropic ne dit pas si ce plan accepte un serveur local (à vérifier) | la plus simple pour commencer : elle construit la mission et son briefing avec les actions VEAF, mais ne lance aucun programme sur votre PC — ni l'installation, ni les cartes et le README d'une Open Training |
| **ChatGPT Desktop, onglet Codex** | inclus dans le plan gratuit, quota limité | tout, installation comprise ; interface orientée développeurs |
| **OpenCode** | modèles gratuits proposés pour une durée limitée | tout, installation comprise, avec un modèle [bien choisi](#which-model) ; s'utilise dans un terminal |
| **Antigravity** (Google) | gratuit, quotas hebdomadaires | tout, installation comprise ; c'est un éditeur de code |
| **Claude Cowork** (dans Claude Desktop) | plan Claude payant, Pro et au-delà d'après des guides tiers d'octobre 2026 (à vérifier sur la page de tarifs d'Anthropic) | tout, sauf lancer DCS ; l'assistant tourne dans le cloud et les outils VEAF sur votre PC : voir [Claude Cowork](#cowork) |
| **Claude Code** | abonnement Claude payant | tout ; c'est l'outil avec lequel VMCT est développé |

**Gemini CLI** reste branché par `ai-setup`, mais il ne sert plus les comptes Google gratuits depuis juin 2026 : Google le remplace par Antigravity.

### Choisir le modèle {#which-model}

Dans OpenCode, Codex ou Antigravity, l'application sait lancer des commandes, mais c'est le **modèle** choisi dedans qui décide s'il s'en sert bien : comprendre la consigne, prendre le bon outil, tenir le fil sur une vingtaine d'étapes.
Deux modèles gratuits du même OpenCode, avec les mêmes outils, ont donné l'un une installation réussie en trois minutes, l'autre rien au bout de sept.
Rien dans la fiche d'un modèle ne dit lequel réussira ; trois règles suffisent :

1. **L'installation sert de test.** Si, après cinq minutes, l'IA n'a pas lancé le programme de mise à jour des outils VEAF, elle n'y arrivera pas : arrêtez-la, changez de modèle et recommencez.
   Une IA qui ouvre la page dans un navigateur et la parcourt au lieu de lancer les commandes est mal partie.
2. **Préférez un modèle qui ne garde pas vos données.** OpenCode l'indique pour chacun de ses modèles gratuits ; certains servent, pendant leur période gratuite, à améliorer le modèle avec ce que vous lui envoyez.
3. **Un modèle qui a réussi l'installation réussit en général la mission** : c'est le même travail, plus long.

Dans nos essais d'octobre 2026, sur OpenCode, **DeepSeek v4.1 Flash** (gratuit, sans conservation des données) a installé les outils en deux à trois minutes puis créé une mission complète ; **Big Pickle**, le modèle proposé par défaut, n'a pas réussi l'installation.
Un seul essai chacun, et la liste des modèles gratuits change souvent : prenez-le comme un point de départ, et la règle 1 comme juge.

## Pour un assistant IA : tout installer {#for-an-ai-assistant}

Cette section se lit aussi par l'IA elle-même : dites-lui « installe les outils VEAF en suivant https://veaf.github.io/documentation/latest/mission-maker/AI_ASSISTANT_INSTALL/ » et elle fait ce qui suit.
Il faut pour cela une IA qui sait lancer des commandes sur votre PC, comme Codex, OpenCode, Antigravity ou Claude Code.
**Claude Desktop en mode chat ne le peut pas** : tapez alors ces commandes vous-même, dans PowerShell (menu Démarrer → « PowerShell ») :

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\VEAF\outils" | Out-Null
Set-Location "$env:USERPROFILE\VEAF\outils"
Invoke-WebRequest https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/download/published-latest/veaf-tools-updater.exe -OutFile veaf-tools-updater.exe -UseBasicParsing
.\veaf-tools-updater.exe
.\veaf-tools.exe ai-setup
```

1. Le dossier `%USERPROFILE%\VEAF\outils` reçoit les outils : c'est leur place définitive, à part de vos missions.
2. `veaf-tools-updater.exe` télécharge la dernière version et installe `veaf-tools.exe` à côté de lui.
3. `veaf-tools.exe ai-setup` branche le serveur dans chaque assistant IA installé sur le PC — Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode, [Cherry Studio](#cherry-studio) — et dit pour chacun ce qu'il a fait.

Ensuite, **quittez complètement l'assistant IA et relancez-le** : il ne lit ses serveurs qu'au démarrage.
Si vous tapez les commandes vous-même pour Claude Desktop, quittez-le **avant** `ai-setup` : il garde ses réglages dans le même fichier, et pourrait réécrire sa propre copie par-dessus.

> **Sécurité Windows** : si Windows bloque un `.exe` téléchargé, clic droit → **Propriétés** → cochez **Débloquer** → **OK**.

**Comment savoir que ça marche** : demandez à l'assistant « quelle version de veaf-tools utilises-tu ? ».
Il doit répondre avec la version installée, celle qu'affiche `.\veaf-tools.exe about`.

## Utiliser l'assistant {#use}

Demandez en langage naturel.
Pour une nouvelle mission, « crée une mission » suffit : l'assistant vous demande laquelle des trois sortes vous voulez, puis charge les consignes qui vont avec.

- **Une mission à objectifs, jouée en une séance** : un package, un ou plusieurs objectifs, une menace, un retour.
  L'assistant demande la carte, les appareils et le nombre de pilotes, la durée de la séance et le genre de mission, puis **propose un scénario**.
  Vous en demandez d'autres autant que vous voulez, vous posez vos questions ; rien n'est écrit tant que vous n'avez pas validé un scénario.
  Ensuite il construit la mission et son briefing.
- **Une mission Open Training** : une mission d'entraînement VEAF sur une carte entière — bases, soutien, défense aérienne, zones d'entraînement graduées, zones de combat, QRA, CAP, météo.
  L'assistant ne pose que quatre ou cinq questions : la carte, l'époque, le gabarit, une éventuelle mission dont s'inspirer, les escortes.
- **Une campagne persistante** : une seule mission qui tourne des semaines sur un serveur, des zones qui changent de camp, un front qui bouge tout seul.
  L'assistant demande la carte, votre camp et le front, puis construit la campagne et sa mission ; la [page de la campagne](PERSISTENT_CAMPAIGN.md#with-an-ai) dit quoi lui dire, étape par étape.

Il vous demande aussi où créer le dossier de la mission, s'il n'en a pas déjà un.
Le briefing d'une mission à objectifs — document et son PDF, cartes, images du briefing DCS — est produit par les outils eux-mêmes, même avec Claude Desktop en mode chat ; les cartes et le README d'une Open Training demandent encore une IA qui lance des programmes, et une IA qui ne le peut pas vous dit ce qu'elle n'a pas pu produire.
Pour modifier une mission existante, donnez-lui le chemin de son dossier et décrivez ce que vous voulez :

> « Dans ma mission `Documents\VEAF\Missions\Syrie`, ajoute une combat zone de SAM longue portée au nord de Damas. »

L'assistant place les éléments, valide et construit le `.miz` sans que vous quittiez la conversation.

Deux conseils valent pour toutes les IA :

- **Dites comment la sortie doit se voler.** Si vous avez une idée du profil (« suivi de terrain dans les vallées », « pop-up depuis la mer »), dites-la quand vous choisissez le scénario : l'assistant apporte des connaissances générales, vous apportez l'œil du pilote.
- **Vérifiez le résultat dans DCS avant de le partager.** L'assistant ne lance pas DCS : la liste qu'il vous donne à la fin est la liste à vérifier en jeu.

### Claude Cowork {#cowork}

Dans Cowork, l'assistant tourne dans le cloud, et rejoint votre PC par l'application Claude Desktop : les outils VEAF, eux, tournent sur votre PC, sous votre compte Windows.
`ai-setup` les déclare à Claude Desktop, et Cowork s'en sert tels quels : dans une session Cowork, les actions VEAF apparaissent sous le nom `veaf-mission-editor`.
Ça marche, à condition de savoir comment les deux moitiés se parlent :

1. **Connectez le dossier de vos missions avant de demander une mission.** Bouton « Add folder » de Claude Desktop, puis un dossier vide, par exemple `Documents\VEAF\Missions` : l'assistant ne voit que les fichiers des dossiers connectés.
2. **Donnez-lui le chemin complet où créer la mission.** Sinon il devine : dans la session qui a servi d'exemple, il a visé le profil d'un autre compte Windows du PC et a reçu « Access denied ».
3. **Un dossier doit être connecté et accessible en écriture à votre compte.** Le connecter le rend lisible par l'assistant ; les outils VEAF y écrivent avec vos propres droits Windows.
4. **Il n'y a pas de commande `/export` dans Cowork**, mais demander à l'assistant d'exporter la session en JSON fonctionne : c'est ce qu'il faut nous envoyer quand quelque chose ne va pas.

## Mises à jour {#updates}

Le serveur se met à jour tout seul : au démarrage de l'assistant, au plus une fois toutes les 4 heures, il regarde si une version plus récente est sortie et lance alors l'updater en arrière-plan, dans son dossier.
L'updater ne fait que la télécharger : la nouvelle version attend à côté de celle installée, sous le nom `veaf-tools.exe.staged`, et prend le relais au démarrage suivant d'un assistant, quand plus aucun autre `veaf-tools.exe` ne tourne.
D'ici là, chaque assistant ouvert continue de fonctionner sur sa version : remplacer l'exécutable sous un serveur en marche cassait ses actions suivantes (`Error -3 while decompressing data`), et jusqu'à la 6.31.1 la mise à jour faisait exactement ça.
Si vous gardez un assistant ouvert plusieurs jours, fermez-les tous puis relancez-en un pour prendre la mise à jour.
Pour couper ce comportement, le même réglage coupe aussi l'annonce des nouvelles versions dans le terminal : `.\veaf-tools.exe user-config --set check_updates=false`.
On peut toujours mettre à jour à la main, en relançant `.\veaf-tools-updater.exe` dans le dossier des outils : il met aussi en place une version en attente, et prévient quand un `veaf-tools.exe` tourne — fermez d'abord les assistants.

Si vous déplacez le dossier des outils, relancez `.\veaf-tools.exe ai-setup` depuis son nouvel emplacement : l'assistant lance l'exécutable par son chemin complet.

## Une autre IA compatible MCP {#other-mcp-client}

`ai-setup` connaît Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode et Cherry Studio.
Le serveur VEAF est un programme standard : n'importe quelle autre IA qui sait lancer un **serveur MCP local** peut s'en servir, une fois déclaré à la main.
Toutes ces IA demandent les deux mêmes informations : la **commande** (le chemin complet de `veaf-tools.exe`) et ses **arguments** (`mcp`).
La plupart les lisent dans un fichier JSON de cette forme :

```json
{
  "mcpServers": {
    "veaf-mission-editor": {
      "command": "C:\\Users\\<vous>\\VEAF\\outils\\veaf-tools.exe",
      "args": ["mcp"]
    }
  }
}
```

> **Les barres obliques inverses sont doublées** : c'est la règle du JSON, une seule `\` y est un caractère spécial.
> Écrire le chemin tel qu'il s'affiche dans l'explorateur rend le fichier illisible.

Cherchez « MCP » dans la documentation de votre IA : le nom du fichier change, les deux informations restent les mêmes.
Le serveur demande à l'IA de lire son guide de création avant toute action, mais toutes les IA ne tiennent pas compte de cette demande ; si la vôtre se met à deviner, commencez la conversation par :

> « Avant toute chose, lis le guide de création VEAF avec l'action `describe_authoring_guide`, puis les limites connues avec `describe_known_limitations`. »

### Un modèle local {#local-model}

Un modèle qui tourne sur votre carte graphique (llama.cpp avec `llama-server --mcp-servers-config`, par exemple) a un contexte bien plus petit qu'une IA en ligne : souvent 32 000 à 80 000 tokens.
Le serveur VEAF a pour lui un **profil compact** : il sert son guide par sections, lit les gros fichiers par tranches, coupe toute réponse au-delà de 8 000 caractères en disant comment lire la suite.
Ajoutez la variable `VEAF_MCP_PROFILE` à la déclaration du serveur, à côté de `command` et `args` :

```json
"env": {"VEAF_MCP_PROFILE": "compact"}
```

Sans elle, le serveur répond comme à Claude : entier, ce qui convient à une IA en ligne et déborde d'un petit contexte.
Mesuré le 25 novembre 2026 en profil compact : une mission simple, du dossier vide au `.miz` construit et vérifié (une zone de combat), renvoie environ 42 000 caractères au modèle, soit environ 21 000 tokens (le JSON compte environ 2 caractères par token).
Il faut y ajouter ce que le modèle écrit et réfléchit : prévoyez au moins 64 000 tokens de contexte.
Une mission à objectifs ou un Open Training lisent en plus leur prompt, page par page : comptez plus large.

#### Cherry Studio {#cherry-studio}

Cherry Studio est le client de chat que nous utilisons avec un modèle local.
`ai-setup` y règle le serveur MCP nommé `veaf` : il le crée s'il n'existe pas.

**Fermez Cherry Studio avant de lancer `ai-setup`.**
Cherry garde ses serveurs dans sa base de données, et réécrit les liens d'un assistant quand il l'enregistre : une modification faite pendant qu'il tourne peut être perdue.
Si Cherry est ouvert, `ai-setup` le dit et ne touche à rien.

Ce que `ai-setup` écrit dans le serveur `veaf` :

1. la commande : le chemin complet de `veaf-tools.exe`, celui que vous lancez ;
2. l'argument `mcp` ;
3. la variable `VEAF_MCP_PROFILE=compact`, ajoutée aux autres variables du serveur, qui restent ;
4. le serveur actif, de type `stdio` : un serveur désactivé, par exemple importé par un lien `cherrystudio://`, est réactivé.

Par défaut, `ai-setup` ne relie le serveur à aucun assistant de Cherry et n'en délie aucun.
Un assistant de Cherry ne voit le serveur VEAF que s'il lui est relié : nommez l'assistant à relier.

```powershell
.\veaf-tools.exe ai-setup --cherry-assistant "VEAF - édition de mission"
```

Le nom doit être exactement celui de l'assistant dans Cherry : majuscules, accents, espaces et tiret compris.
Répétez l'option pour relier plusieurs assistants ; un nom inconnu est signalé, sans erreur.

Si vous lancez Cherry avec `--user-data-dir`, donnez le même dossier à `ai-setup` :

```powershell
.\veaf-tools.exe ai-setup --cherry-data-dir "E:\AI\mon-profil-cherry" --cherry-assistant "VEAF - édition de mission"
```

Sans cette option, `ai-setup` règle le dossier que Cherry utilise lui-même, `%APPDATA%\CherryStudio` en général.

Pour ne régler que Cherry, sans toucher aux autres assistants IA du PC, ajoutez `--only cherry` :

```powershell
.\veaf-tools.exe ai-setup --only cherry --cherry-assistant "VEAF - édition de mission"
```

Avec `--only cherry`, un Cherry introuvable est une erreur.
Avant d'écrire, `ai-setup` copie la base à côté d'elle, sous le nom `cherrystudio.sqlite.veaf-backup-<date>`, dans le dossier `Data` de ce dossier Cherry (`%APPDATA%\CherryStudio\Data` en général).
Relancé sans changement à faire, il n'écrit rien.

`ai-setup` refuse aussi, sans rien écrire, quand la base n'existe pas (Cherry 1.x, ou jamais lancé), quand ses tables ne sont pas celles qu'il connaît, ou quand deux serveurs s'appellent `veaf`.
Il a été écrit et testé avec Cherry Studio 2.2.3 ; si une version plus récente change ses tables, déclarez le serveur à la main dans Cherry (ses réglages MCP, import JSON).
La version portable de Cherry garde sa base à côté de son exécutable : `ai-setup` ne la trouve pas, déclarez-y le serveur à la main.
Relancez ensuite Cherry Studio.

### Les invites du serveur VEAF {#mcp-prompts}

Le serveur VEAF propose aussi quatre **invites** (prompts MCP), une par type de mission : *Mission one-shot* (une séance), *Open Training* (une carte entière), *Mission dynamique* (une seule mission à la Foothold : zones qui changent de camp, front qui avance) et *Campagne persistante* (plusieurs missions, une par soir).
Un client qui les gère, comme Cherry Studio, les liste dans son sélecteur d'invites.
Choisissez-en une : une fenêtre demande quelques champs (carte, époque, appareils, camp…), puis un court message apparaît dans la zone de saisie.
Relisez-le, corrigez-le si besoin, envoyez-le : le modèle charge alors le prompt de ce type de mission et vous pose le reste des questions une par une.
Un champ facultatif laissé vide laisse le choix au modèle.

Attention aux noms : l'invite *Mission dynamique* donne ce que la section [Utiliser l'assistant](#use) appelle une campagne persistante, une seule mission qui tourne des semaines ([page de la campagne](PERSISTENT_CAMPAIGN.md)).
L'invite *Campagne persistante*, elle, enchaîne plusieurs missions, une par soir ([campagne multi-missions](CAMPAIGN.md)).

Neuf autres invites **modifient une mission qui existe déjà** : *Ajouter une QRA*, *une zone de combat*, *un JTAC*, *un groupe au sol*, *un ravitailleur ou un AWACS*, *un FARP*, *un groupe aéronaval*, *une CAP à la demande* et *un objet statique*.
Elles demandent le dossier de la mission et un lieu : un nom de la carte (« 10 km au nord de <ville> ») ou des coordonnées DCS.
Le modèle ajoute la chose, ne touche à rien d'autre, puis valide et construit la mission une seule fois, à la fin.

Le détail des arguments est dans la [page développeur](../developer/mission-editing-mcp.md#mcp-prompts).

## Une IA sans MCP {#no-mcp}

Une IA de chat dans le navigateur ne peut pas lancer de programme sur votre PC : elle ne lit pas votre mission, ne la modifie pas, ne la construit pas.
Elle reste utile pour **comprendre** et **rédiger** : expliquer une option, proposer un bloc de `mission.yaml`, relire un message d'erreur.
Pour qu'elle ne réponde pas de mémoire, donnez-lui la page qui fait foi — la [référence `mission.yaml`](../MISSION_YAML_REFERENCE.md), la fiche du script concerné — en la collant dans la conversation ou en lui donnant son adresse.
Puis vérifiez ce qu'elle propose avec `.\veaf-tools.exe mission validate` avant de construire : c'est vous qui faites tourner les outils.

## Tester une pré-release (avancé) {#pre-release}

Pour éprouver une **pré-release**, installez-la à la place de la version stable en passant son tag à l'updater :

```powershell
.\veaf-tools-updater.exe --tag published-v6.9.21-rc1
```

Les missions que l'assistant crée ensuite reçoivent la même version si la variable `VEAF_MCP_UPDATER_TAG` porte ce tag au démarrage de l'assistant : `$env:VEAF_MCP_UPDATER_TAG = "published-v6.9.21-rc1"`.
Tant que cette variable est posée, le serveur ne se met pas à jour tout seul : il reste sur la pré-release que reçoivent les missions.
