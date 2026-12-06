# FEAT-CAMPAIGN-SUPPLY-DOC — a page for the staged resupply and the rebuilding

Status: 🔄 in-progress

Origin: David, 2026-12-06. The staged resupply (FEAT-CAMPAIGN-SUPPLY-STAGING, FEAT-CAMPAIGN-SUPPLY-CONVOYS) was merged and deployed on 2026-12-05/06 with no page of its own: the rules were spread over `PERSISTENT_CAMPAIGN` (network, factories, settings) and a public status document in French only.

## Scope

A page "Resupply and rebuilding" in `doc/mission-maker/`, French and English, linked from `PERSISTENT_CAMPAIGN`, in the `nav` with its translation: the three ways to resupply, the one rule `canBeSupplied`, the delays (7 / 12 / 17 minutes), the 30-minute factory building, the units that come back where they died, the convoys in waves, the settings with their defaults, and what is measured against what is still to check in game. Every value read from `veafCampaign.lua`, not from the status document.

The page on www.veaf.org that explains the dynamic campaign to players lives in the `VEAF-Servers` repository and links here.

## Tickets

| # | Ticket | Status |
|---|--------|--------|
| 01 | [The documentation page, fr and en](tickets/01-doc-page.md) | 🔄 |

## Definition of Done

- `poetry run docs-check` green; `poetry run mkdocs build --strict` renders the page and its Mermaid diagrams.
- The support bot's page index regenerated.
- `CHANGELOG.md` entry under `[Unreleased]`.
