# FEAT-REPLAYS-ONE-PAGE — one Replays page: Tacview, SITAC and both by mission

Status: ✅ done — website-2026#345 and VMCT#1538, deployed 2026-12-20

David, 2026-12-20: « unifier les écrans de téléchargement de Tacview et SITAC, en un seul écran avec des onglets », then, on a combined view by evening: « je valide aussi d, en option (on garde les listes non combinées et on a une troisième liste combinée) ».

Today a pilot who wants to see his flight again has two pages: **Replays** (`/replays`, the servers' Tacview files, kept 14 days) and the **SITAC recordings** (`/sitac/recordings`, kept 30 days).
Both answer the same question, « revoir mon vol ».

## Decisions

All by David on 2026-12-20.

- **a. Address:** one page `/replays` with the tab in the address (`/replays?tab=tacview|sitac|missions`); `/sitac/recordings` redirects to the SITAC tab, so the links already given (doc, Discord, the bot's messages) keep working.
- **b. Menu:** one « Replays » entry. The site's menu lives in the database: David removes the SITAC recordings entry by hand once deployed (the PR says so).
- **c. Default tab:** Tacview; the page remembers the last tab chosen.
- **d. Combined tab « Par mission »**, as a third tab: the two plain lists stay.
- Rights do not change: each list keeps its own rule (a member sees his own flights; `ROLE_REPLAYS_ALL`, the SITAC roles see more). A tab the user may not see is not shown.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [One Replays page with the Tacview and SITAC tabs](tickets/01-tabs.md) | ✅ |
| 02 | [Redirect the old address, one menu entry](tickets/02-redirect-menu.md) | ✅ |
| 03 | [The « Par mission » tab](tickets/03-by-mission.md) | ✅ |
| 04 | [Documentation](tickets/04-doc.md) | ✅ |

One PR on `VEAF/website-2026` for 01 to 03; the doc is a PR on VMCT develop.
