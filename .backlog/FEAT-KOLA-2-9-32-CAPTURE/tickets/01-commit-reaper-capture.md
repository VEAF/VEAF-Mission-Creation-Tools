# 01 — Commit Reaper's Kola capture and regenerate the tables

Status: ✅ done
Type: feature
Files: `veaf_build/dcs_data/airbase_dumps/{Kola.json,parking/Kola.json}`, `veaf_libs/data/{airdromes.yaml,airdrome-positions.yaml,parking/Kola.json,known-limitations.yaml}`, `doc/developer/{dcs-data,capture-airbases}{,.en}.md`, `doc/mission-maker/concepts/dynamic-slots{,.en}.md`, `doc/PIPELINE_REFERENCE{,.en}.md`, `test/python/veaf_libs/test_kola_capture_2026_11_29.py`

Tests: Kola ships its parking data (40 airfields, 1 249 stands); Honningsvag, Hasvik and Vardo resolve to 38, 39 and 40; Honningsvag has aircraft stands.
