# 01 — Each enemy zone carries its intelligence level

Status: 🔄 in progress — [#1479](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1479)

## What

1. A reveal says which level it gives: bought intelligence and a spy team give « informed » (`zone.revealedUntil`); a low pass, a drone and a JTAC give « detected » (`zone.detectedUntil`, which informs too). Both end when their time runs out and both survive a restart.
2. A low pass over an informed zone still detects it.
3. The `sitac` block's zone entry carries `intel = { level, seconds }` for an enemy zone under intelligence, and `composition` (type and count, air defence first) for a zone the players' side knows: its own, or an enemy one under intelligence.
4. A garrison unit is `detected` only under the detected level; an enemy convoy's vehicles are never detected by its report; the `convoys` entry of a reported convoy carries `informed` and its axis as `route`.
5. The pilot guide says what each source gives.

## Done when

- Lua tests cover each source, the sitac fields, the save and the convoy.
