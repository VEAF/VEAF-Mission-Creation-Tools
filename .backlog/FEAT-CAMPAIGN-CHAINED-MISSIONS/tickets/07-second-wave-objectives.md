# 07 — Second-wave objectives: escort a convoy, defend a civilian site

Status: 🚫 wontfix — taken over by [FEAT-CAMPAIGN-DIRECTED-OBJECTIVES](../../FEAT-CAMPAIGN-DIRECTED-OBJECTIVES/PRD.md) (David, 2026-12-20)

Objective types for after the first wave of ticket 01 (David, 2026-12-06).
**Required by the Israel campaign since 2026-12-20** (ticket 06, now a single persistent mission): David keeps « défense de convoi humanitaire, de camp de réfugiés, interdiction militaire d'une zone, etc. ». A third type is added below.

**Common need, to build once: a scheduled AI assault aimed at a precise target at a precise time.** Today the red AI picks the undefended weak point itself (`PERSISTENT_CAMPAIGN`, section "A front that moves on its own").

## 1. Escort a convoy under a UN mandate

- A blue convoy leaves one zone for another (reuse the network's convoys: 6 vehicles, 40 km/h); red attacks it.
- Success on arrival with at least N vehicles out of M; failure if it is destroyed or exceeds its duration.
- The convoy must be **blue** for red to attack it. The country "United Nations Peacekeepers" (id 82) exists in the country list: check that it works for campaign convoys.
- Mind `convoy_timeout`: the campaign withdraws a convoy that does not arrive, unless a player is near.

## 2. Defend a civilian site

- A blue zone (camp, hospital) is attacked by a scheduled assault (ground convoy and/or air strike); success if it holds N minutes, failure on capture or on the loss of more than X civilian elements.
- Represent the site with civilian-looking statics (the real hospitals of the map are scenery and cannot be spawned).

## 3. Military interdiction of a zone

- An area (zone or polygon) the enemy must not enter or use: red ground units, red aircraft below a ceiling, or both, as set per objective.
- Success while it holds for N minutes or until the end; each enemy entry costs points or counts toward failure; the players are told when an enemy enters, with its position.
- Reuse the campaign's detection (informed / detected) so the players hunt what crosses.

## Tone

Fictional or generic place names (no real site presented as attacked); factual, neutral briefing.

Planned in the supporting campaign (`campagne-israel-missions-enchainees.md`, shared notes folder of the control session): M1 Litani (Saïda toward Tyr and Naqoura; a camp near Tyr) and M6 Negev (a civilian site near Gaza).

Done when: both types are evaluated in Lua like the first wave, announced and saved, the scheduled assault has its own tests (target, time, abort), and `convoy_timeout` behaviour is documented; a flight check of each is booked.
