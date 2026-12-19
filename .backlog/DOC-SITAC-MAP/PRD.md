# DOC-SITAC-MAP — the map of veaf.org, documented for pilots and for controllers

Status: ✅ done — merged on 2026-12-15 ([VMCT 1515](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1515))

Origin: David, 2026-12-15, before announcing the map on Discord to the pilots, then to the controllers and game masters.

## Problem

The map of the website grew faster than its documentation.

- `site-map` did not mention the airfields, the opacity sliders, the radar, the BRAA lines, the contact cards, the transponder, the control zones, the threat circles nor the weapons in flight.
- It contradicted itself: its top bar section kept real time for the game master, its real time section opened it to pilots and controllers. The website's code says the second.
- The live map of any server and the tactical notes were only in the mission maker's `GUIDE`, where no pilot looks.
- No page taught a controller to use the map.

## Scope

Documentation only, French and English, every label and value read in the website's code (`VEAF/website-2026`, `main` at #312).

- `mission-maker/persistent-campaign/site-map` covers both maps, a campaign's and any server's, for the pilot. It keeps its address and its anchors, and is also in the Pilot Guide menu.
- `pilot/map-controller`, new: the step-by-step page for controllers and game masters.
- `mission-maker/GUIDE` keeps the `live-map` and `tactical-notes` anchors, what the map costs the mission, and links to the two pages.

Out of scope: screenshots, in [DOC-SCREENSHOTS-SITAC-RADIO](../DOC-SCREENSHOTS-SITAC-RADIO/PRD.md).

## Tickets

| # | Ticket | Status |
|---|--------|--------|
| 01 | [The pages, French and English](tickets/01-pages.md) | ✅ |

## Definition of Done

- `poetry run docs-check` green.
- The support bot's page index regenerated, its tests green.
- `CHANGELOG.md` entry under `[Unreleased]`.
