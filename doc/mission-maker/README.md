# Guide du créateur de missions

Intégrez le framework Lua VEAF dans vos missions DCS World pour offrir à vos joueurs du spawning dynamique, des zones de combat, des assets gérés, et plus — sans placer des centaines d'unités dans l'éditeur.

<div class="grid cards" markdown>

-   :material-compass-outline:{ .lg .middle } **Découvrir VMCT**

    ---

    La vue d'ensemble, en dix minutes.

    [:octicons-arrow-right-24: Découvrir VMCT](DISCOVER.md)

-   :material-hammer-wrench:{ .lg .middle } **Ma première mission**

    ---

    Le tutoriel, du dossier vide à la mission qui tourne.

    [:octicons-arrow-right-24: Tutoriel](TUTORIAL.md)

-   :material-robot-outline:{ .lg .middle } **Créer avec une IA**

    ---

    Claude, Gemini ou une autre IA : vous décrivez la mission, elle la construit.

    [:octicons-arrow-right-24: Installer l'assistant IA](AI_ASSISTANT_INSTALL.md)

-   :material-file-restore-outline:{ .lg .middle } **Reprendre une mission**

    ---

    Une mission VEAF v5 à passer en v6, ou celle d'un autre auteur à adopter.

    [:octicons-arrow-right-24: Migrer une mission v5](MIGRATION_GUIDE.md)<br>
    [:octicons-arrow-right-24: Adopter une mission tierce](CONVERT_OTHER.md)

</div>

Les [fiches par concept](concepts/README.md) sont ce que vous rouvrez ensuite, une par une.

---

## Démarrage rapide — Votre première mission VEAF

### 1. Installer les outils

> **Le `.\` est obligatoire.** Le terminal Windows par défaut est PowerShell, qui ne cherche pas dans le dossier courant — exprès.
> `cmd.exe` accepte les deux formes, donc `.\` marche partout.
> Voir [PowerShell ou invite de commandes ?](GUIDE.md#powershell-vs-cmd).

```powershell
# Téléchargez veaf-tools-updater.exe depuis la dernière release GitHub et placez-le dans le dossier de votre projet de mission.
.\veaf-tools-updater.exe
```

> **Sécurité Windows :** Windows peut bloquer les fichiers `.exe` téléchargés depuis Internet. Si le fichier ne s'exécute pas, faites un clic droit dessus → **Propriétés** → onglet **Général** → cochez **Débloquer** en bas de la fenêtre → **OK**.

Ceci télécharge `veaf-tools.exe` et les scripts Lua VEAF dans votre répertoire de travail.

> **Langue :** Les messages s'affichent dans la langue du système automatiquement (anglais ou français). Pour changer la langue : `.\veaf-tools.exe user-config --set lang=fr`. Voir [Configuration de la langue](GUIDE.md#global-user-configuration).

### 2. Créer une mission dans l'éditeur DCS

Créez une mission `.miz` standard (placez vos unités, waypoints, météo, etc.). Pas besoin d'ajouter de trigger VEAF — l'outil de build s'en charge.

### 3. Préparer le dossier mission, puis y extraire la mission

```powershell
.\veaf-tools.exe mission prepare .
.\veaf-tools.exe mission extract ma-mission.miz
```

`mission prepare` crée `mission.yaml` (le choix des modules) et la structure du dossier mission.
`mission extract` y extrait ensuite le `.miz` (répertoire courant par défaut) ; ce dossier se versionne et se configure.
`extract` seul ne crée pas `mission.yaml` : faites toujours `prepare` d'abord.

### 4. Configurer les modules

Éditez `mission.yaml` à la racine de votre dossier mission pour déclarer quels modules VEAF sont actifs et configurer les assets, zones de combat, raccourcis, sécurité, etc.

### 5. Construire

```powershell
.\veaf-tools.exe mission build ma-mission.miz
```

L'outil de build lit le dossier mission, **injecte automatiquement** le trigger chargeur VEAF, et produit un `.miz` prêt à voler avec toutes les fonctionnalités VEAF MCT.

---

## Ce que vous offrez à vos joueurs

| Module | Expérience joueur |
|--------|-------------------|
| [veafSpawn](scripts/veafSpawn.md) | Spawner n'importe quelle unité via les marqueurs F10 |
| [veafCasMission](scripts/veafCasMission.md) | Entraînement CAS procédural avec niveaux de difficulté |
| [veafCombatZone](scripts/veafCombatZone.md) | Zones de combat prédéfinies, activables à la demande |
| [veafAssets](scripts/veafAssets.md) | Ravitailleurs, AWACS, porte-avions gérés avec auto-respawn |
| [veafCarrierOperations](scripts/veafCarrierOperations.md) | Workflow complet de recovery porte-avions |
| [veafQraManager](scripts/veafQraManager.md) | Scramble QRA automatique en cas d'intrusion |
| [veafAirWaves](scripts/veafAirWaves.md) | Missions de combat aérien par vagues |
| [veafSecurity](scripts/veafSecurity.md) | Protection par mot de passe pour serveurs multijoueurs |

Voir le [catalogue complet des scripts](scripts/README.md) module par module.

---

## Pour aller plus loin

| Document | Quand le lire |
|----------|---------------|
| [Découvrir VMCT](DISCOVER.md) | Dix minutes : ce que sont les pièces et comment elles s'articulent |
| [Tutoriel — votre première mission](TUTORIAL.md) | Un fil unique, du dossier vide à la mission qui tourne |
| [Les fiches](concepts/README.md) | Une page courte par concept, avec un exemple qui marche |
| [Les messages du build](build-messages/README.md) | Le build a affiché quelque chose et vous voulez savoir quoi en faire |
| [Guide complet](GUIDE.md) | Installation détaillée, configuration et déroulé du build |
| [Guide de migration](MIGRATION_GUIDE.md) | Conversion depuis VEAF MCT v5 ou ajout de VEAF MCT à une mission existante |
| [Référence des scripts](scripts/README.md) | Documentation par module avec commandes et exemples de config |
| [Assistant IA — installation](AI_ASSISTANT_INSTALL.md) | Brancher votre assistant IA (`ai-setup`) pour créer/éditer une mission en langage naturel |
| [Assistant IA — catalogue](AI_ASSISTANT_CATALOG.md) | Ce que vous pouvez demander à l'assistant IA, en langage clair |
