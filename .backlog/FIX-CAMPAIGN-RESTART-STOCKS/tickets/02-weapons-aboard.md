# 02 — The weapons aboard go back to their warehouse

Status: ✅ done
Type: fix

`loadWeapons` takes the weapons out of the DCS warehouse, and the save read that warehouse without them.
The save now adds each cargo to the airfield it was loaded at (`warehouseWithCargo`); the warehouse and the cargo themselves do not change.
When the enemy took that airfield meanwhile, the weapons go to another one of the players' side.

`delivered` is not saved, though #1566 proposed it: the pilot's birth after the restart clears it anyway (`onAircraftGone` listens to `S_EVENT_BIRTH`), and the rule is one payment per airfield and per life.
