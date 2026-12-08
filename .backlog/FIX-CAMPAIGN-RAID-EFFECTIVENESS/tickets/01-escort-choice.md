# 01 — Escorted or not, at purchase

Status: ⬜ ready
Type: code (Lua runtime, shop)

The shop's *Bomber raid* item stays the escorted package (BARCAP + SEAD + bomber, 1,300 credits). A second item, *Bomber raid, unescorted* (`bomber_alone`, 600 credits, see the PRD), sends the bomber alone: no BARCAP, no SEAD, no escort, whatever `bombers.escort` says.

Done when: both items are in the F10 shop menu in French and English, `sendRaid` takes the choice, the unescorted raid flies the bomber only and pays its own price, tests cover both, the pilot guide and the campaign page say it (FR + EN).
