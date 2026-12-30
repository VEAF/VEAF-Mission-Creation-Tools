# FEAT-SITAC-FLIGHT-RECORDING — the SITAC records what it showed, to replay a flight as it was seen

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: everything shipped 2026-12-19 except ticket 01, the measure on a real group flight

David, 2026-12-18: « il faut faire l'enregistrement de la mission aussi », then « on a le plan avec Tacview mais pas encore l'enregistrement autonome ».
Then, on the recorder: « uniquement quand un pilote le demande ; un peu comme un magnétoscope : on le démarre et on l'arrête (ou il s'arrête tout seul 30 minutes après la déconnexion du joueur qui l'a démarré), et on peut le programmer (démarrer à telle heure, tels jours, et s'arrêter à telle heure - comme un cron) ».
Then: « on ajoute un truc sympa : un enregistrement en continu, sur disons 2h flottantes, qu'on peut pérenniser avec une action sur le site, dans Discord ou dans DCS. Comme ça on peut voler tranquillement, et si tout d'un coup on se dit "mince alors qu'est-ce qui vient de se passer" on peut aller sur le site voir les 2h précédentes, et si on le souhaite enregistrer ça (ou démarrer le magnétoscope et intégrer - optionnellement - tout ou partie de ces 2h dans l'enregistrement en cours) », and the export: « exporter les enregistrements (comme tacview, un fichier SITAC + voix SRS) et les télécharger, puis les "ouvrir" pour les visualiser sur le site ».

Today the only full trace of a flight is the server's Tacview file (kept 14 days).
Tacview shows the truth: every unit, where it really was.
It does not show what the SITAC showed: what each side had detected, the drawings, the tasks, the cards and callsigns the controllers filled in.
That is what a debrief needs.

## What is known, read on 2026-12-18, nothing measured

- The site's backend already reads the live feed of a mission from the bot (`backend/app/services/dcsbot.py`): one lease per mission, renewed while a viewer is on the page, the frame shared between viewers. With no lease, the mission sends nothing.
- The drawings, tasks, cards and callsigns live in the site's database.
- The site's roles are tied to Discord roles by the admin (`MAPPABLE_ROLES` in `backend/app/services/discord_role_sync.py`).
- The radios of Privé 1, Privé 2 and Campagne are recorded by the SRS gateway since 2026-12-18, continuously, kept 30 days (FEAT-RADIO-RECORDING-REPLAY). That stays as it is (David, 2026-12-18).
- Cost, estimated and not measured: a 3 h evening of the three views would weigh about 25 MB compressed; the backend spends a few ms per frame. The real cost is the mission's, the same as a controller watching the map. Ticket 01 measures.

## Decisions

All by David on 2026-12-18 unless noted.

| # | Question | Decision |
|---|---|---|
| D1 | Which servers | A setting of the site, per server; on for Privé 1, Privé 2, Campagne at first |
| D2 | The rolling buffer | While at least one player is on the server, the SITAC records continuously and keeps the last 2 h **of recorded flight**. When nobody is left it pauses: nothing is thrown away, and it resumes at the next connection, a `gap` marking the hole (David, 2026-12-19). The site holds the lease itself, viewer or not |
| D3 | The master switch | « Désactiver l'enregistrement » on the server's SITAC stops everything on that server: buffer, recorder, schedules. Turned back on the same way. Logged with who did it |
| D4 | Save from the buffer | Keep any part of the buffer as a recording, chosen by a start and an end time on a timeline of the buffer that shows where there was flight (David, 2026-12-19). Ticket 03 adds the preview: watch the buffer in the player, then save the selection |
| D5 | The video recorder | Start and stop by hand; optionally starts with all or part of the buffer before it. Stops by itself 30 min after the member who started it left the server (the site's link between accounts and DCS players); if that member was not on the server or not linked, 30 min after the start |
| D6 | Schedules | Like a cron: days of the week, a start and an end time (Paris time), per server. A schedule ends at its end time, players or not |
| D7 | Where to act | The site first; then Discord and the DCS chat, both through one plugin of the bot: a Discord command, and a chat command that the bot already ties to the player's account. No mission code |
| D8 | Three roles, tied to Discord roles like the others | `ROLE_SITAC_RECORDER`: save from the buffer, start and stop the recorder, schedules. `ROLE_SITAC_BUFFER`: watch the rolling buffer. `ROLE_SITAC_RECORDINGS_ADMIN`: export, import, delete |
| D9 | What a replay shows | Every view (blue, red, game master), during the mission too: we fly together, in PvE, and a training is best understood seen whole. Access to the buffer is the role of D8, which David grants or removes |
| D10 | Who watches a saved recording | The rule of the Tacview Replays page (David, 2026-12-19: « un pilote sans plus de droits que ça ne doit voir que ses vols »): a member sees only the recordings where one of their aircraft flies, matched by the UCID of their linked DCS player, never by name; `ROLE_REPLAYS_ALL` (already in `MAPPABLE_ROLES`, VEAF/website-2026#330) sees them all. One reading rule for the whole Replays page, Tacview and SITAC. The three roles of D8 keep what is the SITAC's own |
| D11 | What is recorded | The live frame of each side and the game master's, as the bot cuts them, plus every change of the SITAC's own objects (drawings, tasks, cards, callsigns) with who made it and when |
| D12 | How often | Aircraft and weapons every 2 s, ground units every 10 s, the SITAC's objects at each change. Settings, not constants; ticket 01 may change them |
| D13 | Storage = export format | Control session's proposal. Compressed files on docker2, one folder per recording, with an index in the site's database. The folder holds exactly what the export holds: a version number, the frames, the object changes, and the radio of the period. Export is a zip of it; import unzips and checks it |
| D14a | The radio of the buffer | Replaying the buffer plays its radio too, read straight from the SRS gateway (kept 30 days there), without saving first (David, 2026-12-19: « c'est le but ») |
| D14 | The radio in a recording | When a recording is saved, the site copies the radio of that period from the gateway into its folder, so it outlives the gateway's 30 days |
| D15 | How long | The buffer: 2 h. A saved recording: 30 days, unless the admin role keeps it. An exported file belongs to whoever downloaded it |
| D16 | No load on the live map | The recorder stores the frame the backend already fetched for the viewers; a slow disk never delays a viewer |
| D17 | A full disk | Below a free-space floor, nothing more is written, and the log says so, as the gateway does |
| D18 | Import | Admin role only; a size limit; the content is checked before anything is stored; a file of a newer version is refused with a clear message |
| D19 | Open a file from one's PC | Anyone on the site can open an exported file in the SITAC player without importing it (David, 2026-12-18: « quid des gens qui veulent juste visualiser leur enregistrement sur leur PC ? »). The browser reads the file; nothing is sent to the site nor stored. No role: having the file is enough. Import (D18) stays for sharing a recording with every member |

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [Measure a real evening, with the recorder itself](tickets/01-measure.md) — after 02 | `VEAF/website-2026` |
| 02 | [The buffer and the recorder](tickets/02-recorder.md) | `VEAF/website-2026` |
| 03 | [The replay on the SITAC](tickets/03-replay.md) | `VEAF/website-2026` |
| 04 | [Export and import](tickets/04-export-import.md) | `VEAF/website-2026` |
| 05 | [Discord and DCS chat commands](tickets/05-commands.md) | `VEAF/DCSServerBot` |
| 06 | [Documentation](tickets/06-doc.md) | VMCT (this one) |
| 07 | [Marks in the timeline](tickets/07-marks.md) | `VEAF/website-2026`, `VEAF/DCSServerBot` |
| 08 | [Timeshift on the live map (DVR)](tickets/08-timeshift.md) | `VEAF/website-2026` |
| 09 | [Mark the shown time](tickets/09-mark-shown-time.md) | `VEAF/website-2026` |
| 10 | [Replayed radio as good as the live radio](tickets/10-replay-radio-like-live.md) | `VEAF/website-2026` |
| 11 | [Radio traffic on the timeline](tickets/11-radio-on-timeline.md) | `VEAF/website-2026` |
