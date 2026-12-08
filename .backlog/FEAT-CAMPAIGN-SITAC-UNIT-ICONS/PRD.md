# FEAT-CAMPAIGN-SITAC-UNIT-ICONS — one icon per unit family on the campaign map

Status: 🧑 waiting-human — the three PRs are merged (VMCT #1453, VEAF/DCSServerBot#8, VEAF/website-2026#260, 2026-12-08); David checks the icons on the map once the site is redeployed, the bot updated and the campaign mission rebuilt

Origin: David, 2026-12-08: the website's campaign map draws every ground unit with one of two icons, by `kind` (`garrison` or `convoy`); he wants one icon per unit family, for every unit on the map, friendly and enemy, coloured by side as today.

## Decisions (David, 2026-12-08)

| `role` | What | Icon |
|---|---|---|
| `sam` | surface-to-air missile systems: every SAM piece (launcher, search or track radar, command post) | a missile |
| `aaa` | anti-aircraft artillery | a cannon |
| `heavy_armor` | tanks, heavy armour | a tank |
| `light_vehicle` | light armour (IFV, APC, armed light vehicle) and soft vehicles (trucks, cars) | a small truck |
| `infantry` | soldiers | a soldier |
| `other` | everything else: artillery, ships, statics, unknown types | the small crosshairs icon |

- **The mission classifies, not the site.** The family is read from the DCS attributes of the unit type (`dcsUnits.DcsUnitsDatabase`, as `isSamPiece` already does), so any DCS type is classified with no table to maintain on the site.
- Font Awesome where it has the icon; a small inline SVG in the same style where it has none (tank, cannon). The family shows in the unit's tooltip too (FR/EN).
- A unit without `role` (a state file written before the mission is rebuilt) keeps today's icon by `kind`.

## Rule, measured on the unit database (2026-12-08, `datamine-c2e958cb`)

In this order, first match wins: `AA_missile` → `sam`; `AA_flak` → `aaa`; `SAM related`, `SAM elements`, `SAM SR/TR/CC/LL` → `sam`; `AAA` → `aaa`; `Infantry` → `infantry`; `Tanks` → `heavy_armor`; `Artillery`, `Indirect fire` → `other`; `IFV`, `APC`, `Armed vehicles`, `Unarmed vehicles`, `Trucks`, `Cars` → `light_vehicle`; anything else → `other`.

Ground units of the database: 70 `sam`, 34 `aaa`, 46 `heavy_armor`, 124 `light_vehicle`, 15 `infantry`, 74 `other`.
Missiles win over guns: a Tunguska is a `sam`; a Gepard, a Shilka, a Vulcan carry `SAM related` but no missile, and are `aaa`.
A MANPADS soldier (Stinger, Igla, and their command soldier) is a `sam`: what the map warns a pilot of is the missile.
Early-warning radars (1L13, 55G6, FPS-117) and generators carry `Air Defence` and nothing more: `other`.

## Scope (three repositories)

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission writes each unit's family](tickets/01-mission-unit-role.md) | VMCT (this one) |
| 02 | [The bot passes `role` to the advanced pilot](tickets/02-bot-advanced-role.md) | `VEAF/DCSServerBot` |
| 03 | [The site draws one icon per family](tickets/03-site-role-icons.md) | `VEAF/website-2026` |

Ticket 02 was found while doing 01: the bot's advanced view is a whitelist of unit keys (`ADVANCED_UNIT_KEYS`), so a new key reaches only the game master until it is added there.
