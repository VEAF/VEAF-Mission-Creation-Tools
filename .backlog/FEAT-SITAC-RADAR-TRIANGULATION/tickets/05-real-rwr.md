# 05 — The real RWR, as an option

Status: ⏸ paused — with the lot (David, 2026-12-30)
Type: feature
Needs: 01 (the modules fill `LoGetTWSInfo`), 04

A pilot who wants to installs a script in his `Export.lua`, beside SRS's. It sends what his RWR shows, and those readings replace his simulated ones; the other pilots keep theirs.

To design before any code, with David:

- **The way in**: straight to the bot, or through the SRS gateway. Never a public route without an identity.
- **The identity**: the readings are tied to the pilot's own account and slot; a reading about a radar he could not hear is refused, so that nobody invents a site.
- **The installation**: one file, that never breaks SRS nor the other scripts of `Export.lua`.
- **The azimuth**: relative to the aircraft; the mission turns it into a bearing with the aircraft's position at that moment.

Dropped if ticket 01 finds that too few modules fill the data, or that `Azimuth` and `Power` say no more than the simulation.

Done when: the design is written here and agreed.
