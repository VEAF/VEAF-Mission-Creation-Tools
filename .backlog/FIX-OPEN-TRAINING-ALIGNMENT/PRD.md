# FIX-OPEN-TRAINING-ALIGNMENT — a renamed combat zone menu keeps its place, and validate catches what an Open Training missed

Status: ✅ done — shipped, not checked in game; what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Origin: David, 2027-01-01, after flying the Germany Open Training: the combat zones are not on the first page of the radio menu, although that was decided (FEAT-RADIO-MENU-ORDER), and every Open Training should follow what was corrected elsewhere.

## The cause

The Germany mission is the only one of the nine with `combat_zone_settings.radio_menu_name` ("Zones de combat").
The generator writes that label over `veafCombatZone.RadioMenuName`, and `veafRadio.addRootMenu` looked the **label** up in `ROOT_MENU_ORDER`: no rank, so the menu sorted with the unlisted entries, at Z, on page 2.
The same happened to any module renamed through `module_settings`.

## What the nine missions lacked

| Improvement | Missing in |
|---|---|
| Combat zones at the top of the menu | Germany (this lot, in the code) |
| A real hard tier for the helicopter range (FIX-OPEN-TRAINING-PILOT-FEEDBACK 01) | Germany, never in that lot's list; Persian Gulf, whose three launchers stand outside the zone's circle, so the zone picks none up; the Tor of the Marianas, same reason |
| Assets shown to their side only (FIX-OPEN-TRAINING-SYRIA-FINDINGS 13) | Germany, Caucasus |
| `veaf.Diagnostics` off | Germany |
| CTLD helicopter capabilities of the current catalogue | Germany, Caucasus, Syria |

The missions are fixed in their own repositories.

## Tickets

- [01 — a renamed root menu keeps its rank](tickets/01-renamed-root-menu.md)
- [02 — validate warns on what was missed](tickets/02-validate.md)
