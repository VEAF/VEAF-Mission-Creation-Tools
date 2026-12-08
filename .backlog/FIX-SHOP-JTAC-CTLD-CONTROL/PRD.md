# FIX-SHOP-JTAC-CTLD-CONTROL — the shop's JTAC drone is controlled like a CTLD JTAC

Status: ✅ done (CTLD PR #357, 2026-12-07; in-game check on the server, see DONE.md)

David, 2026-12-06, on the VEAF Campagne server: the JTAC drone bought in the shop (300 credits) at Kuweires cannot be controlled as a JTAC is in CTLD, and ignores CTLD's target priorities. His preference: make it controllable by CTLD rather than rewrite the control and the priorities in VMCT.

## Read (2026-12-06)

- The shop effect `jtac` (`veafCampaignEconomy.lua`, `effects.jtac`) calls `veafSpawn.spawnAFAC(..., "mq9", country, nil, nil, nil, freq, "FM", 1688, true, false, false)`, the AFAC path (`veafSpawnAircraft.lua`).
- The dcs.log shows the drone **is** registered with `CTLDJTACManager` (`[JTAC] register: 'Enfield 9 1', code 1688 (imposed), radio 40.4 FM`) and lases on its own on the garrison. A `stopAutoLase — JTAC not found` warning comes just before the registration.
- Not measured: why the F10 menu and the priorities are missing for a JTAC registered by this path.

## Scope

One ticket: [01 — the drone gets the CTLD menu and priorities](tickets/01-ctld-menu-and-priorities.md).
