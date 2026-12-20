# 06 — The buffer shows the mission it recorded

Status: ✅ done — website-2026#346 and VMCT#1542, deployed 2026-12-20
Type: fix
Repository: `VEAF/website-2026`

- Found by David on 2026-12-20: the « Mémoire des deux dernières heures » row of Privé 2 read « VEAF_OpenTraining_GermanyCW_ICAO_ETAR » while the buffer held a Persian Gulf flight of 2026-12-19; the server had been restarted on GermanyCW at 20:24 that evening.
- Cause: `_buffer_items` and `buffer_info` (`backend/app/api/sitac_replay.py`) take `mission`/`theatre` from the recorder's live state (`state.mission`), the mission flying now; the player itself reads the buffer's `mission` lines, so the map opened on the right theatre.
- Fix: take the mission and theatre from the buffer's own `mission` lines over `[since, until]` (the last one, or both when the buffer spans two missions), the live state only for a buffer written before the mission lines existed. Test: a buffer recorded on one mission, a server now on another, the list names the recorded one.
