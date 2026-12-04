# 04 — In-game check

Status: 🧑 waiting-human — R41 in `DCS-SESSION-TODO.md`

Lot: [FEAT-AWACS-ESCORT-COMMANDS](../PRD.md)

The mocks prove what is handed to DCS, not what DCS does with it. The question the lot exists for: **does the escort shoot at a bandit threatening its charge**, or does it only fly alongside?

## Done when

R41 is run and its outcome written here: the AWACS orbits, talks on its frequency and shows on the datalink; the escort follows and engages. Each "re-opened" outcome of R41 becomes a ticket of this lot.

## Checked in DCS (2026-12-04)

- The AWACS: ✅ — race-track at FL300, 251 AM, added to the IADS.
- The escort: ❌ — an escort spawned for an AWACS made by `-awacs` lands at the nearest field instead of joining it; the same escort spawned for an AWACS placed in the editor (`Overlord 1`) joins it. Detail in R41 of `DCS-SESSION-TODO.md`.
- Whether the escort engages (R41 item 2) stays unmeasured until the escort joins.
