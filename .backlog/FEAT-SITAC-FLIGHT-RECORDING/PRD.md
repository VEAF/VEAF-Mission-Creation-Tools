# FEAT-SITAC-FLIGHT-RECORDING — the SITAC records what it showed, to replay a flight as it was seen

Status: ⬜ ready

David, 2026-12-18, once the radio recording was switched on: « il faut faire l'enregistrement de la mission aussi », then « on a le plan avec Tacview mais pas encore l'enregistrement autonome ».
Then, on the recorder: « uniquement quand un pilote le demande ; un peu comme un magnétoscope : on le démarre et on l'arrête (ou il s'arrête tout seul 30 minutes après la déconnexion du joueur qui l'a démarré), et on peut le programmer (démarrer à telle heure, tels jours, et s'arrêter à telle heure - comme un cron) ».

Today the only full trace of a flight is the server's Tacview file (kept 14 days).
The replay planned by FEAT-RADIO-RECORDING-REPLAY (ticket 02) reads its positions there, through the Replays page of VEAF-Servers#59.
Tacview shows the truth: every unit, where it really was.
It does not show what the SITAC showed: what each side had detected, the drawings, the tasks, the cards and callsigns the controllers filled in, the weapons as seen.
That is what a controller's debrief needs.

## What is known, read on 2026-12-18, nothing measured

- The site's backend already reads the live feed of a mission from the bot (`backend/app/services/dcsbot.py`): one lease per mission, renewed while a viewer is on the page, the frame shared between viewers.
- With no viewer, no lease: the mission sends nothing (D10 of the live lots, for the mission's performance).
- The drawings, tasks, cards and callsigns live in the site's database.
- The radios of Privé 1, Privé 2 and Campagne are recorded by the SRS gateway since 2026-12-18 (30 days).

## Decisions

Proposed by the control session; each one holds unless David says otherwise.

| # | Question | Decision |
|---|---|---|
| D1 | Which servers | Those whose radios are recorded: Privé 1, Privé 2, Campagne. A setting of the site, per server; off by default. On these servers the recorder can be started; elsewhere it cannot |
| D2 | When: a video recorder, never on by itself | Only when asked (David, 2026-12-18). A member starts it and stops it from the SITAC of that server. While it runs, the site holds the lease itself, viewer or not; its cost is the one measured by the live lots |
| D2a | Automatic stop | 30 min after the member who started it left the server (the site's link between accounts and DCS players). If that member is not on the server, or not linked, the 30 min run from the start. A stop by anyone with the right ends it at once |
| D2b | Schedules | Like a cron: a server, days of the week, a start time and an end time (Paris time). Made, changed and removed from the SITAC by the same members. A schedule ends at its end time, players or not |
| D2c | Who may start, stop, schedule | A role of its own, `ROLE_SITAC_RECORDER` (David, 2026-12-18), added to `MAPPABLE_ROLES` of `discord_role_sync.py` so the admin ties it to a Discord role like the campaign and radio roles. Every start and stop is logged with who did it. Who replays stays D7 |
| D2d | What players see | While it runs, the SITAC shows a red dot « enregistrement » with who started it and since when. The players were told by the MOTD (FEAT-RADIO-RECORDING-REPLAY) |
| D3 | What | The live frame of each side and the game master's, as the bot cuts them (never a view nobody could have had), plus every change of the SITAC's own objects: drawings, tasks, cards, callsigns, with who made it and when |
| D4 | How often | Aircraft and weapons every 2 s, ground units every 10 s, the SITAC's objects at each change. Ticket 01 measures the size and may change these figures |
| D5 | Where | Compressed files on docker2, one per server and per flight, with an index in the site's database. Not the frames in the database: they would bloat its backups |
| D6 | How long | 30 days, as the radios. The Tacview files (14 days) are not this lot's |
| D7 | Who replays | Members of the site, once the mission has ended, as the radios (FEAT-RADIO-RECORDING-REPLAY D4). Each side's view and the game master's can be chosen; never live, never the public |
| D8 | The radio replay | Ticket 02 of FEAT-RADIO-RECORDING-REPLAY reads its positions from this recording when it exists, and from Tacview (VEAF-Servers#59) otherwise. A recorded flight no longer waits for #59 |
| D9 | No load on the live map | The recorder stores the frame the backend already fetched for the viewers; it fetches one itself only when nobody does. A slow disk never delays a viewer |
| D10 | A full disk | Below a free-space floor, the recorder stops writing and says so in the log, as the gateway does |

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [Measure a real evening](tickets/01-measure.md) | `VEAF/website-2026` |
| 02 | [The recorder](tickets/02-recorder.md) | `VEAF/website-2026` |
| 03 | [The replay on the SITAC](tickets/03-replay.md) | `VEAF/website-2026` |
| 04 | [Documentation](tickets/04-doc.md) | VMCT (this one) |

The site alone: no mission to rebuild, no bot to update.
