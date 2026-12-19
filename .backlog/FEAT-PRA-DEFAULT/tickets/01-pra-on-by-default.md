# 01 — Tick the PRA on every A-10C II at build

Status: ✅ done — VMCT#1534 merged 2026-12-19
Repository: VMCT (build tools).

The build sets `AddPropAircraft.AirRefuelingProbeAdapter = true` on every A-10C II unit of the mission, player slot or AI, whatever the coalition:

1. the units placed in the Mission Editor, in `MissionBuilderWorker`, next to the forced options;
2. the dynamic-slot templates and spawnable groups injected from YAML, in `AircraftGroupsInjectorWorker` (they enter the `.miz` after the builder has run).

`mission.probe_refueling_adapter: false` in `mission.yaml` turns it off: the build then leaves each aircraft as the Mission Editor or the catalogue wrote it, so a mission maker can tick it aircraft by aircraft.
The editor cannot tell « left unticked » from « unticked on purpose », so with the switch on the build ticks every A-10C II.
`validate` refuses a value that is not a boolean.

Done when: both paths tick the box, tested; the switch turns both off, tested; the default `mission.yaml`, the generated one and `MISSION_YAML_REFERENCE` (FR and EN) say it; CHANGELOG entry.

## Not verified

- In game: an A-10C II with the PRA refuelling from a drogue tanker (KC-135MPRS, KC-130, S-3B tanker), and whether it can still use a boom tanker (KC-135, KC-10). If the PRA rules the boom out, a mission whose only A-10 tanker is a boom tanker needs `probe_refueling_adapter: false`. Measure with a deadline: on the local server, one A-10C II slot with the PRA, one KC-135 (boom) and one KC-135MPRS (drogue) in orbit; can the player connect to each within t+15 min of game time?
- The AI: whether an AI A-10C II with the PRA picks a drogue tanker by itself.
