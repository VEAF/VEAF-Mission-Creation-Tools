# FIX-CAMPAIGN-REX-FIELD-REPORTS — two reports of Rex

Status: ✅ done

Flight check: on the Campagne server, (1) the vehicles of a garrison drive about their zone and scatter when hit, and the zone is still repaired and captured as before; (2) a dynamic slot at Abu al-Duhur, whichever aircraft, carries the campaign's waypoints and its radio presets, as a slot at an airfield blue from the start does.

Origin: Rex, 2026-11-28/29 (items 5 and 7 of his remarks). David asks him for the details below; the log of the Campagne server (2026-11-26 to 2026-11-29) holds nothing on either.

## Read (2026-11-30)

- 5: "Et les véhicules ne bougent pas après avoir été attaqués." A zone garrison is static by design; a convoy that stays planted under attack would be a defect. Which one is not known.
- 7: "Les waypoints au départ de Abu Al Duhur ne sont pas chargés ou mal chargés dans les avions (les radios aussi peut-être). C'est le premier aérodrome qu'on capture qui n'était pas bleu dès le départ." The log: Abu al-Duhur passed to coalition 2 on 2026-11-26 at 19:56 and its zone woke at 19:58; no VEAF line speaks of waypoints or radios there. The `wMsgFlightPassingWaypoint` ALERTs of the log are DCS speech noise.

## Rex's answers (2026-11-30)

- 5: it is the vehicles of an objective's garrison. "In Foothold they move all the time, it is nice." So a feature, not a defect: a zone garrison is static by design today.
- 7: at Abu al-Duhur, with a dynamic A-10C slot as well as a dynamic F-15E slot, the waypoints are missing or wrong. In the A-10C they are misplaced (Aleppo was waypoint 77); in the F-15E only waypoint B was there. He did not check the radios (he asks to check the injection). It was long after the capture, so not a timing race at the capture.

## Decided (David, 2026-11-30)

- 5: garrison vehicles wander and disperse when attacked, with a setting to choose between wandering and static.
- 7: the A-10C waypoints after about 50 are DCS's fixed base of the map's airfields, so "waypoint 77" is probably not a defect of ours; the F-15E having only waypoint B is the case to chase.

| Ticket | What |
|---|---|
| [01](tickets/01-vehicles-do-not-move-when-attacked.md) | A zone garrison's vehicles wander and disperse (✅ done) |
| [02](tickets/02-abu-al-duhur-waypoints.md) | Waypoints wrong or missing on the dynamic slots of Abu al-Duhur (✅ done: the defect was ours, found in the warehouse wiring) |
