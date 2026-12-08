# CHORE-VENDOR-CTLD-2-2-1 — take CTLD 2.2.1

Status: ✅ done — 2026-12-08

VMCT was on CTLD `2.1.1`. `published-v2.2.0` shipped on 2026-12-06 and `published-v2.2.1` on 2026-12-08, with the Fat Cow FARP fix (VEAF/CTLD#361) the Campagne server needs: one enemy ground unit within 1.5 km of a Fat Cow's FARP — a downed pilot waiting for a CSAR is enough — made DCS turn it contested, and the ground crew stopped answering.
David chose to publish CTLD 2.2.1 first and ship it in VMCT 6.43.0 (2026-12-08). A verbatim sync, done the way `CHORE-VENDOR-CTLD-2-1-0` did it.

## What 2.2.0 and 2.2.1 change in the engine

- **2.2.1**: the Fat Cow's FARP keeps its side (`Airbase:autoCapture(false)` at every deployment); a JTAC's target can be chosen from its F10 menu (**Target Selection**); `Request 9-Line` shows a sheet to the requesting group and reads it on SRS; `JTAC Status` shows each JTAC's frequency.
- **2.2.0**: troops parachute under a real canopy with the ParaSim mod (0.3.0 or later on the server; without it, the virtual parachute as before); a dropped group marches with its mortar and its JTAC; troops are `Excellent` by default (new setting `troopSkill`, they were `High`); a FARP still being laid out cannot be packed; crates in DCS-native carry are no longer lost; a JTAC stopped then started by script lases again; the beacon map layer and its five settings and its `OnBeaconLayerToggled` event are removed (a configuration that still sets them loads as before).

## The catalogue moves to `2.7.0`

The embedded catalogue (`ctld.configDefault`) goes from `2.5.0` to `2.7.0`; the only new key is `mm_facing.troopSkill` (`Excellent`). `ctld.configListSince` does not move: no new list.
VMCT reads the catalogue from the vendored file, so the new key reaches `prepare`, `validate` and `ctld-upgrade` with no code change; an existing `ctld-config.yaml` (`2.5.0`) gets a `validate` warning and `ctld-upgrade` writes `troopSkill` in.

## Measured

- The vendored file is the `published-v2.2.1` asset with its line endings normalised (CRLF → LF); `ctld.VERSION` and its header read `2.2.1`.
- CTLD publishes 50 events, against 51 for 2.1.x (`OnBeaconLayerToggled` gone).
- No file of this repository outside `CTLD.lua` names a beacon-layer setting.

## Definition of done

- `src/scripts/community/CTLD.lua` is the 2.2.1 asset verbatim, in LF.
- `vendored.yaml` pins `2.2.1` and watches `published-v2.2.1`.
- `test_ctld_catalogue_gap.py` follows the catalogue to `2.7.0` and covers `troopSkill` on a `2.5.0` file.
- The mission maker guide (FR + EN) names the 2.2 default change, and `custom-script-layer` the event count — both in the 6.43.0 documentation review (`docs/release-6.43.0-review`).
- The whole Lua and Python suites green.
- `CHANGELOG.md` under `[Unreleased]`. No version bump — §9.5.

## Not claimed

The 2.2.1 file has not been flown from this repository. The FARP fix was measured in game on the CTLD side (VEAF/CTLD#361, enemy pilot 600 m away); its check on the Campagne server comes with the 6.43.0 redeploy.
