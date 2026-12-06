# 01 — Announce a rebuilt factory building to the enemy

Status: ✅ done
Type: fix
Files: `src/scripts/veaf/veafCampaign.lua` (`veafCampaign.deliver`), `src/scripts/veaf/veafI18n.lua` (`campaign.factory_rebuilt_enemy`), `test/lua/test_veafCampaignV15.lua`

When a delivery rebuilds a factory building (`repairStructure` returns true), the other side gets an "Intelligence" announcement, 20 s: "<zone> : un bâtiment d'usine est reconstruit (N sur 3 debout)." / "<zone>: a factory building has been rebuilt (N of 3 standing)." The side that delivers keeps its own announcement; a garrison mended alone tells the enemy nothing.
Tests: the rebuild announces to the enemy once, as intelligence, with the standing count, and the deliverer still hears its own; a garrison mended alone sends nothing to the enemy.
