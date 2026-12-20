# 07 — Click on an empty point: its coordinates

Status: ✅ done — website-2026#344 (01-10) and VMCT#1537 (11), deployed 2026-12-20
Type: feature
Repository: `VEAF/website-2026`

- A click on an empty point of the replay map gives its coordinates (MGRS, lat/lon in the chosen format, bullseye bearing and range) computed in the browser.
- No DCS altitude: there is no DCS behind a replay. Use the terrain elevation if the site already has it for that theatre, otherwise leave the altitude out and say nothing about it.
