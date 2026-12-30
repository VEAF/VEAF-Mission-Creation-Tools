# 05 — Documentation and the check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repositories: VMCT (`doc/`, FR and EN), `VEAF/website-2026` (the campaign map's help page).

- A developer page: how to regenerate the airspaces (the openAIP key, the command, the theatre → countries table), how to add a hand-drawn zone and its source, the licence and the attribution.
- The map's help page: what the layer shows, where it comes from, what it does not show (approach procedures, VFR points), and that the zones are today's, not the period's.
- `poetry run docs-check`; the support bot's page index refreshed if a page is added (CLAUDE.md §7).
- `CHANGELOG.md`, `[Unreleased]`, one entry at the end.

## Check (after the deploy)

1. On veaf.org, Syria: the layer shows the Turkish, Cypriot and Israeli zones and the hand-drawn Syrian CTRs; a click on Aleppo's CTR gives its floor, ceiling and source.
2. On veaf.org, Caucasus: Kutaisi, Batumi and Tbilisi CTRs and TMAs.
