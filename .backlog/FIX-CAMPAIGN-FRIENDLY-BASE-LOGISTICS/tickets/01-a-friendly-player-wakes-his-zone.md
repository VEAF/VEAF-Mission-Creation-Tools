# 01 — A friendly player wakes his zone

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: fix (Lua, `veafCampaign.updateDormancy`)

A rear zone wakes for its enemies only. A pilot of the zone's side landing on it, or a helicopter coming in to load, finds an empty base: no garrison, nothing to defend, nothing to see.

## What

- A player of the zone's own side wakes it, with the reason `friendly`, when he is within `friendly_wake_radius` of its centre and either on the ground, or in the air below `friendly_wake_altitude` above the ground and slower than `friendly_wake_speed`.
- `friendly` ranks after `ai`: under `max_awake_zones`, a zone wanted by an enemy takes the place before one wanted by a friend, and a friend's zone gives its place first.
- A friend passing high or fast wakes nothing.
- The wake line says it: "wakes for a friendly player, N km".

Settings, in the `dynamic:` block of `campaign.yaml`, defaulted in `veafCampaign.DYNAMIC_DEFAULTS`, checked by `dynamic_settings.py`, shown in the shipped example and the settings table of the campaign page:

| Key | Default | Meaning |
|---|---|---|
| `friendly_wake_radius` | 5000 | metres from a zone's centre within which a player of its side wakes it |
| `friendly_wake_altitude` | 300 | metres above the ground below which a player in the air counts |
| `friendly_wake_speed` | 150 | km/h below which a player in the air counts |

Estimates, to tune in flight.

## Done when

- luaunit: a friendly player on the ground in a rear zone wakes it; low and slow wakes it; high, or fast, or too far, does not; under the cap a zone wanted by an enemy wins over one wanted by a friend.
- The settings are validated, documented FR/EN, and in the shipped example.
