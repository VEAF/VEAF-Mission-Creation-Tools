# FIX-FATCOW-FARP-NO-SERVICE — the FARP a Fat Cow lays down does not refuel

Status: 🧑 waiting-human (reopened 2026-12-07: cause unknown, reproduction on the campaign mission under way)

Found on 2026-12-06 on the VEAF Campagne server: a Fat Cow lands near Al-Safira, the scene is laid out and the log says `deployed, FARP 'CTLD_FatCow_FARP_1', 4800 kg of fuel`, but a helicopter set down on it is not served.

## Read (2026-12-06, dcs.log of the server)

- The invisible FARP exists as a DCS base: `NO ATC COMM HELIPAD + CTLD_FatCow_FARP_1` at the first deployment, `deployed` written only when the base's warehouse answers, and a `base captured` event (blue Hummer, 21:46:39) on that name.
- The `invisiblefarp.edm … invalid bounding box` error is not the cause: it also appears with no cow, on mission load. An invisible FARP has no 3D model: the fuel depot and the crew are all one sees.
- The second deployment (21:53) reuses the name `CTLD_FatCow_FARP_1`, after the first was destroyed on pack-up.
- Open causes, none measured: (1) the FARP is not blue — CTLD sets no `coalition` on `Invisible_FARP`, the shop FARP does; (2) red soldiers near the FARP (ejected pilots shown as red infantry in Al-Safira) flip it, or stop it serving — David remembers that red units within 5 to 7 km of a blue FARP stop its service, not sourced; (3) the FARP has no escort or trucks, unlike the shop FARP.

## Reopened (2026-12-07)

The lot was closed the same day on the theory that the Ka-50 radio selector (GRND CREW) was the cause. That was wrong, or at least unproven: Rex confirms he was on GRND CREW on the dynamic mission, and still got no service. The CTLD bench test of 2026-12-07 only shows that the FARP answers "copy" when the radio is set; it does not show that a wrong setting was what refused service on the server. The cause is therefore unknown again, and the three open causes above stand (the red soldiers near the FARP, the coalition, anything specific to the dynamic mission).

Next step: reproduce on the campaign mission as it runs on the server, through the DCS bridge, with a Fat Cow and ejected CSAR soldiers close by, with and without them. Each conclusion rests on a measurement taken with and without the condition.

## Scope

Two tickets: [01 — the in-game test](tickets/01-in-game-test.md), then [02 — coalition and capture](tickets/02-coalition-and-capture.md) in the CTLD repository.
