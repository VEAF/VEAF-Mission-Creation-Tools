# 04 — In-game check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Lot: [FEAT-AWACS-ESCORT-COMMANDS](../PRD.md)

The mocks prove what is handed to DCS, not what DCS does with it. The question the lot exists for: **does the escort shoot at a bandit threatening its charge**, or does it only fly alongside?

## Done when

R41 is run and its outcome written here: the AWACS orbits, talks on its frequency and shows on the datalink; the escort follows and engages. Each "re-opened" outcome of R41 becomes a ticket of this lot.

## Checked in DCS (2026-12-04)

- The AWACS: ✅ — race-track at FL300, 251 AM, added to the IADS.
- The escort: ❌ — an escort spawned for an AWACS made by `-awacs` lands at the nearest field instead of joining it; the same escort spawned for an AWACS placed in the editor (`Overlord 1`) joins it. Detail in R41 of `DCS-SESSION-TODO.md`.
- Whether the escort engages (R41 item 2) stays unmeasured until the escort joins.

## Seen in game, 2026-12-07

On the demo test mission built from `develop` (6.42.0+10414c93), escorts spawned through the bridge:

- Item 2: ✅ — an escort of `Texaco 1` (an editor KC-135) left it for a red two-ship 40 NM east, fired first, shot both down (losing one of its two), and came back to 0.4 NM of the tanker.
- Item 3: ✅ for the marker — `-escort fox3` on `Texaco 1`: 3.9 → 0.45 NM in 3 min, same altitude. *Escort me* from a slot needs a pilot airborne. Flight check: *F10 → VEAF → SPAWN → +Escort me (fox3)* once airborne.
- Item 4: not answered — the neutral C-130 used was spawned by script, and a blue C-130 spawned the same way was not escorted either: DCS does not escort a group added by script (FIX-DCS-CHECKS-2026-12-07 ticket 01). The neutral side needs a neutral airplane placed in the Mission Editor.
- The `-awacs` escort: still ❌, the same defect (its AWACS is added by script).
