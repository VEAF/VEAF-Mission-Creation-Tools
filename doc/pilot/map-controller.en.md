# The map for controllers and game masters

This page teaches you to control a mission from the VEAF website's map: guide aircraft, follow contacts, draw zones, leave instructions for the pilots.
It is for a controller or a game master who has never opened this map.

Everything happens in the browser, on the website's map.
DCS does not have to run on your computer, and LotATC is not used.

What the map shows to everyone (layers, coordinates, ruler, markpoints) is described in [The map on veaf.org](../mission-maker/persistent-campaign/site-map.en.md).

The map speaks French or English: pick **EN** in the top bar to get the labels this page uses.

The screenshots show a demonstration mission: the pilots, the units and the frequencies are made up.
The site is shown in French; the map itself can be switched to English ([Language](../mission-maker/persistent-campaign/site-map.en.md#language)).

## What you need {#requirements}

- **An account on the website**, with the "controller" or the "game master" role.
  A site administrator gives it, by hand or from your roles on the VEAF Discord.
- **A running DCS server**, with a mission built with VMCT.
- **A mouse.**
  A touch screen works too: a long press replaces the right click.
- **To talk to the pilots, a microphone** (see [Talking to the pilots](#radio)).

Your tools are in a **profile** of the map: **Controller** for a controller, **Game master** for a game master.
The Controller profile shows the same information as the Pilot profile: the tools and the settings at opening are what differs.

What each role can do, with its profile:

| Feature | Pilot | Controller | Game master |
|---|---|---|---|
| Real time, radar, BRAA lines | yes | yes | yes |
| Smoke, signal flares, VEAF command | yes | yes | yes |
| Choosing the side, on a server's map | no | yes | yes |
| Contact cards, control zones | no | yes | yes |
| Tactical notes, on a server's map | read | yes | yes |
| Illumination shells, artillery shelling | no | no | yes |
| Tasks, on a campaign | no | no | yes |
| Weapons in flight | their side's | their side's | all |
| Impacts, on a campaign | no | no | yes |
| Undetected enemies | no | no | yes |

## First steps {#first-steps}

### On a server {#open-server}

1. Sign in to the website.
2. Open the servers page: <https://www.veaf.org/servers>.
3. Click the satellite dish beside the server (on hover: « Carte temps réel »).
   The map opens, centred on the theatre's airfields.
4. Look at the antenna, in the top bar: it is red when the mission sends its positions.
5. Choose your side (see [Choosing your side](#side)).
6. If you are a game master, click the satellite dish of the top bar, just right of the antenna: the radar comes on.
   The browser remembers it for the next time.
   With the **Controller** profile, the radar is already on.

### On a campaign {#open-campaign}

1. Sign in to the website.
2. Open <https://www.veaf.org/campaign>, then click the campaign.

**If you are a controller**, the map opens on the **Controller** profile, with real time and the radar on: you can start working.

**If you are a game master**, the map opens on the **Game master** profile, with all your tools:

1. Click the antenna: real time comes on, and the antenna turns red.
2. Click the satellite dish, just right of it: the radar comes on.

!!! warning "Game master: do not share your screen before you open the map"
    A campaign's map shows at once the enemies nobody has detected.
    Pick **Pilot** or **Public** in the **Profile** list first, then share your screen.
    Do it again at each opening: that choice is not remembered.

### The Controller profile {#controller-profile}

When the map opens on this profile:

- real time comes on by itself, unless the campaign's server is stopped;
- the radar is on;
- the **Territory**, **Connections** and **Supply** layers are hidden, and the **Airfields** layer is shown.

You change all of it as usual, with the same buttons.
The browser remembers your layers and your radar for this profile, apart from those of the other profiles.

You can pick **Pilot** or **Public** in the **Profile** list.
The contact cards, drawing zones, writing notes and the choice of side then go away: pick **Controller** to get them back.
A controller's browser remembers the last profile picked, and the map opens on it the next time.

!!! tip "Give the map some room"
    The last button of the top bar widens the map to the whole window, under the site menu.

!!! warning "Keep the tab visible"
    Real time stops when the tab is hidden.
    To keep the map in sight while you do something else, put it in a window of its own.

## Choosing your side {#side}

On a server's map, the **Side** list, in the top bar, offers **Blue** and **Red**.
It is there with the **Controller** and **Game master** profiles.
It is on Blue each time you open the map, whatever your slot.

![The top bar of a server's map with the Controller profile: the real-time antenna, the radar dish, the side list and the profile list](../assets/img/pilot/map-controller-top-bar.png)

A pilot does not have this list: their map follows [the side of their slot](../mission-maker/persistent-campaign/site-map.en.md#map-side).

The chosen side decides what you see:

- that side's aircraft, units and ships;
- the enemies that side detects, at their [last known position](../mission-maker/persistent-campaign/site-map.en.md#ground-contacts), and the targets of the active [training zones](../mission-maker/scripts/veafCombatZone.en.md#training-mode);
- its airfields;
- its control zones and its tactical notes.

It also decides what you do: your commands run for that side.

Changing side closes the open radar sheets and clears your BRAA lines.

The human pilots of both sides always show.
A controller never sees an enemy pilot's fuel, weapons or transponder.

On a campaign's map there is no choice: it is the players' side.
If a campaign runs on the server you opened, the map moves to that side by itself, and a message says so.

## Reading the radar {#radar}

The radar draws each aircraft and each helicopter of real time:

- the **icon**, in the side's colour; an aircraft's points along the heading, a helicopter's stays upright;
- the **speed vector**, ahead of the icon, shows where the aircraft will be in 60 seconds if it keeps its heading and its speed;
- the **trail**, behind the icon, shows the last 60 seconds;
- the **data block** gives the name and the altitude, as a flight level (see [An aircraft's altitude](#flight-level)).

Hover over the aircraft: the data block also gives the ground speed, the heading, the transponder, the fuel and the weapons.
Two lines can turn red:

- the fuel, under 20%;
- the weapons, when the aircraft has fired every missile the page saw it carry.
  Hover over the line to read "Winchester: no missile left".

If two data blocks overlap, drag one away with the mouse.
You choose what the data block says (see [Choosing what the data block and the radar sheet show](#sheet-content)).

An enemy aircraft flown by the AI carries the name of its type, never its group's.

### An aircraft's radar sheet {#contact-sheet}

Click an aircraft: its radar sheet opens at the top left of the map.

![The radar on: the data blocks next to the aircraft, and the radar sheet of the clicked aircraft at the top left](../assets/img/pilot/map-controller-radar.jpg)

It gives its name, its type, its side, its altitude, its speed, its heading, then its fuel and its weapons when your view holds them.
In nautical miles, the altitude is a flight level (`FL200`): the one the pilot reads on an altimeter set to 1013.
The mission works it out from the pressure and the temperature of the day.
A mission built with an older version of VMCT does not send it: the level is then the altitude above sea level, about 300 feet off for 10 hPa.
In kilometres, the altitude is in metres above sea level.
It also gives its position from your side's bullseye.

| Button | Effect |
|---|---|
| **Follow** | the map stays centred on the aircraft. Moving the map by hand stops it |
| **Range rings** | three circles around the aircraft, at 5, 10 and 20 NM |
| **Radio: follow this pilot** | tunes your radio to the pilot's frequencies, when the radio is connected to this server |
| **Data block** | the setting of every aircraft, a hidden block, or a block of its own for this aircraft |
| the thumbtack | pins the radar sheet: it stays open when you click another aircraft |

For a pilot of your side, the radar sheet also holds a [contact card](#contact-cards), which you fill in.

### Choosing what the data block and the radar sheet show {#sheet-content}

They are two different things:

- the **data block** is the small text beside the aircraft, always on the map;
- the **radar sheet** opens when you click the aircraft.

Checkboxes choose what each one shows, for every aircraft at once.
Where they are depends on your profile:

| Profile | Where the checkboxes are |
|---|---|
| **Controller** or **Game master** | the **Radar** button of the right column, **Cards** tab: parts **Data block on the map** and **Aircraft sheet** |
| **Pilot** or **Public** | the gear wheel of the top bar, **Radar** section |

The table holds with the radar on.
With the radar off there is no Radar panel: all the checkboxes are then in the **Radar** section of the gear wheel, whatever the profile.

The checkboxes are never in both places.
Under Controller, radar on, the **Radar** section of the settings says where they are, with a link to the **Cards** tab.

**On the radar sheet**, you can hide the group, the fuel, the weapons, the bullseye and the BRAA lines.
On a contact card, you can also hide the transponder, the position, the mission, the zone, the report settings (distance, coordinates, circle) and your notes.
The name, the callsign, the type, the side, the altitude, the speed, the heading, "Not detected", the buttons, the data block's choice and the respawn question always stay.
At first, everything is ticked.

**Hiding a field does not erase it.**
A hidden field keeps its value, and saving a contact card does not touch it: the mission another controller wrote stays.
Tick the box: the value comes back.

A sheet that hides something says so at the bottom: "Some fields are hidden".
Click the line to open the checkboxes.

Your browser remembers these choices, for every campaign and every server.
The other controllers do not see them.

The **Data block** list of a radar sheet sets the data block of that aircraft only.
The radar sheet itself has no setting aircraft by aircraft.

### An aircraft's altitude {#flight-level}

The data block, the radar sheet and the **Contacts** list give the altitude as a flight level: FL100 for 10,000 feet, FL045 for 4,500 feet.
If you chose kilometres in the settings, they give it in metres.

- It is what an altimeter set to 1013 hPa (29.92) reads, with the pressure and the temperature of the day.
  A pilot with another setting reads another value.
- A mission built with an older version of VMCT does not send this measure.
  The level then comes from the altitude above sea level, so it can differ from the altimeter.
- An aircraft on the ground shows its field's altitude: FL002 at Incirlik.
- The BRAA lines and the filters never give a flight level: the altitude there is in feet, or in metres if you chose kilometres.

### The list and the filters {#filters}

The **Radar** button of the right column opens a panel with three tabs, and a fourth if you have the contact cards.

- **Contacts**: the list of aircraft.
  Search a name or a type, sort with a click on a column's title.
  A click on a line centres the map on the aircraft and opens its radar sheet.
- **Filters**: the altitude, the ground speed, the contact kind (aircraft, helicopters, ground units) and the side.
  What is outside the filter is **Faded**, or **Hidden** if you choose so.
  **Show everything** removes the filters.
- **BRAA**: the list of your lines (see [Measuring a BRAA](#braa)).
- **Cards**: what the data block and the radar sheet show (see [Choosing what the data block and the radar sheet show](#sheet-content)), and one setting for all your contact cards (see [Setting all the cards at once](#common-card-settings)).

!!! warning "A forgotten filter hides contacts"
    With **Hidden**, an aircraft outside the filter disappears from the map.
    If a contact is missing, click **Show everything** first.

### The reach of the defences {#threat-circles}

The **Threats** layer draws the reach of each air defence site your view shows.
It works with or without the radar, and it has its limits (see [Threats](../mission-maker/persistent-campaign/site-map.en.md#threats)).

### Setting up the radar {#radar-settings}

Open the gear of the top bar.
The **Radar** section is there while real time is on.

| Setting | At first | Choices |
|---|---|---|
| Speed vector | 60 s | 30, 60 or 120 s |
| Minute marks on the vector | ticked | visible with a 120 s vector |
| Trail | 60 s | none, 30, 60, 120, 180 or 300 s |
| One point every | 5 s | 1, 2, 5 or 10 s |
| Low fuel below | 20% | the threshold of the red line |
| Magnetic bearings (BRAA, bullseye) | ticked | unticked: true bearings |
| Data block at rest | name, altitude | the lines of the data block |
| Data block on hover | name, altitude, ground speed, heading, transponder, fuel, weapons | the lines of the data block under the mouse |
| Aircraft sheet | all ticked | the fields of the radar sheet |

Under Controller and Game master, radar on, the last three lines are in the **Cards** tab of the Radar panel, not here (see [Choosing what the data block and the radar sheet show](#sheet-content)).

The browser remembers these settings.

## Measuring a BRAA {#braa}

A BRAA line gives the bearing and the range from one symbol of the map to another, and it follows them as they move.

1. Switch the radar on, if it is not.
2. Put the mouse on the first symbol, for instance the aircraft you are guiding.
   A ring and a name show the symbol the line will take.
3. Hold the **Ctrl** key and the **right button** of the mouse.
4. Drag to the target symbol, then release.

On a touch screen: keep your finger pressed on the first symbol, then drag to the second.
If you let go without dragging, the map's menu opens instead.

The line shows the bearing, the range and, for a target aircraft, its altitude, in feet or metres above sea level.
When one of the two ends is on the ground, the range is given to the tenth under 10 NM; between two aircraft, it is rounded to the mile.
If the first aircraft can catch the second in less than an hour, it also gives the time it needs: "intercept in 3:20".
To a symbol on the ground, it gives the flight time to it: "arrival in 5:30".

![A BRAA line between an F-16 and a MiG-29: magnetic bearing, range, altitude and time to intercept](../assets/img/pilot/map-controller-braa.jpg)

**From where to where?**

- Between two symbols the map shows: aircraft, ground units, ships, airfields, markpoints.
- On a server's map: the tactical notes too.
- Your side's bullseye.
- On a campaign: the campaign's zones too.

A hidden symbol cannot be taken: tick its layer, or zoom in until you see it.

!!! warning "Magnetic or true: read the letter after the bearing"
    **M** means magnetic, **T** means true (**V**, *vrai*, when the map is in French).
    Bearings are magnetic at first; they turn true when the mission has no wind, because the map takes the variation from the weather.
    This also holds on a server's map, whose mission sends its weather; a mission built with an older version of VMCT does not send it, and bearings there stay **true**.
    When you read **T**, apply the theatre's variation before you give a heading to a pilot.

If an aircraft or a unit disappears, the line turns dashed with "contact lost", then goes away after a minute.
If you delete a markpoint or a note, its line goes away at once.
To delete a line yourself, use the aircraft's radar sheet or the **BRAA** tab of the Radar panel.

**The bullseye under the mouse.**
While the radar is on, the bottom bar also gives the mouse's position from your side's bullseye: "B 037/42 NM".
On a server's map, the bullseye comes from the running mission (see [below](#server-weapons-bullseye)).

## Filling in a contact card {#contact-cards}

The contact card keeps what you know of a pilot of your side: their callsign, their mission, their zone.
The other controllers read it too, so you can relieve each other.

1. With the radar on, click the pilot's aircraft.
   The **Contact card** is at the bottom of its radar sheet.
2. Pick the **Callsign**: a VEAF flight with its number, or **Free text**.
   The slot's callsign is offered at first.
3. Pick or type the **Mission**: CAP, SEAD, CAS…
4. Type the **Zone** where the pilot works.
   The field suggests the names of your [control zones](#control-zones).
5. Check the **Report distance** and the format of the **Coordinates**: they are already filled in, from the aircraft type or from [your common setting](#common-card-settings).
6. Click **Save**.

![A filled contact card: callsign Enfield 1-1, CAP mission, zone CAP Ouest and a note](../assets/img/pilot/map-controller-contact-card.jpg)

What happens next:

- On the map, the callsign replaces the pilot's DCS name, for everyone who sees the aircraft.
  The **Contacts** and **Pilots** lists keep the DCS name.
- Only controllers and game masters read the mission, the zone and the distance.
- Only you read **My notes**.
- The pilot's position shows on the contact card in the chosen format, ready to read on the radio.

**The report circle** draws a yellow dotted circle around the aircraft, at the report distance.
Ticking or unticking the box saves the contact card at once.

The values offered at first:

| Aircraft | Distance | Coordinates |
|---|---|---|
| A-10, AV-8B | 10 NM | MGRS |
| AH-64, Ka-50, Mi-24, UH-1H, Gazelle | 5 NM | MGRS |
| F-14, F-15, F-16, F/A-18, M-2000 | 20 NM | degrees, decimal minutes |
| the others | 20 NM | degrees, minutes, seconds |

### Setting all the cards at once {#common-card-settings}

Do you want 40 NM for every aircraft tonight?
Set it once.

1. With the radar on, click the **Radar** button of the right column.
2. Open the **Cards** tab.
3. In the **Reports** part, set the **Report distance**, the **Coordinates** or the **Report circle**.
   Set only what you need: the rest follows the aircraft type.

The setting applies at once to every pilot of your side, even without a saved card.
The aircraft that arrive later take it too.
To remove it, click **Back to the aircraft's own values**.

**This setting is yours.**
Your browser remembers it, for every campaign and every server.
The other controllers do not see it, and nothing changes on their map.

**Which value wins?**
For each of the three settings, the card takes the first value that exists:

1. the value set by hand on this card, shared with the other controllers;
2. your common setting;
3. the aircraft type's value, in the table above.

The card says where each value comes from: "set by hand", "common setting" or "by aircraft".
To remove a value set by hand, click the arrow beside "set by hand".
The card then takes your common setting again, and the change holds for every controller.

### When a pilot respawns or leaves {#card-respawn}

**When a pilot respawns**, the contact card asks: "Take his card back" or "Start afresh".
The first answer holds for every controller.
For your own notes, only your answer counts.
A card taken back keeps its values set by hand; the rest follows your common setting.

**When a pilot leaves**, the contact card stays in the **Pilots gone** list.
Every contact card goes away when the mission restarts.

## Identifying a pilot: mode 3 and IDENT {#ident}

The website reads each pilot's transponder in SRS.

1. Ask the pilot to set a mode 3 code, for example 4201.
2. Hover over the aircraft: the data block shows "M3 4201".
3. Ask the pilot to press IDENT.
   The icon pulses in yellow for 5 seconds at least, and the contact card shows "IDENT".

If the contact card says "Transponder: off or unknown", the pilot is not in SRS, or their transponder is off.

## Drawing a control zone {#control-zones}

A control zone is a circle or a polygon you draw: a CAP zone, a holding area, a corridor.
The radar does not have to be on.

The **Control zones** tool is at the bottom middle of the map.

**A circle:**

1. Click **Circle**.
2. Click the centre, then a point of the edge.
3. Name the zone.
4. Click **Finish**.

![The Control zones tool, at the bottom of the map, with a circle drawn and its name](../assets/img/pilot/map-controller-zones.jpg)

**A polygon:**

1. Click **Polygon**.
2. Click each corner, three at least.
3. Name the zone.
4. Click **Finish**.

The zone shows in violet, dashed, with its name.
Pilots see it too; visitors do not.
On a server's map, a pilot sees only the zones of their side.

**Changing a zone.**
Click it: the tool, at the bottom of the map, says who drew it and offers **Rename**, **Move** and **Delete**.
To move it, then click its new centre.

A page that is already open does not read the zones again by itself: ask the others to reload the page if they do not see yours.

## Talking to the pilots {#radio}

1. Click the headset, among the tools of the top bar.
   The radio panel is in French only.
2. Click **Se connecter** (connect).
3. Set up a radio, then click **Appliquer** (apply).
4. Hold the space bar to talk.

The pilot you hear gets a halo in the colour of the radio that hears him, red on the guard (see [One colour per radio](web-radio.en.md#colours)).
The headset shows only if you may use this server's radio.

The settings, the keys and the limits are in [Radio on the VEAF website](web-radio.en.md).

## Giving a command on the map {#commands}

1. Right click where you want it (a long press on a touch screen).
   The "Commands at this point" menu opens.
2. Pick the command: smoke or a signal flare, with its colour.
3. Read the answer in the menu: the mission's message or "Done", otherwise why it was refused.

![The "Commands at this point" menu: smokes, signal flares, tactical notes and VEAF command](../assets/img/pilot/map-controller-menu.jpg)

The **VEAF command** field, at the bottom of the menu, takes a marker command, as on the F10 map.

The menu does not open while the ruler or the markpoint tool is active: press Escape first.

The rights, the limits and what the pilots read in DCS are in [Acting in the mission from the map](../mission-maker/persistent-campaign/site-map.en.md#actions).

## Leaving a tactical note {#notes}

A tactical note is an instruction dropped on the map for your side's pilots.
It exists on a server's map; on a campaign, the [game master's tasks](../mission-maker/persistent-campaign/admin.en.md#game-master-tasks) take its place.

1. Right click where you want it.
2. Under **Tactical notes**, pick the kind: **Attack**, **Capture**, **Resupply**, **Defend** or **Free note**.
3. Write the text, 200 characters at most.
4. Click **Save**.
5. Read the answer: it says whether the note is on the F10 map too.

Your side's pilots read the note on the F10 map.
They read it on the website too, as long as they hold a slot on that side.
With no slot, a pilot gets the blue side's map, so they read the blue notes.
The AI does nothing with it: an "Attack" note sends nobody.

**If the answer says the note is on the website only**, the mission cannot show it: the server is stopped or must be restarted, the mission is too old, or a campaign is running.
The note is saved all the same.
It will show on the F10 map the next time a recent mission starts on this theatre, outside a campaign.

**If the answer says the note is not saved**, you opened the page while no mission was running on the server.
Leave the menu open until a mission is started, then click **Another command**: your text is still there.
Click **Save** again.

**Changing or deleting a note.**
Open the **Notes** panel, on the right: the pencil edits, the bin deletes.
Any controller of the side and any game master can do it, even on somebody else's note.
Whoever edits a note becomes its displayed author.

![The Notes panel: each note, its author, the pencil to change it and the bin to delete it](../assets/img/pilot/map-controller-notes.jpg)

Good to know:

- A note stays after a restart of the mission, until somebody deletes it.
- A note belongs to a server and a theatre.
  If the server loads a mission on another map, the note no longer shows; it comes back with its theatre.
- A side has 50 notes at most per server and per theatre.
- The other open pages get a new note within about ten seconds.

## Seeing the weapons in flight and the impacts {#weapons}

Two layers show the shots: **Weapons in flight**, on every map, and **Impacts**, on a campaign only.

- **Weapons in flight**: each missile, bomb or rocket salvo, in the shooter's colour, with a short trail.
  Real time must be on.
  A pilot and a controller see the weapons their side fired; the game master sees both sides'.
- **Impacts**, for the game master only: where each weapon came down, in the shooter's colour.
  This layer comes from the save, so it is about a minute late.
  The [Losses and impacts since](../mission-maker/persistent-campaign/site-map.en.md#losses) slider keeps only the most recent ones.

A click gives the side, the kind of weapon and the shooter; for an impact, what it hit and how long ago.

A weapon of a mod the server does not have never shows in flight, since DCS does not tell the server about its shot.
When it hits something, its impact shows under the name "Unknown weapon".

!!! warning "An enemy missile does not show"
    A pilot and a controller never see an enemy weapon, even when it is aimed at them.
    It would give away a shooter nobody has detected.

### On a server's map {#server-weapons-bullseye}

A mission without a campaign sends its weapons in flight, each side's bullseye and its weather too (see [The Weather panel](../mission-maker/persistent-campaign/site-map.en.md#panels)).

- You see your side's bullseye; the game master sees both sides'.
- A weapon fired before anyone opens the map does not show: the mission follows the shots only while someone watches.
- The mission follows 100 weapons at a time at most. A rocket salvo counts as one.
- There are no impacts.

The **Weapons in flight** layer is in the list of layers only while a weapon is flying.
No **Bullseye** layer? Either the mission was built with too old a version of VMCT and must be rebuilt, or the server runs a campaign: the bullseye is then on the campaign's map.

## More for the game master {#game-master}

### Seeing what nobody has detected {#undetected}

On a server's map, you first see the same aircraft and the same units as the chosen side.
To see the rest too:

1. Click **Customization**, right of the profile list.
2. Tick **Undetected enemy units**.

While the radar is on, an aircraft nobody has detected shows faded, and its radar sheet says "Not detected".
The box is unticked at each visit, and each time you pick a profile.

On a campaign, the **Game master** profile shows everything from the start.

With this profile, you always have in addition:

- every airfield and every airspace;
- an enemy's group name, in the radar sheet or the panel a click opens;
- on a server's map, the fuel, the weapons and the transponder of the enemy pilots.

### Seeing what the others see {#preview}

Pick **Controller**, **Pilot** or **Public** in the **Profile** list: the map shows that level's units and airfields.
It also offers only that level's tools and commands: illumination shells, artillery shelling and tasks exist with **Game master** only.
With **Pilot** and **Public**, you have no contact cards, no zone drawing, no note writing and no choice of side.
The map keeps the side you had chosen, and the top bar tells it.
The human pilots of both sides stay on the map.
With **Controller** and **Pilot**, an enemy pilot has no fuel, weapons nor transponder, as for a real pilot.
With **Public**, no pilot has them.
With **Controller** and **Pilot**, you see only the weapons in flight of the players' side, and no impact.
The preview keeps the real time, which a real visitor does not have.

### Firing and giving tasks {#fires-and-tasks}

With the **Game master** profile, the right-click menu has more entries:

- **Fires**: **Illumination shells** and **Artillery shelling**, after a confirmation;
- **Tasks**, on a campaign only: attack, capture, resupply or defence of the nearest zone, and a free task (see [The game master's tasks](../mission-maker/persistent-campaign/admin.en.md#game-master-tasks)).

To end one of your tasks, click its icon: the **Missions** panel opens on it, with **Delete** and **End and pay** (see [Ending a task from the map](../mission-maker/persistent-campaign/admin.en.md#close-from-map)).

## When something is missing {#trouble}

| What you see | Why | What to do |
|---|---|---|
| No satellite dish beside the server | the server is neither running nor paused | wait until it runs |
| No antenna in the top bar | your account has only the public view | sign in, or check your role with an administrator |
| No **Side** list | you are neither a controller nor a game master, or this is a campaign's map | ask an administrator for the role |
| No satellite dish in the top bar | real time is off | click the antenna |
| The **Cards** tab, the contact cards, the zone drawing or the **Side** list are gone, with no message | the map is on the **Pilot** or **Public** profile | pick **Controller** (or **Game master**) in the **Profile** list |
| A field is missing from the radar sheet | you hid it | click "Some fields are hidden", at the bottom of the sheet |
| No **Radar** button on the right | the radar is off | click the satellite dish of the top bar |
| "Real time: this mission sends nothing." | the mission's VEAF scripts are probably too old | tell the mission's author |
| "Real time: nothing from the mission for a few seconds." | the mission no longer sends anything | wait; check that the server is not paused |
| The common setting does not change a card | a value is set by hand on it | click the arrow beside "set by hand" |
| No contact card for an aircraft | it is an AI aircraft, or a pilot of the other side | check the chosen side |
| "This mission does not say when it started…" | the mission is too old for contact cards | tell the mission's author |
