# 02 — Fix the completion

Status: ⬜ ready
Type: fix
Blocked by: 01

If 01 confirms the hypothesis: a static that had its `S_EVENT_DEAD` counts as destroyed, whatever `isExist` and `getLife` answer afterwards. The watchdog, the F10 report and the diagnostics all read `getStandingStatic`, so the rule goes there. A zone activated again must count its new buildings as standing.

If 01 shows something else, rewrite this ticket before any code.

Whatever the cause, log the end of a zone and of an operation at INFO: on 2026-12-17 the log could not say whether the message had gone.

Done when: Lua tests cover a building dead by its event that still answers as existing, the zone activated again, and the operation ending with its zone; and R66 run again announces both ends.
