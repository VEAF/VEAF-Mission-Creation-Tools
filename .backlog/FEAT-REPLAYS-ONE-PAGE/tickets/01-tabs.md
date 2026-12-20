# 01 — One Replays page with the Tacview and SITAC tabs

Status: ✅ done — website-2026#345 and VMCT#1538, deployed 2026-12-20
Type: feature
Repository: `VEAF/website-2026`

- The `/replays` page gets two tabs: « Tacview » (today's Replays list: start → end, duration, radio, download) and « SITAC » (today's recordings list: player, export, import, open a local file).
- Each tab keeps its own data, rights and actions, unchanged; a tab the user may not see is hidden.
- The tab is in the address (`?tab=`); without it, the last tab chosen (stored in the browser), else Tacview.
