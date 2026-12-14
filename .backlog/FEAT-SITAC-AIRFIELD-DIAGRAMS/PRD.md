# FEAT-SITAC-AIRFIELD-DIAGRAMS — airfield diagrams drawn from DCS data on the SITAC, at their place

Status: 🧑 waiting-human — shipped 2026-12-14 (VMCT #1498, site #295); runways of ten theatres captured by David on 2026-12-14 (ticket 01); waiting for the check on veaf.org (ticket 03), and the capture of MarianasWWII, Iraq, Kola and Nevada

Origin: David, 2026-12-10: airfield charts (VAC and/or approach) laid over the SITAC base map at the right place, optionally, as SDVFR does.

## Decisions (David, 2026-12-10: option a)

- **Diagrams generated from DCS's own data, drawn in vector by the website**, not real charts. They are right to the metre on DCS's terrain, on every map, with no licence to negotiate, and readable at every zoom.
- What a diagram shows: the runways (outline, numbers at each end, length), the parking spots, the airfield's frequencies (tower, ground, ATIS when VMCT has it), TACAN and ILS, and for each ILS its extended centreline with distance ticks (the « approach » part).
- What it does not show, because DCS does not know it: traffic patterns, VFR entry points, regulated areas.
- A « Aérodromes » layer, off by default, drawn from a zoom level where the runways are readable; every level of the site sees it, visitor included (nothing secret).
- Turned down for now (option b): real charts as georeferenced images. Sources are dated or of unknown licence, DCS airfields do not always match reality, and each chart needs a manual fit. It may come later for a few airfields if a reusable source is found; the vector diagram would then check the fit.

## Data path

The runway data is captured once per map, as the airbases and parking spots already are (the map capture kit, `doc/developer/capture-airbases.md`, writing `veaf_build/dcs_data/airbase_dumps/`). VMCT's build tooling then writes one compact file per theatre for the website, and the website ships those files. No live call: an airfield does not move.

## Scope

| # | Ticket |
|---|---|
| 01 | [The map capture dumps the runways](tickets/01-capture-runways.md) |
| 02 | [One airfield file per theatre for the website](tickets/02-website-airfield-files.md) |
| 03 | [The website draws the airfield diagrams](tickets/03-site-layer.md) |

## Out of scope

- Real charts as images (option b).
- Taxiways: DCS gives no taxiway network through its scripting API. Check it in ticket 01; if a source exists, it is a later ticket.
