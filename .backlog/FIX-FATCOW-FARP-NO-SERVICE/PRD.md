# FIX-FATCOW-FARP-NO-SERVICE — the FARP a Fat Cow lays down does not refuel

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: the CTLD fix merged in VEAF/CTLD#361 (2026-12-08); waits for a CTLD release, its vendoring here, and the in-game check

Found on 2026-12-06 on the VEAF Campagne server: a Fat Cow lands near Al-Safira, the scene is laid out and the log says `deployed, FARP 'CTLD_FatCow_FARP_1', 4800 kg of fuel`, but a helicopter set down on it is not served.

## Read (2026-12-06, dcs.log of the server)

- The invisible FARP exists as a DCS base: `NO ATC COMM HELIPAD + CTLD_FatCow_FARP_1` at the first deployment, `deployed` written only when the base's warehouse answers, and a `base captured` event (blue Hummer, 21:46:39) on that name.
- The `invisiblefarp.edm … invalid bounding box` error is not the cause: it also appears with no cow, on mission load. An invisible FARP has no 3D model: the fuel depot and the crew are all one sees.
- The second deployment (21:53) reuses the name `CTLD_FatCow_FARP_1`, after the first was destroyed on pack-up.
- Open causes, none measured: (1) the FARP is not blue — CTLD sets no `coalition` on `Invisible_FARP`, the shop FARP does; (2) red soldiers near the FARP (ejected pilots shown as red infantry in Al-Safira) flip it, or stop it serving — David remembers that red units within 5 to 7 km of a blue FARP stop its service, not sourced; (3) the FARP has no escort or trucks, unlike the shop FARP.

## Reopened (2026-12-07)

The lot was closed the same day on the theory that the Ka-50 radio selector (GRND CREW) was the cause. That was wrong, or at least unproven: Rex confirms he was on GRND CREW on the dynamic mission, and still got no service. The CTLD bench test of 2026-12-07 only shows that the FARP answers "copy" when the radio is set; it does not show that a wrong setting was what refused service on the server. The cause is therefore unknown again, and the three open causes above stand (the red soldiers near the FARP, the coalition, anything specific to the dynamic mission).

Next step: reproduce on the campaign mission as it runs on the server, through the DCS bridge, with a Fat Cow and ejected CSAR soldiers close by, with and without them. Each conclusion rests on a measurement taken with and without the condition.

## Measured (2026-12-07, campaign mission, DCS bridge)

The production `.miz` (`Campagne_Oronte.miz`, same SHA-256 as the server's `.orig`, `BA6DA13B…`) and the production campaign save, with the bridge prepended and one plain Ka-50 III client slot added 4.3 km west of Aleppo (no object within 200 m, nearest red unit 35.7 km). A CH-47 cow was registered with `CTLDFatCowManager:addCow` and deployed; David sat on the ground 70 m from it and asked the ground crew, selector on GRND CREW. Ejected pilots were spawned by `csar.addCsar` (red: `Infantry AK`, immortal, invisible, weapons hold), exactly as the campaign does.

| Condition | FARP coalition | Ground crew |
|---|---|---|
| no enemy | 2 (blue) from the deployment | "copy"; FARP fuel 4800 → 4388 kg, Ka-50 41 → 70 % |
| red pilots at 158 m and 326 m | 3 (contested) within 15 s | no answer |
| pilots removed | 2 again (`BASE_CAPTURED` by the fuel depot) | "copy"; FARP fuel 4388 → 4242 kg |
| one red pilot at 600 m / 1500 m / 3000 m | 3 / 3 / 2 | not asked |
| `Airbase:autoCapture(false)`, one red pilot at 600 m | stays 2 | "copy" |

Cause: hypothesis (a). An enemy ground unit within 1.5 to 3 km of the FARP makes it contested, and a contested FARP gives no service; invisibility and immortality do not stop a CSAR pilot from counting. The enemy is hidden on the campaign's F10 map, so the player sees nothing. It matches the server log of 2026-12-06: two `base captured` events on `CTLD_FatCow_FARP_1`, one by a blue Hummer, one by a red `Infantry AK`. Hypothesis (b) as written does not hold here: the FARP was blue from its deployment. The Ka-50 radio selector is not the cause.

The DCS behaviour is recorded in `known-limitations.yaml` (`enemy-ground-unit-near-a-farp-stops-its-service`).

## Scope

Two tickets: [01 — the in-game test](tickets/01-in-game-test.md), then [02 — coalition and capture](tickets/02-coalition-and-capture.md) in the CTLD repository.
