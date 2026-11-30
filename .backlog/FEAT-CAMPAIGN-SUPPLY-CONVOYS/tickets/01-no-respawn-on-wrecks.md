# 01 — A unit brought back does not appear on its wreck

Status: ✅ done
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

## Done (2026-11-30)

Mechanism: the offset, `veafCampaign.moveAsideOfWreck` (`veafCampaign.lua`), called by `VeafCampaignZone:reinforce` for each unit it brings back.
Why the offset and not `world.removeJunk`: the offset needs no measurement and works whatever DCS does with a ground wreck; `removeJunk` is used elsewhere (`veafCombatZone`) but nothing here says it clears a vehicle wreck, and that cannot be measured without DCS.
A unit takes the next place of a golden-angle spiral around its first one (`homeX`, `homeZ`, kept in the record), radius `12 m × √n`: no two places line up, so a unit destroyed and brought back again does not land on an earlier wreck, and it stays within about 40 m of its first place after ten repairs.
The place is recorded (`unit.x`, `unit.z`), so the save and the next wake keep it; the living units of the group do not move.
Air-defence groups respawn whole as before, the revived unit offset like any other.
Tests: `TestCampaignReinforce` in `test_veafCampaignPersistent.lua`.

Open question, for the flight check: does `world.removeJunk` on a small volume remove a ground unit's wreck? If it does, a later lot can clear the wreck as well and drop the drift.
