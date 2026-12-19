# FEAT-PRA-DEFAULT — the A-10C II Probe Refuelling Adapter on by default

Status: ✅ done — VMCT#1534 merged 2026-12-19; boom refuelling with the adapter not verified in game

DCS 2.9.34.31370 (2026-12-17), A-10C II changelog: « Added the Probe Refuelling Adapter (PRA) option in the Mission Editor ».
David, 2026-12-19: every VEAF mission should have it on, without each mission maker ticking it by hand.

## What the option is (read 2026-12-19)

- **One aircraft only, the receiver**: `CoreMods/aircraft/A-10/A-10C_2.lua` of DCS 2.9.34.31370 declares it in the A-10C II `AddPropAircraft` list, `id = "AirRefuelingProbeAdapter"`, a checkbox, `defValue = false`, `weightWhenOn = 45` (kg), `arg = 389` (the 3D model's draw argument). A search of the whole install for `AirRefuelingProbeAdapter` finds no other file: no tanker, no other aircraft, no ground crew command.
- **Where a mission keeps it**: like every `AddPropAircraft` entry, on the unit, `unit.AddPropAircraft.AirRefuelingProbeAdapter = true`. This follows from how the Mission Editor stores the other entries of the same list (`DefaultGunMode`, `SADL_TN`, read in the shipped dynamic-slot templates); no mission saved with the box ticked was read.
- **What it does, in the real world** (The Aviationist, 2026-04-07, quoting the Air National Guard test centre): the adapter fits into the A-10's boom receptacle and converts it to probe and drogue, so the A-10 can refuel from KC-130J/MC-130J/HC-130J; it is « reconfigured between boom and probe refueling capability based on mission requirements ».
- **Not known**: whether DCS still lets an A-10C II with the PRA refuel from a boom tanker (KC-135, KC-10, KC-46). The logic is in the compiled engine; no script and no ED page says it. The real adapter suggests one mode at a time.

## Plan

One ticket: [01](tickets/01-pra-on-by-default.md).
