# FEAT-CAMPAIGN-OBJECTIVE-LOGISTICS — a held campaign objective without a runway gets a CTLD logistic zone

Status: ✅ done

Flight check: on the Campagne server, a blue objective without a runway shows its green circle at load; a captured one opens after two minutes of blue troops and tells blue "Logistics available at …"; a crate or troops can be loaded there.

Origin: Rex, on the Campagne server, 2026-12-07 (mission `Campagne_Oronte`): captured objectives show no green logistic zone on the F10 map.
For an airfield, FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS (#1450) made the zone follow the campaign's owner.
For an objective without a runway, no code opens any zone: `veafTransportMission` registers airdromes only, and a FARP or FOB built by players is the only other route (`veafSpawn.spawnLogistic → registerFOBAsLogistic`).

## Decided (David, 2026-12-08)

- Every campaign objective without a runway gets a CTLD logistic zone when a side holds it, the same way a recaptured airfield does.
- It opens with the class-B rule: ground troops of that side occupy the objective, with no enemy, for two continuous minutes. The clock is the one `updateClassBLogistics` uses, shared, not copied.
- The zone sits at the objective's centre, drawn green on the F10 map like the `AB_` zones.
- It closes when the side loses the objective.
- It survives a mission restart the same way airfield logistics does.

## Design

| Question | Answer | Why |
|---|---|---|
| Which objectives | A placed zone whose `airbase` is not an airdrome (no `airbase`, or a FARP / helipad) | An airdrome already has its `AB_` zone through `followCampaignOwner`; two zones on one field would make two circles and two loading points. |
| Zone name | `OBJ_<zone name>` | Same shape as `AB_<airfield>`, and the prefix says where it comes from in the log. |
| Logistic radius | The airfield one, `airbase_logistics_radius` (250 m by default) | A pilot learns one size of green circle, and a maker tunes both with one setting. 250 m is room to put a helicopter down beside the objective's centre, which may stand in a town or on a slope; wider would let a pilot load far from where the map draws the objective. |
| Probe radius | The objective's own `radius` (2 000 m when absent) | A garrison is drawn anywhere in that radius (`placeGarrisonGroup`). On 2026-12-07 Abu al-Duhur's garrison stood 2 to 3 km from the probe's centre, out of a fixed 2 km sphere: the probe must cover where the troops are put. |
| Hold | Two continuous minutes, unopposed, of the owner's ground units — `AIRBASE_OCCUPATION_SECONDS` and the same clock as class B | David's rule. An enemy-only presence, or a contest, clears the clock. |
| Once open | It stays open until the campaign says the side lost the objective (neutral or captured) | David: "closes when the side loses the objective". A class-B airfield closes as soon as its holder's troops leave; an objective does not, because its garrison goes to sleep with the zone (dormancy) and a rear objective would go dark exactly like Taftanaz on 2026-12-07. |
| At load | An objective the campaign gives a side is open for it at once, no hold | The airfield path (#1450) does the same at load. The side held it when the last mission ended, and a sleeping garrison never puts troops in the world to prove it again. |
| Load order | The state is kept even when CTLD is not ready yet; `initializeAllLogisticInCTLD` serves whatever is open once it runs | The 2026-12-07 bug came from the order: CTLD at 50, the campaign at 240. Here nothing is snapshotted from DCS, the campaign's owner is the only input, so either order gives the same zones. |
| A maker's zone covering the centre | Stays in charge, as for an airfield | Same rule as `initializeAllLogisticInCTLD`. |
| `manage_airbase_logistics: false` | No objective zone either | One switch for every zone this module opens by itself. |
| Announcements | "Logistics available at …" to the side when the hold opens it; "Logistics lost at …" to it when the campaign takes it away; silent at load | The `transport.airbase_logistics_*` texts already name the place, not the kind of place. |

Watch-out: an objective captured and not held two minutes before the mission ends opens at the next load without the hold. Accepted: the campaign recorded it as held.

| Ticket | What |
|---|---|
| [01](tickets/01-objective-logistic-zone.md) | The logistic zone of a held objective without a runway: hold, close, restart, map |

## To reach the Campagne server

Rebuild `Campagne_Oronte` with the scripts of this lot; it is rebuilt together with the raids PR, not deployed from here.
