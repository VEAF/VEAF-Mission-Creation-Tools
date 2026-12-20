# 03 — The « Par mission » tab

Status: ✅ done — website-2026#345 and VMCT#1538, deployed 2026-12-20
Type: feature
Repository: `VEAF/website-2026`

- A third tab groups by mission run: one row per Tacview file (server, mission, start → end), with under it the SITAC recordings whose time overlaps it, and whether the radio is available.
- A SITAC recording that spans two mission runs shows under both.
- A SITAC recording with no Tacview file left (Tacview kept 14 days, SITAC 30) shows under a row « server + date ».
- Each item follows its own right; a row shows only what the user may see, and disappears when he may see nothing in it.
- The match is by server and time only: the two lists already carry the server, the start and the end.
