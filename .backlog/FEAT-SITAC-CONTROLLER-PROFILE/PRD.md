# FEAT-SITAC-CONTROLLER-PROFILE — the controller has his own view of the map

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: merged and deployed (VEAF/website-2026#320 on 2026-12-16, #322 on 2026-12-17; VMCT #1520, #1522), waiting for David's check on a live server

David, 2026-12-16: « on devrait avoir une vue contrôleur différente de la vue pilote non ? ».

Today the map has three profiles: Public, Pilote and Maître de jeu.
A controller picks « Pilote » on a campaign: he reads the same data as a pilot and gets a few tools more, which nothing on the page says.
A game master who previews « Pilote » does not see what a pilot really has.

## Decisions (David, 2026-12-16: « Non, rien retirer »)

| # | Question | Decision |
|---|---|---|
| D1 | A profile of its own | **Contrôleur**, between Pilote and Maître de jeu, for a controller and a game master |
| D2 | The data | **The same as a pilot's. Nothing is taken from the pilots**: the bot and the backend keep serving `advanced` to both |
| D3 | What differs | The tools, the layers shown at first, real time and radar on at opening |

- **Turned down for now**: hiding from the pilots the detected enemy aircraft and the others' fuel, weapons and transponder, to make the controller needed. It changes the game for everybody; David may come back to it after some evenings with a controller.

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The Contrôleur profile](tickets/01-site.md) | `VEAF/website-2026` |
| 02 | [Documentation](tickets/02-doc.md) | VMCT (this one) |
| 03 | [A game master's campaign opens on Maître de jeu](tickets/03-game-master-opens-on-his-profile.md) | `VEAF/website-2026`, VMCT |
