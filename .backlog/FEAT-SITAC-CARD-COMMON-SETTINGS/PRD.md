# FEAT-SITAC-CARD-COMMON-SETTINGS — one setting for all the contact cards

Status: ✅ done — merged and deployed on 2026-12-17 (VEAF/website-2026#323, VMCT #1523), seen working by David on Privé 1 the same evening, under the « Contrôleur » profile

David, 2026-12-16: « comme contrôleur, on peut customiser la fiche d'un avion ; on devrait aussi pouvoir customiser d'un coup toutes les fiches ».

A contact card carries a report distance, a coordinate format and a report circle, set aircraft by aircraft.
A controller who wants 40 NM for the evening sets it again on every card, and at each arrival.

## Decisions (David, 2026-12-17)

| # | Question | Decision |
|---|---|---|
| D1 | Whose setting | **The controller's own**, in their browser: the other controllers neither see it nor get it. A card itself stays shared, as today |
| D2 | The aircraft that arrive later | **They take it too** (« Oui, tous les avions ») |
| D3 | A card set by hand | Its own value wins, shared as today; then the common setting; then the value of the aircraft's type |

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The common settings](tickets/01-site.md) | `VEAF/website-2026` |
| 02 | [Documentation](tickets/02-doc.md) | VMCT (this one) |
