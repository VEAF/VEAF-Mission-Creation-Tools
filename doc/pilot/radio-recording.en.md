# Radio recording

On some VEAF servers, what is said on SRS is recorded.
The purpose: after a flight, replay the mission on the website map and hear the radios at the moment they spoke.
This page says what is recorded, how long it is kept, who can listen to it, and how to have your voice removed.

## On which servers {#servers}

Recording is switched on server by server.
It is off everywhere until an administrator switches it on for a server.

A server that records tells you:

- in the message shown in the DCS chat when you join the server;
- on this page.

If the server's message says nothing about recording, that server does not record.

## What is recorded {#what}

- **Each radio transmission on SRS**: your voice while you press the push-to-talk, on the frequency you transmit on.
- **With it**: the time, the frequency, your SRS name, your coalition, your aircraft type, and the mission time.
- **The missions' messages** (synthetic voice: ATIS, alerts, automatic controllers) and **the website radio** (members who talk from their browser, see [Radio on the website](web-radio.en.md)).

What is **not** recorded:

- the intercom, between the members of one crew;
- the silence between two transmissions;
- what you heard: the recording keeps what was transmitted, without the distance, the terrain or your set's radio effects.

## How long {#retention}

**30 days.** Then the recording is deleted automatically.

## Who can listen to it {#who}

- **Members with the SITAC memory role**, moments later, by going back on the website map (see [SITAC recording](sitac-recording.en.md#radio)).
- **VEAF members whose website account is linked to their pilot**, on the Replays page: in the SITAC tab, the recordings they flew in; in the Tacview tab, the zip of their flight (see [Tacview replays, with the radio](sitac-recording.en.md#tacview)).
- **Website administrators and the role « Replays : voir tous les vols »**, in every SITAC recording and every Tacview zip (see [Who can do what](sitac-recording.en.md#roles)).
- **The role « SITAC : administrer les enregistrements »**, in every SITAC recording.
- **Never live** this way: to listen live, there is the website radio, which keeps nothing.
- **Never the public**: a visitor without an account has no access.

## Having your voice removed {#removal}

You can ask for your transmissions to be deleted, without waiting for the 30 days.

1. Write to a VEAF administrator on the VEAF Discord.
2. Give your SRS name, the server, and the day or the period.
   For the website radio, your nickname on the website is enough.
3. The administrator deletes your transmissions and tells you how many were deleted.

Deletion is final: the audio and its information go together.

## For administrators {#admins}

The recording is done by the SRS gateway (repository `VEAF-SRS-Gateway`, see its README and `docs/API.md`, "enregistrement").

1. Tell the server's players first.
   Add to the welcome message of the bot's MOTD plugin, in that server's section (`config/plugins/motd.yaml`, `on_join`), a sentence such as:

   ```text
   SRS radios on this server are recorded and kept 30 days, to replay flights on the website: https://veaf.github.io/documentation/latest/en/pilot/radio-recording/
   ```

2. Only then set `record = true` in that server's `[[servers]]` block, in the gateway's configuration, and restart it.
   At start-up, its log says as a warning which servers are recorded.

SRS cannot show a message on connection: no setting of SRS 2.4.1.0 allows it.
A player who only uses SRS, without joining the DCS server, is told only by this page.

To delete a person's voice, the website calls the gateway's `POST /recordings/delete`, with their SRS name or their member id.
