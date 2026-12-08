# 05 — Sleeping zones seen at a glance, and why a zone is awake

Status: 🧑 waiting-human — VMCT merged in #1447; website in VEAF/website-2026#254, open, waiting for David's go
Type: feature
Repositories: `VEAF/VEAF-Mission-Creation-Tools`, `VEAF/website-2026` (the bot needs no change, see below)

## Why

David's decision, 2026-12-07. A sleeping zone shows today only by a paler fill (opacity 0.12 instead of 0.3, `CampaignMap.vue`) and an "asleep" line in the popup a click opens. Without a click nothing tells it; David had not noticed it.

## To do (tests first)

- **Website, every role**: a sleeping zone gets a dashed border and a small sleep icon by its name; the map says what they mean (an entry of the layer control or a legend).
- **VMCT**: the zone entry of the `sitac` block carries `wake_reason`, read from `zone.wakeReason` (`always`, `player`, `ai`, and the friendly reason of FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS once it is merged; absent when nothing keeps the zone awake). Read only: `veafCampaign.updateDormancy`, which sets it, is not touched (another lot is changing it).
- **Bot**: `wake_reason` must reach the `full` view only. Checked on `VEAF/DCSServerBot` branch `veaf-3.0.5`, `plugins/campaign/reader.py`: the public and advanced views keep the zone keys of the `PUBLIC_ZONE_KEYS` whitelist (`name, kind, lat, lon, mgrs, owner, waypoint, awake`), the full view the whole block. No change needed.
- **Website, game master only**: the reason shows on hovering the zone, in words; the backend drops `wake_reason` below the `full` view (the site does not rely on the bot alone), and a game master previewing a lower profile does not see it.
- Docs (VMCT `PERSISTENT_CAMPAIGN` FR/EN, the website README) and both CHANGELOGs.

## Done when

The tests pass, the VMCT PR is merged, and David has seen a sleeping zone and a game master's hover on the full-screen page.
