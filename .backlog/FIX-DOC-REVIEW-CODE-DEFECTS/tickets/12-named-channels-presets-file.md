# 12 — the named channels sent to DCSServerBot ignore `pipeline.presets`

Status: ⬜ ready

`mission_radio_presets.py:202` always reads `src/presets.yaml`, even with `presets: false` or another `file:`.

Done when the named channels follow the pipeline's presets file (or David confirms the current behaviour, and the doc keeps saying so).
