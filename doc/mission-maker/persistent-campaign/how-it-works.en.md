# How a persistent campaign works

> This page explains what the campaign does while you fly, mechanism by mechanism.
> It gives the principle and the defaults that matter.
> Each mechanism points to the [reference](../PERSISTENT_CAMPAIGN.en.md) for its keys.
> The defaults are the code's; they are set in the `dynamic:` block of `campaign.yaml`.

## Zones and their side {#zones}

A campaign is a network of **zones**: airfields, outposts, factories, depots.
Each zone has a side (blue, red or neutral), a garrison, and links to its neighbours.

- A zone whose garrison is destroyed becomes **neutral**. It never changes hands in one step.
- You take a neutral zone by holding the ground: ground units of a single side, with no enemy in the zone.
  The capture time is `capture_seconds` (120 s). With landed helicopters alone it is `helicopter_capture_seconds` (600 s), and the garrison stays symbolic.
- In the modern era, every drawn red garrison holds a Tor M2 or a Pantsir S1 (`garrison.point_defense`), outposts included.
- The new garrison appears at once, and a captured airfield passes to the captor's side, with its slots.
- A garrison's vehicles move about their zone from time to time, in platoons, and scatter when attacked. Infantry, air defence and buildings stay put.
- An ejected pilot is nobody's enemy: they neither hold nor contest a zone, and stop no convoy.

The detail is in [What the players see](../PERSISTENT_CAMPAIGN.en.md#players).

## Sleep and wake-up {#dormancy}

Far from the players, a zone has no unit in the world: its garrison is only a line in the save, with its losses.
This keeps the server light.
It reappears exactly as it was.

| What wakes a zone | Distance |
|---|---|
| It is near the front line, linked to a zone of another side, or targeted by a sortie | always awake (`front_depth`, 40 km) |
| An enemy player aircraft | 60 km (`wake_radius`), or its defence's range plus 20 km if that goes further |
| An enemy aircraft in flight, AI included | its air defence's range plus 20 km |
| An enemy ground group that is not a garrison | 10 km (`ground_wake_radius`) |
| A player of its own side, landed or flying low (under 300 m above the ground) and slow (under 150 km/h) | 5 km (`friendly_wake_radius`): a helicopter coming to load finds its base guarded |

A zone goes back to sleep when nobody has come for 10 minutes (`sleep_seconds`), except near the front.
At most 12 rear zones are awake at once (`max_awake_zones`).
Only one zone wakes at each 10-second beat, and its garrison arrives group by group: never a launcher separated from its radar.

See [Sleeping zones](../PERSISTENT_CAMPAIGN.en.md#dormancy).

## The AI and the moving front {#front}

The red side plays alone (set by `attacks`):

- **Counter-attacks.** Every 15 minutes (`attack_seconds`), an assault convoy leaves against the weakest enemy zone bordering the side. It drives at 55 km/h (`assault_speed`) and the other side is warned at once, with its axis on the map.
- **As many convoys as players able to stop them.** One convoy per 4 players armed for air-to-ground (`players_per_convoy`), at most 3 (`max_convoys`). A fighter armed for air-to-air only does not count.
- **It aims where nobody defends.** A zone is defended when one of those players is within 30 km of its centre.
- **It takes neutral zones by helicopter**, and resupplies its damaged zones by helicopter every 10 minutes (`supply_seconds`).
- **It remembers its failures.** After two helicopters or convoys fail in a row toward the same zone, it sends nothing there for an hour.

With `attacks: [red, blue]`, the players' assault convoys leave on their own too, and a task asks to escort them: see [Friendly assaults](../PERSISTENT_CAMPAIGN.en.md#friendly-assaults).
A convoy under attack that calls for support and a JTAC drone that joins an attack are described in [Events](../PERSISTENT_CAMPAIGN.en.md#events).

See [A front that moves on its own](../PERSISTENT_CAMPAIGN.en.md#front).

## The economy: resources, factories, credits {#economy}

Each side has **two stocks**.
The ground stock pays for what the AI commits on the ground: convoys, garrisons, reinforcements.
The air stock pays for everything that flies: CAP, strikes, raids, helicopters.

- **Factories** fill the stock as long as their buildings stand (`factory.per_hour`, 180 per hour, plus a small background production of 60 per hour).
- **Destroying a factory** therefore reduces what the enemy can commit on the ground.
- **Airbases** fill the air stock: 120 points an hour each (`air.per_base_per_hour`). Taking or destroying an enemy base reduces what it can fly; short of aircraft, it concentrates its defence on a single base. The detail is in [The air stock](../PERSISTENT_CAMPAIGN.en.md#air-stock).
- **Damaged zones** are restored at their side's expense: see [Resupply and rebuilding](supply.en.md).

The **pilots** have a **credit** account for the whole coalition, saved with the campaign: 500 at the start (`economy.start_credits`).
They earn credits by destroying units, taking zones, delivering, completing tasks.
They spend them in the shop.
Default gains are Foothold's: a ground unit 10, a SAM 30, an aircraft 50, a building 100, a zone taken 200, a delivery 100.
Half of a victory's gain is acquired only on landing at a friendly airfield, FARP or carrier (`economy.landing_share`).

The shop, tasks and "My earnings" are described in the [Pilot guide](pilot-guide.en.md).
The full tables are in [Credits and shop](../PERSISTENT_CAMPAIGN.en.md#shop) and [The AI's resources](../PERSISTENT_CAMPAIGN.en.md#resources).

## Enemy air {#air}

- **The CAP follows our fighters.** It counts the airborne players carrying a radar-guided air-to-air missile: one CAP per player (`air.cap_per_players`), a MiG-29S with R-77 by default. Helicopters and attack aircraft (A-10, Su-25, AV-8B) do not count: if they are alone in the air, no CAP takes off.
- **It places itself facing our fighters**, over the first front zone that is not under our SAMs. Its circle stops 15 km short of their range: it does not throw itself into our defences.
- **Helicopters and A-10s are rarely targeted**: a 25% draw (`air.cap_helicopter_chance`), made once per aircraft.
- **Light sweeps.** When no fighter is airborne, a light aircraft may leave (20% chance per minute, `air.sweep_chance`).
- **Strikes.** Every 15 minutes (`air.strike_seconds`), a CAS or SEAD strike, alternating, on a zone bordering enemy territory. CAS leaves aside a zone covered by a defence of 15 km range or more: that is SEAD's job.
- **Bomber raids.** Every hour (`bombers.seconds`), a combined raid targets first one of our factories or depots with a building still standing, else our zone with the most units, from a base more than 80 km away. Everything takes off from the runway. The SEAD leaves first and fires all its anti-radiation missiles in one salvo, the bomber follows 30 seconds behind, then leaves by the way it came. That is the players' interception window.
- **Escort** is bought in the shop: two fighters for your own group.

Everything takes off from an enemy airfield, never from nowhere: a pilot can intercept it on the ground or at take-off.
See [Enemy air](../PERSISTENT_CAMPAIGN.en.md#air) and [Strategic bombers](../PERSISTENT_CAMPAIGN.en.md#bombers).

## AWACS and tankers {#support}

A persistent campaign keeps an AWACS and two tankers, a boom and a basket.
The `veafSupport` module places them by itself:

- **As soon as a threat reaches their orbit, they leave**, at once and with margin.
- **They come closer only after 30 minutes of calm**, and in small steps.
- **The AWACS stays at least 100 km from every enemy zone**, even one guarded by MANPADS alone.
- Their F10 marks follow the orbit, and each move is announced to their side.
- Bought back in the shop or put back in place, an aircraft leaves from its original orbit and places itself again at once.

See [AWACS and tankers](../PERSISTENT_CAMPAIGN.en.md#support).

## Air defence {#air-defence}

Both sides' SAMs run under Skynet: a red site shuts down under an anti-radiation missile, then lights up again.
Long-range SAMs are rare (two per side at most, by default), and the CAP and strikes steer around them.
See [SAM sites under Skynet](../PERSISTENT_CAMPAIGN.en.md#skynet).

## Intelligence {#intel}

An enemy zone's garrison is **unknown** ("unknown force" on the map) until it is reconnoitred for an hour: by an overflight under 1,500 m above ground, by a bought JTAC drone or intel, or by the "Spy" team dropped within 5 km.
An overflight within 3 km of an enemy convoy, under 1,500 m above ground, **detects** it for 10 minutes: its vehicles are on the website map, and the "Tasks" menu details them.
See [Intelligence](../PERSISTENT_CAMPAIGN.en.md#intel).

## The save {#save}

The mission notes its state every minute (`save_seconds`) and writes it to disk in small batches of 50 elements (`save_batch_units`), never in one image.
It writes alternately into one of two files, always the older one: if the server stops mid-write, the other stays whole.
A whole file ends with a `-- VEAF-STATE-COMPLETE <n>` line.
At startup, the mission reads the most recent of the **whole** files.

The **destroyed scenery** (fallen buildings and poles) has its own file, written only when an object falls.
On the "Bouclier de l'Oronte" campaign, the state went from 972 KB to 204 KB.

After a restart, zones and their garrisons come back as they were.
Aircraft, helicopters and convoys under way at the moment of the stop are lost, and their price goes back to their side's resources.

File names, their backup and the reset are in [Administer](admin.en.md#save-files).

## End of game {#end}

Without objectives, the game ends when a side holds no zone any more: victory if it is the enemy, defeat if it is us.
With [objectives](../PERSISTENT_CAMPAIGN.en.md#objectives), the game ends once each objective is met or failed: victory if none failed or if one other than a zone to spare is met, defeat otherwise; a failed objective alone ends nothing.
Defeat also comes when we hold no zone any more.
It is announced to everyone, and the campaign starts again from zero at the next mission load.

## Understanding what the AI does: the log {#debug-log}

Every AI decision is written to `dcs.log` with its reason: `[CAMPAIGN DECISION]`, `[CAMPAIGN FLIGHT]`, `[CAMPAIGN SUPPLY]`, `[CAMPAIGN STATUS]`…
Credit gains are always written, with an end-of-session summary (`CREDITS SUMMARY`, `ECONOMY SUMMARY`).
See [The debugging log](../PERSISTENT_CAMPAIGN.en.md#debug-log).
