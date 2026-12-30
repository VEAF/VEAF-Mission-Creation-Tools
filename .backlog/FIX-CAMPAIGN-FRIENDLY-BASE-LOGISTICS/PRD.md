# FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS — a blue pilot on a blue rear base has no CTLD logistics

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: merged in #1450 (2026-12-08); in-game check R61 of `DCS-SESSION-TODO.md`

Origin: the Campagne server, evening of 2026-12-07, mission `Campagne_Oronte`. Rex landed at Taftanaz (blue) in a Ka-50, then a Mi-8: no CTLD logistic zone, no green smoke. Decided by David the same evening: both fixes, one PR.

## Measured (dcs.log of the Campagne server, 2026-12-07)

- 20:59:58, at mission start: Taftanaz, Aleppo, Kuweires and Abu al-Duhur are red in the `.miz`; the campaign sets them blue. `veafTransportMission` takes it for a capture: "left coalition 1, deactivated AB_Taftanaz", then "taken by coalition 2, reclassified A→B".
- Load order explains it: CTLD starts at order 50 and `initializeAllLogisticInCTLD` snapshots each airfield's class from `getCoalition()`; the campaign starts at order 240 and only then calls `Airbase.setCoalition`. The first 30 s tick reads the change and reclassifies the field A→B.
- A class-B field opens only after two continuous minutes of its side's ground units within 2 km of its logistic stand (`updateClassBLogistics`).
- Taftanaz is in the rear tonight (red holds two zones), and a rear zone wakes for an enemy only (`veafCampaign.updateDormancy`). No wake, no garrison in the world, no troops, the zone stays dark. On 5 and 6 December it was on the front ("wakes for always"), and its zone opened 2-3 minutes after the start.
- Abu al-Duhur woke ("wakes for always: 18 unit(s)" at 21:00:08) and its zone never reopened either.
- Only the airfields blue in the `.miz` (Hatay, Gaziantep, Incirlik) had their logistics.

## Abu al-Duhur, explained

Its garrison stands out of the probe's reach.
The campaign's state file on the server (`persistent.state`, read 2026-12-07 23:17 local) puts its 18 units 2.0 to 3.2 km from the airfield's reference point: the six soldiers at 3.05-3.18 km, the IRIS-T battery at 2.73-2.94 km, the four armoured vehicles at 2.01-2.12 km.
Measured by projecting the airfield's latitude and longitude (`airdrome-positions.yaml`) with the Syria transverse Mercator; an approximation, a hundred metres or so.
The probe is a 2 km sphere around the parking stand nearest the centroid of the stands, which is on the airfield itself.
A garrison is drawn anywhere in its zone's radius (`placeGarrisonGroup`, `veaf.findPointInZone`), off concrete, and its vehicles wander (FIX-CAMPAIGN-REX-FIELD-REPORTS 01): nothing keeps a unit within 2 km of the stand.
On 2026-12-05 the zone opened at 21:00:57 together with HS10 and went dark again at 21:08:27 ("the last ground unit left Abu al-Duhur"): a blue group passing through, not the garrison.

So in a campaign, holding the field with troops is the wrong test: the campaign already decides who owns the base, and the garrison is not placed to satisfy the probe.

## Decided (David, 2026-12-07)

1. A friendly player wakes his zone: a player of the zone's side on the ground in it, or coming in low and slow (a helicopter coming to load), wakes a sleeping zone of his side. A new wake reason, ranked after the enemies for `max_awake_zones`.
2. A base's logistics follow the campaign: when the campaign sets a base's owner (at load as at a capture), the logistics module takes that side as the field's home side (class A); the zone is open while the campaign says the base is that side's, with no troops required. Missions without `veafCampaign` do not change.

Settings: the brief said the `mission.yaml` campaign block; the dormancy settings actually live in the `dynamic:` block of `campaign.yaml`, defaulted in `veafCampaign.DYNAMIC_DEFAULTS` and checked by `campaign_manager/dynamic_settings.py`, with the shipped example `src/defaults/campaign-folder-persistent/campaign.yaml`. The new settings go there, next to `wake_radius`.

| Ticket | What |
|---|---|
| [01](tickets/01-a-friendly-player-wakes-his-zone.md) | A friendly player on the ground or low and slow wakes his sleeping zone |
| [02](tickets/02-logistics-follow-the-campaign.md) | The logistic zone of a campaign base follows the campaign's owner, no troops required |

## To reach the Campagne server

Rebuild `Campagne_Oronte` with the tools of this lot (the scripts go into the `.miz`), then deploy it as usual; nothing here changes the campaign's save.
