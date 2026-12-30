------------------------------------------------------------------
-- VEAF persistent campaign: the AI sorties
-- By Zip (2026)
--
-- Features (FEAT-DYNAMIC-CAMPAIGN tickets 04 and 05):
-- ---------
-- * AI supply helicopters: a side flies one to a neutral zone it borders, which it captures by landing
--   there, or to its most damaged zone, which it reinforces; built on veafAircraftSpawn's `transport`
--   job, the one read in game (R24-R28).
-- * Enemy air: a CAP over the front, as many as the opposition level asks, and CAS or SEAD strikes on
--   the enemy zone with the most to hit; aircraft built from type and payload, no template needed.
-- * Hunter: two fighters scrambled at a player on a kill streak.
-- * Strategic bombers (V1.5, ticket 17): an escorted enemy raid on the players' zones, a raid the players
--   buy in the shop.
-- * In the V1.5, every sortie the AI flies is paid from its side's resources (ticket 12).
--
-- Runs inside veafCampaign's single loop (`veafCampaign.beatHooks`), and only in a persistent campaign.
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------
veafCampaignOps = {}

--- Identifier. All output in DCS.log will start with this.
veafCampaignOps.Id = "CAMPAIGNOPS"

-- trace level, specific to this module
--veafCampaignOps.LogLevel = "trace"
veaf.loggers.new(veafCampaignOps.Id, veafCampaignOps.LogLevel)

--- Seconds a supply helicopter stays on the ground in a friendly zone after its delivery.
veafCampaignOps.UNLOAD_SECONDS = 30

--- How high a strike and a CAP start, in metres above the airfield they leave from.
veafCampaignOps.STRIKE_ALTITUDE = 2500
veafCampaignOps.CAP_ALTITUDE = 6000

--- Speeds, in m/s: a strike's cruise, an interceptor's.
veafCampaignOps.STRIKE_SPEED = 200
veafCampaignOps.INTERCEPT_SPEED = 250

--- Seconds a strike orbits over its target, engaging, before it goes home.
veafCampaignOps.STRIKE_ORBIT_SECONDS = 600

--- How far around its zone a CAP looks for aircraft, in metres: at most, since it stops short of the
--- enemy's air defence (David, 2026-11-16), and at least `CAP_MIN_RADIUS` over its own zone.
veafCampaignOps.CAP_RADIUS = 40000

--- How far an escort bought in the shop patrols around a helicopter it covers, in metres: fighters cannot
--- fly at a helicopter's speed, so they hold a circle over it rather than the DCS `Escort` task.
veafCampaignOps.ESCORT_HELICOPTER_RADIUS = 15000

--- Whether a DCS unit is a helicopter or a ground-attack airplane (A-10, Su-25, AV-8B...): what Foothold's
--- `InvisibleA10` spares. The enemy CAP leaves them alone unless they lose the draw, the Hunter never chases
--- them, and they neither size nor place the enemy CAP (David, 2026-11-16).
--- @param unit table a DCS unit or object
--- @return boolean
function veafCampaignOps.isSpared(unit)
  if not (unit and unit.hasAttribute) then
    return false
  end
  local ok, spared = pcall(function()
    return unit:hasAttribute("Helicopters") or unit:hasAttribute("Battleplanes") or unit:hasAttribute("Battle airplanes")
  end)
  return ok and spared or false
end

--- Whether a player's aircraft counts as a fighter for the enemy CAP: in the air, armed with a radar-guided
--- air-to-air missile (the opposition's `air_to_air` count), and neither a helicopter nor an attack airplane.
--- @param unit table a DCS unit
--- @return boolean
function veafCampaignOps.isFighter(unit)
  if not (unit and unit:isExist() and unit:inAir()) or veafCampaignOps.isSpared(unit) then
    return false
  end
  return not (veafOpposition and veafOpposition.armedForAirToAir) or veafOpposition.armedForAirToAir(unit)
end

--- Whether the enemy CAP engages a target it detected: any airplane but an attack one; a helicopter or an
--- attack airplane on a draw of `air.cap_helicopter_chance`, made once per target and CAP group, so that a
--- spared target is not drawn again at every sweep of the watchdog.
--- @param capGroupName string
--- @param target table the detected DCS unit
--- @return boolean
function veafCampaignOps.capEngages(capGroupName, target)
  if not veafCampaignOps.isSpared(target) then
    return true
  end
  local draws = veafCampaignOps.capDraws[capGroupName]
  if not draws then
    draws = {}
    veafCampaignOps.capDraws[capGroupName] = draws
  end
  local id = target:getID()
  if draws[id] == nil then
    draws[id] = math.random(100) <= veafCampaign.setting("air", "cap_helicopter_chance")
  end
  return draws[id]
end
veafCampaignOps.CAP_MIN_RADIUS = 5000

--- How far beyond its zone's radius a CAP goes for a player, in metres (FEAT-CAMPAIGN-AIR-THREAT 01): its watchdog
--- engages only what its own radar finds inside the radius, 22 km over Hama on 2026-11-28, so that a player at 40 km
--- was never met. How long a commitment holds before it is told again, in seconds, the watchdog resetting a
--- task it did not give; how far from the air defence of the player's side a commitment stays, in metres.
veafCampaignOps.CAP_COMMIT_MARGIN = 30000
veafCampaignOps.CAP_COMMIT_REFRESH = 30
veafCampaignOps.CAP_COMMIT_SAM_MARGIN = 5000

--- A light sweep (FEAT-CAMPAIGN-AIR-THREAT 02) goes for a helicopter or an attack airplane this near a zone of its
--- side, in metres, and looks again every `SWEEP_CHECK_SECONDS`.
veafCampaignOps.SWEEP_RANGE = 50000
veafCampaignOps.SWEEP_CHECK_SECONDS = 60

--- No aeroplane of a side takes off from an airfield a player of the other side flies within this many metres of
--- (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 02): its nearest other field sends it, and none at all when it has no other.
veafCampaignOps.TAKEOFF_CLEAR_RANGE = 10000

--- The stand types a fighter or a strike aircraft may start on: every one but the runway (16) and the
--- helicopter pads (40). Read from `Airbase:getParking()`'s `Term_Type`.
veafCampaignOps.EXCLUDED_STAND_TYPES = { [16] = true, [40] = true }

--- The hardened shelters' `Term_Type`. A fighter takes them first: at Senaki the open stands line the strip
--- to the runway, and groups sharing them deadlock on the taxiway (measured 2026-11-16).
veafCampaignOps.SHELTER_STAND_TYPE = 68

--- The aircraft too large for a shelter: `getParking` gives no stand size, so they are listed. They start
--- on open stands only.
veafCampaignOps.LARGE_AIRCRAFT = {
  ["Tu-22M3"] = true,
  ["Tu-95MS"] = true,
  ["Tu-142"] = true,
  ["Tu-160"] = true,
  ["B-52H"] = true,
  ["B-1B"] = true,
  ["IL-76MD"] = true,
  ["IL-78M"] = true,
  ["A-50"] = true,
  ["KJ-2000"] = true,
  ["E-3A"] = true,
  ["KC-135"] = true,
  ["KC135MPRS"] = true,
  ["KC130"] = true,
  ["C-130"] = true,
  ["C-17A"] = true,
  ["An-26B"] = true,
  ["An-30M"] = true,
}

--- How far beyond the enemy zone's air defence a BARCAP holds, in metres, and the radius it guards.
veafCampaignOps.BARCAP_MARGIN = 15000
veafCampaignOps.BARCAP_RADIUS = 15000

--- The reach assumed for a zone's air defence when none of its missiles can be measured (a sleeping
--- zone), in metres: an estimation, not a measure — a long-range battery, a medium-range one (an SA-11, an SA-6, a
--- Hawk: FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY 02) and the short-range rest.
veafCampaignOps.ASSUMED_LONG_RANGE = 75000
veafCampaignOps.ASSUMED_MEDIUM_RANGE = 40000
veafCampaignOps.ASSUMED_SHORT_RANGE = 20000

--- What each strike role engages.
veafCampaignOps.STRIKE_TARGETS = { cas = { "Ground Units" }, sead = { "Air Defence" } }

--- How high and fast a bomber flies, in metres above its field and m/s.
veafCampaignOps.BOMBER_ALTITUDE = 7000
veafCampaignOps.BOMBER_SPEED = 220

--- What DCS calls an anti-radiation missile (`Weapon.flag.AntiRadarMissile`), for a raid's SEAD's attacks and its
--- *RTB on out of ammo* option (FIX-CAMPAIGN-RAID-EFFECTIVENESS 03).
veafCampaignOps.ARM = 32768

--- How much of its ARMs a raid's SEAD spends on each radar, by how many radars it attacks: all of them in one salvo
--- on a lone radar; shared out on several. Past the table, one missile each.
veafCampaignOps.SEAD_EXPEND = { "All", "Half", "Quarter", "Quarter" }

--- What DCS calls any bomb, for the `Bombing` task's `weaponType` (Moose's `ENUMS.WeaponFlag.AnyBomb`).
veafCampaignOps.ANY_BOMB = 2147485694

--- Where an escort starts from its bomber, in metres: beside, behind and above it.
veafCampaignOps.ESCORT_START_OFFSET = { x = -600, z = 600, alt = 300 }

--- Seconds between two flights of a raid put on the runway, the bomber first (FIX-CAMPAIGN-RAID-EFFECTIVENESS 02).
veafCampaignOps.RAID_STAGGER = 30

--- Seconds after which a raid still out is over, landed or not.
veafCampaignOps.RAID_TIMEOUT = 7200

--- A raid's SEAD and bomber take off, then meet at a hold point before they push (David, 2026-11-16): how near it
--- a flight counts as holding, in metres; how long it holds at most, in seconds, before it goes on alone — a
--- partner lost on the way does not keep it circling for ever; how far beyond it the attack begins, in metres.
--- Not less than a circle's radius: at 200 m/s a flight orbits some 7 km from the point (v^2 / (g tan 30 deg), an
--- estimation), and at 5 km the Tu-22M3 and its SEAD circled 10 minutes over Kutaisi without ever counting as
--- holding (2026-11-16). That they had climbed is told by the altitude, not by this distance.
veafCampaignOps.HOLD_REACHED = 15000
veafCampaignOps.HOLD_SECONDS = 1200
veafCampaignOps.PUSH_DISTANCE = 2000

--- How far back along its axis of approach a bomber flies after the target before it turns home, in metres: going
--- straight home from the target, a Tu-22M3 went on over Kobuleti and was shot down (David, 2026-11-16). Back the
--- way it came, it flies where its SEAD cleared the defences.
veafCampaignOps.EGRESS_DISTANCE = 20000

--- How far toward its target a bomber with no hold flies to climb before it is given its target, in metres, half the
--- way at most. Its bombing on the take-off point, a B-1B flew its whole raid at ~930 m and never climbed
--- (2026-12-08). 50 km at 220 m/s is close to four minutes; a B-1B climbed some 5 800 m in 2 min 20 (2026-12-08).
veafCampaignOps.CLIMB_DISTANCE = 50000

--- The DCS airbases a bomber type is known to taxi on from a runway start, by theatre and type
--- (FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 02). A raid of a type listed for the mission's theatre leaves from the nearest of
--- them in reach, else starts in the air over its field: on
--- 2026-12-10 a B-1B spawned `From Runway` at Hatay never moved (`No path found … width=41.670 m` in `dcs.log`, its
--- wingspan). The B-1B took off from Akrotiri (2026-12-08, `runway-starts-wait-their-turn`) and from Gaziantep (the bought
--- raids of FIX-CAMPAIGN-RAID-EFFECTIVENESS, 2026-12-08); no other field is measured yet. A type not listed leaves
--- from the nearest field, on its runway, and so does every bomber on a theatre not listed: a raid starts in the air
--- only where a field is measured to fail.
veafCampaignOps.BOMBER_RUNWAY_FIELDS = { Syria = { ["B-1B"] = { "Akrotiri", "Gaziantep" } } }

--- How far from its target a field the bomber can taxi on is still chosen, in metres: a quarter of what it flies in
--- `RAID_TIMEOUT`, so that the way there and back takes half of it, the take-off, the climb and a hold the rest.
veafCampaignOps.BOMBER_FIELD_REACH = veafCampaignOps.RAID_TIMEOUT * veafCampaignOps.BOMBER_SPEED / 4

--- How far below its cruise altitude a raid's flight may still be and hold, in metres: a flight still climbing
--- out of its field does not hold (2026-11-16: with the hold over the field, both pushed straight after take-off).
veafCampaignOps.HOLD_ALTITUDE_SLACK = 1000

--- The length of the bomber's carpet, in metres: at 1 km, 33 FAB-250 hit only the town around Ozurgeti's factory
--- (2026-11-16); David wants it tight on the target.
veafCampaignOps.CARPET_LENGTH = 100

--- Metres within which garrison units count as one cluster for a bomber's aim: the carpet falls on the most units it
--- can reach, not on the middle of the zone (an airfield's runway, where no garrison unit stands: Rex, 2026-11-29).
veafCampaignOps.GARRISON_CLUSTER = 300

--- A bomber with guided bombs is given each target of its aim instead of a carpet (FIX-CAMPAIGN-RAID-EFFECTIVENESS 04):
--- one GBU-38 per vehicle; on 2026-12-08 a B-1B released them 26 km out and its eight impacts fell 3 to 68 m from
--- their vehicles. The DCS weapon flag of guided bombs (laser, TV, satellite).
veafCampaignOps.GUIDED_BOMB = 14
--- Bombs per building: two GBU-38 each left two of three factory buildings standing (2026-12-08).
veafCampaignOps.STRUCTURE_BOMBS = "Four"
--- ROE "open fire": its designated targets only. Weapons free, two B-1B bombed a Kub they flew past (2026-12-08).
veafCampaignOps.ROE_OPEN_FIRE = 2
--- How far below its altitude, in metres, a guided bomber may be given its targets. Given them at 873 m just after
--- take-off, with its targets 134 km out, a B-1B spiralled over its field for two minutes to climb (2026-12-08).
veafCampaignOps.GUIDED_ARM_MARGIN = 1000

--- Seconds between two looks at a bomb in flight, and the longest it is followed.
veafCampaignOps.BOMB_TRACK_STEP = 0.5
veafCampaignOps.BOMB_TRACK_MAX = 120

--- Seconds after its last release during which a campaign bomber and its bombs are logged every second
--- (FIX-CAMPAIGN-BOMBER-OWN-BOMB): a B-1B was hit by its own GBU-38 6 s after its first releases (2026-12-08), and
--- what it and its bombs did in between was not recorded.
veafCampaignOps.RELEASE_TRACK_SECONDS = 15
--- The release tracks running, by the bomber's unit name.
veafCampaignOps.releaseTracks = {}
--- Metres: a weapon that ends nearer than this to a campaign target is said to have ended on it.
veafCampaignOps.IMPACT_TARGET_RADIUS = 300
--- Seconds after a weapon ends before the life of the targets around it is read: DCS applies a blast's damage a moment
--- after the end of the weapon, so a read at the instant of the end may show the life from before it.
veafCampaignOps.IMPACT_LIFE_DELAY = 2
--- How many targets one impact line lists; the rest is counted ("… and N more"). A CBU on a garrison has dozens.
veafCampaignOps.IMPACT_LIST_CAP = 12
--- Seconds during which a unit recorded dead still counts as a target of an impact: its death is processed at the
--- blast, before the end of the weapon is seen.
veafCampaignOps.IMPACT_LOSS_WINDOW = 5
--- When each unit or building last died, by its DCS name (tells a unit lost to this bomb from an old wreck).
veafCampaignOps.lastDeath = {}
--- The life of a building when it stands, per type: DCS gives a static's life left (`getLife`) and no initial life.
--- Measured 2026-12-04 (FIX-CAMPAIGN-FACTORY-BUILDINGS ticket 01).
veafCampaignOps.STRUCTURE_LIFE = {
  ["Workshop A"] = 1600,
  ["Tech combine"] = 1000,
  ["Tech hangar A"] = 500,
  ["Warehouse"] = 400,
  ["Fuel tank"] = 5,
  ["Tank"] = 5,
}

--- Seconds during which a flight just spawned counts as up even when DCS does not answer it by name yet
--- (2026-11-16: a CAP spawned on its parking was taken for lost the next beat, and a second one sent and paid).
veafCampaignOps.FLIGHT_GRACE = 60

--- The step at which a line is walked to find where it leaves the enemy's air defence, in metres.
veafCampaignOps.REACH_STEP = 1000

--- Numbers the raids' hold flags; never reset, so that a flag raised for a raid is never another's.
veafCampaignOps.raidSerial = veafCampaignOps.raidSerial or 0

--- The supply helicopters sent, and the flights launched: records the self-check counts.
veafCampaignOps.helicopters = {}
veafCampaignOps.flights = {}

--- What the automatic sorties of each side spent, `{ at, points, pool }`, for their budget per hour (`autoBudgetLeft`).
veafCampaignOps.autoSpent = {}

--- The base each side concentrates its defence on while it is short of air, by side (FEAT-CAMPAIGN-AIR-ECONOMY 05).
veafCampaignOps.concentration = {}

--- The bomber raids: `{ name, escort, sead, side, target, purchased, startedAt, hold, done, outcome }`.
veafCampaignOps.raids = {}

--- When each side sends its next raid.
veafCampaignOps.nextRaid = {}

--- When each side sends its next helicopter, and its next strike.
veafCampaignOps.nextSupply = {}
veafCampaignOps.nextStrike = {}

--- The Hunter's books, by player name: `{ ground, air, groundNeeded, airNeeded, spent }`.
veafCampaignOps.hunted = {}

--- What has happened, for the self-check.
veafCampaignOps.counters = {}

local function logger()
  return veaf.loggers.get(veafCampaignOps.Id)
end

--- The group names this module has given, so that it never gives one twice: DCS may not answer a group just
--- spawned by its name yet, and a second group of the same name replaces the first.
veafCampaignOps.usedNames = {}

--- A group name nobody uses yet.
local function uniqueGroupName(base)
  local name, index = base, 1
  while Group.getByName(name) or veafCampaignOps.usedNames[name] do
    index = index + 1
    name = string.format("%s %d", base, index)
  end
  veafCampaignOps.usedNames[name] = true
  return name
end

--- The campaign groups a death was seen in: a crash, a death or a kill of one of their units (ticket 09).
veafCampaignOps.deaths = {}

--- How a group that no longer exists ended: "destroyed" when a death of one of its units was seen, "gone" otherwise.
--- DCS removes an AI aircraft about 3 minutes after its `ai abort mission`, with no event: the Tu-22M3 of
--- 2026-11-17 aborted on the ground at Taftanaz, vanished, and was logged as a raid "destroyed".
--- @param groupName string
--- @return string
function veafCampaignOps.endOf(groupName)
  return veafCampaignOps.deaths[groupName] and "destroyed" or "gone"
end

--- Whether a group still flies: it exists and has a live unit.
local function liveUnit(groupName)
  local group = Group.getByName(groupName)
  if not (group and group:isExist()) then
    return nil
  end
  for _, unit in ipairs(group:getUnits() or {}) do
    if unit and unit:isExist() and unit:getLife() >= 1 then
      return unit
    end
  end
  return nil
end

local function destroyGroup(groupName)
  local group = Group.getByName(groupName)
  if group then
    pcall(group.destroy, group)
  end
end

local function distance2d(a, b)
  return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Supply helicopters (ticket 04)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Remember how a supply helicopter ended, for the side's memory of what fails (ticket 04): landed in its zone is a
--- success, the zone taken by the other side meanwhile nothing, anything else a failure.
--- @param record table
function veafCampaignOps.rememberHelicopter(record)
  if record.outcome == "delivered" or record.outcome == "captured" then
    veafCampaign.recordSuccess("helicopter", record.side, record.to)
  elseif record.outcome ~= "aborted" then
    veafCampaign.recordFailure("helicopter", record.side, record.from, record.to, tostring(record.outcome))
  end
end

--- Whether a helicopter of that side is already flying to that zone.
local function helicopterUnderway(side, zoneName)
  for _, record in ipairs(veafCampaignOps.helicopters) do
    if record.side == side and record.to == zoneName and not record.done then
      return true
    end
  end
  return false
end

--- How many of a side's supply helicopters are out.
function veafCampaignOps.helicoptersOut(side)
  local count = 0
  for _, record in ipairs(veafCampaignOps.helicopters) do
    if record.side == side and not record.done then
      count = count + 1
    end
  end
  return count
end

--- The seconds a supply helicopter still has to fly to its landing spot: the distance left at its cruise speed, 0 once it has landed;
--- nil when it cannot be told (the helicopter is gone, or the record has no landing spot).
--- @param record table the helicopter's record
--- @return number|nil
function veafCampaignOps.helicopterSecondsLeft(record)
  if record.landedAt then
    return 0
  end
  local unit = liveUnit(record.name)
  if not (unit and record.landing and record.speed and record.speed > 0) then
    return nil
  end
  return math.floor(distance2d(unit:getPoint(), record.landing) / record.speed + 0.5)
end

--- Whether an enemy ground unit stands in a zone: a capture helicopter does not land among them (FEAT-CAMPAIGN-SUPPLY-STAGING 04).
local function enemyOnTheGround(zone, side)
  local enemySide = veafCampaign.SIDES[veafCampaign.enemyOf(side)]
  for _, holder in ipairs(enemySide and zone:groundHolders() or {}) do
    if holder.side == enemySide and not holder.helicopter and not holder.static then
      return true
    end
  end
  return false
end

--- Where a side's helicopter goes: first a neutral zone connected to one of the side's, to capture it;
--- else the side's most damaged zone, to reinforce it. A zone a helicopter of the side already flies to
--- is left out.
--- @param side string
--- @return table|nil the zone
--- @return string|nil "capture" or "resupply"
function veafCampaignOps.supplyTarget(side)
  for _, zone in ipairs(veafCampaign.zoneList) do
    if
      zone.placed
      and zone.entry.owner == "neutral"
      and not helicopterUnderway(side, zone.name)
      and not veafCampaign.givenUp("helicopter", side, zone.name)
      and not enemyOnTheGround(zone, side)
    then
      for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
        if neighbour.entry.owner == side then
          return zone, "capture"
        end
      end
    end
  end
  local worst = veafCampaign.repairTarget(side, function(zone)
    return helicopterUnderway(side, zone.name) or veafCampaign.givenUp("helicopter", side, zone.name)
  end)
  if worst then
    return worst, "resupply"
  end
  return nil
end

--- The enemy zone whose air defence covers a zone's centre, by the reach measured (or remembered from the
--- last time it was awake), cut to `takeoff_threat_range`; nil when none does. An assumed reach does not count:
--- it would ground a side on a guess. What takes off from a field under it is shot down while it climbs
--- (2026-11-16: the whole raid package of Senaki, 38 km from Kobuleti's Patriot, lost within 70 s of the
--- take-off). The cut: the reach DCS gives is the missile's against a high target, and grounded every red
--- field, Sukhumi 120 km away included; an aircraft climbing out is seen much closer (an estimation, to tune).
--- @param side string the zone's side
--- @param zone table
--- @return string|nil the enemy zone's name
function veafCampaignOps.coveringEnemy(side, zone)
  local enemy = veafCampaign.enemyOf(side)
  for _, other in ipairs(veafCampaign.zoneList) do
    if other.placed and other.entry.owner == enemy and other.entry.garrison then
      local reach, measured = veafCampaignOps.threatRange(other)
      reach = math.min(reach, veafCampaign.setting("takeoff_threat_range"))
      if measured and distance2d(zone:getCenter(), other:getCenter()) <= reach then
        return other.name
      end
    end
  end
  return nil
end

--- The fields that kept a flight on the ground, by zone name: the time until which they send no aeroplane.
veafCampaignOps.groundedFields = {}

--- The longest runway of each airfield measured so far, in metres, by airbase name (`runwayLength`).
veafCampaignOps.runwayLengths = {}

--- `Term_Type` of a spawn point on a runway, not a parking stand: DCS puts one at each end of every runway.
local RUNWAY_SPAWN_POINT = 16
--- A spawn point counts as on a runway's centreline within this, in metres…
local SPAWN_AXIS_TOLERANCE = 30
--- …and pairs with one on the other side of the runway's centre when their distances to it differ by less than this.
local SPAWN_PAIR_TOLERANCE = 15

--- A runway's length measured between the spawn points DCS puts at both of its ends, as the build's airfield
--- diagrams measure it (`veaf_build/dcs_data/airfield_diagrams.py`, `_fit_to_spawn_points`).
--- @param runway table a `getRunways()` element: its course and position are its own
--- @param spawns table the field's runway spawn points, `{x, z}`
--- @return number|nil metres; nil when its ends are not found
local function spawnPointLength(runway, spawns)
  if not (runway.course and runway.position) then
    return nil
  end
  local heading = -runway.course
  local alongX, alongZ = math.cos(heading), math.sin(heading)
  local offsets = {}
  for _, spawn in ipairs(spawns) do
    local dx, dz = spawn.x - runway.position.x, spawn.z - runway.position.z
    if math.abs(-dx * alongZ + dz * alongX) <= SPAWN_AXIS_TOLERANCE then
      table.insert(offsets, dx * alongX + dz * alongZ)
    end
  end
  local length = nil
  for _, a in ipairs(offsets) do
    for _, b in ipairs(offsets) do
      if a > 0 and b < 0 and math.abs(a + b) <= SPAWN_PAIR_TOLERANCE then
        length = math.max(length or 0, a - b)
      end
    end
  end
  if not length and #offsets == 2 then
    length = math.abs(offsets[1] - offsets[2])
  end
  return length
end

--- The longest runway of a zone's airfield, in metres; nil when unknown.
--- At a field with several runways, `Airbase:getRunways()` gives element k the length of runway ceil(k / 2), so
--- some runways' lengths are never given (known limitation `getrunways-mixup`: Ben Gurion's 2973 m runway comes
--- out as 2696 m). Each runway is measured between the spawn points at its ends, as the build does; failing
--- them, its own element's length counts.
--- A runway never changes, and `canTakeOffFrom` runs over every zone: measured once per airfield
--- (`veafCampaignOps.runwayLengths`, by airbase name), `getParking` is not called again.
--- @param zone table
--- @return number|nil
function veafCampaignOps.runwayLength(zone)
  local known = zone.entry.airbase and veafCampaignOps.runwayLengths[zone.entry.airbase]
  if known then
    return known
  end
  local airbase = zone.entry.airbase and Airbase.getByName(zone.entry.airbase)
  if not (airbase and airbase.getRunways) then
    return nil
  end
  local ok, runways = pcall(airbase.getRunways, airbase)
  if not ok or type(runways) ~= "table" then
    return nil
  end
  local spawns = {}
  local okParking, parking = pcall(function()
    return airbase.getParking and airbase:getParking()
  end)
  for _, stand in ipairs(okParking and type(parking) == "table" and parking or {}) do
    if stand.Term_Type == RUNWAY_SPAWN_POINT and stand.vTerminalPos then
      table.insert(spawns, { x = stand.vTerminalPos.x, z = stand.vTerminalPos.z })
    end
  end
  local longest = nil
  for k, runway in ipairs(runways) do
    local own = runways[2 * k - 1]
    local length = type(runway) == "table" and spawnPointLength(runway, spawns) or type(own) == "table" and tonumber(own.length)
    if length then
      longest = math.max(longest or 0, length)
    end
  end
  veafCampaignOps.runwayLengths[zone.entry.airbase] = longest
  return longest
end

--- How far from an airfield zone's centre the nearest flying player of the other side is, when within
--- `TAKEOFF_CLEAR_RANGE` of it; nil when none is.
--- @param side string the side whose aeroplanes would take off
--- @param zone table the airfield zone
--- @return number|nil metres
function veafCampaignOps.playerOverhead(side, zone)
  local center, nearest = zone:getCenter(), nil
  for _, unit in ipairs(coalition.getPlayers(veafCampaign.SIDES[veafCampaign.enemyOf(side)]) or {}) do
    if unit:isExist() and unit:inAir() then
      local d = distance2d(center, unit:getPoint())
      if d <= veafCampaignOps.TAKEOFF_CLEAR_RANGE and (not nearest or d < nearest) then
        nearest = d
      end
    end
  end
  return nearest
end

--- Whether the side's aeroplanes may take off from an airfield zone: a runway long enough
--- (`min_runway_length`), no player of the other side flying over it (`TAKEOFF_CLEAR_RANGE`: the MiG-29 that
--- spawned under Rex's nose on 2026-12-12, so another field launches them), no flight kept on the ground there
--- lately (`grounded_seconds`), and no enemy air defence
--- covering it. A SEAD flight takes off all the same: putting that defence out is its job, and what it destroys
--- frees the field for the strikes (David, 2026-11-16). A field refused is logged with its reason.
--- @param side string
--- @param zone table
--- @param role string|nil the flight's role: "sead" ignores the defence
--- @return boolean
function veafCampaignOps.canTakeOffFrom(side, zone, role)
  if not zone.entry.airbase then
    return false
  end
  local key = "takeoff " .. side .. " " .. zone.name
  local grounded = veafCampaignOps.groundedFields[zone.name]
  if grounded and grounded > timer.getTime() then
    veafCampaign.debugOnce(key, "grounded", "DECISION", "nothing of %s takes off from [%s]: a flight stayed on its ground", side, zone.name)
    return false
  end
  local overhead = veafCampaignOps.playerOverhead(side, zone)
  if overhead then
    veafCampaign.debugOnce(
      key,
      "overhead",
      "DECISION",
      "nothing of %s takes off from [%s]: a player of the other side flies %d km from it",
      side,
      zone.name,
      math.floor(overhead / 1000)
    )
    return false
  end
  local length = veafCampaignOps.runwayLength(zone)
  if length and length < veafCampaign.setting("min_runway_length") then
    veafCampaign.debugOnce(
      key,
      "runway",
      "DECISION",
      "nothing of %s takes off from [%s]: its longest runway is %d m",
      side,
      zone.name,
      math.floor(length)
    )
    return false
  end
  local covering = role ~= "sead" and veafCampaignOps.coveringEnemy(side, zone)
  if covering then
    veafCampaign.debugOnce(
      key,
      covering,
      "DECISION",
      "nothing of %s takes off from [%s]: it is under the air defence of [%s]",
      side,
      zone.name,
      covering
    )
    return false
  end
  veafCampaign.forgetTold(key)
  return true
end

--- The side's zone a helicopter leaves from: the nearest to the target, the target itself excepted. With
--- `airfieldsOnly`, the nearest airfield its aircraft may take off from (`canTakeOffFrom`, for `role`).
function veafCampaignOps.nearestOwnZone(side, target, airfieldsOnly, role)
  local best, bestDistance = nil, nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if
      zone.placed
      and zone ~= target
      and zone.entry.owner == side
      and (not airfieldsOnly or veafCampaignOps.canTakeOffFrom(side, zone, role))
    then
      local d = distance2d(zone:getCenter(), target:getCenter())
      if not bestDistance or d < bestDistance then
        best, bestDistance = zone, d
      end
    end
  end
  return best
end

--- How long a supply helicopter has to land: its flight at `veafAircraftSpawn.HELICOPTER_SPEED`, times 1.5, plus 300 s
--- for the start-up and the landing, never less than `helicopter_timeout`. On 2026-11-22 the 20 minutes of the
--- setting took away every Mi-8 sent from Bassel Al-Assad to Jisr al-Shughur, 57 km, some 24 minutes of flight.
--- @param distance number metres from its start to its landing spot
--- @return number seconds
function veafCampaignOps.helicopterTimeout(distance)
  local speed = veafAircraftSpawn and veafAircraftSpawn.HELICOPTER_SPEED or 40
  return math.max(veafCampaign.setting("helicopter_timeout"), distance / speed * 1.5 + 300)
end

--- Send a supply helicopter from the side's nearest zone to the target, with veafAircraftSpawn's
--- `transport` job: a `Land` task on the nearest clearing to the target's centre.
--- @param side string
--- @param target table the zone
--- @param kind string "capture" or "resupply"
--- @return table|nil the helicopter's record
function veafCampaignOps.sendHelicopter(side, target, kind)
  local source = veafCampaignOps.nearestOwnZone(side, target)
  if not source then
    return nil
  end
  local typeName = veafCampaign.setting("helicopter")[side] or veafCampaign.DYNAMIC_DEFAULTS.helicopter[side]
  local center = veafCampaignOps.landingSpot(target)
  local pointName = "CAMPAIGN SUPPLY " .. target.name
  veafNamedPoints.addPoint(pointName, { x = center.x, y = 0, z = center.z })
  local start = source:getCenter()
  start = veaf.findSpawnPoint(start, 600, 30, nil, true) or start
  local name = uniqueGroupName(string.format("%s supply %s", side, target.name))
  local groupData = {
    country = veaf.getCountryForCoalition(veafCampaign.SIDES[side]),
    name = name,
    units = {
      {
        x = start.x,
        y = start.z,
        alt = land.getHeight({ x = start.x, y = start.z }),
        type = typeName,
        name = name .. " #1",
        heading = 0,
        skill = "High",
        payload = veafUnits.aircraftPayload({ typeName = typeName }),
      },
    },
  }
  local spawned = veafAircraftSpawn.spawnHelicopterGroup(groupData, { task = "transport", destination = pointName }, true)
  if not spawned then
    logger():error("the %s supply helicopter for [%s] could not be spawned", side, target.name)
    return nil
  end
  -- no turning home at the first threat: twice on 2026-11-16 a Mi-8 sent from Aleppo to Afrin landed back at Aleppo
  -- three minutes after leaving, and DCS lets an AI aircraft abort its task under a threat unless told otherwise. A
  -- probable cause, not a measured one: the in-game check says (dcs-runtime-traps)
  local group = Group.getByName(spawned)
  if group then
    pcall(function()
      group:getController():setOption(AI.Option.Air.id.REACTION_ON_THREAT, AI.Option.Air.val.REACTION_ON_THREAT.EVADE_FIRE)
    end)
  end
  local distance = distance2d(start, center)
  local record = {
    name = spawned,
    side = side,
    from = source.name,
    to = target.name,
    kind = kind,
    startedAt = timer.getTime(),
    timeout = veafCampaignOps.helicopterTimeout(distance),
    -- what the sitac block's supply list tells (FEAT-CAMPAIGN-SITAC-UNITS 05): the price, the take-off point, the landing spot
    -- and the cruise speed in m/s the timeout assumes
    cost = veafCampaign.unitPrice(typeName),
    start = { x = start.x, z = start.z },
    landing = { x = center.x, z = center.z },
    speed = veafAircraftSpawn.HELICOPTER_SPEED or 40,
  }
  table.insert(veafCampaignOps.helicopters, record)
  veafCampaignOps.counters.helicoptersSent = veafCampaignOps.counters.helicoptersSent + 1
  veafCampaign.keepAwake(target, record.timeout)
  logger():info(
    "%s supply helicopter [%s] leaves [%s] to %s [%s], %d km, timeout %d min",
    side,
    spawned,
    source.name,
    kind,
    target.name,
    math.floor(distance / 1000 + 0.5),
    math.ceil(record.timeout / 60)
  )
  veafCampaign.announce(
    side,
    side,
    veaf.t("campaign.helicopter_sent", veafCampaign.zoneTitle(source.name), veafCampaign.zoneTitle(target.name)),
    15
  )
  -- the other side hears of it at once, to intercept it: a helicopter takes a zone by landing (2026-11-16)
  veafCampaign.announce(
    veafCampaign.enemyOf(side),
    "intel",
    veaf.t("campaign.helicopter_sent_enemy." .. kind, veafCampaign.zoneTitle(source.name), veafCampaign.zoneTitle(target.name)),
    20
  )
  return record
end

--- The share of a zone's radius its helicopters land within: the capture counts a helicopter down within the radius.
veafCampaignOps.LANDING_SEARCH_SHARE = 0.6

--- Where a supply helicopter is sent to land in a zone. An airfield's centre is its field; any other zone is a town or
--- a point, whose centre may stand among buildings: the four Mi-8 sent to Afrin's centre on 2026-11-17 flew the very
--- same 3-minute loop and landed back at Aleppo, while the one sent to Menagh's airfield got there. The nearest clear,
--- flat spot within `LANDING_SEARCH_SHARE` of the radius is asked (`veaf.findSpawnPoint`), else the centre. Said in
--- dcs.log, to check in game.
--- @param zone table
--- @return table a vec3
function veafCampaignOps.landingSpot(zone)
  local center = zone:getCenter()
  if zone.entry.airbase then
    return center
  end
  local search = (zone.entry.radius or 2000) * veafCampaignOps.LANDING_SEARCH_SHARE
  local clearance = veafAircraftSpawn and veafAircraftSpawn.HELICOPTER_LZ_CLEARANCE or 30
  local spot = veaf.findSpawnPoint(center, search, clearance, nil, true)
  if spot then
    logger():info(
      "supply helicopters land in [%s] at x=%d z=%d, %d m from its centre",
      zone.name,
      spot.x,
      spot.z,
      math.floor(distance2d(spot, center))
    )
    return spot
  end
  logger():info("no clear spot for a helicopter within %d m of [%s]'s centre: it is sent to the centre", search, zone.name)
  return center
end

--- How far from its start a bought helicopter may be lost and still give its credits back: one lost before it got
--- away never began its job, as a bought flight that never took off (FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 01). On
--- 2026-12-12 a bought capture UH-1H aborted 5 s after its take-off at Jisr al-Shughur, no shot and no hit seen, and its
--- 250 credits were lost (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 01). One lost farther, to the enemy or not, gives nothing.
veafCampaignOps.HELICOPTER_REFUND_RADIUS = 5000

--- Give a bought helicopter's credits back when it ended without its job and never got farther than
--- `HELICOPTER_REFUND_RADIUS` from its start. The farthest point seen counts, not the last: one that flew out and
--- came back to its start, or was shot down on its way back, gives nothing. A record never seen alive gives nothing
--- either: DCS may not answer a group just spawned by its name yet, and that one may still fly and capture.
local function refundIfLostAtStart(record)
  if not (record.purchase and record.farthest and veafCampaignEconomy and veafCampaignEconomy.refund) then
    return
  end
  if record.outcome == "delivered" or record.outcome == "captured" or record.outcome == "aborted" then
    return
  end
  if record.farthest > veafCampaignOps.HELICOPTER_REFUND_RADIUS then
    return
  end
  veafCampaignEconomy.refund(record.purchase, record.from, "campaign.shop.refund_lost_at_start")
end

--- What DCS still answers of a helicopter the follower takes for lost, for the log: on 2026-12-12 the UH-1H said "gone,
--- the group no longer exists" had its crew bail out 6 s later and crashed 2 minutes later.
local function lostState(record)
  local ok, state = pcall(function()
    local group = Group.getByName(record.name)
    local units = group and group:isExist() and group:getUnits()
    local unit = type(units) == "table" and units[1]
    if not (unit and unit:isExist()) then
      return "no unit of it left in the world"
    end
    local point = unit:getPoint()
    return string.format(
      "unit still in the world, life %s, %s, %d km from its start",
      tostring(unit:getLife()),
      unit:inAir() and "in the air" or "on the ground",
      record.start and math.floor(distance2d(point, record.start) / 1000) or -1
    )
  end)
  return ok and state or "no unit of it left in the world"
end

--- Close a helicopter's record, and take the helicopter away.
local function finish(record, outcome)
  record.done, record.outcome = true, outcome
  destroyGroup(record.name)
  veafCampaignOps.rememberHelicopter(record)
  refundIfLostAtStart(record)
  if outcome == "failed" then
    veafCampaignOps.counters.helicoptersFailed = veafCampaignOps.counters.helicoptersFailed + 1
  end
  logger():info("supply helicopter [%s] to [%s]: %s", record.name, record.to, outcome)
end

--- Follow one helicopter: landed in its zone, it captures (by holding the ground, the capture rule does
--- it) or delivers; destroyed, or still flying after its own timeout (`helicopterTimeout`; `helicopter_timeout` for a
--- record that has none), it has failed.
--- @param record table
--- @param now number the mission time
function veafCampaignOps.followHelicopter(record, now)
  if record.done then
    return
  end
  local target = veafCampaign.zones[record.to]
  if record.unloadUntil then
    if now >= record.unloadUntil then
      finish(record, "delivered")
    end
    return
  end
  local unit = liveUnit(record.name)
  if not unit then
    record.done, record.outcome = true, veafCampaignOps.endOf(record.name)
    veafCampaignOps.counters.helicoptersFailed = veafCampaignOps.counters.helicoptersFailed + 1
    veafCampaignOps.rememberHelicopter(record)
    if record.outcome == "destroyed" then
      logger():info("supply helicopter [%s] to [%s] destroyed: %s", record.name, record.to, lostState(record))
    else
      logger():info("supply helicopter [%s] to [%s] gone, no death of it seen: %s", record.name, record.to, lostState(record))
    end
    refundIfLostAtStart(record)
    return
  end
  if record.start then
    record.farthest = math.max(record.farthest or 0, distance2d(unit:getPoint(), record.start))
  end
  local inAir = unit:inAir()
  local landedHere = not inAir and distance2d(unit:getPoint(), target:getCenter()) <= (target.entry.radius or 2000)
  if inAir then
    record.airborne = true
  elseif record.airborne and not landedHere and not record.landedAt then
    -- down again away from its zone: it turned back, or landed short. Said where, and its place freed at once rather
    -- than after its timeout (2026-11-16: two Mi-8 for Afrin landed back at Aleppo 3 minutes after leaving)
    local source = veafCampaign.zones[record.from]
    logger():info(
      "supply helicopter [%s] for [%s] landed %d km from it, %s km from [%s] it left",
      record.name,
      record.to,
      math.floor(distance2d(unit:getPoint(), target:getCenter()) / 1000),
      source and tostring(math.floor(distance2d(unit:getPoint(), source:getCenter()) / 1000)) or "?",
      record.from
    )
    finish(record, "failed")
    return
  end
  if landedHere and not record.landedAt then
    record.landedAt = now
    veafCampaignOps.counters.helicoptersLanded = veafCampaignOps.counters.helicoptersLanded + 1
    -- the measure the in-game check reads: how far from the zone's centre it put down
    logger():info(
      "supply helicopter [%s] landed %d m from [%s]'s centre",
      record.name,
      math.floor(distance2d(unit:getPoint(), target:getCenter())),
      record.to
    )
  end
  if landedHere and target.entry.owner == record.side then
    if record.kind == "capture" then
      finish(record, "captured") -- consumed by the capture, as Foothold's
    elseif not veafCampaign.canBeSupplied(target, record.side, now) then
      -- under fire or with an enemy on the ground: it waits on the ground and retries at each beat, until its timeout
      -- (FEAT-CAMPAIGN-SUPPLY-STAGING 04)
      if now - record.startedAt >= (record.timeout or veafCampaign.setting("helicopter_timeout")) then
        finish(record, "failed")
      end
    else
      veafCampaign.deliver(target, record.side, "helicopter")
      record.unloadUntil = now + veafCampaignOps.UNLOAD_SECONDS
    end
    return
  end
  if target.entry.owner == veafCampaign.enemyOf(record.side) then
    finish(record, "aborted") -- the other side took the zone first
    return
  end
  if not record.landedAt and now - record.startedAt >= (record.timeout or veafCampaign.setting("helicopter_timeout")) then
    finish(record, "failed")
  end
end

--- Send the helicopters that are due, for every side listed in `supply`.
function veafCampaignOps.dispatchHelicopters(now)
  for _, side in ipairs({ "red", "blue" }) do
    if veafCampaign.sideListed("supply", side) then
      local due = veafCampaignOps.nextSupply[side]
      if due == nil then
        veafCampaignOps.nextSupply[side] = now + veafCampaign.setting("supply_seconds")
      elseif now >= due then
        veafCampaignOps.nextSupply[side] = now + veafCampaign.setting("supply_seconds")
        if veafCampaignOps.helicoptersOut(side) >= veafCampaign.setting("max_helicopters") then
          veafCampaign.debugOnce(
            "helicopter " .. side,
            "full",
            "DECISION",
            "%s sends no supply helicopter: %d already out",
            side,
            veafCampaignOps.helicoptersOut(side)
          )
        else
          local target, kind = veafCampaignOps.supplyTarget(side)
          if not target then
            veafCampaign.debugOnce(
              "helicopter " .. side,
              "none",
              "DECISION",
              "%s sends no supply helicopter: no neutral zone bordered, no damaged zone",
              side
            )
          end
          if target then
            veafCampaign.forgetTold("helicopter " .. side)
            local typeName = veafCampaign.setting("helicopter")[side] or veafCampaign.DYNAMIC_DEFAULTS.helicopter[side]
            veafCampaignOps.paidSortie(side, veafCampaign.unitPrice(typeName), "a supply helicopter", function()
              return veafCampaignOps.sendHelicopter(side, target, kind)
            end, "helicopter")
          end
        end
      end
    end
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Enemy air (ticket 05)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The aircraft a side flies for a role, as the tools resolved it: `{ type, count, payload }`, or nil.
function veafCampaignOps.aircraft(side, role)
  local air = veafCampaign.data.dynamic and veafCampaign.data.dynamic.air
  return air and air[side] and air[side][role]
end

--- What a flight of a side's aircraft for a role costs, in resource points (ticket 12).
function veafCampaignOps.flightPrice(side, role)
  local aircraft = veafCampaignOps.aircraft(side, role)
  return aircraft and aircraft.count * veafCampaign.unitPrice(aircraft.type) or 0
end

--- Fly a sortie of the AI if its side can pay it from its air stock and keep its reserve (ticket 12,
--- FEAT-CAMPAIGN-AIR-ECONOMY: everything the AI flies, aeroplanes and helicopters, is paid from the air stock):
--- `launch` is called only then, and what it sent is paid.
--- @param side string
--- @param price number points
--- @param what string for the log
--- @param launch function returning what was sent, or nil
--- @param kind string|nil what for, for the session's books: `flight` when nil, `helicopter`
--- @return any what `launch` returned, or nil
function veafCampaignOps.paidSortie(side, price, what, launch, kind)
  local stock = veafCampaignLogistics and veafCampaignLogistics.active and veafCampaignLogistics.stock(side, "air")
  local key = "unpaid " .. side .. " " .. what
  if not veafCampaign.canPay(side, price, nil, "air") then
    veafCampaignOps.counters.unpaid = veafCampaignOps.counters.unpaid + 1
    -- said once until it is paid: the refusal is re-examined at every beat (2026-11-16, 50 times in 9 min)
    if veafCampaign.toldOnce[key] == nil then
      logger():info("%s cannot pay %s (%d points): not sent", side, what, price)
    end
    veafCampaign.debugOnce(
      key,
      "unpaid",
      "DECISION",
      "%s does not send %s: costs %d, air stock %s",
      side,
      what,
      price,
      tostring(stock and math.floor(stock))
    )
    return nil
  end
  veafCampaign.forgetTold(key)
  local sent = launch()
  if sent then
    veafCampaign.pay(side, price, "partial", what, kind or "flight", "air")
    veafCampaign.debug(
      "DECISION",
      "%s sends %s [%s] for %d points (air stock was %s)",
      side,
      what,
      tostring(type(sent) == "table" and (sent.name or sent.groupName) or sent),
      price,
      tostring(stock and math.floor(stock))
    )
  else
    veafCampaign.debug("DECISION", "%s could not spawn %s: nothing paid", side, what)
  end
  return sent
end

--- End the raid a grounded bomber belonged to, and take its other flights away with it.
local function endGroundedRaid(bomberName)
  for _, raid in ipairs(veafCampaignOps.raids) do
    if raid.name == bomberName and not raid.done then
      raid.done, raid.outcome = true, "grounded"
      -- one by one: a SEAD still waiting for its zone leaves a nil that `ipairs` would stop at, sparing the BARCAP
      for _, key in ipairs({ "escort", "sead", "barcap" }) do
        if raid[key] then
          destroyGroup(raid[key])
        end
      end
      veafCampaign.debug("FLIGHT", "raid on [%s] ends: grounded", raid.target)
    end
  end
end

--- Take away the flights that never took off: still on the ground `takeoff_timeout` after their spawn, they are
--- destroyed and their field sends no aeroplane for `grounded_seconds` (FIX-CAMPAIGN-SECOND-SERVER-FLIGHT 01: about
--- 880 points of red's stock sat on Taftanaz's strip for an hour). An AI flight's price goes back to its side's
--- stock; the flight a purchase put in the world at once (a raid's bomber, a CAP, a strike) gives the purchase's
--- credits back and ends its raid (FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK 01: a bought B-1B sat on Hatay's ground for good on
--- 2026-12-10, its 600 credits lost). The flights a bought raid sends later (escort, SEAD, BARCAP) carry no purchase:
--- stuck, they are taken away with nothing back, their bomber gone on without them.
--- @param now number the mission time
function veafCampaignOps.followFlights(now)
  for _, flight in ipairs(veafCampaignOps.flights) do
    if flight.onGround and not flight.airborne and not flight.done then
      local unit = liveUnit(flight.name)
      if unit and unit:inAir() then
        flight.airborne = true
      elseif unit and now - (flight.spawnedAt or now) >= veafCampaign.setting("takeoff_timeout") then
        flight.done, flight.outcome = true, "grounded"
        destroyGroup(flight.name)
        veafCampaignOps.groundedFields[flight.origin] = now + veafCampaign.setting("grounded_seconds")
        local refund, currency = 0, "point(s)"
        if flight.purchase then
          refund, currency = veafCampaignEconomy.refund(flight.purchase, flight.origin), "credit(s)"
          endGroundedRaid(flight.name)
        elseif
          (flight.side ~= veafCampaign.playerSide() or flight.fromStock)
          and veafCampaignLogistics
          and veafCampaignLogistics.active
        then
          refund = flight.price or 0
          veafCampaignLogistics.credit(flight.side, refund, "refund", "air")
        end
        veafCampaignOps.counters.grounded = veafCampaignOps.counters.grounded + 1
        logger():info(
          "%s %s flight [%s] never took off from [%s] in %d s: taken away, %d %s back; no aeroplane leaves [%s] for %d s",
          flight.side,
          tostring(flight.role),
          flight.name,
          flight.origin,
          math.floor(now - flight.spawnedAt),
          refund,
          currency,
          flight.origin,
          veafCampaign.setting("grounded_seconds")
        )
      end
    end
  end
end

--- How many of a side's flights fly now, by role or all of them.
function veafCampaignOps.flightsUp(side, role)
  local count = 0
  for _, flight in ipairs(veafCampaignOps.flights) do
    if not flight.done and flight.side == side and (role == nil or flight.role == role) then
      if liveUnit(flight.name) or timer.getTime() - (flight.spawnedAt or -math.huge) < veafCampaignOps.FLIGHT_GRACE then
        count = count + 1
      else
        flight.done = true
      end
    end
  end
  return count
end

--- The side's zones on the front: its zones connected to a zone it does not hold.
function veafCampaignOps.frontZones(side)
  local front = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side then
      for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
        if neighbour.entry.owner ~= side then
          table.insert(front, zone)
          break
        end
      end
    end
  end
  return front
end

--- How many CAP a side keeps up: one per `cap_per_players` the opposition is sized for, at least one,
--- at most `max_flights`. With no opposition level, one.
function veafCampaignOps.wantedCaps()
  local level = veafOpposition and veafOpposition.getLevel and veafOpposition.getLevel()
  if veafOpposition and veafOpposition.isNoAircraft and veafOpposition.isNoAircraft() then
    return 0
  end
  local following = veafOpposition and veafOpposition.follow and veafOpposition.follow ~= veafOpposition.FOLLOW_OFF
  if following and (level or 0) == 0 then
    -- following the players' fighters, and none is up: helicopters and attack airplanes fly unopposed
    return 0
  end
  local wanted = level and math.ceil(level / veafCampaign.setting("air", "cap_per_players")) or 1
  return math.max(1, math.min(wanted, veafCampaign.setting("air", "max_flights")))
end

--- The aircraft of a group that are in the air.
local function airborneUnits(groupName)
  local group = Group.getByName(groupName)
  local units = {}
  for _, unit in ipairs(group and group:isExist() and group:getUnits() or {}) do
    if unit and unit:isExist() and unit:inAir() then
      table.insert(units, unit)
    end
  end
  return units
end

--- The other side's fighters in the air: its players' (`isFighter`) and, for the players' side, the aircraft of the
--- enemy's CAP and sweeps too, which no player flies (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07).
--- @param side string the side they are the enemies of
--- @return table DCS units
function veafCampaignOps.enemyFighters(side)
  local enemy = veafCampaign.enemyOf(side)
  local fighters = {}
  for _, unit in ipairs(coalition.getPlayers(veafCampaign.SIDES[enemy]) or {}) do
    if veafCampaignOps.isFighter(unit) then
      table.insert(fighters, unit)
    end
  end
  if side == veafCampaign.playerSide() then
    for _, flight in ipairs(veafCampaignOps.flights) do
      if flight.side == enemy and (flight.role == "cap" or flight.role == "sweep") and not flight.done then
        for _, unit in ipairs(airborneUnits(flight.name)) do
          table.insert(fighters, unit)
        end
      end
    end
  end
  return fighters
end

--- The front zones a side's CAP may cover, the nearest to the other side's fighters first (helicopters and
--- attack airplanes do not count); in the order of `frontZones` when no fighter is up. A side that concentrates its
--- defence covers its priority base only (FEAT-CAMPAIGN-AIR-ECONOMY 05).
--- @param side string
--- @return table zones
function veafCampaignOps.capZones(side)
  local base = veafCampaignOps.priorityBase(side)
  if base and veafCampaign.zones[base] then
    return { veafCampaign.zones[base] }
  end
  local front = veafCampaignOps.frontZones(side)
  local fighters = {}
  for _, unit in ipairs(veafCampaignOps.enemyFighters(side)) do
    table.insert(fighters, unit:getPoint())
  end
  local distance = {}
  for index, zone in ipairs(front) do
    local best = math.huge
    for _, point in ipairs(fighters) do
      best = math.min(best, distance2d(zone:getCenter(), point))
    end
    distance[zone] = { best, index }
  end
  table.sort(front, function(a, b)
    if distance[a][1] ~= distance[b][1] then
      return distance[a][1] < distance[b][1]
    end
    return distance[a][2] < distance[b][2]
  end)
  return front
end

--- The zone a side's CAP covers: its front zone nearest the other side's fighters, else its first front zone.
function veafCampaignOps.capZone(side)
  return veafCampaignOps.capZones(side)[1]
end

--- How many of a zone's live garrison units count for a strike role: all of them for CAS, the air
--- defence for SEAD.
local function strikeValue(zone, role)
  local value = 0
  for _, group in ipairs(zone.entry.garrison or {}) do
    for _, unit in ipairs(group.units) do
      if unit.alive and (role == "cas" or veafCampaign.reserveCategory(unit.type) == "air_defense") then
        value = value + 1
      end
    end
  end
  return value
end

--- The reach from which a CAS strike keeps out of an air defence, in metres: a medium or long-range SAM (a Hawk,
--- an SA-6), not the guns and short-range missiles a CAS strike is armoured against. On 2026-11-16 a red CAS sent at
--- Hatay, under a Hawk of 40 km, dropped its bombs 20 km short and was shot down: 60 points for nothing.
veafCampaignOps.CAS_AVOIDED_REACH = 15000

--- The zone of the target's side whose measured air defence covers the target with a reach a CAS strike avoids
--- (`CAS_AVOIDED_REACH`), the target's own included; nil when none does. An assumed reach does not count.
--- @param target table the zone
--- @return string|nil the defending zone's name
function veafCampaignOps.defendedBy(target)
  for _, other in ipairs(veafCampaign.zoneList) do
    if other.placed and other.entry.owner == target.entry.owner and other.entry.garrison then
      local reach, measured = veafCampaignOps.threatRange(other)
      if measured and reach >= veafCampaignOps.CAS_AVOIDED_REACH and distance2d(target:getCenter(), other:getCenter()) <= reach then
        return other.name
      end
    end
  end
  return nil
end

--- The enemy zone on the front a strike of that role goes for: the one with the most to hit. A CAS strike leaves out
--- a zone under a medium or long-range air defence (`defendedBy`): a SEAD's job first.
--- @param side string
--- @param role string "cas" or "sead"
--- @return table|nil the zone
--- @return string|nil when nothing was found for a CAS, the defence that kept it off the first zone left out
function veafCampaignOps.strikeTarget(side, role)
  local enemy = veafCampaign.enemyOf(side)
  local best, bestValue, avoided = nil, 0, nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy then
      for _, neighbour in ipairs(veafCampaign.neighbours(zone.name)) do
        if neighbour.entry.owner == side then
          local value = strikeValue(zone, role)
          local defence = role == "cas" and value > bestValue and veafCampaignOps.defendedBy(zone)
          if defence then
            avoided = avoided or string.format("[%s] under the air defence of [%s]", zone.name, defence)
          elseif value > bestValue then
            best, bestValue = zone, value
          end
          break
        end
      end
    end
  end
  return best, not best and avoided or nil
end

--- An orbit at a raid's hold point, until its flag is raised or `HOLD_SECONDS` have passed.
--- @param hold table `{ x, z, flag }`
local function holdTask(hold, altitude, speed)
  return {
    id = "ControlledTask",
    params = {
      task = { id = "Orbit", params = { pattern = "Circle", altitude = altitude, speed = speed } },
      stopCondition = { userFlag = hold.flag, duration = veafCampaignOps.HOLD_SECONDS },
    },
  }
end

--- Where a raid's flight leaves its hold for its target: `PUSH_DISTANCE` beyond the hold, toward the target.
local function pushPoint(hold, target)
  local dx, dz = target.x - hold.x, target.z - hold.z
  local length = math.max(1, math.sqrt(dx * dx + dz * dz))
  local step = math.min(veafCampaignOps.PUSH_DISTANCE, length)
  return { x = hold.x + dx / length * step, z = hold.z + dz / length * step }
end

--- Where a bomber with no hold is given its target: `CLIMB_DISTANCE` from where it starts toward the target, half
--- the way at most.
local function climbPoint(start, target)
  local dx, dz = target.x - start.x, target.z - start.z
  local length = math.sqrt(dx * dx + dz * dz)
  if length == 0 then
    return { x = start.x, z = start.z }
  end
  local step = math.min(veafCampaignOps.CLIMB_DISTANCE, length / 2)
  return { x = start.x + dx / length * step, z = start.z + dz / length * step }
end

--- A strike: start over the home airfield, engage the role's targets in the zone's circle, orbit there
--- for `STRIKE_ORBIT_SECONDS`, then land at home. A raid's SEAD first holds at its hold point until its flag is
--- raised, and engages nothing before it leaves it. Given `radars`, it attacks each with its anti-radiation missiles
--- together (`SEAD_EXPEND`), goes home once they are spent, and does not orbit over the target
--- (FIX-CAMPAIGN-RAID-EFFECTIVENESS 03: with `EngageTargetsInZone` alone, a SEAD fired its HARMs one at a time).
---
--- `params`: `target` (vec3), `radius` (m), `targetTypes`, `airdromeId`, `home` (vec3), `hold` (`{ x, z, flag }`,
--- optional), `radars` (DCS unit ids, optional).
veafAircraftSpawn.roles.campaign_strike = {
  buildRoute = function(context)
    local params, spot = context.params, context.spot
    local speed, altitude = veafCampaignOps.STRIKE_SPEED, params.altitude or spot.y
    local function point(x, z, tasks, extra)
      local wp = {
        x = x,
        y = z,
        alt = altitude,
        alt_type = "BARO",
        type = "Turning Point",
        action = "Turning Point",
        speed = speed,
        speed_locked = true,
        task = { id = "ComboTask", params = { tasks = tasks } },
      }
      for key, value in pairs(extra or {}) do
        wp[key] = value
      end
      return wp
    end
    local engage = {
      {
        id = "EngageTargetsInZone",
        params = {
          point = { x = params.target.x, y = params.target.z },
          zoneRadius = params.radius,
          targetTypes = params.targetTypes,
          priority = 0,
        },
      },
    }
    local salvo = params.radars and #params.radars > 0
    local attacks = {}
    if salvo then
      -- home once the ARMs are spent (`AI.Option.Air.id.RTB_ON_OUT_OF_AMMO`, 10), then one attack per radar
      local expend = veafCampaignOps.SEAD_EXPEND[#params.radars] or "One"
      engage = {
        { id = "WrappedAction", params = { action = { id = "Option", params = { name = 10, value = veafCampaignOps.ARM } } } },
      }
      for _, unitId in ipairs(params.radars) do
        table.insert(attacks, {
          id = "AttackUnit",
          params = {
            unitId = unitId,
            weaponType = veafCampaignOps.ARM,
            expend = expend,
            groupAttack = true,
            attackQtyLimit = false,
            attackQty = 1,
          },
        })
      end
    end
    -- open fire (ROE 2), not weapons free (0): weapons free, a red CAS Su-25 shot the AWACS down with the R-60M of
    -- its loadout (2026-11-22); open fire, the AI attacks only the targets its tasks name
    local roe = { id = "WrappedAction", params = { action = { id = "Option", params = { name = 0, value = 2 } } } }
    local orbit = {
      id = "ControlledTask",
      params = {
        task = { id = "Orbit", params = { pattern = "Circle", altitude = altitude, speed = speed } },
        stopCondition = { duration = veafCampaignOps.STRIKE_ORBIT_SECONDS },
      },
    }
    local route
    if params.hold then
      local push = pushPoint(params.hold, params.target)
      -- its targets from the start, weapons held until the push: given only at the push point, a SEAD flew over
      -- Kobuleti without a shot, where sent straight, with its targets from the start, it had fired (2026-11-16)
      local hold = { id = "WrappedAction", params = { action = { id = "Option", params = { name = 0, value = 4 } } } }
      local first = { hold }
      for _, task in ipairs(engage) do
        table.insert(first, task)
      end
      -- its attacks at the push, after open fire: a main task, not an en-route one, given at the first point under
      -- weapons held, a SEAD dropped them there and flew past its radars without a shot (2026-12-08)
      local pushTasks = { roe }
      for _, task in ipairs(attacks) do
        table.insert(pushTasks, task)
      end
      route = {
        point(spot.x, spot.z, first),
        point(params.hold.x, params.hold.z, { holdTask(params.hold, altitude, speed) }),
        point(push.x, push.z, pushTasks),
      }
    else
      local first = { roe }
      for _, task in ipairs(engage) do
        table.insert(first, task)
      end
      for _, task in ipairs(attacks) do
        table.insert(first, task)
      end
      route = { point(spot.x, spot.z, first) }
    end
    if not salvo then
      table.insert(route, point(params.target.x, params.target.z, { orbit }))
    end
    if context.takeoffPoint then
      -- started on the ground: the take-off point first, carrying the tasks the first point had
      local takeoff = veaf.deepCopy(context.takeoffPoint)
      takeoff.task = route[1].task
      route[1] = takeoff
    end
    local home = point(params.home.x, params.home.z, {}, { type = "Land", action = "Landing", airdromeId = params.airdromeId })
    table.insert(route, home)
    for _, wp in ipairs(route) do
      for index, task in ipairs(wp.task.params.tasks) do
        task.number, task.enabled, task.auto = index, true, false
      end
    end
    return route, { task = params.task }
  end,
  afterSpawn = function() end,
}

--- An interception: start over the airfield and attack one group (the Hunter).
---
--- `params`: `groupId`, `target` (vec3).
veafAircraftSpawn.roles.campaign_intercept = {
  buildRoute = function(context)
    local params, spot = context.params, context.spot
    local altitude = params.altitude or spot.y
    local tasks = {
      { id = "WrappedAction", params = { action = { id = "Option", params = { name = 0, value = 0 } } } },
      { id = "AttackGroup", params = { groupId = params.groupId } },
    }
    for index, task in ipairs(tasks) do
      task.number, task.enabled, task.auto = index, true, false
    end
    local function point(x, z, pointTasks)
      return {
        x = x,
        y = z,
        alt = altitude,
        alt_type = "BARO",
        type = "Turning Point",
        action = "Turning Point",
        speed = veafCampaignOps.INTERCEPT_SPEED,
        speed_locked = true,
        task = { id = "ComboTask", params = { tasks = pointTasks } },
      }
    end
    local route = { point(spot.x, spot.z, tasks), point(params.target.x, params.target.z, {}) }
    if context.takeoffPoint then
      local takeoff = veaf.deepCopy(context.takeoffPoint)
      takeoff.task = route[1].task
      route[1] = takeoff
    end
    return route, { task = "CAP" }
  end,
  afterSpawn = function() end,
}

--- Where a flight of `count` aircraft starts on an airfield: hot on free stands when there are enough,
--- else on the runway. The take-off waypoint and one position per aircraft.
---
--- Free stands are the ones `Airbase:getParking()` reports with no aircraft on them (`TO_AC`), runway and
--- helicopter pads left out. Seating an aircraft by its stand's `Term_Index` is what the scripting API
--- offers, and DCS honours it (measured 2026-11-16). Shelters come first, open stands after; a large
--- aircraft (`LARGE_AIRCRAFT`) takes open stands only.
--- @param airbase table the DCS airbase
--- @param count number
--- @param aircraftType string|nil the DCS type of the flight
--- @param forceRunway boolean|nil true to start on the runway whatever the stands: a raid's flights, which taxied for
--- minutes from the parking (FIX-CAMPAIGN-RAID-EFFECTIVENESS 02)
--- @return table|nil the take-off waypoint (mission-table `x`, `y`)
--- @return table the positions: `{ x, z, parking }`
function veafCampaignOps.takeoffFrom(airbase, count, aircraftType, forceRunway)
  local center = airbase:getPoint()
  local large = veafCampaignOps.LARGE_AIRCRAFT[aircraftType or ""]
  local shelter = veafCampaignOps.SHELTER_STAND_TYPE
  local stands = {}
  for _, spot in pairs(airbase:getParking() or {}) do
    local usable = not spot.TO_AC and not veafCampaignOps.EXCLUDED_STAND_TYPES[spot.Term_Type] and spot.vTerminalPos
    if usable and not (large and spot.Term_Type == shelter) then
      table.insert(stands, spot)
    end
  end
  table.sort(stands, function(a, b)
    local aShelter, bShelter = a.Term_Type == shelter, b.Term_Type == shelter
    if aShelter ~= bShelter then
      return aShelter
    end
    return (a.Term_Index or 0) < (b.Term_Index or 0)
  end)
  local point = {
    x = center.x,
    y = center.z,
    alt = land.getHeight({ x = center.x, y = center.z }),
    alt_type = "BARO",
    speed = 0,
    airdromeId = airbase:getID(),
    task = { id = "ComboTask", params = { tasks = {} } },
  }
  local positions = {}
  if #stands >= count and not forceRunway then
    point.type, point.action = "TakeOffParkingHot", "From Parking Area Hot"
    for index = 1, count do
      local stand = stands[index]
      table.insert(positions, { x = stand.vTerminalPos.x, z = stand.vTerminalPos.z, parking = stand.Term_Index })
    end
  else
    point.type, point.action = "TakeOff", "From Runway"
    for index = 1, count do
      table.insert(positions, { x = center.x - 50 * (index - 1), z = center.z })
    end
  end
  return point, positions
end

--- Spawn a flight of the side's aircraft for a role, taking off from an airfield zone, with a role of
--- veafAircraftSpawn. It starts hot on the field's free stands, or on its runway when they are taken:
--- an air start over the field is kept only for a zone whose airbase DCS does not know.
--- @param side string
--- @param aircraftRole string "cap", "cas" or "sead": which declared aircraft
--- @param origin table the airfield zone it leaves from
--- @param roleName string the veafAircraftSpawn role
--- @param params table the role's parameters; `runway` true starts it on the runway whatever the stands
--- @param altitude number the altitude it flies its job at, metres above the field
--- @param airStart boolean|nil true to start in the air over the field, as a raid does
--- @return string|nil the group's name
function veafCampaignOps.spawnFlight(side, aircraftRole, origin, roleName, params, altitude, airStart)
  local aircraft = veafCampaignOps.aircraft(side, aircraftRole)
  if not aircraft then
    logger():warn("no %s aircraft declared for %s", aircraftRole, side)
    return nil
  end
  local center = origin:getCenter()
  local cruise = land.getHeight({ x = center.x, y = center.z }) + altitude
  params.altitude = params.altitude or cruise
  local airbase = origin.entry.airbase and Airbase.getByName(origin.entry.airbase)
  local takeoff, positions = nil, {}
  if airbase and airbase.getParking and not airStart then
    takeoff, positions = veafCampaignOps.takeoffFrom(airbase, aircraft.count, aircraft.type, params.runway)
    -- one runway start at a time: every flight sent from Taftanaz on 2026-11-17 spawned onto the ones before it
    if takeoff.action == "From Runway" then
      for _, flight in ipairs(veafCampaignOps.flights) do
        local samePackage = params.package ~= nil and flight.package == params.package
        if
          flight.origin == origin.name
          and flight.runway
          and not samePackage
          and not flight.done
          and not flight.airborne
          and liveUnit(flight.name)
        then
          logger():info("no %s %s flight from [%s]: [%s] still stands on its runway", side, aircraftRole, origin.name, flight.name)
          return nil
        end
      end
    end
    params.takeoffPoint = takeoff
  end
  local name = uniqueGroupName(string.format("%s %s %s", side, aircraftRole, origin.name))
  local units = {}
  local offset = params.startOffset or { x = 0, z = 0, alt = 0 }
  for index = 1, aircraft.count do
    local position = positions[index] or { x = center.x - 150 * (index - 1) + offset.x, z = center.z - 150 * (index - 1) + offset.z }
    table.insert(units, {
      x = position.x,
      y = position.z,
      alt = takeoff and land.getHeight({ x = position.x, y = position.z }) or cruise + offset.alt,
      parking = position.parking,
      type = aircraft.type,
      name = string.format("%s #%d", name, index),
      heading = 0,
      skill = veafCampaign.setting("air", "skill"),
      payload = veaf.deepCopy(aircraft.payload),
    })
  end
  local groupData = { country = veaf.getCountryForCoalition(veafCampaign.SIDES[side]), name = name, units = units }
  local spawned = veafAircraftSpawn.spawnAirplaneGroup(groupData, roleName, params)
  if spawned then
    local aim = params.target or (params.zone and { x = params.zone.x, z = params.zone.y })
    table.insert(veafCampaignOps.flights, {
      name = spawned,
      side = side,
      role = aircraftRole,
      origin = origin.name,
      aim = aim,
      spawnedAt = timer.getTime(),
      typeName = aircraft.type,
      onGround = takeoff ~= nil,
      package = params.package,
      zone = params.zone and { x = params.zone.x, z = params.zone.y, radius = params.zone.radius },
      runway = takeoff ~= nil and takeoff.action == "From Runway",
      price = veafCampaignOps.flightPrice(side, aircraftRole),
    })
    veafCampaignOps.counters.flights = veafCampaignOps.counters.flights + 1
    logger():info("%s %s flight [%s] leaves [%s] (%s)", side, aircraftRole, spawned, origin.name, takeoff and takeoff.action or "air start")
  else
    logger():error("the %s %s flight from [%s] could not be spawned", side, aircraftRole, origin.name)
  end
  return spawned
end

--- How far a zone's air defence reaches, in metres: the longest maximum range of the missiles its live
--- units carry, read from DCS (`getAmmo`, `rangeMaxAltMax`), and remembered in the zone's entry (saved with
--- the campaign). A sleeping zone has no live unit to ask: its reach is then the one remembered, else assumed,
--- the long-range figure when its class has a long-range battery, the medium-range one when it has a medium-range one.
--- @param zone table
--- @return number metres
--- @return boolean true when measured, false when assumed
function veafCampaignOps.threatRange(zone)
  local reach, measured, present = 0, false, false
  for _, group in ipairs(zone.entry.garrison or {}) do
    for unitIndex, record in ipairs(group.units) do
      local unit = record.alive and Unit.getByName(veafCampaign.unitName(group, unitIndex))
      present = present or unit ~= nil
      if unit and unit.getAmmo then
        local ok, ammo = pcall(unit.getAmmo, unit)
        for _, item in ipairs(ok and type(ammo) == "table" and ammo or {}) do
          local desc = item.desc
          if desc and desc.category == Weapon.Category.MISSILE and desc.rangeMaxAltMax then
            measured = true
            reach = math.max(reach, desc.rangeMaxAltMax)
          end
        end
      end
    end
  end
  if measured then
    zone.entry.reach = reach
    return reach, true
  end
  if present then
    -- awake, and no missile left: its launchers are gone, what was remembered no longer holds
    zone.entry.reach = nil
  elseif zone.entry.reach then
    return zone.entry.reach, true
  end
  local size = zone.entry.size or {}
  if size.long_range_sam then
    return veafCampaignOps.ASSUMED_LONG_RANGE, false
  end
  return size.medium_range_sam and veafCampaignOps.ASSUMED_MEDIUM_RANGE or veafCampaignOps.ASSUMED_SHORT_RANGE, false
end

--- The point of a line, from an enemy zone toward a side's airfield, nearest the enemy zone that is out of every
--- enemy zone's air defence by `clearance` — not only the zone's own (2026-11-16: a BARCAP held out of its target's
--- reach was shot down by the Patriot of the zone next to it). The airfield's end when no point of the line is.
--- @param side string the side flying there
--- @param from table the enemy zone's centre (vec3)
--- @param to table the airfield's centre (vec3)
--- @param clearance number metres beyond the reach
--- @return table the point `{ x, z }`
--- @return number its distance from `from`, metres
function veafCampaignOps.edgeOfReach(side, from, to, clearance)
  local enemy = veafCampaign.enemyOf(side)
  local threats = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy and zone.entry.garrison then
      table.insert(threats, { center = zone:getCenter(), reach = veafCampaignOps.threatRange(zone) + clearance })
    end
  end
  local length = distance2d(from, to)
  local ux, uz = 0, 0
  if length > 0 then
    ux, uz = (to.x - from.x) / length, (to.z - from.z) / length
  end
  local d = 0
  while d < length do
    local point = { x = from.x + ux * d, z = from.z + uz * d }
    local clear = true
    for _, threat in ipairs(threats) do
      if distance2d(point, threat.center) < threat.reach then
        clear = false
        break
      end
    end
    if clear then
      return point, d
    end
    d = d + veafCampaignOps.REACH_STEP
  end
  return { x = to.x, z = to.z }, length
end

--- Where a BARCAP on an enemy zone holds: on the line from the zone to the side's nearest airfield zone, out of
--- every enemy air defence by `BARCAP_MARGIN`, its guarded circle included; over its own airfield when no point
--- of the line is.
--- @param side string the side flying it
--- @param zone table the enemy zone
--- @return table|nil the guarded zone `{ x, y = easting, radius }`
--- @return table|nil the airfield zone it leaves from
--- @return number the distance from the enemy zone's centre, metres
--- @return number the enemy zone's air defence reach, metres
--- @return boolean whether that reach was measured
function veafCampaignOps.barcapStation(side, zone)
  local origin = veafCampaignOps.nearestOwnZone(side, zone, true)
  if not origin then
    return nil
  end
  local reach, measured = veafCampaignOps.threatRange(zone)
  local point, distance =
    veafCampaignOps.edgeOfReach(side, zone:getCenter(), origin:getCenter(), veafCampaignOps.BARCAP_MARGIN + veafCampaignOps.BARCAP_RADIUS)
  local station = { x = point.x, y = point.z, radius = veafCampaignOps.BARCAP_RADIUS }
  return station, origin, distance, reach, measured
end

--- The automatic CAP of the players' side now in the air (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07): not the ones the
--- players bought.
--- @param side string
--- @return number
function veafCampaignOps.friendlyCapsUp(side)
  veafCampaignOps.flightsUp(side, "cap") -- marks the ended ones done
  local count = 0
  for _, flight in ipairs(veafCampaignOps.flights) do
    if flight.auto and flight.side == side and not flight.done then
      count = count + 1
    end
  end
  return count
end

--- How many automatic CAP the players' side keeps up: one while an enemy fighter flies, none when it is not listed in
--- `cap` (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07). One at a time, as the PRD's constraint on every automatic sortie asks.
--- @param side string the players' side
--- @return number
function veafCampaignOps.wantedFriendlyCaps(side)
  if not veafCampaign.sideListed("cap", side) then
    return 0
  end
  return #veafCampaignOps.enemyFighters(side) > 0 and 1 or 0
end

--- Judge the automatic CAP that ended (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12, constraint on every automatic sortie): one
--- that shot something down clears its zone's failures; one destroyed, or never off the ground, with no kill, is a
--- failure (`veafCampaign.recordFailure`), and two in a row give its zone up for `route_failure_seconds`. One gone home
--- with no loss counts for nothing.
--- @param side string
function veafCampaignOps.reviewFriendlyCaps(side)
  for _, flight in ipairs(veafCampaignOps.flights) do
    if flight.auto and flight.side == side and flight.done and not flight.reviewed then
      flight.reviewed = true
      if (flight.kills or 0) > 0 then
        veafCampaign.recordSuccess("cap", side, flight.capZone)
      elseif veafCampaignOps.deaths[flight.name] or flight.outcome == "grounded" then
        veafCampaign.recordFailure("cap", side, flight.origin, flight.capZone, flight.outcome or "lost with no kill")
      end
    end
  end
end

--- What a side's automatic sorties may still spend this hour, in points (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12, a budget
--- per hour): `resources.auto_share` percent of one of its stocks as it stood before the past hour's sorties and of an hour
--- of its production, less what they spent. Unbounded when nothing counts the stock. The hour of production counts since
--- FEAT-CAMPAIGN-AIR-ECONOMY: the air stock stays under its ceiling, and a quarter of it alone did not pay one CAP.
--- @param side string
--- @param now number the mission time
--- @param pool string "air" or "ground"
--- @return number points
function veafCampaignOps.autoBudgetLeft(side, now, pool)
  if not (veafCampaignLogistics and veafCampaignLogistics.active) then
    return math.huge
  end
  local spent, kept = 0, {}
  for _, entry in ipairs(veafCampaignOps.autoSpent[side] or {}) do
    if now - entry.at < 3600 then
      table.insert(kept, entry)
      if entry.pool == pool then
        spent = spent + entry.points
      end
    end
  end
  veafCampaignOps.autoSpent[side] = kept
  local share = veafCampaign.setting("resources", "auto_share") / 100
  local hour = veafCampaignLogistics.productionPerHour(side, pool)
  return share * (veafCampaignLogistics.stock(side, pool) + spent + hour) - spent
end

--- Book what an automatic sortie of a side cost against its hour's budget.
--- @param side string
--- @param points number
--- @param pool string "air" or "ground"
--- @param now number the mission time
function veafCampaignOps.bookAuto(side, points, pool, now)
  veafCampaignOps.autoSpent[side] = veafCampaignOps.autoSpent[side] or {}
  table.insert(veafCampaignOps.autoSpent[side], { at = now, points = points, pool = pool })
end

--- The base a side concentrates its defence on, while it does (FEAT-CAMPAIGN-AIR-ECONOMY 05), or nil.
--- @param side string
--- @return string|nil the zone's name
function veafCampaignOps.priorityBase(side)
  return veafCampaignOps.concentration and veafCampaignOps.concentration[side] or nil
end

--- How far a zone stands from the front: the distance to the nearest zone the side does not hold.
local function distanceToFront(side, zone)
  local best = math.huge
  for _, other in ipairs(veafCampaign.zoneList) do
    if other.placed and other.entry.owner ~= side and other.entry.owner ~= "neutral" then
      best = math.min(best, distance2d(zone:getCenter(), other:getCenter()))
    end
  end
  return best
end

--- The base a side short of air concentrates on: its airbase with the most air production left, the one nearest the
--- front on a tie (FEAT-CAMPAIGN-AIR-ECONOMY 05, a rule with no setting, so that a player can read it on the SITAC).
--- @param side string
--- @return table|nil the zone
function veafCampaignOps.choosePriorityBase(side)
  local best, bestMade, bestDistance
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone.entry.airbase then
      local made = veafCampaignLogistics.zoneProductionPerHour(side, zone, "air")
      local distance = distanceToFront(side, zone)
      if not best or made > bestMade or (made == bestMade and distance < bestDistance) then
        best, bestMade, bestDistance = zone, made, distance
      end
    end
  end
  return best
end

--- How many CAP a side keeps up, for the concentration: the enemy's sized on the players, the players' side's
--- automatic one; at least one, so that a side short of air does not leave its concentration while nobody flies.
--- The air ceiling holds them too, or a side could never leave its concentration.
function veafCampaignOps.capsToPay(side)
  local wanted = side == veafCampaign.playerSide() and veafCampaignOps.wantedFriendlyCaps(side) or veafCampaignOps.wantedCaps()
  return math.max(1, wanted)
end

--- Decide whether a side concentrates its defence (FEAT-CAMPAIGN-AIR-ECONOMY 05): it starts when the CAP it keeps up
--- cost more than what its air stock can pay — above `resources.reserve`, which a sortie keeps — and
--- `air.concentrate_horizon_minutes` of its air production, and stops when its air stock alone pays them above the
--- reserve — the gap between the two keeps it from flickering. The reserve counts since ticket 07's simulation: a sortie
--- never takes the stock under it, so a rule on the bare stock almost never started. Its priority base
--- stays the same while it lasts, unless the side loses it. Said in dcs.log, `[CAMPAIGN DECISION]`, when it changes.
--- @param side string
--- @return string|nil the priority base's name while it concentrates
function veafCampaignOps.reviewConcentration(side)
  veafCampaignOps.concentration = veafCampaignOps.concentration or {}
  if not (veafCampaignLogistics and veafCampaignLogistics.active) then
    veafCampaignOps.concentration[side] = nil
    return nil
  end
  local price = veafCampaignOps.capsToPay(side) * veafCampaignOps.flightPrice(side, "cap")
  local stock = veafCampaignLogistics.stock(side, "air")
  local perHour = veafCampaignLogistics.productionPerHour(side, "air")
  local horizon = veafCampaign.sideSetting("air", "concentrate_horizon_minutes", side) * perHour / 60
  local current = veafCampaignOps.concentration[side]
  local held = current and veafCampaign.zones[current] and veafCampaign.zones[current].entry.owner == side
  local short
  if current then
    short = stock < price + veafCampaign.setting("resources", "reserve")
  else
    short = price > stock - veafCampaign.setting("resources", "reserve") + horizon
  end
  local base = nil
  if short then
    base = held and current or nil
    if not base then
      local chosen = veafCampaignOps.choosePriorityBase(side)
      base = chosen and chosen.name or nil
    end
  end
  if base ~= current then
    if base then
      logger():info(
        "[CAMPAIGN DECISION] %s concentrates its defence on [%s]: its CAP cost %d, its air stock is %d and it makes %d an hour",
        side,
        base,
        price,
        math.floor(stock),
        math.floor(perHour)
      )
    else
      logger():info(
        "[CAMPAIGN DECISION] %s no longer concentrates its defence%s: its CAP cost %d, its air stock is %d",
        side,
        current and (" on [" .. current .. "]") or "",
        price,
        math.floor(stock)
      )
    end
  end
  veafCampaignOps.concentration[side] = base
  return base
end

--- Keep a side's CAP up, over the front zone nearest the other side's fighters: the enemy's, sized on the players; the
--- players' side's when `cap` lists it, one while an enemy fighter flies, paid from its stock within its budget per hour
--- (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07).
function veafCampaignOps.maintainCaps(side)
  local friendly = side == veafCampaign.playerSide()
  local missing
  if friendly then
    missing = veafCampaignOps.wantedFriendlyCaps(side) - veafCampaignOps.friendlyCapsUp(side)
    veafCampaignOps.reviewFriendlyCaps(side)
  else
    missing = veafCampaignOps.wantedCaps() - veafCampaignOps.flightsUp(side, "cap")
  end
  if missing <= 0 or veafCampaignOps.flightsUp(side) >= veafCampaign.setting("air", "max_flights") then
    return
  end
  -- the front zone nearest the fighters whose circle stays out of the enemy's SAMs: the nearest one alone
  -- grounded the CAP for a whole evening (2026-11-16, Syria: Idlib under Hatay's Hawk, Taftanaz never tried)
  local zone, origin, radius, limit, refused
  for _, candidate in ipairs(veafCampaignOps.capZones(side)) do
    local candidateOrigin = veafCampaignOps.nearestOwnZone(side, candidate, true)
    if candidate.entry.airbase and veafCampaignOps.canTakeOffFrom(side, candidate) then
      candidateOrigin = candidate
    end
    local candidateRadius, candidateLimit, squeezed = veafCampaignOps.capRadius(side, candidate)
    local givenUp = friendly and veafCampaign.givenUp("cap", side, candidate.name)
    if candidateOrigin and not squeezed and not givenUp then
      zone, origin, radius, limit = candidate, candidateOrigin, candidateRadius, candidateLimit
      break
    end
    refused = refused or { candidate.name, candidateLimit }
  end
  if not zone then
    -- even its smallest circle is under the enemy's SAMs everywhere: it would only feed them (2026-11-16: a CAP
    -- over Senaki, in the Patriot's reach, shot down 35 s after take-off, sent again, shot down again)
    local reason = refused
        and string.format(
          "%s sends no CAP: even %d km over every front zone is under the enemy's air defence, or has no airfield (first: [%s], under [%s])",
          side,
          veafCampaignOps.CAP_MIN_RADIUS / 1000,
          refused[1],
          tostring(refused[2])
        )
      or string.format("%s sends no CAP: no front zone, or no airfield to leave from", side)
    -- said once, not every beat (2026-11-16: the same line every 10 s filled the log)
    if veafCampaignOps.lastCapRefusal[side] ~= reason then
      veafCampaignOps.lastCapRefusal[side] = reason
      veafCampaign.debug("DECISION", "%s", reason)
    end
    return
  end
  veafCampaignOps.lastCapRefusal[side] = nil
  local center = zone:getCenter()
  veafCampaign.debugOnce(
    "cap " .. side,
    zone.name .. " " .. origin.name .. " " .. math.floor(radius / 1000),
    "DECISION",
    "%s CAP over [%s] from [%s], radius %d km%s",
    side,
    zone.name,
    origin.name,
    math.floor(radius / 1000),
    limit and (", short of the air defence of [" .. limit .. "]") or ""
  )
  local price = veafCampaignOps.flightPrice(side, "cap")
  local now = timer.getTime()
  if friendly then
    local left = veafCampaignOps.autoBudgetLeft(side, now, "air")
    if price > left then
      local key = "budget cap " .. side
      if veafCampaign.toldOnce[key] == nil then
        veafCampaign.toldOnce[key] = true
        logger():info(
          "%s sends no CAP: its automatic sorties spent their %d%% of the stock this hour (%d points left, a CAP costs %d)",
          side,
          veafCampaign.setting("resources", "auto_share"),
          math.max(0, math.floor(left)),
          price
        )
      end
      return
    end
    veafCampaign.forgetTold("budget cap " .. side)
  end
  local sent = veafCampaignOps.paidSortie(side, price, "a CAP", function()
    local spawned = veafCampaignOps.spawnFlight(
      side,
      "cap",
      origin,
      "zone_defense",
      { zone = { x = center.x, y = center.z, radius = radius } },
      veafCampaignOps.CAP_ALTITUDE
    )
    if spawned and veafSpawn and veafSpawn.capTargetFilters then
      veafSpawn.capTargetFilters[spawned] = function(target)
        return veafCampaignOps.capEngages(spawned, target)
      end
    end
    return spawned
  end)
  if sent then
    veafCampaign.forgetTold("cap " .. side) -- the next CAP is news again
    if friendly then
      veafCampaignOps.friendlyCapSent(side, sent, zone, origin, radius, price, now)
    end
  end
end

--- Mark the automatic CAP of the players' side just sent, book its price against the hour's budget and tell the
--- players where it holds (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07).
--- @param side string
--- @param name string the group's name
--- @param zone table the zone it covers
--- @param origin table the airfield zone it left
--- @param radius number metres
--- @param price number points
--- @param now number the mission time
function veafCampaignOps.friendlyCapSent(side, name, zone, origin, radius, price, now)
  local flight = veafCampaignOps.flightOf(name)
  if flight then
    flight.auto, flight.fromStock, flight.capZone = true, true, zone.name
  end
  veafCampaignOps.bookAuto(side, price, "air", now)
  local aircraft = veafCampaignOps.aircraft(side, "cap")
  veafCampaign.announce(
    side,
    side,
    veaf.t(
      "campaign.friendly_cap",
      aircraft.count,
      aircraft.type,
      veafCampaign.zoneLabel(origin.name),
      veafCampaign.zoneLabel(zone.name),
      math.floor(radius / 1000)
    )
  )
end

--- How far a side's CAP over its zone may look: `CAP_RADIUS`, cut short of every enemy zone's air defence by
--- `BARCAP_MARGIN` so that it does not fly into the SAMs (David, 2026-11-16: two MiG-29 shot down that way),
--- `CAP_MIN_RADIUS` at least.
--- @param side string the side flying it
--- @param zone table the zone it covers
--- @return number metres
--- @return string|nil the enemy zone that cut it short
function veafCampaignOps.capRadius(side, zone)
  local radius, limit = veafCampaignOps.CAP_RADIUS, nil
  local enemy = veafCampaign.enemyOf(side)
  for _, other in ipairs(veafCampaign.zoneList) do
    if other.placed and other.entry.owner == enemy and other.entry.garrison then
      local room = distance2d(zone:getCenter(), other:getCenter()) - veafCampaignOps.threatRange(other) - veafCampaignOps.BARCAP_MARGIN
      if room < radius then
        radius, limit = room, other.name
      end
    end
  end
  return math.max(veafCampaignOps.CAP_MIN_RADIUS, radius), limit, radius < veafCampaignOps.CAP_MIN_RADIUS
end

--- The nearest candidate to a CAP's zone within its radius plus `CAP_COMMIT_MARGIN`.
--- @param zone table `{ x, z, radius }`
--- @param candidates table `{ { id, x, z } }`
--- @return table|nil
function veafCampaignOps.commitPick(zone, candidates)
  local best, bestDistance = nil, zone.radius + veafCampaignOps.CAP_COMMIT_MARGIN
  for _, candidate in ipairs(candidates) do
    local d = distance2d(zone, candidate)
    if d <= bestDistance then
      best, bestDistance = candidate, d
    end
  end
  return best
end

--- Whether a point is under the air defence of the side's enemy, `CAP_COMMIT_SAM_MARGIN` beyond its reach.
local function underEnemyDefence(side, point)
  local enemy = veafCampaign.enemyOf(side)
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy and zone.entry.garrison then
      if distance2d(zone:getCenter(), point) < veafCampaignOps.threatRange(zone) + veafCampaignOps.CAP_COMMIT_SAM_MARGIN then
        return true
      end
    end
  end
  return false
end

--- Send each CAP at the nearest player within reach of its zone, and let it go when he leaves it
--- (FEAT-CAMPAIGN-AIR-THREAT 01): a CAP only flew its race-track and engaged what its watchdog found in the radius.
--- The players it goes for are the ones it engages (`capEngages`) and not under the air defence of their side.
--- For the players' side, only its automatic CAP, and at the enemy's AI fighters (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12
--- 07): a CAP or BARCAP the players bought, or their helicopter's escort, keeps its job.
--- @param side string the side whose CAP it is
--- @param now number the mission time
function veafCampaignOps.commitCaps(side, now)
  local players = coalition.getPlayers(veafCampaign.SIDES[veafCampaign.enemyOf(side)]) or {}
  local friendly = side == veafCampaign.playerSide()
  if friendly then
    -- the friendly CAP (FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 07): no player flies the enemy's fighters
    players = veafCampaignOps.enemyFighters(side)
  end
  for _, flight in ipairs(veafCampaignOps.flights) do
    -- not a raid's BARCAP: it holds its station for its bombers
    if
      flight.side == side
      and flight.role == "cap"
      and flight.zone
      and not flight.package
      and not flight.done
      and (flight.auto or not friendly)
    then
      local units = airborneUnits(flight.name)
      local candidates = {}
      for _, player in ipairs(#units > 0 and players or {}) do
        if player:isExist() and player:inAir() and veafCampaignOps.capEngages(flight.name, player) then
          local point = player:getPoint()
          if not underEnemyDefence(side, point) then
            table.insert(candidates, { id = player:getID(), x = point.x, z = point.z })
          end
        end
      end
      local pick = veafCampaignOps.commitPick(flight.zone, candidates)
      if pick and (flight.committed ~= pick.id or now - (flight.committedAt or 0) >= veafCampaignOps.CAP_COMMIT_REFRESH) then
        if flight.committed ~= pick.id then
          veafCampaign.debug(
            "DECISION",
            "%s CAP [%s] goes for a player, %d km from its zone",
            side,
            flight.name,
            math.floor(distance2d(flight.zone, pick) / 1000)
          )
        end
        flight.committed, flight.committedAt = pick.id, now
        for _, unit in ipairs(units) do
          pcall(function()
            unit:getController():setTask({ id = "EngageUnit", params = { unitId = pick.id, weaponType = "ALL" } })
          end)
        end
      elseif not pick and flight.committed then
        flight.committed = nil
        for _, unit in ipairs(units) do
          pcall(function()
            unit:getController():resetTask()
          end)
        end
      end
    end
  end
end

--- Whether a light sweep is due: no fighter up, its cooldown over, and the roll (1 to 100) within the chance.
--- @param now number
--- @param readyAt number when the cooldown ends
--- @param capsUp number the fighters up
--- @param roll number
--- @param chance number percent
--- @return boolean
function veafCampaignOps.sweepDue(now, readyAt, capsUp, roll, chance)
  return capsUp == 0 and now >= readyAt and roll <= chance
end

--- The helicopter or attack airplane of the other side nearest to a zone of the side's own, within `SWEEP_RANGE` of
--- it, and the side's airfield zone nearest to him that its aircraft may take off from.
--- @param side string
--- @return table|nil the player's DCS unit
--- @return table|nil the airfield zone
function veafCampaignOps.sweepTarget(side)
  local best, bestDistance = nil, math.huge
  for _, unit in ipairs(coalition.getPlayers(veafCampaign.SIDES[veafCampaign.enemyOf(side)]) or {}) do
    if unit:isExist() and unit:inAir() and veafCampaignOps.isSpared(unit) then
      local point = unit:getPoint()
      for _, zone in ipairs(veafCampaign.zoneList) do
        if zone.placed and zone.entry.owner == side then
          local d = distance2d(zone:getCenter(), point)
          if d <= veafCampaignOps.SWEEP_RANGE and d < bestDistance then
            best, bestDistance = unit, d
          end
        end
      end
    end
  end
  if not best then
    return nil
  end
  local origin, originDistance = nil, math.huge
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone.entry.airbase then
      local d = distance2d(zone:getCenter(), best:getPoint())
      if d < originDistance and veafCampaignOps.canTakeOffFrom(side, zone) then
        origin, originDistance = zone, d
      end
    end
  end
  return best, origin
end

--- Send a light sweep when one is due (FEAT-CAMPAIGN-AIR-THREAT 02): when no fighter is up, now and then, a light
--- aeroplane (`air.<side>.sweep`: a Su-25, an L-39 with R-60M) takes off at a helicopter or an attack airplane near a
--- zone of its side, paid from the side's stock like any sortie. It is looked at every `SWEEP_CHECK_SECONDS`; after
--- one, nothing for `air.sweep_cooldown_seconds`.
--- @param side string
--- @param now number the mission time
function veafCampaignOps.launchSweep(side, now)
  if now < (veafCampaignOps.nextSweepCheck[side] or 0) then
    return
  end
  veafCampaignOps.nextSweepCheck[side] = now + veafCampaignOps.SWEEP_CHECK_SECONDS
  if not veafCampaignOps.aircraft(side, "sweep") or veafCampaignOps.priorityBase(side) then
    return
  end
  local roll, chance = math.random(100), veafCampaign.setting("air", "sweep_chance")
  if not veafCampaignOps.sweepDue(now, veafCampaignOps.sweepReadyAt[side] or 0, veafCampaignOps.flightsUp(side, "cap"), roll, chance) then
    return
  end
  if veafCampaignOps.flightsUp(side) >= veafCampaign.setting("air", "max_flights") then
    return
  end
  local unit, origin = veafCampaignOps.sweepTarget(side)
  local group = unit and unit:getGroup()
  if not (unit and origin and group) then
    return
  end
  local point = unit:getPoint()
  local spawned = veafCampaignOps.paidSortie(side, veafCampaignOps.flightPrice(side, "sweep"), "a light sweep", function()
    return veafCampaignOps.spawnFlight(
      side,
      "sweep",
      origin,
      "campaign_intercept",
      { groupId = group:getID(), target = point },
      veafCampaignOps.CAP_ALTITUDE
    )
  end)
  if spawned then
    veafCampaignOps.sweepReadyAt[side] = now + veafCampaign.setting("air", "sweep_cooldown_seconds")
  end
end

--- Launch a strike on its cadence: CAS and SEAD in turn, at the enemy zone with the most to hit.
function veafCampaignOps.launchStrike(side, now)
  local due = veafCampaignOps.nextStrike[side]
  if due == nil then
    veafCampaignOps.nextStrike[side] = now + veafCampaign.setting("air", "strike_seconds")
    return
  end
  if now < due then
    return
  end
  veafCampaignOps.nextStrike[side] = now + veafCampaign.setting("air", "strike_seconds")
  if veafCampaignOps.priorityBase(side) then
    veafCampaign.debug("DECISION", "%s sends no strike: its air stock goes to its defence", side)
    return
  end
  if veafCampaignOps.flightsUp(side) >= veafCampaign.setting("air", "max_flights") then
    veafCampaign.debug("DECISION", "%s sends no strike: %d flights up, the most it flies", side, veafCampaignOps.flightsUp(side))
    return
  end
  veafCampaignOps.strikeCount = (veafCampaignOps.strikeCount or 0) + 1
  local role = (veafCampaignOps.strikeCount % 2 == 0) and "sead" or "cas"
  local target, avoided = veafCampaignOps.strikeTarget(side, role)
  if not target and role == "sead" then
    role = "cas"
    target, avoided = veafCampaignOps.strikeTarget(side, "cas")
  end
  local origin = target and veafCampaignOps.nearestOwnZone(side, target, true, role)
  local key = "strike " .. side
  if not (target and origin) then
    local reason = (target and "no airfield to leave from")
      or (avoided and ("no CAS into an air defence: " .. avoided))
      or "no enemy zone on the front with anything to hit"
    veafCampaign.debugOnce(key, reason, "DECISION", "%s sends no strike: %s", side, reason)
    return
  end
  veafCampaign.forgetTold(key)
  veafCampaign.debug("DECISION", "%s %s strike on [%s] from [%s]", side, role, target.name, origin.name)
  veafCampaignOps.paidSortie(side, veafCampaignOps.flightPrice(side, role), "a " .. role .. " strike", function()
    return veafCampaignOps.spawnStrike(side, role, target, origin)
  end)
end

--- Spawn a CAS or SEAD strike of a side on a zone, from an airfield zone: the AI's strikes, and the ones the players
--- buy in the shop (FEAT-CAMPAIGN-SHOP-UPGRADES 02). The target is kept awake while the strike flies.
--- @param side string
--- @param role string "cas" or "sead"
--- @param target table the zone struck
--- @param origin table the airfield zone the flight leaves from
--- @return string|nil the flight's group name
function veafCampaignOps.spawnStrike(side, role, target, origin)
  local airbase = Airbase.getByName(origin.entry.airbase)
  veafCampaign.keepAwake(target, veafCampaignOps.STRIKE_ORBIT_SECONDS * 3)
  return veafCampaignOps.spawnFlight(side, role, origin, "campaign_strike", {
    target = target:getCenter(),
    radius = target.entry.radius or 2000,
    targetTypes = veafCampaignOps.STRIKE_TARGETS[role],
    airdromeId = airbase and airbase:getID(),
    home = origin:getCenter(),
    task = role == "sead" and "SEAD" or "CAS",
  }, veafCampaignOps.STRIKE_ALTITUDE)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Strategic bombers (ticket 17)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

local function comboTask(tasks)
  for index, task in ipairs(tasks) do
    task.number, task.enabled, task.auto = index, true, false
  end
  return { id = "ComboTask", params = { tasks = tasks } }
end

local function weaponsFree()
  return { id = "WrappedAction", params = { action = { id = "Option", params = { name = 0, value = 0 } } } }
end

--- A bomber that does not break off: no reaction to a threat (`AI.Option.Air.id.REACTION_ON_THREAT`, 1, set to
--- `NO_REACTION`, 0) and no jettison (`PROHIBIT_JETT`, 15). On 2026-11-16 a Tu-22M3 locked by a SAM turned away and
--- jettisoned its bombs, which never armed; it was shot down on the way home.
local function pressOn()
  return {
    { id = "WrappedAction", params = { action = { id = "Option", params = { name = 1, value = 0 } } } },
    { id = "WrappedAction", params = { action = { id = "Option", params = { name = 15, value = true } } } },
  }
end

--- A bomber: takes off, holds at its hold point until its flag is raised when it has one, else climbs to its climb
--- point; from there bombs the target point with all it carries along its axis of approach, overflies it, lands at
--- home.
---
--- `params`: `target` (vec3), `airdromeId`, `home` (vec3), `hold` (`{ x, z, flag }`, optional), `speed` (m/s,
--- optional: in a package, the SEAD's).
veafAircraftSpawn.roles.campaign_bomber = {
  buildRoute = function(context)
    local params, spot = context.params, context.spot
    local altitude = params.altitude or spot.y
    local function point(x, z, tasks, extra)
      local wp = {
        x = x,
        y = z,
        alt = altitude,
        alt_type = "BARO",
        type = "Turning Point",
        action = "Turning Point",
        speed = params.speed or veafCampaignOps.BOMBER_SPEED,
        speed_locked = true,
        task = comboTask(tasks),
      }
      for key, value in pairs(extra or {}) do
        wp[key] = value
      end
      return wp
    end
    -- a carpet: with the `Bombing` task, a Tu-22M3 dropped its 33 bombs one or two a pass (2026-11-16). The
    -- Mission Editor writes the point as `x`/`y`; `point` is given too, DCS reading one or the other.
    local from = params.hold and pushPoint(params.hold, params.target) or climbPoint(spot, params.target)
    local bombing = {
      id = "CarpetBombing",
      params = {
        attackType = "Carpet",
        x = params.target.x,
        y = params.target.z,
        point = { x = params.target.x, y = params.target.z },
        carpetLength = veafCampaignOps.CARPET_LENGTH,
        weaponType = veafCampaignOps.ANY_BOMB,
        expend = "All",
        attackQty = 1,
        attackQtyLimit = false,
        groupAttack = true,
        altitude = altitude,
        altitudeEnabled = true,
      },
    }
    local tasks = { weaponsFree() }
    for _, option in ipairs(pressOn()) do
      table.insert(tasks, option)
    end
    table.insert(tasks, bombing)
    local home = point(params.home.x, params.home.z, {}, { type = "Land", action = "Landing", airdromeId = params.airdromeId })
    -- the egress: back the way it came, `EGRESS_DISTANCE` from the target, before it turns home
    local dx, dz = from.x - params.target.x, from.z - params.target.z
    local length = math.sqrt(dx * dx + dz * dz)
    local back = math.min(veafCampaignOps.EGRESS_DISTANCE, length)
    local egress = length > 0 and point(params.target.x + dx / length * back, params.target.z + dz / length * back, {}) or nil
    -- no reaction and no jettison from the start: fired at before its push point, a Tu-22M3 jettisoned its
    -- 33 bombs 50 km short of the target (2026-11-16)
    local route = { point(spot.x, spot.z, pressOn()) }
    if params.hold then
      table.insert(
        route,
        point(params.hold.x, params.hold.z, { holdTask(params.hold, altitude, params.speed or veafCampaignOps.BOMBER_SPEED) })
      )
    end
    table.insert(route, point(from.x, from.z, tasks))
    table.insert(route, point(params.target.x, params.target.z, {}))
    if egress then
      table.insert(route, egress)
    end
    table.insert(route, home)
    if context.takeoffPoint then
      -- started on the ground: the take-off point first, carrying the tasks the first point had
      local takeoff = veaf.deepCopy(context.takeoffPoint)
      takeoff.task = route[1].task
      route[1] = takeoff
    end
    return route, { task = "Ground Attack" }
  end,
  afterSpawn = function() end,
}

--- An escort: starts in the air beside its bomber, follows it and engages the fighters that come near; goes
--- home when the bomber is gone.
---
--- `params`: `groupId` (the bomber's), `airdromeId`, `home` (vec3).
veafAircraftSpawn.roles.campaign_escort = {
  buildRoute = function(context)
    local params, spot = context.params, context.spot
    local altitude = params.altitude or spot.y
    local escort = {
      id = "Escort",
      params = {
        groupId = params.groupId,
        pos = { x = -500, y = 300, z = 300 },
        lastWptIndexFlag = false,
        engagementDistMax = 60000,
        targetTypes = { "Planes" },
      },
    }
    local route = {
      {
        x = spot.x,
        y = spot.z,
        alt = altitude,
        alt_type = "BARO",
        type = "Turning Point",
        action = "Turning Point",
        speed = veafCampaignOps.INTERCEPT_SPEED,
        task = comboTask({ weaponsFree(), escort }),
      },
      {
        x = params.home.x,
        y = params.home.z,
        alt = altitude,
        alt_type = "BARO",
        type = "Land",
        action = "Landing",
        airdromeId = params.airdromeId,
        speed = veafCampaignOps.INTERCEPT_SPEED,
        task = comboTask({}),
      },
    }
    if context.takeoffPoint then
      local takeoff = veaf.deepCopy(context.takeoffPoint)
      takeoff.task = route[1].task
      route[1] = takeoff
    end
    return route, { task = "Escort" }
  end,
  afterSpawn = function() end,
}

--- What a raid on a side's zones would hit: its factories and depots with a building standing first, by how many stand;
--- else its zone with the most garrison units alive. Only a zone some airfield of the side can reach counts
--- (`raidOrigin`): a target with no field far enough would send nothing, raid after raid. A civilian site never does
--- (FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 01): its buildings made it the richest target, and a raid razed the refugee camp the
--- players defend; a directed attack may still aim at one, on purpose.
--- @param side string the side that sends the raid
--- @return table|nil the target zone
function veafCampaignOps.raidTarget(side)
  local enemy = veafCampaign.enemyOf(side)
  local best, bestValue = nil, 0
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy and not zone:isCivilian() and veafCampaignOps.raidOrigin(side, zone) then
      local standing = zone:structuresStanding()
      local value = standing > 0 and 1000 + standing or zone:countUnits()
      if value > bestValue then
        best, bestValue = zone, value
      end
    end
  end
  return best
end

--- Where a raid leaves from: the side's airfield zone nearest the target that is at least
--- `bombers.min_distance` from it, so that the defenders have the time to intercept, and that no enemy air
--- defence covers (`canTakeOffFrom`). For a bomber type `BOMBER_RUNWAY_FIELDS` lists on the mission's theatre, the
--- nearest such field it is known to taxi on, within `BOMBER_FIELD_REACH` unless it is the nearest field anyway; with
--- none, the nearest field, the bomber starting in the air over it.
--- @return table|nil the zone
--- @return boolean true when the bomber starts in the air over it
function veafCampaignOps.raidOrigin(side, target)
  local bomber = veafCampaignOps.aircraft(side, "bomber")
  local theatre = env.mission and veafCampaignOps.BOMBER_RUNWAY_FIELDS[env.mission.theatre]
  local fields = bomber and theatre and theatre[bomber.type]
  local fits = {}
  for _, name in ipairs(fields or {}) do
    fits[name] = true
  end
  local best, bestDistance, fitting, fittingDistance = nil, nil, nil, nil
  local minimum = veafCampaign.setting("bombers", "min_distance")
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side and zone.entry.airbase then
      local d = distance2d(zone:getCenter(), target:getCenter())
      local nearer = not bestDistance or d < bestDistance
      local fitsNearer = fits[zone.entry.airbase]
        and d <= veafCampaignOps.BOMBER_FIELD_REACH
        and (not fittingDistance or d < fittingDistance)
      if d >= minimum and (nearer or fitsNearer) and veafCampaignOps.canTakeOffFrom(side, zone) then
        if nearer then
          best, bestDistance = zone, d
        end
        if fitsNearer then
          fitting, fittingDistance = zone, d
        end
      end
    end
  end
  if not fields then
    return best, false
  end
  if fitting then
    return fitting, false
  end
  return best, best ~= nil and not fits[best.entry.airbase]
end

--- The zone of the target's side whose air defence covers the target and has the most of it: what a raid's
--- SEAD flight goes for. Nil when nothing covers the target, and the raid flies without SEAD.
--- @param target table the raid's target
--- @return table|nil the zone
function veafCampaignOps.coveringAirDefence(target)
  local best, bestValue = nil, 0
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == target.entry.owner then
      local value = strikeValue(zone, "sead")
      if value > bestValue and distance2d(zone:getCenter(), target:getCenter()) <= veafCampaignOps.threatRange(zone) then
        best, bestValue = zone, value
      end
    end
  end
  return best
end

--- The DCS ids of a zone's live search and track radars (`SAM SR`, `SAM TR`): what a raid's SEAD attacks one by one
--- (FIX-CAMPAIGN-RAID-EFFECTIVENESS 03). Read when the SEAD spawns, the zone kept awake by its raid.
--- @param zone table
--- @return table the unit ids, in the garrison's order
function veafCampaignOps.radarsOf(zone)
  local radars = {}
  for _, group in ipairs(zone.entry.garrison or {}) do
    for unitIndex, record in ipairs(group.units) do
      local unit = record.alive and Unit.getByName(veafCampaign.unitName(group, unitIndex))
      if unit and unit:isExist() and (unit:hasAttribute("SAM SR") or unit:hasAttribute("SAM TR")) then
        table.insert(radars, unit:getID())
      end
    end
  end
  return radars
end

--- Whether a unit carries guided bombs.
function veafCampaignOps.carriesGuidedBombs(unit)
  for _, ammo in ipairs(unit:getAmmo() or {}) do
    local desc = ammo.desc or {}
    if desc.category == Weapon.Category.BOMB and desc.guidance then
      return true
    end
  end
  return false
end

--- What a guided bomber attacks in a zone: the live garrison units within `GARRISON_CLUSTER` of its aim, and the
--- zone's standing buildings.
--- @return table `{ id, name, building }` each
function veafCampaignOps.raidTargets(zone, aim)
  local targets = {}
  for _, group in ipairs(zone.entry.garrison or {}) do
    for unitIndex, record in ipairs(group.units) do
      local name = veafCampaign.unitName(group, unitIndex)
      local unit = record.alive and Unit.getByName(name)
      if unit and unit:isExist() and distance2d(unit:getPoint(), aim) <= veafCampaignOps.GARRISON_CLUSTER then
        table.insert(targets, { id = unit:getID(), name = name })
      end
    end
  end
  for index, structure in ipairs(zone.entry.structures or {}) do
    local name = veafCampaign.structureName(zone, index)
    local building = structure.alive and StaticObject.getByName(name)
    if building and building:isExist() then
      table.insert(targets, { id = building:getID(), name = name, building = true })
    end
  end
  return targets
end

--- How many rounds a unit carries, all weapons together.
local function roundsOf(unit)
  local rounds = 0
  for _, ammo in ipairs(unit:getAmmo() or {}) do
    rounds = rounds + (ammo.count or 0)
  end
  return rounds
end

--- Whether a guided bomber that has released nothing yet has a target spawned again since it was given them: same
--- name, another id. A garrison reinforced while the bomber flew is spawned again whole, and an `AttackUnit` on an id
--- gone is dropped without a word: a B-1B flew to its egress with its 84 GBU-38 (2026-12-08).
--- @return boolean
function veafCampaignOps.targetsReplaced(raid, unit)
  if roundsOf(unit) < (raid.armedRounds or 0) then
    return false
  end
  for _, target in ipairs(raid.targets or {}) do
    local object = target.building and StaticObject.getByName(target.name) or Unit.getByName(target.name)
    if object and object:isExist() and object:getID() ~= target.id then
      return true
    end
  end
  return false
end

--- Give a raid's guided bomber its targets, once the target zone is all in the world: from where it is, one
--- `AttackUnit` per target, then back toward where it is `EGRESS_DISTANCE` out of the target, then home. It never
--- flies over the target (David, 2026-12-08: it overflew them; it should turn back once its bombs are released).
--- @return boolean whether it was given them
function veafCampaignOps.armGuidedBomber(raid, unit)
  local zone = veafCampaign.zones[raid.target]
  if not zone or zone.awake == false or zone.wakeQueue then
    return false
  end
  local targets = veafCampaignOps.raidTargets(zone, raid.aim)
  if #targets == 0 then
    return false
  end
  raid.targets, raid.armedRounds = targets, roundsOf(unit)
  local here = unit:getPoint()
  local altitude = raid.bomberAltitude or here.y
  local tasks =
    { { id = "WrappedAction", params = { action = { id = "Option", params = { name = 0, value = veafCampaignOps.ROE_OPEN_FIRE } } } } }
  for _, option in ipairs(pressOn()) do
    table.insert(tasks, option)
  end
  for _, target in ipairs(targets) do
    table.insert(tasks, {
      id = "AttackUnit",
      params = {
        unitId = target.id,
        weaponType = veafCampaignOps.GUIDED_BOMB,
        expend = target.building and veafCampaignOps.STRUCTURE_BOMBS or "One",
        groupAttack = false,
        attackQtyLimit = true,
        attackQty = 1,
        altitude = altitude,
        altitudeEnabled = true,
      },
    })
  end
  local function point(x, z, pointTasks, extra)
    local wp = {
      x = x,
      y = z,
      alt = altitude,
      alt_type = "BARO",
      type = "Turning Point",
      action = "Turning Point",
      speed = veafCampaignOps.BOMBER_SPEED,
      task = comboTask(pointTasks),
    }
    for key, value in pairs(extra or {}) do
      wp[key] = value
    end
    return wp
  end
  local dx, dz = here.x - raid.aim.x, here.z - raid.aim.z
  local length = math.max(1, math.sqrt(dx * dx + dz * dz))
  local home = veafCampaign.zones[raid.from]:getCenter()
  local route = {
    point(here.x, here.z, tasks),
    point(raid.aim.x + dx / length * veafCampaignOps.EGRESS_DISTANCE, raid.aim.z + dz / length * veafCampaignOps.EGRESS_DISTANCE, {}),
    point(home.x, home.z, {}, { type = "Land", action = "Landing", airdromeId = raid.airdromeId }),
  }
  Group.getByName(raid.name):getController():setTask({ id = "Mission", params = { route = { points = route } } })
  veafCampaign.debug("FLIGHT", "raid on [%s]: the bomber is given %d target(s), guided bombs", raid.target, #targets)
  return true
end

--- What a raid package costs a side: the bomber, its BARCAP, the SEAD flight when it has one, the escort when
--- `bombers.escort` is on.
function veafCampaignOps.raidPrice(side, withSead)
  local price = veafCampaignOps.flightPrice(side, "bomber") + veafCampaignOps.flightPrice(side, "cap")
  if withSead then
    price = price + veafCampaignOps.flightPrice(side, "sead")
  end
  if veafCampaign.setting("bombers", "escort") then
    price = price + veafCampaignOps.flightPrice(side, "cap")
  end
  return price
end

--- Send a raid package at a zone (David, 2026-11-16): a BARCAP holding the axis out of the defences' reach, a
--- SEAD flight against the air defence covering the target, and the bomber — with an escort only when
--- `bombers.escort` is on. All of it is paid or none: the AI's from its resources, the players' in credits
--- (`purchased`). Every flight takes off from the origin (David: from the ground, like every campaign flight);
--- with a SEAD, the SEAD and the bomber meet at a hold point out of the defences' reach, then the SEAD pushes and
--- the bomber `bombers.package_delay` after it, on the same axis (`followRaid`).
--- @param side string the side sending it
--- @param target table the zone
--- @param purchased boolean|nil
--- @param alone boolean|nil the bomber alone, as the players may buy it: no BARCAP, no SEAD, no escort
--- (FIX-CAMPAIGN-RAID-EFFECTIVENESS 01)
--- @return table|nil the raid's record
function veafCampaignOps.sendRaid(side, target, purchased, alone)
  local origin, airStart = veafCampaignOps.raidOrigin(side, target)
  if not (origin and veafCampaignOps.aircraft(side, "bomber")) then
    veafCampaign.debug(
      "DECISION",
      "%s sends no raid on [%s]: no bomber declared, or no airfield %d km away",
      side,
      target.name,
      veafCampaign.setting("bombers", "min_distance") / 1000
    )
    logger():info(
      "%s has no bomber, or no airfield %d m from [%s]: no raid",
      side,
      veafCampaign.setting("bombers", "min_distance"),
      target.name
    )
    return nil
  end
  local defence = not alone and veafCampaignOps.aircraft(side, "sead") and veafCampaignOps.coveringAirDefence(target) or nil
  local price = veafCampaignOps.raidPrice(side, defence ~= nil)
  if not purchased and veafCampaignOps.priorityBase(side) then
    veafCampaign.debug("DECISION", "%s sends no raid on [%s]: its air stock goes to its defence", side, target.name)
    return nil
  end
  local unpaidKey = "unpaid " .. side .. " raid"
  if not purchased and not veafCampaign.canPay(side, price, nil, "air") then
    -- counted and said once until a raid is paid: an unpaid raid is looked at again every `bombers.retry_seconds`
    if veafCampaign.toldOnce[unpaidKey] == nil then
      veafCampaignOps.counters.unpaid = veafCampaignOps.counters.unpaid + 1
      logger():info("%s cannot pay a raid on [%s] (%d points)", side, target.name, price)
    end
    veafCampaign.debugOnce(
      unpaidKey,
      "unpaid",
      "DECISION",
      "%s does not send a raid on [%s]: the package costs %d",
      side,
      target.name,
      price
    )
    return nil
  end
  if not purchased then
    veafCampaign.forgetTold(unpaidKey)
  end
  local now = timer.getTime()
  local airbase = Airbase.getByName(origin.entry.airbase)
  local record = {
    side = side,
    target = target.name,
    from = origin.name,
    purchased = purchased or nil,
    alone = alone or nil,
    airStart = airStart or nil,
    startedAt = now,
    airdromeId = airbase and airbase:getID(),
    -- its flights leave one field together: the one-runway-start rule of spawnFlight does not hold them apart
    package = string.format("raid %s %s %d", side, target.name, math.floor(now)),
  }
  -- every flight from the runway, the bomber first and the others `RAID_STAGGER` apart (FIX-CAMPAIGN-RAID-EFFECTIVENESS
  -- 02): from the parking, they taxied for minutes; spawned together on the runway, they spawned onto each other
  local later = {}
  if defence then
    veafCampaignOps.raidSerial = veafCampaignOps.raidSerial + 1
    local hold = veafCampaignOps.edgeOfReach(side, target:getCenter(), origin:getCenter(), veafCampaignOps.BARCAP_MARGIN)
    record.hold = { x = hold.x, z = hold.z }
    record.seadFlag = string.format("campaign raid %d sead", veafCampaignOps.raidSerial)
    record.bomberFlag = string.format("campaign raid %d bomber", veafCampaignOps.raidSerial)
    record.seadOn = defence.name
    record.seadPending = true
    local seadParams = {
      target = defence:getCenter(),
      radius = defence.entry.radius or 2000,
      targetTypes = veafCampaignOps.STRIKE_TARGETS.sead,
      airdromeId = record.airdromeId,
      home = origin:getCenter(),
      task = "SEAD",
      hold = { x = hold.x, z = hold.z, flag = record.seadFlag },
      package = record.package,
      runway = true,
    }
    local function launchSead()
      -- a waking zone puts its SAM groups in the world last: read before, the radars are not there yet
      if defence.awake == false or defence.wakeQueue then
        veaf.scheduleFunction(function()
          if not record.done then
            launchSead()
          end
        end, nil, timer.getTime() + veafCampaignOps.RAID_STAGGER)
        return
      end
      seadParams.radars = veafCampaignOps.radarsOf(defence)
      record.sead = veafCampaignOps.spawnFlight(side, "sead", origin, "campaign_strike", seadParams, veafCampaignOps.STRIKE_ALTITUDE)
      record.seadAltitude = seadParams.altitude
      record.seadPending = nil
    end
    table.insert(later, launchSead)
  end
  local station = veafCampaignOps.barcapStation(side, target)
  if station and not alone and veafCampaignOps.aircraft(side, "cap") then
    table.insert(later, function()
      record.barcap = veafCampaignOps.spawnFlight(
        side,
        "cap",
        origin,
        "zone_defense",
        { zone = station, package = record.package, runway = true },
        veafCampaignOps.CAP_ALTITUDE
      )
    end)
  end
  if not veafCampaignOps.spawnRaidBomber(record) then
    return nil
  end
  if record.escortLater then
    table.insert(later, 1, record.escortLater)
    record.escortLater = nil
  end
  for index, launch in ipairs(later) do
    veaf.scheduleFunction(function()
      if not record.done then
        launch()
      end
    end, nil, now + index * veafCampaignOps.RAID_STAGGER)
  end
  if not purchased then
    veafCampaign.pay(side, price, "partial", "a raid package", "raid", "air")
  end
  table.insert(veafCampaignOps.raids, record)
  veafCampaignOps.counters.raids = veafCampaignOps.counters.raids + 1
  veafCampaign.keepAwake(target, veafCampaignOps.RAID_TIMEOUT)
  if defence then
    -- the SEAD's zone too, or its defence is not there when the SEAD comes (measured 2026-11-16)
    veafCampaign.keepAwake(defence, veafCampaignOps.RAID_TIMEOUT)
  end
  logger():info(
    "%s raid package on [%s] from [%s]: BARCAP [%s], SEAD [%s] on [%s], bomber [%s]",
    side,
    target.name,
    origin.name,
    tostring(record.barcap),
    tostring(record.sead),
    tostring(record.seadOn),
    tostring(record.name)
  )
  veafCampaign.debug(
    "DECISION",
    "%s raid on [%s] from [%s] (%d km), package %d points: BARCAP %s, SEAD %s on [%s], hold %s, escort %s",
    side,
    target.name,
    origin.name,
    math.floor(distance2d(origin:getCenter(), target:getCenter()) / 1000),
    price,
    tostring(record.barcap),
    tostring(record.sead),
    tostring(record.seadOn),
    record.hold and string.format("%d km out of the target", math.floor(distance2d(record.hold, target:getCenter()) / 1000)) or "none",
    tostring(veafCampaign.setting("bombers", "escort"))
  )
  veafCampaign.announce(
    target.entry.owner,
    "intel",
    veaf.t("campaign.raid.inbound", veafCampaign.zoneTitle(target.name), veafCampaign.zoneTitle(origin.name)),
    30
  )
  veafCampaign.announce(
    side,
    side,
    veaf.t("campaign.raid.sent", veafCampaign.zoneTitle(origin.name), veafCampaign.zoneTitle(target.name)),
    20
  )
  veafCampaign.notify("raid", record)
  return record
end

--- Put a raid's bomber in the air, and its escort when `bombers.escort` is on.
--- @return boolean whether the bomber flies
function veafCampaignOps.spawnRaidBomber(record)
  local origin, target = veafCampaign.zones[record.from], veafCampaign.zones[record.target]
  if not (origin and target) then
    return false
  end
  -- a factory's buildings, else the garrison's densest cluster, else the middle of the zone: an airfield's is its runway
  local aim = target:hasStructures() and target:structuresCenter()
    or target:garrisonAim(veafCampaignOps.GARRISON_CLUSTER)
    or target:getCenter()
  record.aim = aim
  record.garrisonBefore = target:countUnits()
  local params = { target = aim, airdromeId = record.airdromeId, home = origin:getCenter(), package = record.package, runway = true }
  if record.hold then
    -- in a package it flies at the SEAD's speed, so that it stays behind it
    params.hold = { x = record.hold.x, z = record.hold.z, flag = record.bomberFlag }
    params.speed = veafCampaignOps.STRIKE_SPEED
  end
  if record.airStart then
    logger():info(
      "the %s bomber starts in the air over [%s]: no field it is known to taxi on lies within %d km of [%s]",
      record.side,
      record.from,
      math.floor(veafCampaignOps.BOMBER_FIELD_REACH / 1000),
      record.target
    )
  end
  record.name =
    veafCampaignOps.spawnFlight(record.side, "bomber", origin, "campaign_bomber", params, veafCampaignOps.BOMBER_ALTITUDE, record.airStart)
  record.bomberAltitude = params.altitude
  if not record.name then
    return false
  end
  local group = Group.getByName(record.name)
  if veafCampaign.setting("bombers", "escort") and not record.alone and group and veafCampaignOps.aircraft(record.side, "cap") then
    -- `RAID_STAGGER` after its bomber, by `sendRaid`: not onto it on the runway
    local groupId = group:getID()
    record.escortLater = function()
      record.escort = veafCampaignOps.spawnFlight(record.side, "cap", origin, "campaign_escort", {
        groupId = groupId,
        airdromeId = record.airdromeId,
        home = params.home,
        -- beside and above its bomber, not inside it, when both start in the air: over a field DCS does not know, or
        -- with a bomber that can taxi on no field in reach
        startOffset = veafCampaignOps.ESCORT_START_OFFSET,
        package = record.package,
        runway = true,
      }, veafCampaignOps.BOMBER_ALTITUDE, record.airStart)
    end
  end
  veafCampaign.debug(
    "FLIGHT",
    "%s bomber [%s] takes off from [%s] for [%s] (aim x=%d z=%d), escort %s",
    record.side,
    record.name,
    record.from,
    record.target,
    aim.x,
    aim.z,
    tostring(record.escortLater ~= nil)
  )
  return true
end

--- The raid of a side still out, if any.
function veafCampaignOps.raidUnderway(side)
  for _, raid in ipairs(veafCampaignOps.raids) do
    if raid.side == side and not raid.done then
      return raid
    end
  end
  return nil
end

--- The raid still out against a zone, if any.
--- @param zone table
--- @return table|nil the raid's record
function veafCampaignOps.raidOn(zone)
  for _, raid in ipairs(veafCampaignOps.raids) do
    if raid.target == zone.name and not raid.done then
      return raid
    end
  end
  return nil
end

--- Whether a raid's flight holds: in the air within `HOLD_REACHED` of the hold point, climbed to its cruise
--- altitude but `HOLD_ALTITUDE_SLACK`.
local function holding(unit, hold, altitude)
  if not (unit and unit:inAir()) then
    return false
  end
  local point = unit:getPoint()
  return distance2d(point, hold) <= veafCampaignOps.HOLD_REACHED and point.y >= (altitude or 0) - veafCampaignOps.HOLD_ALTITUDE_SLACK
end

--- A raid's push from its hold: once the bomber holds and its SEAD too — or the SEAD is lost —, the SEAD's flag
--- is raised, then the bomber's `bombers.package_delay` after it, so that the bomber comes in right behind.
--- Seconds between two log lines of a raid still waiting at its hold.
veafCampaignOps.HOLD_REPORT_SECONDS = 60

--- Where a raid's flight stands from its hold: "<what> <d> km away at <alt> m", "(holds)" when it holds.
local function holdState(what, unit, hold, altitude)
  if not unit then
    return what .. " lost"
  end
  local point = unit:getPoint()
  return string.format(
    "%s %d km away at %d m%s",
    what,
    math.floor(distance2d(point, hold) / 1000),
    math.floor(point.y),
    holding(unit, hold, altitude) and " (holds)" or ""
  )
end

local function pushFromHold(raid, bomber, now)
  if not raid.pushedAt and now >= (raid.holdReportAt or 0) then
    raid.holdReportAt = now + veafCampaignOps.HOLD_REPORT_SECONDS
    veafCampaign.debug(
      "FLIGHT",
      "raid on [%s] waits at its hold: %s, %s",
      raid.target,
      holdState("bomber", bomber, raid.hold, raid.bomberAltitude),
      holdState("SEAD", raid.sead and liveUnit(raid.sead), raid.hold, raid.seadAltitude)
    )
  end
  if not raid.pushedAt and holding(bomber, raid.hold, raid.bomberAltitude) then
    local sead = raid.sead and liveUnit(raid.sead)
    if raid.seadPending then
      -- not spawned yet (`RAID_STAGGER`): the bomber waits for it
      return
    elseif not sead then
      raid.pushedAt, raid.bomberPushAt = now, now
      veafCampaign.debug("FLIGHT", "raid on [%s]: no SEAD left, the bomber pushes alone", raid.target)
    elseif holding(sead, raid.hold, raid.seadAltitude) then
      trigger.action.setUserFlag(raid.seadFlag, 1)
      raid.pushedAt = now
      raid.bomberPushAt = now + veafCampaign.setting("bombers", "package_delay")
      veafCampaign.debug(
        "FLIGHT",
        "raid on [%s]: the SEAD pushes on [%s], the bomber %d s behind",
        raid.target,
        tostring(raid.seadOn),
        raid.bomberPushAt - now
      )
    end
  end
  if raid.bomberPushAt and not raid.bomberPushed and now >= raid.bomberPushAt then
    trigger.action.setUserFlag(raid.bomberFlag, 1)
    raid.bomberPushed = true
    veafCampaign.debug("FLIGHT", "raid on [%s]: the bomber pushes", raid.target)
  end
end

--- Follow one raid: its SEAD and bomber push from their hold together; the bomber gone, it is a raid shot down;
--- landed once it has flown, or out too long, it is over.
function veafCampaignOps.followRaid(raid, now)
  if raid.done then
    return
  end
  local unit = liveUnit(raid.name)
  local flying = unit and unit:inAir()
  if flying then
    raid.airborne = true
  end
  if unit and raid.hold then
    pushFromHold(raid, unit, now)
  end
  -- a guided bomber is given its targets in the air: at its take-off, a waking zone has not all its units yet
  if flying and not raid.armed and raid.aim and (not raid.hold or raid.bomberPushed) then
    if not veafCampaignOps.carriesGuidedBombs(unit) then
      raid.armed = "carpet"
    elseif
      unit:getPoint().y >= (raid.bomberAltitude or 0) - veafCampaignOps.GUIDED_ARM_MARGIN
      and veafCampaignOps.armGuidedBomber(raid, unit)
    then
      raid.armed = "guided"
    end
  elseif flying and raid.armed == "guided" and veafCampaignOps.targetsReplaced(raid, unit) then
    veafCampaign.debug("FLIGHT", "raid on [%s]: its targets were spawned again, the bomber is given them anew", raid.target)
    veafCampaignOps.armGuidedBomber(raid, unit)
  end
  if not unit then
    raid.done, raid.outcome = true, veafCampaignOps.endOf(raid.name)
    if raid.outcome == "destroyed" then
      veafCampaignOps.counters.raidsDestroyed = veafCampaignOps.counters.raidsDestroyed + 1
      logger():info("bomber raid [%s] on [%s] destroyed", raid.name, raid.target)
      veafCampaign.notify("raid_destroyed", raid)
    else
      logger():info(
        "bomber raid [%s] on [%s] gone: the group no longer exists and no death of it was seen (an abort, removed by DCS?)",
        raid.name,
        raid.target
      )
    end
  elseif (raid.airborne and not flying) or now - raid.startedAt > veafCampaignOps.RAID_TIMEOUT then
    raid.done, raid.outcome = true, "home"
    destroyGroup(raid.name)
    logger():info("bomber raid [%s] on [%s] is over", raid.name, raid.target)
  end
  if raid.outcome == "home" and raid.escort then
    -- a raid back home takes its escort with it; a bomber shot down leaves its escort fighting, then
    -- flying home on its own route
    destroyGroup(raid.escort)
  end
  if raid.done then
    veafCampaign.debug("FLIGHT", "raid on [%s] ends: %s", raid.target, raid.outcome)
    local zone = veafCampaign.zones[raid.target]
    if zone and raid.garrisonBefore then
      -- what the raid is for: said whatever the debug flag, so that the evening's log shows it without a Tacview
      logger():info(
        "bomber raid [%s] on [%s]: garrison units alive %d before, %d after",
        raid.name,
        raid.target,
        raid.garrisonBefore,
        (zone:countUnits())
      )
    end
  end
end

--- The enemy's raids, on their cadence: every `bombers.seconds`, one raid out at a time. A raid due that does not leave
--- — its package unpaid above the reserve, the air stock gone to the defence — is looked at again `bombers.retry_seconds`
--- later, not a whole cadence later (FIX-CAMPAIGN-DIRECTED-FOLLOWUPS 02): the air stock touches its ceiling between two
--- CAP, and the raid's one look of the hour almost always fell between. The price, the reserve and the one raid out at
--- a time are the same; the cadence starts again from the raid that left.
function veafCampaignOps.launchRaids(side, now)
  if not veafCampaign.setting("bombers", "enabled") then
    return
  end
  local due = veafCampaignOps.nextRaid[side]
  if due == nil then
    veafCampaignOps.nextRaid[side] = now + veafCampaign.setting("bombers", "seconds")
    return
  end
  if now < due then
    return
  end
  veafCampaignOps.nextRaid[side] = now + veafCampaign.setting("bombers", "seconds")
  if veafCampaignOps.raidUnderway(side) then
    veafCampaign.debug("DECISION", "%s sends no raid: one is still out", side)
    return
  end
  local target = veafCampaignOps.raidTarget(side)
  if target then
    -- a side with no bomber declared will not have one in 5 minutes: it waits the whole cadence
    if not veafCampaignOps.sendRaid(side, target) and veafCampaignOps.aircraft(side, "bomber") then
      veafCampaignOps.nextRaid[side] = now + veafCampaign.setting("bombers", "retry_seconds")
    end
  else
    veafCampaign.debug("DECISION", "%s sends no raid: no enemy zone any of its airfields can reach", side)
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The fate of every campaign aircraft, while `dynamic.debug` is on
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The campaign flight a DCS unit belongs to: a flight, a raid's part, a supply helicopter. Their units are
--- named `<group> #<n>`.
--- @param unitName string|nil
--- @return table|nil the record
--- @return string|nil its group's name
function veafCampaignOps.flightOf(unitName)
  if type(unitName) ~= "string" then
    return nil
  end
  local groupName = unitName:match("^(.-) #%d+$") or unitName
  for _, flight in ipairs(veafCampaignOps.flights) do
    if flight.name == groupName then
      return flight, groupName
    end
  end
  for _, helicopter in ipairs(veafCampaignOps.helicopters) do
    if helicopter.name == groupName then
      return helicopter, groupName
    end
  end
  return nil
end

local function eventUnitName(object)
  if type(object) ~= "table" then
    return nil
  end
  if object.unitName then
    return object.unitName
  end
  if object.getName then
    local ok, name = pcall(object.getName, object)
    return ok and name or nil
  end
  return nil
end

--- "name (type)" for the log. A unit already destroyed answers no type: its flight's type is told instead, or the
--- type is left out ("red cas Aleppo #1 (nil) is lost", 2026-11-16).
local function describe(object, flight)
  local name = eventUnitName(object)
  local typeName = type(object) == "table" and (object.unitType or (object.getTypeName and select(2, pcall(object.getTypeName, object))))
  if type(typeName) ~= "string" then
    typeName = flight and flight.typeName
  end
  if type(typeName) ~= "string" then
    return tostring(name)
  end
  return string.format("%s (%s)", tostring(name), typeName)
end

--- Whether an event's target is part of the scenery: a wreck crushing buildings "kills" them, ten lines of
--- `509796368 (nil)` for one crash (2026-11-16).
local function isScenery(object)
  if type(object) ~= "table" then
    return false
  end
  if object.getCategory then
    local ok, category = pcall(object.getCategory, object)
    if ok and category == Object.Category.SCENERY then
      return true
    end
  end
  return object.unitName ~= nil and object.unitType == nil and tonumber(object.unitName) ~= nil
end

--- Where a bomb fell, said against the aim and the garrison: its distance to the aim, and to the nearest live
--- garrison unit of the zone nearest the aim, where the units are now (`VeafCampaignZone:unitPoint`).
--- @param point table where the bomb ended, `{ x, z }`
--- @param aim table the bomber's aim, `{ x, z }`
--- @return string
function veafCampaignOps.describeImpact(point, aim)
  local text = string.format("x=%d z=%d, %d m from its aim", math.floor(point.x), math.floor(point.z), math.floor(distance2d(point, aim)))
  local zone, zoneDistance = nil, nil
  for _, candidate in ipairs(veafCampaign.zoneList) do
    local d = candidate.placed and distance2d(candidate:getCenter(), aim)
    if d and (not zoneDistance or d < zoneDistance) then
      zone, zoneDistance = candidate, d
    end
  end
  local nearest, nearestDistance = nil, nil
  for _, group in ipairs(zone and zone.entry.garrison or {}) do
    for index, unit in ipairs(group.units) do
      local where = unit.alive and zone:unitPoint(group, index)
      local d = where and distance2d(point, where)
      if d and (not nearestDistance or d < nearestDistance) then
        nearest, nearestDistance = unit, d
      end
    end
  end
  if nearest then
    text = text .. string.format(", %d m from the nearest %s of [%s]", math.floor(nearestDistance), tostring(nearest.type), zone.name)
  else
    text = text .. ", no live garrison unit near"
  end
  return text
end

--- The nearest thing a campaign could call a target to a point: a standing building, a live garrison unit, a unit of
--- a convoy on the road. Nearest by distance in the plane (FEAT-CAMPAIGN-IMPACT-LOG).
--- @param point table `{ x, z }`
--- @return table|nil `{ label, zone, distance }` — `zone` is nil for a convoy unit with no destination
function veafCampaignOps.nearestTarget(point)
  local best = nil
  local function consider(label, zone, x, z)
    local d = distance2d(point, { x = x, z = z })
    if not best or d < best.distance then
      best = { label = label, zone = zone, distance = d }
    end
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      for _, structure in ipairs(zone.entry.structures or {}) do
        if structure.alive then
          consider(tostring(structure.type), zone.name, structure.x, structure.z)
        end
      end
      for _, group in ipairs(zone.entry.garrison or {}) do
        for index, unit in ipairs(group.units) do
          local where = unit.alive and zone:unitPoint(group, index)
          if where then
            consider(tostring(unit.type), zone.name, where.x, where.z)
          end
        end
      end
    end
  end
  for _, record in ipairs(veafCampaign.convoys) do
    for _, unit in ipairs(veafCampaign.convoyUnits(record)) do
      local ok, position = pcall(unit.getPoint, unit)
      if ok and type(position) == "table" then
        local ok2, typeName = pcall(unit.getTypeName, unit)
        local to = record.to and string.format(" of the convoy to [%s]", record.to) or " of a convoy"
        consider((ok2 and typeName or "unit") .. to, nil, position.x, position.z)
      end
    end
  end
  return best
end

--- Where a weapon ended, said against the campaign: the nearest target and its distance, or — none within
--- `IMPACT_TARGET_RADIUS` — the nearest zone.
--- @param point table `{ x, z }`
--- @return string
function veafCampaignOps.describeWeaponEnd(point)
  local target = veafCampaignOps.nearestTarget(point)
  if target and target.distance <= veafCampaignOps.IMPACT_TARGET_RADIUS then
    return string.format(
      "%d m from %s%s",
      math.floor(target.distance),
      target.label,
      target.zone and string.format(" in [%s]", target.zone) or ""
    )
  end
  local zone, zoneDistance = nil, nil
  for _, candidate in ipairs(veafCampaign.zoneList) do
    local d = candidate.placed and distance2d(candidate:getCenter(), point)
    if d and (not zoneDistance or d < zoneDistance) then
      zone, zoneDistance = candidate, d
    end
  end
  local text = string.format("x=%d z=%d", math.floor(point.x), math.floor(point.z))
  if zone then
    text = string.format("%d m from [%s]", math.floor(zoneDistance), zone.name)
  end
  return string.format("%s, no target within %d m", text, veafCampaignOps.IMPACT_TARGET_RADIUS)
end

--- Whether a unit or building recorded as dead still counts as a target of an impact that has just happened.
local function diedJustNow(name)
  local when = veafCampaignOps.lastDeath[name]
  return when ~= nil and timer.getTime() - when <= veafCampaignOps.IMPACT_LOSS_WINDOW
end

--- The life left of a DCS unit as a percent of its initial life, or "dead" or "life ?".
--- @param unit table|nil the DCS unit (nil: it is not in the world)
--- @return string
local function unitLifeText(unit)
  if not unit then
    return "dead"
  end
  local okExist, exists = pcall(unit.isExist, unit)
  if not (okExist and exists) then
    return "dead"
  end
  local okLife, life = pcall(unit.getLife, unit)
  if not (okLife and type(life) == "number") then
    return "life ?"
  end
  if life < 1 then
    return "dead"
  end
  local okInitial, initial = false, nil
  if unit.getLife0 then
    okInitial, initial = pcall(unit.getLife0, unit)
  end
  if not (okInitial and type(initial) == "number" and initial > 0) then
    return "life ?"
  end
  return string.format("%d%%", math.floor(100 * life / initial + 0.5))
end

--- The life left of a standing building: DCS gives the life left of a static and no initial life, so the percent is
--- told against the measured life of its type (`STRUCTURE_LIFE`), and says so.
--- @param name string the static's DCS name
--- @param structureType string
--- @return string
local function structureLifeText(name, structureType)
  local okStatic, static = pcall(StaticObject.getByName, name)
  if not (okStatic and static) then
    return "dead"
  end
  local okExist, exists = pcall(static.isExist, static)
  if not (okExist and exists) then
    return "dead"
  end
  local okLife, life = pcall(static.getLife, static)
  if not (okLife and type(life) == "number") then
    return "life ?"
  end
  if life < 1 then
    return "dead"
  end
  local initial = veafCampaignOps.STRUCTURE_LIFE[structureType]
  if not initial then
    return string.format("life ? (%d left)", math.floor(life))
  end
  return string.format("%d%% of %d (table)", math.floor(100 * life / initial + 0.5), initial)
end

--- Every target within `radius` of a point, nearest first: standing buildings, garrison units, convoy units — and
--- those that died a moment ago (the blast being told). Each carries `read()`, which tells its life when asked.
--- @param point table `{ x, z }`
--- @param radius number
--- @return table list of `{ label, zone, distance, read }`
function veafCampaignOps.targetsNear(point, radius)
  local found = {}
  local function consider(label, zone, x, z, read)
    local d = distance2d(point, { x = x, z = z })
    if d <= radius then
      table.insert(found, { label = label, zone = zone, distance = d, read = read })
    end
  end
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed then
      for index, structure in ipairs(zone.entry.structures or {}) do
        local name = veafCampaign.structureName(zone, index)
        if structure.alive or diedJustNow(name) then
          consider(tostring(structure.type), zone.name, structure.x, structure.z, function()
            return structureLifeText(name, structure.type)
          end)
        end
      end
      for _, group in ipairs(zone.entry.garrison or {}) do
        for index, unit in ipairs(group.units) do
          local name = veafCampaign.unitName(group, index)
          local where = (unit.alive or diedJustNow(name)) and zone:unitPoint(group, index)
          if where then
            consider(tostring(unit.type), zone.name, where.x, where.z, function()
              return unitLifeText(Unit.getByName(name))
            end)
          end
        end
      end
    end
  end
  for _, record in ipairs(veafCampaign.convoys) do
    for _, unit in ipairs(veafCampaign.convoyUnits(record)) do
      local ok, position = pcall(unit.getPoint, unit)
      if ok and type(position) == "table" then
        local ok2, typeName = pcall(unit.getTypeName, unit)
        local to = record.to and string.format(" of the convoy to [%s]", record.to) or " of a convoy"
        consider((ok2 and typeName or "unit") .. to, nil, position.x, position.z, function()
          return unitLifeText(unit)
        end)
      end
    end
  end
  table.sort(found, function(a, b)
    return a.distance < b.distance
  end)
  return found
end

--- One line: the targets around an impact, nearest first, each with its distance and its life now (capped).
--- @param targets table from `targetsNear`
--- @return string
function veafCampaignOps.describeLifeAfter(targets)
  local parts = {}
  for index, target in ipairs(targets) do
    if index > veafCampaignOps.IMPACT_LIST_CAP then
      table.insert(parts, string.format("… and %d more", #targets - veafCampaignOps.IMPACT_LIST_CAP))
      break
    end
    local zone = target.zone and string.format(" in [%s]", target.zone) or ""
    table.insert(parts, string.format("%s%s %d m %s", target.label, zone, math.floor(target.distance), target.read()))
  end
  return table.concat(parts, ", ")
end

--- Follow a released weapon to where it ends, then hand `onEnd` its last point: the shot is logged where the aircraft
--- was, which tells nothing about the impact (2026-11-29: 24 Mk-84 left over 4.7 km of track, the runway hit, no unit
--- killed).
--- @param weapon table the DCS weapon
--- @param started number when it left
--- @param onEnd function called once with `(last, flying)`: its last known point (nil if none could be read), and whether it
--- was still in the air when the tracking stopped
local function trackWeapon(weapon, started, onEnd)
  local last = nil
  local function remember()
    local okPoint, point = pcall(weapon.getPoint, weapon)
    if okPoint and type(point) == "table" then
      last = point
    end
  end
  remember()
  local function look()
    local ok, exists = pcall(weapon.isExist, weapon)
    if ok and exists then
      remember()
      if timer.getTime() - started < veafCampaignOps.BOMB_TRACK_MAX then
        veaf.scheduleFunction(look, nil, timer.getTime() + veafCampaignOps.BOMB_TRACK_STEP)
        return
      end
    end
    onEnd(last, ok and exists)
  end
  veaf.scheduleFunction(look, nil, started + veafCampaignOps.BOMB_TRACK_STEP)
end

--- Whether a weapon is a bomb or a missile: a burst of gun shells or a salvo of rockets would be hundreds of lines.
local function isBombOrMissile(weapon)
  if type(weapon) ~= "table" or not weapon.getDesc then
    return false
  end
  local ok, desc = pcall(weapon.getDesc, weapon)
  local category = ok and type(desc) == "table" and desc.category
  return category == Weapon.Category.BOMB or category == Weapon.Category.MISSILE
end

--- Follow a bomb or a missile of any shooter to its end and tell where it fell: against the aim for a campaign bomber
--- (the line it always had), and against the nearest target for all (FEAT-CAMPAIGN-IMPACT-LOG).
local function trackShot(event, flight, shooter)
  local weapon = event.weapon
  local okName, typeName = pcall(weapon.getTypeName, weapon)
  local weaponName = event.weaponName or (okName and typeName) or "a weapon"
  local shooterName = eventUnitName(event.initiator) or eventUnitName(shooter) or "unknown"
  local okPlayer, player = false, nil
  if shooter and shooter.getPlayerName then
    okPlayer, player = pcall(shooter.getPlayerName, shooter)
  end
  local who = (okPlayer and player) and (shooterName .. " (player)") or shooterName
  trackWeapon(weapon, timer.getTime(), function(last, flying)
    if flight and flight.role == "bomber" and flight.aim and last then
      veafCampaign.debug("FLIGHT", "%s: a bomb falls %s", flight.name, veafCampaignOps.describeImpact(last, flight.aim))
    end
    if not last then
      veafCampaign.debug("FLIGHT", "%s fired by %s ends at a place that cannot be read", weaponName, who)
    elseif flying then
      veafCampaign.debug(
        "FLIGHT",
        "%s fired by %s is still flying after %d s, last seen %s",
        weaponName,
        who,
        veafCampaignOps.BOMB_TRACK_MAX,
        veafCampaignOps.describeWeaponEnd(last)
      )
    else
      veafCampaign.debug("FLIGHT", "%s fired by %s ends %s", weaponName, who, veafCampaignOps.describeWeaponEnd(last))
      -- the life is read once, a moment after the end: the blast's damage is not applied at the instant of the end
      local targets = veafCampaignOps.targetsNear(last, veafCampaignOps.IMPACT_TARGET_RADIUS)
      if #targets > 0 then
        veaf.scheduleFunction(function()
          veafCampaign.debug(
            "FLIGHT",
            "%s fired by %s, life after the blast: %s",
            weaponName,
            who,
            veafCampaignOps.describeLifeAfter(targets)
          )
        end, nil, timer.getTime() + veafCampaignOps.IMPACT_LIFE_DELAY)
      end
    end
  end)
end

--- Where a point lies from an aircraft, along its track: ahead or behind, right or left, above or below, in metres.
--- @param aircraft table `{ point, velocity }`, two vec3
--- @param point table a vec3
--- @return string
function veafCampaignOps.describeClearance(aircraft, point)
  local vx, vz = aircraft.velocity.x, aircraft.velocity.z
  local speed = math.max(0.001, math.sqrt(vx * vx + vz * vz))
  local fx, fz = vx / speed, vz / speed
  local dx, dz = point.x - aircraft.point.x, point.z - aircraft.point.z
  -- x is north and z east (docs/agents/dcs-coordinates.md): the right of a heading (fx, fz) is (-fz, fx)
  local ahead, right, above = dx * fx + dz * fz, dx * -fz + dz * fx, point.y - aircraft.point.y
  local function side(value, positive, negative)
    return string.format("%d m %s", math.floor(math.abs(value) + 0.5), value >= 0 and positive or negative)
  end
  return string.format("%s, %s, %s", side(ahead, "ahead", "behind"), side(right, "right", "left"), side(above, "above", "below"))
end

--- Log a campaign bomber and its nearest bomb every second from its release until `RELEASE_TRACK_SECONDS` after its
--- last one (FIX-CAMPAIGN-BOMBER-OWN-BOMB): its altitude, heading, climb and speed tell whether it turns, climbs or
--- dives into its bombs, and the bomb's place against its track whether a bomb rises to it.
--- @param unitName string the bomber's unit name: each aircraft of a group has its own track
--- @param bomber table the DCS unit
--- @param weapon table the DCS weapon just released
local function followRelease(unitName, bomber, weapon)
  local now = timer.getTime()
  local track = veafCampaignOps.releaseTracks[unitName]
  if track then
    table.insert(track.weapons, weapon)
    track.untilTime = now + veafCampaignOps.RELEASE_TRACK_SECONDS
    return
  end
  track = { started = now, untilTime = now + veafCampaignOps.RELEASE_TRACK_SECONDS, weapons = { weapon } }
  veafCampaignOps.releaseTracks[unitName] = track
  local function look()
    local okExists, exists = pcall(bomber.isExist, bomber)
    local okPoint, point = pcall(bomber.getPoint, bomber)
    local okVelocity, velocity = pcall(bomber.getVelocity, bomber)
    if not (okExists and exists and okPoint and okVelocity and type(point) == "table" and type(velocity) == "table") then
      veafCampaignOps.releaseTracks[unitName] = nil
      return
    end
    local aircraft = { point = point, velocity = velocity }
    local nearest, nearestDistance, flying = nil, nil, {}
    for _, bomb in ipairs(track.weapons) do
      local okBomb, bombExists = pcall(bomb.isExist, bomb)
      local okBombPoint, bombPoint = false, nil
      if okBomb and bombExists then
        okBombPoint, bombPoint = pcall(bomb.getPoint, bomb)
      end
      if okBombPoint and type(bombPoint) == "table" then
        table.insert(flying, bomb)
        local dx, dy, dz = bombPoint.x - point.x, bombPoint.y - point.y, bombPoint.z - point.z
        local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
        if not nearestDistance or distance < nearestDistance then
          nearest, nearestDistance = bombPoint, distance
        end
      end
    end
    track.weapons = flying
    local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z)
    local heading = math.floor(math.deg(math.atan2(velocity.z, velocity.x)) + 360.5) % 360
    veafCampaign.debug(
      "FLIGHT",
      "%s, %d s after its release: %d m, heading %d, %s %.1f m/s, %d m/s; %s",
      unitName,
      math.floor(timer.getTime() - track.started + 0.5),
      math.floor(point.y + 0.5),
      heading,
      velocity.y >= 0 and "climbing" or "descending",
      math.abs(velocity.y),
      math.floor(speed + 0.5),
      nearest and string.format("nearest of %d bomb(s): %s", #flying, veafCampaignOps.describeClearance(aircraft, nearest))
        or "no bomb of it in the air"
    )
    if timer.getTime() + 1 > track.untilTime + 0.001 then
      veafCampaignOps.releaseTracks[unitName] = nil
      return
    end
    veaf.scheduleFunction(look, nil, timer.getTime() + 1)
  end
  veaf.scheduleFunction(look, nil, now + 1)
end

--- A weapon released, a kill, a landing, a crash: told when a campaign aircraft is in it.
function veafCampaignOps.onFlightEvent(event)
  if type(event) ~= "table" then
    return
  end
  -- veafEventHandler hands a data table: its type under `type`, the DCS objects under `dcs…`
  local id = event.type and event.type.id or event.id
  -- a death is remembered whether debugging or not: it tells a group destroyed from a group gone (ticket 09)
  local dead = nil
  if id == world.event.S_EVENT_CRASH or id == world.event.S_EVENT_DEAD then
    dead = eventUnitName(event.initiator) or eventUnitName(event.dcsInitiator)
  elseif id == world.event.S_EVENT_KILL then
    dead = eventUnitName(event.target) or eventUnitName(event.dcsTarget)
  end
  if type(dead) == "string" then
    veafCampaignOps.deaths[dead:match("^(.-) #%d+$") or dead] = true
    veafCampaignOps.lastDeath[dead] = timer.getTime()
  end
  -- what a flight shot down, debugging or not: an automatic CAP that killed is no failure (`reviewFriendlyCaps`)
  if id == world.event.S_EVENT_KILL and not isScenery(event.dcsTarget or event.target) then
    local killer = veafCampaignOps.flightOf(eventUnitName(event.initiator) or eventUnitName(event.dcsInitiator))
    if killer then
      killer.kills = (killer.kills or 0) + 1
    end
  end
  if not veafCampaign.debugging() then
    return
  end
  local shooter = event.dcsInitiator or event.initiator
  local flight = veafCampaignOps.flightOf(eventUnitName(event.initiator) or eventUnitName(shooter))
  local victim = veafCampaignOps.flightOf(eventUnitName(event.target))
  if id == world.event.S_EVENT_SHOT and isBombOrMissile(event.weapon) then
    trackShot(event, flight, shooter)
    if flight and flight.role == "bomber" and shooter and shooter.getVelocity then
      followRelease(eventUnitName(event.initiator) or eventUnitName(shooter) or flight.name, shooter, event.weapon)
    end
  end
  if flight and id == world.event.S_EVENT_SHOT then
    local weapon = event.weaponName
      or (event.weapon and event.weapon.getTypeName and select(2, pcall(event.weapon.getTypeName, event.weapon)))
    local point = shooter and shooter.getPoint and select(2, pcall(shooter.getPoint, shooter))
    local away = (type(point) == "table" and flight.aim) and math.floor(distance2d(point, flight.aim)) or nil
    -- what it has left: the true count, and two releases never write the same line, which DCS would fold into one
    local left = nil
    local ok, ammo = false, nil
    if shooter and shooter.getAmmo then
      ok, ammo = pcall(shooter.getAmmo, shooter)
    end
    if ok then
      left = 0
      for _, item in ipairs(type(ammo) == "table" and ammo or {}) do
        if not (item.desc and item.desc.category == Weapon.Category.SHELL) then
          left = left + (item.count or 0)
        end
      end
    end
    -- and where it fires from: 33 releases logged 50 km from the aim where David saw them on the target (2026-11-16)
    local near, nearDistance = nil, nil
    if type(point) == "table" then
      for _, zone in ipairs(veafCampaign.zoneList) do
        local d = zone.placed and distance2d(point, zone:getCenter())
        if d and (not nearDistance or d < nearDistance) then
          near, nearDistance = zone.name, d
        end
      end
    end
    veafCampaign.debug(
      "FLIGHT",
      "%s releases %s%s%s%s",
      describe(event.initiator),
      tostring(weapon),
      away and string.format(", %d m from its aim", away) or "",
      near and string.format(", near [%s] %d km", near, math.floor(nearDistance / 1000)) or "",
      left and string.format(", %d left", left) or ""
    )
  elseif id == world.event.S_EVENT_KILL and (flight or victim) and not isScenery(event.dcsTarget or event.target) then
    veafCampaign.debug("FLIGHT", "%s kills %s", describe(event.initiator, flight), describe(event.target, victim))
  elseif flight and id == world.event.S_EVENT_LAND then
    -- a landing off any airfield has no place: "lands at nil" (2026-11-16)
    local place = eventUnitName(event.place)
    local point = shooter and shooter.getPoint and select(2, pcall(shooter.getPoint, shooter))
    local where = place and ("at " .. tostring(place)) or "in the open"
    if not place and type(point) == "table" then
      local near, nearDistance = nil, nil
      for _, zone in ipairs(veafCampaign.zoneList) do
        local d = zone.placed and distance2d(point, zone:getCenter())
        if d and (not nearDistance or d < nearDistance) then
          near, nearDistance = zone.name, d
        end
      end
      if near then
        where = string.format("in the open, %d km from [%s]", math.floor(nearDistance / 1000), near)
      end
    end
    veafCampaign.debug("FLIGHT", "%s lands %s", describe(event.initiator, flight), where)
  elseif flight and (id == world.event.S_EVENT_CRASH or id == world.event.S_EVENT_DEAD) then
    veafCampaign.debug("FLIGHT", "%s is lost", describe(event.initiator, flight))
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- AWACS and tankers: the SUPPORT module holds them, the campaign tells it where the threats and the front are
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- The threats an asset of a side weighs in a campaign: every enemy zone with a garrison, at the reach measured on
--- its missiles while awake and remembered while asleep — a zone that goes to sleep keeps its threat, so a SAM that
--- wakes and sleeps does not move the AWACS (David, 2026-11-17).
--- @param dcsSide number the asset's coalition
--- @return table `{ { center, reach, name } }`
function veafCampaignOps.supportThreats(dcsSide)
  local side = dcsSide == coalition.side.RED and "red" or "blue"
  local enemy = veafCampaign.enemyOf(side)
  local threats = {}
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy and zone.entry.garrison then
      local center = zone:getCenter()
      table.insert(threats, { center = { x = center.x, z = center.z }, reach = veafCampaignOps.threatRange(zone), name = zone.name })
    end
  end
  return threats
end

--- How near the threat an asset of a side may hold: no nearer than the side's own zone nearest that threat — over
--- its territory, never ahead of its front.
function veafCampaignOps.supportFront(dcsSide, _, threat)
  local side = dcsSide == coalition.side.RED and "red" or "blue"
  local front = nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == side then
      local d = distance2d(zone:getCenter(), threat.center)
      if not front or d < front then
        front = d
      end
    end
  end
  return front
end

--- Give the SUPPORT module the campaign's threats, front and voice, when the mission runs it.
function veafCampaignOps.feedSupport()
  if not veafSupport then
    return
  end
  veafSupport.threatSource = veafCampaignOps.supportThreats
  veafSupport.frontLimit = veafCampaignOps.supportFront
  veafSupport.tell = function(dcsSide, text)
    local side = dcsSide == coalition.side.RED and "red" or "blue"
    veafCampaign.announce(side, side, text, 20)
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Hunter (ticket 05)
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- A kill: if a player of the players' side made it, count it towards the Hunter.
function veafCampaignOps.onKill(event)
  local kill = veafCampaign.readPlayerKill(event)
  if veafCampaign.over or not kill or not veafCampaign.setting("hunter", "enabled") then
    return
  end
  local killer, player = kill.unit, kill.player
  if veafCampaignOps.isSpared(killer) then
    -- as Foothold: no Hunter on a helicopter or an attack airplane, which could not fight it off
    return
  end
  local books = veafCampaignOps.hunted[player]
  if not books then
    local ground, air = veafCampaign.setting("hunter", "ground_kills"), veafCampaign.setting("hunter", "air_kills")
    books = { ground = 0, air = 0, groundNeeded = math.random(ground, 2 * ground), airNeeded = math.random(air, 2 * air) }
    veafCampaignOps.hunted[player] = books
  end
  if kill.air then
    books.air = books.air + 1
  else
    books.ground = books.ground + 1
  end
  if books.spent or (books.ground < books.groundNeeded and books.air < books.airNeeded) then
    return
  end
  if math.random(100) <= veafCampaign.setting("hunter", "chance") then
    books.spent = true
    veafCampaignOps.launchHunter(killer, player)
  end
end

--- A player starts a new life: the Hunter's books start again.
function veafCampaignOps.onBirth(event)
  local _, player = veafCampaign.playerUnitOf(event)
  if player then
    veafCampaignOps.hunted[player] = nil
  end
end

--- Scramble two enemy fighters at a player, from the enemy airfield zone nearest him.
function veafCampaignOps.launchHunter(unit, player)
  local enemy = veafCampaign.enemyOf(veafCampaign.playerSide())
  local point = unit:getPoint()
  local origin, best = nil, nil
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.owner == enemy and zone.entry.airbase then
      local d = distance2d(zone:getCenter(), point)
      if (not best or d < best) and veafCampaignOps.canTakeOffFrom(enemy, zone) then
        origin, best = zone, d
      end
    end
  end
  local group = unit:getGroup()
  if not (origin and group) then
    return nil
  end
  local spawned = veafCampaignOps.paidSortie(enemy, veafCampaignOps.flightPrice(enemy, "cap"), "the Hunter", function()
    return veafCampaignOps.spawnFlight(
      enemy,
      "cap",
      origin,
      "campaign_intercept",
      { groupId = group:getID(), target = point },
      veafCampaignOps.CAP_ALTITUDE
    )
  end)
  if spawned then
    veafCampaignOps.counters.hunters = veafCampaignOps.counters.hunters + 1
    veafCampaign.announce(veafCampaign.playerSide(), "intel", veaf.t("campaign.hunter", player, veafCampaign.zoneTitle(origin.name)), 20)
  end
  return spawned
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Loop, self-check, initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Each zone's air defence and the missiles it has left, in the testing period's log: a SAM that stops firing
--- may be empty (2026-11-16) — an empty launcher is still listed, since that is what the line is for.
function veafCampaignOps.reportAirDefences()
  for _, zone in ipairs(veafCampaign.zoneList) do
    if zone.placed and zone.entry.garrison then
      local total, units, order, byType = 0, 0, {}, {}
      for _, group in ipairs(zone.entry.garrison) do
        for unitIndex, record in ipairs(group.units) do
          local unit = record.alive and Unit.getByName(veafCampaign.unitName(group, unitIndex))
          if unit and unit.hasAttribute and unit:hasAttribute("Air Defence") then
            local missiles = 0
            local ok, ammo = pcall(unit.getAmmo, unit)
            for _, item in ipairs(ok and type(ammo) == "table" and ammo or {}) do
              if item.desc and item.desc.category == Weapon.Category.MISSILE then
                missiles = missiles + (item.count or 0)
              end
            end
            if not byType[record.type] then
              byType[record.type] = { units = 0, missiles = 0 }
              table.insert(order, record.type)
            end
            byType[record.type].units = byType[record.type].units + 1
            byType[record.type].missiles = byType[record.type].missiles + missiles
            total, units = total + missiles, units + 1
          end
        end
      end
      if units > 0 then
        local reach, measured = veafCampaignOps.threatRange(zone)
        local parts = {}
        for _, typeName in ipairs(order) do
          local entry = byType[typeName]
          table.insert(parts, string.format("%s%s %d", typeName, entry.units > 1 and (" x" .. entry.units) or "", entry.missiles))
        end
        veafCampaign.debug(
          "AIRDEF",
          "[%s] %s: %d missiles left on %d air defence units (%s), reach %d km%s",
          zone.name,
          tostring(zone.entry.owner),
          total,
          units,
          table.concat(parts, ", "),
          math.floor(reach / 1000),
          measured and "" or " (assumed)"
        )
      end
    end
  end
end

--- One beat, inside veafCampaign's loop.
function veafCampaignOps.beat(now)
  if veafCampaign.debugging() and now >= (veafCampaignOps.nextAirDefenceReport or 0) then
    veafCampaignOps.nextAirDefenceReport = now + veafCampaign.setting("debug_status_seconds")
    veafCampaignOps.reportAirDefences()
  end
  for _, record in ipairs(veafCampaignOps.helicopters) do
    veafCampaignOps.followHelicopter(record, now)
  end
  veafCampaignOps.followFlights(now)
  for _, raid in ipairs(veafCampaignOps.raids) do
    veafCampaignOps.followRaid(raid, now)
  end
  if veafCampaign.over then
    return
  end
  local enemy = veafCampaign.enemyOf(veafCampaign.playerSide())
  local own = veafCampaign.playerSide()
  veafCampaignOps.reviewConcentration(enemy)
  if veafCampaign.sideListed("cap", own) then
    veafCampaignOps.reviewConcentration(own)
  end
  veafCampaignOps.dispatchHelicopters(now)
  veafCampaignOps.maintainCaps(enemy)
  veafCampaignOps.commitCaps(enemy, now)
  veafCampaignOps.launchSweep(enemy, now)
  veafCampaignOps.launchStrike(enemy, now)
  veafCampaignOps.launchRaids(enemy, now)
  if veafCampaign.sideListed("cap", own) then
    veafCampaignOps.maintainCaps(own)
    veafCampaignOps.commitCaps(own, now)
  end
end

--- The self-check's lines for the sorties.
function veafCampaignOps.selfCheck(verdict)
  local c = veafCampaignOps.counters
  local enemy = veafCampaign.enemyOf(veafCampaign.playerSide())
  return {
    verdict(
      c.helicoptersSent == 0 or c.helicoptersLanded > 0 or c.helicoptersFailed == 0,
      "campaign.check.helicopters",
      c.helicoptersSent,
      c.helicoptersLanded,
      c.helicoptersFailed
    ),
    verdict(true, "campaign.check.air", c.flights, veafCampaignOps.flightsUp(enemy, "cap"), veafCampaignOps.wantedCaps(), c.hunters),
    verdict(true, "campaign.check.raids", c.raids, c.raidsDestroyed, c.unpaid),
  }
end

--- Start the sorties of a persistent campaign. Called by veafCampaign.initialize.
function veafCampaignOps.initialize()
  logger():info("Initializing module")
  veafCampaignOps.helicopters, veafCampaignOps.flights, veafCampaignOps.hunted = {}, {}, {}
  veafCampaignOps.nextSupply, veafCampaignOps.nextStrike, veafCampaignOps.strikeCount = {}, {}, 0
  veafCampaignOps.raids, veafCampaignOps.nextRaid = {}, {}
  veafCampaignOps.releaseTracks = {}
  veafCampaignOps.usedNames, veafCampaignOps.nextAirDefenceReport = {}, nil
  veafCampaignOps.capDraws, veafCampaignOps.lastCapRefusal, veafCampaignOps.autoSpent = {}, {}, {}
  veafCampaignOps.concentration = {}
  veafCampaignOps.nextSweepCheck, veafCampaignOps.sweepReadyAt = {}, {}
  veafCampaignOps.feedSupport()
  veafCampaignOps.deaths, veafCampaignOps.groundedFields = {}, {}
  veafCampaignOps.runwayLengths = {}
  veafCampaignOps.counters = {
    helicoptersSent = 0,
    helicoptersLanded = 0,
    helicoptersFailed = 0,
    flights = 0,
    hunters = 0,
    raids = 0,
    raidsDestroyed = 0,
    grounded = 0,
    unpaid = 0,
  }
  table.insert(veafCampaign.beatHooks, veafCampaignOps.beat)
  table.insert(veafCampaign.selfChecks, veafCampaignOps.selfCheck)
  veafCampaignOps.followFighters()
  veafEventHandler.addCallback("veafCampaignOps.onKill", { "S_EVENT_KILL" }, veafCampaignOps.onKill)
  veafEventHandler.addCallback("veafCampaignOps.onBirth", { "S_EVENT_BIRTH" }, veafCampaignOps.onBirth)
  veafEventHandler.addCallback(
    "veafCampaignOps.onFlightEvent",
    { "S_EVENT_SHOT", "S_EVENT_KILL", "S_EVENT_LAND", "S_EVENT_CRASH", "S_EVENT_DEAD" },
    veafCampaignOps.onFlightEvent
  )
  return true
end

--- Size the enemy CAP on the players' fighters in the air, unless the mission already follows a count: a
--- persistent campaign's opposition fixed at a level sent a CAP at helicopters and A-10s alike, and never
--- none (David, 2026-11-16, after Foothold).
function veafCampaignOps.followFighters()
  if not (veafOpposition and veafOpposition.setFollow) or veafOpposition.isNoAircraft() then
    return
  end
  if veafOpposition.follow ~= veafOpposition.FOLLOW_OFF then
    return
  end
  veafOpposition.playersCoalition = veafCampaign.SIDES[veafCampaign.playerSide()]
  veafOpposition.setFollow(veafOpposition.FOLLOW_AIR_TO_AIR)
  logger():info("the enemy CAP follows the players' fighters in the air")
end

veaf.loggers.get(veafCampaignOps.Id):info(veaf.loggers.get(veafCampaignOps.Id):getVersionInfo())
