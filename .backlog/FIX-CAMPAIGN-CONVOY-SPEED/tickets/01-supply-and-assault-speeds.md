# 01 — Supply and assault convoy speeds

Status: ✅ done
Type: fix (runtime `veafCampaign.lua`, `veafCampaignLogistics.lua`; tools `dynamic_settings.py`)

- Add `supply_speed = 70` to `veafCampaign.DYNAMIC_DEFAULTS`, raise `assault_speed` to 55.
- `veafCampaign.convoySpeed(kind)`: `supply_speed` for `"supply"`, `assault_speed` otherwise.
- Use it at the spawn of both convoys, in `planConvoyTime`, and for the ETA of a road delivery.
- Accept `supply_speed` in the `dynamic:` block of `campaign.yaml`.
- Document both settings, French and English.

Done when: luaunit tests show a supply convoy spawned and planned at `supply_speed`, an assault at `assault_speed`, the SITAC ETA at `supply_speed`; pytest shows `supply_speed` passed on by the tools.
