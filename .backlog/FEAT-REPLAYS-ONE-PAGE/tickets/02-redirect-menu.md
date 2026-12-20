# 02 — Redirect the old address, one menu entry

Status: ✅ done — website-2026#345 and VMCT#1538, deployed 2026-12-20
Type: feature
Repository: `VEAF/website-2026`

- `/sitac/recordings` redirects to `/replays?tab=sitac`; the recording player's own address (`/sitac/recordings/<id>`) does not change.
- The links the site itself gives (the map's « Enregistrement » panel, the player's back arrow) go to the new tab.
- The menu is in the database: the PR tells David which entry to remove by hand.
