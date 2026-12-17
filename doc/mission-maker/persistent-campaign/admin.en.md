# Administer a persistent campaign

> This page is for the person who runs the server: the save files, the reset, the bot, the website map and its roles, redeployment, and what is poorly known.
> The detail of each mechanism is in the [reference](../PERSISTENT_CAMPAIGN.en.md).

## What the server must have {#server-requirements}

- `io` and `lfs` open in the server's `MissionScripting.lua`. VEAF servers do. Without them the campaign runs but does not save, and says so once in the log.
- A save folder DCS can write to: `<Saved Games>\DCS\Missions\Saves\<campaign name>\`.
- Weather, date and time are set by the server (MizEdit preset with RealWeather), not by the mission.

## The save files {#save-files}

In the campaign's save folder (`<Saved Games>\DCS\Missions\Saves\<campaign name>\`), four files:

| File | Content |
|---|---|
| `persistent.state` and `persistent.state.b` | the state: zones, garrisons, credits, resources, intelligence |
| `persistent.scenery` and `persistent.scenery.b` | the destroyed scenery (fallen buildings and poles), written only when an object falls |

For each pair, the mission writes alternately into the two files, always the older one.
A **whole** file ends with a `-- VEAF-STATE-COMPLETE <n>` line, and a file without that line was cut.
At startup, the mission reads the most recent of the whole files, and the log says which.

If DCS is killed mid-write, the other file stays whole: the mission starts from the most recent of the two.

At a victory or a defeat, the mission also writes `persistent.result` into this folder: `campaign next --result` reads it to prepare the next mission (see [Chained missions](../PERSISTENT_CAMPAIGN.en.md#chain)).

### Back up a campaign {#backup}

Copy **all four** files.
To restore, put them side by side in this save folder: the mission picks the whole ones itself.
Always copy both files of each pair: one may be cut, and the other is then the only whole one.

### What is not restored after a restart {#not-restored}

Aircraft, helicopters and convoys under way at the moment of the stop are lost.
Zones and garrisons are not, and the price of what is lost goes back to its side's resources at the next load.
An ordnance load in progress is not saved either.

## Reset the campaign {#reset}

In game, an administrator uses F10 → Other → VEAF → Campaign → **Reset the campaign (admin)**.
The campaign starts again from its declared state at the next mission load.
A victory or a defeat does the same.

## Redeploy a modified mission {#redeploy}

With `mission_file` (a fixed file name), a redeployment simply replaces the `.miz`: the server's configuration does not have to change.

A campaign already running keeps what its save drew:

- a zone added to `campaign.yaml` takes its declared state;
- a removed zone is ignored, and the log says so;
- a garrison already drawn keeps its composition: to draw it again with new rules, a reset is needed.

The check refuses a zone added after the start as long as the `campaign-state.yaml` file in the campaign's folder exists. For a persistent campaign it keeps nothing useful: delete it, then run `campaign init` and `campaign next` again on the campaign's folder.

## Monitor {#monitor}

- **In game**: F10 → Other → VEAF → Campaign → **Self-check (admin)** shows an `OK` or `KO` line per mechanism: zones placed, save read back and written, dormancy, captures, factories, network.
- **In `dcs.log`**, search for: `[CAMPAIGN DECISION]` (each AI decision and its reason), `[CAMPAIGN SUPPLY]` (deliveries), `[CAMPAIGN STATUS]` (a status every 5 minutes), `CREDITS SUMMARY` and `ECONOMY SUMMARY` (end-of-session summaries).
  The campaign log is set by `dynamic.debug`, on by default.
- At load, the log says which save file was read.

The file is at `%USERPROFILE%\Saved Games\DCS\Logs\dcs.log`.
See [The debugging log](../PERSISTENT_CAMPAIGN.en.md#debug-log).

## The website map {#site-map}

The map <https://www.veaf.org/campaign> is fed like this:

```mermaid
flowchart LR
    M["DCS mission"] -->|"writes every minute"| F["persistent.state\n(sitac block)"]
    F -->|"read by"| B["campaign plugin\nof the DCSServerBot bot"]
    B -->|"/serverapi/campaign/..."| C["Reverse proxy\n(Caddy)"]
    C --> W["veaf.org website"]
    W -->|"every 30 s"| U["The map page"]
```

- Each save adds a `sitac` block to the state file. The bot's `campaign` plugin reads both state files and keeps the most recent whole one.
- The website refreshes the map every 30 seconds: it is as fresh as the save.
- The reverse proxy must let through to the bot, from the website's address only, `/serverapi/campaign/list`, `/serverapi/campaign/sitac` and `/serverapi/campaign/live` as GET, and `/serverapi/campaign/live/lease` as POST.
  The last two serve the game master's "Real time" button; without them the button fails and the map stays at one-minute freshness.
- `player_side` in `campaign.yaml` tells the bot and the website which side to speak of in the public view.

### The three levels and the roles {#roles}

The website derives the level from the campaign's DCS server, as in game: a campaign is **private** when its server has a password.

| Level | Who | What you see |
|---|---|---|
| Visitor | everyone; on a private campaign, an account that is neither cadet nor member | zones, front, territory, links, convoys, credits, players, support, and only the players' side resources |
| Pilot | a cadet or a member on a private campaign, any signed-in account on a public one; the controller (`ROLE_CAMPAIGN_CONTROLLER`) | in addition: the detected units and the players' side supply network, real time, the shop and the marker commands |
| Game master | `ROLE_CAMPAIGN_GAMEMASTER` | everything, including undetected enemy units and both sides' supply |

A pilot acts in the mission at the level their Discord roles give them in game: the bot reads it in the same table as `veaf-pilots.txt` (`veafpilots` plugin, exceptions included).
Without a linked Discord account, they act at the base level: the shop and the commands open to all.

`ROLE_CAMPAIGN_ADVANCED` ("advanced pilot") is **obsolete**: it gives nothing any more.
Remove it from the lines of Administration, Discord roles that still give it.

The filter is double: the bot gives units and supply only to the levels entitled to them, and the website removes again what the user's level does not allow.

**Giving a campaign role.** Either by hand (Administration, Users), or from Discord: in Administration, Discord roles, a line ties a Discord role identifier to a site role.
One Discord role can have several lines, so give several site roles: the radio role and the campaign controller role, for instance. Only the exact duplicate is refused.
Roles are set or removed at login, then every hour, from the member's roles on the VEAF Discord. A linked Discord account is required.

The `sitac` block's fields are in [The block for the web map](../PERSISTENT_CAMPAIGN.en.md#sitac), and the pilots' how-to is in [The map on the website](../PERSISTENT_CAMPAIGN.en.md#site-map).

## The save history {#save-history}

The bot keeps copies of each campaign's saves, and the site can go back to one of them.
It needs the `campaign` plugin of the VEAF fork of DCSServerBot, with a history folder set.

### What is kept {#history-copies}

Every 30 seconds, the bot checks whether `persistent.state` has changed.
When it has, the bot writes a copy into `<history folder>\<campaign>\`, with a summary: real date, mission time, each side's zones, resources, stock, credits, units, and losses since the previous copy.
A save identical to the previous one is not copied again.

The bot keeps:

| Copies | Spacing | Time covered |
|---|---|---|
| up to 10 | one every 6 minutes | one hour |
| up to 12 | one per hour | half a day |
| up to 30 | one per day | a month |

The history folder must **never** be served publicly: a save shows every unit of both sides.
At VEAF, it is a Storage Box folder outside the public CDN, which the site reads read-only.

Only `persistent.state` is copied.
The destroyed scenery (`persistent.scenery`) is not: after a restore, what has fallen stays fallen.

### The history page {#history-page}

On the site's map, the "Save history" button opens the campaign's page.
It shows the copies by tier, their summary, each one's situation map, the "before restore" copies and the restore log.

| Who | Site role | What they can do |
|---|---|---|
| Game master | `ROLE_CAMPAIGN_GAMEMASTER` | see the history, and restore when **no player** is connected |
| Campaign admin | `ROLE_CAMPAIGN_ADMIN`, or site administrator | restore **even with players**, after a warning |

The `ROLE_CAMPAIGN_ADMIN` role is given like the others, by hand or from a Discord role (see [The three levels and the roles](#roles)).

### Restore a save {#restore}

1. Pick the copy on the page, then "Restaurer cette copie".
2. Campaign admin only: tick "Prévenir les joueurs avant" and set the delay (2 minutes by default, 15 at most).
3. Confirm.

During the delay, the bot warns the players every 30 seconds: an on-screen message in DCS and an announcement on the guard frequencies through SRS; it also posts a message on Discord, once.
Then the bot:

1. keeps the current state as a "before restore" copy (the last 5 stay);
2. stops the mission;
3. writes the copy into both state files;
4. starts the mission again.

To undo a restore, restore the "before restore" copy it left.
Aircraft and convoys under way at the moment of the stop are lost, as at any restart (see [What is not restored](#not-restored)).
Each restore goes into the log: who, when, which copy, and whether it succeeded.

### The bot settings {#history-config}

In the bot's `config/plugins/campaign.yaml`, block `history`:

| Key | Role | Default |
|---|---|---|
| `directory` | folder of the copies, one sub-folder per campaign; a UNC path for a network share | none: without it, no copy and no restore |
| `guard_frequencies` | frequencies (MHz, AM) of the warning spoken through SRS | `243.0,121.5` |
| `warn_message` | the warning text; `{time}` is replaced by the time left | an English text |
| `discord_channel` | Discord channel of the warning | the server's events channel |

A network share's credential goes into the Windows credential store of the account running the bot (`cmdkey`), never into this file.
The SRS warning needs the fork's `srsgateway` plugin; without it, the bot warns in game and on Discord only.

## The game master's tasks {#game-master-tasks}

The game master posts their own tasks with an F10 marker that starts with `_task`.
They come on top of the three tasks the campaign draws by itself, and take none of their places.
They are marked on the F10 map and on the website's map, like the others, and the pilots see them in the F10 menu « Tâches » (Tasks).
Only the administrator level may post `_task`.
The website does it too, with a right click on the map (see [Acting in the mission from the map](site-map.en.md#actions)).

| Marker | What it does |
|---|---|
| `_task attack` | attack the zone nearest the marker; also `capture`, `resupply` and `defend` |
| `_task attack, zone Kutaisi` | the same on the named zone |
| `_task air` | air superiority |
| `_task intercept` | intercept the enemy raid under way; refused when no raid is on its way |
| `_task free, text Escort the convoy` | a free task, at the marker: the text is the order the pilots read |
| `_task free, group Convoy-1, text Escort it` | a free task on a group; `nearest` takes the group nearest the marker, 10 km at most |
| `_task list` | the open tasks, with their number |
| `_task close, id 3, paid` | close task #3 and pay its reward; `cancel` cancels it and pays nothing |

Two options apply to every task:

- `reward 500` replaces the default reward;
- `minutes 30` limits a defence in time.

`text` comes last: everything after it is the order, commas included.

Each kind goes on a given zone: an attack on an enemy zone, a capture on a neutral zone, a resupply or a defence on a zone of yours.
A zone that does not suit is refused, with the reason.

| Task | Done when | Default reward |
|---|---|---|
| Attack, capture, resupply, air superiority, intercept | as the campaign's tasks (see [Tasks](pilot-guide.en.md#tasks)) | 300, 300, 200, 200, 400 |
| Defence, with `minutes` | the zone is still yours when the time is up | 300 |
| Defence, without `minutes` | an enemy attack targeted the zone, then no enemy convoy targets it any more | 300 |
| Free, on an enemy group | the group is destroyed | 200 |
| Free, on a friendly group (an escort) | the game master closes it by hand: losing the group pays nothing | 200 |
| Free, at a point | the game master closes it with `_task close, id <n>, paid`, or [from the map](#close-from-map) | 200 |

The reward goes to the players' side, like the other tasks' rewards.

### Ending a task from the map {#close-from-map}

The game master also ends their tasks from the website's map, without a marker.

1. Choose the **Game master** profile.
2. Click the task's icon: the **Missions** panel opens on it.
   A task with no place, such as air superiority, has no icon: open the panel yourself.
3. Click **Delete** to cancel it and pay nothing, or **End and pay** to pay its reward.
4. Confirm.

The mission ends the task at once.
On the map, the task stays greyed until the next save, two minutes at most while the server runs.
If the server is paused or stopped, it stays greyed until it runs again.
"Maybe closed already" means that the mission refused or did not answer: wait for the next save.
If the task is still open, its buttons come back.

Only the game master's tasks have these buttons, never those the campaign draws by itself.

### What becomes of the tasks {#task-life}

A defence whose zone is lost is withdrawn, with no reward.
The marker of a task on a group follows the group when it moves more than a kilometre away.

The game master's tasks are restored after a mission restart, except an intercept, which followed a raid lost at the stop.
A defence resumes with the time it had left.
A free task whose group no longer exists at the restart becomes a task at a point, at its last position: the game master closes it by hand.
A defence with no `minutes` forgets at the restart the attack that targeted it, since that attack's convoy does not come back: it waits for the next one, or the game master closes it.

## Commands reserved to administrators {#reserved}

Some commands would be cheating in a persistent campaign: they are reserved to the administrator level, whatever their level elsewhere.
`-cas` is disabled.
A mission with security turned off (a test copy) lets everything through, except `-cas`.
The list is in [Reserved commands](../PERSISTENT_CAMPAIGN.en.md#reserved-commands).

## What is poorly known, and known limits {#limits}

- **Nothing is restored** of the aircraft and convoys under way when the server stops.
- **Do the static convoy's trucks** of a self-supplying zone show up hot in a targeting pod? To check in game.
- **Clearing wrecks on the ground** with `world.removeJunk`: to check in game.
- **The size of a save batch** (50 elements) is an estimate, not a measurement.
- **Does a destroyed scenery building** stay destroyed after a mission restart? The write is done; reading it back at resume is to check in game.
- Several DCS behaviours raise no error and still give a wrong result (a late-activated unit that answers "present", a SAM with no early-warning radar). They are gathered in [the DCS runtime traps](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/docs/agents/dcs-runtime-traps.md).

The general list is in [Still to check in game](../PERSISTENT_CAMPAIGN.en.md#to-verify).
