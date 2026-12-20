# veafAirbases — Données de bases aériennes et ATC

**Module ID:** `AIRBASES` | **Fichier:** `veafAirbases.lua`

---

## Objectif

Fournit les données des bases aériennes (nom, catégorie, pistes et leurs caps) et leurs fréquences ATC.
`getAtcFrequencies` rend les fréquences de tour et le TACAN que DCS donne à un aérodrome ; `getMissionChannel` rend le canal que le plan radio de la mission (`presets.yaml`) lui attribue.
Ce module ne configure pas l'ATC de DCS : il lit ce que DCS et le plan radio de la mission en disent.
Alimente `veafNamedPoints` et le menu radio F10 « MÉTÉO ET ATC » de [veafWeather](veafWeather.md).

---

## Activation

```lua
veafAirbases.initialize()
```

---

## Utilisation

Les données de base aérienne (pistes et orientations) sont lues automatiquement depuis l'environnement DCS lors de `veafAirbases.initialize()`.
Les fonctions de lecture appellent elles-mêmes `initialize()` au premier usage, et `veafWeather`, `veafNamedPoints` et `veafTransportMission` le font aussi : l'appel explicite n'est utile que pour un script qui n'utilise aucun de ces modules.
On peut ensuite interroger une base pour connaître la piste en service selon le vent :

```lua
veafAirbases.initialize()

local airbase = veafAirbases.getAirbaseByName("Senaki-Kolkhi")
if airbase then
  -- piste en service pour une direction de vent vrai donnée (degrés)
  local runway = airbase:getRunwayInServiceString(270)
  veaf.outTextForUnit(unitName, airbase:toString(), 20)
end
```

On peut aussi récupérer la base la plus proche d'une unité avec `veafAirbases.getNearestAirbase(dcsUnit)`.

---

## Notes

- Toutes les bases que DCS renvoie sont enregistrées à l'initialisation : aérodromes, FARP et navires porteurs ; seuls les aérodromes ont des pistes et des fréquences ATC
- Une piste que DCS liste mais qui est fermée n'est jamais annoncée (aujourd'hui : Minakh, en Syrie)
- La piste en service est calculée à partir de la direction du vent (`getRunwayInService` / `getRunwayInServiceString`)
- Récupérez une base par son nom (`getAirbaseByName`) ou la plus proche d'une unité (`getNearestAirbase`)

---

## Voir aussi

- [veafNamedPoints](veafNamedPoints.md) — utilise les données de base pour les points nommés
- [veafCarrierOperations](veafCarrierOperations.md) — ATC spécifique aux porte-avions
- [Référence API Lua](../../LUA_API_REFERENCE.md) — API complète de `veafAirbases`
