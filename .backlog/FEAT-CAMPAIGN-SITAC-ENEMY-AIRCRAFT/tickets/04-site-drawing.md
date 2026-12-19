# 04 — The website draws the enemy aircraft

Status: ✅ done — in [VEAF/website-2026#281](https://github.com/VEAF/website-2026/pull/281) (open, not merged yet; 474 tests and the build pass; drawing and hover checked in the browser pane on a fixture). Still to do after the merge and the deploy: the check on veaf.org of the « Done when » (game master, advanced pilot, visitor).

Repository: `VEAF/website-2026`, campaign map.

## What

1. A `units` entry of `kind = "aircraft"` is drawn with an aircraft icon pointed along its `heading`, in the enemy colour, on its own layer (toggle like the other layers).
2. Its label gives the type; its popup gives type, group, altitude in feet, speed in knots, heading, and the MGRS like the other units.
3. The live feed moves it like the players' aircraft.

## Done when

- Frontend tests on the model and the layer.
- Checked on veaf.org: game master sees the red CAP, advanced pilot only when our AWACS sees it, visitor never.
