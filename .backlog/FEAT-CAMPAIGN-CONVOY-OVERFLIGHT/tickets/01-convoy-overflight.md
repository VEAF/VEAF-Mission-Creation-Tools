# 01 — The overflight detects a convoy

Status: ⬜ ready
Type: feature

## What

1. `veafCampaignEconomy.checkOverflights` also looks at the enemy convoys still on the road (`veafCampaign.convoys`), with two new `intel` settings: `convoy_range` (3000 m) and `convoy_seconds` (600), accepted and checked by `campaign_manager/dynamic_settings.py`.
2. The distance is to the nearest living vehicle, not to the convoy's centre or to its axis. The altitude is above the ground under the aircraft, as for a zone.
3. The unit references of the `sitac` block and of the live feed give `detected = true` to every vehicle of a detected convoy, whatever the radars see. When the time is over, the radar rule alone applies again.
4. A convoy passed over before its intelligence report counts as reported too: its line and its vehicles show together, and the later report does not announce it a second time.
5. The side gets one message when a convoy becomes detected, not at each pass. Same voice as a zone's « units are spotted (overflight) », in French and in English.
6. The detection survives a mission restart if the convoy itself does; check what the save keeps of a convoy, and say so.
7. `intel.hidden: false` and a campaign without persistence keep today's behaviour.

## To check while coding

- How often `checkOverflights` runs: an aircraft at 250 m/s crosses the 3 km circle in 24 s at most. A pass at 2.5 km must not fall between two checks.
- A helicopter or an aircraft on the ground within 3 km: decide whether it counts, as a zone's overflight does today, and write it down.
- The cost with several convoys of ten vehicles and a full server.

## Done when

Lua tests cover: inside and outside the range, above and below the ceiling, the ten minutes running out, a second pass extending them, a convoy not reported yet, the single message, one convoy detected and not the other, a friendly convoy untouched. Python tests cover the two settings.
