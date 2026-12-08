# 01 — AddZone registers a name once

Status: ✅ done

## Done when

- An operation's `addTaskingOrder` on a zone already added leaves one entry in `zonesList` (`test_addTaskingOrder_does_not_register_a_registered_zone_again`).
- A zone the configuration did not add is still registered by the operation that references it (`test_addTaskingOrder_registers_a_zone_the_config_did_not_add`).
- A second zone object under a taken name is refused and the first one kept (`test_AddZone_keeps_the_first_zone_registered_under_a_name`).
- The known limitation `operation-registers-its-zones-twice` carries `fixed_in: "6.34.0"`.
- In game, on "Marteau du Golan": the mission-check inventory lists each member of OpMarteauGolan once (to check by Zip).

## Seen in game, 2026-12-07

*Marteau du Golan* (`DCS-CHECKS-M3a-Marteau-LOCAL_TEST.miz`, scripts 6.41.0+20087877), David's DCS as a local server, read through the bridge: `veafCombatZone.zonesList` — the list the mission-check inventory walks — holds 10 zones, each once: KhanArnabah, Sasa, SA6Sasa, SA11Kiswah, Kiswah, ArtiKanaker, ContreAttaque, Poussee, EWRTellHara, OpMarteauGolan.
On 2026-10-28 the four members of OpMarteauGolan (EWRTellHara, KhanArnabah, ArtiKanaker, Sasa) were listed twice. ✅
