# 01 — A table from DCS type to NATO name

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Repositories: VMCT (the table, from `dcsUnits.lua`), `VEAF/website-2026` (where it shows).

1. A table from each DCS air defence type (launchers, radars, command posts, AAA) to its NATO reporting name and number (« SA-11 Gadfly », « SA-6 Gainful », « ZSU-23-4 Shilka »), with the unit's role (search radar, track radar, launcher) where it helps. Source every entry (DCS encyclopedia or a cited reference), no name from memory. One home only: generated or checked in VMCT next to `dcsUnits.lua`, shipped to the website as a data file, as the airfield and airspace files are.
2. On the SITAC, wherever a unit, a group or a threat circle shows its type (popups, contact lists, the radar's threat circles), show the NATO name first and the DCS type after it, smaller.
3. A unit with no NATO name (western systems: Patriot, Hawk, Rapier, NASAMS) keeps its usual name.

Done when: every air defence type of `dcsUnits.lua` has its entry or is listed as having none, the SITAC shows « SA-11 Gadfly » on a Buk launcher, and tests cover the lookup and an unknown type.
