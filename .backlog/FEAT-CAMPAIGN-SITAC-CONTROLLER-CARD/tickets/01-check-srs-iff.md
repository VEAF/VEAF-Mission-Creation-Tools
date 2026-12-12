# 01 — Check what SRS publishes: IFF, IDENT, DCS unit

Status: ⬜ ready
Type: spike
Repository: `VEAF/VEAF-SRS-Gateway`

## Questions

1. Does the SRS server (the version on dcs.veaf.org) send each client's transponder to the other clients: modes 1, 2, 3, 4 and the IDENT state?
2. Is the IDENT state sent when the pilot presses IDENT, in the SRS overlay and from the cockpit of a module SRS reads it from (F-16, F/A-18)? How long does it last?
3. Does each client report the DCS unit it flies (unit id, type), so the gateway can tie it to the unit the mission sends?
4. Does the DCS mission API (`Unit`, `Group`) give a player's IFF? Expected: no; write what was found.

## How

Read the SRS server and client source for the client sync messages, then connect the gateway to the server and log what one client with a transponder set sends.
A second client (David, or a session with SRS) sets mode 3 to 4201 and presses IDENT.

## Done when

The answers are written in this ticket and in the PRD, with the message fields and their values as measured.
If SRS does not publish the IFF, tickets 03 and 04 are closed 🚫 with the reason, and ticket 05 keeps working without the IDENT.
