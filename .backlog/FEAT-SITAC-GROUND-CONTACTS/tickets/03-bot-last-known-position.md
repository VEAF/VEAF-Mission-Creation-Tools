# 03 — A side gets the last known position, never the true one

Status: ⬜ ready
Type: feature
Repository: VEAF/DCSServerBot, `plugins/campaign`

1. A side's view (`reader.py`: `detected_by`, `with_detected_for`, `ADVANCED_UNIT_KEYS`) places a contact at that side's last known position, with its age and the time left. On an Open Training and in a campaign, in the live feed and in the save.
2. **No leak**: the true position, heading and speed of a contact no longer seen never leave in a side's view, nor what the other side knows of it.
3. The game master's view keeps the true position of every unit.
4. A mission without these fields is served as today.

**Done when** a test on a moving vehicle seen, then lost, shows its last known position to the side that saw it, nothing to the side that never did, and its true position to the game master.
