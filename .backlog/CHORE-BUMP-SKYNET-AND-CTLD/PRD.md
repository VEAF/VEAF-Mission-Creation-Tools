# CHORE-BUMP-SKYNET-AND-CTLD — the vendored Skynet and CTLD are behind their upstream releases

Status: 🧑 waiting-human — both bumps shipped, not checked in game ([untested-in-production](../../docs/agents/untested-in-production.md)); left: David's go on the text of the answer to Flogas (03)

The drift watch has been saying so since 2026-11-30 in issue [#1256](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1256), which is open and up to date: **skynet** `v3.5.0` → `v3.7.0` and **ctld** `published-v2.1.0` → `published-v2.1.1`. Measured 2026-12-03: `src/scripts/community/skynet-iads-compiled.lua` still announces `SKYNET VERSION: 3.5.0 | BUILD TIME: 21.09.2026`.

The robot did its job and nothing slipped through — this lot is the part nobody did yet.

Flogas, who now maintains Skynet in the VEAF organisation, released 3.6.0 on 2026-11-08 and 3.7.0 on 2026-11-28. He asked David directly in `#📐mission-making` to take care of the VMCT integration and offered to help. **Nobody answered him**, and that message is 25 days old as this lot is written. Ticket 03 exists so the answer is not forgotten once the work is done.

**This is not a mechanical bump.** The 3.6.0 release notes say outright that existing missions will behave differently under bombs, missiles and HARMs: the network now wakes only for threats it can engage, and HARM defence is harder to fool. So the lot owes a check in game, not just a file swap.

Three tickets. Ticket 03 is the Discord answer and closes last.
