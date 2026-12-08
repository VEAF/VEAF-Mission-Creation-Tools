# FEAT-CAMPAIGN-SITAC-PARITY — a real full-screen campaign map, with what the old SITAC had

Status: ✅ done

Origin: David, 2026-12-07: « on a perdu les fonctionnalités qu'on avait sur l'ancienne SITAC (scores, mesures de distance, etc.) ».
A read of both codes the same day (old `VEAF/foothold-sitac`, new `VEAF/website-2026`, campaign page files only) found 8 features absent and 4 partial in the new one.
David then asked for a **real full-screen page** that carries the tools and the information, with a clean UI, instead of the plain text boxes of the embedded view.

## Decisions (David, 2026-12-07)

- **All 12 points** below are in.
- **A full-screen page is the home of the tools and the information**: a clean layout (map plus panels and a toolbar), designed as a whole, not text boxes stacked under the map.
- **The embedded view** (on the server page) stays a compact map: the map, the header line of resources, and a clear way to open the full-screen page. Its text lists (players, missions) move to the full-screen page. My recommendation, to keep the server page light; David can say otherwise when he sees the mockup.
- **Nothing in VMCT or the bot.** Every point uses data the `sitac` block already carries: `playerStats`, `ejectedPilots` (with `lostCredits`), `missions` (each with its `zone`, so a mission is drawn on its zone), zones, players. The page shows only what the user's view (`public`, `advanced`, `full`) carries, as today.
- **Out**: Foothold-only features of the old SITAC (FARPs, weather, zone levels and upgrades).

## The 12 points (what the old SITAC had)

Absent:
1. Ruler: distance in km and nm, bearing, flight time, with a cruise-speed setting.
2. Ranking, player stats and the success board (`playerStats` reaches the site and is never shown).
3. Coordinates under the cursor, with the format chosen: DMS, DDM, decimal (the new site shows DMS and MGRS on click only).
4. Markpoints: the user's own pins, kept in the browser, add, remove, clear.
5. A settings panel (coordinate format, speed, units).
6. Objectives: the zone table with capture progress, by side.
7. Labels that follow the zoom: an icon from afar, the name up close (players with their aircraft type).
8. Sortable tables, and the table view of the campaign.

Partial:
9. Missions: drawn on the map at their zone, with kind and reward, and a panel (today a plain list).
10. Ejected pilots: a list and a sheet with coordinates, coloured by credits saved or lost (today a map layer only).
11. Freshness: a countdown, the age of the data with a colour, a click to refresh now (today a 30 s refresh and banners).
12. Language: a FR/EN selector; the English table exists, the campaign page is fixed in French.

Added by David the same day:

13. The convoy's truck where the convoy really is. The vehicles are already drawn at their places; the truck is not: `CampaignMap.vue` puts it at **two thirds of the line, always** (its comment says the convoy's true position is not saved, which stopped being true when the `units` block came). David saw it on 2026-12-07: the truck two thirds of the way along, the vehicles barely out of Bassel. When the vehicles are known (the game master, or a pilot once the convoy is `detected`), the truck goes on the line at the convoy's progress; otherwise it stays as today.

## Scope (tickets 01 to 04: `VEAF/website-2026`, one PR; ticket 05: VMCT and the website, one PR each)

| # | Ticket |
|---|---|
| 01 | [The full-screen page: layout, panels, toolbar, and the embedded view made compact](tickets/01-fullscreen-page.md) |
| 02 | [Map tools: ruler, cursor coordinates, markpoints, settings](tickets/02-map-tools.md) |
| 03 | [Information panels: ranking, objectives, missions, ejected pilots, sortable tables](tickets/03-info-panels.md) |
| 04 | [Map polish: zoom labels, freshness, language, convoy truck](tickets/04-map-polish.md) |
| 05 | [Sleeping zones seen at a glance, and why a zone is awake](tickets/05-sleeping-zones.md) |

Ticket 01 comes first: the others put their tools and panels in its layout. FEAT-CAMPAIGN-SITAC-REALTIME ticket 03 puts its switch in the same toolbar.

## Progress

- 2026-12-07: the four tickets are done in one PR, [VEAF/website-2026#252](https://github.com/VEAF/website-2026/pull/252) (mockup approved by David first), merged (ff3c7a28).
- Point 13 (convoy truck): the site places a convoy's truck at its lead vehicle. It reads the vehicles by the convoy's `group` when the entry has one, else by side and destination when only one convoy of that side heads there; otherwise the truck stays at two thirds of the line with an "estimated position" tooltip.
- 2026-12-07, David's choice: VMCT adds `group = record.name` to the `convoys` entries of `sitacTable` ([#1449](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1449)), so the game master's view tells two convoys to the same zone apart.
- Left out, a follow-up for the bot: the campaign plugin of DCSServerBot keeps a whitelist of convoy keys for the public and advanced views (`PUBLIC_CONVOY_KEYS = side, from, to, units` in `plugins/campaign/reader.py`), so `group` reaches the game master only. An advanced pilot, who sees his side's convoys and the detected ones, keeps the two-thirds stand-in in the rare case of two convoys of one side to the same zone until `group` is let through in the advanced view.
- 2026-12-07, David's decision: ticket 05, a sleeping zone seen without a click, and the reason a zone is awake shown to the game master (VMCT writes it in the `sitac` block).
- Ticket 05: VMCT writes `wake_reason` in this PR ([#1447](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1447)); the website in [VEAF/website-2026#254](https://github.com/VEAF/website-2026/pull/254), waiting for David's go. The bot needs no change: its whitelist already keeps `wake_reason` to the full view.
- 2026-12-08: VEAF/website-2026#254 merged (a3df54d2f), then #263 (3f84ac15b: SAM icon, tile cache); David checked a sleeping zone and the game master's hover on the full-screen page: the lot is done.
