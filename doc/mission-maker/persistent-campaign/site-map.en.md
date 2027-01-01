# The map on veaf.org (SITAC)

The VEAF website shows on a map what happens on a VEAF DCS server.
We also call it the SITAC.
You read it before take-off, during a flight on a second screen, or to follow the mission without flying.

The map comes in two forms:

| Map | Which mission | What it shows |
|---|---|---|
| **Campaign map** | a persistent campaign | the zones, the front, the convoys, the economy, read from the save; and real time, if you switch it on |
| **A server's live map** | any mission built with VMCT, campaign or not | what flies, drives and sails right now ([see below](#server-map)) |

The tools, the settings and the top bar are the same.
When a feature exists on only one of the two, this page says so.

This page describes the map from the pilot's side.
Controllers and game masters have their own how-to: [The map for controllers and game masters](../../pilot/map-controller.en.md).
The server-side setup is in [The map on the website](../PERSISTENT_CAMPAIGN.en.md#site-map).

The screenshots show a demonstration mission: the pilots, the units and the frequencies are made up.
The site is shown in French; the map itself can be switched to English ([Language](#language)).

## Opening the map {#open}

**A campaign's map:**

1. Go to <https://www.veaf.org/campaign>.
   The **Dynamic campaigns** page lists the running campaigns, with their server, their theatre and the time of the last save.
2. Click a campaign.

On the site's servers page, the map icon next to a server that runs a campaign also leads to that campaign's map.

**A server's live map:**

1. Sign in to the website.
2. Open the servers page: <https://www.veaf.org/servers>.
3. Click the satellite dish beside the server's name (on hover: « Carte temps réel »).
   It shows only when the server is running or paused.

![The servers page: the satellite dish next to Public 1 and Public 2 opens the live map, the map icon next to Campagne publique opens the campaign's map](../../assets/img/mission-maker/site-map-servers.jpg)

You need no account to open a map: a visitor gets the public view.
A signed-in account often sees more: it depends on the server and on your roles (see [What each profile sees](#profiles)).

## A server's live map {#server-map}

An Open Training, an operation, a training mission: every mission built with VMCT has this map.
It shows what happens live, and nothing else: no zones, no front, no convoys, no economy.

**What you see on it**, when you are a [pilot on this server](#who):

- every human pilot in flight, of both sides;
- the AI aircraft, the ground units and the ships of your side;
- the enemy units your side detects, by its radars, its pilots or its JTACs (see [Detected ground targets](#ground-contacts));
- every target of an active [training combat zone](../scripts/veafCombatZone.en.md#training-mode), even with no radar to detect it;
- the airfields your side holds (see [Airfields](#airfields));
- the weapons your side fired that are still flying (see [Weapons in flight](../../pilot/map-controller.en.md#weapons));
- your side's bullseye;
- the mission's weather, in the **Weather** panel, and each airfield's, in its card (see [Panels](#panels));
- the control zones and the tactical notes of your side's controllers.

Your side is the one of your slot (see [The map's side](#map-side)).

A visitor sees neither aircraft nor units.

**What differs from a campaign's map:**

- Real time switches itself on, except for a visitor, who may not use it.
- The map opens on your role's profile, not on the Public profile.
- The map follows the side of your slot (see [The map's side](#map-side)).
- The right column has only the **Pilots**, **Notes** and **Weather** (both except for a visitor), and **Marks** panels, and **Radar** when the radar is on.

An enemy pilot's fuel and weapons never show, except to a game master.

### The map's side {#map-side}

On a server's map, a pilot sees the map of the side they fly for.
The top bar says which: "Side: Blue" or "Side: Red".

| Where you are on that server | Your map |
|---|---|
| In a red slot | red |
| In a blue slot | blue |
| A spectator, or with no slot yet | blue |
| Not connected to the server | blue |
| Your DCS account is not linked to your website account | blue |

When you change slot, the map changes side within a few seconds, without reloading the page, and a message says so.
The units, the notes and the open sheets of the former side go away.

A pilot does not choose their side on the map.
A controller and a game master [do](../../pilot/map-controller.en.md#side).

If a campaign runs on the server, the map is its players' side, whatever your slot.

**To link your DCS account:**

1. Type `/linkme` on the VEAF Discord, and follow the bot's answer.
2. Sign in to the website with Discord.
3. Wait: the website makes the link by itself, within about an hour.

### Tactical notes {#map-notes}

A controller can drop a note on the map: a target to attack, a position to defend, a plain text.
The **Tactical notes** layer shows them, and the **Notes** panel lists them.
A click on a note of the list centres the map on it.
Pilots read the notes; [controllers and game masters write them](../../pilot/map-controller.en.md#notes).

If the map stays empty and a banner says "Real time: this mission sends nothing.", the mission's VEAF scripts are too old.

## Two sizes, one map {#sizes}

The map opens at the width of a site page, under the menu.
The last button of the top bar (two arrows) widens it: the map then takes the whole window under the site menu.
The same button brings it back to the page width.
The browser's Back button also goes back.

![A campaign's map at the page width, under the site menu](../../assets/img/mission-maker/site-map-page.jpg)

![The same map widened to the whole window](../../assets/img/mission-maker/site-map-fullscreen.jpg)

Both sizes have exactly the same tools and the same panels.
Switching keeps the data, the current tool and the open panel.

## The top bar {#top-bar}

![The top bar of a campaign's map](../../assets/img/mission-maker/site-map-top-bar.png)

From left to right:

- the back arrow to the list of campaigns;
- the campaign's name, its theatre and its server;
- the eye: your view level. Hover over it to read what it shows you;
- on a campaign, your side's credits and both its stocks, ground and air (and the enemy's in the game master view);
- the map tools: ruler, markpoint, settings, and the radio if you are allowed to use it;
- the **Real time** button (an antenna), for pilots, controllers and game masters (see [Real time](#realtime));
- the **Radar** button (a satellite dish), while real time is on (see [The radar](#radar));
- the **Recording** button: its red dot tells everyone a SITAC recording runs, and its panel serves the recording roles (see [SITAC recording](../../pilot/sitac-recording.en.md#panel));
- on a campaign, the save history, for the game master and the administrators;
- the data freshness;
- the language;
- the side, blue or red, on a server's map: a pilot reads it, a controller and a game master choose it;
- the profile, when your account offers several;
- the widen button.

Most buttons have only an icon: hover over it to read its name.

## Data freshness {#freshness}

This part is about a campaign's map.
On a server's live map there is no save to date: the banners of [real time](#realtime) are what matters.

The map shows the campaign's **last save**.
The mission saves about once a minute.
The page reads that save again every 30 seconds.

The freshness widget, in the top bar, gives the age of the data ("40 s ago"):

| Dot | Age of the data |
|---|---|
| green | under 2 minutes |
| orange | 2 to 5 minutes |
| red | over 5 minutes |

![The freshness widget: green, orange and red](../../assets/img/mission-maker/site-map-freshness.png)

The small ring next to it empties until the next read.
A click on the widget reads now.

An orange banner shows above the map in three cases:

- **the server is stopped**: the map shows the last save, with its date;
- **the server is paused**: nobody is online, the mission time stands still. The map resumes as soon as a player connects;
- **the data is frozen**: the last save is too old, and the banner says how old.

When a read fails, the map stays on screen with the previous data, and a banner says why.

## What the map shows {#layers}

The layers button, at the top right of the map, picks the base map and ticks the layers.

- **Base maps**: Satellite, Streets, Topographic, and Olympus when the theatre has one.
  On Olympus and Topographic, the map loads in advance the pictures around what you are looking at.
- **Layers**: the list offers only the layers that have something to show.
  So it changes with the map, the mission and your profile.

The possible layers:

| Layers | Where to read about them |
|---|---|
| Territory, Front line, Connections, Zones | [Zones](#zones) |
| Convoys, Supply | [Convoys](#convoys), and the Supply panel |
| Units, Enemy aircraft, Threats | [Units](#units), [Threats](#threats) |
| Losses | [Losses](#losses) |
| Weapons in flight | in real time: your side's, or all of them for the game master (see [Weapons in flight and impacts](../../pilot/map-controller.en.md#weapons)) |
| Impacts | on a campaign, for the game master (see [Weapons in flight and impacts](../../pilot/map-controller.en.md#weapons)) |
| Support, Players, Ejected pilots, Missions, Bullseye | [Support, players, ejected pilots](#support-players) |
| Control zones, Tactical notes | drawn by the controllers (see [Control zones](../../pilot/map-controller.en.md#control-zones) and [Tactical notes](../../pilot/map-controller.en.md#notes)) |
| Airfields | [Airfields](#airfields) |
| Airspaces | [Airspaces](#airspaces) |

The browser remembers the base map and the ticked or unticked layers, from one visit to the next.
The **Controller** profile has its own layers, remembered apart.

The zoom sets how much the markers say.
From afar, you only see the icons.
Closer, the names appear.
Up close, a player's aircraft also shows its type.

### The opacity of a layer {#opacity}

![The list of base maps and layers, with one opacity slider per layer](../../assets/img/mission-maker/site-map-layers.jpg)

Each layer has a slider at the end of its line, from 10 to 200%.
Lower it so a layer gets less in the way.
Raise it above 100% to make it denser.
The browser remembers this setting.
The base maps have no slider.

### Detected ground targets {#ground-contacts}

The rule is the same on a campaign and on a server's map.
Your side detects an enemy ground target in four ways:

| Means | Condition |
|---|---|
| Low pass | a player less than 1,500 m above the ground, within the zone's circle, or within 3 km of a vehicle of a convoy or of another group |
| Targeting pod | a player's aircraft or helicopter that has one, no farther than twice its height above the ground, 15 km at most, for 60 seconds |
| JTAC | a CTLD JTAC (drone, vehicle or soldier) within 10 km |
| Radar | an AI radar that sees the unit (AWACS, EWR, SAM, ship, aircraft) |

For a zone, the distance of the pod and of the JTAC is counted to its centre.
The first three means detect the whole zone, or the whole group, at once: a zone for an hour, a convoy or another group for 10 minutes after it was last observed.
A radar shows only the unit it sees, for as long as it sees it.

**A target nobody sees any more stays at its last known position** until that time is over, even if it has driven off since.
If your side sees it again, it goes back to its real place and gets its whole time back.
Destroyed, it leaves the map.
The game master always sees the units at their real position.

**Good to know:**

- Terrain does not count: a target behind a ridge may be detected.
- The mission does not know whether an aircraft really carries a pod, nor where it looks. It takes the pod to be there on the types that can carry one, and on those with a built-in sight: A-10C, AH-64D, AV-8B, F-14A (late) and F-14B, F-15E, F-16C, F-4E, F/A-18C, JF-17, Ka-50, Mi-24P, OH-58D, SA342L and M, Su-25T.
- On a server's map, the mission looks for targets only while somebody watches the map, or while the SITAC records. A pass made before does not count.
- On a server's map, a zone is an active [combat zone](../scripts/veafCombatZone.en.md).

### Zones {#zones}

A zone is a circle in its side's colour, with the icon of its kind: airfield, outpost, factory or depot.
Its name starts with its waypoint number, the one of the pilots' flight plan: "WP2 - Minakh".
A zone with no waypoint keeps its name alone.

A click on its icon opens a bubble: its kind, its side, its waypoint number, its garrison (units alive out of the total), its standing buildings, and a capture under way with its timer.
In the pilot view, the bubble of a reconnoitred enemy zone also says what your side knows of it, and for how many more minutes.
"Informed": the garrison is known, its composition shows line by line, but its units are not on the map (bought intel, spy team).
"Detected": each unit is on the map, where it stands (low overflight, drone, JTAC, targeting pod; see [Detected ground targets](#ground-contacts)).
An enemy unit a radar of your side sees (AWACS, EWR, SAM, ship, AI aircraft) is detected too, on its own, whatever its zone's level.
The bubble of a zone of your side always gives its composition.
For an airfield, the bubble also gives the airfield's weather, as the ATIS gives it in game:

- the wind, where it blows from, in **magnetic** degrees like the ATIS ("Wind 085°M / 15 kt (8 m/s)"), or "Wind calm";
- the QNH and the QFE, in hPa and inHg;
- the temperature, the ATIS's, brought back to sea level;
- the runway in service the ATIS recommends ("Runway in service: 27");
- the clouds, with their base in feet **above the airfield** like the ATIS ("Clouds: BKN 3000 ft AGL"), or "CAVOK".

A FARP or a town has no weather.
The mission computes these values again at each save, about once a minute.
An open bubble stays open when the map updates: its content changes, it does not close and the map does not move.
It only closes when you close it, when the zone disappears, or when you untick the zones layer.

A capture under way draws a second, dashed circle, in the colour of the side taking the zone.

### Sleeping zones {#sleeping-zones}

A zone far from the players **sleeps**: its garrison is not in the world, but it still exists.
It wakes up when an enemy comes near (see [Sleeping zones](../PERSISTENT_CAMPAIGN.en.md#dormancy)).

On the map, a sleeping zone has:

- a paler circle, with a dashed border;
- a small moon on its icon.

As soon as a zone sleeps, the layers button has one more line, with the moon: it recalls what the dashes mean.
On hover, a sleeping zone's icon shows "Zone asleep".
In the game master view, hovering an awake zone also says why it is awake: a front zone or the target of a sortie, an enemy player coming near, an enemy aircraft or vehicle coming near.

### Convoys {#convoys}

A convoy is a line from its departure zone to its arrival zone, with a truck icon.
Hovering the truck gives its side, its route and its number of vehicles.

When your view holds the convoy's vehicles (pilot, game master), the truck sits level with the lead vehicle: its real progress along the route.
Otherwise (public view, undetected enemy convoy), the truck is put two thirds of the way along the line, as a stand-in.
A reported enemy convoy is "informed": its hover says so, but its vehicles are not on the map.
A player who passes within 3 km of one of its vehicles, under 1,500 m above the ground, detects it: all its vehicles are on the map for 10 minutes after the last pass, at their [last known position](#ground-contacts).
When two convoys of the same side head for the same zone and cannot be told apart, the hover says so: "estimated position".

### Units {#units}

In the pilot and game master views, ground units have one icon per family, in their side's colour:

| Icon | Family |
|---|---|
| missile launcher on its vehicle | SAM |
| twin gun on its carriage | AAA |
| tank | heavy armour |
| pick-up | light vehicle |
| soldier | infantry |
| target | other |

![The icons of the detected enemy units around an airfield: SAM, AAA, tank, light vehicle, infantry and other](../../assets/img/mission-maker/site-map-unit-icons.jpg)

Hovering gives the family and the type, and the group for your side's units.
An enemy unit's group is never written on the map: its name would tell too much.
Only the game master reads it, in the panel a click opens, with the **Game master** profile.
The same goes for an enemy aircraft, on the map and on the radar.
An air defence unit is named as on the radio: its NATO name (« SA-11 Gadfly »), or its system's usual name (« Hawk »).
After it, smaller, come its role, its radar's NATO name and its DCS type: « launcher · Fire Dome · SA-11 Buk LN 9A310M1 ».
The same goes for a loss, for the composition of a known zone, and for a weapon's shooter or target ([where these names come from](../../developer/nato-names.en.md)).
A click opens the coordinates panel: side, family, nearest zone, and "Not detected" for an enemy unit your side has not spotted (game master view).
A campaign running an older mission may still show a generic icon (truck, shield) for some units.

### Threats {#threats}

The **Threats** layer draws a circle around the air defence sites.
For a missile, it is its maximum range at high altitude, as DCS gives it.
For a gun, it is an estimate: 3 km for all.
The circle has the colour of the site's side.
An enemy site has a circle only if your view shows the site: for a pilot, your side must have detected it.

!!! warning "No circle does not mean no threat"
    The map draws only the sites your side knows of.
    Even a known site may have no circle, until the mission has read the range of its missiles.
    A ship never has one.

### Losses {#losses}

In the pilot and game master views, the **Losses** layer shows the destroyed units: the icon of their family, grey and half transparent, where the wreck is.
The living units stay drawn above them.
The pilot sees their side's losses and the enemy losses their side knows of: those of a zone **detected** right now, and those a player of their side destroyed.
So an enemy wreck shows where the living unit would have shown: a zone that is only informed shows none.
An enemy convoy vehicle that was detected when it died, by a low pass or by a radar, leaves a wreck that shows until the end of the mission, even when an AI destroyed it.
The game master sees them all; the visitor sees none.

Hovering gives the unit's type and the word "Destroyed".
A click opens the coordinates panel, with the type, how long ago the unit was destroyed ("12 min ago") and who destroyed it (a player's name, or "by AI") when the mission knows.

A destroyed garrison unit stays grey from one evening to the next, until a delivery repairs it: it then takes its colour back.
A destroyed convoy vehicle or aircraft stays only until the end of the running mission.

The **Losses and impacts since** slider, at the bottom right of the map, keeps only the recent losses and impacts: none, 15 min, 30 min, 1 h, 2 h, 6 h, 24 h, or always.
"Always" is the default: it shows everything the save still carries, so no further back than the rules above.
A loss or an impact whose time is not known appears only at "always".
What grows too old goes away by itself, without waiting for the next save.
The slider shows as soon as your view holds a loss or an impact, even when their layer is unticked.
The browser remembers the slider's position, like the base map and the hidden layers.
The map of a copy, in the save history, has no slider: it shows all the copy's losses and impacts, aged from when the copy was written.

### Support, players, ejected pilots {#support-players}

- **Tankers and AWACS**: their icon, their racetrack, and on hover their frequency, TACAN and altitude.
  The racetrack is the one they fly now: it follows the moves of the SUPPORT module and of the players' `_move tanker` markers. Once moved, their Mission Editor route is no longer drawn; it comes back when the aircraft respawns.
- **Players in flight**: an aircraft in their side's colour, with their name, their aircraft and their altitude. The pilot who talks on the radio gets a halo with a microphone, in the colour of the radio that hears him (green for radio 1), red on the guard (see [Radio from the map](#radio)).
- **Ejected pilots**: a parachute at their position, with their name and their altitude.
- **Missions**: the icon of the mission's kind and its reward, next to the target zone.
- **Bullseye**: each side's bullseye; on a server's map, your side's, and both for the game master.

### Airfields {#airfields}

The **Airfields** layer draws the theatre's fields, with their runways.
Anyone can switch it on, visitors included.
It is off at first on a campaign, and on at first on a server's map.

What you see depends on the zoom:

- from afar, on a server's map only, an icon per field, with its name from zoom 8;
- closer (zoom 10), the runways with their numbers, and each ILS course line in cyan, 10 NM long with a tick every 2 NM;
- up close (zoom 13), the parking stands, as yellow dots.

![An airfield up close on a server's map: the runway and its numbers, the ILS axis in cyan, the legend at the bottom left](../../assets/img/mission-maker/site-map-airfields.jpg)

A click on a runway or on the field's name opens its card: elevation, length and width of the runways, frequencies, TACAN, ILS.
The card's ILS courses are in degrees **true**.
When the field is a zone of the campaign, these lines are in the zone's bubble.
On a server's map, the card also gives the field's weather, with the same lines as a campaign zone's bubble (see [Zones](#zones)): wind, QNH and QFE, temperature, runway in use, clouds.

**Which fields?**
The **Game master** profile shows them all.
The other profiles show only those of the map's side.

**On a server's map**, the colour also says which side holds the field: blue or red.
Grey means "Neutral, or side not known yet".
A legend recalls it at the bottom left.

- Until the mission has said who holds what, every field is grey, and everyone sees them all.
  This is always so for a visitor, who has no real time.
- To keep the map readable, a grey field with no runway drawn shows only from zoom 10.
  On a theatre whose runways are not drawn (Kola, Iraq, Nevada, Marianas WWII), every field shows from afar.

### Airspaces {#airspaces}

The **Airspaces** layer is off at first; anyone can switch it on, visitors included.
It draws the theatre's real airspaces: CTRs, TMAs, CTAs, ATZs (and their military MCTRs and MATZs, drawn alike), restricted (R), danger (D) and prohibited (P) areas, TRAs and TSAs.

| Zone | Drawing |
|---|---|
| CTR | green, solid line |
| ATZ | green, dotted line |
| TMA, CTA | green, long dashes, no fill |
| P (prohibited) | orange, thick line, cross hatching |
| R (restricted) | orange, solid line, single hatching |
| D (danger) | orange, dashes, light fill |
| TRA, TSA and the others | white, dashes, no fill |

- Blue and red stay for the two sides: no airspace takes them.
- A legend shows at the bottom left while the layer is on; a click on its title folds it.
- The **Game master** profile shows every airspace.
  The others show only those of your side's fields, and every R, D and P area.
  On a server's map, a visitor sees them all.
- A click in a zone gives every zone stacked at that point: name, type, class, floor and ceiling, frequencies, source.

The zones come from [openAIP](https://www.openaip.net) (CC BY-NC 4.0 licence), except in Syria, Lebanon, Jordan, Iraq and Egypt, which openAIP does not cover.
For Syria and Lebanon, the Aleppo and Latakia CTRs, the Damascus CTA and the Beirut zones are copied from the Syrian AIP (GACA, 2026) and the Lebanese AIP (2021); Jordan, Iraq and Egypt have no zone.
The Syrian military fields have no zone: no published source gives one.
The source shows at the bottom right of the map while the layer is on.

These are today's zones, not those of the mission's period.
The layer shows neither approach procedures, nor VFR entry points, nor when a restricted area is active.
The period theatres (Cold War Germany, Normandy, The Channel, Marianas 1944) have no such layer.

## Coordinates {#coordinates}

**Under the cursor.**
At the bottom middle of the map, a bar always gives the coordinates of the point under the cursor.

**Of an object.**
A click on a zone, a unit, a player's aircraft or a support aircraft opens a panel at the bottom left.
It gives:

- its coordinates, in the format chosen in the settings;
- its MGRS, when the save holds it (zones and units): the string DCS wrote, with no conversion;
- its altitude for an aircraft, or the terrain elevation for the rest, in feet and in metres (the [radar sheet](../../pilot/map-controller.en.md#flight-level) gives a flight level instead);
- the **Radio** button, in some cases (see [Radio on the website](../../pilot/web-radio.en.md#map-radio)).

A click on a line copies its value to the clipboard.

**Of any point.**
For a pilot, a controller or a game master, a click on an empty spot of the map opens "Map point".
The website then asks DCS for the exact coordinates of the point, its MGRS and the terrain elevation.
If the server does not answer, the map shows the coordinates the website computed, and says so.
A visitor's click opens nothing.

**The format.**
Three formats to choose from, in the settings:

| Format | Example |
|---|---|
| Degrees, minutes, seconds (default) | `N 36°11'23"` |
| Degrees, decimal minutes | `N 36°11.3880` |
| Decimal degrees | `N 36.189800°` |

## Tools {#tools}

One tool at a time is active.
The Escape key leaves it.

### The ruler {#ruler}

The ruler measures a route, leg by leg.

1. Click the ruler icon.
2. Click the map to drop each point.
3. Press Escape to stop dropping points: the measure stays on screen.

![The ruler: three legs on the map, with their distance, heading and flight time in the panel](../../assets/img/mission-maker/site-map-ruler.jpg)

For each leg, the ruler gives:

- the distance, in nautical miles and in kilometres (the unit of the settings comes first);
- the true bearing, in degrees, with the cardinal point;
- the flight time, at the cruise speed of the settings.

The **Total** line adds the legs up.
Bearings are **true**, not magnetic: apply the theatre's variation before you enter them in the cockpit.
The **Undo the last point** and **Clear** buttons correct the measure; the cross closes the ruler and clears the measure.

### Markpoints {#markpoints}

A markpoint is a point of your own, dropped on the map.

1. Click the pin icon.
2. Click the map: the markpoint is dropped, and the **Markpoints** panel opens.

![A markpoint dropped on the map, and the Markpoints panel with its coordinates](../../assets/img/mission-maker/site-map-markpoint.jpg)

In the panel, each markpoint has its name (which you can edit), its coordinates, a button to centre the map on it and a button to remove it.
**Remove all** removes every markpoint of the campaign, or of the server.

Your markpoints stay in **this browser**, for this campaign or this server.
Nobody else sees them, and they do not follow you to another computer.

### Settings {#settings}

The gear opens the settings:

- **Coordinates**: the coordinate format (see above);
- **Cruise speed of the ruler**: in knots, 250 by default;
- **Distances**: the unit that comes first, nautical miles (default) or kilometres. It also picks the wind speed unit that comes first: knots with nautical miles, m/s with kilometres. On the radar, an aircraft's altitude is a flight level with nautical miles, in metres with kilometres.

While real time is on, a **Radar** section is added (see [Setting up the radar](../../pilot/map-controller.en.md#radar-settings)).

The browser remembers these settings, for every map.

## Panels {#panels}

A column of buttons, right of the map, opens the panels.
One panel at a time is open; a second click on its button closes it.
In each panel, a click on a line centres the map on the object.

![The Objectives panel open: your side's zones and their garrison as a percentage](../../assets/img/mission-maker/site-map-objectives.jpg)

| Button | Panel | What it holds |
|---|---|---|
| Objectives | Objectives | each side's zones, with their garrison as a percentage and a capture under way; every column sorts |
| Missions | Missions | the missions offered: kind, target zone, reward in credits; for a game master's task, its order, and the time a defence has left; with the **Game master** profile, the **Delete** and **End and pay** buttons on their tasks |
| Campaign | Campaign: shop and orders | the players' campaign menu: credits, shop, upgrades, assault orders (pilot and above, see below) |
| Pilots | Pilots and ranking | the players in flight, the success board, then the campaign ranking |
| Ejected | Ejected pilots | the pilots waiting for a rescue, their position, and the credits their ejection cost them |
| Supply | Supply | your side's routes, factories and deliveries (pilot and game master only) |
| Marks | Markpoints | your markpoints (see above) |
| Weather | Weather | the mission's weather, as its ATIS gives it at sea level (see below) |
| Tables | Campaign tables | the zones, the players in flight and the missions, as sortable tables |
| Notes | Tactical notes | the controllers' notes, on a server's map only (see [A server's live map](#server-map)) |
| Radar | Radar | the list of contacts, the filters and the BRAA lines, while the radar is on (see [The radar](#radar)) |

On a server's map, only Pilots, Notes, Marks, Weather and Radar remain.

**The Weather panel** is open to every profile on a campaign's map.
It gives what the mission's ATIS would say at a point at sea level:

- the ground wind, where it blows from, in **magnetic** degrees ("270°M / 12 kt (6 m/s)"), or "Calm";
- the QNH, in hPa and inHg;
- the temperature at sea level;
- the clouds, with their base in feet **above sea level** ("FEW 3000 ft MSL"), or "CAVOK";
- the visibility ("10 km or more" beyond).

So the panel's clouds are MSL, and an airfield bubble's clouds are AGL: each line says its reference.
For an airfield's weather, open its zone's bubble, or its card on a server's map.
Until the mission has written its weather, the panel says "The mission gives no weather yet.".

On a server's map, the weather comes from the running mission, with the same figures as `/atis` in game:

- It takes a mission built with a recent version of VMCT.
  An older mission gives no weather: the panel says so, and an airfield's card has no weather lines.
  Rebuild the mission.
- The mission reads its weather once, when someone first opens the map.
  It never reads it again: DCS's static weather does not change.
- So DCS's dynamic weather is not followed: the map keeps the figures of that first reading.
  In game, ask the ATIS.
- It comes with real time: everyone who has it sees the weather, for every airfield shown, whatever its side.
  A visitor, who has no real time, does not.

**The ranking** orders the pilots by points; pilots with equal points share a rank.
The columns give their kills by category (planes, helos, SAM, ground, infantry, ships, buildings, deliveries) and their deaths.
A click on a pilot opens his sheet; when he is flying, the map centres on his aircraft.

**The success board** names the best pilot of each category: top pilot (points), ace, rotor hunter, Wild Weasel, tank buster, close air support, demolisher, logistician, and the survivor (fewest deaths among the pilots who scored).

## Acting in the mission from the map {#actions}

A pilot, a controller or a game master acts in the running mission from the map ([who is a pilot](#who)).
This is true on a campaign as on a server's map.
A visitor sees none of it: the top bar tells them the way in: « Join the VEAF: this campaign is kept for its members and cadets » on a private server, « Sign up on the website to see the units and act » on a public one.

**A right click on the map** (a long press on a touch screen) opens « Commandes en ce point » (Commands at this point):

| Role | Commands at the point |
|---|---|
| Pilot, controller | smoke (red, green, blue, white, orange); signal flares (red, green, white, yellow) |
| Controller, game master | also, on a server's map, with the **Controller** or **Game master** profile: tactical notes (see [Tactical notes](../../pilot/map-controller.en.md#notes)) |
| Game master | also, with the **Game master** profile: illumination shells and artillery shelling, after a confirmation; on a campaign, tasks (attack, capture, resupply or defence of the nearest zone, and a free task with its order, see [The game master's tasks](admin.en.md#game-master-tasks)) |

A field, at the bottom of the menu, takes any other VEAF marker command.
Escape or a click elsewhere on the map closes the menu.

**A click on the icon of a game master's task**, with the **Game master** profile, opens the **Missions** panel on that task.
The game master ends the task there, with or without its reward (see [Ending a task from the map](admin.en.md#close-from-map)).

**The Campaign panel**, on a campaign only, gives the players' campaign menu:

- the side's credits;
- the shop, with its prices, and the destination of each purchase that has one;
- the zone upgrades;
- the assault orders, when the players fly blue.

Each purchase asks for a confirmation, with its price.

**What happens in the mission.**
The mission runs the command as if a pilot had placed it at the same point, at your level in game:

- a pilot or a controller has the level their roles on the VEAF Discord give them on the servers, the same as in DCS (the `veaf-pilots.txt` list, exceptions included);
- without a Discord account linked to the website, they have the base level: the shop and the commands open to all, such as smoke and the signal flare;
- the game master has an administrator's level.

The rules are those of the game: a command above that level, or reserved in a persistent campaign, is refused.
The players' side reads in DCS who acted from the website: « Zip (site) : Fumigène rouge ».
The menu shows « Sending… », then says whether it is done, or why it is refused; the map is then read again.
For a purchase of the Campagne panel, or when you closed the menu, the answer shows at the bottom of the screen.
"This server must be restarted" means that DCS still runs an older version of the bot's plugin.

The server must be running.
Each user has 6 actions a minute; the mission answers within 10 seconds.
The bot's side is in the README of DCSServerBot's `campaign` plugin.

## Language {#language}

The **FR** / **EN** list of the top bar switches the map between French and English.
The browser remembers that choice.
The radio panel stays in French.

## What each profile sees {#profiles}

What the server sends you depends on who you are ([who is a pilot](#who)).

On a campaign:

| Profile | Who | What it shows |
|---|---|---|
| Public | everyone, even without an account | zones, front, territory, connections, convoys, players in flight, support, missions, ejected pilots, ranking; your side's credits and stock only |
| Pilot | a campaign pilot | also: your side's units, the **detected** enemy units, what your side knows of the enemy zones (informed or detected, composition), your side's supply, real time, the radar and your side's weapons in flight |
| Controller | "controller" role | the same as Pilot, with the [control tools](../../pilot/map-controller.en.md#controller-profile) |
| Game master | campaign "game master" role | everything: undetected enemy units, the enemy's supply and resources, why zones are awake, both sides' weapons in flight and the impacts |

On a server's map, the same profiles apply to what that map shows (see [A server's live map](#server-map)).

### Who is a pilot {#who}

The DCS server decides, as in game.
A server is **private** when it has a password; its campaign and its live map are then private too.

| Who | Private server | Public server |
|---|---|---|
| Visitor without an account | Public, and « Join the VEAF » | Public, and « Sign up on the website » |
| Signed-in account, neither cadet nor member | Public, and « Join the VEAF » | Pilot |
| Cadet, VEAF member | Pilot | Pilot |
| Controller | Controller | Controller |
| Game master | Game master | Game master |

A site administrator gives the "controller" and "game master" roles, by hand or from your roles on the VEAF Discord.
The control tools are the contact cards, the control zones, and, on a server's map, the choice of side and the tactical notes.
A controller has them with the **Controller** profile, a game master with **Controller** and **Game master**.
The old "advanced pilot" role is no longer used: being a cadet or a member is enough.

**A campaign's map opens on the Public profile**, even for a pilot.
For a game master, it opens on **Game master** and shows the undetected enemies at once: be careful if you share your screen.
A server's map opens on your role's profile.
For a controller, both open on the **Controller** profile, or on the last profile they picked in the list.
To see more, pick your profile in the **Profile** list of the top bar.
That list only shows when your role gives you more than the public view.

The profile also shows what a lower level sees: a game master can display a controller's view, a pilot's or the public one, with that level's tools and commands only.
The profile never gives more than your role: it only filters what the server sent.

The **Customization** button, right of the profile list, unticks the profile's information one by one (your side's units, detected enemy units, your side's supply…), to lighten the map.
Neither the profile nor the customization is remembered: both start over at each page load.
The one exception: a controller's browser remembers the profile they picked.

**For a game master, on a server's map**, the "Undetected enemy units" box is unticked at first.
So they first see the same aircraft and the same units as the chosen side; they tick the box to see everything.

## Real time {#realtime}

A campaign's map follows the save: an aircraft moves on it in jumps of about a minute.
Pilots, controllers and game masters have one more button in the top bar: **Real time** (an antenna).
On a server's map, and with the **Controller** profile, it comes on by itself when the page opens.
A pilot sees only what their view shows: their side, the human pilots of both sides and the detected enemy units.

Switched on, it asks the mission to send:

- the players' aircraft and the AI's, every second (on a campaign, only the enemy's AI aircraft);
- the ground units and the ships, every 3 seconds.

The antenna turns red when positions arrive.
On a campaign, a captured zone also changes colour without waiting for the next read.

Real time stops by itself when you switch it off, leave the page, or when the tab is no longer visible.
Nothing is kept from one visit to the next.
When nothing arrives from the mission for a few seconds, a banner says so.
When the server is not running, the button goes off and a banner says why.

The server side is in [Real time](../PERSISTENT_CAMPAIGN.en.md#realtime).

## The radar {#radar}

The radar turns the map into a controller's screen.
It is open to everyone who has real time, pilots included, and shows nothing more than what your view holds.

1. Switch real time on, if it is not.
2. Click the satellite dish, just right of the antenna.

Each aircraft then gets its heading, a speed vector, a trail and a data block.
A click on an aircraft opens its radar sheet.
A BRAA line gives the bearing and the range from one symbol of the map to another: aircraft, unit, airfield, markpoint…
The **Radar** panel gives the list of contacts and the filters.

The full how-to is in [Reading the radar](../../pilot/map-controller.en.md#radar) and [Measuring a BRAA](../../pilot/map-controller.en.md#braa).

**What the controller changes on your map:**

- the callsign they give you replaces your DCS name beside your aircraft;
- their control zones show in violet;
- your icon pulses in yellow when you press IDENT.

## Radio from the map {#radio}

Whoever may listen to the server's radio sees a headset among the map tools: the rule is that of the [website radio](../../pilot/web-radio.en.md#requirements).
It opens the live radio on the mission's SRS server, without leaving the map.

While the radio listens to the map's server, the pilot it hears is highlighted on the map: a pulsing halo around his aircraft, and a microphone.
The halo takes the colour of the radio that hears him (green for radio 1, see [One colour per radio](../../pilot/web-radio.en.md#colours)); it is red when he talks on the guard.
Only the frequencies tuned in the page are heard: a pilot talking on another frequency gets no halo.
The map matches the name SRS shows with the pilot's name in DCS; a pilot who set another name in SRS is not recognised.

Everything is in [Radio on the website](../../pilot/web-radio.en.md#map-radio).
