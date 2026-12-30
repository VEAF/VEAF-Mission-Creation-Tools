# 10 — Fuel and weapons of the players' side aircraft

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

1. **VMCT**: the live table's aircraft of the players' side carry `fuel` (fraction of internal fuel, `Unit:getFuel()`) and `weapons` (a short summary from `Unit:getAmmo()`: count per weapon type, guns left out).
2. **Bot**: both pass to the views that see the players' side aircraft (advanced, controller, game master); never for enemy aircraft.
3. **Website**: « carburant » and « armement » as data block fields (ticket 05), with a colour for low fuel (a setting, 20 % by default) and for no missile left.

Done when: a pilot's block shows his fuel falling and his missiles counted down as he fires; an enemy contact never carries them; the tests of each repository cover the fields.
