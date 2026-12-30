# 06 — `_cas`: the written side wins

Status: ✅ done
Type: fix

Origin: [#1572](https://github.com/VEAF/veaf-mission-creation-tools/issues/1572).

DCS takes a group's coalition from its country, so `side red, country usa` spawned the targets on the blue side.
The rule `_spawn` already had is now `veaf.countryOnSide`, used by both commands.
