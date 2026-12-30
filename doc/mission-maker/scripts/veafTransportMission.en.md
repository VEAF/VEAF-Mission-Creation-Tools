# veafTransportMission — Transport and Logistics Missions

**Module ID:** `TRANSPORTMISSION` | **File:** `veafTransportMission.lua`

> **See it in game**: step 03 “Generated missions: CAS and transport” of the [demo mission](https://github.com/VEAF/VEAF-Demo-Mission-v6/blob/main/README.en.md#the-guided-tour).

---

## Purpose

Creates a helicopter transport/logistics training mission, driven by an F10 map marker. When a `_transport` marker is placed, the module spawns cargo to pick up near a named start point, a friendly group awaiting that cargo at the drop zone (placed under the marker), and optionally enemy air defenses along the route.

---

## Dependencies

- `veafRadio` — F10 menu
- `veafMarkers` — marker event handler (`_transport`)
- `veafSpawn`, `veafUnits`, `veafNamedPoints`, `veafSecurity`

The build adds `SPAWN` when `TRANSPORTMISSION` is enabled.

---

## Enable

```lua
veafTransportMission.initialize()
```

> **Enabled by default** in the shipped `mission.yaml` (`TRANSPORTMISSION: true` under `modules:`); the build calls `initialize()` for you. It is marker-driven (`_transport`) and needs no configuration — just place a `_transport` marker.

---

## Key Concepts

- **Start point** — a named point (declared via `veafNamedPoints`) where the cargo to transport is spawned. It is mandatory and given by the `from` parameter.
- **Drop zone** — where the friendly group awaiting the cargo is spawned, under the `_transport` marker. The route between the start point and the drop zone must be at least 15 km long.
- **Route defenses** — optional enemy air defense groups spawned along the route when `defense` is greater than `0`.
- Only one transport mission can run at a time.

---

## Marker command

Place a marker on the F10 map and type `_transport` in its text, followed by parameters separated by commas; `from` is mandatory.
The command is reserved to `SENIOR_PILOT` pilots (level 10 or more in the server's `veaf-pilots.txt`); others must give the password with `password`.
The marker is removed unless security refuses the command.

```text
_transport, size 3, defense 2, from FARP London
```

### Marker parameters

| Parameter | Values | Default | Description |
|-----------|--------|---------|-------------|
| `size <n>` | `1`–`5` | `1` | Number of cargo crates to transport |
| `defense <n>` | `0`–`5` | `0` | Air defense cover along the route (`1` = light, `5` = heavy) |
| `blocade <n>` | `0`–`5` | `0` | **Has no effect**: the parameter is parsed but blockade generation is not implemented (TODO in the code) |
| `from <named point>` | named point | — | **Mandatory** start point where the cargo is spawned |
| `password <pwd>` | string | — | Password that opens the command to a pilot who is not `SENIOR_PILOT` |

---

## F10 Radio Menu

The **F10 → Other → VEAF → TRANSPORT MISSION** menu keeps the same entries all mission long. With no transport mission running, each one (but the help) answers how to start one.

- **HELP** — usage reminder
- **Drop zone information** — count of friendly units at the drop zone, plus its coordinates (Lat/Lon, MGRS, bearing/range from bullseye), altitude and wind
- **Skip current objective** — cancel the current mission and clean up; reserved to `SENIOR_PILOT` pilots
- **Drop zone markers** (submenu)
  - **Request smoke on drop zone** — green smoke over the drop zone; the next request is possible 3 minutes later, and the entry says so if you ask sooner
  - **Request illumination flare over drop zone** — the next request is possible 2 minutes later

---

## See Also

- [veafCombatZone](veafCombatZone.en.md) — for combat objective zones
- [veafNamedPoints](veafNamedPoints.en.md) — declare the named point given to `from`
- [veafSecurity](veafSecurity.en.md) — pilot levels and passwords
