# 04 — The airspaces in LotATC on the VEAF servers

Status: 🔄 in-progress

Repositories: VMCT (the export), `VEAF-Servers` (the deployment).

## What

1. The tool of ticket 01 also writes, per theatre, a LotATC drawing file: LotATC's JSON (or GeoJSON, which LotATC loads), with a `mission` field matching the missions of that theatre, so a controller on Caucasus does not get Syria's zones. Check the format against LotATC's manual (« Draw API / JSON Format ») and load one file in a LotATC client before the PR.
2. `VEAF-Servers` ships them to `Saved Games\<instance>\Mods\services\LotAtc\userdb\drawings\blue\` of each instance running LotATC, through its usual sync (`Sync-Server`), with the attribution in the file.
3. Red gets nothing: the real airspaces help a controller; they are not secret, but red's controllers are AI or game masters.

## Done when

- A test checks the exported file against the format, for one theatre.
- On one VEAF instance nobody is flying, a LotATC client shows the zones of that theatre only, at the mission's start. Game-time deadline: t+2 min after the mission starts.
