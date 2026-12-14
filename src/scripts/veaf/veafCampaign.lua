------------------------------------------------------------------
-- VEAF multi-mission campaign
-- By Zip (2026)
--
-- Features:
-- ---------
-- * Runs one mission of a campaign flown mission after mission (FEAT-MULTI-MISSION-CAMPAIGN).
-- * Garrisons: drawn once with veafCasMission's generators, recorded, and spawned at every
--   mission start from the record minus the losses.
-- * The situation on the F10 map (zones by owner, connections) and in a radio menu.
-- * The state file: what the next mission depends on, written during the flight and at its end.
-- * Assault convoys: a side sends one along a connection to a neutral neighbour, by rule, and the
--   players order blue ones from the radio menu; paid from the reserve, their dead are campaign losses.
-- * The persistent mode (FEAT-DYNAMIC-CAMPAIGN): one mission that saves itself, reloads where it stopped,
--   ends in victory or defeat and starts afresh; zones asleep away from the players; a front that moves
--   on its own — counter-attacks, zones reinforced by supply, CTLD 2 troops and crates. Its aircraft,
--   credits, tasks and intelligence are in veafCampaignOps.lua and veafCampaignEconomy.lua.
-- * The V1.5 of the persistent mode: factory zones made of buildings, the price of a unit, territory
--   cells on the F10 map; resources, the supply network, paid spawns, sappers and warehouse stocks are in
--   veafCampaignLogistics.lua.
--
-- The campaign's data table (`veafCampaign.data`) is written by the build from the campaign state,
-- and has the same structure as the state this module writes back: zones by name with their owner,
-- their garrison and its losses. Merging one into the other is a replacement, not a translation.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaign = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global module settings
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafCampaign.Id = "CAMPAIGN"

-- trace level, specific to this module
--veafCampaign.LogLevel = "trace"
veaf.loggers.new(veafCampaign.Id, veafCampaign.LogLevel)

--- The campaign's data table, written by the build into the mission before this module initializes:
--- `{ campaign, mission, missions, format_version, state_write_seconds, objectives, zones = { { name,
--- x, z, radius, owner, size, kind, garrison_list, garrison, capture } }, connections, sides,
--- scenery_destroyed }`. Nil in a mission that is not part of a campaign, in which case the module
--- does nothing.
veafCampaign.data = nil

--- Seconds between two beats of the module's single loop.
veafCampaign.BEAT_SECONDS = 10

--- Seconds one side has to hold a neutral zone alone to capture it, unless the data table sets
--- `capture_seconds`.
veafCampaign.CAPTURE_SECONDS = 120

--- Seconds between two writes of the state file, unless the data table sets `state_write_seconds`.
veafCampaign.STATE_WRITE_SECONDS = 60

--- What the module has done, readable by admins from the radio menu.
veafCampaign.counters = {}

--- The live play's settings when the data table's `dynamic` block does not set them (FEAT-DYNAMIC-CAMPAIGN).
--- The tools check the block and pass it on; this table is the one place its defaults are read from.
veafCampaign.DYNAMIC_DEFAULTS = {
  save_seconds = 60, -- seconds between two saves of a persistent campaign
  -- units (and destroyed scenery records, zones' garrison units, blocks) written per tick of a save's drain: an
  -- estimate, still to measure in game (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01)
  save_batch_units = 50,
  -- the live feed a game master's "Real-time" switch asks for (FEAT-CAMPAIGN-SITAC-REALTIME): seconds between two sends
  -- of the players' aircraft, between two passes over the ground units, and the ground units sent per batch of a pass
  realtime = { players_seconds = 1, ground_seconds = 3, batch_units = 50 },
  -- the missiles, bombs and rockets fired (FEAT-CAMPAIGN-SITAC-WEAPONS): seconds between two looks at the weapons in
  -- flight, seconds between two rockets of one salvo, most weapons followed at once, most impacts kept for the mission
  shots = { poll_seconds = 1, salvo_seconds = 1, max_in_flight = 100, max_impacts = 300 },
  wake_radius = 60000, -- metres: an enemy player's aircraft this close wakes a zone's garrison
  ground_wake_radius = 10000, -- metres: an enemy ground group that is no garrison (convoy, troops, spawn) this close too
  reach_wake_margin = 20000, -- metres: an enemy aircraft this far beyond a zone's air defence reach wakes it
  takeoff_threat_range = 40000, -- metres: no take-off (but a SEAD's) this close to an enemy air defence measured
  -- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 01: 15 red aircraft stacked on one spot of Taftanaz's strip never took off
  min_runway_length = 1500, -- metres: no aeroplane of the AI leaves a field whose longest runway is shorter
  takeoff_timeout = 600, -- seconds: a flight still on the ground this long after its spawn is taken away, refunded
  grounded_seconds = 3600, -- seconds a field that kept a flight on the ground sends no aeroplane
  front_depth = 40000, -- metres: a zone this close to the front line drawn on the map is always awake
  sleep_seconds = 600, -- a zone nobody has come near for this long goes back to sleep
  -- metres added to every wake distance while a zone is awake: Hama slept at 21:15 on 2026-11-17 and woke again
  -- 80 s later, its 42 units removed and spawned again (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 06)
  sleep_margin = 20000,
  -- a zone asleep for less than this wakes for the front, a sortie or a player, not for an AI aircraft passing by
  wake_rest_seconds = 300,
  -- about the units of a waking garrison spawned per beat, group by group, its long-range battery last: Hama's 42 in one go
  -- froze the server on 2026-11-17 (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 06)
  wake_units_per_beat = 10,
  max_awake_zones = 12, -- zones whose garrison is in the world at once, nearest the players first
  -- FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS 01: on 2026-12-07 Rex landed at Taftanaz, a blue zone of the rear, and found
  -- it empty. A player of a zone's side this close to its centre (metres), on the ground, or in the air lower than
  -- `friendly_wake_altitude` (metres above the ground) and slower than `friendly_wake_speed` (km/h), wakes it.
  -- Estimates, to tune in flight
  friendly_wake_radius = 5000,
  friendly_wake_altitude = 300,
  friendly_wake_speed = 150,
  attacks = { "red" }, -- the sides that counter-attack an enemy zone on their own
  attack_seconds = 900, -- seconds between two counter-attacks of a side
  -- FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS: on 2026-11-20 three players had red's three convoys to watch all evening. A
  -- side has one assault convoy on the road per `players_per_convoy` enemy players armed to stop one (bombs, rockets,
  -- air-to-ground missiles), rounded up, at least 1, at most `max_convoys`, assaults on a neutral zone included; a
  -- counter-attack prefers a zone with no such player within `defended_radius` (metres). Estimates, to tune
  max_convoys = 3,
  players_per_convoy = 4,
  defended_radius = 30000,
  -- metres from a zone's centre within which a drawn garrison's infantry holds its one position: each section at its
  -- own point of a 2 to 3 km zone could not be found (David, 2026-11-22, FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT 06)
  infantry_radius = 600,
  supply = { "red" }, -- the sides whose AI helicopters capture and resupply zones
  -- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07 (Rex, 2026-12-13: a CAP deployed on its own rather than bought): the sides
  -- that keep a CAP up on their own. The players' enemy keeps its CAP whatever this lists, sized on the players; the
  -- players' side, listed, keeps one up while an enemy fighter flies, paid from its stock (`veafCampaignOps.maintainCaps`)
  cap = { "red" },
  supply_seconds = 600,
  max_helicopters = 2,
  helicopter_timeout = 1200, -- the least time a supply helicopter has to land; a long route gives more (helicopterTimeout)
  -- a neutral zone held by landed helicopters only, no ground unit, is taken after this long rather than
  -- `capture_seconds`: on 2026-11-16 red's Mi-8 took both neutral zones in two minutes each, before the blue
  -- convoys sent 25 to 40 minutes earlier arrived
  helicopter_capture_seconds = 600,
  -- the garrison a capture by landed helicopters alone leaves: soldiers, no vehicle, what one Mi-8 or UH-1 carries;
  -- the smallest size class gave 14 (Menagh) and 24 (Afrin) units on 2026-11-17
  helicopter_garrison = 6,
  -- an assault convoy not arrived after this long frees its place: on 2026-11-16 two red convoys held both of
  -- `max_convoys` for more than an hour, one 37 km short of its target after 22 minutes on the road
  convoy_timeout = 2700,
  -- FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 05: the four assault convoys of 2026-11-17 covered 13 to 16 km in 45 min, about
  -- 20 km/h, on roads longer than 38 to 61 km: the timeout retired every one of them by construction. An assault
  -- drives at `assault_speed` (km/h), and is retired after its expected time on the road, `convoy_timeout` at least;
  -- where it stands is logged every `convoy_report_seconds`
  -- FIX-CAMPAIGN-CONVOY-SPEED: on 2026-12-07 the convoys held their 40 km/h, but on roads of 78 to 158 km (2 to 4 h):
  -- a supply convoy now drives at `supply_speed`, an assault at `assault_speed` (veafCampaign.convoySpeed)
  assault_speed = 55,
  supply_speed = 70,
  convoy_report_seconds = 300,
  -- FIX-CAMPAIGN-CONVOY-INTEL-REMINDER: an enemy assault column already reported, closer than this (km) to its target,
  -- is told once more to the side it attacks; measured at each `convoy_report_seconds`
  intel_close_km = 15,
  -- FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 07: the assault on Menagh vanished under a player's guns on 2026-11-19, retired as
  -- "fell back" on one sample of the convoy watch's state. A fall-back counts once it has lasted `fall_back_seconds`,
  -- and a retired convoy leaves only once no player is within `wake_radius` and nothing has touched it for
  -- `retire_quiet_seconds`
  fall_back_seconds = 120,
  retire_quiet_seconds = 300,
  -- red remembers what fails (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 04): after `route_failures` failed helicopters or
  -- convoys to the same zone, it sends no more there for `route_failure_seconds` — four Mi-8 for Afrin turned back
  -- in a row on 2026-11-17, one every 10 minutes
  route_failures = 2,
  route_failure_seconds = 3600,
  helicopter = { red = "Mi-8MT", blue = "UH-1H" },
  supply_crate = "Zone supplies", -- the CTLD 2 crate description that resupplies a friendly zone
  hunter = { enabled = true, ground_kills = 8, air_kills = 4, chance = 10 },
  -- FIX-CAMPAIGN-REX-FIELD-REPORTS 01 (Rex, 2026-11-29: the vehicles do not move after being attacked; in Foothold they move
  -- all the time): the vehicles of a zone's garrison drive about the zone now and then, and scatter when attacked. "static"
  -- leaves them where they were drawn, for a mission maker who wants a predictable target. Persistent campaigns only.
  garrison = {
    behaviour = "wander", -- "wander" or "static"
    wander_range = 400, -- metres from where a group was drawn that it wanders, never beyond 80% of its zone's radius
    pause = 600, -- seconds between two moves of a group, between half and one and a half times this
    disperse_seconds = 90, -- seconds a group scatters when it is attacked (DCS's "disperse on attack")
    -- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03 (Rex, 2026-12-12: "Tor M2 et Pantsir manquants surtout"): the launchers
    -- of point defence a drawn garrison adds, per side, whatever its size class (`veafCampaign.POINT_DEFENSE_TYPES`).
    -- Only level 5 drew a Tor or a Tunguska, so the outposts of the front never had one
    point_defense = { red = 1, blue = 0 },
  },
  economy = {
    start_credits = 500,
    -- the rewards of Foothold, proven on its servers (FIX-CAMPAIGN-ECONOMY-BALANCE 01): a SAM 30, an aeroplane or
    -- a helicopter 50, a building of an enemy zone 100, a pilot rescued 200
    kill_ground = 10,
    kill_sam = 30,
    kill_air = 50,
    kill_building = 100,
    rescue = 200,
    capture = 200,
    delivery = 100,
    prices = {},
    credits_per_point = 6, -- what a resource point costs in credits: the players' spawns pay their units so (ticket 14)
    demolition = 100, -- credits per building the sappers destroy (ticket 15), as much as a pilot gets for one
    warehouse_delivery = 50, -- credits per weapons cargo unloaded at another airfield (ticket 16)
    -- the share of a pilot's kill held until the pilot lands at a friendly airfield, FARP or carrier, lost on an
    -- ejection, a death or a crash (David, 2026-11-16: "a share at the action, a bonus at landing")
    landing_share = 50,
    upgrades_per_zone = 2, -- groups bought in the shop a zone holds at most, as Foothold (FEAT-CAMPAIGN-SHOP-UPGRADES 01)
  },
  tasks = { count = 3, refresh_seconds = 300, air_kills = 2, rewards = {} },
  intel = { hidden = true, seconds = 3600, overflight_altitude = 1500, spy_troops = "Spy", spy_range = 5000 },
  -- `max_flights` 4 and `cap_per_players` 3 until 2026-12-01: one flight of two MiG-29 over Hama, at a time, on the
  -- evenings of 2026-11-28 and 29 (FEAT-CAMPAIGN-AIR-THREAT 01). `sweep_*`: the light sweep, a chance (%) looked at
  -- every minute while no fighter is up, then a cooldown
  -- FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03 (Rex, 2026-12-12: the enemy aircraft are not much of a bother compared with
  -- Foothold, whose red keeps 2 CAP up for 1 player, 3 for 2, 4 for 3): `cap_per_players` 2 until then; `skill`, the
  -- skill of the aeroplanes `veafCampaignOps.spawnFlight` spawns, the AI's and those bought in the shop, was "High"; Foothold's blue flies "Excellent"
  air = {
    strike_seconds = 900,
    max_flights = 6,
    cap_per_players = 1,
    skill = "Excellent",
    cap_helicopter_chance = 25,
    sweep_chance = 20,
    sweep_cooldown_seconds = 1800,
    -- FEAT-CAMPAIGN-AIR-ECONOMY (David, 2026-12-13): the air stock, made by the airbases and paying everything the AI
    -- flies. `per_base_per_hour` each airfield zone a side holds makes, by the share of its buildings standing when it
    -- has any; `start` and `stock_max`, left out, are computed per side (`veafCampaignLogistics.airStart`, `airCeiling`);
    -- a side concentrates its defence on one base when its CAP cost more than its air stock and
    -- `concentrate_horizon_minutes` of its air production (30 in the PRD, 15 after ticket 07's simulation: at 30, red
    -- with half its bases against three fighters was short of CAP 95% of the time and never concentrated). Each may be
    -- given per side, `{ blue = n, red = n }`
    per_base_per_hour = 120,
    concentrate_horizon_minutes = 15,
  },
  -- the V1.5 (tickets 11 to 18)
  -- start, background and factory output raised on 2026-11-17: on the first server evening red ran dry after
  -- 1 h 20 (no raid, SEAD or CAP), its two garrisons taken by helicopter having cost it 128 points of 225
  -- `auto_share`: the percentage of its stock a side's automatic sorties of the PRD of FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12
  -- (the friendly CAP) spend in an hour at most (David, 2026-12-13: "que ça ne vide pas les stocks en boucle")
  -- `air_share`: the percentage of a save's single stock (before FEAT-CAMPAIGN-AIR-ECONOMY) that goes to the air stock on load
  resources = { enabled = true, start = 1000, background_per_hour = 60, reserve = 100, auto_share = 25, air_share = 40, prices = {} },
  -- `rebuild_seconds`: a destroyed building stays destroyed this long, a supply helicopter notwithstanding
  -- (FEAT-CAMPAIGN-SUPPLY-STAGING 03)
  factory = { buildings = 3, per_hour = 180, types = { "Workshop A", "Tech combine", "Tech hangar A" }, rebuild_seconds = 1800 },
  -- `under_fire_seconds`: a delivery waits this long after the zone's last loss: on 2026-11-17 Aleppo, attacked by
  -- a player's helicopter, was reinforced every 5 minutes and the players' Shilka was back 2 minutes after its death
  -- FEAT-CAMPAIGN-SUPPLY-STAGING (David, 2026-12-05): a delivery's delay starts once the zone has been quiet for
  -- `under_fire_seconds` (the two add up, they no longer overlap); a factory adds `damaged_factory_seconds` per destroyed
  -- building to the start of every delivery it makes; a zone that supplies itself shows a static convoy for `staging_seconds`
  -- before its units come back
  -- `threat_radius`: nor while an enemy convoy stands this near the zone's centre: on 2026-11-22 Menagh was repaired in a
  -- lull of its losses with the red assault 1.1 to 4.3 km out, and destroyed again at once
  -- a depot is a set of buildings (David, 2026-11-17): all destroyed, it is an ordinary node for `depot_rebuild_seconds`,
  -- long enough to take the zone (the convoy timeout, until an evening measures better)
  -- `isolated_seconds`, absent by default (FEAT-CAMPAIGN-SUPPLY-CONVOYS 02): a zone no factory or depot reaches is not repaired
  -- by the network; set, it is repaired after this long at the side's own cost, as it was until 2026-11-29
  -- `convoy_units`: a delivery drives from its source zone as a convoy of at most this many vehicles (air defence groups come
  -- whole); 0 keeps the delivery a timer then a spawn in place (FEAT-CAMPAIGN-SUPPLY-CONVOYS 03)
  network = {
    hop_seconds = 600,
    convoy_units = 6,
    depot_store = 4,
    max_deliveries = 3,
    under_fire_seconds = 300,
    damaged_factory_seconds = 300,
    staging_seconds = 120,
    threat_radius = 5000,
    depot_buildings = 3,
    depot_types = { "Warehouse", "Fuel tank", "Tank" },
    depot_rebuild_seconds = 2700,
  },
  demolition = { troops = "Sappers", range = 5000, fuse = 120 },
  warehouse = { enabled = true, load = 10 },
  bombers = { enabled = true, seconds = 3600, min_distance = 80000, escort = false, package_delay = 30 },
  territory = { enabled = true, margin = 70000, hatch_spacing = 3000, hatch_length = 2500 },
  -- the testing period: every decision of the AI and its reason in dcs.log, a status every
  -- `debug_status_seconds`, the fate of every campaign aircraft (David, 2026-11-16); off once trusted
  debug = true,
  debug_status_seconds = 300,
}

--- What a unit costs in resource points when `resources.prices` does not name its type, by what the DCS
--- unit database says it is (ticket 12). Defaults, to be tuned on a server: one factory pays for about
--- one counter-attack and one CAP flight an hour.
veafCampaign.UNIT_PRICES = {
  infantry = 1,
  unarmed = 2,
  apc = 4,
  tank = 6,
  artillery = 5,
  -- FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 10 (David, 2026-11-19): a lost Tor was worth about a BMP, and one SEAD sortie
  -- 25 of them; an estimate, to tune after an evening
  aaa = 8,
  sam_short = 25,
  sam_long = 40, -- a radar or a launcher that DCS says is a medium- or long-range SAM (`MR SAM`, `LR SAM`)
  -- FIX-CAMPAIGN-ECONOMY-BALANCE 05: a launcher (`SAM LL`) and a command post (`SAM CC`) carry no range of their
  -- own; they were priced as guns, which made a Patriot battery cost less than a Hawk
  sam_launcher = 15,
  sam_command = 10,
  helicopter = 15,
  plane = 30,
  bomber = 100,
  other = 5,
}

--- What a SAM system's element costs, by DCS type, where its attributes cannot tell one system from another: a
--- Patriot launcher and a Hawk launcher are both `SAM LL` and nothing more (FIX-CAMPAIGN-ECONOMY-BALANCE 05, David's
--- option a, 2026-11-20). Set so that the shop's upgrades, drawn from veaf-units.yaml's groups and priced unit by
--- unit at `economy.credits_per_point` (6), cost about Foothold's: Hawk 2,000, NASAMS 2,000, Patriot 5,000,
--- Avenger 1,000, Gepard 750 credits. The same price everywhere: the shop, the players' VEAF spawns, the AI's
--- garrisons and reinforcements. `resources.prices` still overrides a type.
veafCampaign.TYPE_PRICES = {
  -- the Avenger section is one Avenger and a lorry: 1,000 credits; the Hawk and NASAMS groups carry one too
  ["M1097 Avenger"] = 165,
  -- the Gepard section is three Gepards and a lorry: 750 credits
  ["Gepard"] = 41,
  -- the hawk group is six radars, nine launchers, a command post, an Avenger, Vulcans and lorries: 2,000 credits,
  -- its Avenger included, leaves its radars and launchers cheaper than the medium-range SAM category's
  ["Hawk sr"] = 14,
  ["Hawk cwar"] = 14,
  ["Hawk tr"] = 14,
  ["Hawk ln"] = 5,
  -- the nasams group is a radar (the category's 40), a command post, four launchers, an Avenger and lorries
  ["NASAMS_LN_B"] = 28,
  ["NASAMS_LN_C"] = 28,
  -- the iristslm group is a radar (40), a command post (10), four launchers of 8 missiles and lorries, no point
  -- defence: priced as the launchers' `SAM LL` alone, 680 credits, it cost less than an Avenger section; 2,000 credits
  -- as the Hawk and the NASAMS (FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 03, an estimate). The rapier_radar group is 1,060
  -- credits as it stands, about an Avenger section.
  ["CHAP_IRISTSLM_LN"] = 72,
  -- the patriot group is a radar, four command posts, eight launchers, Vulcans and lorries: 5,000 credits
  ["Patriot str"] = 93,
  ["Patriot ln"] = 85,
  -- red's long-range system, as the Patriot: its launchers are `SAM LL` only, its radars `LR SAM`
  ["S-300PS 5P85C ln"] = 85,
  ["S-300PS 5P85D ln"] = 85,
  ["S-300PS 40B6M tr"] = 93,
  ["S-300PS 5H63C 30H6_tr"] = 93,
  ["S-300PS 64H6E sr"] = 93,
  ["S-300PS 40B6MD sr"] = 93,
  ["S-300PS 40B6MD sr_19J6"] = 93,
}

--- What a unit type costs in resource points: its `resources.prices` entry, else its `TYPE_PRICES` entry, else its
--- kind's price.
--- @param typeName string the DCS type
--- @return number
function veafCampaign.unitPrice(typeName)
  local override = (veafCampaign.setting("resources", "prices") or {})[typeName]
  if override then
    return override
  end
  if typeName and veafCampaign.TYPE_PRICES[typeName] then
    return veafCampaign.TYPE_PRICES[typeName]
  end
  local prices = veafCampaign.UNIT_PRICES
  local unit = veafUnits and veafUnits.findDcsUnit and typeName and veafUnits.findDcsUnit(typeName)
  if not unit then
    return prices.other
  end
  local a, category = unit.attribute or {}, unit.category
  if a["Bombers"] or a["Strategic bombers"] then
    return prices.bomber
  elseif category == "Plane" then
    return prices.plane
  elseif category == "Helicopter" then
    return prices.helicopter
  elseif a["LR SAM"] or a["MR SAM"] then
    return prices.sam_long
  elseif a["SR SAM"] or a["IR Guided SAM"] then
    return prices.sam_short
  elseif a["SAM LL"] then
    return prices.sam_launcher
  elseif a["SAM CC"] then
    return prices.sam_command
  elseif category == "Air Defence" then
    return prices.aaa
  elseif a["Tanks"] then
    return prices.tank
  elseif a["IFV"] or a["APC"] then
    return prices.apc
  elseif a["Artillery"] or a["MLRS"] or category == "Artillery" then
    return prices.artillery
  elseif category == "Infantry" or a["Infantry"] then
    return prices.infantry
  elseif category == "Unarmed" or a["Unarmed vehicles"] then
    return prices.unarmed
  end
  return prices.other
end

--- What a list of units costs: type names, or records with a `type`.
--- @param units table
--- @return number
function veafCampaign.unitsPrice(units)
  local total = 0
  for _, unit in ipairs(units or {}) do
    total = total + veafCampaign.unitPrice(type(unit) == "table" and unit.type or unit)
  end
  return total
end

--- What a garrison's live units cost.
function veafCampaign.garrisonPrice(garrison)
  local units = {}
  for _, group in ipairs(garrison or {}) do
    for _, unit in ipairs(group.units) do
      if unit.alive then
        table.insert(units, unit.type)
      end
    end
  end
  return veafCampaign.unitsPrice(units)
end

--- Whether a side's AI can pay `cost` from one of its stocks (ticket 12). Always true when nothing counts
--- them: an episodic campaign, or `resources.enabled: false`.
--- @param side string "blue" or "red"
--- @param cost number points
--- @param mode string|nil nil for a sortie, which keeps `resources.reserve`; "essential" down to zero
--- @param pool string|nil "air" for what flies, "ground" (when nil) for the rest (FEAT-CAMPAIGN-AIR-ECONOMY)
function veafCampaign.canPay(side, cost, mode, pool)
  local logistics = veafCampaignLogistics
  if not (logistics and logistics.active) then
    return true
  end
  return logistics.canPay(side, cost, mode, pool)
end

--- Pay `cost` from one of a side's stocks, when it can (see `canPay`); "partial" pays what is there.
--- @param what string|nil what for, for the log
--- @param kind string|nil what for, for the session's books (`veafCampaignEconomy.book`): `flight`, `convoy`...
--- @param pool string|nil "air" for what flies, "ground" (when nil) for the rest (FEAT-CAMPAIGN-AIR-ECONOMY)
--- @return boolean whether it was paid
function veafCampaign.pay(side, cost, mode, what, kind, pool)
  local logistics = veafCampaignLogistics
  if not (logistics and logistics.active) then
    return true
  end
  return logistics.pay(side, cost, mode, what, kind, pool)
end

--- Tell a side a piece of campaign news, saying who speaks (David, 2026-11-16: "the announcements say nothing of
--- the side"): a side's own command for what its side does or suffers ("Commandement bleu : "), the intelligence
--- for what is learnt of the enemy ("Renseignement : ").
--- @param side string "blue" or "red", the side told
--- @param speaker string "blue", "red" or "intel"
--- @param text string the news, already translated
--- @param seconds number|nil how long it shows (15)
function veafCampaign.announce(side, speaker, text, seconds)
  local coalitionId = veafCampaign.SIDES[side]
  if not coalitionId then
    return
  end
  trigger.action.outTextForCoalition(coalitionId, veaf.t("campaign.speaker." .. speaker) .. text, seconds or 15)
end

--- Tell both sides a piece of news about the front, each from its own command.
--- @param text string the news, already translated
--- @param seconds number|nil
function veafCampaign.announceToBoth(text, seconds)
  for _, side in ipairs({ "blue", "red" }) do
    veafCampaign.announce(side, side, text, seconds)
  end
end

--- The reason last told under each key of `debugOnce`.
veafCampaign.toldOnce = {}

--- Tell a decision once, until its reason changes: a refusal re-examined at every beat wrote the same line every
--- 10 s, 50 times in 9 minutes (2026-11-16, an unpaid CAP). The reason is what the comparison reads, the text may
--- carry figures that move at every beat (a stock).
--- @param key string what the decision is about: "cap red", "takeoff red Senaki"
--- @param reason string what makes it what it is, without the moving figures
function veafCampaign.debugOnce(key, reason, tag, fmt, ...)
  if veafCampaign.toldOnce[key] == reason then
    return
  end
  veafCampaign.toldOnce[key] = reason
  veafCampaign.debug(tag, fmt, ...)
end

--- Forget what was told under a key: the decision went the other way, the next refusal is news again.
function veafCampaign.forgetTold(key)
  veafCampaign.toldOnce[key] = nil
end

--- Whether the campaign tells its every decision in dcs.log: a persistent campaign with `dynamic.debug`.
function veafCampaign.debugging()
  return veafCampaign.isPersistent() and veafCampaign.setting("debug") == true
end

--- Write one line of the testing period's log, when `dynamic.debug` is on: `[CAMPAIGN <TAG>] text`, a tag
--- to search dcs.log by — DECISION, STATUS, FLIGHT, SUPPLY, ZONE, SHOP.
--- @param tag string
--- @param fmt string a format, as string.format takes it
function veafCampaign.debug(tag, fmt, ...)
  if not veafCampaign.debugging() then
    return
  end
  local ok, text = pcall(string.format, fmt, ...)
  veaf.loggers.get(veafCampaign.Id):info("[CAMPAIGN %s] %s", tag, ok and text or fmt)
end

--- One setting of the live play: the data table's `dynamic.<key>`, or within a block `dynamic.<key>.<sub>`,
--- else its default.
--- @param key string
--- @param sub string|nil
--- @return any
function veafCampaign.setting(key, sub)
  local dynamic = veafCampaign.data and veafCampaign.data.dynamic or {}
  if sub == nil then
    local value = dynamic[key]
    if value == nil then
      return veafCampaign.DYNAMIC_DEFAULTS[key]
    end
    return value
  end
  local block = dynamic[key]
  if type(block) == "table" and block[sub] ~= nil then
    return block[sub]
  end
  local defaults = veafCampaign.DYNAMIC_DEFAULTS[key]
  return defaults and defaults[sub]
end

--- A setting that may differ per side: a number for both, or `{ blue = n, red = n }` (`resources.start`,
--- `resources.background_per_hour`, FEAT-CAMPAIGN-CHAINED-MISSIONS 04). A side the table leaves out has the default.
--- @param key string
--- @param sub string
--- @param side string `blue` or `red`
--- @return any
function veafCampaign.sideSetting(key, sub, side)
  local value = veafCampaign.setting(key, sub)
  if type(value) ~= "table" then
    return value
  end
  if value[side] ~= nil then
    return value[side]
  end
  local defaults = veafCampaign.DYNAMIC_DEFAULTS[key]
  local default = defaults and defaults[sub]
  if type(default) == "table" then
    -- a default given per side too (`garrison.point_defense`): the side's own
    return default[side]
  end
  return default
end

--- Whether `side` is in a setting that lists sides (`attacks`, `supply`, `cap`).
function veafCampaign.sideListed(key, side)
  for _, listed in ipairs(veafCampaign.setting(key) or {}) do
    if listed == side then
      return true
    end
  end
  return false
end

--- Whether this mission is a persistent campaign: one mission that saves and reloads itself.
function veafCampaign.isPersistent()
  return veafCampaign.data ~= nil and veafCampaign.data.persistent == true
end

--- The side the players fly for, and the other one.
function veafCampaign.playerSide()
  return veafCampaign.data and veafCampaign.data.player_side or "blue"
end
function veafCampaign.enemyOf(side)
  return side == "blue" and "red" or "blue"
end

--- What other modules want to hear of: `captured` (zone, side), `neutral` (zone, former owner),
--- `delivered` (zone, side, how), `outcome` (outcome). By event name, a list of functions.
veafCampaign.listeners = {}

--- Be told of a campaign event.
function veafCampaign.listen(eventName, callback)
  veafCampaign.listeners[eventName] = veafCampaign.listeners[eventName] or {}
  table.insert(veafCampaign.listeners[eventName], callback)
end

--- Tell the listeners of an event; one that fails is logged and does not stop the others.
function veafCampaign.notify(eventName, ...)
  for _, callback in ipairs(veafCampaign.listeners[eventName] or {}) do
    local ok, problem = pcall(callback, ...)
    if not ok then
      veaf.loggers.get(veafCampaign.Id):error("a listener of [%s] failed: %s", eventName, tostring(problem))
    end
  end
end

--- What other modules keep in the save of a persistent campaign: by name, `{ save = function() -> table,
--- load = function(table) }`.
veafCampaign.saveParts = {}

--- How the campaign ended, once it has: "victory", "defeat" or "reset". Nil while it runs.
veafCampaign.over = nil

--- What other modules do at every beat of the single loop: functions taking the mission time.
veafCampaign.beatHooks = {}

--- Line and fill colours of a zone on the F10 map, by owner.
veafCampaign.COLORS = {
  blue = { line = { 0, 0, 1, 1 }, fill = { 0, 0, 1, 0.15 } },
  red = { line = { 1, 0, 0, 1 }, fill = { 1, 0, 0, 0.15 } },
  neutral = { line = { 0.42, 0.42, 0.42, 1 }, fill = { 0.42, 0.42, 0.42, 0.15 } },
}

--- The radio menu's root, once built.
veafCampaign.rootPath = nil

--- The spacing `veafCasMission`'s generators place a garrison with; 1 is their default.
veafCampaign.GARRISON_SPACING = 1

--- How many places in the zone a garrison group tries before it keeps the last, whose units on the
--- concrete `drawGarrison` then drops one by one.
veafCampaign.GARRISON_PLACEMENT_TRIES = 10

--- A unit recorded on the concrete is moved to the nearest bare ground, searched in rings this far
--- apart, out to `OFF_CONCRETE_MAX` metres.
veafCampaign.OFF_CONCRETE_STEP = 25
veafCampaign.OFF_CONCRETE_MAX = 1000

--- Whether a point is on an airfield's concrete, where no garrison unit may stand.
---
--- DCS reports runways, taxiways, aprons and stands alike as `RUNWAY`: measured on 2026-10-09 on
--- Batumi and Senaki, all 82 of their stands were on it, and paved cells reached more than 300 m from
--- the runway centreline (FIX-CAMPAIGN-MISSION-1-FINDINGS ticket 03). So the surface alone keeps a
--- garrison off all of it — which `veaf.DRIVABLE_TERRAIN` deliberately does not, for a convoy's dams.
--- @param point table a vec2 or a vec3
--- @return boolean
function veafCampaign.isOnConcrete(point)
  return veaf.isTerrainValid(point, "RUNWAY")
end

--- Metres around a garrison unit's spot that must hold no building (and no other object): a vehicle stood on a
--- roof at Aleppo on 2026-11-17 (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 07).
veafCampaign.GARRISON_BUILDING_CLEARANCE = 15

--- Whether a garrison unit drawn at this spot would stand in or on a building, or on another object.
---
--- `veafCasMission.placeGroup` already settles a drawn group off the scenery (`veafUnits.settleGroup`), but as one
--- rigid body within 300 m, and only against what `Disposition` sees: in a town it keeps the group where it is.
--- This asks `world.searchObjects` about each spot, buildings included (`veafGrass.isSpotOccupied`). A search
--- matches an object's position, so the centre of a building larger than the clearance can escape it.
--- @param point table a vec3 (`spawnPoint`)
--- @return boolean
function veafCampaign.isOnBuilding(point)
  if not (veafGrass and veafGrass.isSpotOccupied and point) then
    return false
  end
  local ok, occupied = pcall(veafGrass.isSpotOccupied, { x = point.x, y = point.z or point.y }, veafCampaign.GARRISON_BUILDING_CLEARANCE)
  return ok and occupied == true
end

--- The nearest point off the concrete, on drivable ground, from `(x, z)`.
--- @return table|nil `{ x, z }`, or nil when there is none within `OFF_CONCRETE_MAX`
function veafCampaign.nearestOffConcrete(x, z)
  for distance = veafCampaign.OFF_CONCRETE_STEP, veafCampaign.OFF_CONCRETE_MAX, veafCampaign.OFF_CONCRETE_STEP do
    for step = 0, 15 do
      local angle = step * math.pi / 8
      local point = { x = x + distance * math.cos(angle), z = z + distance * math.sin(angle) }
      if veaf.isTerrainValid(point, { "LAND", "ROAD" }) then
        return point
      end
    end
  end
  return nil
end

--- Why a placed unit is not kept in the record, or nil when it is: the three tests `recordPlaced` applies.
--- @param unit table a placed unit, as `veafCasMission.placeGroup` hands it back
--- @return string|nil "no position", "checkPositionForUnit", "concrete" or "building"
function veafCampaign.refusalOf(unit)
  if not unit.spawnPoint then
    return "no position"
  end
  if not veafUnits.checkPositionForUnit(unit.spawnPoint, unit) then
    return "checkPositionForUnit"
  end
  if veafCampaign.isOnConcrete(unit.spawnPoint) then
    return "concrete"
  end
  if veafCampaign.isOnBuilding(unit.spawnPoint) then
    return "building"
  end
  return nil
end

--- The DCS attributes of the parts a SAM site cannot do without: a search radar, a track radar, a command post.
--- Read from the unit database (`dcsUnits`), so no list of types is kept here: the IRIS-T SLM's STR and CP, the
--- Patriot's, NASAMS', Hawk's and the others' carry them. A group needs at least one unit of each attribute
--- it was drawn with (the Hawk draws three track radars and loses none by dropping one).
veafCampaign.ESSENTIAL_ATTRIBUTES = { "SAM SR", "SAM TR", "SAM CC" }

--- The essential parts a placed group would lack once recorded: each attribute some of its units carry and none
--- of the units kept carries.
--- @param placed table the placed units
--- @return table a list of `{ attribute, types }`, `types` the DCS types of the units lost
function veafCampaign.missingParts(placed)
  local database = dcsUnits and dcsUnits.DcsUnitsDatabase
  if not database then
    return {}
  end
  local missing = {}
  for _, attribute in ipairs(veafCampaign.ESSENTIAL_ATTRIBUTES) do
    local lost, anyKept, anyPlaced = {}, false, false
    for _, unit in ipairs(placed) do
      local record = database[unit.typeName]
      if record and record.attribute and record.attribute[attribute] then
        anyPlaced = true
        if veafCampaign.refusalOf(unit) then
          table.insert(lost, unit.typeName)
        else
          anyKept = true
        end
      end
    end
    if anyPlaced and not anyKept then
      table.insert(missing, { attribute = attribute, types = lost })
    end
  end
  return missing
end

--- Place one garrison group in the zone, off the concrete: a group a unit of which lands on it is
--- placed again elsewhere, up to `GARRISON_PLACEMENT_TRIES` times. So is a group that would be recorded without
--- a part it cannot do without (`missingParts`: the radar or the command post of a SAM site). When no draw holds
--- them all, the one lacking the fewest is kept, and a warning names what is missing.
--- @param definition table the group, as `veafCasMission.placeGroup` takes it
--- @param center table the zone's centre, a vec3
--- @param radius number the zone's radius, in metres
--- @param units table the list the placed units are appended to
function veafCampaign.placeGarrisonGroup(definition, center, radius, units)
  if not definition then
    return
  end
  local placed, missing = {}, {}
  for _ = 1, veafCampaign.GARRISON_PLACEMENT_TRIES do
    local position = veaf.findPointInZone(center, radius, false)
    if not position then
      return
    end
    local drawn = veafCasMission.placeGroup(definition, { x = position.x, y = position.z or position.y }, veafCampaign.GARRISON_SPACING, {})
    local misplaced = false
    for _, unit in ipairs(drawn) do
      if unit.spawnPoint and (veafCampaign.isOnConcrete(unit.spawnPoint) or veafCampaign.isOnBuilding(unit.spawnPoint)) then
        misplaced = true
        break
      end
    end
    local lacking = veafCampaign.missingParts(drawn)
    if #placed == 0 or #lacking <= #missing then
      placed, missing = drawn, lacking
    end
    if not misplaced and #lacking == 0 then
      break
    end
  end
  for _, part in ipairs(missing) do
    veaf.loggers.get(veafCampaign.Id):warn(
      "garrison group [%s]: no placement kept its %s (%s); it is recorded without it",
      tostring(definition.groupName or definition.description),
      part.attribute,
      table.concat(part.types, ", ")
    )
  end
  for _, unit in ipairs(placed) do
    table.insert(units, unit)
  end
end

--- The coalitions a zone can belong to, as DCS numbers them. A neutral zone has no garrison.
veafCampaign.SIDES = { blue = coalition.side.BLUE, red = coalition.side.RED }

--- Seconds between a zone becoming a target and the assault convoy leaving for it, unless the data
--- table sets `assault_seconds`. Shortened by the opposition level: more players, an earlier attack.
veafCampaign.ASSAULT_SECONDS = 600

--- Seconds between an assault convoy leaving and the other side hearing of it — the message and the
--- line on its map — unless the data table sets `intel_seconds`. Its own side knows at once.
veafCampaign.INTEL_SECONDS = 1200

--- The trucks an assault convoy brings beside its armour: the infantry it lands in the zone.
veafCampaign.ASSAULT_TRUCKS = 2

--- The air defence level an assault convoy brings at most, whatever its source zone's class: 1 is a gun
--- or two (Vulcan, Gepard; ZU-23, ZSU-57, Shilka), never a missile system.
veafCampaign.ASSAULT_DEFENSE = 1

--- What DCS calls the armour an assault is made of: a tank or an infantry fighting vehicle. The scouts
--- and personnel carriers of `veafCasMission.ARMOR_TYPES`' light levels are left out.
veafCampaign.ASSAULT_ARMOR_ATTRIBUTES = { "Tanks", "IFV" }

--- The assault convoys of this mission, in the order they left: what the state file records of them.
veafCampaign.convoys = {}

--- The assaults waiting to leave, by `<target>|<side>`: `{ side, from, to, at }`.
veafCampaign.pendingAssaults = {}

--- The radio submenu blue assaults are ordered from, once built.
veafCampaign.assaultPath = nil

--- Colour of a convoy's axis on the F10 map, by side.
veafCampaign.AXIS_COLORS = {
  blue = { 0, 0, 1, 1 },
  red = { 1, 0, 0, 1 },
}

--- The zones of the campaign, by name: `VeafCampaignZone` objects built from `veafCampaign.data`.
veafCampaign.zones = {}

--- The zones in the order the data table declares them, so that nothing depends on `pairs`.
veafCampaign.zoneList = {}

--- Which garrison unit a DCS unit name is: `{ zone, group index, unit index, side, type }`, `side` the zone's owner
--- and `type` the unit's when it was spawned: a zone that loses its last unit turns neutral and drops its garrison,
--- maybe before the kill's event is read (`recordOf`).
veafCampaign.unitIndex = {}

--- Which factory building a DCS static name is: `{ zone, index }` (ticket 11).
veafCampaign.structureIndex = {}

--- The losses of the running mission no garrison record keeps, for the sitac (FEAT-CAMPAIGN-SITAC-LOSSES 01): convoy
--- vehicles, enemy AI aircraft, and the dead garrison units of a zone turned neutral. `{ side, kind, type, group, name,
--- x, z, zone, at, time }`. Never saved: the map must not fill with grey over the evenings.
veafCampaign.missionLosses = {}

--- The names of `missionLosses`, so that the dead, lost and crash events of one death make one loss.
veafCampaign.lossNames = {}

--- Who destroyed a unit, by its name, from its kill event: `{ by, ours }`, `by` the player's name or `ai`, `ours` true
--- when a player of the players' side. For the running mission.
veafCampaign.lossKillers = {}

--- When a garrison unit died in the running mission, by its name: its record, which the save keeps, has no clock.
veafCampaign.lossTimes = {}

--- A convoy vehicle seen alive, by its name: `{ record, type }`. Its dead object often no longer says its group.
veafCampaign.convoyVehicleNames = {}

--- The buildings of a factory stand this far apart, in a row, in metres.
veafCampaign.STRUCTURE_SPACING = 60

--- What the units still in the world when the server stopped are worth, by side: paid into its resources
--- once they are loaded (ticket 12).
veafCampaign.homecoming = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- VeafCampaignZone
-------------------------------------------------------------------------------------------------------------------------------------------------------------

VeafCampaignZone = {}
VeafCampaignZone.__index = VeafCampaignZone

--- Build a zone from its entry of the data table. The entry is kept and modified in place: it is the
--- zone's part of the state this module writes back.
--- @param entry table the zone's entry of `veafCampaign.data.zones`
--- @return table the zone
function VeafCampaignZone:new(entry)
  local zone = setmetatable({}, VeafCampaignZone)
  zone.entry = entry
  zone.name = entry.name
  return zone
end

--- Work out where the zone stands, once: the build gives an airbase name or coordinates, never map
--- coordinates, so that the tools need no projection of their own. An airfield zone is centred on
--- its airbase; a point zone is converted with `coord.LLtoLO`.
--- @return boolean true when the zone has a position
function VeafCampaignZone:resolvePosition()
  local entry = self.entry
  if entry.x and entry.z then
    return true
  end
  if entry.airbase then
    local airbase = Airbase.getByName(entry.airbase)
    if airbase then
      local point = airbase:getPoint()
      entry.x, entry.z = point.x, point.z
      return true
    end
    veaf.loggers.get(veafCampaign.Id):error("zone [%s]: no airbase named [%s] on this map", self.name, entry.airbase)
  end
  if entry.lat and entry.lon then
    local point = coord.LLtoLO(entry.lat, entry.lon, 0)
    entry.x, entry.z = point.x, point.z
    return true
  end
  veaf.loggers.get(veafCampaign.Id):error("zone [%s] has no position; it is left out of this mission", self.name)
  return false
end

--- The zone's centre, as a vec3 on the ground.
function VeafCampaignZone:getCenter()
  return { x = self.entry.x, y = 0, z = self.entry.z }
end

--- The zone's owner: "blue", "red" or "neutral".
function VeafCampaignZone:getOwner()
  return self.entry.owner
end

--- Record one placed unit as a garrison unit.
local function recordUnit(unit)
  return {
    type = unit.typeName,
    x = unit.spawnPoint.x,
    z = unit.spawnPoint.z,
    heading = unit.hdg or 0,
    alive = true,
  }
end

--- Record the placed units whose position suits them: dropped here, so that what is recorded is what spawns.
--- Each unit dropped is logged with the test that refused it.
--- @param units table the placed units, as `veafCasMission.placeGroup` hands them back
--- @param zoneName string|nil the zone, for the log
--- @param groupName string|nil the group, for the log
--- @return table the garrison units
local function recordPlaced(units, zoneName, groupName)
  local recorded = {}
  for _, unit in ipairs(units) do
    local refusal = veafCampaign.refusalOf(unit)
    if refusal then
      veaf.loggers.get(veafCampaign.Id):warn(
        "zone [%s] group [%s]: unit [%s] dropped from the record (%s)",
        tostring(zoneName),
        tostring(groupName),
        tostring(unit.typeName),
        refusal
      )
    else
      table.insert(recorded, recordUnit(unit))
    end
  end
  return recorded
end

--- The group definitions of an explicit garrison list: each group alias is a group of its own, and the
--- unit aliases and DCS types are gathered into one more.
local function explicitGroupDefinitions(zoneName, list)
  local definitions = {}
  local singles = { disposition = { h = 4, w = 4 }, units = {}, description = zoneName, groupName = zoneName }
  for _, entry in ipairs(list) do
    local group = veafUnits.findGroup(entry)
    if group then
      table.insert(definitions, group)
    else
      table.insert(singles.units, { entry, random = true })
    end
  end
  if #singles.units > 0 then
    local side = math.ceil(math.sqrt(#singles.units)) + 1
    singles.disposition = { h = side, w = side }
    table.insert(definitions, singles)
  end
  return definitions
end

--- How DCS unit categories fall into the reserve's categories (ticket 06); anything else is armour.
--- The same table as `_RESERVE_BY_DCS_CATEGORY` in the tools' `campaign_manager/turn_manager.py`.
veafCampaign.RESERVE_BY_DCS_CATEGORY = { ["Air Defence"] = "air_defense", ["ADEquipment"] = "air_defense", ["Unarmed"] = "transport" }

--- The reserve category a unit type is taken from.
function veafCampaign.reserveCategory(unitType)
  local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[unitType]
  return unit and veafCampaign.RESERVE_BY_DCS_CATEGORY[unit.category] or "armor"
end

--- A side's ground reserve, by category, or nil when the data table has none.
function veafCampaign.reserveOf(owner)
  local side = veafCampaign.data.sides and veafCampaign.data.sides[owner]
  return side and side.reserve
end

local function reserveTotal(reserve)
  local total = 0
  for _, count in pairs(reserve) do
    total = total + count
  end
  return total
end

--- Compose and place a garrison from `veafCasMission`'s unit generators: infantry sections, armour
--- platoons, air defence groups, in the numbers `generateCasGroup` draws for the same size.
---
--- Metres around the infantry's position within which each of its sections stands.
veafCampaign.INFANTRY_SPREAD = 150

--- The one position a drawn garrison's infantry holds: a point within `radius` of the zone's centre, off the concrete
--- and the buildings, tried up to `GARRISON_PLACEMENT_TRIES` times (FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT 06).
--- @param center table the zone's centre, a vec3
--- @param radius number metres, `infantry_radius`
--- @return table|nil a vec3, or nil when none was found: the sections then take the whole zone, as before
function veafCampaign.infantryAnchor(center, radius)
  for _ = 1, veafCampaign.GARRISON_PLACEMENT_TRIES do
    local position = veaf.findPointInZone(center, radius, false)
    if not position then
      return nil
    end
    local point = { x = position.x, y = 0, z = position.z or position.y }
    if not (veafCampaign.isOnConcrete(point) or veafCampaign.isOnBuilding(point)) then
      return point
    end
  end
  return nil
end

--- Not `generateCasGroup` itself, for two reasons measured on 2026-10-06 (40 draws per setting): it
--- always adds a transport company of 10 to 15 lorries, which a garrison has no use for — 15 to 42 of
--- the 28 to 119 units it gives — and it spreads them over `(size + spacing) * 350` m, whatever the
--- zone's radius. Here they stand within the zone, and the infantry sections together, around one position within
--- `infantry_radius` of the centre (`infantryAnchor`).
--- @param name string the group name, used as the prefix of the generated ones
--- @param center table the zone's centre, a vec3
--- @param radius number the zone's radius, in metres
--- @param size table `{ size, defense, armor }`
--- @param side number the DCS coalition
--- @return table the placed units, as `veafCasMission.placeGroup` hands them back
function veafCampaign.composeGarrison(name, center, radius, size, side)
  local units = {}
  local function place(group)
    veafCampaign.placeGarrisonGroup(group, center, radius, units)
  end
  local sections = math.random(math.max(1, size.size - 2), size.size + 1)
  local anchor = veafCampaign.infantryAnchor(center, veafCampaign.setting("infantry_radius"))
  for index = 1, sections do
    local section = veafCasMission.generateInfantryGroup(name .. " - Infantry Section " .. index, size.defense, size.armor, side)
    if anchor then
      veafCampaign.placeGarrisonGroup(section, anchor, veafCampaign.INFANTRY_SPREAD, units)
    else
      place(section)
    end
  end
  if size.armor > 0 then
    local platoons = math.random(math.max(1, size.size - 2), size.size + 1)
    for index = 1, platoons do
      place(veafCasMission.generateArmorPlatoon(name .. " - Armor Platoon " .. index, size.defense, size.armor, side))
    end
  end
  if size.defense > 0 then
    -- one group up to level 5: two of level 5 gave Aleppo 32 air defence units and 121 missiles on 2026-11-19
    -- (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 08); no size class goes above 5 today
    local groups = size.defense > 5 and 2 or 1
    for index = 1, groups do
      place(veafCasMission.generateAirDefenseGroup(name .. " - Air Defense Group " .. index, size.defense, side))
    end
  end
  if (size.point_defense or 0) > 0 then
    place(veafCampaign.pointDefenseGroup(name .. " - Point Defense", size.point_defense, side))
  end
  return units
end

--- The launchers of point defence a garrison draws from, by side and era (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 03):
--- each one tracks and fires alone, no radar of another vehicle needed. The Tor M2 and the Pantsir S1 come with DCS
--- (Currenthill Assets Pack, FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY); they entered service in 2009 and 2012, the cold war
--- draws the Osa. WW2 had no missile: nothing.
veafCampaign.POINT_DEFENSE_TYPES = {
  [coalition.side.RED] = {
    [veaf.ERA.MODERN] = { "CHAP_TorM2", "CHAP_PantsirS1" },
    [veaf.ERA.COLD_WAR] = { "Osa 9A33 ln" },
  },
  [coalition.side.BLUE] = {
    [veaf.ERA.MODERN] = { "Roland ADS" },
    [veaf.ERA.COLD_WAR] = { "Roland ADS" },
  },
}

--- A group of `count` point defence launchers of the side and the mission's era, each drawn on its own; the side's
--- air defence style (`veafCasMission.AIR_DEFENSE_STYLE`) is followed, as the generated levels follow it.
--- @param name string the group name
--- @param count number how many launchers
--- @param side number the DCS coalition
--- @return table|nil the group definition, or nil when the era has none
function veafCampaign.pointDefenseGroup(name, count, side)
  side = veafCasMission.AIR_DEFENSE_STYLE[side] or side
  local byEra = veafCampaign.POINT_DEFENSE_TYPES[side]
  local types = byEra and byEra[veaf.config.era or veaf.ERA.MODERN]
  if not types or count <= 0 then
    return nil
  end
  local width = math.max(3, count + 1)
  local definition = { disposition = { h = width, w = width }, units = {}, description = name, groupName = name }
  for _ = 1, count do
    table.insert(definition.units, { veaf.randomlyChooseFrom(types), random = true })
  end
  return definition
end

--- What a transport helicopter carries: `count` soldiers of the side and the era, no vehicle. The garrison a
--- capture by landed helicopters alone leaves, whatever the zone's size class (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 08).
--- @param name string the group name
--- @param center table the zone's centre, a vec3
--- @param radius number the zone's radius, in metres
--- @param count number how many soldiers
--- @param side number the DCS coalition
--- @return table the placed units
function veafCampaign.composeHelicopterGarrison(name, center, radius, count, side)
  local types = veafCasMission.INFANTRY_TYPES[side][veaf.config.era] or veafCasMission.INFANTRY_TYPES[side][veaf.ERA.MODERN]
  local definition = { disposition = { h = 4, w = 4 }, units = {}, description = name .. " - Infantry", groupName = name .. " - Infantry" }
  for _ = 1, count do
    table.insert(definition.units, { veaf.randomlyChooseFrom(types) })
  end
  local units = {}
  veafCampaign.placeGarrisonGroup(definition, center, radius, units)
  return units
end

--- The point defence launchers a garrison drawn in a zone gets (`garrison.point_defense`): the side's own, but only
--- at its priority base while it concentrates its defence (FEAT-CAMPAIGN-AIR-ECONOMY 05).
--- @param owner string
--- @param zoneName string
--- @return number
function veafCampaign.pointDefenseFor(owner, zoneName)
  local base = veafCampaignOps and veafCampaignOps.priorityBase and veafCampaignOps.priorityBase(owner)
  if base and base ~= zoneName then
    return 0
  end
  return veafCampaign.sideSetting("garrison", "point_defense", owner) or 0
end

--- The size class a draw uses: the zone's own with the side's point defence (`garrison.point_defense`), or the
--- smallest one when the reserve it takes from is empty — a side with nothing left in reserve can only scrape a
--- token garrison together.
local function sizeForDraw(size, reserve, owner, zoneName)
  if reserve and reserveTotal(reserve) == 0 then
    return {
      size = 1,
      defense = math.min(1, size.defense),
      armor = math.min(1, size.armor),
      long_range_sam = false,
      medium_range_sam = false,
      point_defense = 0,
    }
  end
  local drawn = {}
  for key, value in pairs(size) do
    drawn[key] = value
  end
  drawn.point_defense = veafCampaign.pointDefenseFor(owner, zoneName)
  return drawn
end

--- Draw the zone's garrison for its owner, place it, and record it in the zone's entry.
---
--- An explicit `garrison_list` replaces the draw, for the side that declared it (`declared_side`).
--- Otherwise the zone's size class drives
--- `veafCasMission.generateCasGroup`, plus a long-range battery and a medium-range one when the class asks for them. Units
--- whose position does not suit them are dropped here, so that what is recorded is what spawns.
--- @param reserve table|nil the reserve the draw takes from, unit by unit; nil for a garrison of the
---   campaign's starting situation, which costs nothing
--- @param soldiers number|nil a helicopter capture's garrison: this many soldiers and nothing else
--- @return table|nil the recorded garrison: a list of `{ name, units = { { type, x, z, heading, alive } } }`,
---   or nil when not a single unit could be placed
function VeafCampaignZone:drawGarrison(reserve, soldiers)
  local side = veafCampaign.SIDES[self.entry.owner]
  local center = self:getCenter()
  local radius = self.entry.radius or 2000
  local placedGroups = {}

  -- the list is the garrison of the side that declared it: a side taking the zone draws its own
  local declared = self.entry.declared_side
  if soldiers then
    local units = veafCampaign.composeHelicopterGarrison(self.name .. " garrison", center, radius, soldiers, side)
    table.insert(placedGroups, { name = self.name .. " garrison", units = units })
  elseif self.entry.garrison_list and (declared == nil or declared == self.entry.owner) then
    local units = {}
    for _, definition in ipairs(explicitGroupDefinitions(self.name, self.entry.garrison_list)) do
      veafCampaign.placeGarrisonGroup(definition, center, radius, units)
    end
    table.insert(placedGroups, { name = self.name .. " garrison", units = units })
  else
    local size = sizeForDraw(self.entry.size, reserve, self.entry.owner, self.name)
    local units = veafCampaign.composeGarrison(self.name .. " garrison", center, radius, size, side)
    table.insert(placedGroups, { name = self.name .. " garrison", units = units })
    -- the batteries a zone asks for, each its own group, named so that the briefings and the wake order can tell them
    local batteries = {
      { wanted = size.long_range_sam, generate = veafCasMission.generateLongRangeAirDefenseGroup, suffix = " long-range SAM" },
      { wanted = size.medium_range_sam, generate = veafCasMission.generateMediumRangeAirDefenseGroup, suffix = " medium-range SAM" },
    }
    for _, battery in ipairs(batteries) do
      if battery.wanted then
        local name = self.name .. battery.suffix
        local batteryUnits = {}
        veafCampaign.placeGarrisonGroup(battery.generate(name, side), center, radius, batteryUnits)
        if #batteryUnits > 0 then
          table.insert(placedGroups, { name = name, units = batteryUnits })
        end
      end
    end
  end

  local garrison = {}
  for _, placed in ipairs(placedGroups) do
    local group = { name = placed.name, units = recordPlaced(placed.units, self.name, placed.name) }
    if #group.units > 0 then
      table.insert(garrison, group)
    end
  end
  if reserve then
    for _, group in ipairs(garrison) do
      for _, unit in ipairs(group.units) do
        local category = veafCampaign.reserveCategory(unit.type)
        reserve[category] = math.max(0, (reserve[category] or 0) - 1)
      end
    end
  end
  if #garrison == 0 then
    -- Recording an empty garrison would hold the zone for ever: never redrawn, and never neutral since
    -- no unit of it can die. Left undrawn, the next mission tries again.
    veaf.loggers.get(veafCampaign.Id):error("zone [%s]: no garrison unit could be placed; the draw is left for the next mission", self.name)
    self.entry.garrison = nil
    return nil
  end
  self.entry.garrison = garrison
  self:separateSam()
  veaf.loggers.get(veafCampaign.Id):info("zone [%s]: garrison drawn, %d unit(s)", self.name, self:countUnits())
  return garrison
end

--- The suffix of the group a garrison's SAM of separate pieces stands in (FEAT-CAMPAIGN-SKYNET 02).
veafCampaign.SAM_GROUP_SUFFIX = " SAM"

--- The DCS attributes of a unit type, or an empty table.
local function attributesOf(typeName)
  local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[typeName]
  return unit and unit.attribute or {}
end

--- Whether a unit type is a missile launcher that cannot track alone: it fires on a radar of another vehicle (a Hawk
--- launcher, a Kub's, a NASAMS's).
--- @param typeName string
--- @return boolean
function veafCampaign.needsSeparateRadar(typeName)
  local attributes = attributesOf(typeName)
  return attributes["SAM LL"] == true and not attributes["SAM TR"]
end

--- Whether a unit type is one piece of a SAM made of separate vehicles: a launcher that needs another vehicle's radar,
--- a radar with no weapon of its own, or a command post. Read from DCS's attributes, which are loaded with or without
--- Skynet: a Gepard, an Avenger, a Roland ADS, a Tor carry their own radar or none, and are no piece.
--- @param typeName string
--- @return boolean
function veafCampaign.isSamPiece(typeName)
  local attributes = attributesOf(typeName)
  if attributes["SAM CC"] or veafCampaign.needsSeparateRadar(typeName) then
    return true
  end
  return (attributes["SAM SR"] or attributes["SAM TR"]) and not (attributes["AA_missile"] or attributes["AA_flak"]) or false
end

--- The family of each unit type already read, by type name (`unitRole`).
local unitRoles = {}

--- A unit type's family on the web map, read from its DCS attributes (FEAT-CAMPAIGN-SITAC-UNIT-ICONS 01): `sam`, `aaa`,
--- `heavy_armor`, `light_vehicle`, `infantry` or `other`. Missiles win over guns (a Tunguska is a `sam`, a Gepard an
--- `aaa`); a SAM's radar or command post is a `sam`, and so is a MANPADS soldier: the map shows the threat. An IFV, an
--- APC, an armed or unarmed vehicle is a `light_vehicle`; artillery, an early-warning radar, a train, a type the
--- database does not know are `other`. Read once per type: the live feed asks for every unit of a batch each tick.
--- @param typeName string|nil
--- @return string
function veafCampaign.unitRole(typeName)
  if typeName == nil then
    return "other"
  end
  local role = unitRoles[typeName]
  if role then
    return role
  end
  local a = attributesOf(typeName)
  if a["AA_missile"] then
    role = "sam"
  elseif a["AA_flak"] then
    role = "aaa"
  elseif a["SAM related"] or a["SAM elements"] or a["SAM SR"] or a["SAM TR"] or a["SAM CC"] or a["SAM LL"] then
    role = "sam"
  elseif a["AAA"] then
    role = "aaa"
  elseif a["Infantry"] then
    role = "infantry"
  elseif a["Tanks"] then
    role = "heavy_armor"
  elseif a["Artillery"] or a["Indirect fire"] then
    role = "other"
  elseif a["IFV"] or a["APC"] or a["Armed vehicles"] or a["Unarmed vehicles"] or a["Trucks"] or a["Cars"] then
    role = "light_vehicle"
  else
    role = "other"
  end
  unitRoles[typeName] = role
  return role
end

--- Move the SAM of separate pieces out of the garrison's main group into a group of its own, `<zone> SAM`: under Skynet
--- a group goes dark whole, and the short-range weapons beside the SAM must stay with DCS's AI (FEAT-CAMPAIGN-SKYNET 02).
--- A main group holding no launcher that needs another vehicle's radar is left as it is: a lone acquisition radar, the
--- Dog Ear of the red groups, is no SAM. Run on a fresh draw and on a loaded save, before anything spawns: the units
--- keep their record (type, position, heading, alive), and the split is written back with the next save.
--- @return boolean true when units were moved
function VeafCampaignZone:separateSam()
  local garrison = self.entry.garrison
  local mainName = self.name .. " garrison"
  local main = nil
  for _, group in ipairs(garrison or {}) do
    if group.name == mainName then
      main = group
      break
    end
  end
  local hasSam = false
  for _, unit in ipairs(main and main.units or {}) do
    if veafCampaign.needsSeparateRadar(unit.type) then
      hasSam = true
      break
    end
  end
  if not hasSam then
    return false
  end
  local samName = self.name .. veafCampaign.SAM_GROUP_SUFFIX
  local sam = nil
  for _, group in ipairs(garrison) do
    if group.name == samName then
      sam = group
      break
    end
  end
  if not sam then
    sam = { name = samName, units = {} }
    table.insert(garrison, sam)
  end
  local kept = {}
  for _, unit in ipairs(main.units) do
    table.insert(veafCampaign.isSamPiece(unit.type) and sam.units or kept, unit)
  end
  main.units = kept
  veaf.loggers.get(veafCampaign.Id):info("zone [%s]: its SAM moved to a group of its own, [%s], %d unit(s)", self.name, samName, #sam.units)
  return true
end

--- Whether a garrison group is one of the zone's SAM sites, the groups Skynet commands (FEAT-CAMPAIGN-SKYNET 03): its SAM
--- group, a long- or medium-range battery, or any other group holding a missile launcher — a NASAMS, an IRIS-T SLM, a
--- Rapier bought in the shop. Never the garrison's main group, whose short-range weapons stay with DCS's AI, nor an
--- Avenger or a Gepard bought apart, which carry no launcher of that kind.
--- @param group table the recorded group
--- @return boolean
function VeafCampaignZone:isSamGroup(group)
  if group.name == self.name .. " garrison" then
    return false
  end
  if group.name:find("SAM$") then
    return true
  end
  for _, unit in ipairs(group.units) do
    if attributesOf(unit.type)["SAM LL"] then
      return true
    end
  end
  return false
end

--- Declare a SAM group the campaign has just spawned to its side's Skynet network (FEAT-CAMPAIGN-SKYNET 03). Skynet takes
--- the groups on the map when it starts, and the campaign spawns its garrisons later, zone by zone.
---
--- A site of that name already in the network is removed first: the campaign spawns a group again under its name (a zone
--- woken again, a SAM brought back by a delivery), and `veafSkynet.addGroupToNetwork` refuses a name the network lists.
--- The periodic sweep (`veafSkynet.removeVanishedSites`) drops a despawned site, but not one DCS reported a unit of lost:
--- that site stays as destroyed, and would hold its name against the new group for the rest of the mission.
--- @param groupName string the DCS group, just spawned
--- @param side number the DCS coalition
--- @return boolean true when declared; false when Skynet is not running
function veafCampaign.declareToSkynet(groupName, side)
  if not (veafSkynet and veafSkynet.initialized) then
    veaf.loggers.get(veafCampaign.Id):debug("[CAMPAIGN SKYNET] [%s] not declared: Skynet is not running", groupName)
    return false
  end
  local networkName = veafSkynet.defaultIADS[tostring(side)]
  local network = veafSkynet.getNetwork(networkName)
  local sites = network and network.iads and network.iads.samSites or {}
  local replaced = 0
  for index = #sites, 1, -1 do
    if sites[index].dcsName == groupName then
      veafSkynet.removeSkynetElement(sites[index], network)
      replaced = replaced + 1
    end
  end
  if replaced > 0 then
    veafSkynet.rebuildRadarCoverage(networkName)
  end
  veafSkynet.integrateMissionSpawn(groupName)
  veaf.loggers
    .get(veafCampaign.Id)
    :info("[CAMPAIGN SKYNET] [%s] declared to %s%s", groupName, tostring(networkName), replaced > 0 and ", its old site replaced" or "")
  return true
end

--- The groups of the zone's garrison bought in the shop (FEAT-CAMPAIGN-SHOP-UPGRADES 01), in the order they were.
--- @return table the garrison groups that carry an `upgrade`
function VeafCampaignZone:upgrades()
  local bought = {}
  for _, group in ipairs(self.entry.garrison or {}) do
    if group.upgrade then
      table.insert(bought, group)
    end
  end
  return bought
end

--- Add a group bought in the shop to the zone's garrison (FEAT-CAMPAIGN-SHOP-UPGRADES 01): placed as the garrison is,
--- then one of its groups like any other — saved, put to sleep and woken with the zone, reinforced, lost with it. In
--- the world at once when the zone is awake, with the rest of it when it is waking, in its record only when asleep.
--- @param upgrade string the upgrade's id, recorded on the group
--- @param definition table the group, as `veafCasMission.placeGroup` takes it
--- @return table|nil the recorded group; nil when the zone has no garrison or no unit of it could be placed
function VeafCampaignZone:addUpgrade(upgrade, definition)
  local garrison = self.entry.garrison
  if not garrison then
    return nil
  end
  local placed = {}
  veafCampaign.placeGarrisonGroup(definition, self:getCenter(), self.entry.radius or 2000, placed)
  local groupName = string.format("%s upgrade %d %s", self.name, #self:upgrades() + 1, upgrade)
  local group = {
    name = groupName,
    upgrade = upgrade,
    units = recordPlaced(placed, self.name, groupName),
  }
  if #group.units == 0 then
    veaf.loggers.get(veafCampaign.Id):error("zone [%s]: no unit of the %s bought could be placed", self.name, upgrade)
    return nil
  end
  table.insert(garrison, group)
  local groupIndex = #garrison
  if self.wakeQueue then
    table.insert(self.wakeQueue, groupIndex)
  elseif self.awake ~= false then
    self:spawnGroup(groupIndex)
  end
  veaf.loggers.get(veafCampaign.Id):info("zone [%s]: %s added to the garrison, %d unit(s)", self.name, group.name, #group.units)
  self:draw()
  return group
end

--- The name a garrison unit spawns under. Stable from one mission to the next, so a loss recorded
--- against it designates the same unit.
function veafCampaign.unitName(group, unitIndex)
  return string.format("%s #%d", group.name, unitIndex)
end

--- The last real time read from the clock file, and the mission time it was read at (`wallClock` without `os`).
veafCampaign.fileClock = nil

--- The real time as the modification time of a file written for it, when `os` is sanitized but `io` and `lfs` are not
--- (the VEAF servers, FIX-CAMPAIGN-WALLCLOCK-NO-OS). The file is written at most once per mission second: a burst of
--- deaths reuses the last measurement, which is less than a second old.
--- @return number|nil
local function fileWallClock()
  local now = timer.getTime()
  local last = veafCampaign.fileClock
  if last and now >= last.at and now - last.at < 1 then
    return last.real
  end
  local fsIo, fsLfs = veafCampaign.fileSystem()
  if not (fsIo and fsLfs) then
    return nil
  end
  local ok, real = pcall(function()
    local path = fsLfs.writedir() .. "Logs\\veafCampaign-clock.txt"
    local file = fsIo.open(path, "w")
    if not file then
      return nil
    end
    file:write(tostring(now))
    file:close()
    return fsLfs.attributes(path, "modification")
  end)
  if ok and type(real) == "number" then
    veafCampaign.fileClock = { real = real, at = now }
    return real
  end
  return nil
end

--- The real time, in seconds since 1970 (UTC), for the time of a loss (FEAT-CAMPAIGN-SITAC-LOSSES, the map's timeline):
--- unlike the mission time, it means the same after a restart. Read from `os.time`, or from the modification time of a
--- file when `os` is sanitized; nil when the scripting environment gives neither `os` nor `io` and `lfs`.
--- @return number|nil
function veafCampaign.wallClock()
  local l_os = os
  if not l_os and SERVER_CONFIG and SERVER_CONFIG.getModule then
    l_os = SERVER_CONFIG.getModule("os")
  end
  if l_os and l_os.time then
    local ok, now = pcall(l_os.time)
    if ok and type(now) == "number" then
      return now
    end
  end
  return fileWallClock()
end

--- Spawn one group of the zone's recorded garrison, without the units it has lost. A group of that name
--- already in the world is replaced by it: `coalition.addGroup` with an existing name replaces the group
--- (dcs-runtime-traps).
--- @param groupIndex number the group, in the zone's garrison
--- @param only table|nil the units to spawn, by index in the group, as their own DCS group: a delivery's (ticket 03)
--- @return number the number of units submitted to DCS
function VeafCampaignZone:spawnGroup(groupIndex, only)
  local group = self.entry.garrison and self.entry.garrison[groupIndex]
  local side = veafCampaign.SIDES[self.entry.owner]
  if not group or not side then
    return 0
  end
  local wanted = nil
  if only then
    wanted = {}
    for _, unitIndex in ipairs(only) do
      wanted[unitIndex] = true
    end
  end
  local dcsUnits = {}
  for unitIndex, unit in ipairs(group.units) do
    if unit.alive and (wanted == nil or wanted[unitIndex]) then
      local name = veafCampaign.unitName(group, unitIndex)
      -- drawn before the concrete was kept clear, or by hand: moved, and recorded where it now stands
      if veafCampaign.isOnConcrete({ x = unit.x, z = unit.z }) then
        local clear = veafCampaign.nearestOffConcrete(unit.x, unit.z)
        if clear then
          veaf.loggers.get(veafCampaign.Id):info(
            "unit [%s] moved off the airfield's concrete, %d m",
            name,
            math.floor(math.sqrt((clear.x - unit.x) ^ 2 + (clear.z - unit.z) ^ 2))
          )
          unit.x, unit.z = clear.x, clear.z
        else
          veaf.loggers.get(veafCampaign.Id):warn("unit [%s] stands on the airfield's concrete and no bare ground was found near it", name)
        end
      end
      table.insert(dcsUnits, {
        x = unit.x,
        y = unit.z,
        type = unit.type,
        name = name,
        speed = 0,
        skill = "Random",
        heading = unit.heading,
      })
      veafCampaign.unitIndex[name] = { zone = self, group = groupIndex, unit = unitIndex, side = self.entry.owner, type = unit.type }
    end
  end
  if #dcsUnits == 0 then
    return 0
  end
  local groupName = group.name
  local clusters = nil
  if only then
    -- the units a delivery brings back join the zone as a group of their own: respawning the whole group under
    -- its name recreated its 18 living units at every delivery to Saraqib (Tacview, 2026-11-17)
    self.reinforcementGroups = self.reinforcementGroups or {}
    groupName = string.format("%s +%d", group.name, #self.reinforcementGroups + 1)
    table.insert(self.reinforcementGroups, { name = groupName, group = groupIndex })
  else
    -- the whole group comes back as it was recorded: the vehicles that drove about leave their groups with it
    self:removeMobileGroups(groupIndex)
    if self:mayWander(group) then
      dcsUnits, clusters = veafCampaign.splitMobile(dcsUnits)
    end
  end
  local country = veaf.getCountryForCoalition(side)
  if #dcsUnits > 0 then
    veaf.addGroup({ country = country, category = "GROUND_UNIT", name = groupName, hidden = false, units = dcsUnits })
  end
  for clusterIndex, cluster in ipairs(clusters or {}) do
    self:spawnMobileGroup(groupIndex, clusterIndex, cluster, country)
  end
  -- the units a delivery brings back beside a group are no SAM: an air defence unit brought back respawns its group whole
  if not only and self:isSamGroup(group) then
    veafCampaign.declareToSkynet(groupName, side)
  end
  local submitted = #dcsUnits
  for _, cluster in ipairs(clusters or {}) do
    submitted = submitted + #cluster
  end
  veafCampaign.counters.spawns = veafCampaign.counters.spawns + submitted
  return submitted
end

--- Whether the vehicles of the zone's garrison drive about it: a persistent campaign's setting `garrison.behaviour`
--- (FIX-CAMPAIGN-REX-FIELD-REPORTS 01). A multi-mission campaign's garrisons stay where they were drawn.
--- @return boolean
function veafCampaign.garrisonWanders()
  return veafCampaign.isPersistent() and veafCampaign.setting("garrison", "behaviour") ~= "static"
end

--- The DCS categories of the units that drive about: armour, artillery and lorries. Infantry holds its position, a
--- fortification cannot move, and air defence stays where its radar and its SAM site were put.
veafCampaign.MOBILE_CATEGORIES = { Armor = true, Artillery = true, Unarmed = true }

--- Whether a unit type is one that drives about its zone.
--- @param typeName string
--- @return boolean
function veafCampaign.isMobileType(typeName)
  local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[typeName]
  return unit ~= nil and veafCampaign.MOBILE_CATEGORIES[unit.category] == true
end

--- Metres within which vehicles drawn together keep driving together, and how many at most: a platoon. One order sends a
--- whole DCS group to one point, so the zone's vehicles are not one pack.
veafCampaign.MOBILE_CLUSTER_RADIUS = 60
veafCampaign.MOBILE_CLUSTER_SIZE = 6

--- Share the units that drive about a zone into platoons: a unit joins the first platoon whose first unit stands within
--- `MOBILE_CLUSTER_RADIUS` and which has room, else it starts one.
--- @param units table DCS group units, `{ x, y, ... }`
--- @return table a list of platoons, each a list of units, in the order of the units
function veafCampaign.clusterUnits(units)
  local clusters = {}
  for _, unit in ipairs(units) do
    local joined = false
    for _, cluster in ipairs(clusters) do
      local anchor = cluster[1]
      if
        #cluster < veafCampaign.MOBILE_CLUSTER_SIZE
        and math.sqrt((unit.x - anchor.x) ^ 2 + (unit.y - anchor.y) ^ 2) <= veafCampaign.MOBILE_CLUSTER_RADIUS
      then
        table.insert(cluster, unit)
        joined = true
        break
      end
    end
    if not joined then
      table.insert(clusters, { unit })
    end
  end
  return clusters
end

--- Take the units that drive about a zone out of the units of a group about to spawn.
--- @param dcsUnits table the group's DCS units
--- @return table the units that stay in the group
--- @return table the platoons of the units that drive about, `clusterUnits`' answer
function veafCampaign.splitMobile(dcsUnits)
  local stay, mobile = {}, {}
  for _, unit in ipairs(dcsUnits) do
    table.insert(veafCampaign.isMobileType(unit.type) and mobile or stay, unit)
  end
  return stay, veafCampaign.clusterUnits(mobile)
end

--- Part of a zone's radius a vehicle never drives beyond: its capture is decided by who holds ground within the radius.
veafCampaign.WANDER_ZONE_FRACTION = 0.8

--- A point for a group to drive to: within `range` of where it was drawn, and within `WANDER_ZONE_FRACTION` of the zone's
--- radius from the zone's centre.
--- @param home table `{ x, z }`, where the group was drawn
--- @param range number metres
--- @param center table `{ x, z }`, the zone's centre
--- @param radius number the zone's radius, in metres
--- @param angleDraw number a number between 0 and 1: the bearing
--- @param distanceDraw number a number between 0 and 1: the distance
--- @return table `{ x, z }`
function veafCampaign.wanderTarget(home, range, center, radius, angleDraw, distanceDraw)
  local angle = angleDraw * 2 * math.pi
  local distance = range * math.sqrt(distanceDraw)
  local x, z = home.x + distance * math.cos(angle), home.z + distance * math.sin(angle)
  local limit = radius * veafCampaign.WANDER_ZONE_FRACTION
  local dx, dz = x - center.x, z - center.z
  local away = math.sqrt(dx * dx + dz * dz)
  if away > limit then
    x, z = center.x + dx * limit / away, center.z + dz * limit / away
  end
  return { x = x, z = z }
end

--- Seconds before a group's next move: between half and one and a half times the pause, so that the zone's groups do not
--- all move on the same beat.
--- @param pause number seconds
--- @param draw number a number between 0 and 1
--- @return number seconds
function veafCampaign.nextWanderDelay(pause, draw)
  return pause * (0.5 + draw)
end

--- Whether the vehicles of a recorded group drive about the zone: not a SAM site, which Skynet commands.
--- @param group table the recorded group
--- @return boolean
function VeafCampaignZone:mayWander(group)
  return veafCampaign.garrisonWanders() and not self:isSamGroup(group)
end

--- Spawn one platoon of the garrison's vehicles as a DCS group of its own, and note it for `wanderGarrison`. Its units keep
--- their names and the record they were drawn with: where they stand is not recorded.
--- @param groupIndex number the recorded group the platoon belongs to
--- @param clusterIndex number the platoon, in that group
--- @param units table its DCS units
--- @param country number the DCS country
function VeafCampaignZone:spawnMobileGroup(groupIndex, clusterIndex, units, country)
  local name = string.format("%s - mobile %d", self.entry.garrison[groupIndex].name, clusterIndex)
  veaf.addGroup({ country = country, category = "GROUND_UNIT", name = name, hidden = false, units = units })
  local x, z = 0, 0
  for _, unit in ipairs(units) do
    x, z = x + unit.x, z + unit.y
  end
  -- the group scatters by itself when attacked: DCS's own "disperse on attack", for as long as `disperse_seconds`
  local spawned = Group.getByName(name)
  if spawned then
    pcall(function()
      spawned:getController():setOption(AI.Option.Ground.id.DISPERSE_ON_ATTACK, veafCampaign.setting("garrison", "disperse_seconds"))
    end)
  end
  self.mobileGroups = self.mobileGroups or {}
  table.insert(self.mobileGroups, {
    name = name,
    group = groupIndex,
    size = #units,
    home = { x = x / #units, z = z / #units },
    nextAt = timer.getTime() + veafCampaign.nextWanderDelay(veafCampaign.setting("garrison", "pause"), math.random()),
  })
end

--- Take the platoons that drive about out of the world, those of one recorded group or all of them.
--- @param groupIndex number|nil only those of this recorded group; nil for all of them
function VeafCampaignZone:removeMobileGroups(groupIndex)
  local kept = {}
  for _, mobile in ipairs(self.mobileGroups or {}) do
    if groupIndex == nil or mobile.group == groupIndex then
      local dcsGroup = Group.getByName(mobile.name)
      if dcsGroup then
        pcall(dcsGroup.destroy, dcsGroup)
      end
    else
      table.insert(kept, mobile)
    end
  end
  self.mobileGroups = #kept > 0 and kept or nil
end

--- A point a platoon can drive to: on land or road, off the buildings.
--- @param mobile table a `mobileGroups` entry
--- @return table|nil `{ x, z }`
function VeafCampaignZone:findWanderPoint(mobile)
  local center = self:getCenter()
  local range = veafCampaign.setting("garrison", "wander_range")
  for _ = 1, veafCampaign.GARRISON_PLACEMENT_TRIES do
    local point = veafCampaign.wanderTarget(mobile.home, range, center, self.entry.radius or 2000, math.random(), math.random())
    if veaf.isTerrainValid(point, { "LAND", "ROAD" }) and not veafCampaign.isOnBuilding(point) then
      return point
    end
  end
  return nil
end

--- Metres per second a platoon drives about its zone at: 18 km/h.
veafCampaign.WANDER_SPEED = 5

--- One point of a wander route.
local function wanderPoint(position)
  return {
    x = position.x,
    y = position.z,
    type = "Turning Point",
    action = "Off Road",
    speed = veafCampaign.WANDER_SPEED,
    speed_locked = true,
    ETA = 0,
    ETA_locked = false,
  }
end

--- Send the platoons whose time has come to a new point of the zone: called at every beat. A platoon that has lost a unit
--- since its last move was attacked: it scatters on its own, and waits twice as long as that lasts before moving again.
--- @param now number the mission time
--- @return number the platoons sent
function VeafCampaignZone:wanderGarrison(now)
  if self.awake == false or not self.mobileGroups or not veafCampaign.garrisonWanders() then
    return 0
  end
  local sent = 0
  for _, mobile in ipairs(self.mobileGroups) do
    if now >= mobile.nextAt then
      mobile.nextAt = now + veafCampaign.nextWanderDelay(veafCampaign.setting("garrison", "pause"), math.random())
      local group = Group.getByName(mobile.name)
      local ok, size = pcall(function()
        return group and group:getSize()
      end)
      if ok and size and size > 0 then
        if size < mobile.size then
          mobile.size = size
          mobile.nextAt = now + 2 * veafCampaign.setting("garrison", "disperse_seconds")
        else
          local target = self:findWanderPoint(mobile)
          if target then
            local here = veaf.getAveragePosition(group)
            local from = here and { x = here.x, z = here.z } or mobile.home
            veaf.goRoute(mobile.name, { wanderPoint(from), wanderPoint(target) })
            sent = sent + 1
          end
        end
      end
    end
  end
  return sent
end

--- Take the groups the deliveries added out of the world: the garrison's own groups, spawned again, carry
--- their units.
--- @param groupIndex number|nil only those of this garrison group; nil for all of them
function VeafCampaignZone:removeReinforcementGroups(groupIndex)
  local kept = {}
  for _, added in ipairs(self.reinforcementGroups or {}) do
    if groupIndex == nil or added.group == groupIndex then
      local dcsGroup = Group.getByName(added.name)
      if dcsGroup then
        pcall(dcsGroup.destroy, dcsGroup)
      end
    else
      table.insert(kept, added)
    end
  end
  self.reinforcementGroups = #kept > 0 and kept or nil
end

--- Spawn the zone's recorded garrison, without the units it has lost.
--- @return number the number of units submitted to DCS
function VeafCampaignZone:spawnGarrison()
  self.wakeQueue = nil
  self:removeReinforcementGroups()
  local submitted = 0
  for groupIndex in ipairs(self.entry.garrison or {}) do
    submitted = submitted + self:spawnGroup(groupIndex)
  end
  self.awake = true
  return submitted
end

--- Remove the zone's garrison from the world, keeping its record: it comes back as it was when a player
--- approaches (ticket 02). Its units are unregistered **before** they are destroyed, so that whatever
--- DCS says of their removal can never read as a loss.
function VeafCampaignZone:sleep(reason)
  veafCampaign.zoneReach(self) -- measured while the units are there, and remembered
  for _, group in ipairs(self.entry.garrison or {}) do
    for unitIndex in ipairs(group.units) do
      veafCampaign.unitIndex[veafCampaign.unitName(group, unitIndex)] = nil
    end
    local dcsGroup = Group.getByName(group.name)
    if dcsGroup then
      pcall(dcsGroup.destroy, dcsGroup)
    end
  end
  self:removeReinforcementGroups()
  self:removeMobileGroups()
  self.wakeQueue = nil
  self.awake = false
  self.sleptAt = timer.getTime()
  veafCampaign.counters.sleeps = veafCampaign.counters.sleeps + 1
  veaf.loggers.get(veafCampaign.Id):info("zone [%s] sleeps: %s", self.name, reason or "put to sleep")
end

--- Bring a sleeping zone's garrison back into the world, as its record left it, a few units per beat
--- (`startSpawning`).
--- @param why string|nil what woke it, for the log
function VeafCampaignZone:wake(why)
  local alive = self:countUnits()
  veafCampaign.counters.wakes = veafCampaign.counters.wakes + 1
  veaf.loggers.get(veafCampaign.Id):info("zone [%s] wakes%s: %d unit(s)", self.name, why and (" for " .. why) or "", alive)
  self:startSpawning()
end

--- Put the zone's garrison in the world group by group, about `wake_units_per_beat` units per beat, its long- and
--- medium-range batteries and its SAM group last (ticket 06): Hama's 42 units in one go froze the server. A group is never split: a launcher in
--- another DCS group than its radar never fires.
--- @return number the units submitted now
function VeafCampaignZone:startSpawning()
  self:removeReinforcementGroups()
  local queue, last = {}, {}
  for groupIndex, group in ipairs(self.entry.garrison or {}) do
    table.insert(group.name:find("SAM$") and last or queue, groupIndex)
  end
  for _, groupIndex in ipairs(last) do
    table.insert(queue, groupIndex)
  end
  self.wakeQueue = queue
  self.awake = true
  self.awakeSince = timer.getTime()
  return self:continueSpawning()
end

--- Spawn the next groups of a garrison coming into the world (`startSpawning`); called at every beat. At least one
--- group, then more while they fit in `wake_units_per_beat`.
--- @return number the units submitted
function VeafCampaignZone:continueSpawning()
  local queue = self.wakeQueue
  if not queue then
    return 0
  end
  local budget = veafCampaign.setting("wake_units_per_beat")
  local submitted = 0
  while #queue > 0 do
    local group = self.entry.garrison and self.entry.garrison[queue[1]]
    local alive = 0
    for _, unit in ipairs(group and group.units or {}) do
      if unit.alive then
        alive = alive + 1
      end
    end
    if submitted > 0 and submitted + alive > budget then
      break
    end
    submitted = submitted + self:spawnGroup(table.remove(queue, 1))
  end
  if #queue == 0 then
    self.wakeQueue = nil
  end
  return submitted
end

--- Whether a garrison group is in the world, or still to come with the rest of a waking garrison.
--- @return boolean
function VeafCampaignZone:groupSpawned(groupIndex)
  if self.awake == false then
    return false
  end
  for _, waiting in ipairs(self.wakeQueue or {}) do
    if waiting == groupIndex then
      return false
    end
  end
  return true
end

--- Metres between two neighbouring places a unit brought back can take: wider than a vehicle's wreck.
veafCampaign.WRECK_CLEARANCE = 12

--- Radius, in metres, of the sphere `world.removeJunk` clears around the place where a unit died: a vehicle's wreck, never the
--- whole zone, which would also clear the destroyed buildings (the proof of a bombing) and the players' wrecks.
veafCampaign.WRECK_CLEAR_RADIUS = 15

--- Clear the wreck of a unit about to be brought back: `world.removeJunk` in a small sphere centred on the place where it died, else
--- on its recorded place (FEAT-CAMPAIGN-SUPPLY-STAGING 05).
--- @param unit table the unit's record, `{ x, z, diedX, diedZ, ... }`
--- @return number the wrecks cleared, 0 when the call is unavailable or fails
function veafCampaign.clearWreck(unit)
  local x, z = unit.diedX or unit.x, unit.diedZ or unit.z
  local ok, count = pcall(function()
    return world.removeJunk({
      id = world.VolumeType.SPHERE,
      params = { point = veaf.placePointOnLand({ x = x, y = 0, z = z }), radius = veafCampaign.WRECK_CLEAR_RADIUS },
    })
  end)
  unit.diedX, unit.diedZ = nil, nil
  return ok and tonumber(count) or 0
end

--- Move a unit about to be brought back off the wreck it left (FEAT-CAMPAIGN-SUPPLY-CONVOYS 01, Rex 2026-11-29: "les groupes
--- réparés réapparaissent sur les carcasses"). Each time takes the next place of a spiral around the unit's first one, so
--- that a unit destroyed and brought back again never lands on an earlier wreck either, nor wanders off the zone. The
--- place is recorded: the unit stands there from now on, and the save keeps it. Only the fallback since
--- FEAT-CAMPAIGN-SUPPLY-STAGING 05: `reinforce` clears the wreck (`clearWreck`) and uses this when that cleared nothing.
--- @param unit table the unit's record, `{ x, z, ... }`; gets `homeX`, `homeZ` and `revives`
function veafCampaign.moveAsideOfWreck(unit)
  unit.homeX = unit.homeX or unit.x
  unit.homeZ = unit.homeZ or unit.z
  unit.revives = (unit.revives or 0) + 1
  local angle = unit.revives * 2.399963 -- the golden angle: no two places line up
  local radius = veafCampaign.WRECK_CLEARANCE * math.sqrt(unit.revives)
  unit.x = unit.homeX + radius * math.cos(angle)
  unit.z = unit.homeZ + radius * math.sin(angle)
end

--- Bring back dead units of the zone's first damaged group it can pay for, aside of their wrecks: what one supply delivery
--- does (ticket 03). With `points`, only what they pay for, cheapest first: on 2026-11-17 a delivery of 2 points
--- brought a Shilka and the lorries back to Saraqib. A sleeping zone gets them back in its record, an awake one in
--- the world, as a group of their own: the living units are not respawned. An air defence unit brought back
--- respawns its whole group instead, since a launcher in another DCS group than its radar never fires.
--- @param points number|nil what the delivery carries, in resource points; nil brings the whole group back
--- @return boolean true when units were brought back, false when nothing was missing or nothing could be paid
--- @return number the points spent
function VeafCampaignZone:reinforce(points)
  for groupIndex, group in ipairs(self.entry.garrison or {}) do
    local dead = {}
    for unitIndex, unit in ipairs(group.units) do
      if not unit.alive then
        table.insert(dead, { index = unitIndex, price = veafCampaign.unitPrice(unit.type) })
      end
    end
    table.sort(dead, function(a, b)
      if a.price ~= b.price then
        return a.price < b.price
      end
      return a.index < b.index
    end)
    local revived, spent, airDefence, cleared = {}, 0, false, 0
    for _, candidate in ipairs(dead) do
      if points == nil or spent + candidate.price <= points then
        local unit = group.units[candidate.index]
        unit.alive = true
        unit.missiles = nil
        -- back on the map in its colour: its earlier death says nothing of a next one (FEAT-CAMPAIGN-SITAC-LOSSES 01)
        local name = veafCampaign.unitName(group, candidate.index)
        veafCampaign.lossTimes[name], veafCampaign.lossKillers[name] = nil, nil
        unit.diedAt = nil
        local wrecks = veafCampaign.clearWreck(unit) -- before the unit is spawned
        cleared = cleared + wrecks
        if wrecks > 0 then
          -- the wreck is gone: the unit stands where it stood before, not on the spiral of an earlier fallback
          if unit.homeX then
            unit.x, unit.z = unit.homeX, unit.homeZ
            unit.homeX, unit.homeZ, unit.revives = nil, nil, nil
          end
        else
          veafCampaign.moveAsideOfWreck(unit)
        end
        spent = spent + candidate.price
        table.insert(revived, candidate.index)
        airDefence = airDefence or veafCampaign.reserveCategory(unit.type) == "air_defense"
      end
    end
    -- a group whose cheapest dead unit costs more than the delivery leaves the points to the next damaged group
    if #revived > 0 then
      table.sort(revived)
      -- a group a waking garrison has not reached yet comes whole with it
      if self:groupSpawned(groupIndex) then
        if airDefence then
          self:removeReinforcementGroups(groupIndex)
          self:spawnGroup(groupIndex)
        else
          self:spawnGroup(groupIndex, revived)
        end
      end
      veafCampaign.counters.reinforcements = veafCampaign.counters.reinforcements + 1
      veaf.loggers.get(veafCampaign.Id):info("zone [%s]: %d wreck(s) cleared for %d unit(s) brought back", self.name, cleared, #revived)
      veaf.loggers
        .get(veafCampaign.Id)
        :info("zone [%s]: group [%s] reinforced, %d of %d dead unit(s) back, %d point(s)", self.name, group.name, #revived, #dead, spent)
      self:draw()
      return true, spent
    end
  end
  return false, 0
end

--- How many garrison units the zone has, and how many of them are alive.
--- @return number alive
--- @return number total
function VeafCampaignZone:countUnits()
  local alive, total = 0, 0
  for _, group in ipairs(self.entry.garrison or {}) do
    for _, unit in ipairs(group.units) do
      total = total + 1
      if unit.alive then
        alive = alive + 1
      end
    end
  end
  return alive, total
end

--- Record the loss of one garrison unit; a zone left without any turns neutral.
--- @param groupIndex number the group, in the zone's garrison
--- @param unitIndex number the unit, in its group
function VeafCampaignZone:onUnitLost(groupIndex, unitIndex, point)
  local group = self.entry.garrison and self.entry.garrison[groupIndex]
  local unit = group and group.units[unitIndex]
  if not unit or not unit.alive then
    return -- already recorded: DCS sends both a dead and a lost event for the same unit
  end
  unit.alive = false
  if point then
    unit.diedX, unit.diedZ = point.x, point.z -- where the wreck is: a vehicle that wandered is not at its recorded place
  end
  -- when it died, for the sitac's losses (FEAT-CAMPAIGN-SITAC-LOSSES 01): kept for the running mission only, not in its record
  veafCampaign.lossTimes[veafCampaign.unitName(group, unitIndex)] = timer.getTime()
  unit.diedAt = veafCampaign.wallClock() -- the real time, saved with the record: it survives a restart (the timeline)
  self.lastLossAt = timer.getTime() -- under fire: no delivery reinforces it for a while (ticket 03)
  if self:countUnits() == 0 then
    self:becomeNeutral()
  end
end

--- The zone has lost its whole garrison: it belongs to nobody, and waits to be captured.
function VeafCampaignZone:becomeNeutral()
  local former = self.entry.owner
  -- its wrecks outlive the garrison records dropped below, until the end of the mission (FEAT-CAMPAIGN-SITAC-LOSSES 01)
  for _, group in ipairs(self.entry.garrison or {}) do
    for index, unit in ipairs(group.units or {}) do
      local name = veafCampaign.unitName(group, index)
      local x, z = unit.diedX or unit.x, unit.diedZ or unit.z
      if not unit.alive and x and z and not veafCampaign.lossNames[name] then
        veafCampaign.lossNames[name] = true
        table.insert(veafCampaign.missionLosses, {
          side = former,
          kind = "garrison",
          type = unit.type,
          group = group.name,
          name = name,
          x = x,
          z = z,
          zone = self.name,
          at = veafCampaign.lossTimes[name],
          time = unit.diedAt,
        })
      end
    end
  end
  self.entry.owner = "neutral"
  self.entry.garrison = nil
  self.entry.reach = nil -- the air defence remembered went with its garrison
  veafCampaign.setAirbaseCoalition(self, coalition.side.NEUTRAL, true)
  veafCampaign.setObjectiveLogistics(self, coalition.side.NEUTRAL, false)
  veaf.loggers.get(veafCampaign.Id):info("zone [%s] lost its garrison and is now neutral (was %s)", self.name, former)
  veafCampaign.debug("ZONE", "[%s] neutral, lost by %s", self.name, tostring(former))
  veafCampaign.announceToBoth(veaf.t("campaign.zone_neutral", veafCampaign.zoneTitle(self.name)), 15)
  veafCampaign.planAssaults(self, timer.getTime())
  veafCampaign.buildAssaultMenu()
  veafCampaign.drawTerritory()
  veafCampaign.notify("neutral", self, former)
  veafCampaign.checkOutcome()
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Factory buildings (FEAT-DYNAMIC-CAMPAIGN ticket 11)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- How the players read a zone's name: with the number of its waypoint in their flight plan when it has one,
--- "Taftanaz (WP 7)" (David, 2026-11-16: "the waypoint numbers, everywhere, as in Foothold").
--- @param name string the zone's name
--- @return string
function veafCampaign.zoneTitle(name)
  local zone = veafCampaign.zones[name]
  local waypoint = zone and zone.entry.waypoint
  if waypoint then
    return veaf.t("campaign.zone_with_waypoint", name, waypoint)
  end
  return name
end

--- Whether the zone is a factory: a few buildings that make its owner's resources.
function VeafCampaignZone:isFactory()
  return self.entry.kind == "factory"
end

--- Whether the zone is a depot of the supply network.
function VeafCampaignZone:isDepot()
  return self.entry.kind == "depot"
end

--- Whether the zone has buildings to destroy: a factory, and a depot since FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 02.
function VeafCampaignZone:hasStructures()
  return self:isFactory() or self:isDepot()
end

--- Whether the zone works as a depot: a depot with a building standing. Its buildings all destroyed, it is an
--- ordinary node — it stores nothing, shortens no hop, supplies nothing from itself — until they are rebuilt
--- (David, 2026-11-17: Saraqib supplied itself "in 0 s" while its factory reached it, invulnerable).
function VeafCampaignZone:isWorkingDepot()
  return self:isDepot() and (self.entry.structures == nil or self:structuresStanding() > 0)
end

--- A depot whose buildings are all down counts the time towards their rebuild, and rebuilds them all after
--- `network.depot_rebuild_seconds`, for the side that holds the zone then.
--- @param elapsed number seconds since the last call
--- @return boolean whether it was rebuilt now
function VeafCampaignZone:followDepot(elapsed)
  if not (self:isDepot() and self.entry.structures) or self:structuresStanding() > 0 then
    self.entry.depot_down_seconds = nil
    return false
  end
  self.entry.depot_down_seconds = (self.entry.depot_down_seconds or 0) + elapsed
  if self.entry.depot_down_seconds < veafCampaign.setting("network", "depot_rebuild_seconds") then
    return false
  end
  if not veafCampaign.SIDES[self.entry.owner] then
    return false -- nobody to rebuild it: the next owner will
  end
  for _, structure in ipairs(self.entry.structures) do
    structure.alive = true
  end
  self.entry.depot_down_seconds = nil
  self:spawnStructures()
  veaf.loggers.get(veafCampaign.Id):info("depot [%s]: its buildings rebuilt by %s, a depot again", self.name, self.entry.owner)
  veafCampaign.debug("ZONE", "depot [%s] rebuilt by %s", self.name, self.entry.owner)
  self:draw()
  return true
end

--- The name a factory building spawns under: stable from one load to the next, so a loss recorded against
--- it designates the same building.
function veafCampaign.structureName(zone, index)
  return string.format("%s building #%d", zone.name, index)
end

--- Draw the factory's buildings once and record them: `factory.buildings` of `factory.types`, in a row
--- `STRUCTURE_SPACING` apart, on open ground within half the zone's radius.
--- @return table the recorded buildings
function VeafCampaignZone:drawStructures()
  local types = self:isDepot() and veafCampaign.setting("network", "depot_types") or veafCampaign.setting("factory", "types")
  local count = self:isDepot() and veafCampaign.setting("network", "depot_buildings") or veafCampaign.setting("factory", "buildings")
  local center, radius = self:getCenter(), self.entry.radius or 2000
  local spacing = veafCampaign.STRUCTURE_SPACING
  local anchor = { x = center.x, z = center.z }
  for _ = 1, veafCampaign.GARRISON_PLACEMENT_TRIES do
    local position = veaf.findPointInZone(center, radius / 2, false)
    if position then
      local candidate = { x = position.x, z = position.z or position.y }
      local clear = true
      for index = 1, count do
        local point = { x = candidate.x + (index - 1) * spacing, z = candidate.z }
        if not veaf.isTerrainValid(point, "LAND") or veafCampaign.isOnConcrete(point) then
          clear = false
          break
        end
      end
      anchor = candidate
      if clear then
        break
      end
    end
  end
  local structures = {}
  for index = 1, count do
    table.insert(structures, {
      type = types[(index - 1) % #types + 1],
      x = anchor.x + (index - 1) * spacing,
      z = anchor.z,
      heading = 0,
      alive = true,
    })
  end
  self.entry.structures = structures
  veaf.loggers.get(veafCampaign.Id):info("%s [%s]: %d building(s) drawn", self.entry.kind, self.name, count)
  return structures
end

--- Where the factory's buildings stand: the middle of their row, or the zone's centre without any.
function VeafCampaignZone:structuresCenter()
  local structures = self.entry.structures or {}
  if #structures == 0 then
    return self:getCenter()
  end
  local x, z = 0, 0
  for _, structure in ipairs(structures) do
    x, z = x + structure.x, z + structure.z
  end
  return { x = x / #structures, y = 0, z = z / #structures }
end

--- Where a bomber should drop: the middle of the densest cluster of live garrison units, within `radius` metres of
--- each other. A zone's centre is no aim: an airfield's is its runway, where no garrison unit stands, and a carpet laid
--- there killed nothing (Rex, 2026-11-29).
--- @param radius number metres within which units count as one cluster
--- @return table|nil `{ x, y, z }`, nil when no garrison unit is alive
function VeafCampaignZone:garrisonAim(radius)
  local live = {}
  for _, group in ipairs(self.entry.garrison or {}) do
    for _, unit in ipairs(group.units) do
      if unit.alive then
        table.insert(live, unit)
      end
    end
  end
  local best, bestCount = nil, 0
  for _, centre in ipairs(live) do
    local cluster = {}
    for _, other in ipairs(live) do
      if (other.x - centre.x) ^ 2 + (other.z - centre.z) ^ 2 <= radius * radius then
        table.insert(cluster, other)
      end
    end
    if #cluster > bestCount then
      best, bestCount = cluster, #cluster
    end
  end
  if not best then
    return nil
  end
  local x, z = 0, 0
  for _, unit in ipairs(best) do
    x, z = x + unit.x, z + unit.z
  end
  return { x = x / #best, y = 0, z = z / #best }
end

--- The mission-table category of a static type: a depot's warehouse and tank are "Warehouses", a factory's
--- workshop "Fortifications", as the DCS unit database files them.
--- @param typeName string
--- @return string
function veafCampaign.staticCategory(typeName)
  local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[typeName]
  if unit and unit.category == "Warehouse" then
    return "Warehouses"
  end
  return "Fortifications"
end

--- Put one building in the world for the side it was last spawned for: standing, or as a wreck. A static of
--- that name already there is taken away first, unregistered so that its removal never reads as a loss.
--- @param index number the building, in the zone's list
--- @return boolean whether it was submitted
function VeafCampaignZone:spawnStructure(index)
  local structure = self.entry.structures and self.entry.structures[index]
  local side = veafCampaign.SIDES[self.entry.structures_side or ""]
  if not (structure and side) then
    return false
  end
  local name = veafCampaign.structureName(self, index)
  veafCampaign.structureIndex[name] = nil
  local existing = StaticObject.getByName(name)
  if existing then
    pcall(existing.destroy, existing)
  end
  veafDcsSpawner.addStatic({
    country = veaf.getCountryForCoalition(side),
    category = veafCampaign.staticCategory(structure.type),
    type = structure.type,
    name = name,
    x = structure.x,
    y = structure.z,
    heading = structure.heading or 0,
    dead = not structure.alive,
  })
  if structure.alive then
    veafCampaign.structureIndex[name] = { zone = self, index = index }
  end
  return true
end

--- Put the factory's buildings in the world for its owner; a neutral factory keeps the side it had.
--- @return number the buildings submitted
function VeafCampaignZone:spawnStructures()
  if veafCampaign.SIDES[self.entry.owner] then
    self.entry.structures_side = self.entry.owner
  end
  local submitted = 0
  for index in ipairs(self.entry.structures or {}) do
    if self:spawnStructure(index) then
      submitted = submitted + 1
    end
  end
  return submitted
end

--- How many of the factory's buildings stand, and how many it has.
--- @return number standing
--- @return number total
function VeafCampaignZone:structuresStanding()
  local standing, total = 0, 0
  for _, structure in ipairs(self.entry.structures or {}) do
    total = total + 1
    if structure.alive then
      standing = standing + 1
    end
  end
  return standing, total
end

--- Record the loss of one building.
function VeafCampaignZone:onStructureLost(index)
  local structure = self.entry.structures and self.entry.structures[index]
  if not structure or not structure.alive then
    return
  end
  structure.alive = false
  structure.down_seconds = 0 -- counts, with the campaign's clock, towards `factory.rebuild_seconds`
  self.lastLossAt = timer.getTime() -- a building lost is under fire too (FEAT-CAMPAIGN-SUPPLY-STAGING 04)
  veafCampaign.structureIndex[veafCampaign.structureName(self, index)] = nil
  veafCampaign.counters.structuresLost = veafCampaign.counters.structuresLost + 1
  local standing, total = self:structuresStanding()
  veaf.loggers.get(veafCampaign.Id):info("%s [%s]: a building destroyed, %d of %d standing", self.entry.kind, self.name, standing, total)
  if self:isDepot() and standing == 0 then
    self.entry.depot_down_seconds = 0
    if veafCampaignLogistics and veafCampaignLogistics.depotStores then
      veafCampaignLogistics.depotStores[self.name] = 0 -- its store burnt with it
    end
    veaf.loggers.get(veafCampaign.Id):info(
      "depot [%s]: its buildings destroyed, an ordinary node for %d s",
      self.name,
      veafCampaign.setting("network", "depot_rebuild_seconds")
    )
    veafCampaign.debug("ZONE", "depot [%s] destroyed", self.name)
    veafCampaign.announceToBoth(veaf.t("campaign.depot_destroyed", veafCampaign.zoneTitle(self.name)), 15)
    self:draw()
  end
  veafCampaign.notify("structure_lost", self, index)
end

--- Count the time each destroyed building of a factory has been down, towards `factory.rebuild_seconds`: the campaign's clock,
--- saved with the zone (FEAT-CAMPAIGN-SUPPLY-STAGING 03).
--- @param elapsed number seconds since the last call
function VeafCampaignZone:followFactory(elapsed)
  if not self:isFactory() then
    return
  end
  for _, structure in ipairs(self.entry.structures or {}) do
    if not structure.alive then
      structure.down_seconds = (structure.down_seconds or 0) + elapsed
    end
  end
end

--- Whether a destroyed building has been down for `factory.rebuild_seconds`: a delivery may rebuild it.
--- @param structure table
--- @return boolean
local function structureRebuildable(structure)
  return not structure.alive and (structure.down_seconds or 0) >= veafCampaign.setting("factory", "rebuild_seconds")
end

--- Whether a factory has a destroyed building a delivery may rebuild now.
--- @return boolean
function VeafCampaignZone:hasBuildingToRebuild()
  if not self:isFactory() then
    return false
  end
  for _, structure in ipairs(self.entry.structures or {}) do
    if structureRebuildable(structure) then
      return true
    end
  end
  return false
end

--- Whether a delivery could repair something of the zone now: a garrison unit, or a building past its delay. A building still
--- in its delay is damage no helicopter can mend: none is sent for it.
--- @return boolean
function VeafCampaignZone:isRepairable()
  return self:garrisonDamaged() or self:hasBuildingToRebuild()
end

--- Rebuild the factory's first destroyed building that has been down long enough (`factory.rebuild_seconds`): what a supply
--- delivery does once the garrison is whole, one building per delivery. A depot's buildings come back only all together, after their
--- delay (`followDepot`).
--- @return boolean whether one was rebuilt
function VeafCampaignZone:repairStructure()
  if not self:isFactory() then
    return false
  end
  for index, structure in ipairs(self.entry.structures or {}) do
    if structureRebuildable(structure) then
      structure.alive = true
      structure.down_seconds = nil
      self:spawnStructure(index)
      veafCampaign.counters.reinforcements = veafCampaign.counters.reinforcements + 1
      veaf.loggers.get(veafCampaign.Id):info("factory [%s]: building #%d rebuilt", self.name, index)
      self:draw()
      return true
    end
  end
  return false
end

--- What the map adds to a zone's label for its kind: a factory's buildings standing, a depot's name.
function VeafCampaignZone:kindSuffix()
  if self:isFactory() and self.entry.structures then
    local fed = veafCampaignLogistics and veafCampaignLogistics.active and veafCampaignLogistics.fedBy(self) or {}
    local feeds = #fed > 0 and veaf.t("campaign.map_factory_feeds", table.concat(fed, ", ")) or ""
    return veaf.t("campaign.map_factory", self:structuresStanding()) .. feeds
  elseif self:isDepot() and self.entry.structures then
    return veaf.t("campaign.map_depot", self:structuresStanding())
  end
  return ""
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Capture (ticket 04)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Whether a CTLD 2 crate of that name exists: crates are static objects that CTLD keeps a registry of.
local function isCtldCrate(name)
  if not (CTLDCrateManager and CTLDCrateManager.getInstance) then
    return false
  end
  local ok, manager = pcall(CTLDCrateManager.getInstance)
  return ok and manager and manager.crates and manager.crates[name] ~= nil or false
end

--- Whether an object found in a zone holds it for its coalition: a ground unit that is active, a
--- helicopter on the ground, or a CTLD crate. Aircraft in flight never do, and neither does a wreck.
function veafCampaign.holdsGround(object, isStatic)
  if object.isExist and not object:isExist() then
    return false
  end
  if object.getLife and object:getLife() < 1 then
    return false -- a destroyed object can still be found, and still answers its coalition (dcs-runtime-traps)
  end
  if isStatic then
    return isCtldCrate(object:getName())
  end
  if object.isActive and not object:isActive() then
    return false -- a late-activated unit is "there" for isExist, not on the ground (dcs-runtime-traps)
  end
  if not veaf.isCombatant(object) then
    return false -- a CSAR pilot, immortal, would keep a zone contested for ever (2026-11-16, Menagh)
  end
  local category = object:getDesc().category
  if category == Unit.Category.GROUND_UNIT then
    return true
  end
  return category == Unit.Category.HELICOPTER and not object:inAir()
end

--- The objects that hold ground in the zone right now: the one definition of "in the zone", for the
--- capture and for the convoy that becomes the garrison alike.
---
--- It is what `world.searchObjects` finds in the zone's sphere, with its slack, and not filtered to the
--- exact radius. That search overshoots: on Kolkhida, 2026-10-08, it found a convoy in a 2000 m zone whose
--- nearest unit stood 2117 m from the centre, and 40 s later returned its nine units at 2036 to 2077 m
--- (dcs-runtime-traps). The capture trusted it and the absorption
--- measured the exact distance, so the convoy took Poti and was not found in it: a garrison was drawn from
--- the reserve under the convoy. Filtering both to the exact radius would agree too, but a convoy halted at
--- the zone's edge — the very case measured — would then never take the zone at all. A few percent beyond
--- the circle drawn on the map is the lesser wrong, as long as both questions get the same answer.
--- @return table the objects, each `{ object = DCS object, side = coalition, name = string }`
function VeafCampaignZone:groundHolders()
  local holders = {}
  local volume = { id = world.VolumeType.SPHERE, params = { point = self:getCenter(), radius = self.entry.radius or 2000 } }
  local function visit(isStatic)
    return function(object)
      if object and veafCampaign.holdsGround(object, isStatic) then
        local helicopter = not isStatic and object:getDesc().category == Unit.Category.HELICOPTER
        table.insert(
          holders,
          { object = object, side = object:getCoalition(), name = tostring(object:getName()), helicopter = helicopter, static = isStatic }
        )
      end
      return true
    end
  end
  world.searchObjects(Object.Category.UNIT, volume, visit(false))
  world.searchObjects(Object.Category.STATIC, volume, visit(true))
  return holders
end

--- Which coalitions hold ground in the zone right now.
--- @return table `{ [coalition.side.BLUE] = "name of the first object found", ... }`
--- @return table `{ [coalition.side.BLUE] = true, ... }` for the sides holding it with more than landed helicopters
function VeafCampaignZone:sidesPresent()
  local present, groundForces = {}, {}
  for _, holder in ipairs(self:groundHolders()) do
    present[holder.side] = present[holder.side] or holder.name
    if not holder.helicopter then
      groundForces[holder.side] = true
    end
  end
  return present, groundForces
end

--- How long a side must hold a neutral zone alone to take it: `capture_seconds`, or, in a persistent campaign,
--- `helicopter_capture_seconds` when it holds it with landed helicopters only.
--- @param byHelicopter boolean
--- @return number seconds
function veafCampaign.captureSeconds(byHelicopter)
  if byHelicopter and veafCampaign.isPersistent() then
    return veafCampaign.setting("helicopter_capture_seconds")
  end
  return veafCampaign.data.capture_seconds or veafCampaign.CAPTURE_SECONDS
end

--- What a player reads of a running capture: the time left until the zone is taken, `4 min 30 s`, `8 min`, `45 s`,
--- never below zero. The map and the situation used to show the time held so far, which said nothing of when it ends
--- (FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT ticket 01).
--- @param capture table the zone's `entry.capture`: `side`, `seconds` held, `byHelicopter`
--- @return string
function veafCampaign.captureTimeLeft(capture)
  return veafCampaign.timeLeftText(veafCampaign.captureSeconds(capture.byHelicopter) - (capture.seconds or 0))
end

--- A time left as a player reads it: `4 min 30 s`, `8 min`, `45 s`, never below zero.
--- @param left number seconds
--- @return string
function veafCampaign.timeLeftText(left)
  left = math.max(0, math.ceil(left))
  local minutes, seconds = math.floor(left / 60), left % 60
  if minutes == 0 then
    return string.format("%d s", seconds)
  elseif seconds == 0 then
    return string.format("%d min", minutes)
  end
  return string.format("%d min %d s", minutes, seconds)
end

--- The campaign's timers running on a zone, each by the mission time it ends (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 08):
--- the sitac block carries them as they are, the situation tells the time left of the ones a side may know.
--- - `capture_ends`, `capture_side`: the zone taken, if the side holding it alone stays (everybody sees a capture);
--- - `rebuilt_at`, `rebuild_kind`: a depot whose buildings are all down rebuilt by itself (`network.depot_rebuild_seconds`),
---   or the first destroyed building of a factory a delivery may rebuild (`factory.rebuild_seconds`);
--- - `assaults`: each assault convoy announced on the zone, `{ side, from, at }` it leaves at: only its side knows;
--- - `bans`: each sortie a side gave up sending to the zone after its failures, `{ kind, side, ends }`: the game master's.
--- @param zone table
--- @param now number the mission time
--- @return table the timers, an empty table when none runs
function veafCampaign.zoneTimers(zone, now)
  local entry, timers = zone.entry, {}
  if entry.capture then
    timers.capture_side = entry.capture.side
    timers.capture_ends = now + math.max(0, veafCampaign.captureSeconds(entry.capture.byHelicopter) - (entry.capture.seconds or 0))
  end
  local depotLeft = entry.depot_down_seconds and veafCampaign.setting("network", "depot_rebuild_seconds") - entry.depot_down_seconds
  if zone:isDepot() and depotLeft then
    -- past its delay with nobody holding the zone, it waits for the next owner: no time left to tell
    if depotLeft > 0 then
      timers.rebuild_kind, timers.rebuilt_at = "depot", now + depotLeft
    end
  elseif zone:isFactory() then
    local delay = veafCampaign.setting("factory", "rebuild_seconds")
    for _, structure in ipairs(entry.structures or {}) do
      local left = delay - (structure.down_seconds or 0)
      if not structure.alive and left > 0 and (not timers.rebuilt_at or now + left < timers.rebuilt_at) then
        timers.rebuild_kind, timers.rebuilt_at = "factory", now + left
      end
    end
  end
  for _, pending in pairs(veafCampaign.pendingAssaults) do
    if pending.to == zone.name then
      timers.assaults = timers.assaults or {}
      table.insert(timers.assaults, { side = pending.side, from = pending.from, at = pending.at })
    end
  end
  for key, failure in pairs(veafCampaign.failures) do
    local kind, side, target = string.match(key, "^(%S+) (%S+) (.+)$")
    if target == zone.name and (failure.bannedUntil or 0) > now then
      timers.bans = timers.bans or {}
      table.insert(timers.bans, { kind = kind, side = side, ends = failure.bannedUntil })
    end
  end
  -- pairs has no order: the sitac block and the situation read the same, save after save
  table.sort(timers.assaults or {}, function(a, b)
    return a.side < b.side
  end)
  table.sort(timers.bans or {}, function(a, b)
    return a.kind .. a.side < b.kind .. b.side
  end)
  return timers
end

--- What the situation adds to a zone's line of its timers, for a side: a depot or a factory rebuilt, and the side's own
--- assault convoys announced. A capture has its own words (`campaign.situation.capture`); a ban is the game master's.
--- @param zone table
--- @param side string|nil the side reading; nil reads no assault
--- @param now number the mission time
--- @return string
function veafCampaign.timersText(zone, side, now)
  local timers, text = veafCampaign.zoneTimers(zone, now), ""
  if timers.rebuilt_at then
    text = text .. veaf.t("campaign.situation.rebuild_" .. timers.rebuild_kind, veafCampaign.timeLeftText(timers.rebuilt_at - now))
  end
  for _, assault in ipairs(timers.assaults or {}) do
    if assault.side == side then
      text = text
        .. veaf.t(
          "campaign.situation.assault",
          veaf.t("campaign.side." .. assault.side),
          veafCampaign.zoneTitle(assault.from),
          veafCampaign.timeLeftText(assault.at - now)
        )
    end
  end
  return text
end

--- Advance the capture of a neutral zone by one beat. One side alone runs the clock; both sides stop
--- it; nobody left cancels it; the clock reaching `capture_seconds` captures the zone.
--- @param elapsed number seconds since the last check
function VeafCampaignZone:checkCapture(elapsed)
  if self.entry.owner ~= "neutral" or veafCampaign.over then
    self.presence = nil
    return
  end
  local present, groundForces = self:sidesPresent()
  local blue, red = present[coalition.side.BLUE], present[coalition.side.RED]
  local presence = (blue and red and string.format("contested: blue (%s), red (%s)", blue, red))
    or (blue and string.format("blue (%s)", blue))
    or (red and string.format("red (%s)", red))
    or "nobody"
  if presence ~= self.presence then
    -- said once per change, so a capture that does not happen can be read in dcs.log
    self.presence = presence
    veaf.loggers.get(veafCampaign.Id):info("neutral zone [%s] held by %s", self.name, presence)
  end
  if blue and red then
    return -- contested: the clock stops where it is
  end
  local side = (blue and "blue") or (red and "red") or nil
  if not side then
    self.entry.capture = nil
    return
  end
  local capture = self.entry.capture
  if not capture or capture.side ~= side then
    capture = { side = side, seconds = 0 }
    self.entry.capture = capture
  end
  capture.seconds = capture.seconds + elapsed
  local byHelicopter = not groundForces[veafCampaign.SIDES[side]]
  capture.byHelicopter = byHelicopter or nil
  if capture.seconds >= veafCampaign.captureSeconds(byHelicopter) then
    -- a token garrison, like the longer delay, belongs to the persistent campaign's helicopter captures
    self:capturedBy(side, byHelicopter and veafCampaign.isPersistent() and "helicopter" or nil)
  end
end

--- The zone is captured: it changes owner, its airbase follows, the new owner's garrison is drawn
--- and spawned, and everybody is told.
--- @param side string
--- @param how string|nil "helicopter" when landed helicopters alone took it: the garrison is a token one, what a
---   helicopter carries (2026-11-16: the two zones red took by helicopter cost it 128 points of its 225)
function VeafCampaignZone:capturedBy(side, how)
  self.entry.owner = side
  self.entry.capture = nil
  self.entry.reach = nil -- the former owner's air defence is not the captor's
  veafCampaign.setAirbaseCoalition(self, veafCampaign.SIDES[side], true)
  veafCampaign.setObjectiveLogistics(self, veafCampaign.SIDES[side], false)
  -- an assault convoy that took the zone stays as its garrison: paid once, from the reserve, when it left
  if not veafCampaign.absorbConvoy(self, side) then
    veaf.loggers
      .get(veafCampaign.Id)
      :info("zone [%s]: no assault convoy of %s in it, its garrison is drawn from the reserve", self.name, side)
    if how == "helicopter" then
      self:drawGarrison({}, veafCampaign.setting("helicopter_garrison"))
    else
      self:drawGarrison(veafCampaign.reserveOf(side))
    end
    veafCampaign.payGarrison(self, side, how == "helicopter" and veafCampaign.setting("helicopter_garrison") or nil)
    self:startSpawning() -- Afrin's 24 units at once on 2026-11-17: spread like a wake (ticket 06)
  end
  if self:isFactory() then
    for _, structure in ipairs(self.entry.structures or {}) do
      if not structure.alive then
        structure.down_seconds = 0 -- a captor does not rebuild at once a factory it took in ruins
      end
    end
  end
  if self:hasStructures() then
    self:spawnStructures() -- what stands of it now works for its new owner
  end
  veafCampaign.drawTerritory()
  veaf.loggers.get(veafCampaign.Id):info("zone [%s] captured by %s", self.name, side)
  veafCampaign.debug("ZONE", "[%s] captured by %s", self.name, side)
  veafCampaign.announceToBoth(veaf.t("campaign.zone_captured", veafCampaign.zoneTitle(self.name), veaf.t("campaign.side." .. side)), 15)
  for key, pending in pairs(veafCampaign.pendingAssaults) do
    if pending.to == self.name then
      veafCampaign.pendingAssaults[key] = nil -- nothing left to take
    end
  end
  veafCampaign.buildAssaultMenu()
  veafCampaign.notify("captured", self, side)
  veafCampaign.realtimeCaptured(self, side)
  veafCampaign.checkOutcome()
end

--- Pay a captured zone's new garrison from its side's resources (ticket 12); a side that cannot gets the
--- token garrison instead and pays what it has left — a zone without a garrison would be held for ever.
--- @param zone table
--- @param side string
--- @param soldiers number|nil a helicopter capture's garrison: the token one stays these soldiers (ticket 08)
function veafCampaign.payGarrison(zone, side, soldiers)
  if
    not zone.entry.garrison or veafCampaign.pay(side, veafCampaign.garrisonPrice(zone.entry.garrison), "essential", "garrison", "garrison")
  then
    return
  end
  veaf.loggers.get(veafCampaign.Id):info("zone [%s]: %s cannot pay its garrison, a token one is drawn", zone.name, side)
  zone:drawGarrison({}, soldiers)
  veafCampaign.pay(side, veafCampaign.garrisonPrice(zone.entry.garrison), "partial", "garrison", "garrison")
end

--- Make an airfield zone's airbase follow its owner. Both calls exist in the scripting API
--- (`Airbase.setCoalition`, `Airbase.autoCapture`); what they do to dynamic slots and warehouses is
--- still to be measured in game, so each is guarded rather than trusted. The airbase's CTLD logistics
--- follow too (FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS 02): on 2026-12-07 Taftanaz, red in the .miz and
--- blue in the campaign, was taken for a capture and waited for ground troops nobody put there.
--- @param zone table the zone
--- @param side number the DCS coalition
--- @param announce boolean|nil true to tell both sides of the logistics change (a capture), false at load
function veafCampaign.setAirbaseCoalition(zone, side, announce)
  local name = zone.entry.airbase
  if not name then
    return
  end
  local airbase = Airbase.getByName(name)
  if not airbase then
    veaf.loggers.get(veafCampaign.Id):warn("zone [%s]: no airbase named [%s]", zone.name, name)
    return
  end
  if airbase.autoCapture then
    pcall(airbase.autoCapture, airbase, false)
  end
  if airbase.setCoalition then
    pcall(airbase.setCoalition, airbase, side)
  end
  if veafTransportMission and veafTransportMission.followCampaignOwner then
    veafTransportMission.followCampaignOwner(name, side, announce == true)
  end
end

--- Whether the zone stands on an airdrome, which has its own CTLD logistic zone (`setAirbaseCoalition`).
--- A FARP or a helipad has no runway: it is an objective like a town.
--- @param zone table the zone
--- @return boolean
function veafCampaign.hasRunway(zone)
  local airbase = zone.entry.airbase and Airbase.getByName(zone.entry.airbase)
  if not airbase then
    return false
  end
  return pcall(function()
    assert(airbase:getDesc().category == Airbase.Category.AIRDROME)
  end)
end

--- Make the CTLD logistic zone of an objective without a runway follow its owner
--- (FEAT-CAMPAIGN-OBJECTIVE-LOGISTICS): open at once at load, after two minutes of the owner's troops on a
--- capture, closed when the side loses it. Rex, on 2026-12-07, saw no green zone on a captured objective.
--- @param zone table the zone
--- @param side number the DCS coalition
--- @param atLoad boolean true when the campaign loads its state
function veafCampaign.setObjectiveLogistics(zone, side, atLoad)
  if not (veafTransportMission and veafTransportMission.followCampaignObjective) then
    return
  end
  if not (zone.entry.x and zone.entry.z) or veafCampaign.hasRunway(zone) then
    return
  end
  veafTransportMission.followCampaignObjective(
    zone.name,
    zone:getCenter(),
    zone.entry.radius,
    side,
    atLoad,
    veafCampaign.zoneTitle(zone.name)
  )
end

--- Turn DCS's own capture off on every airfield of the map: in a persistent campaign the campaign alone
--- decides who owns one. On 2026-11-16 Minakh's airfield, which no zone stands on, went blue on its own as a
--- blue convoy drove to Menagh 2.3 km away, while the zone, neutral, followed its own rule. The airfields of
--- the zones are set to their owner besides (`setAirbaseCoalition`); FARPs and ships are left alone.
function veafCampaign.freezeAirfields()
  local ok, airbases = pcall(world.getAirbases)
  for _, airbase in ipairs(ok and airbases or {}) do
    local isAirfield = pcall(function()
      assert(airbase:getDesc().category == Airbase.Category.AIRDROME)
    end)
    if isAirfield and airbase.autoCapture then
      pcall(airbase.autoCapture, airbase, false)
    end
  end
end

--- The share of the garrison still alive, in percent; 0 for a zone with none.
function VeafCampaignZone:strengthPercent()
  local alive, total = self:countUnits()
  if total == 0 then
    return 0
  end
  return math.floor(alive * 100 / total + 0.5)
end

--- What the map shows of the zone; a change of it is what makes the zone redrawn.
function VeafCampaignZone:mapLabel()
  local capture = self.entry.capture
  if capture then
    return veaf.t(
      "campaign.map_label_capture",
      veafCampaign.zoneTitle(self.name),
      veaf.t("campaign.side." .. capture.side),
      veafCampaign.captureTimeLeft(capture)
    )
  end
  if self.entry.owner == "neutral" then
    return veaf.t("campaign.map_label_neutral", veafCampaign.zoneTitle(self.name))
  end
  return veaf.t("campaign.map_label", veafCampaign.zoneTitle(self.name), self:strengthPercent())
end

--- Whether the zone is revealed to the players' side now (FEAT-DYNAMIC-CAMPAIGN ticket 08).
--- Revealed is the « informed » level (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY): the garrison is known, not its units.
function veafCampaign.isRevealed(zone)
  return (zone.revealedUntil or 0) > timer.getTime()
end

--- Whether the players' side sees the zone's units one by one now, the « detected » level (FEAT-CAMPAIGN-SITAC-ENEMY-
--- VISIBILITY): a low pass, a drone or a JTAC. A detected zone is revealed too, for at least as long.
function veafCampaign.isDetected(zone)
  return (zone.detectedUntil or 0) > timer.getTime()
end

--- The intelligence the players' side has on the zone now, for the sitac block: the highest level and its seconds left.
--- @param zone table
--- @return table|nil `{ level = "detected"|"informed", seconds }`, nil when the zone is neither
function veafCampaign.intelOf(zone)
  local now = timer.getTime()
  if veafCampaign.isDetected(zone) then
    return { level = "detected", seconds = math.floor(zone.detectedUntil - now) }
  end
  if veafCampaign.isRevealed(zone) then
    return { level = "informed", seconds = math.floor(zone.revealedUntil - now) }
  end
  return nil
end

--- Whether a zone's strength is hidden from a side: in a persistent campaign that hides garrisons
--- (`intel.hidden`), an enemy zone the players' side has not revealed — or, with `detail`, not detected.
--- @param zone table
--- @param side string "blue" or "red"
--- @param detail boolean|nil ask about the detected level rather than the informed one
function veafCampaign.hidesFrom(zone, side, detail)
  local known
  if detail then
    known = veafCampaign.isDetected(zone)
  else
    known = veafCampaign.isRevealed(zone)
  end
  return veafCampaign.isPersistent()
    and veafCampaign.setting("intel", "hidden") == true
    and side == veafCampaign.playerSide()
    and veafCampaign.SIDES[zone.entry.owner] ~= nil
    and zone.entry.owner ~= side
    and not known
end

--- The composition of a zone's live garrison, air defence first, then by type name.
--- @param zone table
--- @return table a list of `{ type, count }`
function veafCampaign.garrisonComposition(zone)
  local counts, order = {}, {}
  for _, group in ipairs(zone.entry.garrison or {}) do
    for _, unit in ipairs(group.units or {}) do
      if unit.alive then
        if not counts[unit.type] then
          counts[unit.type] = 0
          table.insert(order, unit.type)
        end
        counts[unit.type] = counts[unit.type] + 1
      end
    end
  end
  table.sort(order, function(a, b)
    local airA = veafCampaign.reserveCategory(a) == "air_defense"
    local airB = veafCampaign.reserveCategory(b) == "air_defense"
    if airA ~= airB then
      return airA
    end
    return a < b
  end)
  local composition = {}
  for _, typeName in ipairs(order) do
    table.insert(composition, { type = typeName, count = counts[typeName] })
  end
  return composition
end

--- What a side sees of the zone on the map.
function VeafCampaignZone:labelFor(side)
  if veafCampaign.hidesFrom(self, side) then
    return veaf.t("campaign.map_label_hidden", veafCampaign.zoneTitle(self.name)) .. self:kindSuffix()
  end
  return self:mapLabel() .. self:kindSuffix()
end

--- Draw the zone on the F10 map: a circle coloured by owner, for everybody, and its label — for
--- everybody too, unless garrisons are hidden, in which case each side gets its own. Nothing is redrawn
--- while the owner and the labels stay the same.
--- @return boolean true when the zone was (re)drawn
function VeafCampaignZone:draw()
  local blueLabel, redLabel = self:labelFor("blue"), self:labelFor("red")
  local signature = self.entry.owner .. "|" .. blueLabel .. "|" .. redLabel
  if signature == self.drawnSignature then
    return false
  end
  for _, id in ipairs(self.markIds or {}) do
    trigger.action.removeMark(id)
  end
  local colors = veafCampaign.COLORS[self.entry.owner] or veafCampaign.COLORS.neutral
  local center = self:getCenter()
  local circleId = veaf.getUniqueIdentifier()
  trigger.action.circleToAll(-1, circleId, center, self.entry.radius or 2000, colors.line, colors.fill, 1, true)
  self.markIds = { circleId }
  local labels = { { -1, blueLabel } }
  if blueLabel ~= redLabel then
    labels = { { coalition.side.BLUE, blueLabel }, { coalition.side.RED, redLabel } }
  end
  for _, label in ipairs(labels) do
    local labelId = veaf.getUniqueIdentifier()
    trigger.action.textToAll(label[1], labelId, center, { 0, 0, 0, 1 }, { 1, 1, 1, 0.5 }, 12, true, label[2])
    table.insert(self.markIds, labelId)
  end
  self.drawnSignature = signature
  veafCampaign.counters.drawings = veafCampaign.counters.drawings + 1
  return true
end

--- Draw one dashed line per connection between two zones. Connections do not change during a mission.
function veafCampaign.drawConnections()
  for _, connection in ipairs(veafCampaign.data.connections or {}) do
    local a, b = veafCampaign.zones[connection[1]], veafCampaign.zones[connection[2]]
    if a and b and a.placed and b.placed then
      trigger.action.lineToAll(-1, veaf.getUniqueIdentifier(), a:getCenter(), b:getCenter(), { 1, 1, 1, 0.8 }, 2, true)
    end
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Territory cells (FEAT-DYNAMIC-CAMPAIGN ticket 18)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Fill colours of a territory cell, by owner: faint, under the zones' own circles.
veafCampaign.TERRITORY_COLORS = {
  blue = { 0, 0, 1, 0.07 },
  red = { 1, 0, 0, 0.07 },
  neutral = { 0.5, 0.5, 0.5, 0.05 },
}

--- Colour of the front: the edges between two cells of different owners.
veafCampaign.FRONT_COLOR = { 0.1, 0.1, 0.1, 0.8 }

--- Colour of the hatches along the front, on each side's own side of it: strong, where the fill is faint.
veafCampaign.HATCH_COLORS = {
  blue = { 0, 0, 1, 0.9 },
  red = { 1, 0, 0, 0.9 },
}

--- The hatches along one edge of the front, on one side of it: short strokes slanted at 45°, every
--- `territory.hatch_spacing` metres, `territory.hatch_length` long, pointing into the cell of `site`.
--- @param from table one end of the edge, `{ x, z }`
--- @param to table the other end
--- @param site table the site of the cell the hatches go into
--- @return table the strokes, `{ { from = { x, z }, to = { x, z } } }`
function veafCampaign.frontHatches(from, to, site)
  local spacing = veafCampaign.setting("territory", "hatch_spacing")
  local reach = veafCampaign.setting("territory", "hatch_length") / math.sqrt(2)
  local dx, dz = to.x - from.x, to.z - from.z
  local length = math.sqrt(dx * dx + dz * dz)
  if length == 0 then
    return {}
  end
  dx, dz = dx / length, dz / length
  -- the normal to the edge, turned towards the cell's own site
  local nx, nz = -dz, dx
  if (site.x - from.x) * nx + (site.z - from.z) * nz < 0 then
    nx, nz = -nx, -nz
  end
  local strokes = {}
  for t = spacing / 2, length, spacing do
    local base = { x = from.x + dx * t, z = from.z + dz * t }
    table.insert(strokes, { from = base, to = { x = base.x + (nx + dx) * reach, z = base.z + (nz + dz) * reach } })
  end
  return strokes
end

--- Keep the part of a convex polygon nearer `a` than `b`. Each vertex carries `edge`, the label of the edge
--- from it to the next one; the new edge along the bisector gets `label`.
--- @param polygon table `{ { x, z, edge } }`, in order
--- @param a table the site the cell belongs to, `{ x, z }`
--- @param b table the other site
--- @param label any what the new edge is labelled with: the other site's index
--- @return table the clipped polygon
function veafCampaign.clipByBisector(polygon, a, b, label)
  local mx, mz = (a.x + b.x) / 2, (a.z + b.z) / 2
  local dx, dz = b.x - a.x, b.z - a.z
  local function beyond(p)
    return (p.x - mx) * dx + (p.z - mz) * dz
  end
  local result = {}
  for index, p in ipairs(polygon) do
    local q = polygon[index % #polygon + 1]
    local sp, sq = beyond(p), beyond(q)
    local function cut(edge)
      local t = sp / (sp - sq)
      table.insert(result, { x = p.x + t * (q.x - p.x), z = p.z + t * (q.z - p.z), edge = edge })
    end
    if sp <= 0 then
      table.insert(result, { x = p.x, z = p.z, edge = p.edge })
      if sq > 0 then
        cut(label) -- leaving the half-plane: what follows runs along the bisector
      end
    elseif sq <= 0 then
      cut(p.edge) -- entering it again, on the original edge
    end
  end
  return result
end

--- The Voronoi cell of each site, within the sites' bounding box widened by `margin`: the box clipped by the
--- bisector with every other site. An edge labelled with a site's index borders that site's cell; an edge
--- with no label is the box's.
--- @param sites table `{ { x, z } }`
--- @param margin number metres
--- @return table one polygon per site, in the sites' order
function veafCampaign.voronoiCells(sites, margin)
  local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
  for _, site in ipairs(sites) do
    minX, maxX = math.min(minX, site.x), math.max(maxX, site.x)
    minZ, maxZ = math.min(minZ, site.z), math.max(maxZ, site.z)
  end
  local cells = {}
  for index, site in ipairs(sites) do
    local cell = {
      { x = minX - margin, z = minZ - margin },
      { x = maxX + margin, z = minZ - margin },
      { x = maxX + margin, z = maxZ + margin },
      { x = minX - margin, z = maxZ + margin },
    }
    for other, neighbour in ipairs(sites) do
      if other ~= index and #cell > 0 and (neighbour.x ~= site.x or neighbour.z ~= site.z) then
        cell = veafCampaign.clipByBisector(cell, site, neighbour, other)
      end
    end
    cells[index] = cell
  end
  return cells
end

--- Whether the territory is drawn: a persistent campaign with `territory.enabled`.
function veafCampaign.territoryEnabled()
  return veafCampaign.isPersistent() and veafCampaign.setting("territory", "enabled") == true
end

--- Tint the F10 map by owner: each zone's Voronoi cell filled in its owner's colour, as a fan of triangles
--- (a three-point free-form polygon is what fills reliably), and the front drawn between cells of different
--- owners. Redrawn only when an owner changed.
--- @return boolean whether it was (re)drawn
function veafCampaign.drawTerritory()
  if not veafCampaign.territoryEnabled() then
    return false
  end
  local zones, sites, owners = {}, {}, {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      table.insert(zones, zone)
      table.insert(sites, { x = zone.entry.x, z = zone.entry.z })
      table.insert(owners, zone.entry.owner)
    end
  end
  local signature = table.concat(owners, "|")
  if signature == veafCampaign.territorySignature or #sites == 0 then
    return false
  end
  for _, id in ipairs(veafCampaign.territoryMarks or {}) do
    trigger.action.removeMark(id)
  end
  veafCampaign.territoryMarks = {}
  local function vec3(p)
    return { x = p.x, y = 0, z = p.z }
  end
  local cells = veafCampaign.voronoiCells(sites, veafCampaign.setting("territory", "margin"))
  for index, cell in ipairs(cells) do
    local fill = veafCampaign.TERRITORY_COLORS[owners[index]] or veafCampaign.TERRITORY_COLORS.neutral
    for k = 2, #cell - 1 do
      local id = veaf.getUniqueIdentifier()
      trigger.action.markupToAll(7, -1, id, vec3(cell[1]), vec3(cell[k]), vec3(cell[k + 1]), { 0, 0, 0, 0 }, fill, 0, true)
      table.insert(veafCampaign.territoryMarks, id)
    end
    for k, vertex in ipairs(cell) do
      local other = vertex.edge
      local nextVertex = cell[k % #cell + 1]
      if other and other > index and owners[other] ~= owners[index] then
        local id = veaf.getUniqueIdentifier()
        trigger.action.lineToAll(-1, id, vec3(vertex), vec3(nextVertex), veafCampaign.FRONT_COLOR, 1, true)
        table.insert(veafCampaign.territoryMarks, id)
      end
      -- hatches on this cell's side of the front, in its owner's colour: the fill alone is too faint to read
      local hatch = veafCampaign.HATCH_COLORS[owners[index]]
      if other and hatch and owners[other] ~= owners[index] then
        for _, stroke in ipairs(veafCampaign.frontHatches(vertex, nextVertex, sites[index])) do
          local id = veaf.getUniqueIdentifier()
          trigger.action.lineToAll(-1, id, vec3(stroke.from), vec3(stroke.to), hatch, 1, true)
          table.insert(veafCampaign.territoryMarks, id)
        end
      end
    end
  end
  veafCampaign.territorySignature = signature
  veafCampaign.counters.territoryDrawings = veafCampaign.counters.territoryDrawings + 1
  return true
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Assault convoys (FEAT-OPPOSITION-SCALES-WITH-PLAYERS ticket 04)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The zones connected to this one, in the order the connections are declared.
--- @param zoneName string
--- @return table the neighbouring zones
function veafCampaign.neighbours(zoneName)
  local found = {}
  for _, connection in ipairs(veafCampaign.data.connections or {}) do
    local other = (connection[1] == zoneName and connection[2]) or (connection[2] == zoneName and connection[1]) or nil
    local zone = other and veafCampaign.zones[other]
    if zone and zone.placed then
      table.insert(found, zone)
    end
  end
  return found
end

--- Seconds before an assault leaves: the campaign's delay, shortened when the opposition is sized for
--- more than four players (eight players, half the delay).
function veafCampaign.assaultDelay()
  local delay = veafCampaign.data.assault_seconds or veafCampaign.ASSAULT_SECONDS
  local level = veafOpposition and veafOpposition.getLevel and veafOpposition.getLevel()
  if level and level > 4 then
    delay = delay * 4 / level
  end
  return delay
end

--- Whether a convoy of that side is already on its way to that zone.
local function convoyUnderway(side, target)
  for _, record in ipairs(veafCampaign.convoys) do
    if record.side == side and record.to == target and not record.ended and record.kind ~= "supply" then
      return true
    end
  end
  return false
end

--- The rule: a neutral zone is the target of every side that holds a neighbour of it. The convoy leaves
--- from the first such neighbour, after `assaultDelay()`; one at a time per side and target.
---
--- In a persistent campaign, only the sides of `dynamic.attacks` send these on their own: on 2026-11-16 blue's AI
--- sent a free convoy to Menagh three minutes after the players had paid 300 credits for the same assault.
--- @param target table the neutral zone
--- @param now number the mission time
function veafCampaign.planAssaults(target, now)
  if veafCampaign.data.assault_convoys == false or target.entry.owner ~= "neutral" or not target.placed then
    return
  end
  for _, neighbour in ipairs(veafCampaign.neighbours(target.name)) do
    local side = neighbour.entry.owner
    local key = target.name .. "|" .. side
    local allowed = not veafCampaign.isPersistent() or veafCampaign.sideListed("attacks", side)
    if allowed and veafCampaign.SIDES[side] and not veafCampaign.pendingAssaults[key] and not convoyUnderway(side, target.name) then
      veafCampaign.pendingAssaults[key] = { side = side, from = neighbour.name, to = target.name, at = now + veafCampaign.assaultDelay() }
      veaf.loggers.get(veafCampaign.Id):info("%s will send an assault convoy from [%s] to [%s]", side, neighbour.name, target.name)
    end
  end
end

--- What failed lately, by `kind side target`: `{ count, bannedUntil }` (ticket 04).
veafCampaign.failures = {}

local function failureKey(kind, side, target)
  return string.format("%s %s %s", kind, side, target)
end

--- Remember that a side's sortie of a kind ("helicopter", "convoy") to a zone failed; after `route_failures` in a
--- row, the side sends no more of them there for `route_failure_seconds`.
--- @param kind string
--- @param side string
--- @param from string the zone it left, for the log
--- @param target string the zone it was sent to
--- @param why string for the log
function veafCampaign.recordFailure(kind, side, from, target, why)
  local key = failureKey(kind, side, target)
  local entry = veafCampaign.failures[key] or { count = 0 }
  entry.count = entry.count + 1
  veafCampaign.failures[key] = entry
  local logger = veaf.loggers.get(veafCampaign.Id)
  logger:info("%s %s from [%s] to [%s] failed (%s): %d in a row", side, kind, tostring(from), target, why, entry.count)
  if entry.count >= veafCampaign.setting("route_failures") then
    entry.count = 0
    entry.bannedUntil = timer.getTime() + veafCampaign.setting("route_failure_seconds")
    logger:info("%s sends no %s to [%s] for %d s", side, kind, target, veafCampaign.setting("route_failure_seconds"))
    veafCampaign.debug("DECISION", "%s gives up sending a %s to [%s] for a while: it failed twice", side, kind, target)
  end
end

--- Forget a side's failures of a kind to a zone: one got through.
function veafCampaign.recordSuccess(kind, side, target)
  veafCampaign.failures[failureKey(kind, side, target)] = nil
end

--- Whether a side has given up sending a kind of sortie to a zone for now (`recordFailure`).
--- @return boolean
function veafCampaign.givenUp(kind, side, target)
  local entry = veafCampaign.failures[failureKey(kind, side, target)]
  return entry ~= nil and (entry.bannedUntil or 0) > timer.getTime()
end

--- Send the assaults that are due, if they still make sense: the source still held by its side. In a persistent
--- campaign an assault counts against the side's convoy cap (`convoyRoom`): when the cap is reached it waits for a
--- free place instead of leaving (FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS 01).
--- @param now number the mission time
function veafCampaign.launchDueAssaults(now)
  local due = {}
  for key, pending in pairs(veafCampaign.pendingAssaults) do
    if pending.at <= now then
      table.insert(due, key)
    end
  end
  table.sort(due)
  for _, key in ipairs(due) do
    local pending = veafCampaign.pendingAssaults[key]
    veafCampaign.pendingAssaults[key] = nil
    local from, to = veafCampaign.zones[pending.from], veafCampaign.zones[pending.to]
    -- checked again when due: a convoy of the side, bought by the players meanwhile, may already drive there
    if
      from
      and to
      and from.entry.owner == pending.side
      and to.entry.owner ~= pending.side
      and not convoyUnderway(pending.side, to.name)
      and not veafCampaign.givenUp("convoy", pending.side, to.name)
    then
      if
        veafCampaign.isPersistent()
        and not veafCampaign.convoyRoom(pending.side, "assault " .. key, "send its assault on [" .. to.name .. "]")
      then
        veafCampaign.pendingAssaults[key] = pending
      else
        veafCampaign.forgetTold("assault " .. key)
        veafCampaign.sendConvoy(pending.side, from, to)
      end
    end
  end
end

--- The groups of a convoy: its own, and its unarmed vehicles once the convoy watch split them off (`veafGroundAI`,
--- FEAT-CONVOY-UNDER-FIRE), which respawns them under new names.
local function convoyGroupNames(record)
  local names = { record.name }
  local handler = veafGroundAI and veafGroundAI.convoysByGroupName and veafGroundAI.convoysByGroupName[record.name]
  if handler and handler.unarmedGroupName then
    table.insert(names, handler.unarmedGroupName)
  end
  return names
end

--- The live DCS units of a convoy: its group, and its unarmed vehicles once the convoy watch split them
--- off (`veafGroundAI`, FEAT-CONVOY-UNDER-FIRE), which respawns them under new names.
--- @param record table the convoy's record
--- @return table the units
function veafCampaign.convoyUnits(record)
  local names = convoyGroupNames(record)
  local units = {}
  for _, name in ipairs(names) do
    local group = Group.getByName(name)
    if group and group:isExist() then
      for _, unit in ipairs(group:getUnits() or {}) do
        -- the pathfinding unit a spawned convoy carries for its first seconds is not the campaign's:
        -- counted, its removal would read as a loss
        local fixer = veafUnits and unit and unit:getTypeName() == veafUnits.DefaultPathfindingUnitType
        if unit and not fixer and unit:isExist() and unit:getLife() >= 1 then
          table.insert(units, unit)
          -- known by its name, for its loss: a dead vehicle's object often no longer says its group (FEAT-CAMPAIGN-SITAC-LOSSES 01)
          local okName, unitName = pcall(unit.getName, unit)
          if okName and unitName and veafCampaign.convoyVehicleNames then
            veafCampaign.convoyVehicleNames[unitName] = { record = record, type = unit:getTypeName() }
          end
        end
      end
    end
  end
  return units
end

local function typesOf(units)
  local types = {}
  for _, unit in ipairs(units) do
    table.insert(types, unit:getTypeName())
  end
  table.sort(types)
  return types
end

local function removeAxis(record)
  for _, key in ipairs({ "axisId", "intelAxisId" }) do
    if record[key] then
      trigger.action.removeMark(record[key])
      record[key] = nil
    end
  end
end

--- The coalition opposed to a convoy's side.
local function otherCoalition(side)
  return veafCampaign.SIDES[side] == coalition.side.BLUE and coalition.side.RED or coalition.side.BLUE
end

--- Once its intelligence delay has passed, tell the other side of a convoy still on the road: the
--- message and the line on its map, together, once (FEAT-CAMPAIGN-INTEL-DELAY).
--- @param record table the convoy's record
--- @param now number the mission time
function veafCampaign.reportConvoy(record, now)
  if record.reported or record.ended or now < record.intelAt then
    return
  end
  record.reported = true
  local other = otherCoalition(record.side)
  record.intelAxisId = veaf.getUniqueIdentifier()
  trigger.action.lineToAll(other, record.intelAxisId, record.axisFrom, record.axisTo, veafCampaign.AXIS_COLORS[record.side], 1, true)
  veafCampaign.announce(
    veafCampaign.enemyOf(record.side),
    "intel",
    veaf.t(
      record.kind == "supply" and "campaign.supply_sent_enemy" or "campaign.convoy_sent_enemy",
      veafCampaign.zoneTitle(record.from),
      veafCampaign.zoneTitle(record.to)
    ),
    20
  )
end

--- When each player's unit last heard the reminder below, by unit name: a slot raises a birth and a player-enter
--- event together, and the pilot hears it once.
veafCampaign.remindedAt = {}

--- A player takes a slot: his group hears of the enemy columns already reported to his side and still on the road,
--- with the distance to their target as `followConvoyProgress` last measured it. `reportConvoy` tells a column once,
--- at its departure; a pilot who joined later never heard of it (FIX-CAMPAIGN-CONVOY-INTEL-REMINDER, Jisr al-Shughur,
--- 2026-12-11). Nothing is sent when there is no such column.
--- @param event table the S_EVENT_BIRTH or S_EVENT_PLAYER_ENTER_UNIT as veafEventHandler hands it over
function veafCampaign.onPlayerBirth(event)
  local unit = veafCampaign.playerUnitOf(event)
  if not unit then
    return
  end
  local okSide, coalitionId = pcall(unit.getCoalition, unit)
  local okName, name = pcall(unit.getName, unit)
  local okGroup, group = pcall(unit.getGroup, unit)
  if not (okSide and okName and okGroup and group) then
    return
  end
  local now = timer.getTime()
  if veafCampaign.remindedAt[name] and now - veafCampaign.remindedAt[name] < 10 then
    return
  end
  local side
  for key, id in pairs(veafCampaign.SIDES) do
    if id == coalitionId then
      side = key
    end
  end
  if not side then
    return
  end
  local lines = {}
  for _, record in ipairs(veafCampaign.convoys) do
    if record.side ~= side and record.reported and not record.ended then
      local kind = record.kind == "supply" and "supply" or "assault"
      table.insert(
        lines,
        veaf.t(
          "campaign.convoy_on_road",
          veaf.t("campaign.convoy_kind." .. kind),
          veafCampaign.zoneTitle(record.from),
          veafCampaign.zoneTitle(record.to)
        )
          .. (record.lastDistance and veaf.t("campaign.convoy_distance_left", math.floor(record.lastDistance / 1000 + 0.5)) or "")
      )
    end
  end
  if #lines == 0 then
    return
  end
  veafCampaign.remindedAt[name] = now
  trigger.action.outTextForGroup(
    group:getID(),
    veaf.t("campaign.speaker.intel") .. veaf.t("campaign.convoys_on_road") .. table.concat(lines),
    20
  )
end

--- Take a convoy off the road: its units leave the world, its place under the convoy cap is free, and what was paid
--- for its survivors from the side's resources goes back to them.
--- @param record table the convoy's record
--- @param reason string why, for the log
function veafCampaign.retireConvoy(record, reason)
  local survivors = typesOf(veafCampaign.convoyUnits(record))
  record.ended = true
  record.alive = {}
  removeAxis(record)
  for _, name in ipairs(convoyGroupNames(record)) do
    local group = Group.getByName(name)
    if group and group:isExist() then
      group:destroy()
    end
  end
  -- as a restart does (applySave): the survivors go back to the reserve they were taken from, and their price
  -- into the side's resources, bought or not, or each retired convoy empties the counter-attacks' reserve
  -- a supply convoy took nothing from the reserve: what comes back to the stock is the share of its points that the
  -- survivors stand for, nothing once it has arrived (the zone took it)
  local supply = record.kind == "supply"
  local reserve = not supply and veafCampaign.reserveOf(record.side)
  if reserve then
    for _, unitType in ipairs(survivors) do
      local category = veafCampaign.reserveCategory(unitType)
      reserve[category] = (reserve[category] or 0) + 1
    end
  end
  local refund = veafCampaign.unitsPrice(survivors)
  if supply then
    refund = record.arrived and 0 or veafCampaign.convoyWorth(record.cost, #record.sent, #survivors)
    record.refunded = refund
  end
  if refund > 0 and veafCampaignLogistics and veafCampaignLogistics.active then
    veafCampaignLogistics.credit(record.side, refund, "refund")
  end
  record.retired = reason
  veaf.loggers
    .get(veafCampaign.Id)
    :info("%s convoy [%s] to [%s] retired: %s, %d point(s) back", record.kind or "assault", record.name, record.to, reason, refund)
  veafCampaign.debug("DECISION", "%s convoy [%s] to [%s] retired: %s", record.side, record.name, record.to, reason)
end

--- The convoy watch's handler of a convoy (`veafGroundAI`), or nil.
local function convoyHandler(record)
  return veafGroundAI and veafGroundAI.convoysByGroupName and veafGroundAI.convoysByGroupName[record.name]
end

--- Whether a convoy to retire may leave the world now (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 07): no player within
--- `wake_radius` of any of its vehicles, and no contact for `retire_quiet_seconds`. Until then it stays in play.
---
--- A contact is a shot fired or taken, or an enemy newly seen (`lastFireExchanged`, `lastSighting`). Not the watch's
--- clock nor the convoy's own pushes: on 2026-11-21 an assault convoy pushed every two minutes onto an enemy in sight it
--- never reached, never fired, and each push kept it "in contact" to the end of the evening
--- (FIX-CAMPAIGN-CONVOY-STUCK-IN-CONTACT).
--- @param record table the convoy's record
--- @param now number the mission time
--- @return boolean
--- @return string|nil what keeps it, when it may not
function veafCampaign.convoyMayLeave(record, now)
  local units = veafCampaign.convoyUnits(record)
  if #units == 0 then
    return true
  end
  local handler = convoyHandler(record)
  local touched = handler and math.max(handler.lastSighting or -math.huge, handler.lastFireExchanged or -math.huge)
  if touched and now - touched < veafCampaign.setting("retire_quiet_seconds") then
    return false, "in contact"
  end
  local radius = veafCampaign.setting("wake_radius")
  for _, player in ipairs(veafCampaign.playerPoints()) do
    for _, unit in ipairs(units) do
      local point = unit:getPoint()
      local dx, dz = point.x - player.x, point.z - player.z
      if dx * dx + dz * dz <= radius * radius then
        return false, "a player near"
      end
    end
  end
  return true
end

--- A convoy of a persistent campaign that will not arrive frees its place: its target is its side's already (a
--- helicopter took it first), it has been on the road `convoy_timeout`, or it fell back for `fall_back_seconds`.
--- On 2026-11-16 two red convoys held both places of `max_convoys` for more than an hour, and red sent no
--- counter-attack all that time. Decided once; the convoy leaves when `convoyMayLeave` says so, never in front of a
--- player (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 07).
--- @param record table the convoy's record
--- @param now number the mission time
function veafCampaign.checkConvoyGoal(record, now)
  if record.ended or not veafCampaign.isPersistent() then
    return
  end
  if not record.retiring then
    if veafCampaign.convoyFellBack(record) then
      record.fallingBackSince = record.fallingBackSince or now
    else
      record.fallingBackSince = nil
    end
    local target = veafCampaign.zones[record.to]
    local failure = nil
    -- a supply convoy drives to a zone of its own side: that is no reason to retire it, nor is a failure to record
    local supply = record.kind == "supply"
    if target and target.entry.owner == record.side and not supply then
      record.retiring = "its target is its side's already"
    elseif record.sentAt and now - record.sentAt >= (record.timeout or veafCampaign.setting("convoy_timeout")) then
      record.retiring = string.format("not arrived after %d min", math.floor((now - record.sentAt) / 60))
      failure = not supply and "not arrived" or nil
    elseif record.fallingBackSince and now - record.fallingBackSince >= veafCampaign.setting("fall_back_seconds") then
      -- an assault that falls back ends: it drove the Hatay assault back home under a player's fire (2026-11-17)
      record.retiring = "it fell back under fire"
      failure = not supply and "fell back" or nil
    end
    if not record.retiring then
      return
    end
    if failure then
      veafCampaign.recordFailure("convoy", record.side, record.from, record.to, failure)
    end
  end
  local leaves, keeper = veafCampaign.convoyMayLeave(record, now)
  if leaves then
    veafCampaign.retireConvoy(record, record.retiring)
  elseif record.keptBy ~= keeper then
    record.keptBy = keeper
    veafCampaign.debug(
      "DECISION",
      "%s convoy [%s] to [%s] to retire (%s) stays: %s",
      record.side,
      record.name,
      record.to,
      record.retiring,
      keeper
    )
  end
end

--- Whether the convoy watch (`veafGroundAI`) made an assault convoy fall back.
--- @return boolean
function veafCampaign.convoyFellBack(record)
  local handler = convoyHandler(record)
  return handler ~= nil and ConvoyUnitHandler ~= nil and handler.state == ConvoyUnitHandler.STATE_FALLING_BACK
end

--- Count what is left of a convoy; a convoy with nobody left has ended.
--- @param record table the convoy's record
function veafCampaign.refreshConvoy(record)
  if record.ended then
    return
  end
  record.alive = typesOf(veafCampaign.convoyUnits(record))
  if #record.alive == 0 then
    record.ended = true
    removeAxis(record)
    veaf.loggers.get(veafCampaign.Id):info("%s convoy [%s] to [%s] destroyed", record.kind or "assault", record.name, record.to)
    veafCampaign.notify("convoy_destroyed", record)
  end
end

--- The tanks and infantry fighting vehicles a side can send in an assault, in the mission's era: every
--- type of `veafCasMission.ARMOR_TYPES` for that side and era that DCS classes as one of
--- `ASSAULT_ARMOR_ATTRIBUTES`, in the order of the table, each once.
--- @param side number the DCS coalition
--- @return table the type names
function veafCampaign.assaultArmorTypes(side)
  local byLevel = veafCasMission.ARMOR_TYPES[side] and veafCasMission.ARMOR_TYPES[side][veaf.config.era] or {}
  local found, seen = {}, {}
  for level = 1, 5 do
    for _, typeName in ipairs(byLevel[level] or {}) do
      if not seen[typeName] then
        seen[typeName] = true
        local unit = veafUnits.findDcsUnit(typeName)
        for _, attribute in ipairs(veafCampaign.ASSAULT_ARMOR_ATTRIBUTES) do
          if unit and unit.attribute and unit.attribute[attribute] then
            table.insert(found, typeName)
            break
          end
        end
      end
    end
  end
  return found
end

--- How many armoured vehicles an assault brings: two per level of its source zone's `armor`, plus two —
--- 4 from an `outpost`, 6 from an `airfield`.
--- @param size table the source zone's size class
--- @return number
function veafCampaign.assaultArmorCount(size)
  return 2 * ((size.armor or 1) + 1)
end

--- The armour of an assault convoy, drawn at random among the side's tanks and IFVs of the era; nil when
--- the era has none, and the convoy then takes the armour platoon `veafSpawn.spawnConvoy` generates.
--- @param side number the DCS coalition
--- @param size table the source zone's size class
--- @return table|nil the type names
function veafCampaign.composeAssaultArmor(side, size)
  local candidates = veafCampaign.assaultArmorTypes(side)
  if #candidates == 0 then
    return nil
  end
  local armor = {}
  for _ = 1, veafCampaign.assaultArmorCount(size) do
    table.insert(armor, candidates[math.random(#candidates)])
  end
  return armor
end

--- Send an assault convoy along a connection: tanks and IFVs after the source zone's size class, a few
--- trucks and a gun or two of air defence, drawn from the side's reserve unit by unit, on the road to the
--- target with the convoy watch.
---
--- Until FIX-ASSAULT-CONVOY-FINDINGS the armour was `veafSpawn.spawnConvoy`'s generated platoon, half the
--- convoy's size give or take 20 %: with two trucks, 0 or 1 vehicle, and the source zone's whole air
--- defence level twice over — on Kolkhida, 2026-10-08, Gepard ×2, Chaparral, Linebacker and two trucks.
--- In a persistent campaign the AI's convoy is paid from its side's resources (ticket 12): its armour and
--- trucks are priced before it leaves and it stays home when the side cannot pay them; what actually left
--- is paid once it is on the road. A convoy the players bought (`purchased`) was paid in credits.
--- @param side string "blue" or "red"
--- @param from table the zone it leaves from
--- @param to table the zone it goes to
--- @param purchased boolean|nil true for a convoy the players paid for
--- @return table|nil the convoy's record, or nil when none could be sent
function veafCampaign.sendConvoy(side, from, to, purchased)
  local reserve = veafCampaign.reserveOf(side)
  if reserve and reserveTotal(reserve) == 0 then
    veaf.loggers.get(veafCampaign.Id):info("%s has nothing left in reserve for an assault from [%s] to [%s]", side, from.name, to.name)
    return nil
  end
  local size = from.entry.size or { defense = 1, armor = 1 }
  local armor = veafCampaign.composeAssaultArmor(veafCampaign.SIDES[side], size)
  local estimate = veafCampaign.unitsPrice(armor) + veafCampaign.ASSAULT_TRUCKS * veafCampaign.UNIT_PRICES.unarmed
  if not purchased and not veafCampaign.canPay(side, estimate) then
    veaf.loggers.get(veafCampaign.Id):info("%s cannot pay an assault from [%s] to [%s] (%d points)", side, from.name, to.name, estimate)
    return nil
  end
  local destination = "CAMPAIGN " .. to.name
  local target = to:getCenter()
  veafNamedPoints.addPoint(destination, { x = target.x, y = target.y, z = target.z })
  local name = veafCampaign.uniqueConvoyName(from.name .. " - " .. to.name .. " assault")
  local country = veaf.getCountryForCoalition(veafCampaign.SIDES[side])
  local groupName = veafSpawn.spawnConvoy(
    from:getCenter(),
    name,
    nil,
    math.min(500, from.entry.radius or 2000),
    country,
    veafCampaign.SIDES[side],
    0,
    5,
    veafCampaign.convoySpeed("assault"),
    false,
    false,
    destination,
    math.min(veafCampaign.ASSAULT_DEFENSE, size.defense or 1),
    veafCampaign.ASSAULT_TRUCKS,
    math.max(1, size.armor or 1),
    true,
    false,
    nil,
    armor
  )
  if not groupName then
    veaf.loggers.get(veafCampaign.Id):error("the assault convoy from [%s] to [%s] could not be spawned", from.name, to.name)
    return nil
  end
  -- strong enough to fight, it drives into the zone while engaging, rather than standing off the threat
  -- of the moment for as long as the zone's garrison stays in sight (FIX-CAPTURE-ZONE-MEMBERSHIP)
  if veafGroundAI and veafGroundAI.setConvoyObjective then
    veafGroundAI.setConvoyObjective(groupName, target)
  end
  -- no dispersal off the road under fire: an assault has somewhere to be (ticket 05)
  local spawnedGroup = Group.getByName(groupName)
  if spawnedGroup then
    pcall(function()
      spawnedGroup:getController():setOption(AI.Option.Ground.id.DISPERSE_ON_ATTACK, 0)
    end)
  end
  local record = { name = groupName, side = side, from = from.name, to = to.name, absorbed = {}, purchased = purchased or nil }
  record.sent = typesOf(veafCampaign.convoyUnits(record))
  record.alive = { unpack(record.sent) }
  if not purchased then
    veafCampaign.pay(side, veafCampaign.unitsPrice(record.sent), "partial", "convoy", "convoy")
  end
  if reserve then
    for _, unitType in ipairs(record.sent) do
      local category = veafCampaign.reserveCategory(unitType)
      reserve[category] = math.max(0, (reserve[category] or 0) - 1)
    end
  end
  record.axisId = veaf.getUniqueIdentifier()
  record.axisFrom, record.axisTo = from:getCenter(), target
  -- a line in the side's colour over the link, not an arrow: on the F10 map an `arrowToAll` slid away
  -- from its points as the map was panned, whatever their altitude, and it puts its tip on the first
  -- point (FIX-CAMPAIGN-ARROW-ALTITUDE); the links are lines too, and hold still
  local own = veafCampaign.SIDES[side]
  trigger.action.lineToAll(own, record.axisId, record.axisFrom, record.axisTo, veafCampaign.AXIS_COLORS[side], 1, true)
  table.insert(veafCampaign.convoys, record)
  -- the side's own people are told it leaves; the other side hears it as intelligence, later
  veafCampaign.announce(
    side,
    side,
    veaf.t("campaign.convoy_sent_own", veafCampaign.zoneTitle(from.name), veafCampaign.zoneTitle(to.name)),
    20
  )
  local now = timer.getTime()
  record.sentAt = now
  -- a persistent campaign tells the other side at once: told 20 minutes later, the convoy's departure read as the
  -- cause of a capture made by a helicopter in the same second (2026-11-16, Menagh)
  record.intelAt = now + (veafCampaign.isPersistent() and 0 or (veafCampaign.data.intel_seconds or veafCampaign.INTEL_SECONDS))
  veafCampaign.reportConvoy(record, now)
  veaf.loggers
    .get(veafCampaign.Id)
    :info("%s assault convoy [%s] left [%s] for [%s], %d unit(s)", side, groupName, from.name, to.name, #record.sent)
  veafCampaign.logRoadEnd(groupName, to)
  veafCampaign.planConvoyTime(record, from, to)
  return record
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Supply convoys (FEAT-CAMPAIGN-SUPPLY-CONVOYS 03)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- How many soldiers a truck of a supply convoy carries.
veafCampaign.SOLDIERS_PER_TRUCK = 4

--- What one convoy carries of a group's dead units: the cheapest first, `cap` of them at most. A group with an air defence
--- unit among them comes whole, in one convoy, whatever the cap: `reinforce` respawns it whole, a launcher in another DCS group
--- than its radar never fires. No cap (`cap` 0 or less) carries them all.
--- @param dead table the dead units' types
--- @param cap number the most vehicles one convoy carries
--- @return table the types carried, cheapest first
function veafCampaign.convoyLoad(dead, cap)
  local sorted, airDefence = {}, false
  for _, unitType in ipairs(dead) do
    table.insert(sorted, unitType)
    airDefence = airDefence or veafCampaign.reserveCategory(unitType) == "air_defense"
  end
  table.sort(sorted, function(a, b)
    local priceA, priceB = veafCampaign.unitPrice(a), veafCampaign.unitPrice(b)
    if priceA ~= priceB then
      return priceA < priceB
    end
    return a < b
  end)
  if airDefence or cap <= 0 or #sorted <= cap then
    return sorted
  end
  local carried = {}
  for index = 1, cap do
    carried[index] = sorted[index]
  end
  return carried
end

--- The vehicles that drive for the units a convoy carries: each as it is, the soldiers in trucks, one for
--- `SOLDIERS_PER_TRUCK`, of the types `veafCasMission` makes its convoys of.
--- @param types table the units' types
--- @param coalitionId number the coalition's DCS id
--- @return table the vehicles' types
function veafCampaign.convoyVehicles(types, coalitionId)
  local vehicles, soldiers = {}, 0
  for _, unitType in ipairs(types) do
    local unit = dcsUnits and dcsUnits.DcsUnitsDatabase and dcsUnits.DcsUnitsDatabase[unitType]
    if unit and unit.category == "Infantry" then
      soldiers = soldiers + 1
    else
      table.insert(vehicles, unitType)
    end
  end
  local trucks = veafCasMission.TRANSPORT_TYPES[coalitionId][veaf.config.era][0]
  for _ = 1, math.ceil(soldiers / veafCampaign.SOLDIERS_PER_TRUCK) do
    table.insert(vehicles, trucks[math.random(#trucks)])
  end
  return vehicles
end

--- What reaches a zone of what a convoy was paid: the share of its vehicles still there, rounded down.
--- @param cost number the points paid for what it carried
--- @param sent number the vehicles that left
--- @param alive number the vehicles still there
--- @return number points
function veafCampaign.convoyWorth(cost, sent, alive)
  if sent <= 0 then
    return 0
  end
  return math.floor(cost * math.min(alive, sent) / sent)
end

--- Send a supply convoy from a zone of the side to another, carrying the units a delivery pays for: the same spawn as an
--- assault's (`veafSpawn.spawnConvoy`, with the exact vehicles as its `armorTypes`), the same record and the same watch,
--- with `kind = "supply"` for what differs (ticket 03). The delivery's logistics decide what happens when it arrives.
--- @param side string "blue" or "red"
--- @param from table the zone it leaves from
--- @param to table the zone it goes to
--- @param types table the types of the units it carries
--- @param cost number what the delivery paid for them
--- @return table|nil the convoy's record, nil when it could not be spawned
function veafCampaign.sendSupplyConvoy(side, from, to, types, cost)
  local coalitionId = veafCampaign.SIDES[side]
  local logger = veaf.loggers.get(veafCampaign.Id)
  local destination = "CAMPAIGN " .. to.name
  local target = to:getCenter()
  veafNamedPoints.addPoint(destination, { x = target.x, y = target.y, z = target.z })
  local name = veafCampaign.uniqueConvoyName(from.name .. " - " .. to.name .. " supply")
  local groupName = veafSpawn.spawnConvoy(
    from:getCenter(),
    name,
    nil,
    math.min(500, from.entry.radius or 2000),
    veaf.getCountryForCoalition(coalitionId),
    coalitionId,
    0,
    5,
    veafCampaign.convoySpeed("supply"),
    false,
    false,
    destination,
    0,
    nil,
    nil,
    true,
    false,
    nil,
    veafCampaign.convoyVehicles(types, coalitionId)
  )
  if not groupName then
    logger:error("the supply convoy from [%s] to [%s] could not be spawned", from.name, to.name)
    return nil
  end
  local record = { name = groupName, side = side, kind = "supply", from = from.name, to = to.name, absorbed = {}, cost = cost }
  record.sent = typesOf(veafCampaign.convoyUnits(record))
  record.alive = { unpack(record.sent) }
  if #record.sent == 0 then
    logger:error("the supply convoy [%s] from [%s] to [%s] has no vehicle in the world", groupName, from.name, to.name)
    local spawned = Group.getByName(groupName)
    if spawned then
      pcall(spawned.destroy, spawned)
    end
    return nil
  end
  record.axisId = veaf.getUniqueIdentifier()
  record.axisFrom, record.axisTo = from:getCenter(), target
  trigger.action.lineToAll(coalitionId, record.axisId, record.axisFrom, record.axisTo, veafCampaign.AXIS_COLORS[side], 1, true)
  table.insert(veafCampaign.convoys, record)
  veafCampaign.announce(
    side,
    side,
    veaf.t("campaign.supply_sent_own", veafCampaign.zoneTitle(from.name), veafCampaign.zoneTitle(to.name)),
    20
  )
  local now = timer.getTime()
  record.sentAt = now
  record.intelAt = now + (veafCampaign.isPersistent() and 0 or (veafCampaign.data.intel_seconds or veafCampaign.INTEL_SECONDS))
  veafCampaign.reportConvoy(record, now)
  logger:info(
    "%s supply convoy [%s] left [%s] for [%s], %d vehicle(s) for %d point(s)",
    side,
    groupName,
    from.name,
    to.name,
    #record.sent,
    cost
  )
  veafCampaign.planConvoyTime(record, from, to)
  return record
end

--- Say in dcs.log where an assault convoy's road ends, against its target zone: the route drives on the
--- road to the point of it nearest the zone's centre (`END`), then off it to the centre (`T_END`).
---
--- On Kolkhida, 2026-10-08, the blue convoy's nine units halted together 2.04 to 2.08 km from the centre of
--- Poti's 2000 m zone, and nothing in the code stops a convoy there; whether its road ended there was not
--- written anywhere (FIX-CAPTURE-ZONE-MEMBERSHIP ticket 02).
--- @param groupName string the convoy's group
--- @param to table the zone it goes to
function veafCampaign.logRoadEnd(groupName, to)
  local convoy = veafSpawn.spawnedConvoys and veafSpawn.spawnedConvoys[groupName]
  local route = convoy and convoy.route
  local roadEnd, trueEnd = route and route[3], route and route[4]
  if not roadEnd then
    return
  end
  local center = to:getCenter()
  veaf.loggers.get(veafCampaign.Id):info(
    "assault convoy [%s]: its road ends %d m from [%s]'s centre (radius %s), then %s to the centre",
    groupName,
    math.floor(math.sqrt((roadEnd.x - center.x) ^ 2 + (roadEnd.y - center.z) ^ 2)),
    to.name,
    tostring(to.entry.radius or 2000),
    trueEnd and tostring(trueEnd.action) or "nothing"
  )
end

--- The length of the road between two points, in metres, as DCS routes it (`land.findPathOnRoads`); the straight
--- line times `ROAD_DETOUR` when DCS gives no path.
--- @return number metres
--- @return boolean whether DCS gave the path
function veafCampaign.roadLength(a, b)
  local ok, path = pcall(land.findPathOnRoads, "roads", a.x, a.z, b.x, b.z)
  if ok and type(path) == "table" and #path > 1 then
    local length = 0
    for index = 2, #path do
      length = length + math.sqrt((path[index].x - path[index - 1].x) ^ 2 + (path[index].y - path[index - 1].y) ^ 2)
    end
    return length, true
  end
  return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) * veafCampaign.ROAD_DETOUR, false
end

--- How much longer than the straight line a road is assumed to be, when DCS gives no path (an estimation).
veafCampaign.ROAD_DETOUR = 1.3

--- Minutes an assault convoy takes to get moving: 3 to 7 on 2026-11-17 (Tacview), the longest kept.
veafCampaign.CONVOY_START_SECONDS = 420

--- The speed a convoy is ordered to drive at, in km/h: `supply_speed` for a supply convoy, `assault_speed` for an
--- assault (FIX-CAMPAIGN-CONVOY-SPEED).
--- @param kind string|nil the convoy record's `kind`: "supply", or nil for an assault
--- @return number
function veafCampaign.convoySpeed(kind)
  if kind == "supply" then
    return veafCampaign.setting("supply_speed")
  end
  return veafCampaign.setting("assault_speed")
end

--- A convoy's expected time on the road, and the time after which it is retired: half as long again as
--- expected, `convoy_timeout` at least (ticket 05). Logged at its departure, so a timeout can be told from a stuck
--- convoy.
--- @param record table the convoy's record
--- @param from table its source zone
--- @param to table its target zone
function veafCampaign.planConvoyTime(record, from, to)
  local length, routed = veafCampaign.roadLength(from:getCenter(), to:getCenter())
  local speed = veafCampaign.convoySpeed(record.kind)
  local expected = veafCampaign.CONVOY_START_SECONDS + length / (speed / 3.6)
  record.timeout = math.max(veafCampaign.setting("convoy_timeout"), math.floor(expected * 1.5))
  record.expected = math.floor(expected)
  veaf.loggers.get(veafCampaign.Id):info(
    "%s convoy [%s]: %d km of road to [%s]%s, about %d min at %d km/h; retired after %d min",
    record.kind or "assault",
    record.name,
    math.floor(length / 1000),
    to.name,
    routed and "" or " (estimated)",
    math.floor(expected / 60),
    speed,
    math.floor(record.timeout / 60)
  )
end

--- Where an assault convoy stands, every `convoy_report_seconds`: its distance to its target and what it covered
--- since the last report, so the log says whether it drives on, stands still or turns back (ticket 05).
--- A reported assault column closer than `intel_close_km` to its target is also told once to the side it attacks
--- (FIX-CAMPAIGN-CONVOY-INTEL-REMINDER).
--- @param record table the convoy's record
--- @param now number the mission time
function veafCampaign.followConvoyProgress(record, now)
  if record.ended or not record.sentAt then
    return
  end
  local every = veafCampaign.setting("convoy_report_seconds")
  if now < (record.nextProgressAt or record.sentAt + every) then
    return
  end
  record.nextProgressAt = now + every
  local units = veafCampaign.convoyUnits(record)
  local target = veafCampaign.zones[record.to]
  if #units == 0 or not target then
    return
  end
  local x, z = 0, 0
  for _, unit in ipairs(units) do
    local point = unit:getPoint()
    x, z = x + point.x, z + point.z
  end
  local here = { x = x / #units, z = z / #units }
  local center = target:getCenter()
  local distance = math.sqrt((here.x - center.x) ^ 2 + (here.z - center.z) ^ 2)
  local moved = record.lastPoint and math.sqrt((here.x - record.lastPoint.x) ^ 2 + (here.z - record.lastPoint.z) ^ 2) or nil
  local how = "on its way"
  if record.lastDistance and distance > record.lastDistance + 200 then
    how = "turning back"
  elseif moved and moved < 200 then
    how = "standing still"
  end
  veaf.loggers.get(veafCampaign.Id):info(
    "%s convoy [%s]: %.1f km from [%s] after %d min, %s%s",
    record.kind or "assault",
    record.name,
    distance / 1000,
    record.to,
    math.floor((now - record.sentAt) / 60),
    how,
    moved and string.format(" (%.1f km in %d min)", moved / 1000, math.floor(every / 60)) or ""
  )
  if
    record.reported
    and record.kind ~= "supply"
    and not record.closeReported
    and distance <= veafCampaign.setting("intel_close_km") * 1000
  then
    -- once per convoy: one that turns back and comes in again is not told twice (FIX-CAMPAIGN-CONVOY-INTEL-REMINDER)
    record.closeReported = true
    veafCampaign.announce(
      veafCampaign.enemyOf(record.side),
      "intel",
      veaf.t("campaign.convoy_close_in", math.floor(distance / 1000 + 0.5), veafCampaign.zoneTitle(record.to)),
      20
    )
  end
  record.lastPoint, record.lastDistance = here, distance
end

--- A convoy name nobody uses yet, so a second assault on the same axis is a second group.
function veafCampaign.uniqueConvoyName(base)
  -- a convoy that took a zone is its garrison under the convoy's name; asleep, that group is not in the
  -- world, and a new convoy spawned under its name would be replaced by it at the next wake
  local recorded = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    for _, group in ipairs(zone.entry.garrison or {}) do
      recorded[group.name] = true
    end
  end
  local name, index = base, 1
  while Group.getByName(name) or recorded[name] do
    index = index + 1
    name = string.format("%s %d", base, index)
  end
  return name
end

--- What DCS answers for a convoy's group name, for the log: "missing", "not existing" or "exists".
local function groupState(name)
  local group = Group.getByName(name)
  if not group then
    return "missing"
  end
  local ok, exists = pcall(group.isExist, group)
  return (ok and exists) and "exists" or "not existing"
end

--- A side has just taken a zone: if one of its assault convoys is there, its survivors become the
--- zone's garrison, recorded where they stand, and keep their DCS names for this mission's losses.
---
--- "There" is `VeafCampaignZone:groundHolders`, the search the capture itself ran: the units that took
--- the zone are the ones that become its garrison. Until FIX-CAPTURE-ZONE-MEMBERSHIP this measured the
--- exact distance instead, and a convoy the search had found just beyond the radius took Poti without
--- being found in it. The nearest distance is still logged, to read the search's slack in dcs.log.
---
--- Every convoy record looked at is logged, with why it is or is not absorbed (FIX-ASSAULT-CONVOY-FINDINGS
--- ticket 03).
--- @param zone table the zone captured
--- @param side string the side that took it
--- @return boolean true when a convoy became the garrison
function veafCampaign.absorbConvoy(zone, side)
  local center, radius = zone:getCenter(), zone.entry.radius or 2000
  local logger = veaf.loggers.get(veafCampaign.Id)
  logger:info("zone [%s] taken by %s: %d assault convoy record(s) to look at", zone.name, side, #veafCampaign.convoys)
  local held = {}
  for _, holder in ipairs(zone:groundHolders()) do
    held[holder.name] = true
  end
  for _, record in ipairs(veafCampaign.convoys) do
    local units = veafCampaign.convoyUnits(record)
    local inside, nearest = {}, nil
    for _, unit in ipairs(units) do
      local point = unit:getPoint()
      local distance2 = (point.x - center.x) ^ 2 + (point.z - center.z) ^ 2
      nearest = math.min(nearest or distance2, distance2)
      if held[unit:getName()] then
        table.insert(inside, unit)
      end
    end
    logger:info(
      "zone [%s]: convoy [%s] of %s, ended %s, group %s, %d unit(s) alive, %d inside, nearest %s m from the centre (radius %s)",
      zone.name,
      tostring(record.name),
      tostring(record.side),
      tostring(record.ended),
      groupState(record.name),
      #units,
      #inside,
      nearest and tostring(math.floor(math.sqrt(nearest))) or "-",
      tostring(radius)
    )
    if record.side == side and not record.ended and record.kind ~= "supply" and #inside > 0 then
      local group = { name = record.name, units = {} }
      for index, unit in ipairs(inside) do
        local point = unit:getPoint()
        table.insert(group.units, { type = unit:getTypeName(), x = point.x, z = point.z, heading = 0, alive = true })
        veafCampaign.unitIndex[unit:getName()] = { zone = zone, group = 1, unit = index, side = side, type = group.units[index].type }
      end
      zone.entry.garrison = { group }
      record.absorbed = typesOf(inside)
      record.ended = true
      record.alive = {}
      removeAxis(record)
      veaf.loggers
        .get(veafCampaign.Id)
        :info("assault convoy [%s] holds [%s]: %d unit(s) become its garrison", record.name, zone.name, #inside)
      return true
    end
  end
  return false
end

--- The economy that charges the assault order: in a persistent campaign the order is a purchase, paid in credits
--- (ticket 14); nil elsewhere, where it is free.
local function assaultEconomy()
  return veafCampaign.isPersistent() and veafCampaignEconomy and veafCampaignEconomy.charge and veafCampaignEconomy or nil
end

--- Radio command: a blue assault from one zone to a neighbour, at once, if it still makes sense. It calls
--- `sendConvoy` directly: the convoy cap (`convoyRoom`) holds back the automatic assaults and counter-attacks
--- only, never an order the players paid for.
--- @param parameters table `{ from, to }`
--- @return boolean whether the convoy left (the website reads it, FEAT-CAMPAIGN-SITAC-GAME-MASTER 06)
--- @return string|nil why not, as told
function veafCampaign.orderAssault(parameters)
  local from, to = veafCampaign.zones[parameters[1]], veafCampaign.zones[parameters[2]]
  if not (from and to) or from.entry.owner ~= "blue" or to.entry.owner == "blue" or convoyUnderway("blue", to.name) then
    local told = veaf.t("campaign.assault_refused", tostring(parameters[1]), tostring(parameters[2]))
    trigger.action.outTextForCoalition(coalition.side.BLUE, told, 15)
    return false, told
  end
  -- refunded if no convoy leaves
  local economy = assaultEconomy()
  local price = economy and veafCampaignEconomy.price("assault") or 0
  if economy and not economy.charge(price, veaf.t("campaign.shop.item.assault"), "shop assault") then
    return false, veaf.t("campaign.shop.too_expensive", veaf.t("campaign.shop.item.assault"), price, economy.credits)
  end
  if not veafCampaign.sendConvoy("blue", from, to, economy and true or nil) then
    if economy then
      economy.credits = economy.credits + price
    end
    local told = veaf.t("campaign.assault_no_reserve")
    trigger.action.outTextForCoalition(coalition.side.BLUE, told, 15)
    return false, told
  end
  return true
end

--- The "Assault" submenu, for blue: one entry per blue zone and neighbour it does not hold. Rebuilt
--- whenever a zone changes hands.
---
--- FIX-CAMPAIGN-ASSAULT-ORDER-OPEN: where the order is paid (a persistent campaign), it is a purchase like the
--- shop's items, open to every player and titled with its price; the entries were secured until 2026-11-21, and a
--- player without the VEAF password could not run them on the Campagne server. Where it is free, they stay secured.
function veafCampaign.buildAssaultMenu()
  if not (veafRadio and veafCampaign.rootPath) then
    return
  end
  local economy = assaultEconomy()
  if veafCampaign.assaultPath then
    veafRadio.clearSubmenu(veafCampaign.assaultPath)
  else
    local title = veaf.t("menu.campaign.assault")
    if economy then
      title = veaf.t("menu.campaign.shop_item", title, economy.price("assault"))
    end
    veafCampaign.assaultPath = veafRadio.addSubMenu(title, veafCampaign.rootPath, coalition.side.BLUE)
  end
  local addCommand = economy and veafRadio.addCommandToSubmenu or veafRadio.addSecuredCommandToSubmenu
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == "blue" then
      for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
        if neighbour.entry.owner ~= "blue" then
          addCommand(
            veaf.t("menu.campaign.assault_entry", veafCampaign.zoneTitle(zone.name), veafCampaign.zoneTitle(neighbour.name)),
            veafCampaign.assaultPath,
            veafCampaign.orderAssault,
            { zone.name, neighbour.name },
            veafRadio.USAGE_ForAll
          )
        end
      end
    end
  end
  veafRadio.refreshRadioMenu()
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- A front that moves on its own (FEAT-DYNAMIC-CAMPAIGN ticket 03)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- When each side counter-attacks next, by side.
veafCampaign.nextAttack = {}

--- How many of a side's assault convoys are on the road.
function veafCampaign.convoysUnderway(side)
  local count = 0
  for _, record in ipairs(veafCampaign.convoys) do
    if record.side == side and not record.ended and record.kind ~= "supply" then
      count = count + 1
    end
  end
  return count
end

--- The enemy players who can stop a side's convoys: the other coalition's players armed with bombs, rockets or
--- air-to-ground missiles (`veafOpposition.groundAttackPlayers`, FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS); nil when
--- that module is not loaded.
--- @param side string "blue" or "red"
--- @return table|nil the player units
function veafCampaign.convoyHunters(side)
  if not (veafOpposition and veafOpposition.groundAttackPlayers) then
    return nil
  end
  return veafOpposition.groundAttackPlayers(otherCoalition(side))
end

--- How many assault convoys a side may have on the road: one per `players_per_convoy` enemy players armed to
--- stop one, rounded up, at least 1, at most `max_convoys` (FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS 01). Without
--- `veafOpposition` to count them, `max_convoys`.
--- @param side string "blue" or "red"
--- @return number the cap
--- @return number|nil the players counted
function veafCampaign.convoyCap(side)
  local max = veafCampaign.setting("max_convoys")
  local hunters = veafCampaign.convoyHunters(side)
  if hunters == nil then
    return max, nil
  end
  local wanted = math.max(1, math.ceil(#hunters / veafCampaign.setting("players_per_convoy")))
  return math.min(max, wanted), #hunters
end

--- Whether a side may send one more assault convoy now; when it may not, says so once in the debug log. A
--- convoy already on the road is never taken off for the cap: it only decides whether a new one leaves.
--- @param side string "blue" or "red"
--- @param key string what the refusal is told under (`debugOnce`)
--- @param what string what the side does not do, for the log
--- @return boolean
function veafCampaign.convoyRoom(side, key, what)
  local underway = veafCampaign.convoysUnderway(side)
  local cap, counted = veafCampaign.convoyCap(side)
  if underway < cap then
    return true
  end
  veafCampaign.debugOnce(
    key,
    string.format("full %d %s %d", underway, tostring(counted), cap),
    "DECISION",
    "%s does not %s: %d convoy(s) on the road, %s ground-attack player(s) → %d",
    side,
    what,
    underway,
    counted and tostring(counted) or "uncounted",
    cap
  )
  return false
end

--- Whether a player of a list stands within `radius` of a zone's centre, on the map's plane.
local function anyoneNear(players, zone, radius)
  for _, unit in ipairs(players) do
    local point = unit:getPoint()
    local dx, dz = point.x - zone.entry.x, point.z - zone.entry.z
    if dx * dx + dz * dz <= radius * radius then
      return true
    end
  end
  return false
end

--- The enemy zone a side counter-attacks: among the enemy's zones connected to one of the side's, the
--- weakest — the lowest share of its garrison alive —, the first declared on a tie; with the neighbour
--- the convoy leaves from. A zone a convoy of the side is already driving to is left out.
---
--- A zone **defended** — an enemy player armed to stop a convoy within `defended_radius` of its centre, airborne
--- or not — is taken only when every candidate is defended (FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS 02): the
--- players choose between defending and attacking. The positions are read now; a convoy on the road keeps its target.
--- @param side string "blue" or "red"
--- @return table|nil the target zone
--- @return table|nil the zone the convoy leaves from
function veafCampaign.attackTarget(side)
  local enemy = veafCampaign.enemyOf(side)
  local hunters = veafCampaign.convoyHunters(side) or {}
  local radius = veafCampaign.setting("defended_radius")
  local best, bestFrom, bestStrength = nil, nil, nil
  local free, freeFrom, freeStrength = nil, nil, nil
  local skipped = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if
      zone.placed
      and zone.entry.owner == enemy
      and not convoyUnderway(side, zone.name)
      and not veafCampaign.givenUp("convoy", side, zone.name)
    then
      for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
        if neighbour.entry.owner == side then
          local strength = zone:strengthPercent()
          if bestStrength == nil or strength < bestStrength then
            best, bestFrom, bestStrength = zone, neighbour, strength
          end
          if anyoneNear(hunters, zone, radius) then
            table.insert(skipped, zone.name)
          elseif freeStrength == nil or strength < freeStrength then
            free, freeFrom, freeStrength = zone, neighbour, strength
          end
          break
        end
      end
    end
  end
  if free == nil then
    return best, bestFrom
  end
  if #skipped > 0 then
    veafCampaign.debug(
      "DECISION",
      "%s skips [%s] for its counter-attack: defended by a ground-attack player",
      side,
      table.concat(skipped, "], [")
    )
  end
  return free, freeFrom
end

--- Send the counter-attacks that are due: every `attack_seconds` a side listed in `attacks` sends an
--- assault convoy at the weakest enemy zone it borders (`attackTarget`), as many on the road at most as
--- `convoyCap` allows.
--- @param now number the mission time
function veafCampaign.launchOffensives(now)
  if veafCampaign.over then
    return
  end
  for _, side in ipairs({ "red", "blue" }) do
    if veafCampaign.sideListed("attacks", side) then
      local due = veafCampaign.nextAttack[side]
      if due == nil then
        veafCampaign.nextAttack[side] = now + veafCampaign.setting("attack_seconds")
      elseif now >= due then
        veafCampaign.nextAttack[side] = now + veafCampaign.setting("attack_seconds")
        if veafCampaign.convoyRoom(side, "attack " .. side, "counter-attack") then
          local target, from = veafCampaign.attackTarget(side)
          if not target then
            veafCampaign.debugOnce("attack " .. side, "none", "DECISION", "%s does not counter-attack: no enemy zone it borders", side)
          end
          if target then
            veafCampaign.forgetTold("attack " .. side)
            veaf.loggers.get(veafCampaign.Id):info("%s counter-attacks [%s] from [%s]", side, target.name, from.name)
            if veafCampaign.sendConvoy(side, from, target) then
              veafCampaign.keepAwake(target, veafCampaign.setting("helicopter_timeout"))
            end
          end
        end
      end
    end
  end
end

--- A zone that is the target of a sortie stays awake for that long, players near or not (ticket 02).
--- @param zone table
--- @param seconds number
function veafCampaign.keepAwake(zone, seconds)
  zone.keepAwakeUntil = math.max(zone.keepAwakeUntil or 0, timer.getTime() + seconds)
end

--- Bring back the dead units a delivery can pay for, from the side's resource stock (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT
--- 09): each at the price a spawn of it costs (`unitPrice`), cheapest first, what the stock cannot pay staying dead.
--- On 2026-11-19 a red helicopter brought 7 units back to Aleppo, "56 point(s)", and the stock did not move. A side
--- whose resources are not counted gets the whole group back, as before.
--- @param zone table
--- @param side string the side that delivered
--- @param how string what delivered, for the log
--- @return boolean true when units were brought back
local function reinforceFromStock(zone, side, how)
  local logistics = veafCampaignLogistics
  if not (logistics and logistics.active and logistics.stock and logistics.pay) then
    return zone:reinforce()
  end
  local reinforced, spent = zone:reinforce(math.max(0, logistics.stock(side)))
  if reinforced and spent > 0 then
    logistics.pay(side, spent, "essential", "the units a delivery brings back", "reinforcement")
    veaf.loggers.get(veafCampaign.Id):info(
      "zone [%s]: %d point(s) paid from the %s stock for what the %s brought back, %d left",
      zone.name,
      spent,
      side,
      how,
      logistics.stock(side)
    )
  end
  return reinforced
end

--- The one rule that decides whether a zone can be supplied, whatever supplies it (FEAT-CAMPAIGN-SUPPLY-STAGING 04): the
--- network, a helicopter, a crate or troops. Refused when the zone lost a unit or a building less than
--- `network.under_fire_seconds` ago, when an enemy convoy stands within `network.threat_radius` of its centre, or when an
--- enemy ground unit stands in the zone. Aircraft overhead and landed helicopters never count: one A-10 in orbit must not
--- freeze the supplies by itself.
--- @param zone table
--- @param side string the side that supplies
--- @param now number|nil the mission time; the clock by default
--- @return boolean true when the zone can be supplied
--- @return string|nil the reason it cannot: "under_fire", "enemy_convoy" or "enemy_on_ground"
--- @return number|nil seconds since the last loss, or metres to the nearest enemy convoy
function veafCampaign.canBeSupplied(zone, side, now)
  now = now or timer.getTime()
  if zone.lastLossAt and now - zone.lastLossAt < veafCampaign.setting("network", "under_fire_seconds") then
    return false, "under_fire", math.floor(now - zone.lastLossAt)
  end
  local enemy = veafCampaignLogistics and veafCampaignLogistics.enemyAtTheGates and veafCampaignLogistics.enemyAtTheGates(zone, side)
  if enemy then
    return false, "enemy_convoy", enemy
  end
  local enemySide = veafCampaign.SIDES[veafCampaign.enemyOf(side)]
  for _, holder in ipairs(enemySide and zone:groundHolders() or {}) do
    -- a vehicle or troops: not a landed helicopter, nor a crate someone left
    if holder.side == enemySide and not holder.helicopter and not holder.static then
      return false, "enemy_on_ground"
    end
  end
  return true
end

--- A supply delivery reached a zone of its side: the zone is reinforced, and everyone who should hear of
--- it does. Nothing happens to a zone with nothing missing. The units brought back are paid from the side's stock
--- (`reinforceFromStock`), whatever delivered them: a helicopter, a crate or troops.
--- @param zone table
--- @param side string the side that delivered
--- @param how string "crate", "troops" or "helicopter"
--- @return boolean true when the zone was reinforced
function veafCampaign.deliver(zone, side, how)
  if zone.entry.owner ~= side then
    return false
  end
  local ok, reason = veafCampaign.canBeSupplied(zone, side)
  if not ok then
    veafCampaign.debugOnce(
      "deliver " .. zone.name .. " " .. how,
      reason,
      "SUPPLY",
      "the %s of the %s is refused at [%s]: %s",
      how,
      side,
      zone.name,
      reason
    )
    return false
  end
  veafCampaign.forgetTold("deliver " .. zone.name .. " " .. how)
  -- the garrison first; a factory whose garrison is whole gets a building back (ticket 11)
  local rebuilt = false
  if not reinforceFromStock(zone, side, how) then
    rebuilt = zone:repairStructure()
    if not rebuilt then
      return false
    end
  end
  veafCampaign.announce(side, side, veaf.t("campaign.zone_reinforced", veafCampaign.zoneTitle(zone.name)), 15)
  if rebuilt then
    -- the enemy hears of a rebuilt factory building, as it hears of the helicopter leaving (2026-12-06)
    local standing, total = zone:structuresStanding()
    veafCampaign.announce(
      veafCampaign.enemyOf(side),
      "intel",
      veaf.t("campaign.factory_rebuilt_enemy", veafCampaign.zoneTitle(zone.name), standing, total),
      20
    )
  end
  veafCampaign.notify("delivered", zone, side, how)
  return true
end

--- Whether a zone has lost any garrison unit.
function VeafCampaignZone:garrisonDamaged()
  local alive, total = self:countUnits()
  return total > 0 and alive < total
end

--- Whether a zone has lost anything a delivery brings back: a garrison unit, or a factory's building. A depot's
--- buildings come back only all together, after their delay (`followDepot`): no delivery repairs them.
function VeafCampaignZone:isDamaged()
  local standing, buildings = self:structuresStanding()
  return self:garrisonDamaged() or (self:isFactory() and standing < buildings)
end

--- The zone of a side a supply helicopter should go to: the most damaged garrison first, then, among zones whose garrison is whole,
--- a factory with a building past its rebuild delay (FEAT-CAMPAIGN-SUPPLY-STAGING 06). `isRepairable` is the one test of "worth
--- a helicopter": the AI (`veafCampaignOps.supplyTarget`) and the tasks (`veafCampaignEconomy`) both choose through here.
--- @param side string
--- @param skip function|nil called with a zone, true to leave it out (a helicopter already flies there, a task is posted...)
--- @return table|nil the zone
function veafCampaign.repairTarget(side, skip)
  local worst, worstStrength = nil, 101
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone:isRepairable() and not (skip and skip(zone)) then
      local strength = zone:strengthPercent()
      if strength < worstStrength then
        worst, worstStrength = zone, strength
      end
    end
  end
  return worst
end

--- The CTLD 2 crate of that name, as its manager keeps it, or nil.
local function ctldCrate(name)
  if not (CTLDCrateManager and CTLDCrateManager.getInstance) then
    return nil
  end
  local ok, manager = pcall(CTLDCrateManager.getInstance)
  return ok and manager and manager.crates and manager.crates[name] or nil
end

--- The CTLD 2 troop template a deployed group was dropped from, or nil when CTLD did not drop it.
function veafCampaign.ctldTroopTemplate(groupName)
  if not (CTLDTroopManager and CTLDTroopManager.getInstance) then
    return nil
  end
  local ok, manager = pcall(CTLDTroopManager.getInstance)
  local stored = ok and manager and manager._droppedTemplates and manager._droppedTemplates[groupName]
  -- CTLD keeps `{ key, name, weight, total, specificParams }` per dropped group; `name` is the template's
  if type(stored) == "table" then
    return stored.name or stored.key
  end
  return stored or nil
end

--- Whether a CTLD 2 troop template is a supply delivery: any troops but the spy team and the JTAC teams,
--- which players drop in a friendly zone for what they do, not to be consumed.
function veafCampaign.isSupplyTroops(template)
  return template ~= nil
    and template ~= veafCampaign.setting("intel", "spy_troops")
    and not string.find(string.upper(template), "JTAC", 1, true)
end

--- Remove a CTLD 2 troop group: from the world, and from CTLD's list of dropped groups.
local function removeCtldTroops(groupName, side)
  local ok, manager = pcall(CTLDTroopManager.getInstance)
  if ok and manager and manager._removeFromDropped then
    pcall(manager._removeFromDropped, manager, side, groupName)
  end
  local group = Group.getByName(groupName)
  if group then
    pcall(group.destroy, group)
  end
end

--- Look in a damaged friendly zone for what players brought it: a "Zone supplies" crate set down, or CTLD
--- troops deployed. The first found is consumed and reinforces the zone.
--- @param zone table
--- @return boolean true when a delivery was made
function veafCampaign.collectDeliveries(zone)
  local side = zone.entry.owner
  if not veafCampaign.SIDES[side] or not zone:isDamaged() then
    return false
  end
  local wanted = veafCampaign.setting("supply_crate")
  for _, holder in ipairs(zone:groundHolders()) do
    if holder.side == veafCampaign.SIDES[side] then
      local crate = ctldCrate(holder.name)
      if crate and crate.descriptor and crate.descriptor.desc == wanted then
        if veafCampaign.deliver(zone, side, "crate") then
          local ok, manager = pcall(CTLDCrateManager.getInstance)
          if ok and manager and manager.destroyCrate then
            pcall(manager.destroyCrate, manager, holder.name)
          end
          return true
        end
      elseif not crate and holder.object.getGroup then
        local group = holder.object:getGroup()
        local groupName = group and group:getName()
        local template = groupName and veafCampaign.ctldTroopTemplate(groupName)
        if veafCampaign.isSupplyTroops(template) then
          if veafCampaign.deliver(zone, side, "troops") then
            removeCtldTroops(groupName, holder.side)
            return true
          end
        end
      end
    end
  end
  return false
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Radio menu
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The campaign's situation, as the radio menu tells it: zones, objectives, missions flown.
--- @param side string|nil the side reading it; its enemy's hidden garrisons read "unknown"
function veafCampaign.situationText(side)
  local data = veafCampaign.data
  local lines = {
    veaf.t("campaign.situation.header", data.campaign or "", data.mission or 0, data.missions or 0),
  }
  for _, zone in ipairs(veafCampaign.zoneList) do
    local title = veafCampaign.zoneTitle(zone.name)
    local line = veaf.t("campaign.situation.zone", title, veaf.t("campaign.side." .. zone.entry.owner), zone:strengthPercent())
    if side and veafCampaign.hidesFrom(zone, side) then
      line = veaf.t("campaign.situation.zone_hidden", title, veaf.t("campaign.side." .. zone.entry.owner))
    end
    local capture = zone.entry.capture
    if capture then
      line = line .. veaf.t("campaign.situation.capture", veaf.t("campaign.side." .. capture.side), veafCampaign.captureTimeLeft(capture))
    end
    line = line .. veafCampaign.timersText(zone, side, timer.getTime())
    table.insert(lines, line)
  end
  if data.objectives and #data.objectives > 0 then
    table.insert(lines, veaf.t("campaign.situation.objectives"))
    for index, objective in ipairs(data.objectives) do
      if veafCampaignObjectives and veafCampaignObjectives.active then
        table.insert(lines, veafCampaignObjectives.situationLine(index))
      else
        table.insert(lines, veaf.t("campaign.objective." .. objective.kind, table.concat(objective.zones, ", ")))
      end
    end
  end
  return table.concat(lines, "\n")
end

--- Radio command: the situation, to everybody.
function veafCampaign.reportSituation()
  if veafCampaign.isPersistent() then
    -- each side reads what it knows: the players' side does not see a garrison it has not revealed
    for side, coalitionId in pairs(veafCampaign.SIDES) do
      trigger.action.outTextForCoalition(coalitionId, veafCampaign.situationText(side), 30)
    end
    return
  end
  trigger.action.outText(veafCampaign.situationText(), 30)
end

--- What other modules add to the self-check: functions returning a list of lines.
veafCampaign.selfChecks = {}

--- One verdict line: OK or KO, then what was measured.
local function verdict(ok, key, ...)
  return veaf.t(ok and "campaign.check.ok" or "campaign.check.ko", veaf.t(key, ...))
end

--- The self-check, as text: one verdict per mechanism, readable in game without the log (ticket 09).
function veafCampaign.selfCheckText()
  local c, lines = veafCampaign.counters, {}
  local placed, unplaced, neutral, capturing, awake = 0, {}, {}, {}, 0
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      placed = placed + 1
    else
      table.insert(unplaced, zone.name)
    end
    if zone.entry.owner == "neutral" then
      table.insert(neutral, zone.name)
    end
    if zone.entry.capture then
      table.insert(capturing, string.format("%s %s %ds", zone.name, zone.entry.capture.side, math.floor(zone.entry.capture.seconds or 0)))
    end
    if zone.awake then
      awake = awake + 1
    end
  end
  -- the mission time and the beats so far: a check made before the first beat (10 s) has nothing to judge
  table.insert(lines, veaf.t("campaign.check.title", math.floor(timer.getTime()), c.beats))
  table.insert(lines, verdict(#unplaced == 0, "campaign.check.zones", placed, #veafCampaign.zoneList, table.concat(unplaced, ", ")))
  if veafCampaign.isPersistent() then
    local load = veafCampaign.loadResult or "-"
    table.insert(lines, verdict(load == "loaded" or load == "fresh", "campaign.check.load", load))
    table.insert(
      lines,
      verdict(veafCampaign.lastWriteOk ~= false, "campaign.check.save", c.stateWrites, tostring(veafCampaign.lastWriteOk))
    )
    table.insert(lines, verdict(true, "campaign.check.outcome", veafCampaign.over or "-"))
  end
  if veafCampaign.dormancyEnabled() then
    table.insert(
      lines,
      verdict(
        awake <= veafCampaign.setting("max_awake_zones"),
        "campaign.check.dormancy",
        awake,
        veafCampaign.setting("max_awake_zones"),
        c.wakes,
        c.sleeps
      )
    )
  end
  table.insert(lines, verdict(true, "campaign.check.capture", table.concat(neutral, ", "), table.concat(capturing, ", ")))
  table.insert(lines, verdict(true, "campaign.check.losses", c.eventsHandled, c.reinforcements))
  local factories, standing, buildings = 0, 0, 0
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone:isFactory() then
      local up, all = zone:structuresStanding()
      factories, standing, buildings = factories + 1, standing + up, buildings + all
    end
  end
  if factories > 0 then
    -- a factory without a building recorded never had any drawn: nothing would ever be produced there
    table.insert(lines, verdict(buildings > 0, "campaign.check.factories", factories, standing, buildings, c.structuresLost))
  end
  if veafCampaign.territoryEnabled() then
    local marks = #(veafCampaign.territoryMarks or {})
    table.insert(lines, verdict(marks > 0, "campaign.check.territory", c.territoryDrawings, marks))
  end
  for _, check in ipairs(veafCampaign.selfChecks) do
    local ok, extra = pcall(check, verdict)
    if ok and type(extra) == "table" then
      for _, line in ipairs(extra) do
        table.insert(lines, line)
      end
    elseif not ok then
      table.insert(lines, verdict(false, "campaign.check.failed", tostring(extra)))
    end
  end
  return table.concat(lines, "\n")
end

--- Radio command, for admins: the self-check.
function veafCampaign.reportSelfCheck()
  trigger.action.outText(veafCampaign.selfCheckText(), 45)
end

--- Radio command, for admins: what the module has done so far.
function veafCampaign.reportCounters()
  local c = veafCampaign.counters
  local text = veaf.t("campaign.counters", c.beats, c.zonesProcessed, c.drawings, c.spawns, c.eventsHandled, c.stateWrites)
  if veafCampaign.dormancyEnabled() then
    local awake = 0
    for _, zone in ipairs(veafCampaign.zoneList) do
      if zone.awake then
        awake = awake + 1
      end
    end
    text = text .. "\n" .. veaf.t("campaign.counters_dormancy", awake, c.wakes, c.sleeps, c.reinforcements)
  end
  trigger.action.outText(text, 20)
end

--- Build the "Campaign" radio menu: the situation for everybody, the counters for admins.
function veafCampaign.buildRadioMenu()
  if not veafRadio then
    return
  end
  veafCampaign.rootPath = veafRadio.addRootMenu("menu.campaign.root")
  veafRadio.addCommandToSubmenu(
    veaf.t("menu.campaign.situation"),
    veafCampaign.rootPath,
    veafCampaign.reportSituation,
    nil,
    veafRadio.USAGE_ForAll
  )
  veafRadio.refreshRadioMenu()
end

--- The "(admin)" commands of the Campaign menu, added once every other entry is: on the first server evening
--- (2026-11-16) they came before the shop and the rest, which fell to the menu's second page.
function veafCampaign.buildAdminMenu()
  if not (veafRadio and veafCampaign.rootPath) then
    return
  end
  -- the "(admin)" commands ask the admin level: a secured command asks a senior pilot by default, and a
  -- senior pilot opened the self-check on the first server evening (2026-11-16)
  -- `veafRadio` sorts a menu's entries by label, commands before submenus: the order they are added in
  -- changes nothing (2026-11-17, second server evening), `sortLast` puts them after every other entry
  local function adminCommand(title, method, rank)
    local command = veafRadio.addSecuredCommandToSubmenu(veaf.t(title), veafCampaign.rootPath, method)
    if command then
      command.securityLevel = veafSecurity and veafSecurity.LEVEL_ADMIN or 90
      command.sortLast = true
      command.sortKey = rank
    end
    return command
  end
  adminCommand("menu.campaign.counters", veafCampaign.reportCounters, "1")
  adminCommand("menu.campaign.self_check", veafCampaign.reportSelfCheck, "2")
  if veafCampaign.isPersistent() then
    adminCommand("menu.campaign.reset", veafCampaign.resetCampaign, "3")
  end
  veafRadio.refreshRadioMenu()
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- State file
-------------------------------------------------------------------------------------------------------------------------------------------------------------

local function isArray(value)
  local count = 0
  for _ in pairs(value) do
    count = count + 1
  end
  return count == #value
end

--- Serialize a value as a Lua literal, keys sorted, so that the same state always reads the same.
--- What `luadata` reads on the tools' side: numbers, strings, booleans, and tables of those.
--- @param value any
--- @return string
function veafCampaign.serialize(value)
  local kind = type(value)
  if kind == "number" then
    if value == math.floor(value) and math.abs(value) < 1e15 then
      return string.format("%d", value)
    end
    return string.format("%.17g", value)
  elseif kind == "boolean" then
    return tostring(value)
  elseif kind == "string" then
    return string.format("%q", value)
  elseif kind == "table" then
    local parts = {}
    if isArray(value) then
      for _, item in ipairs(value) do
        table.insert(parts, veafCampaign.serialize(item))
      end
    else
      local keys = {}
      for key in pairs(value) do
        table.insert(keys, key)
      end
      table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
      end)
      for _, key in ipairs(keys) do
        local literal = type(key) == "number" and string.format("[%d]", key) or string.format("[%q]", tostring(key))
        table.insert(parts, literal .. "=" .. veafCampaign.serialize(value[key]))
      end
    end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return "nil"
end

--- The scenery destroyed so far: what earlier missions recorded, plus what `veafMissionDb` saw die in
--- this one (ticket 07). One entry per object id.
function veafCampaign.destroyedScenery()
  local list, seen = {}, {}
  for _, record in ipairs(veafCampaign.data.scenery_destroyed or {}) do
    seen[record.id] = true
    table.insert(list, record)
  end
  local ids = {}
  for id in pairs(veafMissionDb and veafMissionDb.destroyedScenery or {}) do
    table.insert(ids, id)
  end
  table.sort(ids)
  for _, id in ipairs(ids) do
    if not seen[id] then
      local record = veafMissionDb.destroyedScenery[id]
      table.insert(list, { id = id, x = record.position.x, z = record.position.z, type = record.typeName })
    end
  end
  return list
end

--- How many missiles a unit has left, or nil when it carries none or cannot be asked (ticket 06).
local function missilesLeft(unitName)
  local unit = Unit.getByName(unitName)
  if not unit or not unit.getAmmo then
    return nil
  end
  local ok, ammo = pcall(unit.getAmmo, unit)
  if not ok or type(ammo) ~= "table" then
    return nil
  end
  local missiles, carries = 0, false
  for _, item in ipairs(ammo) do
    if item.desc and item.desc.category == Weapon.Category.MISSILE then
      carries = true
      missiles = missiles + (item.count or 0)
    end
  end
  return carries and missiles or nil
end

--- Record, on every live garrison unit that carries missiles, how many it has left.
function VeafCampaignZone:recordMissiles()
  for _, group in ipairs(self.entry.garrison or {}) do
    for unitIndex, unit in ipairs(group.units) do
      if unit.alive then
        local missiles = missilesLeft(veafCampaign.unitName(group, unitIndex))
        if missiles then
          unit.missiles = missiles
        end
      end
    end
  end
end

--- What the zone's airbase warehouse holds now, or nil (ticket 06). Whether the counts are exact, and
--- cover aircraft as well as weapons, is to be measured in game.
function VeafCampaignZone:readWarehouse()
  local airbase = self.entry.airbase and Airbase.getByName(self.entry.airbase)
  if not (airbase and airbase.getWarehouse) then
    return nil
  end
  local ok, inventory = pcall(function()
    return airbase:getWarehouse():getInventory()
  end)
  if ok and type(inventory) == "table" then
    return inventory
  end
  return nil
end

--- A DCS object's point, or nil when it cannot be read (gone, or not a unit).
local function pointOf(object)
  if not (object and object.getPoint) then
    return nil
  end
  local ok, point = pcall(object.getPoint, object)
  return ok and type(point) == "table" and point or nil
end

--- The terrain elevation at a point of the map, in whole metres above sea level (FEAT-CAMPAIGN-SITAC-ELEVATION 01): what
--- the F10 map gives under the cursor. `land.getHeight` takes a vec2, whose `y` is the easting (docs/agents/dcs-coordinates.md).
--- @param x number the northing
--- @param z number the easting
--- @return number
local function elevationAt(x, z)
  return math.floor(land.getHeight({ x = x, y = z }) + 0.5)
end

--- A position in the sitac's Foothold shape: `latitude`, `longitude`, `altitude` (metres above sea level).
local function placed(entry, point)
  local latitude, longitude = coord.LOtoLL(point)
  entry.latitude, entry.longitude, entry.altitude = latitude, longitude, point.y
  return entry
end

--- The true heading, in degrees from the true north (0 to 360), of a direction `{ x, z }` on the map at `point`: the
--- bearing from the point to another one a kilometre along it, both converted to lat/lon. The map's own north (`x`) is
--- off the true north by the projection's grid convergence, a degree or two over a theatre: a web map draws on true
--- bearings (FEAT-CAMPAIGN-SITAC-CONTROLLER 06). Nil for a direction of no length.
--- @param point table a point with `x` and `z`
--- @param x number the direction's northing component, on the map
--- @param z number its easting component
--- @return number|nil
local function trueHeading(point, x, z)
  local length = math.sqrt(x * x + z * z)
  if length == 0 then
    return nil
  end
  local lat1, lon1 = coord.LOtoLL({ x = point.x, y = 0, z = point.z })
  local lat2, lon2 = coord.LOtoLL({ x = point.x + x / length * 1000, y = 0, z = point.z + z / length * 1000 })
  local phi1, phi2 = math.rad(lat1), math.rad(lat2)
  local dLon = math.rad(lon2 - lon1)
  local y = math.sin(dLon) * math.cos(phi2)
  local east = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(dLon)
  return math.deg(math.atan2(y, east)) % 360
end

--- A heading in degrees from the map's north, as a true heading at `point` (`trueHeading`); nil for a nil heading.
--- @param point table a point with `x` and `z`
--- @param mapHeading number|nil degrees from the map's north
--- @return number|nil
local function trueHeadingOf(point, mapHeading)
  if mapHeading == nil then
    return nil
  end
  local radians = math.rad(mapHeading)
  return trueHeading(point, math.cos(radians), math.sin(radians))
end

--- Where a unit points and how fast it goes: its `heading` in degrees from the map's north (0 to 360; `trueHeadingOf`
--- turns it into a true one, a coordinate conversion the incremental save's snapshot must not make) and its ground
--- `speed` in m/s (the vertical part left out, as a controller's scope reads it), each nil when DCS cannot give it.
--- Shared by the players' aircraft of the live feed, the enemy aircraft and the ground units.
--- @param unit table a DCS unit
--- @return number|nil heading
--- @return number|nil speed
local function motionOf(unit)
  local heading, speed
  local okPosition, position = pcall(unit.getPosition, unit)
  if okPosition and type(position) == "table" and position.x then
    heading = math.deg(math.atan2(position.x.z, position.x.x)) % 360
  end
  local okVelocity, velocity = pcall(unit.getVelocity, unit)
  if okVelocity and type(velocity) == "table" and velocity.x then
    speed = math.sqrt(velocity.x ^ 2 + velocity.z ^ 2)
  end
  return heading, speed
end

--- How far a gun-only air defence unit reaches, in metres (FEAT-CAMPAIGN-SITAC-CONTROLLER 12): an estimation, not a
--- measure. DCS gives a shell no range (the `desc` of a shell in `getAmmo` has none), so every gun gets the same figure,
--- that of a light anti-aircraft gun (ZSU-23-4, ZU-23).
veafCampaign.GUN_THREAT = 3000

--- The longest missile range of each air defence type measured so far, in metres, by type name: read once on a live
--- unit of the type (`getAmmo`, `rangeMaxAltMax`). A type no unit of was ever read awake has none.
veafCampaign.missileReach = {}

--- An air defence unit's engagement range on the web map, in metres (FEAT-CAMPAIGN-SITAC-CONTROLLER 12): its type's
--- longest missile range (`missileReach`, measured on `unit` when the type has none yet), else `GUN_THREAT` for a gun;
--- nil for a unit that is no air defence (`unitRole` other than `sam` or `aaa`), and for a radar, a command post or a
--- launcher whose type was never read awake.
--- @param typeName string|nil
--- @param unit table|nil the live DCS unit, when there is one
--- @return number|nil
function veafCampaign.unitThreat(typeName, unit)
  local role = veafCampaign.unitRole(typeName)
  if role ~= "sam" and role ~= "aaa" then
    return nil
  end
  if veafCampaign.missileReach[typeName] == nil and unit and unit.getAmmo then
    local ok, ammo = pcall(unit.getAmmo, unit)
    for _, item in ipairs(ok and type(ammo) == "table" and ammo or {}) do
      local desc = item.desc
      if desc and desc.category == Weapon.Category.MISSILE and type(desc.rangeMaxAltMax) == "number" and desc.rangeMaxAltMax > 0 then
        veafCampaign.missileReach[typeName] = math.max(veafCampaign.missileReach[typeName] or 0, desc.rangeMaxAltMax)
      end
    end
  end
  return veafCampaign.missileReach[typeName] or (role == "aaa" and veafCampaign.GUN_THREAT or nil)
end

--- What DCS calls each weapon category, as the live feed names it (`weaponsOf`); shells are left out.
local WEAPON_KINDS = { [1] = "missile", [2] = "rocket", [3] = "bomb", [4] = "torpedo" }

--- A short summary of what a unit carries (FEAT-CAMPAIGN-SITAC-CONTROLLER 13): from `getAmmo`, one entry per weapon,
--- `{ name, count, kind }`, `kind` one of `WEAPON_KINDS`, sorted by name; guns and their shells left out. An empty list
--- for a unit that carries nothing (DCS's `getAmmo` then gives nil); nil when it cannot be read.
--- @param unit table a DCS unit
--- @return table|nil
local function weaponsOf(unit)
  local ok, ammo = pcall(unit.getAmmo, unit)
  if not ok then
    return nil
  end
  local byName, weapons = {}, {}
  for _, item in ipairs(type(ammo) == "table" and ammo or {}) do
    local desc = item.desc or {}
    local kind = WEAPON_KINDS[desc.category]
    local name = desc.displayName or desc.typeName
    if kind and name and (item.count or 0) > 0 then
      local entry = byName[name]
      if entry then
        entry.count = entry.count + item.count
      else
        entry = { name = name, count = item.count, kind = kind }
        byName[name] = entry
        table.insert(weapons, entry)
      end
    end
  end
  table.sort(weapons, function(a, b)
    return a.name < b.name
  end)
  return weapons
end

--- A unit's internal fuel, a fraction of a full internal tank (`Unit:getFuel`, above 1 with external tanks), to the
--- thousandth; nil when it cannot be read.
--- @param unit table a DCS unit
--- @return number|nil
local function fuelOf(unit)
  local ok, fuel = pcall(unit.getFuel, unit)
  if ok and type(fuel) == "number" then
    return math.floor(fuel * 1000 + 0.5) / 1000
  end
  return nil
end

--- Each player's spawn, by unit name: `{ player, at, objectId }`, `at` the mission time of his birth in that aircraft.
--- The contact card of the website belongs to the pair « player + spawn » (FEAT-CAMPAIGN-SITAC-CONTROLLER 16).
veafCampaign.playerSpawns = {}

--- Seconds within which a second event on the same unit, player and object is the same spawn: a slot raises a birth
--- and a player-enter event together.
veafCampaign.SAME_SPAWN_SECONDS = 10

--- The runtime object id of a unit (`id_`): the one SRS reports as the client's `unitId` (`LoGetPlayerPlaneId`), so the
--- bot can tie an SRS client to its aircraft. Not `Unit.getID`, the mission editor's unit id.
--- @return number|nil
local function objectIdOf(unit)
  return type(unit.id_) == "number" and unit.id_ or nil
end

--- Note that `player` spawned in `unit` at `now`, unless it is the same spawn as the one known (same player and object,
--- less than `SAME_SPAWN_SECONDS` ago).
--- @return table|nil the spawn, `{ player, at, objectId }`
local function noteSpawn(unit, player, now)
  local ok, name = pcall(unit.getName, unit)
  if not ok or not name then
    return nil
  end
  local objectId = objectIdOf(unit)
  local known = veafCampaign.playerSpawns[name]
  if known and known.player == player and known.objectId == objectId and now - known.at < veafCampaign.SAME_SPAWN_SECONDS then
    return known
  end
  local spawn = { player = player, at = now, objectId = objectId }
  veafCampaign.playerSpawns[name] = spawn
  return spawn
end

--- A player is born in an aircraft: his spawn time is now, even in the slot he just left with the same unit id.
--- @param event table the S_EVENT_BIRTH or S_EVENT_PLAYER_ENTER_UNIT as veafEventHandler hands it over
function veafCampaign.onPlayerSpawn(event)
  local unit, player = veafCampaign.playerUnitOf(event)
  if unit then
    noteSpawn(unit, player, timer.getTime())
  end
end

--- The mission time, in whole seconds, `player` spawned in `unit`: his birth event's, or now when no event was seen
--- for him in that unit (a script loaded after his birth).
--- @return number|nil
local function spawnedAtOf(unit, player)
  local ok, name = pcall(unit.getName, unit)
  local known = ok and name and veafCampaign.playerSpawns[name]
  if not (known and known.player == player) then
    known = noteSpawn(unit, player, timer.getTime())
  end
  return known and math.floor(known.at)
end

--- The callsign of a unit's slot as DCS gives it (`Unit.getCallsign`, « Enfield11 »), nil when it gives none.
--- @return string|nil
local function callsignOf(unit)
  local ok, callsign = pcall(unit.getCallsign, unit)
  if ok and type(callsign) == "string" and callsign ~= "" then
    return callsign
  end
  return nil
end

--- The players in a slot, both sides, in Foothold's `players` shape (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 02), plus the
--- slot's `callsign` (`callsignOf`) and the `spawnedAt` of the player in it (`spawnedAtOf`). As fresh as the state
--- write: the block is written with it.
--- @return table a list
function veafCampaign.sitacPlayers()
  local players = {}
  for _, side in ipairs({ "blue", "red" }) do
    local ok, units = pcall(coalition.getPlayers, veafCampaign.SIDES[side])
    for _, unit in ipairs(ok and type(units) == "table" and units or {}) do
      local okName, name = pcall(unit.getPlayerName, unit)
      local okType, typeName = pcall(unit.getTypeName, unit)
      local point = pointOf(unit)
      if okName and name and okType and point then
        local entry = placed({ coalition = side, unitType = typeName, playerName = name }, point)
        entry.callsign, entry.spawnedAt = callsignOf(unit), spawnedAtOf(unit, name)
        table.insert(players, entry)
      end
    end
  end
  return players
end

--- The first unit of a group, or nil when the group is gone.
local function firstUnit(groupName)
  local group = Group.getByName(groupName)
  if not (group and group.getUnit) then
    return nil
  end
  local ok, unit = pcall(group.getUnit, group, 1)
  return ok and unit or nil
end

--- The players' side's pilots on the ground that the CSAR module waits to rescue, AI included, in Foothold's
--- `ejectedPilots` shape (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 04): `lostCredits` the credits held at the ejection,
--- lost then. A pilot picked up leaves the CSAR registry, and the list.
--- @return table a list, in the order of the CSAR groups' names
function veafCampaign.sitacEjectedPilots()
  local pilots = {}
  if not (csar and type(csar.woundedGroups) == "table") then
    return pilots
  end
  local own = veafCampaign.SIDES[veafCampaign.playerSide()]
  local lost = veafCampaignEconomy and veafCampaignEconomy.lostAtEjection or {}
  local names = {}
  for groupName in pairs(csar.woundedGroups) do
    table.insert(names, groupName)
  end
  table.sort(names)
  for _, groupName in ipairs(names) do
    local wounded = csar.woundedGroups[groupName]
    local point = wounded.side == own and pointOf(firstUnit(groupName))
    if point then
      table.insert(
        pilots,
        placed({
          playerName = wounded.player or wounded.desc or groupName,
          lostCredits = lost[wounded.originalUnit] or 0,
          -- the ground under him, besides his own `altitude` (FEAT-CAMPAIGN-SITAC-ELEVATION 01)
          elevation = elevationAt(point.x, point.z),
        }, point)
      )
    end
  end
  return pilots
end

--- What a support aircraft is: `awacs`, `tanker_boom`, `tanker_basket`, `tanker_both`, or `tanker` when how it
--- refuels is not known here; nil for anything else.
local function supportKind(unit)
  local function has(attribute)
    local ok, value = pcall(unit.hasAttribute, unit, attribute)
    return ok and value == true
  end
  if has("AWACS") then
    return "awacs"
  end
  local okType, typeName = pcall(unit.getTypeName, unit)
  local boom = veafCampaignEconomy and veafCampaignEconomy.BOOM_TANKERS and veafCampaignEconomy.BOOM_TANKERS[typeName]
  local basket = veafCampaignEconomy and veafCampaignEconomy.BASKET_TANKERS and veafCampaignEconomy.BASKET_TANKERS[typeName]
  if okType and boom and basket then
    return "tanker_both"
  elseif okType and boom then
    return "tanker_boom"
  elseif okType and basket then
    return "tanker_basket"
  elseif has("Tankers") then
    return "tanker"
  end
  return nil
end

--- The most waypoints of a support aircraft's route the sitac block carries (it is rewritten every minute).
veafCampaign.SITAC_MAX_ROUTE_POINTS = 40

--- The planned route of each support aircraft, by group name, read once: `{ route, orbit }`, or `false` when the
--- mission holds none. The route is the Mission Editor's, static: it never moves with the aircraft.
veafCampaign.supportRoutes = {}

--- A Mission Editor waypoint in the sitac's shape. The editor's `y` is the runtime `z`.
local function routePoint(point)
  local latitude, longitude = coord.LOtoLL({ x = point.x, y = 0, z = point.y })
  return { latitude = latitude, longitude = longitude, altitude = point.alt, speed = point.speed }
end

--- The planned route of a support aircraft and its orbit, from its Mission Editor group (FEAT-CAMPAIGN-SITAC-ROUTES).
--- `orbit` is there when a waypoint carries an Orbit task: its `pattern`, `altitude` and `speed`, and `points`, the
--- waypoint holding the task and, for a `Race-Track`, the next one (DCS flies the leg between the two).
--- @param name string the group's name
--- @return table|false `{ route = list of points, orbit = table|nil }`, or false when the mission has no route for it
local function plannedRoute(name)
  local cached = veafCampaign.supportRoutes[name]
  if cached ~= nil then
    return cached
  end
  local ok, data = pcall(veaf.getGroupData, name)
  local points = ok and type(data) == "table" and data.route and data.route.points
  local planned = false
  if type(points) == "table" and #points > 0 then
    planned = { route = {} }
    for index, point in ipairs(points) do
      if index <= veafCampaign.SITAC_MAX_ROUTE_POINTS then
        table.insert(planned.route, routePoint(point))
      end
      local tasks = not planned.orbit and point.task and point.task.params and point.task.params.tasks
      for _, task in pairs(tasks or {}) do
        if task.id == "Orbit" and task.params then
          local following = task.params.pattern == "Race-Track" and points[index + 1] or nil
          planned.orbit = {
            pattern = task.params.pattern,
            altitude = task.params.altitude,
            speed = task.params.speed,
            points = { routePoint(point), following and routePoint(following) or nil },
          }
          break
        end
      end
    end
  end
  veafCampaign.supportRoutes[name] = planned
  return planned
end

--- The orbit a support aircraft was last moved to by `veafMove.moveTanker` (the SUPPORT module or a player's marker),
--- in the sitac's shape, or nil when it was never moved since its birth (FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT).
--- @param name string the group's name
--- @return table|nil `{ pattern, altitude, speed, points }`
local function movedOrbit(name)
  local moved = veafMove and veafMove.orbits and veafMove.orbits[name]
  if type(moved) ~= "table" or type(moved.points) ~= "table" then
    return nil
  end
  local points = {}
  for _, point in ipairs(moved.points) do
    table.insert(points, routePoint(point))
  end
  return { pattern = moved.pattern, altitude = moved.altitude, speed = moved.speed, points = points }
end

--- The bullseye of each side the mission declares one for, as `{ latitude, longitude }` (the mission table's vec2:
--- its `y` is the runtime `z`). A side with none is left out.
--- @return table `{ blue = ..., red = ... }`
function veafCampaign.sitacBullseye()
  local bullseye = {}
  for side in pairs(veafCampaign.SIDES) do
    local vec2 = veaf.getBullseye and veaf.getBullseye(side)
    if type(vec2) == "table" and vec2.x and vec2.y then
      local latitude, longitude = coord.LOtoLL({ x = vec2.x, y = 0, z = vec2.y })
      bullseye[side] = { latitude = latitude, longitude = longitude }
    end
  end
  return bullseye
end

--- The players' side's AWACS and tankers the SUPPORT module holds (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 06): where each
--- flies now, its kind, frequency (MHz) and TACAN; one that is gone is listed by its name, `alive = false`. A flying
--- one also carries its planned `route` and `orbit` when the mission has them (FEAT-CAMPAIGN-SITAC-ROUTES); once moved,
--- the orbit it was moved to and no route (FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT).
--- @return table a list, in the module's order
function veafCampaign.sitacSupport()
  local list = {}
  if not (veafSupport and veafSupport.setting) then
    return list
  end
  local own = veafCampaign.playerSide()
  for _, name in ipairs(veafSupport.setting("assets") or {}) do
    local unit = firstUnit(name)
    local okAlive, alive = false, false
    if unit and unit.isExist then
      okAlive, alive = pcall(unit.isExist, unit)
    end
    local point = okAlive and alive and pointOf(unit)
    if not point then
      table.insert(list, { name = name, alive = false })
    else
      local okSide, side = pcall(unit.getCoalition, unit)
      if okSide and side == veafCampaign.SIDES[own] then
        local radio = veaf.getTankerData and veaf.getTankerData(name) or {}
        local tacan = radio.tankerTacanChannel and (tostring(radio.tankerTacanChannel) .. (radio.tankerTacanMode or "")) or nil
        local planned = plannedRoute(name)
        local moved = movedOrbit(name)
        table.insert(
          list,
          placed({
            name = name,
            kind = supportKind(unit),
            side = own,
            frequency = radio.tankerFrequency,
            tacan = tacan,
            alive = true,
            route = not moved and planned and planned.route or nil,
            orbit = moved or planned and planned.orbit or nil,
          }, point)
        )
      end
    end
  end
  return list
end

--- The MGRS string DCS computes for a point, to 1 m: grid zone, 100 km square, easting and northing, 5 + 5 digits.
--- @param lat number
--- @param lon number
--- @return string for example `37S BV 12345 67890`
local function mgrsOf(lat, lon)
  return veafGeo.toStringMGRS(coord.LLtoMGRS(lat, lon), 5)
end

--- The family of each aircraft type already read, by type name (`aircraftRole`).
local aircraftRoles = {}

--- An aircraft type's family on the web map, read from its DCS attributes (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 01):
--- `awacs`, `tanker`, `uav`, `helicopter`, `bomber`, `attack`, `fighter`, `transport` or `other`, first match in this
--- order (an MQ-9 is a `uav` though DCS also lists it a battle plane; a Tu-22M3 a `bomber`). Read once per type.
--- @param typeName string|nil
--- @return string
function veafCampaign.aircraftRole(typeName)
  if typeName == nil then
    return "other"
  end
  local role = aircraftRoles[typeName]
  if role then
    return role
  end
  local a = attributesOf(typeName)
  if a["AWACS"] then
    role = "awacs"
  elseif a["Tankers"] then
    role = "tanker"
  elseif a["UAVs"] then
    role = "uav"
  elseif a["Helicopters"] then
    role = "helicopter"
  elseif a["Bombers"] or a["Strategic bombers"] then
    role = "bomber"
  elseif a["Battleplanes"] then
    role = "attack"
  elseif a["Fighters"] or a["Interceptors"] or a["Multirole fighters"] then
    role = "fighter"
  elseif a["Transports"] then
    role = "transport"
  else
    role = "other"
  end
  aircraftRoles[typeName] = role
  return role
end

--- A sitac unit, converted from what `sitacUnitRecords` read: its side, kind (`garrison`, `convoy` or `aircraft`), type, family
--- (`role`, FEAT-CAMPAIGN-SITAC-UNIT-ICONS 01), group,
--- position (lat, lon and MGRS), zone, whether the players' side knows of it, and a convoy's first vehicle its `route`
--- (FEAT-CAMPAIGN-SITAC-UNITS 01). The coordinate conversions are here, not in the read: the incremental save does
--- them a batch per tick (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01).
--- @param record table one of `sitacUnitRecords`
--- @return table
function veafCampaign.sitacUnitOf(record)
  local lat, lon = coord.LOtoLL({ x = record.x, y = 0, z = record.z })
  local route
  if record.route then
    route = {}
    for _, point in ipairs(record.route) do
      local pointLat, pointLon = coord.LOtoLL({ x = point.x, y = 0, z = point.z })
      table.insert(route, { pointLat, pointLon })
    end
  end
  local aircraft = record.kind == "aircraft"
  return {
    side = record.side,
    kind = record.kind,
    type = record.type,
    role = aircraft and veafCampaign.aircraftRole(record.type) or veafCampaign.unitRole(record.type),
    group = record.group,
    lat = lat,
    lon = lon,
    mgrs = mgrsOf(lat, lon),
    zone = record.zone,
    detected = record.detected,
    route = route,
    -- an aircraft only (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 01): metres above sea level
    altitude = record.altitude,
    -- anything but an aircraft (FEAT-CAMPAIGN-SITAC-ELEVATION 01): the terrain elevation at its place, metres
    elevation = not aircraft and elevationAt(record.x, record.z) or nil,
    -- every unit (FEAT-CAMPAIGN-SITAC-CONTROLLER 06): degrees true (the record's is from the map's north), ground
    -- speed in m/s
    heading = trueHeadingOf(record, record.heading),
    speed = record.speed,
    -- an air defence unit's engagement range, metres (FEAT-CAMPAIGN-SITAC-CONTROLLER 12)
    threat = record.threat,
  }
end

--- A point of the map as a `[lat, lon]` pair, the order a web map takes.
--- @param p table a point with `x` and `z`
--- @return table `{ lat, lon }`
function veafCampaign.latLonPair(p)
  local lat, lon = coord.LOtoLL({ x = p.x, y = 0, z = p.z })
  return { lat, lon }
end

--- A convoy's axis, the line the F10 map draws, as two `[lat, lon]` pairs; nil when the record has none.
--- @param record table the convoy's record
--- @return table|nil
function veafCampaign.convoyAxis(record)
  if record.axisFrom and record.axisTo then
    return { veafCampaign.latLonPair(record.axisFrom), veafCampaign.latLonPair(record.axisTo) }
  end
  return nil
end

--- Seconds a radar detection pass stands for (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 02): the live feed asks every second,
--- the radars are asked at most this often. A map refreshed every 10 s is enough for a controller.
veafCampaign.DETECTION_SECONDS = 10

--- The last radar detection pass: `{ at, names, groups }`, `names` the set of unit names the players' side radars see,
--- `groups` how many groups were asked; nil before the first one.
veafCampaign.radarDetection = nil

--- The attributes that tell a radar when DCS cannot say whether a type carries one (`Unit:hasSensors` missing).
veafCampaign.RADAR_ATTRIBUTES = { "AWACS", "EWR", "SAM SR", "SAM TR" }

--- Whether each unit type already read carries a radar, by type name (`carriesRadar`).
local radarTypes = {}

--- Whether a unit's type carries a radar: what DCS says of its sensors (`Unit:hasSensors(Unit.SensorType.RADAR)`), which
--- covers an AWACS, an EWR, a SAM's search and tracking radars, a warship and a fighter alike; failing that, its DCS
--- attributes (`RADAR_ATTRIBUTES`). Never a list of types. Read once per type.
--- @param unit table a DCS unit
--- @param typeName string its type
--- @return boolean
local function carriesRadar(unit, typeName)
  local known = radarTypes[typeName]
  if known == nil then
    local sensor = Unit.SensorType and Unit.SensorType.RADAR
    local ok, value = false, nil
    if sensor and unit.hasSensors then
      ok, value = pcall(unit.hasSensors, unit, sensor)
    end
    if ok and value ~= nil then
      known = value == true
    else
      known = false
      for _, attribute in ipairs(veafCampaign.RADAR_ATTRIBUTES) do
        local okAttribute, has = pcall(unit.hasAttribute, unit, attribute)
        if okAttribute and has == true then
          known = true
          break
        end
      end
    end
    radarTypes[typeName] = known
  end
  return known
end

--- Whether a group holds a radar that works now: a unit with a radar that exists and is active (a late-activated group
--- answers `isExist`, only `isActive` tells; `docs/agents/dcs-runtime-traps.md`), flown by the AI, and in the air for an
--- aircraft. A human pilot's radar does not count: DCS gives no access to what it sees.
--- @param group table a DCS group
--- @param airborne boolean true for an aircraft group
--- @return boolean
local function hasWorkingRadar(group, airborne)
  local okUnits, units = pcall(group.getUnits, group)
  for _, unit in ipairs(okUnits and type(units) == "table" and units or {}) do
    local okType, typeName = pcall(unit.getTypeName, unit)
    if okType and typeName and carriesRadar(unit, typeName) then
      local okAlive, alive = pcall(veaf.isUnitAlive, unit)
      local okAir, inAir, okPlayer, player = true, true, true, nil
      if airborne then
        okAir, inAir = pcall(unit.inAir, unit)
        okPlayer, player = pcall(unit.getPlayerName, unit)
      end
      if okAlive and alive and okAir and inAir and okPlayer and player == nil then
        return true
      end
    end
  end
  return false
end

--- The names of the units the players' side radars see now (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 02, David, 2026-12-12:
--- every radar of the side, not only AWACS and EWR): `Controller:getDetectedTargets(RADAR, DLINK)` (radar and datalink) on the controller of
--- each group of the side, aircraft, helicopters, ground and ships, holding a working radar (`hasWorkingRadar`), each group
--- asked once. Ground units and ships have no controller of their own in DCS, only their group. Visual and optical
--- detection do not count: they are not on a controller's screen. The entries are objects of any category (a missile, a
--- static): each is read under `pcall`, as `veafSpawnAircraft` learned (2026-09-01, "Static doesn't exist"). A pass stands
--- for `DETECTION_SECONDS`; nothing sticks: an aircraft no radar sees any more is out of the next pass.
--- @return table the set of unit names
function veafCampaign.radarDetectedNames()
  local now = timer.getTime()
  local last = veafCampaign.radarDetection
  if last and now >= last.at and now - last.at < veafCampaign.DETECTION_SECONDS then
    return last.names
  end
  local names, asked = {}, 0
  local detection = Controller and Controller.Detection or {}
  local own = veafCampaign.SIDES[veafCampaign.playerSide()]
  if detection.RADAR and own then
    local categories = {
      { Group.Category.AIRPLANE, true },
      { Group.Category.HELICOPTER, true },
      { Group.Category.GROUND, false },
      { Group.Category.SHIP, false },
    }
    for _, category in ipairs(categories) do
      local okGroups, groups = pcall(coalition.getGroups, own, category[1])
      for _, group in ipairs(okGroups and type(groups) == "table" and groups or {}) do
        if hasWorkingRadar(group, category[2]) then
          asked = asked + 1
          local okTargets, targets = pcall(function()
            return group:getController():getDetectedTargets(detection.RADAR, detection.DLINK)
          end)
          for _, target in ipairs(okTargets and type(targets) == "table" and targets or {}) do
            local object = type(target) == "table" and target.object
            if object then
              local okName, name = pcall(object.getName, object)
              if okName and name then
                names[name] = true
              end
            end
          end
        end
      end
    end
  end
  veafCampaign.radarDetection = { at = now, names = names, groups = asked }
  return names
end

--- The enemy side's AI aircraft and helicopters in flight, as references not read yet (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT
--- 01), whatever spawned them: `kind = "aircraft"`, its unit as `object`, and `detected` when a radar of the players' side
--- sees it (`radarDetectedNames`). Left out: a unit on the ground, one not activated yet, one with a human pilot (the
--- `players` list has them), and a support aircraft of the SUPPORT module (the `support` list has them).
--- @return table a list
function veafCampaign.sitacAircraftRefs()
  local refs = {}
  local enemy = veafCampaign.enemyOf(veafCampaign.playerSide())
  local side = veafCampaign.SIDES[enemy]
  if side == nil then
    return refs
  end
  local support = {}
  if veafSupport and veafSupport.setting then
    for _, name in ipairs(veafSupport.setting("assets") or {}) do
      support[name] = true
    end
  end
  local detectedNames
  for _, category in ipairs({ Group.Category.AIRPLANE, Group.Category.HELICOPTER }) do
    local okGroups, groups = pcall(coalition.getGroups, side, category)
    for _, group in ipairs(okGroups and type(groups) == "table" and groups or {}) do
      local okGroupName, groupName = pcall(group.getName, group)
      local okUnits, units = pcall(group.getUnits, group)
      if okGroupName and groupName and not support[groupName] and okUnits and type(units) == "table" then
        for _, unit in ipairs(units) do
          local okAlive, alive = pcall(veaf.isUnitAlive, unit)
          local okAir, inAir = pcall(unit.inAir, unit)
          local okPlayer, player = pcall(unit.getPlayerName, unit)
          local okName, name = pcall(unit.getName, unit)
          local okType, typeName = pcall(unit.getTypeName, unit)
          if okAlive and alive and okAir and inAir and okPlayer and player == nil and okName and okType then
            detectedNames = detectedNames or veafCampaign.radarDetectedNames()
            table.insert(refs, {
              side = enemy,
              kind = "aircraft",
              type = typeName,
              group = groupName,
              name = name,
              object = unit,
              detected = detectedNames[name] == true,
            })
          end
        end
      end
    end
  end
  return refs
end

--- The units a web map can place, as references not read yet (FEAT-CAMPAIGN-SITAC-REALTIME 01): the living garrison
--- units of every zone held by a side and the vehicles of every convoy under way, with what they are but not where;
--- then the enemy side's AI aircraft in flight (`sitacAircraftRefs`) unless `groundOnly`: the live feed sends those
--- with the players' aircraft, at their rate.
--- Cheap: no point read, no conversion; `sitacUnitRecordOf` reads each one, so the live feed can read a batch per tick.
--- `detected` is true for the players' side; for the other side, a garrison's is its zone's detected level now
--- (`isDetected`), and a convoy's vehicles are not by their report: it only informs (the sitac `convoys` entry). The first vehicle of a convoy is `first` and carries its `route` (the F10 axis).
--- Whatever its zone's level, an enemy garrison unit or convoy vehicle a players' side radar sees is `detected`
--- (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY 04): the radar pass of the aircraft (`radarDetectedNames`), read once.
--- @param groundOnly boolean|nil leave the aircraft out
--- @return table a list
function veafCampaign.sitacUnitRefs(groundOnly)
  local refs = {}
  local own = veafCampaign.playerSide()
  local seen
  local function seenByRadar(name)
    seen = seen or veafCampaign.radarDetectedNames()
    return name ~= nil and seen[name] == true
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    local entry = zone.entry
    if veafCampaign.SIDES[entry.owner] ~= nil then
      local detected = entry.owner == own or veafCampaign.isDetected(zone)
      local awake = zone.awake ~= false
      for _, group in ipairs(entry.garrison or {}) do
        for index, unit in ipairs(group.units or {}) do
          if unit.alive then
            local name = veafCampaign.unitName(group, index)
            table.insert(refs, {
              side = entry.owner,
              kind = "garrison",
              type = unit.type,
              group = group.name,
              name = name,
              record = unit,
              awake = awake,
              zone = zone.name,
              detected = detected or seenByRadar(name),
            })
          end
        end
      end
    end
  end
  for _, record in ipairs(veafCampaign.convoys) do
    if not record.ended then
      local detected = record.side == own
      -- raw points: converted with the unit, in the drain (`sitacUnitOf`)
      local route
      if record.axisFrom and record.axisTo then
        route = { { x = record.axisFrom.x, z = record.axisFrom.z }, { x = record.axisTo.x, z = record.axisTo.z } }
      end
      local first = true
      for _, vehicle in ipairs(veafCampaign.convoyUnits(record)) do
        local okName, name = pcall(vehicle.getName, vehicle)
        table.insert(refs, {
          side = record.side,
          kind = "convoy",
          type = vehicle:getTypeName(),
          group = record.name,
          name = okName and name or nil,
          object = vehicle,
          zone = record.to,
          detected = detected or seenByRadar(okName and name or nil),
          route = route,
          first = first,
        })
        route, first = nil, nil
      end
    end
  end
  if not groundOnly then
    for _, ref in ipairs(veafCampaign.sitacAircraftRefs()) do
      table.insert(refs, ref)
    end
  end
  return refs
end

--- A reference of `sitacUnitRefs` read where it stands now: a garrison unit of an awake zone where it **is** in the
--- world (its mobile platoons drive about without their record moving); one not found there, and every unit of a
--- sleeping zone, at its record. An aircraft where it flies, with its `altitude`, `heading` and `speed`; a ground unit
--- with its `heading` and `speed` (0 at its record) and, for an air defence unit, its `threat` (`unitThreat`). The
--- heading is from the map's north: `sitacUnitOf` makes it true. Nil when the unit died since, or has no point.
--- @param ref table one of `sitacUnitRefs`
--- @return table|nil the record, with its map `x`/`z`
function veafCampaign.sitacUnitRecordOf(ref)
  local point, object
  if ref.kind == "garrison" then
    if not ref.record.alive then
      return nil
    end
    object = ref.awake and Unit.getByName(ref.name) or nil
    point = pointOf(object)
    if not point then
      object = nil
      if ref.record.x and ref.record.z then
        point = ref.record
      end
    end
  else
    object = ref.object
    point = pointOf(object)
  end
  if not point then
    return nil
  end
  local record = {
    side = ref.side,
    kind = ref.kind,
    type = ref.type,
    group = ref.group,
    name = ref.name,
    x = point.x,
    z = point.z,
    zone = ref.zone,
    detected = ref.detected,
    route = ref.route,
  }
  if ref.kind == "aircraft" then
    record.altitude = point.y
    record.heading, record.speed = motionOf(ref.object)
    return record
  end
  -- a ground unit (FEAT-CAMPAIGN-SITAC-CONTROLLER 06 and 12): where it points and how fast it goes, from the world when
  -- it is there; at its record, standing still and facing as it was placed (the record's heading is in radians from
  -- the map's north, as the Mission Editor writes it)
  if object then
    record.heading, record.speed = motionOf(object)
  else
    record.heading, record.speed = math.deg(ref.record and ref.record.heading or 0) % 360, 0
  end
  record.threat = veafCampaign.unitThreat(ref.type, object)
  return record
end

--- The units a web map can place, read as they stand, with no conversion (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01): each of
--- `sitacUnitRefs`, read now by `sitacUnitRecordOf`. A convoy's `route` goes with its first vehicle that has a point.
--- The enemy aircraft in flight included.
--- @return table a list
function veafCampaign.sitacUnitRecords()
  local records = {}
  local route
  for _, ref in ipairs(veafCampaign.sitacUnitRefs()) do
    if ref.first then
      route = ref.route
    end
    local record = veafCampaign.sitacUnitRecordOf(ref)
    if record then
      if record.kind == "convoy" then
        record.route, route = route, nil
      end
      table.insert(records, record)
    end
  end
  return records
end

--- The units a web map can place, rebuilt at every save (FEAT-CAMPAIGN-SITAC-UNITS 01): `sitacUnitRecords`, converted
--- to lat/lon and MGRS. The reader (the bot) filters by access level: the state file is not public.
--- @return table a list
function veafCampaign.sitacUnits()
  local units = {}
  for _, record in ipairs(veafCampaign.sitacUnitRecords()) do
    table.insert(units, veafCampaign.sitacUnitOf(record))
  end
  return units
end

--- The destroyed units a web map draws in grey, rebuilt at every save (FEAT-CAMPAIGN-SITAC-LOSSES 01): the dead units
--- of every garrison, at their wreck (else at their record), then the running mission's losses (`missionLosses`).
--- Each with `at` (mission time), `time` (real time, `wallClock`, kept in a garrison record as `diedAt`) and `by` (a
--- player's name, or `ai`) when known. `detected` is true for the players' side;
--- for the enemy side, when its zone is detected now (`isDetected`: a wreck shows where the living unit would have shown,
--- David, 2026-12-13) or a player of the players' side destroyed it. A garrison unit brought back is alive again, and
--- drops out. The reader (the bot) filters by access level.
--- @return table a list
function veafCampaign.sitacLosses()
  local losses = {}
  local own = veafCampaign.playerSide()
  local function add(loss, zone)
    local killer = veafCampaign.lossKillers[loss.name]
    local detected = loss.side == own or (killer ~= nil and killer.ours) or (zone ~= nil and veafCampaign.isDetected(zone))
    local lat, lon = coord.LOtoLL({ x = loss.x, y = 0, z = loss.z })
    table.insert(losses, {
      side = loss.side,
      kind = loss.kind,
      type = loss.type,
      role = loss.kind == "aircraft" and veafCampaign.aircraftRole(loss.type) or veafCampaign.unitRole(loss.type),
      group = loss.group,
      lat = lat,
      lon = lon,
      mgrs = mgrsOf(lat, lon),
      -- the ground at the wreck, an aircraft's too (FEAT-CAMPAIGN-SITAC-ELEVATION 01)
      elevation = elevationAt(loss.x, loss.z),
      zone = loss.zone,
      at = loss.at,
      time = loss.time,
      by = killer and killer.by or nil,
      detected = detected == true,
    })
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    local entry = zone.entry
    if veafCampaign.SIDES[entry.owner] ~= nil then
      for _, group in ipairs(entry.garrison or {}) do
        for index, unit in ipairs(group.units or {}) do
          local x, z = unit.diedX or unit.x, unit.diedZ or unit.z
          if not unit.alive and x and z then
            local name = veafCampaign.unitName(group, index)
            add({
              side = entry.owner,
              kind = "garrison",
              type = unit.type,
              group = group.name,
              name = name,
              x = x,
              z = z,
              zone = zone.name,
              at = veafCampaign.lossTimes[name],
              time = unit.diedAt,
            }, zone)
          end
        end
      end
    end
  end
  for _, loss in ipairs(veafCampaign.missionLosses) do
    add(loss, loss.kind == "garrison" and veafCampaign.zones[loss.zone] or nil)
  end
  return losses
end

--- The supply network of each side, rebuilt at every save (FEAT-CAMPAIGN-SITAC-UNITS 05): stock, production, factories, each
--- zone's route and the deliveries under way with their phase and path. Written by `veafCampaignLogistics.sitacSupply`; a campaign
--- without logistics has none. The reader (the bot) filters by access level: the state file is not public.
--- @return table by side, or empty
function veafCampaign.sitacSupply()
  local supply = {}
  if veafCampaignLogistics and veafCampaignLogistics.active and veafCampaignLogistics.sitacSupply then
    for side in pairs(veafCampaign.SIDES) do
      supply[side] = veafCampaignLogistics.sitacSupply(side)
    end
  end
  return supply
end

--- The mission's weather for the sitac block's weather panel (FEAT-CAMPAIGN-SITAC-WEATHER 04 and 05), the panel's one
--- source: `veafWeather.sitacMissionWeather`, the ATIS at a sea-level point (cloud base in feet above SEA LEVEL; an
--- airfield's popup gives it above the ground). Nil without `veafWeather`; a failure is logged and leaves the block
--- without it.
--- @return table|nil
local function sitacMissionWeather()
  if not (veafWeather and veafWeather.sitacMissionWeather) then
    return nil
  end
  local ok, weather = pcall(veafWeather.sitacMissionWeather, { x = 0, y = 0, z = 0 })
  if not ok then
    veaf.loggers.get(veafCampaign.Id):warn("no mission weather for the sitac: %s", tostring(weather))
    return nil
  end
  return weather
end

--- The weather the ATIS gives at an airfield zone's airbase, for the sitac block (FEAT-CAMPAIGN-SITAC-WEATHER 01), or
--- nil: a FARP or a town has none (`hasRunway`), nor a mission without `veafWeather`. A failure is logged and leaves
--- the zone without weather: the block is still written.
--- @param zone table the zone
--- @return table|nil `veafWeather.sitacWeather` at the airbase's point
local function sitacAirfieldWeather(zone)
  if not (veafWeather and veafWeather.sitacWeather and veafCampaign.hasRunway(zone)) then
    return nil
  end
  local ok, weather = pcall(function()
    -- the airbase object gives the runway in service, from the wind the ATIS reads (FEAT-CAMPAIGN-SITAC-WEATHER 03)
    local veafAirbase = veafAirbases and veafAirbases.getAirbaseByName(zone.entry.airbase) or nil
    return veafWeather.sitacWeather(Airbase.getByName(zone.entry.airbase):getPoint(), veafAirbase)
  end)
  if not ok then
    veaf.loggers.get(veafCampaign.Id):warn("zone [%s]: no weather for the sitac: %s", zone.name, tostring(weather))
    return nil
  end
  return weather
end

--- What a web map outside DCS needs to draw the campaign (FEAT-CAMPAIGN-SITAC-STATE): positions in lat/lon,
--- kinds, links, and counts. A zone's `composition` is there only where the players' side knows it — its own zones,
--- and an enemy one under intelligence, whose `intel` gives the level (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY): the
--- reader (the bot) drops both from the public view. Rebuilt at every save; the reload never reads it.
--- @param withoutUnits boolean|nil leave `units` out: the incremental save writes them itself, a batch per tick
--- @return table the `sitac` block of the state file
function veafCampaign.sitacTable(withoutUnits)
  local zones = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    local entry = zone.entry
    if entry.x and entry.z then
      local centre = zone:getCenter()
      local lat, lon = coord.LOtoLL(centre)
      -- a zone does not move: its terrain elevation is read once (FEAT-CAMPAIGN-SITAC-ELEVATION 01)
      zone.sitacElevation = zone.sitacElevation or elevationAt(centre.x, centre.z)
      local garrison
      if entry.garrison then
        local alive, total = 0, 0
        for _, group in ipairs(entry.garrison) do
          for _, unit in ipairs(group.units or {}) do
            total = total + 1
            if unit.alive then
              alive = alive + 1
            end
          end
        end
        garrison = { alive = alive, total = total }
      end
      local intel, composition
      if veafCampaign.SIDES[entry.owner] ~= nil then
        if entry.owner ~= veafCampaign.playerSide() then
          intel = veafCampaign.intelOf(zone)
        end
        if entry.garrison and (intel or entry.owner == veafCampaign.playerSide()) then
          composition = veafCampaign.garrisonComposition(zone)
        end
      end
      local structures
      if entry.structures then
        local standing, total = zone:structuresStanding()
        structures = { standing = standing, total = total }
      end
      local timers = veafCampaign.zoneTimers(zone, timer.getTime())
      table.insert(zones, {
        name = zone.name,
        waypoint = entry.waypoint,
        kind = entry.kind or (entry.airbase and "airfield" or "outpost"),
        lat = lat,
        lon = lon,
        mgrs = mgrsOf(lat, lon),
        elevation = zone.sitacElevation,
        owner = entry.owner,
        garrison = garrison,
        intel = intel,
        composition = composition,
        capture = entry.capture and { side = entry.capture.side, seconds = entry.capture.seconds } or nil,
        structures = structures,
        awake = zone.awake ~= false,
        -- why the dormancy pass wants it awake (`always`, `player`, `ai`...), absent when nothing does; a sleeping
        -- zone has one while it waits for a place: the website shows it to the game master only, the bot's lower
        -- views drop it (FEAT-CAMPAIGN-SITAC-PARITY 05)
        wake_reason = zone.wakeReason,
        weather = sitacAirfieldWeather(zone),
        -- the end of each running timer, in mission time like `updated` (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 08):
        -- `assaults` are their side's only, `bans` the game master's, the bot's views filter them
        capture_ends = timers.capture_ends,
        rebuilt_at = timers.rebuilt_at,
        rebuild_kind = timers.rebuild_kind,
        assaults = timers.assaults,
        bans = timers.bans,
      })
    end
  end
  local connections = {}
  for _, connection in ipairs(veafCampaign.data.connections or {}) do
    table.insert(connections, { connection[1], connection[2] })
  end
  -- the borders, the way the F10 map draws them: the same geometry, as [lat, lon] pairs (Leaflet's order)
  local function latLon(p)
    local lat, lon = coord.LOtoLL({ x = p.x, y = 0, z = p.z })
    return { lat, lon }
  end
  local geometry = veafCampaign.territoryGeometry()
  local front = {}
  for _, segment in ipairs(geometry.segments) do
    table.insert(front, { latLon(segment.a), latLon(segment.b) })
  end
  local territory = {}
  for _, cell in ipairs(geometry.cells) do
    local polygon = {}
    for _, vertex in ipairs(cell.polygon) do
      table.insert(polygon, latLon(vertex))
    end
    table.insert(territory, { zone = cell.zone, owner = cell.owner, polygon = polygon })
  end
  local convoys = {}
  for _, record in ipairs(veafCampaign.convoys) do
    if not record.ended then
      -- `group` is the `group` of its vehicles in the `units` block: the website tells apart by it two convoys of one
      -- side to the same zone, to place each truck at its own lead vehicle (FEAT-CAMPAIGN-SITAC-PARITY)
      -- informed: the players' side knows of it — its own, or an enemy one reported after its intelligence delay — and
      -- then its axis; its vehicles stay off the map until detected (FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY)
      local informed = record.side == veafCampaign.playerSide() or record.reported == true
      local route
      if informed and record.axisFrom and record.axisTo then
        route = { latLon(record.axisFrom), latLon(record.axisTo) }
      end
      table.insert(convoys, {
        side = record.side,
        from = record.from,
        to = record.to,
        units = #(record.alive or {}),
        group = record.name,
        informed = informed or nil,
        route = route,
      })
    end
  end
  local sides = {}
  for side in pairs(veafCampaign.SIDES) do
    sides[side] = {}
    if veafCampaignLogistics and veafCampaignLogistics.active and veafCampaignLogistics.stock then
      -- `resources` stays the ground stock for the older readers; `air` is the air stock (FEAT-CAMPAIGN-AIR-ECONOMY)
      sides[side].resources = veafCampaignLogistics.stock(side)
      sides[side].air = math.floor(veafCampaignLogistics.stock(side, "air"))
    end
    -- the base a side short of air concentrates its defence on, while it does (FEAT-CAMPAIGN-AIR-ECONOMY 05)
    sides[side].priority_base = veafCampaignOps and veafCampaignOps.priorityBase and veafCampaignOps.priorityBase(side) or nil
  end
  local player = sides[veafCampaign.playerSide()]
  if player and veafCampaignEconomy and veafCampaignEconomy.credits then
    player.credits = veafCampaignEconomy.credits
  end
  return {
    theatre = env.mission and env.mission.theatre,
    campaign = veafCampaign.data.campaign,
    updated = timer.getTime(),
    -- the real time this mission run started (`wallClock`), absent without `os`, `io` and `lfs`: a new value is a restart
    started = veafCampaign.startedAt,
    -- which side the readers show as the players' (David, 2026-12-06): absent means blue to them
    player_side = veafCampaign.playerSide(),
    zones = zones,
    weather = sitacMissionWeather(),
    connections = connections,
    front = front,
    territory = territory,
    convoys = convoys,
    sides = sides,
    -- what Foothold's save gives its sitac, by its names (FIX-CAMPAIGN-THIRD-SERVER-FLIGHT 02 to 06)
    players = veafCampaign.sitacPlayers(),
    playerStats = veafCampaignEconomy and veafCampaignEconomy.sitacStats and veafCampaignEconomy.sitacStats() or {},
    ejectedPilots = veafCampaign.sitacEjectedPilots(),
    missions = veafCampaignEconomy and veafCampaignEconomy.sitacTasks and veafCampaignEconomy.sitacTasks() or {},
    -- what the website's campaign panel offers (FEAT-CAMPAIGN-SITAC-GAME-MASTER 08)
    shop = veafCampaignEconomy and veafCampaignEconomy.sitacShop and veafCampaignEconomy.sitacShop() or nil,
    support = veafCampaign.sitacSupport(),
    bullseye = veafCampaign.sitacBullseye(),
    units = not withoutUnits and veafCampaign.sitacUnits() or nil,
    losses = veafCampaign.sitacLosses(),
    impacts = veafCampaign.missionImpacts,
    supply = veafCampaign.sitacSupply(),
  }
end

--- A copy of a value made of tables, numbers, strings and booleans, so that what the world does next cannot change it.
local function deepCopy(value)
  if type(value) ~= "table" then
    return value
  end
  local copy = {}
  for key, item in pairs(value) do
    copy[key] = deepCopy(item)
  end
  return copy
end

--- What the next mission depends on, read at one instant into memory (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01): the raw
--- data of the state file, with no coordinate conversion, no serialization and no disk, so that it is cheap enough
--- for one tick. Zones, convoys, sides and the modules' parts are copied; the destroyed scenery is a list of records
--- that never change; the sitac units are read where they are (`sitacUnitRecords`). The rest of the `sitac` block is
--- built when it is written (`sitacTable`).
--- @return table `{ head, zones = { { name, record } }, convoys, sides, scenery, units, parts }`
function veafCampaign.saveSnapshot()
  local data = veafCampaign.data
  local snapshot = {
    head = {
      format_version = data.format_version,
      campaign = data.campaign,
      mission = data.mission,
      simulation_time = timer.getTime(),
    },
    zones = {},
    convoys = {},
    sides = deepCopy(data.sides or {}),
    scenery = veafCampaign.destroyedScenery(),
  }
  for _, zone in ipairs(veafCampaign.zoneList) do
    zone:recordMissiles()
    table.insert(snapshot.zones, {
      name = zone.name,
      record = deepCopy({
        owner = zone.entry.owner,
        garrison = zone.entry.garrison,
        capture = zone.entry.capture,
        warehouse = zone:readWarehouse(),
        structures = zone.entry.structures,
        structures_side = zone.entry.structures_side,
        depot_down_seconds = zone.entry.depot_down_seconds,
        reach = zone.entry.reach,
      }),
    })
  end
  for _, record in ipairs(veafCampaign.convoys) do
    veafCampaign.refreshConvoy(record)
    table.insert(
      snapshot.convoys,
      deepCopy({
        name = record.name,
        side = record.side,
        from = record.from,
        to = record.to,
        sent = record.sent,
        alive = record.alive,
        absorbed = record.absorbed,
      })
    )
  end
  -- after the convoys above: refreshed there, so the block counts the same units
  snapshot.units = veafCampaign.sitacUnitRecords()
  if veafCampaign.isPersistent() then
    -- once the campaign is over, every save says so: the next load starts afresh
    snapshot.head.reset = veafCampaign.over ~= nil or nil
    snapshot.head.outcome = veafCampaign.over
    snapshot.parts = {}
    for name, part in pairs(veafCampaign.saveParts) do
      local ok, saved = pcall(part.save)
      if ok then
        snapshot.parts[name] = deepCopy(saved)
      else
        veaf.loggers.get(veafCampaign.Id):error("the save of [%s] failed: %s", name, tostring(saved))
      end
    end
  end
  return snapshot
end

--- The state a snapshot stands for, as one table: what the state file holds, but its `seq`.
--- @param snapshot table from `saveSnapshot`
--- @return table
function veafCampaign.stateFromSnapshot(snapshot)
  local state = deepCopy(snapshot.head)
  state.zones = {}
  for _, zone in ipairs(snapshot.zones) do
    state.zones[zone.name] = zone.record
  end
  state.convoys = snapshot.convoys
  state.sides = snapshot.sides
  state.scenery_destroyed = snapshot.scenery
  state.parts = snapshot.parts
  state.sitac = veafCampaign.sitacTable(true)
  state.sitac.units = {}
  for _, record in ipairs(snapshot.units) do
    table.insert(state.sitac.units, veafCampaign.sitacUnitOf(record))
  end
  return state
end

--- What the next mission depends on, as it stands now: the campaign state's structure, zones by name.
function veafCampaign.stateTable()
  return veafCampaign.stateFromSnapshot(veafCampaign.saveSnapshot())
end

--- The folder the state files go to, under the DCS write directory, one per campaign.
function veafCampaign.stateFolder(writeDir)
  local name = string.gsub(veafCampaign.data.campaign or "campaign", "[^%w%-_ ]", "_")
  return writeDir .. "Missions\\Saves\\" .. name .. "\\"
end

--- The state file of this mission; a persistent campaign has a single one, which it reloads.
function veafCampaign.stateFileName()
  if veafCampaign.isPersistent() then
    return "persistent.state"
  end
  return string.format("mission-%02d.state", veafCampaign.data.mission or 0)
end

--- The libraries the state file is written with. A function so that a test can hand in its own:
--- replacing the globals would also take `io` away from the test runner.
--- @return table|nil io
--- @return table|nil lfs
--- @return table|nil os
function veafCampaign.fileSystem()
  return io, lfs, os
end

--- The file system the state is written with, or nil after saying once that a sanitized install has none (no `io`
--- or no `lfs`): the mission runs, the campaign just cannot record it.
--- @return table|nil io
--- @return table|nil lfs
--- @return table|nil os
local function writableFileSystem()
  local fsIo, fsLfs, fsOs = veafCampaign.fileSystem()
  if fsIo and fsLfs then
    return fsIo, fsLfs, fsOs
  end
  if not veafCampaign.stateUnwritableReported then
    veafCampaign.stateUnwritableReported = true
    veaf.loggers.get(veafCampaign.Id):error("io/lfs are not available (sanitized install): the campaign state cannot be written")
    trigger.action.outText(veaf.t("campaign.state_unwritable"), 30)
  end
  return nil
end

--- The campaign's save folder, created if need be.
--- @return string the folder, ending with a backslash
local function saveFolder(fsLfs)
  local writeDir = fsLfs.writedir()
  local folder = veafCampaign.stateFolder(writeDir)
  -- one level at a time: lfs.mkdir creates a single directory, and fails harmlessly on an existing one
  pcall(fsLfs.mkdir, writeDir .. "Missions")
  pcall(fsLfs.mkdir, writeDir .. "Missions\\Saves")
  pcall(fsLfs.mkdir, folder)
  return folder
end

--- Write text to a file, `w` to replace it, `a` to append to it.
--- @return boolean true when written
--- @return string|nil what went wrong
local function writeFile(fsIo, target, mode, content)
  local file, openError = fsIo.open(target, mode)
  if not file then
    return false, tostring(openError)
  end
  -- buffered: a full disk often shows up only at close, so both answers count (issue #1146). Only an error,
  -- or an explicit false, is a failure: inside DCS a write that worked can answer nothing at all (measured
  -- 2026-11-16, every save logged as failed with no error while the file was written whole, so the state
  -- itself was never written and every reload fell back on the temporary)
  local written, writeError = file:write(content)
  local closed, closeError = file:close()
  if written == false or closed == false or writeError ~= nil or closeError ~= nil then
    return false, tostring(writeError or closeError)
  end
  return true
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The persistent campaign's save: two slots in turn, each drained a batch per tick (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The comment a whole save ends with, followed by its `seq`: a file without it was cut short. A Lua comment, so the
--- file stays a plain `return { ... }` that any reader not knowing it still loads.
veafCampaign.SAVE_KEYWORD = "-- VEAF-STATE-COMPLETE"

--- Seconds between two batches of a drain: a few seconds for the Campagne server's 12 000 records at 50 a batch.
veafCampaign.SAVE_DRAIN_SECONDS = 0.05

--- The two slots of a persistent campaign's save, in the order a tie is broken: `persistent.state` first.
--- @return table two file names
function veafCampaign.slotNames()
  local name = veafCampaign.stateFileName()
  return { name, name .. ".b" }
end

--- The two slots of the destroyed scenery's file (FEAT-CAMPAIGN-SCENERY-SAVE 01): `persistent.scenery` and
--- `persistent.scenery.b`. Not named like a state file: the bot lists a campaign by its `persistent.state`.
--- @return table two file names
function veafCampaign.sceneryNames()
  return { "persistent.scenery", "persistent.scenery.b" }
end

--- The two files a persistent campaign saves, each in two slots written in turn: the state, and the destroyed
--- scenery. A channel names the key a slot must hold to count, where its ranks, its last `seq`, its open drain and
--- its failure flag are kept on `veafCampaign`, and the counter of its saves.
local STATE_CHANNEL = {
  required = "zones",
  ranks = "slotRanks",
  seq = "saveSeq",
  drain = "drain",
  failed = "saveFailureReported",
  counter = "stateWrites",
  label = "campaign state",
  names = function()
    return veafCampaign.slotNames()
  end,
}
local SCENERY_CHANNEL = {
  required = "scenery_destroyed",
  ranks = "sceneryRanks",
  seq = "scenerySeq",
  drain = "sceneryDrain",
  failed = "sceneryFailureReported",
  counter = "sceneryWrites",
  label = "destroyed scenery",
  names = function()
    return veafCampaign.sceneryNames()
  end,
}

--- What one slot holds: `exists`, `state` (the table, when it loads), `seq` (the header's, even when cut), `complete`
--- (it loads and ends with the keyword of its own `seq`) and `legacy` (a whole file of before the slots: it loads,
--- with neither `seq` nor keyword). A file counts only when it holds the table `required` (the zones of a state,
--- the records of the scenery).
local function slotStatus(fsIo, path, required)
  local file = fsIo.open(path, "r")
  if not file then
    return { exists = false }
  end
  local content = file:read("*a") or ""
  file:close()
  local status = { exists = true }
  status.seq = tonumber(content:match('^return {%["seq"%]=(%d+)'))
  local keywordSeq = tonumber(content:match("\n%-%- VEAF%-STATE%-COMPLETE (%d+)%s*$"))
  local chunk = loadstring(content)
  if chunk then
    setfenv(chunk, {}) -- run with no environment at all, so it cannot call anything
    local ok, state = pcall(chunk)
    if ok and type(state) == "table" and type(state[required or "zones"]) == "table" then
      status.state = state
    end
  end
  if status.state then
    status.complete = keywordSeq ~= nil and status.seq == keywordSeq and status.state.seq == keywordSeq
    status.legacy = status.seq == nil and keywordSeq == nil and status.state.seq == nil
  end
  return status
end

--- How recent a slot is, the lowest being the one to write: its `seq` when complete, 0 for a legacy file (worth more
--- than nothing), -1 for a slot absent, unreadable or cut short.
local function slotRank(status)
  if status.complete then
    return status.seq
  end
  return status.legacy and 0 or -1
end

--- Remember what the slots hold, for the saves to come: their ranks and the highest `seq` seen, even cut short, so
--- that a `seq` is never given twice.
local function rememberSlots(statuses, channel)
  veafCampaign[channel.ranks] = { slotRank(statuses[1]), slotRank(statuses[2]) }
  veafCampaign[channel.seq] = math.max(statuses[1].seq or 0, statuses[2].seq or 0, veafCampaign[channel.seq] or 0)
end

--- What the two slots of a channel hold.
--- @return table two statuses
local function channelStatuses(fsIo, folder, channel)
  local statuses = {}
  for index, name in ipairs(channel.names()) do
    statuses[index] = slotStatus(fsIo, folder .. name, channel.required)
  end
  return statuses
end

--- The slot the next save goes to, the older one, and its `seq`. The ranks come from the reload; read from the disk
--- only when nothing has read them yet.
--- @return number the slot (1 or 2)
--- @return number the `seq`
local function nextSlot(fsIo, folder, channel)
  if not veafCampaign[channel.ranks] then
    rememberSlots(channelStatuses(fsIo, folder, channel), channel)
  end
  local ranks = veafCampaign[channel.ranks]
  local slot = ranks[2] < ranks[1] and 2 or 1
  veafCampaign[channel.seq] = (veafCampaign[channel.seq] or 0) + 1
  -- being written: cut short until its keyword is there
  ranks[slot] = -1
  return slot, veafCampaign[channel.seq]
end

--- One `["key"]=value` of the state file.
local function field(key, value)
  return string.format("[%q]=", key) .. veafCampaign.serialize(value)
end

--- The work a snapshot is written in, in the order of the file: a list of `{ weight, render(seq) }`, each render the
--- next piece of the file. A zone weighs its garrison's units; a destroyed scenery record, a sitac unit and every
--- other block weigh 1. Concatenated, the pieces are a `return { ... }` whose first field is `seq`, ended by the
--- keyword line.
--- @param snapshot table from `saveSnapshot`
--- @return table the work list
function veafCampaign.saveWork(snapshot)
  local work = {}
  -- the destroyed scenery lives in its own file (FEAT-CAMPAIGN-SCENERY-SAVE 01); the state carries it only while that
  -- file is not whole on disk, so that nothing depends on a file never written yet
  local carryScenery = #snapshot.scenery > 0 and not veafCampaign.sceneryWhole()
  local function add(weight, render)
    table.insert(work, { weight = weight, render = render })
  end
  add(1, function(seq)
    local parts = { string.format('return {["seq"]=%d', seq) }
    local keys = {}
    for key in pairs(snapshot.head) do
      table.insert(keys, key)
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
      table.insert(parts, "," .. field(key, snapshot.head[key]))
    end
    table.insert(parts, ',["zones"]={')
    return table.concat(parts)
  end)
  for index, zone in ipairs(snapshot.zones) do
    local weight = 0
    for _, group in ipairs(zone.record.garrison or {}) do
      weight = weight + #(group.units or {})
    end
    add(math.max(weight, 1), function()
      return (index > 1 and "," or "") .. field(zone.name, zone.record)
    end)
  end
  add(1, function()
    local text = '},["convoys"]=' .. veafCampaign.serialize(snapshot.convoys) .. "," .. field("sides", snapshot.sides)
    if snapshot.parts then
      text = text .. "," .. field("parts", snapshot.parts)
    end
    return text .. (carryScenery and ',["scenery_destroyed"]={' or "")
  end)
  for index, record in ipairs(carryScenery and snapshot.scenery or {}) do
    add(1, function()
      return (index > 1 and "," or "") .. veafCampaign.serialize(record)
    end)
  end
  add(1, function()
    -- the block but its units, built now, `supply` included: it converts its routes to lat/lon (`coord`) and its
    -- `eta` and `phase` read the clock, so it is built here, in one batch, not in the snapshot tick. The units below
    -- are those of the snapshot
    local block = veafCampaign.sitacTable(true)
    local keys = {}
    for key in pairs(block) do
      table.insert(keys, key)
    end
    table.sort(keys)
    local parts = {}
    for _, key in ipairs(keys) do
      table.insert(parts, field(key, block[key]) .. ",")
    end
    return (carryScenery and "}" or "") .. ',["sitac"]={' .. table.concat(parts) .. '["units"]={'
  end)
  for index, record in ipairs(snapshot.units) do
    add(1, function()
      return (index > 1 and "," or "") .. veafCampaign.serialize(veafCampaign.sitacUnitOf(record))
    end)
  end
  add(1, function(seq)
    return string.format("}}}\n%s %d\n", veafCampaign.SAVE_KEYWORD, seq)
  end)
  return work
end

--- A save written: count it, and remember its slot as the newest.
local function saveDone(slot, seq, channel)
  veafCampaign[channel.ranks][slot] = seq
  veafCampaign.counters[channel.counter] = (veafCampaign.counters[channel.counter] or 0) + 1
  veafCampaign[channel.failed] = nil
  if channel == STATE_CHANNEL then
    veafCampaign.lastWriteOk = true
  else
    veafCampaign.sceneryCovered = true
  end
end

--- A save that could not be written: its slot stays cut short, without keyword, and the reload never takes it. Said
--- once until a save goes through again.
local function saveFailed(path, problem, channel)
  if channel == STATE_CHANNEL then
    veafCampaign.lastWriteOk = false
  end
  if not veafCampaign[channel.failed] then
    veafCampaign[channel.failed] = true
    veaf.loggers.get(veafCampaign.Id):error("cannot write the %s to %s: %s", channel.label, path, tostring(problem))
  end
end

--- Write a persistent campaign's state in one go (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01): the same work as a drain, into
--- the older slot, keyword last. For what cannot wait for a drain, the end of the campaign and of the mission: a
--- drain still open is given up, and its slot is the one written.
--- @return boolean true when the file was written
local function writeSlotNow()
  veafCampaign.drain = nil
  veafCampaign.lastWriteOk = false -- until the write below goes through
  local fsIo, fsLfs = writableFileSystem()
  if not fsIo then
    return false
  end
  local work = veafCampaign.saveWork(veafCampaign.saveSnapshot())
  local folder = saveFolder(fsLfs)
  local slot, seq = nextSlot(fsIo, folder, STATE_CHANNEL)
  local pieces = {}
  for _, item in ipairs(work) do
    table.insert(pieces, item.render(seq))
  end
  local path = folder .. veafCampaign.slotNames()[slot]
  local ok, problem = writeFile(fsIo, path, "w", table.concat(pieces))
  if not ok then
    saveFailed(path, problem, STATE_CHANNEL)
    return false
  end
  saveDone(slot, seq, STATE_CHANNEL)
  return true
end

--- Write the next batch of a drain: up to `save_batch_units` of its work, into its slot (chosen, and opened afresh, at
--- the first batch); the last batch ends with the keyword.
--- @return boolean true when the batch was written
--- @return string|nil the slot's path
--- @return string|nil what went wrong
local function writeBatch(drain)
  local fsIo, fsLfs = veafCampaign.fileSystem()
  if not (fsIo and fsLfs) then
    return false, drain.path, "io/lfs are gone"
  end
  local mode = "a"
  if not drain.slot then
    local folder = saveFolder(fsLfs)
    drain.slot, drain.seq = nextSlot(fsIo, folder, drain.channel)
    drain.path = folder .. drain.channel.names()[drain.slot]
    mode = "w"
  end
  local budget = veafCampaign.setting("save_batch_units")
  local pieces, weight = {}, 0
  while drain.next <= #drain.work and (weight == 0 or weight < budget) do
    local item = drain.work[drain.next]
    table.insert(pieces, item.render(drain.seq))
    weight = weight + item.weight
    drain.next = drain.next + 1
  end
  local ok, problem = writeFile(fsIo, drain.path, mode, table.concat(pieces))
  return ok, drain.path, problem
end

--- One tick of a drain: write a batch, then come back for the next one, or close the save. A drain that is no longer
--- the open one (given up for a save that could not wait) does nothing. A failure of any kind closes it; the next
--- beat takes a new snapshot.
local function drainTick(drain)
  local channel = drain.channel
  if veafCampaign[channel.drain] ~= drain then
    return
  end
  local ran, ok, path, problem = pcall(writeBatch, drain)
  if not ran or not ok then
    veafCampaign[channel.drain] = nil
    saveFailed(path or drain.path or channel.names()[1], ran and problem or ok, channel)
    if channel == STATE_CHANNEL then
      veafCampaign.nextStateWrite = timer.getTime()
    else
      veafCampaign.sceneryDirty = true -- the next beat tries again
    end
    return
  end
  if drain.next > #drain.work then
    veafCampaign[channel.drain] = nil
    saveDone(drain.slot, drain.seq, channel)
    if channel == STATE_CHANNEL then
      veafCampaign.afterStateSave(drain)
    end
    return
  end
  veafScheduler.scheduleFunction(drainTick, { drain }, timer.getTime() + veafCampaign.SAVE_DRAIN_SECONDS)
end

--- Start a save (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01). A persistent campaign takes its snapshot now, in memory, and
--- drains it into the older slot a batch per tick; an episodic one writes its file now (`writeState`).
--- @return boolean true when the save started (persistent) or was written (episodic)
function veafCampaign.startSave()
  if not veafCampaign.isPersistent() then
    return veafCampaign.writeState()
  end
  if veafCampaign.drain then
    return false
  end
  if not writableFileSystem() then
    veafCampaign.lastWriteOk = false
    return false
  end
  local drain = { work = veafCampaign.saveWork(veafCampaign.saveSnapshot()), next = 1, channel = STATE_CHANNEL }
  -- the captures this snapshot holds: pushed to the bot once the drain is written (FEAT-CAMPAIGN-SITAC-REALTIME 01)
  if #veafCampaign.pendingCaptures > 0 then
    drain.captures, veafCampaign.pendingCaptures = veafCampaign.pendingCaptures, {}
  end
  veafCampaign.drain = drain
  veafScheduler.scheduleFunction(drainTick, { drain }, timer.getTime() + veafCampaign.SAVE_DRAIN_SECONDS)
  return true
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The live feed to DCSServerBot (FEAT-CAMPAIGN-SITAC-REALTIME 01)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Seconds a lease runs when the bot does not say, and the most it may ask. The website renews it every 30 s while
--- a game master has its "Real-time" switch on; a page closed or hidden costs the server nothing after this.
veafCampaign.REALTIME_LEASE_SECONDS = 60
veafCampaign.REALTIME_MAX_LEASE_SECONDS = 300

--- Seconds between two batches of a ground pass: 600 units at 50 a batch go out in 1.2 s.
veafCampaign.REALTIME_BATCH_SECONDS = 0.1

--- Mission time the lease runs until; nil when none was opened or it ran out.
veafCampaign.realtimeLeaseUntil = nil

--- The live feed's loop: nil when it does not run; else `{ nextPlayers, nextGround, pass, passes }`, `pass` being the
--- ground pass under way, `{ number, refs, next }`.
veafCampaign.realtimeLoop = nil

--- The captures no save has held yet, `{ zone, side }`, waiting for the push of `campaignRefresh`.
veafCampaign.pendingCaptures = {}

--- Hand a table to DCSServerBot, when it runs the server (`dcsbot.sendBotTable`, defined in the mission by the bot's
--- `Scripts/net/DCSServerBot/DCSServerBot.lua`; its plugins' listeners take it by its `command`).
--- @param message table
--- @return boolean true when it was handed over
function veafCampaign.sendToBot(message)
  if not (dcsbot and dcsbot.sendBotTable) then
    return false
  end
  local ok, problem = pcall(dcsbot.sendBotTable, message)
  if not ok then
    veaf.loggers.get(veafCampaign.Id):error("cannot send [%s] to DCSServerBot: %s", tostring(message.command), tostring(problem))
  end
  return ok
end

--- The players' aircraft of both sides, as the live feed sends them every `realtime.players_seconds`: the state
--- file's `players` shape (`coalition`, `unitType`, `playerName`, `latitude`, `longitude`, `altitude`), plus the
--- unit's `name`, its `heading` (degrees true, 0 to 360) and its ground `speed` (m/s); a players' side aircraft also its
--- `fuel` (`fuelOf`) and `weapons` (`weaponsOf`, FEAT-CAMPAIGN-SITAC-CONTROLLER 13); and, for the contact card
--- (FEAT-CAMPAIGN-SITAC-CONTROLLER 16), the slot's `callsign`, the player's `spawnedAt` and the unit's `objectId`.
--- @return table a list
function veafCampaign.livePlayers()
  local players = {}
  for _, side in ipairs({ "blue", "red" }) do
    local ok, units = pcall(coalition.getPlayers, veafCampaign.SIDES[side])
    for _, unit in ipairs(ok and type(units) == "table" and units or {}) do
      local okName, name = pcall(unit.getPlayerName, unit)
      local okType, typeName = pcall(unit.getTypeName, unit)
      local okUnit, unitName = pcall(unit.getName, unit)
      local point = pointOf(unit)
      if okName and name and okType and point then
        local entry = placed({ coalition = side, unitType = typeName, playerName = name, name = okUnit and unitName or nil }, point)
        local heading
        heading, entry.speed = motionOf(unit)
        entry.heading = trueHeadingOf(point, heading)
        entry.callsign, entry.spawnedAt, entry.objectId = callsignOf(unit), spawnedAtOf(unit, name), objectIdOf(unit)
        -- what LotATC calls datalink data, the players' side only: never what an enemy carries
        if side == veafCampaign.playerSide() then
          entry.fuel, entry.weapons = fuelOf(unit), weaponsOf(unit)
        end
        table.insert(players, entry)
      end
    end
  end
  return players
end

--- The enemy side's AI aircraft in flight, as the live feed sends them with the players' aircraft, at their rate
--- (FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT 01): the state file's `units` shape (`sitacUnitOf`, `kind = "aircraft"`) plus the
--- unit's `name`. `detected` is the last radar pass's (`radarDetectedNames`, every `DETECTION_SECONDS` at most): the bot
--- shows the advanced pilot and the controller only those (FEAT-CAMPAIGN-SITAC-CONTROLLER-ROLE 01).
--- @return table a list
function veafCampaign.liveAircraft()
  local aircraft = {}
  for _, ref in ipairs(veafCampaign.sitacAircraftRefs()) do
    local record = veafCampaign.sitacUnitRecordOf(ref)
    if record then
      local unit = veafCampaign.sitacUnitOf(record)
      unit.name = record.name
      table.insert(aircraft, unit)
    end
  end
  return aircraft
end

--- Send the next batch of a ground pass: up to `realtime.batch_units` of its units, read now, in the state file's
--- `units` shape (`sitacUnitOf`) plus their `name`. `first` is the rank of the batch's first unit in the pass, `total`
--- the units of the pass, `last` true on the batch that ends it; a unit that died since the pass began is left out,
--- and `count` says how many were sent.
--- @param pass table `{ number, refs, next }`
--- @return boolean true when the pass is over
local function sendGroundBatch(pass)
  local budget = veafCampaign.setting("realtime", "batch_units")
  local first = pass.next
  local units, route = {}, nil
  while pass.next <= #pass.refs and pass.next < first + budget do
    local ref = pass.refs[pass.next]
    pass.next = pass.next + 1
    if ref.first then
      route = ref.route
    end
    local record = veafCampaign.sitacUnitRecordOf(ref)
    if record then
      if record.kind == "convoy" then
        record.route, route = route, nil
      end
      local unit = veafCampaign.sitacUnitOf(record)
      unit.name = record.name
      table.insert(units, unit)
    end
  end
  veafCampaign.sendToBot({
    command = "campaignLiveUnits",
    time = timer.getTime(),
    pass = pass.number,
    first = first,
    count = #units,
    total = #pass.refs,
    last = pass.next > #pass.refs,
    units = units,
  })
  return pass.next > #pass.refs
end

--- One tick of the live feed: the players when due, a pass started when due, a batch of the pass under way; then
--- the next tick, or the end of the loop once the lease ran out.
local function realtimeTick(loop)
  if veafCampaign.realtimeLoop ~= loop then
    return
  end
  local now = timer.getTime()
  if not veafCampaign.realtimeLeaseUntil or now >= veafCampaign.realtimeLeaseUntil then
    veafCampaign.realtimeLoop, veafCampaign.realtimeLeaseUntil = nil, nil
    return
  end
  if now >= loop.nextPlayers then
    loop.nextPlayers = now + veafCampaign.setting("realtime", "players_seconds")
    veafCampaign.sendToBot({
      command = "campaignLivePlayers",
      time = now,
      players = veafCampaign.livePlayers(),
      aircraft = veafCampaign.liveAircraft(),
      weapons = veafCampaign.liveWeapons(),
    })
  end
  if not loop.pass and now >= loop.nextGround then
    loop.nextGround = now + veafCampaign.setting("realtime", "ground_seconds")
    loop.passes = loop.passes + 1
    loop.pass = { number = loop.passes, refs = veafCampaign.sitacUnitRefs(true), next = 1 }
  end
  if loop.pass and sendGroundBatch(loop.pass) then
    loop.pass = nil
  end
  local wake = loop.pass and now + veafCampaign.REALTIME_BATCH_SECONDS or math.min(loop.nextPlayers, loop.nextGround)
  veafScheduler.scheduleFunction(realtimeTick, { loop }, math.max(wake, now + veafCampaign.REALTIME_BATCH_SECONDS))
end

--- Open or renew the live feed's lease: the mission sends the players' aircraft and the ground units to the bot until
--- it runs out. Called by DCSServerBot's campaign plugin, in the mission environment, while a game master's map has its
--- "Real-time" switch on.
--- @param seconds number|nil how long, `REALTIME_LEASE_SECONDS` by default, `REALTIME_MAX_LEASE_SECONDS` at most
--- @return number the mission time the lease runs until
function veafCampaign.realtimeLease(seconds)
  seconds = tonumber(seconds) or veafCampaign.REALTIME_LEASE_SECONDS
  seconds = math.max(1, math.min(seconds, veafCampaign.REALTIME_MAX_LEASE_SECONDS))
  local now = timer.getTime()
  veafCampaign.realtimeLeaseUntil = now + seconds
  if not veafCampaign.realtimeLoop then
    local loop = { nextPlayers = now, nextGround = now, passes = 0 }
    veafCampaign.realtimeLoop = loop
    realtimeTick(loop)
  end
  return veafCampaign.realtimeLeaseUntil
end

--- A zone changed hands: once a save holds it, the bot is asked to read the state again (`campaignRefresh`), so that
--- a web map shows it at once rather than at the next read. A save starts now unless one is being written; that one's
--- snapshot predates the capture, so the capture waits for the save that follows it (`afterStateSave`). A persistent
--- campaign's save takes the captures waiting with its snapshot (`startSave`); an episodic one writes its file at once.
--- @param zone table
--- @param side string
function veafCampaign.realtimeCaptured(zone, side)
  table.insert(veafCampaign.pendingCaptures, { zone = zone.name, side = side })
  if veafCampaign.drain then
    return
  end
  veafCampaign.nextStateWrite = timer.getTime() + veafCampaign.writeInterval()
  if veafCampaign.startSave() and not veafCampaign.isPersistent() then
    local captures = veafCampaign.pendingCaptures
    veafCampaign.pendingCaptures = {}
    veafCampaign.sendToBot({ command = "campaignRefresh", time = timer.getTime(), captures = captures })
  end
end

--- A drain of the state written: push the captures its snapshot holds, and start the save of those that came during
--- it.
--- @param drain table
function veafCampaign.afterStateSave(drain)
  if drain.captures then
    veafCampaign.sendToBot({ command = "campaignRefresh", time = timer.getTime(), captures = drain.captures })
  end
  if #veafCampaign.pendingCaptures > 0 and not veafCampaign.drain then
    veafCampaign.nextStateWrite = timer.getTime() + veafCampaign.writeInterval()
    veafCampaign.startSave()
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The destroyed scenery's file: written when something falls (FEAT-CAMPAIGN-SCENERY-SAVE 01)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Whether the scenery file holds the destroyed scenery of this campaign, so that the state may leave it out: the
--- reload found a whole slot with everything in it, or a write of this mission went through, and none has failed
--- since, and nothing waits to be written (a destruction not drained yet, a drain open). A whole slot of an earlier
--- campaign, or one that lacks what the state or the mission declares, does not count. So the state carries the
--- scenery again for the few seconds between a fall and the end of the drain that writes it.
--- @return boolean
function veafCampaign.sceneryWhole()
  return veafCampaign.sceneryCovered == true
    and not veafCampaign.sceneryFailureReported
    and not veafCampaign.sceneryDirty
    and not veafCampaign.sceneryDrain
end

--- The work a list of destroyed scenery records is written in: the header (with the `seq`), a record each, then the
--- closing line with the keyword, like the state's work list. Records keep their exact coordinates.
--- @param list table the records, from `destroyedScenery`
--- @return table the work list
local function sceneryWork(list)
  local work = {}
  table.insert(work, {
    weight = 1,
    render = function(seq)
      return string.format('return {["seq"]=%d,["scenery_destroyed"]={', seq)
    end,
  })
  for index, record in ipairs(list) do
    table.insert(work, {
      weight = 1,
      render = function()
        return (index > 1 and "," or "") .. veafCampaign.serialize(record)
      end,
    })
  end
  table.insert(work, {
    weight = 1,
    render = function(seq)
      return string.format("}}\n%s %d\n", veafCampaign.SAVE_KEYWORD, seq)
    end,
  })
  return work
end

--- Start a drain of the scenery file: the list as it stands now, into the older slot, a batch per tick. The flag
--- falls now, so that a destruction during the drain raises it again and brings a following one.
--- @return boolean true when the drain started
local function startSceneryDrain()
  if veafCampaign.sceneryDrain or not writableFileSystem() then
    return false
  end
  veafCampaign.sceneryDirty = nil
  local drain = { work = sceneryWork(veafCampaign.destroyedScenery()), next = 1, channel = SCENERY_CHANNEL }
  veafCampaign.sceneryDrain = drain
  veafScheduler.scheduleFunction(drainTick, { drain }, timer.getTime() + veafCampaign.SAVE_DRAIN_SECONDS)
  return true
end

--- Write the scenery file now, in one go, when something fell since the last whole write or a drain is open (it is
--- given up and its slot written again): for the end of the campaign and of the mission.
--- @return boolean true when nothing was left to write, or it was written
local function writeSceneryNow()
  local open = veafCampaign.sceneryDrain
  veafCampaign.sceneryDrain = nil
  if not (veafCampaign.sceneryDirty or open) then
    return true
  end
  local fsIo, fsLfs = writableFileSystem()
  if not fsIo then
    return false
  end
  local folder = saveFolder(fsLfs)
  local slot, seq = nextSlot(fsIo, folder, SCENERY_CHANNEL)
  local pieces = {}
  for _, item in ipairs(sceneryWork(veafCampaign.destroyedScenery())) do
    table.insert(pieces, item.render(seq))
  end
  local path = folder .. veafCampaign.sceneryNames()[slot]
  local ok, problem = writeFile(fsIo, path, "w", table.concat(pieces))
  if not ok then
    veafCampaign.sceneryDirty = true
    saveFailed(path, problem, SCENERY_CHANNEL)
    return false
  end
  veafCampaign.sceneryDirty = nil
  saveDone(slot, seq, SCENERY_CHANNEL)
  return true
end

--- Take the destroyed scenery back at the reload of a persistent campaign: the newest complete slot of the scenery
--- file, plus what a state of before this file still holds (read once: the file takes over from the next write, which
--- is asked for here). A start from the declared state (`fresh`, `other`, `unreadable`) ignores the file, which holds
--- another campaign's or an unreadable state's scenery, and has it rewritten from the declared one; until then the
--- state carries the scenery.
--- @param result string what `loadSave` found: "loaded", "fresh", "other", "unreadable"
--- @param state table|nil the saved state, when there is one
function veafCampaign.loadScenery(result, state)
  local fsIo, fsLfs = veafCampaign.fileSystem()
  if not (fsIo and fsLfs) then
    return
  end
  local data, logger = veafCampaign.data, veaf.loggers.get(veafCampaign.Id)
  local names = veafCampaign.sceneryNames()
  local statuses = channelStatuses(fsIo, veafCampaign.stateFolder(fsLfs.writedir()), SCENERY_CHANNEL)
  rememberSlots(statuses, SCENERY_CHANNEL)
  if result ~= "loaded" then
    -- the file holds another campaign's scenery, and a later reload would read it back: rewritten now, in one go,
    -- not at the first beat
    veafCampaign.sceneryDirty = (statuses[1].exists or statuses[2].exists) or nil
    writeSceneryNow()
    return
  end
  local best
  for index, status in ipairs(statuses) do
    if status.complete and (not best or status.seq > statuses[best].seq) then
      best = index
    end
  end
  local list, seen = {}, {}
  local function add(records)
    for _, record in ipairs(records or {}) do
      if type(record) == "table" and record.id ~= nil and not seen[record.id] then
        seen[record.id] = true
        table.insert(list, record)
      end
    end
  end
  if best then
    add(statuses[best].state.scenery_destroyed)
    logger:info("the destroyed scenery is read from %s (seq %d)", names[best], statuses[best].seq)
  end
  -- what a state of before the file holds, or the data table declares
  local legacy = result == "loaded" and type(state.scenery_destroyed) == "table" and #state.scenery_destroyed > 0
  add(data.scenery_destroyed)
  data.scenery_destroyed = list
  -- written at the first beat when the file does not hold it all yet; the state carries it until then
  local pending = #list > 0 and (not best or legacy or #list > #statuses[best].state.scenery_destroyed)
  veafCampaign.sceneryDirty = pending or nil
  veafCampaign.sceneryCovered = not pending
end

--- Write the state file now. A persistent campaign writes the older of its two slots in one go, keyword last
--- (`writeSlotNow`). An episodic one writes a temporary file first, then moves it over the previous one, so that a
--- write cut short leaves the previous state whole. Without `io` and `lfs` (a sanitized install) it says so once
--- and does nothing.
--- @return boolean true when the file was written
function veafCampaign.writeState()
  if veafCampaign.isPersistent() then
    -- the scenery first: once whole on disk, the state leaves it out
    writeSceneryNow()
    return writeSlotNow()
  end
  veafCampaign.lastWriteOk = false -- until the write below goes through
  local fsIo, fsLfs, fsOs = writableFileSystem()
  if not fsIo then
    return false
  end
  local path = saveFolder(fsLfs) .. veafCampaign.stateFileName()
  local temp = path .. ".tmp"
  local content = "return " .. veafCampaign.serialize(veafCampaign.stateTable()) .. "\n"
  local function writeTo(target)
    local ok, problem = writeFile(fsIo, target, "w", content)
    if not ok then
      veaf.loggers.get(veafCampaign.Id):error("cannot write the campaign state to %s: %s", target, problem)
    end
    return ok
  end
  if not writeTo(temp) then
    return false
  end
  if fsOs and fsOs.rename then
    -- os.rename does not replace an existing file on Windows: the previous state goes first
    if fsOs.remove then
      fsOs.remove(path)
    end
    local renamed, renameError = fsOs.rename(temp, path)
    if not renamed then
      veaf.loggers.get(veafCampaign.Id):error("cannot move the campaign state to %s: %s", path, tostring(renameError))
      return false
    end
  elseif not writeTo(path) then
    -- No `os` (the VEAF servers sanitize it, measured 2026-10-03): the file is written twice, the
    -- complete temporary first. A write of the real one cut short leaves the temporary whole, and
    -- `campaign apply` falls back on it.
    return false
  end
  veafCampaign.counters.stateWrites = veafCampaign.counters.stateWrites + 1
  veafCampaign.lastWriteOk = true
  return true
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Persistent mode: reload, outcome, reset (FEAT-DYNAMIC-CAMPAIGN ticket 01)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- What a slot's status says about it, for the log.
local function slotWord(status)
  if not status.exists then
    return "absent"
  elseif status.complete then
    return string.format("complete, seq %d", status.seq)
  elseif status.legacy then
    return "a file of before the slots"
  end
  return "cut short"
end

--- Read the save of a persistent campaign (FEAT-CAMPAIGN-SAVE-INCREMENTAL 01): of its two slots, the newest complete
--- one, a slot being whole only when it ends with the keyword of its own `seq`. With no complete slot, a file of
--- before the slots (neither `seq` nor keyword) in `persistent.state`, else its temporary of #1146 (`.tmp`, whatever
--- `persistent.state` holds), after which the first save goes to the second slot; a slot cut short is never read.
--- Says which file it used and why. What the slots hold is remembered: the next save goes to the older one.
--- @return table|nil the saved state
--- @return string|nil why there is none: "no-io", "none" or "unreadable"
function veafCampaign.readSave()
  local fsIo, fsLfs = veafCampaign.fileSystem()
  if not (fsIo and fsLfs) then
    return nil, "no-io"
  end
  local logger = veaf.loggers.get(veafCampaign.Id)
  local folder = veafCampaign.stateFolder(fsLfs.writedir())
  local names = veafCampaign.slotNames()
  local statuses = { slotStatus(fsIo, folder .. names[1]), slotStatus(fsIo, folder .. names[2]) }
  rememberSlots(statuses, STATE_CHANNEL)
  local best
  for index, status in ipairs(statuses) do
    if status.complete and (not best or status.seq > statuses[best].seq) then
      best = index
    end
  end
  if best then
    local other = statuses[3 - best]
    logger:info("the campaign's save is read from %s (seq %d); %s is %s", names[best], statuses[best].seq, names[3 - best], slotWord(other))
    return statuses[best].state
  end
  local first = statuses[1]
  if first.legacy then
    logger:info("no complete slot (%s is %s): %s, a file of before the slots, is read", names[2], slotWord(statuses[2]), names[1])
    return first.state
  end
  -- the last resort, whatever `persistent.state` holds: the temporary of a version before the slots (#1146). A first
  -- save cut short over a `persistent.state` that was already cut must not hide it
  local temporary = slotStatus(fsIo, folder .. names[1] .. ".tmp")
  if temporary.legacy then
    logger:warn(
      "no complete slot (%s is %s, %s is %s): its temporary is used instead",
      names[1],
      slotWord(first),
      names[2],
      slotWord(statuses[2])
    )
    -- and the first save goes to the second slot, never over `persistent.state`
    veafCampaign.slotRanks = { 0, -1 }
    return temporary.state
  end
  if not (first.exists or statuses[2].exists or temporary.exists) then
    return nil, "none"
  end
  logger:error("no complete save: %s is %s, %s is %s", names[1], slotWord(first), names[2], slotWord(statuses[2]))
  return nil, "unreadable"
end

--- Lay a save over the data table: each zone the save knows takes its owner, garrison and capture; a zone
--- the save does not know keeps its declared state; a saved zone the campaign no longer has is dropped.
--- A save of another campaign or format, or marked reset, is not used.
--- @param state table the saved state
--- @return boolean true when it was used
--- @return string|nil why it was not: "reset" or "other"
function veafCampaign.applySave(state)
  local data, logger = veafCampaign.data, veaf.loggers.get(veafCampaign.Id)
  if state.reset then
    return false, "reset"
  end
  if state.campaign ~= data.campaign or state.format_version ~= data.format_version then
    return false, "other"
  end
  -- a campaign of chained missions keeps one name: the save of mission N is not the start of mission N+1
  if state.mission ~= nil and data.mission ~= nil and state.mission ~= data.mission then
    return false, "other"
  end
  local known = {}
  for _, entry in ipairs(data.zones) do
    known[entry.name] = true
    local saved = state.zones[entry.name]
    if type(saved) == "table" and saved.owner then
      entry.owner = saved.owner
      entry.garrison = saved.garrison
      entry.capture = saved.capture
      entry.structures = saved.structures or entry.structures
      entry.structures_side = saved.structures_side or entry.structures_side
      entry.depot_down_seconds = saved.depot_down_seconds
      entry.saved_warehouse = saved.warehouse
      entry.reach = saved.reach
    end
  end
  for name in pairs(state.zones) do
    if not known[name] then
      logger:warn("the save holds zone [%s], which the campaign no longer has: dropped", tostring(name))
    end
  end
  if type(state.sides) == "table" then
    data.sides = state.sides
  end
  if type(state.scenery_destroyed) == "table" then
    data.scenery_destroyed = state.scenery_destroyed
  end
  veafCampaign.savedParts = type(state.parts) == "table" and state.parts or {}
  -- a convoy still on the road when the server stopped is not restored: its survivors go back to the
  -- reserve it was paid from, as between two missions, so a restart does not leak units
  for _, record in ipairs(type(state.convoys) == "table" and state.convoys or {}) do
    local reserve = veafCampaign.reserveOf(record.side)
    if reserve and type(record.alive) == "table" then
      for _, unitType in ipairs(record.alive) do
        local category = veafCampaign.reserveCategory(unitType)
        reserve[category] = (reserve[category] or 0) + 1
      end
    end
    -- and their price into the side's resources, bought or not: what survives comes home (ticket 12)
    if veafCampaign.SIDES[record.side] and type(record.alive) == "table" then
      veafCampaign.homecoming[record.side] = (veafCampaign.homecoming[record.side] or 0) + veafCampaign.unitsPrice(record.alive)
    end
  end
  return true
end

--- Reload a persistent campaign's save, if there is one to reload, and say what happened.
--- @return string "loaded", "fresh" (no save, or a reset one), "other", "unreadable" or "no-io"
function veafCampaign.loadSave()
  veafCampaign.savedParts = {}
  local state, why = veafCampaign.readSave()
  local logger = veaf.loggers.get(veafCampaign.Id)
  if not state then
    if why == "none" then
      logger:info("no save of the campaign: it starts from its declared state")
      veafCampaign.loadScenery("fresh")
      return "fresh"
    end
    logger:error("the campaign's save could not be read (%s): it starts from its declared state", why)
    veafCampaign.loadScenery(why)
    return why
  end
  local used, reason = veafCampaign.applySave(state)
  if used then
    logger:info("the campaign resumes from its save (simulation time %s)", tostring(state.simulation_time))
    veafCampaign.loadScenery("loaded", state)
    return "loaded"
  end
  if reason == "reset" then
    logger:info("the campaign's save is marked reset (%s): a fresh campaign starts", tostring(state.outcome))
    veafCampaign.loadScenery("fresh")
    return "fresh"
  end
  logger:error("the save is of another campaign or format: it starts from its declared state")
  veafCampaign.loadScenery("other")
  return reason
end

--- What a module kept in the save, for it to take back once it is initialized.
--- @param name string the part's name in `veafCampaign.saveParts`
--- @return table|nil
function veafCampaign.savedPart(name)
  return veafCampaign.savedParts and veafCampaign.savedParts[name]
end

--- End a persistent campaign when one side holds no zone left: the enemy none is a victory (unless the mission
--- has objectives: they alone win it), the players none a defeat. Said to everyone; nothing more is captured nor sent, and every save from now on is
--- marked reset, so the next load of the mission starts a fresh campaign.
--- @return string|nil the outcome, when the campaign ended now
function veafCampaign.checkOutcome()
  if not veafCampaign.isPersistent() or veafCampaign.over then
    return nil
  end
  local held = { blue = 0, red = 0 }
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and held[zone.entry.owner] then
      held[zone.entry.owner] = held[zone.entry.owner] + 1
    end
  end
  local player = veafCampaign.playerSide()
  -- a mission with objectives is won by its objectives only: an enemy without a zone left is not a victory
  local objectives = veafCampaignObjectives and veafCampaignObjectives.active
  local won = held[veafCampaign.enemyOf(player)] == 0 and not objectives
  local outcome = (won and "victory") or (held[player] == 0 and "defeat") or nil
  if outcome then
    veafCampaign.endCampaign(outcome)
  end
  return outcome
end

--- The comment a whole result file ends with: a file without it was cut short, and the tools refuse it.
veafCampaign.RESULT_KEYWORD = "-- VEAF-RESULT-COMPLETE"

--- The file a finished mission leaves for the campaign tools (FEAT-CAMPAIGN-CHAINED-MISSIONS ticket 02), next to the
--- save: it is not the save, so a reset of the server never touches it.
--- @return string
function veafCampaign.resultFileName()
  return "persistent.result"
end

--- What a finished mission tells the campaign tools: who held what, which factories and depots are down, which
--- objectives were met. Small, unlike the save: a few dozen names, never a unit.
--- @param outcome string "victory" or "defeat"
--- @return table
function veafCampaign.resultTable(outcome)
  local data = veafCampaign.data
  local result = {
    format_version = 1,
    campaign = data.campaign,
    mission = data.mission,
    outcome = outcome,
    simulation_time = timer.getTime(),
    player_side = veafCampaign.playerSide(),
    zones_held = {},
    owners = {},
    factories_destroyed = {},
    depots_destroyed = {},
    objectives = {},
  }
  local player = veafCampaign.playerSide()
  for _, zone in ipairs(veafCampaign.zoneList) do
    result.owners[zone.name] = zone.entry.owner
    if zone.entry.owner == player then
      table.insert(result.zones_held, zone.name)
    end
    if zone:hasStructures() then
      local standing, total = zone:structuresStanding()
      if total > 0 and standing == 0 then
        table.insert(zone:isDepot() and result.depots_destroyed or result.factories_destroyed, zone.name)
      end
    end
  end
  if veafCampaignObjectives and veafCampaignObjectives.active then
    for index, objective in ipairs(veafCampaignObjectives.list()) do
      local state = veafCampaignObjectives.states[index] or {}
      table.insert(result.objectives, {
        kind = objective.kind,
        zones = objective.zones,
        count = state.count,
        met = state.met == true,
        failed = state.failed == true,
      })
    end
  end
  return result
end

--- Write the result file of a finished mission, keyword last. Written in one go: a write cut short leaves no keyword,
--- and the tools refuse the file rather than half-read it.
--- @param outcome string "victory" or "defeat"
--- @return boolean true when written
function veafCampaign.writeResult(outcome)
  local fsIo, fsLfs = writableFileSystem()
  if not fsIo then
    return false
  end
  local path = saveFolder(fsLfs) .. veafCampaign.resultFileName()
  local content = "return " .. veafCampaign.serialize(veafCampaign.resultTable(outcome)) .. "\n" .. veafCampaign.RESULT_KEYWORD .. "\n"
  local ok, problem = writeFile(fsIo, path, "w", content)
  if not ok then
    veaf.loggers.get(veafCampaign.Id):error("cannot write the mission result to %s: %s", path, tostring(problem))
    return false
  end
  veaf.loggers.get(veafCampaign.Id):info("the mission result is written to %s (%s)", path, outcome)
  return true
end

--- End the campaign: "victory", "defeat", or "reset" by an admin. A victory or a defeat leaves its result file; a reset
--- is no end of mission and leaves none, so it never covers the result of a mission not recorded yet.
function veafCampaign.endCampaign(outcome)
  veafCampaign.over = outcome
  veaf.loggers.get(veafCampaign.Id):info("the campaign ends: %s", outcome)
  trigger.action.outText(veaf.t("campaign.outcome." .. outcome), 60)
  veafCampaign.notify("outcome", outcome)
  if outcome == "victory" or outcome == "defeat" then
    veafCampaign.writeResult(outcome)
  end
  veafCampaign.writeState()
end

--- Radio command, for admins: start the campaign afresh at the next load of the mission.
function veafCampaign.resetCampaign()
  if veafCampaign.isPersistent() then
    veafCampaign.endCampaign("reset")
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Dormant zones (FEAT-DYNAMIC-CAMPAIGN ticket 02)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Whether zones sleep away from the players: always in a persistent campaign, in an episodic one only
--- when its data table sets a `wake_radius`.
function veafCampaign.dormancyEnabled()
  local dynamic = veafCampaign.data and veafCampaign.data.dynamic
  return veafCampaign.isPersistent() or (dynamic ~= nil and dynamic.wake_radius ~= nil)
end

--- Where the players' aircraft are: a list of vec3, both sides together, or one side's only.
--- @param side string|nil "red" or "blue"; nil for both
function veafCampaign.playerPoints(side)
  local points = {}
  for _, dcsSide in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
    if not side or veafCampaign.SIDES[side] == dcsSide then
      for _, unit in ipairs(coalition.getPlayers(dcsSide) or {}) do
        if unit and unit.isExist and unit:isExist() then
          table.insert(points, unit:getPoint())
        end
      end
    end
  end
  return points
end

--- Where the players of a side are who come to one of its zones (FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS 01): on the
--- ground, or in the air lower than `friendly_wake_altitude` above the ground and slower than `friendly_wake_speed`,
--- a helicopter coming in to load. A player passing over high or fast is not one.
--- @param side string "blue" or "red"
--- @return table points
function veafCampaign.friendlyPlayerPoints(side)
  local points = {}
  local ceiling, top = veafCampaign.setting("friendly_wake_altitude"), veafCampaign.setting("friendly_wake_speed") / 3.6
  for _, unit in ipairs(coalition.getPlayers(veafCampaign.SIDES[side]) or {}) do
    if unit and unit.isExist and unit:isExist() then
      local point = unit:getPoint()
      local coming = not unit:inAir()
      if not coming and point.y - land.getHeight({ x = point.x, y = point.z }) < ceiling then
        local velocity = unit:getVelocity() or { x = 0, y = 0, z = 0 }
        coming = math.sqrt(velocity.x ^ 2 + velocity.y ^ 2 + velocity.z ^ 2) < top
      end
      if coming then
        table.insert(points, point)
      end
    end
  end
  return points
end

--- The names of the ground groups in the world, both sides: at the first dormancy pass, the ones the mission
--- was built with, which never wake a zone (a vehicle parked by the mission maker would keep its zone awake
--- forever). Not at initialize: the FARPs' vehicles (veafGrass) and the interpreter's groups come 1-2 s later.
--- @return table name → true
function veafCampaign.groundGroupNames()
  local names = {}
  for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
    for _, group in ipairs(coalition.getGroups(side, Group.Category.GROUND) or {}) do
      if group and group.getName then
        names[group:getName()] = true
      end
    end
  end
  return names
end

--- The first living unit of a group, or nil. A late-activated group answers `isExist()` and `inAir()`
--- true before it is activated: only `isActive()` tells (docs/agents/dcs-runtime-traps.md).
local function firstUnit(group)
  for _, unit in ipairs(group and group.getUnits and group:getUnits() or {}) do
    if unit and unit.isExist and unit:isExist() and unit:isActive() then
      return unit
    end
  end
  return nil
end

--- What wakes an enemy zone besides the players (David, 2026-11-16), one point per group, by side: the
--- aircraft in the air, AI or not, and the ground groups that are neither a zone's garrison nor part of
--- the mission as it was built — convoys, troops dropped, spawns. A garrison waking its neighbour would
--- wake the whole map in a chain.
--- @return table by side ("red", "blue"): `{ air = { vec3 }, ground = { vec3 } }`
function veafCampaign.wakerPoints()
  local points = {}
  local built = veafCampaign.builtGroups or {}
  for side, dcsSide in pairs(veafCampaign.SIDES) do
    local air, ground = {}, {}
    for _, category in ipairs({ Group.Category.AIRPLANE, Group.Category.HELICOPTER }) do
      for _, group in ipairs(coalition.getGroups(dcsSide, category) or {}) do
        local unit = firstUnit(group)
        if unit and unit:inAir() then
          table.insert(air, unit:getPoint())
        end
      end
    end
    for _, group in ipairs(coalition.getGroups(dcsSide, Group.Category.GROUND) or {}) do
      local unit = not built[group:getName()] and firstUnit(group)
      if unit and not veafCampaign.unitIndex[unit:getName()] and veaf.isCombatant(unit) then
        table.insert(ground, unit:getPoint())
      end
    end
    points[side] = { air = air, ground = ground }
  end
  return points
end

--- The distance from a zone's centre to the nearest point of a list, in metres; nil for an empty list.
local function nearestDistance(zone, points)
  local center, best = zone:getCenter(), nil
  for _, point in ipairs(points) do
    local d2 = (point.x - center.x) ^ 2 + (point.z - center.z) ^ 2
    best = math.min(best or d2, d2)
  end
  return best and math.sqrt(best)
end

--- How far a zone's air defence reaches, in metres, for its dormancy: veafCampaignOps measures it, or
--- remembers it from the last time the zone was awake; 0 without that module.
--- @param zone table
--- @return number
function veafCampaign.zoneReach(zone)
  if veafCampaignOps and veafCampaignOps.threatRange then
    return (veafCampaignOps.threatRange(zone))
  end
  return 0
end

--- The territory as the F10 map draws it: the front line (the edges between the Voronoi cells of zones of
--- different owners) and the cells themselves. Computed once, and again only when an owner changed.
--- @return table `{ signature, segments = { { a = { x, z }, b = { x, z } } }, cells = { { zone, owner, polygon = { { x, z } } } } }`
function veafCampaign.territoryGeometry()
  local sites, owners, names = {}, {}, {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      table.insert(sites, { x = zone.entry.x, z = zone.entry.z })
      table.insert(owners, zone.entry.owner)
      table.insert(names, zone.name)
    end
  end
  local signature = table.concat(owners, "|")
  if veafCampaign.frontCache and veafCampaign.frontCache.signature == signature then
    return veafCampaign.frontCache
  end
  local segments, cells = {}, {}
  for index, cell in ipairs(veafCampaign.voronoiCells(sites, veafCampaign.setting("territory", "margin"))) do
    table.insert(cells, { zone = names[index], owner = owners[index], polygon = cell })
    for k, vertex in ipairs(cell) do
      local other = vertex.edge
      if other and other > index and owners[other] ~= owners[index] then
        table.insert(segments, { a = vertex, b = cell[k % #cell + 1] })
      end
    end
  end
  veafCampaign.frontCache = { signature = signature, segments = segments, cells = cells }
  return veafCampaign.frontCache
end

--- The front line, as the territory draws it on the F10 map: the edges between the Voronoi cells of zones
--- of different owners. Recomputed only when an owner changed.
--- @return table segments `{ { a = { x, z }, b = { x, z } } }`
function veafCampaign.frontSegments()
  return veafCampaign.territoryGeometry().segments
end

--- How far a zone's centre is from the front line, in metres; math.huge when there is no front.
--- @param zone table
--- @return number
function veafCampaign.frontDistance(zone)
  local px, pz, best = zone.entry.x, zone.entry.z, math.huge
  for _, segment in ipairs(veafCampaign.frontSegments()) do
    local ax, az, bx, bz = segment.a.x, segment.a.z, segment.b.x, segment.b.z
    local dx, dz = bx - ax, bz - az
    local length2 = dx * dx + dz * dz
    local t = length2 > 0 and math.max(0, math.min(1, ((px - ax) * dx + (pz - az) * dz) / length2)) or 0
    local cx, cz = ax + t * dx, az + t * dz
    best = math.min(best, math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2))
  end
  return best
end

--- Whether a zone is on the front: connected to a zone its owner does not hold, or within `front_depth` of the
--- front line drawn on the map (David, 2026-11-16) — a zone just behind the line must not be empty when the
--- enemy goes round. The connection still counts: on a sparse map the line runs farther than `front_depth`
--- from two connected enemies.
--- @param zone table
--- @return boolean
function veafCampaign.isFront(zone)
  if veafCampaign.frontDistance(zone) <= veafCampaign.setting("front_depth") then
    return true
  end
  for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
    if neighbour.entry.owner ~= zone.entry.owner then
      return true
    end
  end
  return false
end

--- Why a zone is wanted awake, most pressing first: "always" (on the front, or the target of a sortie),
--- "player" (an enemy player within `wake_radius`, or within its air defence's reach plus
--- `reach_wake_margin` when that is longer), "ai" (an enemy aircraft in the air within that reach plus
--- the margin, or an enemy ground group within `ground_wake_radius`), "friendly" (a player of its own side
--- within `friendly_wake_radius`, on the ground or coming in low and slow: last, an enemy is more pressing).
local WAKE_RANK = { always = 1, player = 2, ai = 3, friendly = 4 }

--- One pass of the dormancy (David, 2026-11-16). A zone near the front line or targeted by a sortie is always
--- awake, outside `max_awake_zones`; a zone of the rear wakes for its enemies only, and only the rear
--- counts against the cap. One waking per pass, the most pressing first, then the nearest. When the cap
--- is reached, a zone waiting takes the place of an awake zone nobody wants any more, or of one wanted
--- for a lesser reason; between zones wanted by players the nearer takes the farther's place; between
--- zones wanted by AI the first one keeps it — moving aircraft swapped two zones at every pass
--- (measured 2026-11-16). Zones nobody has wanted for `sleep_seconds` go to sleep.
--- @param now number the mission time
function veafCampaign.updateDormancy(now)
  veafCampaign.builtGroups = veafCampaign.builtGroups or veafCampaign.groundGroupNames()
  local wakers = veafCampaign.wakerPoints()
  local radius, delay = veafCampaign.setting("wake_radius"), veafCampaign.setting("sleep_seconds")
  local groundRadius, margin = veafCampaign.setting("ground_wake_radius"), veafCampaign.setting("reach_wake_margin")
  local sleepMargin, rest = veafCampaign.setting("sleep_margin"), veafCampaign.setting("wake_rest_seconds")
  local friendRadius = veafCampaign.setting("friendly_wake_radius")
  local players, friends = {}, {}
  local awake, waking = {}, {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and veafCampaign.SIDES[zone.entry.owner] and zone.entry.garrison then
      local enemy = veafCampaign.enemyOf(zone.entry.owner)
      players[enemy] = players[enemy] or veafCampaign.playerPoints(enemy)
      friends[zone.entry.owner] = friends[zone.entry.owner] or veafCampaign.friendlyPlayerPoints(zone.entry.owner)
      -- awake, a zone keeps its garrison a margin farther than it wakes: no sleep and wake again for a few km
      local extra = zone.awake and sleepMargin or 0
      local reach = veafCampaign.zoneReach(zone) + margin + extra
      zone.playerDistance = nearestDistance(zone, players[enemy]) or math.huge
      local airDistance = nearestDistance(zone, wakers[enemy].air) or math.huge
      local groundDistance = nearestDistance(zone, wakers[enemy].ground) or math.huge
      zone.wakeDistance = math.min(zone.playerDistance, airDistance, groundDistance)
      local resting = not zone.awake and zone.sleptAt and now - zone.sleptAt < rest
      if (zone.keepAwakeUntil or 0) > now or veafCampaign.isFront(zone) then
        zone.wakeReason = "always"
      elseif zone.playerDistance <= math.max(radius + extra, reach) then
        zone.wakeReason = "player"
      elseif not resting and (airDistance <= reach or groundDistance <= groundRadius + extra) then
        zone.wakeReason = "ai"
      elseif (nearestDistance(zone, friends[zone.entry.owner]) or math.huge) <= friendRadius then
        zone.wakeReason = "friendly"
        zone.wakeDistance = nearestDistance(zone, friends[zone.entry.owner])
      else
        zone.wakeReason = nil
      end
      if zone.wakeReason then
        zone.wantedAt = now
      end
      if zone.awake then
        if now - (zone.wantedAt or -math.huge) >= delay then
          zone:sleep("nobody has come near it")
        elseif zone.wakeReason ~= "always" then
          table.insert(awake, zone)
        end
      elseif zone.wakeReason then
        table.insert(waking, zone)
      end
    end
  end
  local rank = function(zone)
    return WAKE_RANK[zone.wakeReason] or 5
  end
  table.sort(waking, function(a, b)
    if rank(a) ~= rank(b) then
      return rank(a) < rank(b)
    end
    return a.wakeDistance < b.wakeDistance
  end)
  local candidate = waking[1]
  if not candidate then
    return
  end
  if candidate.wakeReason ~= "always" and #awake >= veafCampaign.setting("max_awake_zones") then
    -- full: the one that gives its place is the least wanted, the farthest at the same rank
    table.sort(awake, function(a, b)
      if rank(a) ~= rank(b) then
        return rank(a) > rank(b)
      end
      return a.wakeDistance > b.wakeDistance
    end)
    local victim = awake[1]
    local lesser = rank(victim) > rank(candidate)
    local nearerPlayer = rank(victim) == WAKE_RANK.player
      and candidate.wakeReason == "player"
      and candidate.playerDistance < victim.playerDistance
    if not (lesser or nearerPlayer) then
      return
    end
    victim:sleep(string.format("it gives its place to [%s]", candidate.name))
  end
  local why = candidate.wakeReason
  if why ~= "always" then
    local who = { player = "a player", ai = "an AI", friendly = "a friendly player" }
    why = string.format("%s, %d km", who[why], math.floor(candidate.wakeDistance / 1000))
  end
  candidate:wake(why)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Loop and events
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- One beat of the module's single loop: every zone is visited once, the state written when due.
function veafCampaign.beat()
  local now = timer.getTime()
  veafCampaign.counters.beats = veafCampaign.counters.beats + 1
  if not veafCampaign.over then
    veafCampaign.launchDueAssaults(now)
  end
  for _, record in ipairs(veafCampaign.convoys) do
    veafCampaign.refreshConvoy(record)
    veafCampaign.checkConvoyGoal(record, now)
    veafCampaign.reportConvoy(record, now)
    veafCampaign.followConvoyProgress(record, now)
  end
  if veafCampaign.isPersistent() then
    veafCampaign.launchOffensives(now)
  end
  if veafCampaign.dormancyEnabled() then
    veafCampaign.updateDormancy(now)
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      veafCampaign.counters.zonesProcessed = veafCampaign.counters.zonesProcessed + 1
      zone:continueSpawning()
      zone:wanderGarrison(now)
      zone:followDepot(veafCampaign.BEAT_SECONDS)
      zone:followFactory(veafCampaign.BEAT_SECONDS)
      zone:checkCapture(veafCampaign.BEAT_SECONDS)
      if veafCampaign.isPersistent() and not veafCampaign.over then
        veafCampaign.collectDeliveries(zone)
      end
      zone:draw()
    end
  end
  for _, hook in ipairs(veafCampaign.beatHooks) do
    local ok, problem = pcall(hook, now)
    if not ok then
      veaf.loggers.get(veafCampaign.Id):error("a beat hook failed: %s", tostring(problem))
    end
  end
  -- no new snapshot while a drain is open: the save in progress ends first, a few seconds late at most
  if now >= veafCampaign.nextStateWrite and not veafCampaign.drain then
    veafCampaign.nextStateWrite = now + veafCampaign.writeInterval()
    veafCampaign.startSave()
  end
  -- the scenery file is written only when something fell: a burst inside a beat costs one drain
  if veafCampaign.sceneryDirty and not veafCampaign.sceneryDrain and veafCampaign.isPersistent() then
    startSceneryDrain()
  end
end

--- Seconds between two writes of the state: a persistent campaign's `save_seconds`, an episodic one's
--- `state_write_seconds`.
function veafCampaign.writeInterval()
  if veafCampaign.isPersistent() then
    return veafCampaign.setting("save_seconds")
  end
  return veafCampaign.data.state_write_seconds or veafCampaign.STATE_WRITE_SECONDS
end

--- The player's unit an event comes from, or nil. A callback of veafEventHandler receives `initiator` as
--- a data table with no methods (`veafEventHandler.transformEvent`); the DCS object is `dcsInitiator`.
--- Reading the method on the data table fails silently: no error, the handler simply never fires.
--- @param event table the event as veafEventHandler hands it over
--- @return table|nil the DCS unit
--- @return string|nil the player's name
function veafCampaign.playerUnitOf(event)
  local unit = event and (event.dcsInitiator or event.initiator)
  if not (unit and unit.getPlayerName) then
    return nil
  end
  local ok, player = pcall(unit.getPlayerName, unit)
  if not ok or not player then
    return nil
  end
  return unit, player
end

--- Ask a DCS object one of its methods, under pcall: a dead object may no longer answer.
--- @return any the answer, or nil
local function ask(object, method)
  if type(object) ~= "table" then
    return nil
  end
  local ok, call = pcall(function()
    return object[method]
  end)
  if not ok or type(call) ~= "function" then
    return nil
  end
  local answered, value = pcall(call, object)
  if answered then
    return value
  end
  return nil
end

--- What the campaign's own records say of a unit, by its name: a garrison unit (`unitIndex`, its zone's owner), an
--- assault convoy (`convoys`, by its group) or a campaign aircraft (veafCampaignOps' flights). A kill's target is
--- often no longer found by name when its event arrives, and these records are then the only ones left.
--- @param name string|nil the unit's name
--- @return table|nil `{ side, category, typeName }`, `side` a `coalition.side`, `typeName` when the record knows it
function veafCampaign.recordOf(name)
  if type(name) ~= "string" then
    return nil
  end
  local where = veafCampaign.unitIndex[name]
  if where then
    -- the side and type it was spawned with: its zone may already be neutral, its garrison gone, when the
    -- unit was its last and its death was read before its kill
    local group = where.zone.entry.garrison and where.zone.entry.garrison[where.group]
    local unit = group and group.units[where.unit]
    local side = veafCampaign.SIDES[where.side or where.zone:getOwner()]
    return { side = side, category = Unit.Category.GROUND_UNIT, typeName = where.type or (unit and unit.type) }
  end
  for _, record in ipairs(veafCampaign.convoys) do
    if record.name and (name == record.name or name:sub(1, #record.name + 1) == record.name .. " ") then
      return { side = veafCampaign.SIDES[record.side], category = Unit.Category.GROUND_UNIT }
    end
  end
  local flight = veafCampaignOps and veafCampaignOps.flightOf and veafCampaignOps.flightOf(name)
  if flight and flight.side then
    local helicopter = false
    for _, entry in ipairs(veafCampaignOps.helicopters or {}) do
      helicopter = helicopter or entry == flight
    end
    local category = helicopter and Unit.Category.HELICOPTER or Unit.Category.AIRPLANE
    return { side = veafCampaign.SIDES[flight.side], category = category, typeName = flight.typeName }
  end
  return nil
end

--- What a kill event says, for the campaign: a player of the players' side destroyed an enemy unit.
---
--- The target's data table is read from `Unit.getByName`, which no longer finds a ground unit destroyed when its
--- S_EVENT_KILL arrives: it then says neutral with no category. The raw object (`dcsTarget`) is asked next, then the
--- campaign's own records (`recordOf`); a target that is neutral for all three, a neutral country's unit, is ignored.
--- @param event table the S_EVENT_KILL as veafEventHandler hands it over: `dcsInitiator` the killer's
---   DCS unit, `target` a data table (`unitCoalition`, `unitCategory`), `dcsTarget` the target's DCS object
--- @return table|nil `{ unit, player, air, category, object, typeName }`, `category` the target's `Unit.Category`,
---   `object` its DCS object, `typeName` its type when only the campaign's records know it; nil for any other kill
function veafCampaign.readPlayerKill(event)
  local unit, player = veafCampaign.playerUnitOf(event)
  local target = event and event.target
  if not (unit and target) then
    return nil
  end
  local own = veafCampaign.SIDES[veafCampaign.playerSide()]
  local object = event.dcsTarget
  local neutral = coalition.side.NEUTRAL
  local targetSide = target.unitCoalition
  if targetSide == nil and target.getCoalition then
    targetSide = target:getCoalition()
  end
  if targetSide == nil or targetSide == neutral then
    targetSide = ask(object, "getCoalition") or targetSide
  end
  local category = target.unitCategory
  if category == nil and target.getDesc then
    category = target:getDesc().category
  end
  if category == nil then
    local desc = ask(object, "getDesc")
    category = type(desc) == "table" and desc.category or nil
  end
  local record = nil
  if targetSide == nil or targetSide == neutral or category == nil then
    record = veafCampaign.recordOf(target.unitName or ask(object, "getName"))
    if record and (targetSide == nil or targetSide == neutral) then
      targetSide = record.side
    end
    if record and category == nil then
      category = record.category
    end
  end
  if unit:getCoalition() ~= own or targetSide == nil or targetSide == own or targetSide == neutral then
    return nil
  end
  return {
    unit = unit,
    player = player,
    air = category == Unit.Category.AIRPLANE or category == Unit.Category.HELICOPTER,
    category = category,
    object = object,
    typeName = record and record.typeName,
  }
end

--- Where a unit that just died stands, from the event's initiator or the unit itself; nil when DCS no longer says.
--- @param event table
--- @param name string the unit's name
--- @return table|nil `{ x, z }`
function veafCampaign.deathPoint(event, name)
  for _, object in ipairs({ event and event.initiator or {}, event and event.dcsInitiator or {}, Unit.getByName(name) or {} }) do
    if type(object.getPoint) == "function" then
      local ok, point = pcall(object.getPoint, object)
      if ok and type(point) == "table" and point.x and point.z then
        return { x = point.x, z = point.z }
      end
    end
  end
  return nil
end

--- The convoy a dead vehicle belonged to: by its name when it was seen alive (`convoyVehicleNames`), else by its group's name.
--- @param name string the unit's name
--- @param object table|nil its DCS object
--- @return table|nil the convoy's record
--- @return string|nil the vehicle's type, when its name was seen alive
local function convoyOfVehicle(name, object)
  local seen = veafCampaign.convoyVehicleNames[name]
  if seen then
    return seen.record, seen.type
  end
  local groupName = ask(ask(object, "getGroup"), "getName")
  if groupName == nil then
    return nil
  end
  for _, record in ipairs(veafCampaign.convoys) do
    for _, candidate in ipairs(convoyGroupNames(record)) do
      if candidate == groupName then
        return record
      end
    end
  end
  return nil
end

--- Record the death of a convoy vehicle or of an enemy AI aircraft in the running mission's losses
--- (FEAT-CAMPAIGN-SITAC-LOSSES 01). A garrison unit has its record; any other unit, a human's aircraft, a support aircraft
--- (the `support` list has them), a unit of the players' side's aircraft, is left out, as is a death with no place.
--- Once per unit: DCS reports one death by several events.
--- @param event table the dead, lost or crash event, as veafEventHandler hands it over
--- @param name string the unit's name
function veafCampaign.recordMissionLoss(event, name)
  if veafCampaign.lossNames[name] or veafCampaign.unitIndex[name] then
    return
  end
  local object = event and event.dcsInitiator
  local data = event and event.initiator or {}
  local loss
  local record, typeName = convoyOfVehicle(name, object)
  if record then
    loss = { side = record.side, kind = "convoy", group = record.name, zone = record.to }
    loss.type = typeName or data.unitType or ask(object, "getTypeName")
  else
    local category = data.unitCategory
    local desc = ask(object, "getDesc")
    if type(desc) == "table" and desc.category ~= nil then
      category = desc.category
    end
    if category ~= Unit.Category.AIRPLANE and category ~= Unit.Category.HELICOPTER then
      return
    end
    local enemy = veafCampaign.enemyOf(veafCampaign.playerSide())
    local side = ask(object, "getCoalition") or data.unitCoalition
    if side ~= veafCampaign.SIDES[enemy] or ask(object, "getPlayerName") or data.unitPilotName then
      return
    end
    local groupName = ask(ask(object, "getGroup"), "getName")
    if veafSupport and veafSupport.setting and groupName then
      for _, asset in ipairs(veafSupport.setting("assets") or {}) do
        if asset == groupName then
          return
        end
      end
    end
    loss = { side = enemy, kind = "aircraft", group = groupName, type = ask(object, "getTypeName") or data.unitType }
  end
  local point = veafCampaign.deathPoint(event, name)
  if not point then
    return
  end
  loss.name, loss.x, loss.z, loss.at, loss.time = name, point.x, point.z, timer.getTime(), veafCampaign.wallClock()
  veafCampaign.lossNames[name] = true
  table.insert(veafCampaign.missionLosses, loss)
end

--- A unit died or was lost: if it is a garrison unit, record it; a convoy vehicle or an enemy AI aircraft, a loss of the
--- mission (`recordMissionLoss`).
function veafCampaign.onUnitDead(event)
  local name = veafEventHandler.unitNameFromEvent(event)
  if not name and event and event.dcsInitiator and event.dcsInitiator.getName then
    name = event.dcsInitiator:getName()
  end
  local where = name and veafCampaign.unitIndex[name]
  if where then
    veafCampaign.counters.eventsHandled = veafCampaign.counters.eventsHandled + 1
    where.zone:onUnitLost(where.group, where.unit, veafCampaign.deathPoint(event, name))
    where.zone:draw()
  end
  local building = name and veafCampaign.structureIndex[name]
  if building then
    veafCampaign.counters.eventsHandled = veafCampaign.counters.eventsHandled + 1
    building.zone:onStructureLost(building.index)
    building.zone:draw()
  end
  if name and not where and not building then
    veafCampaign.recordMissionLoss(event, name)
  end
end

--- A kill or a crash, for the sitac's losses (FEAT-CAMPAIGN-SITAC-LOSSES 01). A kill records who destroyed its target, by
--- the target's name (`lossKillers`): the player's name, or `ai`; it may come before or after the target's death. A crash
--- is an aircraft's death, which DCS does not always report as dead or lost.
--- @param event table as veafEventHandler hands it over
function veafCampaign.onLossEvent(event)
  if not event then
    return
  end
  -- veafEventHandler hands a data table: its type under `type`
  local id = event.type and event.type.id or event.id
  if id == world.event.S_EVENT_CRASH then
    local name = veafEventHandler.unitNameFromEvent(event) or ask(event.dcsInitiator, "getName")
    if name then
      veafCampaign.recordMissionLoss(event, name)
    end
    return
  end
  local target = event.target or {}
  local name = target.unitName or ask(event.dcsTarget, "getName")
  local killer = event.dcsInitiator or event.initiator
  if not name or not killer then
    return
  end
  local player = ask(killer, "getPlayerName")
  local own = veafCampaign.SIDES[veafCampaign.playerSide()]
  veafCampaign.lossKillers[name] = { by = player or "ai", ours = player ~= nil and ask(killer, "getCoalition") == own }
end

--- The mission ends: write the state one last time.
function veafCampaign.onMissionEnd()
  veafCampaign.writeState()
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Weapons in flight and their impacts (FEAT-CAMPAIGN-SITAC-WEAPONS 01)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The weapon categories the mission follows, by DCS's `Weapon.Category`: shells (and guns, which raise no
--- S_EVENT_SHOT) and torpedoes are left out.
local FOLLOWED_WEAPONS = { [1] = "missile", [2] = "rocket", [3] = "bomb" }

--- The weapons in flight the mission follows, a list of `{ id, object, keys, type, name, category, shooter, shooterName,
--- shooterType, side, count, firedAt, lastShotAt, point, target }`: `object` the DCS weapon (a salvo's first rocket),
--- `point` where it was last seen, `target` what it hit when an S_EVENT_HIT said so. They are followed whether a lease runs
--- or not: an impact is recorded either way; only the live feed waits for a lease.
veafCampaign.weaponsInFlight = {}

--- The followed weapon each DCS weapon belongs to, by its key (`weaponKey`): every rocket of a salvo points at the salvo.
veafCampaign.weaponIndex = {}

--- Where the weapons of the running mission ended, oldest first, in the `sitac` block's `impacts` shape; at most
--- `shots.max_impacts`, never kept across missions (as the convoy and aircraft wrecks of `missionLosses`).
veafCampaign.missionImpacts = {}

--- The last weapon id handed out, and the poll's loop: nil when nothing flies.
veafCampaign.weaponSeq = 0
veafCampaign.weaponLoop = nil
--- Whether a look at a weapon raised this mission: only the first error is logged.
veafCampaign.weaponPollFailed = nil

--- What identifies a DCS weapon from one event to the next: its object id, the object itself when DCS gives none.
local function weaponKey(weapon)
  if type(weapon) ~= "table" then
    return nil
  end
  return weapon.id_ or weapon
end

--- A coalition number as the sitac names it, `blue` or `red`; nil for neutral or unknown.
local function sideNameOf(coalitionId)
  for name, id in pairs(veafCampaign.SIDES) do
    if id == coalitionId then
      return name
    end
  end
  return nil
end

--- The DCS weapon of a followed one, if it still exists, and where it is now.
--- @return table|nil the point
local function weaponPoint(tracked)
  if not ask(tracked.object, "isExist") then
    return nil
  end
  return pointOf(tracked.object)
end

--- Record where a followed weapon ended: its last position, or the one it had when it hit.
--- @param tracked table a `weaponsInFlight` entry
function veafCampaign.recordImpact(tracked)
  local point = tracked.point
  local lat, lon = coord.LOtoLL(point)
  table.insert(veafCampaign.missionImpacts, {
    lat = lat,
    lon = lon,
    mgrs = mgrsOf(lat, lon),
    altitude = math.floor(point.y + 0.5),
    elevation = elevationAt(point.x, point.z),
    at = timer.getTime(),
    time = veafCampaign.wallClock(),
    firedAt = tracked.firedAt,
    type = tracked.type,
    name = tracked.name,
    category = tracked.category,
    shooter = tracked.shooter,
    shooterType = tracked.shooterType,
    side = tracked.side,
    count = tracked.count,
    target = tracked.target,
  })
  local cap = veafCampaign.setting("shots", "max_impacts")
  while #veafCampaign.missionImpacts > cap do
    table.remove(veafCampaign.missionImpacts, 1)
  end
  for _, key in ipairs(tracked.keys) do
    veafCampaign.weaponIndex[key] = nil
  end
end

--- Look at every followed weapon: one still there moves to where it is now, one gone becomes an impact. A weapon whose
--- look raises is dropped, the first such error of the mission logged: the others are still followed, and the poll goes on.
function veafCampaign.pollWeapons()
  local kept = {}
  for _, tracked in ipairs(veafCampaign.weaponsInFlight) do
    local ok, problem = pcall(function()
      local point = weaponPoint(tracked)
      if point then
        -- a weapon still there after its hit keeps the impact where it hit
        if not tracked.target then
          tracked.point = point
        end
        table.insert(kept, tracked)
      else
        veafCampaign.recordImpact(tracked)
      end
    end)
    if not ok then
      for _, key in ipairs(tracked.keys) do
        veafCampaign.weaponIndex[key] = nil
      end
      if not veafCampaign.weaponPollFailed then
        veafCampaign.weaponPollFailed = true
        veaf.loggers.get(veafCampaign.Id):error("following weapon [%s] failed: %s", tostring(tracked.type), tostring(problem))
      end
    end
  end
  veafCampaign.weaponsInFlight = kept
end

--- One tick of the poll, every `shots.poll_seconds` while a weapon flies.
local function weaponTick(loop)
  if veafCampaign.weaponLoop ~= loop then
    return
  end
  veafCampaign.pollWeapons()
  if #veafCampaign.weaponsInFlight == 0 then
    veafCampaign.weaponLoop = nil
    return
  end
  veafScheduler.scheduleFunction(weaponTick, { loop }, timer.getTime() + veafCampaign.setting("shots", "poll_seconds"))
end

--- A rocket's salvo: the followed rocket the same shooter fired less than `shots.salvo_seconds` before it.
local function salvoOf(shooterName, now)
  if shooterName == nil then
    return nil
  end
  local window = veafCampaign.setting("shots", "salvo_seconds")
  for index = #veafCampaign.weaponsInFlight, 1, -1 do
    local tracked = veafCampaign.weaponsInFlight[index]
    if tracked.category == "rocket" and tracked.shooterName == shooterName and now - tracked.lastShotAt <= window then
      return tracked
    end
  end
  return nil
end

--- A weapon fired (S_EVENT_SHOT): follow a missile, a bomb or a rocket salvo until it ends. A rocket the same shooter fires
--- within `shots.salvo_seconds` of the previous one joins its salvo, one object for a whole pod. Beyond
--- `shots.max_in_flight` weapons in flight, a new one is not followed: a burst costs no more than that.
--- @param event table as veafEventHandler hands it over: `weapon` the DCS weapon, `dcsInitiator` the shooter
function veafCampaign.onWeaponShot(event)
  local weapon = event and event.weapon
  local desc = ask(weapon, "getDesc")
  local category = type(desc) == "table" and FOLLOWED_WEAPONS[desc.category] or nil
  local key = weaponKey(weapon)
  if not category or key == nil then
    return
  end
  local shooter = event.dcsInitiator
  local shooterName = ask(shooter, "getName")
  local now = timer.getTime()
  local salvo = category == "rocket" and salvoOf(shooterName, now) or nil
  if salvo then
    salvo.count, salvo.lastShotAt = salvo.count + 1, now
    table.insert(salvo.keys, key)
    veafCampaign.weaponIndex[key] = salvo
    return
  end
  if #veafCampaign.weaponsInFlight >= veafCampaign.setting("shots", "max_in_flight") then
    return
  end
  local point = pointOf(weapon)
  if not point then
    return
  end
  veafCampaign.weaponSeq = veafCampaign.weaponSeq + 1
  local tracked = {
    id = veafCampaign.weaponSeq,
    object = weapon,
    keys = { key },
    type = ask(weapon, "getTypeName"),
    name = desc.displayName,
    category = category,
    shooter = ask(shooter, "getPlayerName") or shooterName,
    shooterName = shooterName,
    shooterType = ask(shooter, "getTypeName"),
    side = sideNameOf(ask(weapon, "getCoalition") or ask(shooter, "getCoalition")),
    count = 1,
    firedAt = now,
    lastShotAt = now,
    point = point,
  }
  table.insert(veafCampaign.weaponsInFlight, tracked)
  veafCampaign.weaponIndex[key] = tracked
  if not veafCampaign.weaponLoop then
    local loop = {}
    veafCampaign.weaponLoop = loop
    veafScheduler.scheduleFunction(weaponTick, { loop }, now + veafCampaign.setting("shots", "poll_seconds"))
  end
end

--- A weapon hit something (S_EVENT_HIT): a followed one keeps what it hit, its first target, and where the weapon was then.
--- @param event table as veafEventHandler hands it over: `weapon`, `dcsTarget` the target's DCS object, `target` its data
function veafCampaign.onWeaponHit(event)
  local tracked = event and veafCampaign.weaponIndex[weaponKey(event.weapon)]
  if not tracked or tracked.target then
    return
  end
  local object, data = event.dcsTarget, event.target or {}
  tracked.target = {
    type = ask(object, "getTypeName") or data.unitType,
    side = sideNameOf(ask(object, "getCoalition") or data.unitCoalition),
    player = ask(object, "getPlayerName") or data.unitPilotName,
  }
  tracked.point = pointOf(event.weapon) or pointOf(object) or tracked.point
end

--- The weapons in flight, as the live feed sends them with the players' aircraft: the `players` position shape
--- (`latitude`, `longitude`, `altitude`), `heading` (degrees true) and `speed` (m/s), plus `id` (the same through the
--- weapon's flight), `type` (DCS's), `name` (its display name), `category` (`missile`, `rocket` or `bomb`), `shooter` (the
--- player's name, else the unit's), `shooterType`, `side` and `count` (a salvo's rockets).
--- @return table a list
function veafCampaign.liveWeapons()
  local weapons = {}
  for _, tracked in ipairs(veafCampaign.weaponsInFlight) do
    local point = weaponPoint(tracked)
    if point then
      local entry = placed({
        id = tracked.id,
        type = tracked.type,
        name = tracked.name,
        category = tracked.category,
        shooter = tracked.shooter,
        shooterType = tracked.shooterType,
        side = tracked.side,
        count = tracked.count,
      }, point)
      local heading
      heading, entry.speed = motionOf(tracked.object)
      entry.heading = trueHeadingOf(point, heading)
      table.insert(weapons, entry)
    end
  end
  return weapons
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Build the zones from the data table, draw the garrisons that were never drawn, spawn them all.
function veafCampaign.initialize()
  veaf.loggers.get(veafCampaign.Id):info("Initializing module")
  veafCampaign.zones, veafCampaign.zoneList, veafCampaign.unitIndex = {}, {}, {}
  veafCampaign.structureIndex, veafCampaign.homecoming, veafCampaign.territoryMarks = {}, {}, {}
  veafCampaign.territorySignature, veafCampaign.frontCache = nil, nil
  veafCampaign.convoys, veafCampaign.pendingAssaults, veafCampaign.assaultPath = {}, {}, nil
  veafCampaign.missionLosses, veafCampaign.lossNames, veafCampaign.lossKillers = {}, {}, {}
  veafCampaign.lossTimes, veafCampaign.convoyVehicleNames = {}, {}
  veafCampaign.weaponsInFlight, veafCampaign.weaponIndex, veafCampaign.missionImpacts = {}, {}, {}
  veafCampaign.weaponSeq, veafCampaign.weaponLoop, veafCampaign.weaponPollFailed = 0, nil, nil
  veafCampaign.nextAttack, veafCampaign.over, veafCampaign.savedParts = {}, nil, {}
  veafCampaign.failures, veafCampaign.remindedAt = {}, {}
  veafCampaign.beatHooks, veafCampaign.selfChecks = {}, {}
  -- the real time this mission run started: the website clears its contact cards when it changes
  -- (FEAT-CAMPAIGN-SITAC-CONTROLLER 16); the spawns of an earlier run are gone with it
  veafCampaign.startedAt, veafCampaign.playerSpawns = veafCampaign.wallClock(), {}
  veafCampaign.builtGroups = nil -- taken at the first dormancy pass
  -- the save's slots are read again by the reload below; a drain of an earlier run is gone with it
  veafCampaign.drain, veafCampaign.slotRanks, veafCampaign.saveSeq, veafCampaign.saveFailureReported = nil, nil, nil, nil
  veafCampaign.realtimeLoop, veafCampaign.realtimeLeaseUntil, veafCampaign.pendingCaptures = nil, nil, {}
  veafCampaign.sceneryDrain, veafCampaign.sceneryRanks, veafCampaign.scenerySeq = nil, nil, nil
  veafCampaign.sceneryDirty, veafCampaign.sceneryFailureReported, veafCampaign.sceneryCovered = nil, nil, nil
  veafCampaign.counters = {
    structuresLost = 0,
    territoryDrawings = 0,
    beats = 0,
    zonesProcessed = 0,
    drawings = 0,
    spawns = 0,
    eventsHandled = 0,
    stateWrites = 0,
    sceneryWrites = 0,
    wakes = 0,
    sleeps = 0,
    reinforcements = 0,
  }
  local data = veafCampaign.data
  if type(data) ~= "table" or type(data.zones) ~= "table" then
    veaf.loggers.get(veafCampaign.Id):warn("no campaign data in this mission; the campaign module does nothing")
    return false
  end
  if veafCasMission and veafCasMission.applyTypeTables then
    -- the garrisons are drawn from the tables the campaign declares, when it declares some
    veafCasMission.applyTypeTables(data.garrison_types)
  end
  if veafCampaign.isPersistent() then
    veafCampaign.loadResult = veafCampaign.loadSave()
    if veafMissionDb and veafMissionDb.addSceneryListener then
      veafMissionDb.addSceneryListener("veafCampaign", function()
        veafCampaign.sceneryDirty = true
      end)
    end
  end
  for _, entry in ipairs(data.zones) do
    local zone = VeafCampaignZone:new(entry)
    -- a zone that cannot be placed stays in the state, untouched, and out of everything else
    zone.placed = zone:resolvePosition()
    veafCampaign.zones[zone.name] = zone
    table.insert(veafCampaign.zoneList, zone)
  end
  veafCampaign.toldOnce = {}
  if veafCampaign.isPersistent() then
    veafCampaign.freezeAirfields()
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    -- the campaign decides who owns its airbases, not DCS's own capture
    veafCampaign.setAirbaseCoalition(zone, veafCampaign.SIDES[zone:getOwner()] or coalition.side.NEUTRAL, false)
    veafCampaign.setObjectiveLogistics(zone, veafCampaign.SIDES[zone:getOwner()] or coalition.side.NEUTRAL, true)
    if zone.placed and veafCampaign.SIDES[zone:getOwner()] then
      if not zone.entry.garrison then
        -- the first mission draws the starting situation for free; later, a zone without a garrison
        -- was taken (in flight or between missions) and its garrison comes out of the reserve
        local reserve = (data.mission or 1) > 1 and veafCampaign.reserveOf(zone:getOwner()) or nil
        zone:drawGarrison(reserve)
      else
        -- a garrison recorded before FEAT-CAMPAIGN-SKYNET 02 holds its SAM in its main group: split here, no redraw
        zone:separateSam()
      end
      if veafCampaign.dormancyEnabled() then
        zone.awake = false -- asleep until a player comes near (ticket 02)
      else
        zone:spawnGarrison()
      end
    end
    -- a factory's and a depot's buildings are always in the world: a static costs no AI (ticket 11)
    if zone.placed and zone:hasStructures() then
      if not zone.entry.structures then
        zone:drawStructures()
      end
      zone:spawnStructures()
    end
  end
  veafEventHandler.addCallback("veafCampaign.onUnitDead", { "S_EVENT_DEAD", "S_EVENT_UNIT_LOST" }, veafCampaign.onUnitDead)
  veafEventHandler.addCallback("veafCampaign.onLossEvent", { "S_EVENT_KILL", "S_EVENT_CRASH" }, veafCampaign.onLossEvent)
  veafEventHandler.addCallback("veafCampaign.onMissionEnd", { "S_EVENT_MISSION_END" }, veafCampaign.onMissionEnd)
  veafEventHandler.addCallback("veafCampaign.onWeaponShot", { "S_EVENT_SHOT" }, veafCampaign.onWeaponShot)
  veafEventHandler.addCallback("veafCampaign.onWeaponHit", { "S_EVENT_HIT" }, veafCampaign.onWeaponHit)
  -- both events, as veafWeather.onPlayerEnterUnit explains: a single-player slot raises only the birth
  veafEventHandler.addCallback("veafCampaign.onPlayerBirth", { "S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT" }, veafCampaign.onPlayerBirth)
  veafEventHandler.addCallback("veafCampaign.onPlayerSpawn", { "S_EVENT_BIRTH", "S_EVENT_PLAYER_ENTER_UNIT" }, veafCampaign.onPlayerSpawn)
  veafCampaign.drawConnections()
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      zone:draw()
    end
  end
  veafCampaign.buildRadioMenu()
  veafCampaign.buildAssaultMenu()
  -- a neutral zone at the start is a target already: the counter-attack leaves after the delay
  for _, zone in ipairs(veafCampaign.zoneList) do
    veafCampaign.planAssaults(zone, timer.getTime())
  end
  -- the first write is due one interval in: at load time the state is the data table itself
  veafCampaign.nextStateWrite = timer.getTime() + veafCampaign.writeInterval()
  -- the persistent campaign's sorties, credits, tasks and intelligence: modules of their own, started here
  -- so that the mission's configuration only ever names CAMPAIGN
  veafCampaign.drawTerritory()
  if veafCampaign.isPersistent() then
    -- logistics first: the others pay their sorties and purchases from what it loaded
    for _, name in ipairs({ "veafCampaignLogistics", "veafCampaignOps", "veafCampaignEconomy", "veafCampaignObjectives" }) do
      local module = _G[name] -- by name: a module left out of the mission is skipped, not the end of the list
      if module and module.initialize then
        local ok, problem = pcall(module.initialize)
        if not ok then
          veaf.loggers.get(veafCampaign.Id):error("a campaign module failed to start: %s", tostring(problem))
        end
      end
    end
  end
  veafCampaign.buildAdminMenu()
  veafCampaign.loopId =
    veafScheduler.scheduleFunction(veafCampaign.beat, nil, timer.getTime() + veafCampaign.BEAT_SECONDS, veafCampaign.BEAT_SECONDS)
  return true
end

veaf.loggers.get(veafCampaign.Id):info(veaf.loggers.get(veafCampaign.Id):getVersionInfo())

veaf.registerModule(veafCampaign.Id, veafCampaign.initialize, { enable = true }, 240)
