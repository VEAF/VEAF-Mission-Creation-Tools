# 01 — correct the second half

Status: ✅ done (6.44.0 doc review, 2026-12-20)

Apply [corrections.md](../corrections.md) from `### veafEventHandler.lua` to the end, French and English, re-checking each item in the code; then run pass A of `relecture-doc-veaf` on what the list does not cover (veafCombatMission, veafCasMission, veafAirbases, veafCarrierOperations, veafRadio, veafRadioPresets, veafWeather, veafTime, dcsUnits, dcsDataExport, the appendix).

Replace the invented version history with a pointer to `CHANGELOG.md`.

Done when both pages are PUBLIABLE, `poetry run docs-check` passes and `test/python/test_documented_lua_defaults.py` passes.
