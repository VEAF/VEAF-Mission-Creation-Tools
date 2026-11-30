# 01 — A unit brought back does not appear on its wreck

Status: ⬜ ready
Type: fix

## Read

Rex, 2026-11-29: "Les groupes réparés réapparaissent sur les carcasses des anciens."
`VeafCampaignZone:reinforce` (`veafCampaign.lua`, line 1343) revives the dead units "in their places" through `spawnGroup(groupIndex, revived)`; the wreck of the dead unit stays where the new one is placed.

## To do

- First, a failing test: a unit brought back is not placed on the position of its wreck (a spawn point moved aside, or the wreck cleared).
- Pick the mechanism and say why: clear the wrecks of the revived units' positions before the respawn (`world.removeJunk` on a small volume: to check in DCS that it removes a ground unit's wreck), or respawn a few metres aside with `veaf.findSpawnPoint` as the other placements do. If it cannot be measured here, ship the offset and record the `removeJunk` question in the ticket.
- Air-defence groups respawn whole: the same rule applies to them.
- Docs: CHANGELOG entry.

## Done when

A repaired group does not stand on its wreck; with tests.

## Flight check

On the Campagne server: after a repair, no vehicle stands inside a wreck.
