# FEAT-CAMPAIGN-SITAC-ZONE-WAYPOINT — the zone's waypoint number in its map label: « WP2 - Minakh »

Status: ✅ done — merged in VEAF/website-2026#272 (2026-12-12)

Origin: David, 2026-12-11: « on peut ajouter les noms des waypoints sur la SITAC ? », then « plutôt WP2 - Minakh ».

## What exists

- Each campaign zone has the waypoint number of the pilots' flight plan (`entry.waypoint`); the `sitac` block already sends it (`zones[].waypoint`).
- The website shows it only in the zone's popup (« WP 2 ») and in the « WP » column of the tables panel. The map label is the name alone (`CampaignMap.vue`, `icon(…, zone.name, …)`).

## Decision (David, 2026-12-11)

- The zone's map label reads `WP<n> - <name>`, for example « WP2 - Minakh », at the same zoom as the name today, for every view that sees the zones.
- A zone with no waypoint keeps its name alone.
- The popup and the table stay as they are.
- Website only: no change in VMCT or the bot.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | [The zone label carries its waypoint number](tickets/01-site-zone-label.md) | `VEAF/website-2026` |

## Out of scope

- The waypoints of the supports' routes, and the named points of a flight plan (IP, etc.).
