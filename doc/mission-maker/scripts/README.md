# Référence des scripts — Modules Lua VEAF

Tous les modules sont regroupés dans `veaf-scripts.lua` et chargés au démarrage de la mission. Cette page vous aide à trouver le bon module pour vos besoins.

---

## Trouver un module

### Par étape du workflow mission-maker

Que construisez-vous ? Choisissez l'étape qui correspond.

| Étape | Modules | Objectif |
|-------|---------|----------|
| **Fondation** | `veaf.lua`, `veafMarkers`, [veafRadio](veafRadio.md), [veafInterpreter](veafInterpreter.md), [veafCommands](veafCommands.md), [veafI18n](veafI18n.md), [veafUnits](veafUnits.md), `veafEventHandler`, `veafCacheManager` | Infrastructure de base (toujours chargée) |
| **Mise en place** | [veafSecurity](veafSecurity.md), [veafNamedPoints](veafNamedPoints.md), [veafAirbases](veafAirbases.md) | Contrôle d'accès, positions sur la carte, données des bases aériennes |
| **Spawning** | [veafSpawn](veafSpawn.md), [veafMove](veafMove.md), [veafGroundAI](veafGroundAI.md) | Permettre aux joueurs de créer, déplacer et piloter des unités |
| **Types de mission** | [veafCasMission](veafCasMission.md), [veafCombatMission](veafCombatMission.md), [veafCombatZone](veafCombatZone.md), [veafTransportMission](veafTransportMission.md), [veafQraManager](veafQraManager.md), [veafAirWaves](veafAirWaves.md), [veafCampaign](veafCampaign.md) | Scénarios de gameplay structurés |
| **Assets & services** | [veafAssets](veafAssets.md), [veafCarrierOperations](veafCarrierOperations.md), [veafGrass](veafGrass.md), [veafWeather](veafWeather.md) | Ravitailleurs/AWACS/porte-avions gérés, météo |
| **Protection** | [veafMissileGuardian](veafMissileGuardian.md), [veafSanctuary](veafSanctuary.md) | Défense anti-missiles, zones sûres |
| **Assistance en vol** | [veafAssist](veafAssist.md) | Checklists guidées : la mission encadre le bon interrupteur dans le cockpit et coche la ligne |
| **Debrief** | [veafCombatLog](veafCombatLog.md) | Chaque tir, coup au but et destruction dans un fichier, pour le récap par pilote |
| **Intégrations** | [veafSkynetIadsHelper](veafSkynetIadsHelper.md) | Systèmes IADS tiers |

### Par interaction joueur

Que vivront vos joueurs ?

| Action joueur | Module | Ce qui se passe |
|---------------|--------|-----------------|
| Place un marqueur avec `_spawn ...` | [veafSpawn](veafSpawn.md) | Des unités apparaissent à la position du marqueur |
| Place un marqueur avec `_cas` | [veafCasMission](veafCasMission.md) | Zone de cibles aléatoire générée |
| Ouvre F10 → Autres → VEAF → ZONES DE COMBAT → [zone] → Activer la zone | [veafCombatZone](veafCombatZone.md) | Zone de combat prédéfinie activée |
| Entre dans une zone de vagues aériennes | [veafAirWaves](veafAirWaves.md) | Combat aérien par vagues lancé |
| Ouvre F10 → Autres → VEAF → MOYENS → [ressource] | [veafAssets](veafAssets.md) | Info, respawn |
| Ouvre F10 → Autres → VEAF → OPS PORTE-AVIONS → OPS PORTE-AVIONS - BLEU → [porte-avions] → Démarrer les opérations aériennes pour 45 minutes | [veafCarrierOperations](veafCarrierOperations.md) | Le porte-avions se met face au vent |
| Entre dans une zone protégée | [veafQraManager](veafQraManager.md) | Des intercepteurs IA décollent |
| Tape `_auth elevate` | [veafSecurity](veafSecurity.md) | Le groupe monte au niveau du demandeur pendant 2 minutes |
| Un pilote ennemi s'attarde dans une zone sanctuaire | [veafSanctuary](veafSanctuary.md) | Il est averti, puis son avion est détruit |

### Par fréquence d'utilisation

Quelle est la fréquence d'utilisation de ce module ?

| Fréquence | Modules |
|-----------|---------|
| **Essentiel** (presque toutes les missions) | [veafSpawn](veafSpawn.md), [veafAssets](veafAssets.md), [veafNamedPoints](veafNamedPoints.md), [veafSecurity](veafSecurity.md) |
| **Courant** (la plupart des missions de combat) | [veafCasMission](veafCasMission.md), [veafCombatZone](veafCombatZone.md), [veafAirWaves](veafAirWaves.md), [veafCarrierOperations](veafCarrierOperations.md) |
| **Situationnel** (scénarios spécifiques) | [veafQraManager](veafQraManager.md), [veafTransportMission](veafTransportMission.md), [veafMove](veafMove.md), [veafGrass](veafGrass.md), [veafWeather](veafWeather.md), [veafAirbases](veafAirbases.md) |
| **Spécialisé** (configurations avancées) | [veafMissileGuardian](veafMissileGuardian.md), [veafSanctuary](veafSanctuary.md), [veafSkynetIadsHelper](veafSkynetIadsHelper.md), [veafCampaign](veafCampaign.md) |

---

## Modèle de chargement et d'initialisation

Chaque module suit le même modèle :

```lua
-- Optionnel : surcharger les valeurs par défaut avant l'initialisation
veafModuleName.SomeConstant = value

-- Requis : initialiser le module
veafModuleName.initialize()

-- Certains modules nécessitent aussi un appel à start()
veafModuleName.start()
```

Les modules qui ne sont pas initialisés (`initialize()`) ne consomment aucune ressource et ne créent aucun menu radio.

## Contrôle d'accès

| Module | Fichier | Rôle |
|--------|---------|------|
| [veafSecurity](veafSecurity.md) | `veafSecurity.lua` | Système de permissions basé sur les rôles (mots de passe, niveaux) |

---

## Modules de protection

| Module | Fichier | Rôle |
|--------|---------|------|
| [veafSanctuary](veafSanctuary.md) | `veafSanctuary.lua` | Zones protégées qui détruisent automatiquement les unités intruses |
| [veafSupport](veafSupport.md) | `veafSupport.lua` | AWACS et ravitailleurs tenus hors des défenses ennemies, déplacés et annoncés |
| [veafMissileGuardian](veafMissileGuardian.md) | `veafMissileGuardian.lua` | Intercepte certains missiles entrants pour protéger des ressources |

---

## Intégrations tierces

| Module | Fichier | Rôle |
|--------|---------|------|
| [veafSkynetIadsHelper](veafSkynetIadsHelper.md) | `veafSkynetIadsHelper.lua` | Configure Skynet IADS depuis les données de groupes VEAF |
| `veafSkynetIadsMonitor.lua` | — | Surveille l'état de Skynet IADS et envoie des alertes radio |
| [veafRemote](veafRemote.md) | `veafRemote.lua` | Pont avec le hook serveur VEAF : droits des joueurs et commandes du chat |

---

## Administration serveur

| Composant | Fichier | Rôle |
|-----------|---------|------|
| [veafServerHook](veafServerHook.md) | `VEAF-Server-hook.lua` | Hook serveur dédié : commandes chat (`/send`, `/pause`…), liste des pilotes, restart/télémétrie opt-in |

---

## Une option mal orthographiée est refusée, pas ignorée {#unknown-options}

Quand une commande de marqueur porte une option qu'aucune règle ne reconnaît — presque toujours une faute de frappe — la commande est **refusée** et le nom de l'option vous est affiché, avec une suggestion quand elle est proche d'une option existante :

```
_spawn group, name sa6, headng 270
      ↓
VEAF SPAWN : paramètre(s) inconnu(s), commande abandonnée : 'headng' (vouliez-vous dire « heading » ?)
```

Refuser plutôt qu'exécuter est délibéré : une option inconnue ne fait rien, donc la commande ferait apparaître ou déplacerait autre chose que ce que vous avez demandé — sans que rien ne vous le dise. Le marqueur reste en place, vous corrigez et vous replacez.

La vérification s'applique aux commandes de **`SPAWN`, `CASMISSION`, `MOVE`, `RADIO`, `TRANSPORTMISSION`, `GROUNDAI`** (ordres d'artillerie compris). Le nom affiché est celui que le module utilise aussi comme préfixe dans le log DCS, pour que le message et le log se recoupent.

!!! note "Les alias sont exclus"
    Un alias (`-sa6`, `-samsr`) porte les paramètres de la commande qu'il produit, et non les siens : la vérification y signalerait des options parfaitement valides. Les fautes de frappe dans un alias sont donc attrapées par la commande finale, pas par l'alias.

!!! tip "Ordres d'artillerie : le séparateur est le point-virgule"
    Un ordre d'artillerie est passé comme **valeur** d'une clé `order`, dans un marqueur déjà découpé sur la virgule — d'où le `;` : `aim; shells 10; radius 50`. Si vous mettez une virgule, la vérification vous le signale désormais, au lieu de perdre sans rien dire le reste de l'ordre.

## Raccourcis (alias)

| Module | Fichier | Description |
|--------|---------|-------------|
| [veafShortcuts](veafShortcuts.md) | `veafShortcuts.lua` | Alias courts (`-sa6`, `-shilka`, `-destroy`, etc.) pour les commandes marqueur — [voir la liste complète](veafShortcuts.md#default-aliases-reference) |
| `veafTime.lua` | — | Utilitaires pour le temps de la mission |

---

## Modules de données

Ce sont de purs fichiers de données — aucune initialisation nécessaire.

| Module | Contenu |
|--------|---------|
| `dcsUnits.lua` | Base de données de tous les types d'unités DCS avec leurs attributs |
| `dcsDataExport.lua` | Utilitaires d'export des données d'unités |

---

## Référence API complète

Pour l'API publique complète de chaque module (fonctions, paramètres, valeurs de retour, exemples), consultez la [Référence API Lua](../../LUA_API_REFERENCE.md).
