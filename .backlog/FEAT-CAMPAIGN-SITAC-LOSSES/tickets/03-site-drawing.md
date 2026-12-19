# 03 — The website draws the losses in grey

Status: ✅ done (merged and deployed; in-game check in the PRD)

Repository: `VEAF/website-2026`, campaign map.

## What

1. Each `losses` entry is drawn with the icon of its unit family, grey and half transparent, on a « Pertes » layer that can be hidden like the others.
2. Its popup gives the type, the time of the loss and who destroyed it when known, and the MGRS.
3. Living units stay drawn above the wrecks.
4. A slider on the map (PRD decision 4) keeps only the losses since a chosen time: aucune, 15 min, 30 min, 1 h, 2 h, 6 h, 24 h, toujours (default). The age comes from `time` (real time) when present, else from `at` and the save's age. A loss of unknown age shows only at « toujours », whose label says it means everything the save still carries. The position is kept in `campaign-map-prefs`. FR and EN labels.

## Done when

- Frontend tests on the model, the layer, the slider's filter and its kept position.
- Checked on veaf.org at each level: visitor none, advanced pilot ours and the detected enemy ones, game master all.
