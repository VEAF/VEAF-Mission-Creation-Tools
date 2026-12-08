# 04 — The B-1B drops GBU-38, one per vehicle

Status: ✅ done
Type: code (Python default loadout, Lua runtime) + measurement

The blue bomber's default loadout becomes GBU-38 (`dynamic_settings.DEFAULT_AIR`), and a bomber carrying guided bombs attacks the target's vehicles one bomb each, in one pass if DCS allows it, instead of a carpet. The red Tu-22M3 keeps its FAB carpet.

Done when: the measurement names the task that makes the AI release on several targets in one pass, the role uses it (tests), and the impacts are measured. If the AI cannot do it with JDAMs, the measurement is written here and the point stops.

Result: the bomber is given its targets in flight by `setTask` (`armGuidedBomber`), one GBU-38 per vehicle and four per building, ROE open fire, route back the way it came (PRD, *Measured*).
