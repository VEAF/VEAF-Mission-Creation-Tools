# 06 — Hold a zone for N minutes

Status: ⬜ ready

`capture` is met when the zone is held now. Add a duration: met when the zone has been held N minutes in a row, counted in mission time and kept in the save (a restart does not reset it). Used by ticket 03 and usable on any capture objective.

Done when: the time held survives a restart of the mission; tests cover the count, a loss that resets it, and the save.
