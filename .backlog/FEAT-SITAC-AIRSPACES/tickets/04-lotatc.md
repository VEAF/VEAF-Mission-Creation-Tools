# 04 — The airspaces in LotATC on the VEAF servers

Status: 🚫 wontfix

Why: David, 2026-12-14: the controllers work on the website's SITAC map, not in LotATC; the LotATC part was never asked for and goes against that vision (it was added to the lot by the session that wrote it). The export was removed from VMCT #1503 before it merged; VEAF/VEAF-Servers#64 was reverted and its 54 files removed from the servers.

Repositories: VMCT (the export), `VEAF-Servers` (the deployment).

## What

1. The tool of ticket 01 also writes, per theatre, a LotATC drawing file: LotATC's JSON (or GeoJSON, which LotATC loads), with a `mission` field matching the missions of that theatre, so a controller on Caucasus does not get Syria's zones. Check the format against LotATC's manual (« Draw API / JSON Format ») and load one file in a LotATC client before the PR.
2. `VEAF-Servers` ships them to `Saved Games\<instance>\Mods\services\LotAtc\userdb\drawings\blue\` of each instance running LotATC, through its usual sync (`Sync-Server`), with the attribution in the file.
3. Red gets nothing: the real airspaces help a controller; they are not secret, but red's controllers are AI or game masters.

## Done when

- A test checks the exported file against the format, for one theatre.
- On one VEAF instance nobody is flying, a LotATC client shows the zones of that theatre only, at the mission's start. Game-time deadline: t+2 min after the mission starts.
