# FEAT-CAMPAIGN-SUPPLY-DOC — the persistent campaign documentation set

Status: ✅ done — merged in #1416 (2026-12-06)

Origin: David, 2026-12-06. The staged resupply (FEAT-CAMPAIGN-SUPPLY-STAGING, FEAT-CAMPAIGN-SUPPLY-CONVOYS) was merged and deployed on 2026-12-05/06 with no page of its own: the rules were spread over `PERSISTENT_CAMPAIGN` (network, factories, settings) and a public status document in French only.

## Scope

The documentation of the persistent campaign as a set (David, 2026-12-06: "complete, on several axes"), French and English, in a "Persistent campaign" section of the nav: overview, set up, how it works, resupply and rebuilding, pilot guide, administer. `PERSISTENT_CAMPAIGN` is kept whole as the reference (every anchor linked from elsewhere stays) and points to the guided pages; nothing is moved out of it. Every value read from `veafCampaign*.lua`, not from the status document. Two static SVGs, localised, and Mermaid diagrams.

The page on www.veaf.org that explains the dynamic campaign to players lives in the `VEAF-Servers` repository and links here.

## Tickets

| # | Ticket | Status |
|---|--------|--------|
| 01 | [The documentation set, fr and en](tickets/01-doc-page.md) | ✅ |

## Definition of Done

- `poetry run docs-check` green; `poetry run mkdocs build --strict` renders the page and its Mermaid diagrams.
- The support bot's page index regenerated.
- `CHANGELOG.md` entry under `[Unreleased]`.
