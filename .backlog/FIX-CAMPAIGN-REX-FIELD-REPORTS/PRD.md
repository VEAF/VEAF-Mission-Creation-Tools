# FIX-CAMPAIGN-REX-FIELD-REPORTS — two reports of Rex

Status: 🧑 waiting-human

Origin: Rex, 2026-11-28/29 (items 5 and 7 of his remarks). David asks him for the details below; the log of the Campagne server (2026-11-26 to 2026-11-29) holds nothing on either.

## Read (2026-11-30)

- 5: "Et les véhicules ne bougent pas après avoir été attaqués." A zone garrison is static by design; a convoy that stays planted under attack would be a defect. Which one is not known.
- 7: "Les waypoints au départ de Abu Al Duhur ne sont pas chargés ou mal chargés dans les avions (les radios aussi peut-être). C'est le premier aérodrome qu'on capture qui n'était pas bleu dès le départ." The log: Abu al-Duhur passed to coalition 2 on 2026-11-26 at 19:56 and its zone woke at 19:58; no VEAF line speaks of waypoints or radios there. The `wMsgFlightPassingWaypoint` ALERTs of the log are DCS speech noise.

## Rex's answers (2026-11-30)

- 5: it is the vehicles of an objective's garrison. "In Foothold they move all the time, it is nice." So a feature, not a defect: a zone garrison is static by design today.
- 7: at Abu al-Duhur, with a dynamic A-10C slot as well as a dynamic F-15E slot, the waypoints are missing or wrong. In the A-10C they are misplaced (Aleppo was waypoint 77); in the F-15E only waypoint B was there. He did not check the radios (he asks to check the injection). It was long after the capture, so not a timing race at the capture.

## Waits for

Ticket 01: David's call on a moving garrison (see the ticket). Ticket 02: nothing, ready to code.

| Ticket | What |
|---|---|
| [01](tickets/01-vehicles-do-not-move-when-attacked.md) | A zone garrison's vehicles never move (🧑 design call) |
| [02](tickets/02-abu-al-duhur-waypoints.md) | Waypoints wrong or missing on the dynamic slots of Abu al-Duhur (⬜ ready) |
