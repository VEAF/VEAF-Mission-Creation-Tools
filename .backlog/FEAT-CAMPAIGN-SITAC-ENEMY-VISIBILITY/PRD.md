# FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY — which enemy ground units the SITAC shows, and what « détecté » means

Status: ⬜ ready

Origin: David, 2026-12-12: « la visibilité des unités ennemies (que signifie "détecté" ?) ».

## What the code does today (read 2026-12-12)

- The mission marks each unit of the `sitac` block `detected` (`veafCampaign.sitacUnitRefs`, `veafCampaign.lua`):
  - a unit of the players' side: always `true`;
  - an enemy garrison unit: `true` while its zone is **revealed** (`veafCampaign.isRevealed`, `zone.revealedUntil`), that is for `intel.seconds` after a reconnaissance — a low pass, a drone, a spy team, bought intelligence (`pilot-guide`, « Une garnison ennemie est inconnue tant qu'elle n'a pas été reconnue »); then `false` again;
  - an enemy convoy vehicle: `true` once the convoy was **reported** to the players (`reportConvoy`, after its intelligence delay, FEAT-CAMPAIGN-INTEL-DELAY).
- The website (`frontend/src/utils/campaign.ts`, `CAPABILITIES`): the advanced pilot sees the enemy units with `detected = true` (`enemyDetectedUnits`); the game master also sees the others (`enemyHiddenUnits`), and their hover says « Non détecté ».
- No sensor is involved: nothing a radar, an AWACS or a pilot's eyes see changes `detected`. A SAM site the players just flew over without « reconnaissance » stays hidden; a revealed zone shows units a pilot could not see from where he is.

## The problem

« Détecté » reads as « a sensor sees it », and the map means « the players' side has intelligence on it » (reconnoitred zone, reported convoy).
[FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT](../FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT/PRD.md) will use `detected` for enemy aircraft in its sensor sense (seen by an AWACS or an EWR radar): the same word would then mean two things on one map.

## Options (to decide with David; reco marked)

- **a. Say what it is: « reconnu » for a garrison, « signalé » for a convoy** (reco, first). The website labels and the doc use the intelligence words; `detected` keeps its sensor sense for the aircraft lot. The data does not change. Small: website labels, the layer legend, the pilot and site-map pages. The hover could add until when the zone stays revealed (`revealedUntil`, already in the save).
- **b. Make it real detection for ground units too**: an enemy unit is shown while a players' side unit sees it (`Controller:getDetectedTargets`, visual and radar) or while its zone is revealed. Closer to what a pilot knows, but a new rule for the campaign's intelligence (it would also let a low pass by any aircraft reveal units, which today needs the recon rules), and a cost per tick on many units to measure first.
- **c. Change nothing**, and only explain « détecté » in the doc. Cheapest; the ambiguity with the aircraft lot stays.

Reco: a now, b only if David wants the map to follow what the players' sensors see, as its own lot after ENEMY-AIRCRAFT (which builds the sensor reading b would reuse).

## Tickets

To write once the option is chosen.
