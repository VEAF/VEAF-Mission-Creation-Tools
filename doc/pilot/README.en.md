# Pilot Guide

You're flying a DCS mission that uses VEAF scripts. This section covers everything you can do in-game.

---

## Quick Start — 2 minutes

1. **Press F10** → look for the **VEAF** submenu under **Other**
2. **Explore submenus**: ASSETS (tankers, AWACS, carriers), MISSIONS, CAS MISSION, SPAWN
3. **Place a marker** on the F10 map, type `-sa6` and confirm — a SAM battery appears

That's it. You're using VEAF Mission Creation Tools.

---

## What Can You Do?

| Feature | How | Description |
|---------|-----|-------------|
| **Spawn units** | F10 marker: `-alias` (e.g. `-sa6`, `-armor`, `-farp`) | Create units at marker position — see [shortcuts list](../mission-maker/scripts/veafShortcuts.en.md) |
| **CAS training** | F10 marker: `_cas` | Random ground targets with configurable difficulty; the **CAS MISSION** radio menu then reports on them and calls smoke |
| **Activate missions** | F10 menu → MISSIONS → [Name] → Activate mission | Pre-built combat scenarios (CAP, strike, SEAD…) |
| **Combat zones** | F10 menu → COMBAT ZONES → [Zone] → Activate zone | Persistent combat areas with objectives |
| **Manage assets** | F10 menu → ASSETS | Tanker/AWACS info, respawn, dispose; carrier operations have their own menu, **CARRIER OPS** |
| **Guided checklists** | F10 menu → ASSISTANCE → [procedure] | The mission boxes the right switch in your cockpit and ticks the line once you have it in the right position — see [guided checklists](../mission-maker/scripts/veafAssist.en.md#for-pilots) |
| **Elevate your group** | F10 marker: `_auth elevate` | Raise the group to your own level for 2 minutes (the F10 menu acts at the level of the group's lowest-graded occupant) |
| **Website map** | <https://www.veaf.org/servers>, then the satellite dish beside the server | The situation live in your browser: aircraft, units, airfields — see [the map on veaf.org](../mission-maker/persistent-campaign/site-map.en.md). Controllers and game masters: [their how-to](map-controller.en.md) |
| **Website radio** | <https://www.veaf.org/radio> | Listen and talk on SRS without DCS — see [radio on the website](web-radio.en.md) |
| **Map recording** | The map's « Recording » button, `-rec` in the DCS chat | Go back, drop a mark, keep a stretch and watch it again with the radio — see [SITAC recording](sitac-recording.en.md) |

---

## Full Reference

The [complete Pilot Guide](GUIDE.en.md) covers all commands, options, radio menus, and tips by aircraft role.
