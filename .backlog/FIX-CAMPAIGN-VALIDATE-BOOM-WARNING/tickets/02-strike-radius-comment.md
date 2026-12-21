# 02 — The `strike_radius` comment matches the code

Status: ⬜ ready

`src/scripts/veaf/veafCampaign.lua` l.269 says a strike on a convoy **or an area** searches `strike_radius` metres around its aim. The code uses `strike_radius` only for a strike on a convoy; an area has its own radius. Fix the comment only (Lua, comment-only: no test needed). Check the doc says the same (PR #1548 already fixed it).
