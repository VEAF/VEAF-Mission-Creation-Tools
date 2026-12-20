# FIX-DOC-REVIEW-6-44-CLI — the CLI and build defects the 6.44.0 doc review found

Status: ⬜ ready

Found by the 6.44.0 doc review (VMCT#1539, reports `doc-review-6.44.0-batch-*.md`, 2026-12-20); the doc already says what the code does today. David chose to fix them on 2026-12-20 (« écris les lots »), with the reco of each ticket.

Each fix comes with its test (CLAUDE.md §4), and the doc page that describes the behaviour is updated in the same change.

Ticket 06 takes over items 2 and 3 of [DOC-LUA-API-REFERENCE-SECOND-HALF ticket 03](../DOC-LUA-API-REFERENCE-SECOND-HALF/tickets/03-code-defects.md); that ticket keeps its items 1 and 4.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [The build no longer looks for files at the mission folder's root](tickets/01-no-root-fallback.md) | ⬜ |
| 02 | [A default mission name](tickets/02-default-mission-name.md) | ⬜ |
| 03 | [Messages name the `mission <cmd>` commands](tickets/03-modern-commands-in-messages.md) | ⬜ |
| 04 | [`--lang en` help in English](tickets/04-english-help.md) | ⬜ |
| 05 | [`update-dcs-data` no longer advises manual fixes](tickets/05-update-dcs-data-advice.md) | ⬜ |
| 06 | [`veaf-build` version and `publish --force`](tickets/06-veaf-build-version.md) | ⬜ |
| 07 | [`campaign next` writes `enabled`](tickets/07-campaign-next-enabled.md) | ⬜ |
| 08 | [The A-10C II PRA tanker list](tickets/08-pra-tanker-list.md) | ⬜ |
