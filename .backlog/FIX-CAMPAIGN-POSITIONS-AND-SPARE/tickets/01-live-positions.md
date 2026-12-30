# 01 — A garrison vehicle is read where it is

Status: ✅ done
Type: fix

A garrison's platoons drive up to `garrison.wander_range` from their record, which stays where they were drawn.
Only the web map read the world; the bomber's aim and the impact log read the record.

- `veafCampaign.garrisonUnitPoint` holds the reading the web map had: the world while the zone is awake, else the record. `VeafCampaignZone:unitPoint` wraps it.
- `garrisonAim`, `describeImpact`, `nearestTarget`, `targetsNear` and the web map use it.
- A bomber's aim is read once, when it spawns: no platoon leaves while a raid is out against its zone (`veafCampaignOps.raidOn`). One already on the move finishes its drive.
- Found on the way: the shop's red smoke had the same defect, and uses it too.
- A unit killed a moment ago is logged at its wreck.
