-- Slope probe for ticket 01. Run in a DCS mission on the Syria map (mission environment: dcs-serve /api/exec, or the
-- fiddle hook on port 12080). NOT RUN YET: written 2026-12-07 without a DCS session, see the ticket.
--
-- 1. `slopeProbe.at(x, z)`        -> slope in degrees around a point, at 5, 15 and 30 m (the footprint of one launcher,
--                                    then of a battery), plus the surface type. Use it on waypoint 9's coordinates.
-- 2. `slopeProbe.find(x, z, R)`   -> for each target slope (0, 3, 6, 9, 12, 15, 20 degrees) the nearest LAND spot within R m
--                                    of (x, z) whose 30 m footprint has that slope (+- 1 degree).
-- 3. `slopeProbe.spawnIris(spot)` -> spawn the IRIS-T SLM group (STR, CP, 4 LN) on a spot, and print each unit's own slope.
--
-- Coordinates are DCS runtime ones: x = northing, z = easting (docs/agents/dcs-coordinates.md). `land.getHeight` takes a
-- vec2 whose `y` is the easting.
slopeProbe = {}

local function h(x, z)
  return land.getHeight({ x = x, y = z })
end

--- Steepest slope in degrees between the centre and 8 points at radius `r`.
function slopeProbe.slope(x, z, r)
  local h0, worst = h(x, z), 0
  for i = 0, 7 do
    local a = i * math.pi / 4
    local rise = math.abs(h(x + r * math.cos(a), z + r * math.sin(a)) - h0)
    worst = math.max(worst, math.deg(math.atan(rise / r)))
  end
  return worst
end

function slopeProbe.at(x, z)
  return string.format(
    "h=%.1f m  slope@5m=%.1f  @15m=%.1f  @30m=%.1f deg  surface=%s",
    h(x, z), slopeProbe.slope(x, z, 5), slopeProbe.slope(x, z, 15), slopeProbe.slope(x, z, 30), tostring(land.getSurfaceType({ x = x, y = z }))
  )
end

function slopeProbe.find(x, z, radius)
  local targets, found = { 0, 3, 6, 9, 12, 15, 20 }, {}
  for dx = -radius, radius, 25 do
    for dz = -radius, radius, 25 do
      local px, pz = x + dx, z + dz
      if land.getSurfaceType({ x = px, y = pz }) == land.SurfaceType.LAND then
        local s, d = slopeProbe.slope(px, pz, 30), math.sqrt(dx * dx + dz * dz)
        for _, t in ipairs(targets) do
          if math.abs(s - t) <= 1 and (not found[t] or d < found[t].d) then
            found[t] = { x = px, z = pz, d = d, slope = s }
          end
        end
      end
    end
  end
  local lines = {}
  for _, t in ipairs(targets) do
    local f = found[t]
    table.insert(lines, f and string.format("%2d deg: x=%.0f z=%.0f (%.1f deg, %.0f m away)", t, f.x, f.z, f.slope, f.d) or string.format("%2d deg: none", t))
  end
  return table.concat(lines, "\n")
end

local IRIS = { "CHAP_IRISTSLM_STR", "CHAP_IRISTSLM_CP", "CHAP_IRISTSLM_LN", "CHAP_IRISTSLM_LN", "CHAP_IRISTSLM_LN", "CHAP_IRISTSLM_LN" }

function slopeProbe.spawnIris(spot, name)
  local units, report = {}, {}
  for i, t in ipairs(IRIS) do
    local ux, uz = spot.x, spot.z + (i - 1) * 25
    table.insert(units, { x = ux, y = uz, type = t, name = string.format("%s #%d", name, i), heading = 0, skill = "High" })
    table.insert(report, string.format("#%d %s under-unit slope@5m=%.1f", i, t, slopeProbe.slope(ux, uz, 5)))
  end
  veaf.addGroup({ country = country.id.USA, category = "GROUND_UNIT", name = name, hidden = false, units = units })
  return table.concat(report, "\n")
end

return "slopeProbe loaded"
