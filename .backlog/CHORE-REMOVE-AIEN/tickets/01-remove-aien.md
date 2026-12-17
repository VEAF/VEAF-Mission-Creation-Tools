# 01 — Remove AIEN

Status: ✅ done

1. Delete the script, its tests, its `veaf.lua` settings, its `vendored.yaml` entry, and every list that names it as shipped.
2. An `AIEN:` line left in `modules:` is a warning, not an error: `RETIRED_MODULES`, as for `HERCULES`.
3. `convert v5` names AIEN in its report when the v5 mission uses it.
4. `mission extract` does not take the AIEN.lua of a mission built earlier for a script of that mission, unless it keeps the community scripts (third-party mission).
5. Documentation in both languages, CHANGELOG, known limitation closed.

Done when: a build ships no AIEN, and a mission that still asks for it builds with a warning.

## After the merge

The missions drop AIEN when they are rebuilt, and their `AIEN:` line can go:
the seven Open Trainings that say `AIEN: true` (Caucasus, Falklands, GermanyCW, Marianas, Normandy, PersianGulf, Sinai), `VEAF-Demo-Mission-v6` and *Marteau du Golan*.
The Syria Open Training has no `AIEN:` line, so it loads AIEN too, by default: rebuilding it is enough.
`VEAF-Demo-Mission-v6` also names AIEN in `tour/steps.yaml` (step `training`), from which its README is generated.
The ten Foothold missions and The Channel say `AIEN: false`: nothing changes in game, but the build warns until the line is deleted.
None of them calls `AIEN.` in its scripts (read 2026-12-17).
