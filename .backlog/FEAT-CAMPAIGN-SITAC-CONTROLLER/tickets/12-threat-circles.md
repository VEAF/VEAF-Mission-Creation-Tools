# 09 — Threat circles

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

1. **VMCT**: each air defence unit sent in the `units` list (and the live ground entries) carries `threat` (m), its engagement range: the range the campaign already computes for a zone's air defence (`[CAMPAIGN AIRDEF] … reach`), per unit or per site from its launcher's weapons. A gun-only unit carries its gun range.
2. **Bot**: `threat` passes in the views that see the unit.
3. **Website**: a « Menaces » layer draws a circle per unit carrying `threat`, in the unit's side colour, half transparent; a site of several launchers draws one circle at its widest reach.

Done when: a SAM site of a revealed enemy zone shows its circle to an advanced pilot; an unrevealed one shows none; the tests of each repository cover the field.
