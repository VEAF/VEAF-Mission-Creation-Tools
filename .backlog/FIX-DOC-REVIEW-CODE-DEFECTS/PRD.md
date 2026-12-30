# FIX-DOC-REVIEW-CODE-DEFECTS — the code defects the 6.43.0 doc review found

Status: ⬜ ready

The doc review before 6.43.0 checked every page against the code. Where the code was wrong, the doc now describes what the code does, and the defect is a ticket here (David, 2026-12-08: « il faudra faire des tickets pour ça »).

Sources: the review reports of batches 7 to 10 (`relecture-doc-veaf`, 2026-12-08). Some tickets carry a choice between fixing the code and confirming it; the ticket says so.

Each fix comes with its test (CLAUDE.md §4), and the doc page that describes the current behaviour is updated in the same change.

The stale docstrings and config keys found by the same review are in [DOC-LUA-API-REFERENCE-SECOND-HALF ticket 03](../DOC-LUA-API-REFERENCE-SECOND-HALF/tickets/03-code-defects.md).

## Tickets

1. [01 — `_move group`: speed in knots, altitude for aircraft](tickets/01-move-group-speed.md)
2. [02 — QRA without `enemy_coalitions` never takes off](tickets/02-qra-enemy-coalitions.md)
3. [03 — `/weather fog` from the chat has no security check](tickets/03-weather-fog-chat-security.md)
4. [04 — the build freezes the aircraft catalogue when the folder lacks it](tickets/04-build-freezes-aircraft-catalogue.md)
5. [05 — the updater installs a suffixed version without comparing it](tickets/05-updater-suffixed-version.md)
6. [06 — `_destroy` without `radius` destroys nothing](tickets/06-destroy-without-radius.md)
7. [07 — spawn settings read nowhere](tickets/07-spawn-silent-parameters.md)
8. [08 — veafTransportMission piles up its menu entries in French](tickets/08-transport-mission-french-menu.md)
9. [09 — welcome message: carrier heading and once per slot](tickets/09-weather-welcome-message.md)
10. [10 — YAML shortcuts: nothing adds or checks the leading dash](tickets/10-shortcuts-leading-dash.md)
11. [11 — `base_date` does not do what its comments say](tickets/11-weather-base-date.md)
12. [12 — the named channels sent to DCSServerBot ignore `pipeline.presets`](tickets/12-named-channels-presets-file.md)
13. [13 — `/carrier` never finds a carrier whose name is typed with its hyphen](tickets/13-carrier-remote-name-pattern.md)
