# 05 — SUPPORT says which asset it does not hold

Status: ✅ done
Type: fix

Origin: [#1565](https://github.com/VEAF/veaf-mission-creation-tools/issues/1565).

An unknown group or a route with no Orbit task is named in `dcs.log`, once per reason, and again if the asset was held meanwhile.
The recap line at `initialize` the issue suggested is left out: the first pass runs right there, and says the same.
