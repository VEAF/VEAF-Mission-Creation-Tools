# FEAT-CAMPAIGN-SITAC-LOSSES — the SITAC keeps the destroyed units, greyed

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped 2026-12-13 (VMCT #1488, bot #17 and #18, site #287); waiting for David's in-game check

Origin: David, 2026-12-10: « une option sympa : garder les unités détruites en grisé sur la SITAC ».

## What exists

- A garrison unit that dies is not removed: `VeafCampaignZone:onUnitLost` sets `alive = false` and keeps the wreck's place (`diedX`, `diedZ`). `sitacUnitRefs` only skips it.
- A destroyed convoy vehicle and a shot-down aircraft leave nothing behind.

## Decisions (David, 2026-12-10, with the recommendations)

1. **Who sees which wreck.**
   - The players' side losses: every level that sees the players' side units (advanced pilot, game master).
   - Enemy losses: the advanced pilot sees those of a zone **detected now**, and those **the players destroyed** (they know what they hit). The game master sees all.
   - Changed by David, 2026-12-13: « detected », not « revealed ». Revealed is the informed level (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY): the garrison is known, but its living units are not drawn. A wreck shows where the living unit would have shown, so the map stays consistent. An enemy loss with no zone (a convoy vehicle, an aircraft) keeps the players' kill as its only rule: its living unit shows by radar, and a radar does not see a wreck.
   - The visitor sees no unit, so no wreck.
2. **How long.**
   - A garrison unit brought back (repair, delivery) is the same record turned `alive = true` again: it takes its colour back, no wreck left.
   - Convoy and aircraft wrecks stay until the end of the running mission, not across missions: the map must not fill with grey over the evenings.
3. **The drawing.** The unit's own icon in grey, half transparent, on a « Pertes » layer that can be hidden. The popup gives the type and, when known, the time of the loss and who destroyed it (a player name, or « IA »).

## Decision added (David, 2026-12-13): a timeline

4. **A slider on the map shows the losses since a chosen time**, from « aucune » (none shown) to « toujours » (all kept).
   - Its steps: aucune, 15 min, 30 min, 1 h, 2 h, 6 h, 24 h, toujours. « toujours » is the default, so the map draws what it drew before the slider.
   - Its range is bounded by what the block still carries (decision 2): a garrison wreck until its unit is brought back, or until the end of the mission once its zone turned neutral; a convoy or aircraft wreck until the end of the mission. So « toujours » means « every loss the save still carries », and the UI and the doc say so.
   - It needs each loss's time. Each loss carries `time`, the real time of the loss in seconds since 1970 (UTC), read by `os.time()` when the DCS scripting environment gives `os`; a garrison unit keeps it in its record (`diedAt`), so it survives a restart. `at` (mission time) stays for the current mission. A loss with no known time (`os` missing, or an older save) appears only at « toujours ».
   - The slider's position is a map preference kept in the browser (`campaign-map-prefs`), like the base map and the hidden layers.

Three repositories in order: this repository (the block), the bot plugin (the views), the website (the drawing).
Works with [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md): a shot-down aircraft is one of these losses.

## Scope

| # | Ticket |
|---|---|
| 01 | [The `sitac` block carries the losses](tickets/01-losses-in-block.md) |
| 02 | [The bot views filter the losses](tickets/02-bot-views.md) |
| 03 | [The website draws the losses in grey](tickets/03-site-drawing.md) |

## Out of scope

- Losses kept across missions, or a history by evening (the impact log already records the hits).
- Destroyed buildings and structures: they already have their own state.
