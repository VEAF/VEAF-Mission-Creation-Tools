# POC-AUTO-TOWER — an automatic tower that frames the human pilots in the control zones

Status: ⏸ paused — opened 2026-11-16, paused the same day (David): the idea is noted, not for now.
Revised 2026-12-07 to build on the VEAF SRS gateway; still paused.

## Origin

On 2026-11-16 a pilot suggested the LivingRadio mod for our servers (DCS user files 3351787, read in its version 0.5.0a6).
The review did not keep it, and the reasons shape this idea:

| LivingRadio, as read in its code | Why it does not fit our servers |
|---|---|
| English and Russian only; "French" is an accent on English | our servers talk French |
| The towers talk on every DCS frequency of the airfield at once, VHF included | our pilots talk on the airfield VHF; the bot would talk over them |
| Nothing knows when a human is transmitting on SRS | same: it talks over the humans |
| A calm frequency gets chatter after about 3 minutes, plus banter and gags | the frequencies would be busy all the time |
| In server mode every AI group of the map gets a voice, with no budget | heavy on missions with ranges full of targets |
| One Python process per DCS server, one `DCS-SR-ExternalAudio.exe` per transmission, and an SRS server started if none answers | one more moving part per server, and a clash with the SRS servers DCSServerBot runs |

The idea David took from it: our own tower, much narrower, that only frames what the human pilots do near an airfield.

## Revision of 2026-12-07 — the VEAF SRS gateway

On 2026-12-07 David tested in game the chain mission → DCSServerBot (plugin `srsgateway`) → VEAF SRS gateway (on docker2, over HTTPS) → SRS, on UHF, VHF and FM, and several frequencies in one message.
The gateway is [VEAF/VEAF-SRS-Gateway](https://github.com/VEAF/VEAF-SRS-Gateway) (see its `docs/API.md` and `docs/ETUDE.md`); the sending by the bot is VMCT [#1438](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1438).
David decided to build the tower on it when the lot resumes.
What changed, and why:

| # | Before (2026-11-16) | Now (2026-12-07) | Why |
|---|---|---|---|
| 1 | Piper on the server, then `DCS-SR-ExternalAudio.exe` | `veafRadio.transmitMessage` with its optional `voice` parameter, then DCSServerBot and the gateway, channel `atc` | No program to run next to the SRS server; the gateway gives the `atc` channel its own connections, so several airfields can talk at the same time. |
| 2 | The airfield VHF only | Every frequency of the airfield (UHF, VHF, FM) in one message | Tested 2026-12-07: one message on 251.0 AM + 124.0 AM + 30.0 FM is heard at the same time on each radio, in one voice. A pilot hears the tower whatever radio he set. |
| 3 | Triggers on entry points, circuit legs, lining up, takeoff, landing, leaving | Entering the airfield zone and leaving it, nothing more | An AFIS-like service is enough for a proof of concept; the circuit legs, lining up and landing come after it. |
| 4 | Phraseology to choose, pronunciation not addressed | Pronunciation is the gateway's job | The gateway will apply a "radio speech" rule (DGAC phraseology, SERA.14035), see [Pronunciation](#pronunciation). The lot only writes the messages. |
| 5 | Talking over a pilot: "listening to the SRS frequency, a later step" | Same limit, with a solution sketched | The gateway listens to the frequency (the `Gateway` flag of the SRS protocol) and waits for it to be free before transmitting. That is a future change of the gateway, not of this lot. |
| 6 | Not every frequency, because of LivingRadio | Every frequency, short messages, two per pilot | See [the tension](#tension-every-frequency-and-talking-over-the-pilots) below. |
| 7 | Where the code lives: to decide | In VMCT, mission side | Detection in Lua, transmission through `veafRadio`: the back channel to an external program disappears. |

### Tension: every frequency, and talking over the pilots

The lot turned LivingRadio down partly because it talked on the VHF over our pilots.
Talking on every frequency of the airfield makes that risk worse, as long as the gateway does not listen to the frequency.
Decision (David, 2026-12-07): every frequency all the same, with short messages, only on entering and leaving the zone.
That makes two messages per pilot, at moments when he expects them.
Listening to the frequency follows, in the gateway.

## The idea

- It talks **to the human pilots only**, in French, on every frequency of the airfield (UHF, VHF, FM) in one message.
  *(2026-11-16: on the airfield VHF only.)*
- It takes **no input from the pilots**: no voice recognition, no F10 menu. A pilot may answer on the radio; nobody listens.
- What triggers a call is **where a human is**: for the proof of concept, entering the airfield zone and leaving it.
  An entry point into the control zone, a leg of the circuit (downwind, base, final), lining up and taking off, landing and vacating come after the proof of concept.
- So it is closer to an aerodrome flight information service than to a real tower: information and instructions, never a clearance that answers a request.
- The goal is to frame the humans' movements in the control zones, not to control the AI, which taxis and takes off on its own whatever is said.

## Sketch, if it is ever built

- **Detection**: mission-side Lua in VMCT. It samples the human units every second (64 at most, cheap) and tells when one enters or leaves the zone of an airfield.
  After the proof of concept it also listens to the DCS events (engine start, takeoff, runway touch, landing).
  *(2026-11-16: injected by a server hook, without touching the `.miz` files.)*
- **Geometry**: DCS gives the runways; the runway in use comes from the wind at the airfield; the circuit legs are computed from it. The entry points are not in DCS: one data file per airfield. Only the zone of the airfield is needed for the proof of concept.
- **Voice**: `veafRadio.transmitMessage` with the `voice` parameter added by #1438, on every frequency of the airfield; DCSServerBot (plugin `srsgateway`) sends it to the VEAF SRS gateway, which speaks it on the `atc` channel.
  *(2026-11-16: a back channel over local UDP to an external program, Piper for the voice, then `DCS-SR-ExternalAudio.exe` on the machine of the SRS server. Dropped 2026-12-07.)*
- **On the air**: one queue per airfield, one call at a time, and the order of arrival gives the numbers in the circuit ("number 2, follow the Viper on final") once the circuit is handled.

## Pronunciation

The gateway will apply a "radio speech" rule taken from the DGAC phraseology (SERA.14035):

- abbreviations are spelled letter by letter, except the pronounceable ones (SEAD, JTAC…);
- the numbers of coordinates and frequencies are said digit by digit;
- 1 is said "unité", the decimal point "décimale";
- a leading zero is said.

The lot does not invent its own phraseology for numbers and abbreviations: it relies on that rule.

## Open questions, with a recommendation each

| # | Question | Recommendation |
|---|---|---|
| a | Which phraseology for the AFIS messages (entering and leaving the zone)? Pronunciation is settled by the gateway ([Pronunciation](#pronunciation)). | Start from what our pilots already say (kneeboard, VEAF phraseology if written down), not from an invented one. |
| b | Which callsign for the pilot: the unit's DCS callsign or the player's nickname? | The unit's callsign; nicknames are often unpronounceable. Depends on what our pilots announce. |
| c | Scope of the proof of concept? | One airfield (Tbilisi on the Caucasus Open Training), entering and leaving its zone only. *(2026-11-16: from lining up to vacating, no taxi at first.)* |
| d | A human controller on the airfield? | A switch per airfield to silence the automatic tower; detecting the human later. |
| e | Where does the code live? | Decided 2026-12-07: in VMCT, mission side (detection in Lua, transmission through `veafRadio`). *(2026-11-16: to decide, a new repository or an existing VEAF one.)* |

## Known limit

It will still talk over a pilot who is transmitting, since nothing tells it a human is on the frequency.
Talking on every frequency of the airfield makes it more likely (see [the tension](#tension-every-frequency-and-talking-over-the-pilots)).
Short calls at the moments the pilot expects them reduce it.
The solution sketched needs no voice recognition: the gateway listens to the frequency (the `Gateway` flag of the SRS protocol) and waits until it is free before transmitting.
That is a future change of the VEAF SRS gateway, not part of this lot.

## Out of scope

- MOOSE `FLIGHTCONTROL`: not considered (David's choice, 2026-11-16).
- LivingRadio itself: reviewed and not adopted (above).
- DCS-ATC (Iceman1991): not reviewed; may be read for ideas when the lot resumes.
- Pronunciation and listening to the frequency: in the VEAF SRS gateway, not in this lot.

## Definition of Done (of the proof of concept)

- On one airfield of one Open Training, a human entering the airfield zone hears a French message, and another one when leaving it.
- The message is heard on every frequency of the airfield (UHF, VHF, FM) at once.
- Two humans entering one after the other each get their own message, in the order they entered.
- The load on the server (the Lua detection) is measured.

*(2026-11-16 DoD: French calls on the VHF at each step of a circuit, in the right order; two humans in the circuit get their numbers; load of the Lua and of the external program measured.)*
