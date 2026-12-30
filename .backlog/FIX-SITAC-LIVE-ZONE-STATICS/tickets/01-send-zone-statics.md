# 01 — Send the statics of the active zones

Status: ✅ done
Type: fix

1. Reproduce: activate « Kobuleti - hélicoptères - facile » on the Caucasus Open Training, open the live map as game master, and check that its targets are missing.
2. Give `veafCombatZone` a way to list the standing statics its active zones spawned, with their side, included zones too (`includes`).
3. Add them to `veafLive.groundRefs`, so they go through the same batches (`campaignLiveUnits`) and the same entry shape. A mission without `veafCombatZone` is unchanged.
4. Check what `unitEntry` reads that a static object does not answer (`getGroup`, velocity, sensors, `threat`), and that the bot and the site accept the entry. An inert static must not carry a threat ring.

**Done when** the targets of an active zone show on the game master's map, a destroyed one leaves it, deactivating the zone removes them all, and a base's decorative statics never appear.

## Done (2026-12-30)

- Step 1 was not run in DCS. The cause is read in the code: `groundRefs` listed `coalition.getGroups` only.
- `veafCombatZone.activeZoneStatics` gives the standing statics of the active zones. An included zone's elements are spawned by the zone that includes them, so they are in it.
- A static has no group, no `isActive` and no `getAmmo`: its own name stands for its group, `getStandingStatic` says whether it is there, and it never has a `threat`. Its `kind` is `ground`, or `ship` for a hull. A neutral static is left out, as a neutral group is.
- The bot and the site take the entry as it is (read in the bot's `plugins/campaign/live.py` and `reader.py`): same shape, `role` `other` for a building.
- A campaign gives its own ground units (`setProvider`) and does not change.
