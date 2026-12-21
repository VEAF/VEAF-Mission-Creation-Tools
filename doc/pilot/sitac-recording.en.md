# SITAC recording

Since 19 December 2026, the VEAF website map (the SITAC) records what it shows.
You can go back a few minutes during the flight, mark a moment, keep a stretch, and watch it again later with the radio.
This page is for pilots, controllers and administrators.

A SITAC recording keeps what each side saw on the map, and what the game master saw.
It also keeps the control zones, notes, tasks, contact cards and callsigns the controllers filled in.
That is what a Tacview file lacks for a debriefing: Tacview shows where the aircraft really were, not what each side knew about them.

The campaign map opens in French: pick **EN** in its top bar to get the English labels this page uses; the browser remembers the choice.
The other pages named here (the Replays page, the administration) are in French only: their French labels are given, with a translation.

## The memory of the last two hours {#memory}

An administrator chooses the recorded servers, one by one.
On a recorded server, the SITAC keeps the **last two hours of flight** in memory.

- The memory runs while at least one player is on the server.
- When nobody is left on the server, it pauses: it loses nothing, and resumes at the next connection.
- A pause shows as a gap on the time bar. The player skips these gaps.
- Past two hours of flight, the oldest part is erased as the memory runs.

The memory is not kept by itself: to keep a stretch, save it (see [Keep a stretch](#keep)).
A saved stretch becomes a **recording**, kept 30 days.

The SRS radio of these servers is recorded separately, by the SRS gateway (see [Radio recording](radio-recording.en.md)).
The SITAC reads it back so that you hear it with the map.

## Who can do what {#roles}

| What you want to do | What you need |
|---|---|
| See the red « Recording » dot on the map | Nothing: everyone sees it while the recorder or a schedule runs |
| Go back on the map, watch the memory | The role « SITAC : regarder la mémoire des deux dernières heures » (watch the memory) |
| Keep a stretch, start the recorder, schedule, mark, turn recording off | The role « SITAC : enregistrer » (record) |
| Watch the recordings you flew in | Be a VEAF member, with your website account linked to your DCS pilot |
| Watch every recording | The role « Replays : voir tous les vols » (see every flight), or the administration role below |
| Download, import, delete a recording, keep it past 30 days | The role « SITAC : administrer les enregistrements » (administer the recordings) |
| Open a recording file from your PC | Nothing: having the file is enough |

The website administrators have all these rights.
The roles are given from the roles of the VEAF Discord (see [For administrators](#admins)).

Without either of these two roles, the map shows neither the time bar nor the « Recording » button.
You only see the red dot, while a recording runs.
With the « SITAC : enregistrer » role alone, you get the « Recording » button and its panel, but not the time bar.

A recording is shown to you only if one of your aircraft flies in it.
The website recognises it by the identifier of your DCS pilot (the UCID), never by the name.
If your account is not linked to your pilot yet, the Replays page tells you so.
To link it, log in to the website with Discord, then type `/linkme` on the VEAF Discord: the link is made by itself within the hour.

## Go back during the flight {#timeshift}

On the map of a recorded server, or of a campaign running on such a server, a slim time bar shows at the bottom.
It stands for the memory; its right end reads « LIVE ».
You need the memory role to see it.

To go back:

1. Click **−30 s**, or press the left arrow key.
   The map goes back 30 seconds and goes on at normal speed, slightly delayed.
   A banner shows the delay, for instance « Delayed −0:30 ».
2. To go further, click the bar, or drag its slider.
3. To return to real time, click **LIVE**.

While delayed, the bar becomes the player's: play and pause, −30 s and +30 s, speeds ×1, ×2, ×4 and ×8.
At a speed above ×1, the map catches up with live and returns to it by itself.

While delayed, everything the map shows is at the moment shown: aircraft, zones, notes, cards, radio.
Nothing live is mixed in.
You cannot change the SITAC's objects (zones, notes, contact cards) while delayed.

The radar and its tools also work while delayed, on the recorded picture: see [The map's tools](#replay-tools).

## Drop a mark {#marks}

A mark is a marker on the time bar: a short text and the name of its author.
It helps to find a moment again, for instance « merge with the MiGs » or « Zip ejected ».
You need the role « SITAC : enregistrer ».

You can drop a mark in three ways:

- **On the map**, with the **Mark** button, beside the « Recording » button.
  Live, the mark is dropped now.
  Delayed, it is dropped at the moment shown; the dialog tells you which.
- **In the DCS chat**: `-rec mark <text>`.
- **On Discord**: `/rec mark server:<server> text:<text>`.

The text holds in 80 characters.
A mark dropped now is refused while the memory is paused (nobody on the server).
A past moment of the memory can still be marked, delayed on the map or in the memory's player.
The mark is written in the server's memory, and in the recording being made if there is one.

On the time bar, hover a mark to read its text and author.
A click on a mark takes you 30 seconds before it.
The player also lists the marks under the bar.

## The replayed radio {#radio}

While delayed and in the player, the SRS radio of the period plays with the map.
You hear the radio of the side the map shows.
In the player, a list next to the profile menu offers « Blue radio » and « Red radio ».
It follows the side shown, and you can pick the other side in it.
With the game master's view, choose the radio to hear in it.
While delayed on the map, there is no such list: with the game master's view, you keep the radio of the last side shown, blue at first.

The **Recorded radio** panel sets the listening:

- **Radio effects**: filters, hiss, FM tone and the clicks at the start and end of a transmission, as in the SRS client.
- **Automatic gain**: every voice comes back to an even level.
- **Volume**.
- **Frequencies of the period**: the list of the frequencies used, the one speaking lit.

As on the live radio, the name of whoever speaks shows, and their aircraft lights up on the map.
Above ×2, the radio is muted.

Under the time bar, green marks show where there was radio.
A thin tick is a lone short message.
A band is a long message, or several messages less than 15 seconds apart.
Hover them to know how many messages, who spoke and on which frequencies.
A click takes you 2 seconds before the start.

## The « Recording » button {#panel}

The **Recording** button is in the top bar of the map.
Its dot is steady red while the memory runs, and blinking red while the recorder or a schedule records.
A click opens its panel.

With the memory role alone, the panel shows what the memory holds, and two links: « Watch the memory » and « SITAC recordings » (the SITAC tab of the Replays page).
With the role « SITAC : enregistrer », it also lets you keep a stretch, drive the recorder, schedule, and turn recording off.

### Keep a stretch {#keep}

The panel shows the memory on a bar, with the stretches of flight and the pauses.

1. Drag the **Start** and **End** handles along the bar.
   They stop on flight only, never in a pause.
   The panel shows the selection and its time of flight.
2. Click **Keep the selection**.

To keep everything, click **Keep all the memory**.

You can also pick the stretch while watching it, in the memory's player or delayed on the map:

1. Click **Mark the start** at the right moment.
2. Click **Mark the end**.
3. Click **Save the selection**.

The kept stretch becomes a recording, with the radio of the period.

### The recorder {#recorder}

The recorder records from now on, until someone stops it.

1. Click **Start**.
   To include a stretch of the memory, tick « Begin at the start of the selection ».
   If you have not moved the handles, the selection is the whole memory.
2. Click **Stop** at the end. The recording is saved.

The recorder stops by itself 30 minutes after the person who started it left their slot (went to spectators or left the server).
If that person had no slot, or if their account is not linked to their pilot, it stops 30 minutes after it started.

### Schedules {#schedules}

A schedule starts and stops recording at fixed times, like an alarm clock.
The times are Paris time.

1. Choose the days of the week.
2. Choose the start time and the end time.
   An end earlier than the start falls on the next day.
3. Give it a name if you wish, then click **Schedule**.

A schedule stops at its end time, players or not.
To stop the running one without deleting it, click **Stop until the next one**.
The bin deletes a schedule.

### Turn recording off {#switch}

**Turn recording off** stops everything on this server: the memory, the recorder and the schedules.
What was running is saved.
The **Turn recording back on** button starts everything again.

## The commands in DCS and on Discord {#commands}

The server's bot drives the recording without opening the website.
It acts in the name of your website account, with your roles.

In the DCS chat, the bot's commands start with `-`: the `/` stays reserved for the VEAF scripts.

| In the DCS chat | What it does |
|---|---|
| `-rec` | The state: recorder running or stopped, who started it and when |
| `-rec save <minutes>` | Keeps the last minutes of flight of the memory as a recording |
| `-rec start` | Starts the recorder |
| `-rec start <minutes>` | Starts the recorder, including the last minutes of flight of the memory |
| `-rec stop` | Stops the recorder; the recording is saved |
| `-rec mark <text>` | Drops a mark under your name |

The minutes count flight time, pauses left out.
`-rec save` keeps the whole memory when it holds fewer minutes than asked.
The answer comes in the chat, to you only, within a few seconds.

| On Discord | What it does |
|---|---|
| `/rec status server:<server>` | The state |
| `/rec save server:<server> minutes:<minutes>` | Keeps the last minutes of flight |
| `/rec start server:<server>` | Starts the recorder; `minutes:<minutes>` includes the last minutes of the memory |
| `/rec stop server:<server>` | Stops the recorder |
| `/rec mark server:<server> text:<text>` | Drops a mark |

The answer on Discord is visible to you only.
The bot answers in French.

The state is open to all; the other commands need the role « SITAC : enregistrer ».
If your account is not linked, the answer says so; for the commands other than the state, it also tells you how to link it.
Until 19 December 2026 these commands were named `-sitac` and `/sitac`: the old names no longer work.

## The Replays page {#replays-page}

To watch a flight again, everything is on one page of the website: **Replays**, <https://www.veaf.org/replays>.
It has three tabs:

- **Tacview**: the Tacview files of the servers, kept 14 days (see [Tacview replays, with the radio](#tacview));
- **SITAC**: the recordings of the map, kept 30 days (see [Watch a recording](#player));
- **Par mission** (by mission): both together, sorted by mission played.

The page opens on the tab you chose last time, otherwise on Tacview, otherwise on the first tab you have a right to.
The tab is in the address: a link to `?tab=sitac` opens the SITAC tab directly.
Each tab keeps its own rights; a tab you have no right to does not show.

In the **Par mission** tab, each row is a mission played on a server, with its Tacview file.
Under it, the tab shows the SITAC recordings made during that mission, and whether their radio is available.
A recording that spans two missions shows under both.
After 14 days the Tacview file is deleted: its SITAC recordings stay, sorted under the server and the day.

## Watch a recording {#player}

The recordings are in the **SITAC** tab of the Replays page: <https://www.veaf.org/replays?tab=sitac>.
The old address, <https://www.veaf.org/sitac/recordings>, still leads to this tab.
You also reach it from the « Recording » panel of the map.

The tab lists the recordings you may see, with their server, mission, length, origin (memory, recorder, schedule, import) and radio.
With the memory role, it also shows the memory of each server, with a **Revoir** (watch) button.

Click the date of a recording to open it in the player.
The player shows the map as it was, with:

- the time bar, play and pause (also with the space bar), −30 s and +30 s, speeds ×1 to ×8;
- a button to jump to the next flight, after a pause;
- the profile menu, as on the live map: **Game master** shows the game master's view, the other profiles show one side's view, chosen next to it (Blue or Red), whatever your own side;
- the marks, the radio and its ticks on the bar, as when delayed.

In a finished recording, the role « SITAC : enregistrer » lets you add a mark at the moment shown.

A recording is kept 30 days, then erased.
A pin in the list marks a recording kept beyond that.

### The map's tools {#replay-tools}

In the player and while delayed, the map keeps its live tools.
They work on the recorded picture, at the moment shown.
Nothing is sent to DCS.

- **Radar**: the radar button turns it on, with the vectors, the labels and the trails.
  After a jump on the bar, the trails are drawn again at once, even when paused.
- **Radar sheet**: click an aircraft to open its radar sheet (see [An aircraft's radar sheet](map-controller.en.md#contact-sheet)); **Follow** keeps the map centred on it, at every speed.
- **Radar panel**: the list of contacts with their bullseye position, and the BRAA tab.
  BRAA lines are drawn as live.
- **Alerts**: fuel below your threshold (20 % by default) and Winchester (no missile left) turn red.
- **Point on the map**: click an empty spot to read its coordinates (latitude and longitude, MGRS, bearing and range from the bullseye).
  The terrain elevation is not given: it is asked from DCS, and nothing is asked from DCS about a past moment.
- **Weather** and **Pilots**: they show what the mission gave at the moment shown.
- **Notes and zones**: you read them, without changing them.
- **Cards tab**: under the Controller or Game master profile, the Radar panel has its Cards tab, to choose what the data block and the radar sheet show.
  These settings stay in your browser.

Under the Controller or Game master profile, the map shows what it shows live (contact cards, zones, notes), but with no tool to change them.

## Download, import, open a file {#files}

The role « SITAC : administrer les enregistrements » adds three buttons to each row of the list:

- **Télécharger (zip)** (download): the recording's file, with its radio;
- the **pin**: keep the recording past 30 days, or let it go;
- **Supprimer** (delete).

The **Importer un enregistrement** (import a recording) button puts back on the website a zip downloaded before.
It then shows in the list, for everyone allowed to see it.
The website checks the file before keeping it, and refuses a file too large or of a newer format than its own.

To watch a zip at home, without importing it:

1. Open the SITAC tab of the Replays page, then click **Ouvrir un fichier de mon PC** (open a file from my PC).
   Without an account on the website, go straight to <https://www.veaf.org/sitac/recordings/local>.
2. Choose the `.zip` file, or drop it on the page.

Your browser reads the file itself: nothing is sent to the website, nothing is kept there.
No role is needed.

## Tacview replays, with the radio {#tacview}

The **Tacview** tab of the Replays page (<https://www.veaf.org/replays?tab=tacview>) gives the Tacview files of the servers, kept 14 days.
A member sees their own flights there and downloads their flight alone.
The role « Replays : voir tous les vols » sees every recording and downloads the whole file.

When the server's radio was recorded, and you may listen to that server's radio (see [Radio on the website](web-radio.en.md)), the download is a zip:

- the Tacview `.acmi` file;
- one MP3 audio track per side that spoke, `Radio bleus <time>.mp3` (blue) and `Radio rouges <time>.mp3` (red);
- a `LISEZ-MOI.txt` (read me) that explains how to listen to them.

In Tacview (Standard or higher):

1. Unzip the file and open the `.acmi`.
2. Open the Analysis menu, then Media 1, and choose an `.mp3` track.
   Use Media 2 for the other side.

The track lines up by itself on the time written in its name: the mission time in DCS.
Windows plays MP3 as it is: no codec pack to install.

A flight shows in the Tacview tab at the end of the mission, when the server restarts it.
It does not show when you leave the server: DCS writes the Tacview file at the end of the mission.

## For administrators {#admins}

### Record a server {#enable}

1. Open the website administration, page **Serveurs** (servers).
2. Edit the server and tick **Enregistrer la SITAC de ce serveur** (record this server's SITAC).

The server also needs its « Nom côté DCSServerBot » (name on the DCSServerBot side): the `-rec` and `/rec` commands find it by that name.
To hear the radio in the player, the SRS gateway must record this server (see [Radio recording](radio-recording.en.md#admins)).

### Give the roles {#grant-roles}

The roles are given from the roles of the VEAF Discord.

1. Open the website administration, page **Rôles Discord** (Discord roles).
2. Choose the **Rôle Discord** in the list.
3. Choose the **Rôle du site** (website role):
   - « SITAC : enregistrer (garder la mémoire, magnétoscope, programmations, désactiver) » (record);
   - « SITAC : regarder la mémoire des deux dernières heures » (watch the memory);
   - « SITAC : administrer les enregistrements (exporter, importer, supprimer) » (administer the recordings);
   - « Replays : voir tous les vols et télécharger les fichiers entiers (un membre ne voit que les siens) » (see every flight).
4. Click **Ajouter** (add).

For one person, the **Utilisateurs** (users) page gives the same roles by hand.

The three SITAC roles are independent.
To record while seeing what you keep, give both « enregistrer » and « regarder la mémoire ».
