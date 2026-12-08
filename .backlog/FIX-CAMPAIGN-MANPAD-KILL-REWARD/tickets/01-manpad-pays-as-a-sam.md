# 01 — A MANPAD kill ranks and pays as a `SAM`

Status: ✅ done

`veafCampaignEconomy.killStat` returns `SAM` for a unit with the DCS attribute `MANPADS` (shooter) or `MANPADS AUX` (C2 post), before testing `Infantry`. Done when the tests in `TestCampaignGroundKill` (`test_veafCampaignLive.lua`) pass: shooter found by name, post found by name, shooter gone by name, shooter found by its type, and an ordinary infantryman still `Infantry` (+10).
