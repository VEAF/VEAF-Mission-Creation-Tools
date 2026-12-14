# 01 — Check what SRS publishes: IFF, IDENT, DCS unit

Status: ✅ done (2026-12-14) — **SRS publishes the transponder**: tickets 17 and 18 go on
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

## Findings (2026-12-14)

Source read: `ciribob/DCS-SimpleRadioStandalone` at tag `2.4.1.0`, the version dcs.veaf.org runs (`srs_version` of the gateway's `/status`, `docs/API.md` of the gateway).

### 1. The server relays the transponder to every client: yes

- `Common/Models/Player/PlayerRadioInfoBase.cs`: a client's `RadioInfo` holds `iff`, a `Transponder`, beside `unit`, `unitId` and `radios`.
- `Common/Models/Player/Transponder.cs`, the fields as they travel (JSON, fields included):
  - `control`: 0 cockpit (read from the module), 1 overlay (set in SRS), 2 disabled (no transponder);
  - `mode1`, `mode2`, `mode3`: an integer, -1 when off; `mode3` is the code written in decimal digits (4201 is « 4201 », 400 is « 0400 »);
  - `mode4`: a boolean;
  - `status`: 0 off, 1 normal, 2 IDENT;
  - `mic`: the radio whose transmissions raise IDENT, -1 for none;
  - `expansion` is `[JsonIgnore]` and never travels.
- No member of `Transponder` carries `[JsonNetworkIgnoreSerialization]`, the attribute the server's serializer strips (`Common/Helpers/JsonNetworkPropertiesResolver.cs`, used by `NetworkMessage`): `iff` goes out with `RadioInfo`.
- `Common/Network/Server/ServerSync.cs`: on a client's `RADIO_UPDATE`, `HandleClientRadioUpdate` stores its `RadioInfo` and `SendFullRadioUpdate` multicasts a `RADIO_UPDATE` with the whole `RadioInfo` to every client, as soon as it changed (`PlayerRadioInfoBase.Equals` compares `iff`), or at least every `CLIENT_UPDATE_INTERVAL_LIMIT - 5` seconds. A `SYNC` carries every client with its `RadioInfo`; an `UPDATE` (metadata) carries none.
- The gateway's listening connection already reads these messages and keeps `RadioInfo.unit`, `unitId` and `radios` per client (`receiver.py`, `_upsert`); it ignores `iff` today.
- The server's own LotATC export (`ServerState.cs`, every 2 s) blanks the transponder of a client whose `status` is 0. The `RADIO_UPDATE` does not: the gateway must treat `status` 0 as « transponder off ».

### 2. IDENT is sent at once, and lasts 40 s at most

- `DCS-SR-Client/Network/DCS/DCSRadioSyncHandler.cs`: `ProcessRadioInfoAsync` sends a `RADIO_UPDATE` as soon as `UpdateRadioAsync` finds the state changed, `iff` included; otherwise once every 60 s (`RADIO_UPDATE_PING_INTERVAL`).
- Overlay (`control` 1): the IDENT button of the SRS overlay sets `status` 2.
- Cockpit (`control` 0): the module scripts of `Scripts/DCS-SRS/Scripts/DCS-SRS-Modules/` read the codes and the IDENT switch from the cockpit for the A-10C and A-10C II, AJS-37, C-101, F-100D, F-14 (the RIO's), F-15E, F-16C, F/A-18C, F-4, F-5E, Mirage F1, JF-17, M-2000C, SA342, UH-1H and VSN F-104C; for example `F16C.lua` sets `status = 2` on IDENT and builds `mode3` from the four code wheels.
- Mic IDENT: with `mic` set, transmitting on that radio sets `status` 2.
- The client turns IDENT back to normal after 40 s (`DCSRadioSyncHandler.cs`, « Handle IDENT only lasting for 40 seconds at most »). A module's IDENT lasts as long as its switch says, up to that cap: the real duration per module is measured in game (below).

### 3. Each client reports its DCS unit: yes, by its object id

- `RadioInfo.unit` is the aircraft type (« F-16C_50 »); `RadioInfo.unitId` is `LoGetPlayerPlaneId()` (`DCS-SimpleRadioStandalone.lua`), the runtime object id of the aircraft. A place with no aircraft (spectator, commander, JTAC) has a `unitId` above 100 000 000; the gateway already sorts them out (`_SLOT_UNIT_ID`).
- In the mission, the same runtime id is the unit object's `id_`, not `Unit.getID` (the Mission Editor's unit id). Ticket 16 sends it as `objectId` in the live table, and the bot ties the two by it, by player name when it does not match. That both ids are equal is the DCS convention (`LoGetObjectById` takes the world's object ids) but **is not measured yet**: the in-game check of ticket 17 measures it.
- A two-seater has one SRS client per seat on the same `unitId` (`SRClientBase.Seat`); SRS's LotATC export takes the front seat's transponder, the RIO's for an F-14. Ticket 17 does the same.

### 4. The DCS mission API gives no player IFF

- Searched `YoloWingPixie/dcs-world-schema` (`dcs-world-schema/` and `dcs-world-reference/latest/api/scripting.json`): no function, field or event about a transponder, IFF or squawk in the mission scripting API.
- The aircraft references (`dcs-world-reference/latest/aircraft/*.json`, e.g. F-15E, M-2000C) list IFF settings among the Mission Editor's aircraft properties: a starting value written in the mission, not what the pilot sets in flight.

### Not measured here

No SRS client with a transponder could be run from this session (no DCS with a player in it). The measure the ticket asked for, a client with mode 3 at 4201 pressing IDENT, is part of the in-game check of tickets 17 and 18: the fields above as the gateway logs them, the IDENT duration from an F-16C and from the overlay, and `unitId` against the mission's `objectId`.
