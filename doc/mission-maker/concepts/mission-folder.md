# Le dossier de mission

## Ce que c'est {#what-it-is}

Un dossier versionnable qui contient **tout** : la mission DCS décompressée, votre configuration,
vos scripts, et les outils. C'est votre unité de travail — le `.miz` n'est plus qu'un produit du
build.

## Le créer {#create-it}

> **Le `.\` est obligatoire.** Le terminal Windows par défaut est PowerShell, qui ne cherche pas
> dans le dossier courant — exprès. `cmd.exe` accepte les deux formes, donc `.\` marche partout.
> Voir [PowerShell ou invite de commandes ?](../GUIDE.md#powershell-vs-cmd).

Placez d'abord `veaf-tools-updater.exe` dans un dossier vide, puis lancez-le depuis ce dossier.
Il y pose `veaf-tools.exe` et `published/`, où `prepare` va chercher les fichiers qu'il copie.
Sans `published/`, `prepare` s'arrête sur une erreur.

```powershell
.\veaf-tools-updater.exe
.\veaf-tools.exe mission prepare --template minimal --theatre Caucasus
```

`prepare` remplit le dossier courant : c'est lui, le dossier de mission.

Douze fichiers apparaissent :

```
ma-mission/
├── mission.yaml                     # la configuration de build
├── src/
│   ├── mission/                     # la mission DCS décompressée (extract l'écrit ici)
│   ├── options                      # la table d'options DCS injectée dans le .miz
│   ├── scripts/
│   │   ├── mission-script.lua       # votre Lua
│   │   └── veafDynamicConfig.lua    # chargement dynamique (dev/test)
│   ├── presets.yaml                 # préréglages radio
│   ├── waypoints.yaml               # plans de vol nommés
│   ├── spawnables.yaml              # groupes d'aéronefs spawnables (vide = catalogue livré)
│   ├── dynamic-slot-templates.yaml  # modèles de slots dynamiques (vide = catalogue livré)
│   ├── warehouses.yaml              # stock et slots dynamiques par terrain
│   ├── spawn-groups.yaml            # groupes sol/mer pour `_spawn`
│   └── versions.yaml                # variantes météo/horaire
├── published/                       # scripts et outils VEAF (posés par l'updater)
└── .gitignore
```

`--theatre` pose une mission vierge synthétique dans `src/mission` : le dossier se construit sans
passer par DCS. Sans elle, `src/mission` reste vide et il faut y extraire un `.miz`.

`--template` choisit le jeu de modules du `mission.yaml` généré : `minimal`, `standard`, `full`, ou
`custom` (choix interactif). Sans `--template`, le `mission.yaml` livré par défaut est copié tel
quel. Quel que soit le palier, les quatre scripts communautaires *opt-out* (`STTS`, `CTLD`,
`CSAR`, `SKYNET`) sont écrits explicitement à `true` ou `false` : les omettre les activerait
(voir [le piège du `mission.yaml`](mission-yaml.md#gotcha)).

## Le remplir depuis un `.miz` existant {#from-a-miz}

```powershell
.\veaf-tools.exe mission extract ma-mission.miz
```

Le `.miz` est décompressé dans `src/mission/`. L'aller-retour est **rejouable** : ouvrir le `.miz`
construit dans l'éditeur DCS, sauvegarder, ré-extraire, reconstruire ne duplique pas les
déclencheurs VEAF — le build les retire avant de les réinjecter.

## Comparer deux versions d'une mission {#compare-versions}

L'éditeur DCS n'écrit pas toujours les tables de la mission dans le même ordre : après un simple enregistrement, une comparaison directe des deux fichiers peut montrer des milliers de lignes qui n'ont pas vraiment changé.
`mission extract` règle ce problème. Il réécrit la mission, les entrepôts et les textes avec les clés toujours dans le même ordre ; il ne reste donc que vos vraies modifications.

- **Votre dossier est dans Git** : extrayez le `.miz`, puis lancez `git diff`.
- **Vous avez deux fichiers `.miz`** : extrayez-les dans deux dossiers vides, puis comparez les dossiers avec votre outil habituel.

```powershell
.\veaf-tools.exe mission extract avant.miz comparaison\avant
.\veaf-tools.exe mission extract apres.miz comparaison\apres
git diff --no-index comparaison\avant comparaison\apres
```

`extract` retire les scripts VEAF et communautaires, ainsi que les groupes que le build injecte : la comparaison ne les montre pas.

C'est ce qui remplace les « normaliseurs » de la v5 (`veafMissionNormalizer` et le normaliseur de dictionnaires Lua). La v6 n'a pas d'outil pour trier un fichier Lua quelconque, comme le `options.lua` d'un serveur.

## Le piège {#gotcha}

**Le premier argument de `build` est le nom de la mission, pas son dossier.**
Le dossier est le deuxième argument, et vaut par défaut le dossier courant.
Lancé d'ailleurs, `.\veaf-tools.exe mission build ..\ma-mission` prend `..\ma-mission` pour un nom : l'outil travaille alors dans le dossier courant, y cherche `mission.yaml` et `published/`, et n'y trouve pas votre mission.
Lancez toujours `.\veaf-tools.exe` **depuis** le dossier de mission.

Et `.gitignore` n'est **jamais** écrasé, même avec `--force` : c'est votre fichier.

## Pour aller plus loin {#more}

- [Guide complet — créer une nouvelle mission](../GUIDE.md)
- [Référence CLI — `prepare`](../../CLI_REFERENCE.md#prepare) et [`extract`](../../CLI_REFERENCE.md#extract)
