# FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY — which enemy ground units the SITAC shows, and what « détecté » means

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped (VMCT #1479 and #1480, bot #15, site #282); waiting for David's in-game check

Origin: David, 2026-12-12: « la visibilité des unités ennemies (que signifie "détecté" ?) ».

## What the code does today (read 2026-12-12)

- The mission marks each unit of the `sitac` block `detected` (`veafCampaign.sitacUnitRefs`, `veafCampaign.lua`):
  - a unit of the players' side: always `true`;
  - an enemy garrison unit: `true` while its zone is **revealed** (`veafCampaign.isRevealed`, `zone.revealedUntil`), that is for `intel.seconds` after a reconnaissance — a low pass, a drone, a spy team, bought intelligence (`pilot-guide`, « Une garnison ennemie est inconnue tant qu'elle n'a pas été reconnue »); then `false` again;
  - an enemy convoy vehicle: `true` once the convoy was **reported** to the players (`reportConvoy`, after its intelligence delay, FEAT-CAMPAIGN-INTEL-DELAY).
- The website (`frontend/src/utils/campaign.ts`, `CAPABILITIES`): the advanced pilot sees the enemy units with `detected = true` (`enemyDetectedUnits`); the game master also sees the others (`enemyHiddenUnits`), and their hover says « Non détecté ».
- No sensor is involved: nothing a radar, an AWACS or a pilot's eyes see changes `detected`. A SAM site the players just flew over without « reconnaissance » stays hidden; a revealed zone shows units a pilot could not see from where he is. (Before ticket 04: since then, a players' side radar detects the enemy ground units it sees.)

## The problem

« Détecté » reads as « a sensor sees it », and the map means « the players' side has intelligence on it » (reconnoitred zone, reported convoy).
[FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) will use `detected` for enemy aircraft in its sensor sense (seen by an AWACS or an EWR radar): the same word would then mean two things on one map.

## Decision (David, 2026-12-12)

Two levels, which the map mixed under the single word « détecté »:

- **Renseigné** (informed): the players' side knows what is there, at the level of the garrison or the convoy — « Garnison 18 / 18 » and its composition in the zone popup, a reported convoy and its axis. No unit on the map.
- **Détecté** (detected): the players' side sees the detail — each unit on the map, with its type and position.

Which source gives which level:

| Source | Level |
|---|---|
| Bought intelligence, spy team | Renseigné |
| Convoy reported after its intelligence delay | Renseigné |
| Low pass, drone, JTAC | Détecté |
| Radar of a players' side AI unit (and its datalink); a pilot's sight does not count | Détecté, each unit seen (ticket 04, the radar pass of [FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md)) |

Both levels end when their duration runs out, as the reveal does today.
This changes a campaign rule, not only a label: today every reconnaissance shows the units; bought intelligence and the spy will only inform.
« Détecté » keeps the same sense for the enemy aircraft (seen by a sensor), so the map has one meaning per word.

## Tickets (to split when the lot starts)

1. **VMCT**: each enemy zone carries its intelligence level and until when (`informed` / `detected`, from the sources above); the reveal paths (intelligence purchase, spy, low pass, drone, JTAC) set the right level; a unit is `detected` only under the detected level; a reported convoy is informed (its axis, not its vehicles). The `sitac` block gives an informed zone's garrison composition, still hidden from the public view. Lua tests; the pilot guide says what each source gives.
2. **Bot**: let the new keys through in the views that show them, with a test.
3. **Website**: the labels « Renseigné » / « Détecté » (popup, hover, legend), the informed zone's garrison and composition in its popup, units on the map only when detected; the doc pages (`site-map`, `pilot-guide`).
4. ✅ **VMCT**: ground units seen by a players' side radar (the radar pass of ENEMY-AIRCRAFT) become detected.
