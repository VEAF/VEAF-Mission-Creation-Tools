# 02 — Enemy fighters spawn under the players' noses

Status: ✅ done (local in-game check below)

Rex, 2026-12-12: « les MiG-29 spawnent même quand on est juste au-dessus de l'aéroport où ils apparaissent, c'est pas sympa, surtout si l'aéroport est attaqué, mais en soi, pourquoi pas ».

Read first how the enemy CAP and QRA choose their airfield (`veafCampaignOps.lua`, `followFighters`, the air threat of FEAT-CAMPAIGN-AIR-THREAT). Then propose to David, in the PRD, one of:
- pick another enemy airfield when a players' aircraft is within N km (10?) of the chosen one;
- spawn anyway (a real air base launches its alert fighters when it is attacked): leave as is and say so.

Done when: David has chosen, and the chosen behaviour has its test.

## Findings (2026-12-13)

Every aeroplane of the AI picks its field through `veafCampaignOps.canTakeOffFrom`, and none of its tests looked at the players:
- the CAP over a front zone that is an airfield leaves from that very field (`maintainCaps`), the zone the players attack;
- the Hunter and the light sweep leave from the enemy field nearest the player they go after (`launchHunter`, `sweepTarget`);
- the strikes and the raids, from the field nearest their target (`nearestOwnZone`, `raidOrigin`).

The log of 2026-12-12 does not say which of them sent Rex's MiG-29: the CAP and the Hunter both fly the side's `cap` aircraft.

## Decision

The first option, chosen by default as the ticket's recommendation (David asked to go through the lots without confirming again): pick another field.
A real base would launch its alert fighters when attacked, but a flight spawned under a player's guns is a kill handed over or a loss at once, unfair either way.

`canTakeOffFrom` refuses a field a flying player of the other side is within `veafCampaignOps.TAKEOFF_CLEAR_RANGE` (10 km) of; the nearest other field sends the flight, and nothing leaves when the side has no other (logged: `nothing of red takes off from [X]: a player of the other side flies N km from it`).
A player on the ground does not count; neither do AI aircraft.
Tests: `test_no_aeroplane_leaves_a_field_a_player_of_the_other_side_flies_over`, `test_the_hunter_leaves_from_another_field_than_the_one_the_player_flies_over` (`test_veafCampaignV15.lua`).

Left, in game (local check on David's DCS, through the bridge): fly over an enemy airfield that is a front zone, under 10 km, and wait for the enemy CAP, deadline 10 min of game time.
It must take off from another field, and `dcs.log` must hold the `a player of the other side flies` line for the overflown one; if nothing takes off by then, read the `CAMPAIGN DECISION` lines about the CAP.
