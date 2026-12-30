# FEAT-CAMPAIGN-SAVE-HISTORY — every campaign keeps a tiered history of its saves off the DCS server, shown and restorable from the website

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped (VMCT #1482, bot #16, site #284, #285, #286); waiting for David's check of a restore

Origin: David, 2026-12-13: « sauvegarder automatiquement l'état des campagnes en mode "incrémental virtuel" […] avec une page d'admin qui montre les détails de l'état de chaque save, une petite map (statique) basée sur la SITAC […] et bien sûr l'option de restaurer, avec un backup avant restore au cas où ».

## What exists (read 2026-12-13)

- The mission writes `persistent.state` every `save_seconds` (60 s of running mission time; nothing while the server is paused, i.e. empty), in two slots with a completion keyword ([FEAT-CAMPAIGN-SAVE-INCREMENTAL](../FEAT-CAMPAIGN-SAVE-INCREMENTAL/PRD.md)). About 850 KB today, 768 KB of it destroyed scenery; [FEAT-CAMPAIGN-SCENERY-SAVE](../FEAT-CAMPAIGN-SCENERY-SAVE/PRD.md) (🧑) would move the scenery to a file of its own and bring the state to ~204 KB.
- The bot's `campaign` plugin (`VEAF/DCSServerBot`, branch `veaf-3.0.5`) already reads the newest complete slot and keeps its last whole copy; the bot can stop and start a server.
- The bot's stock `backup` service zips directories on a schedule and deletes after n days: no tiers, no per-campaign layout, no restore. Not reused.
- The CDN `cdn.veaf.org` (docker2, `/home/debian/docker/cdn`) serves the subpath `cdn/public` of a Hetzner Storage Box (`u370907.your-storagebox.de`, share `u370907-sub1`), mounted over CIFS. Everything under `cdn/public` is public.
- The website already sends radio messages through the SRS gateway (`backend/app/services/srs_gateway.py`) and knows the guard frequencies (`radio_rules.py`).

## Decisions (David, 2026-12-13)

1. **Off the DCS server, on the Storage Box behind the CDN** (« pas sur le serveur DCS. On a un CDN, on devrait pouvoir écrire dedans »). The copies go **outside `cdn/public`** (e.g. `cdn/campaign-saves/<campaign>/`): a save shows every unit of both sides, it must never be served publicly. The bot writes there over SMB from `dcs.veaf.org`; the website backend reads the same share through a read-only docker volume on docker2. The credentials stay out of every repository.
2. **Tiers, per campaign** (« incrémental virtuel »: whole copies, thinned out, not deltas):
   - the current hour: 10 copies, one every 6 minutes;
   - the last 12 hours: 11 copies, one per hour;
   - the last 30 days: 30 copies, one per day.
   A copy is taken after each **complete** save the bot sees; the thinning keeps the newest copy of each slot. A copy identical to the previous one (paused server) is not stored twice. Copies are compressed; each has a small summary file: real date and time, mission time, mission name, zones held by each side, resources and stock per side, losses since the previous copy if cheap to compute.
3. **The map of a copy is the website's campaign map, frozen on that copy's `sitac` block** (game master view: everything shown), with its zoom, hover and layers — no image rendering (« c'était bien mon idée »).
4. **Restore**, by the bot:
   1. copy the current state as a « before restore » copy, outside the tiers; **the last 5 are kept** (older ones deleted);
   2. stop the mission;
   3. write the chosen copy in place of the save (both slots, so the reload cannot pick the other one; the scenery file too once SCENERY-SAVE exists), and drop the bot's cached copy;
   4. start the mission again; the website shows the result.
5. **Two roles** (David: « deux rôles spécifiques »):
   - **game master**: may restore, **only when no player is connected**;
   - **admin**: may restore **even with players**, with an option to warn them first: a DCS text message to all, a Discord message, and **repeated messages on the guard** through the SRS gateway, then the restore after a delay (2 minutes by default).
   My reading: game master is the existing campaign profile, admin a dedicated campaign-admin role granted like the other site roles from a Discord role; to confirm when the website ticket starts if it reads otherwise.
6. **Audit**: every restore is logged (who, when, which copy, players warned or not) and shown on the admin page.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [Copies after each complete save, tiers, dedupe, summary, written to the Storage Box](tickets/01-copies-and-tiers.md) | `VEAF/DCSServerBot` |
| 02 | [Restore: before-restore copy, stop, write, restart; players rule; warnings (DCS, Discord, SRS guard)](tickets/02-restore.md) | `VEAF/DCSServerBot` (SRS through the website's gateway or the bot's `srsgateway` plugin) |
| 03 | [Admin page: list per campaign, details, frozen map, restore, audit; roles](tickets/03-admin-page.md) | `VEAF/website-2026` |
| 04 | [Storage Box access on `dcs.veaf.org` and docker2, outside git](tickets/04-storage-access.md) | `VEAF/VEAF-Servers` |
| 05 | [Documentation](tickets/05-doc.md) | this repository (`doc/mission-maker/persistent-campaign/admin`) and VEAF-Servers |

## Order

04 first (the share must be writable from the server and readable from docker2), then 01, 02, 03, 05. One PR per repository.

## Out of scope

- Episodic campaigns (`mission-NN.state`).
- Restoring onto another server or campaign.
- Deltas between copies (whole compressed copies are small enough: ~51 per campaign).
