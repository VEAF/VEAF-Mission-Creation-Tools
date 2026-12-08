# 01 — The shop's JTAC drone gets the CTLD menu and the target priorities

Status: ✅ done (CTLD PR #357)
Type: fix, in the CTLD repository (`D:\dev\_VEAF\CTLD_Next`, `src/CTLD_jtac.lua` and its menus), then the vendoring and `veafCampaignEconomy.lua` in VMCT if the call changes

Read first how an ordinary CTLD JTAC gets its F10 menu and its target priorities, then what the AFAC path changes for a drone. Make the least change that gives the drone the same menu and the same priorities, in CTLD. If VMCT must change, say so rather than copy the control code into VMCT.
Test: the drone is registered with its menu and its priorities (Lua test in CTLD); the shop's `jtac` effect still spawns and registers it.

Done when: David, in game, buys the drone and picks a target priority from its F10 menu, and the drone follows it.
