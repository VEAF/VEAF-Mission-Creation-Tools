# 01 — A red raid never targets a civilian site

Status: ⬜ ready

`veafCampaignOps.raidTarget` aims at the zone with the most standing buildings and does not set a `kind: civilian` zone apart. In the Israel campaign it picked the refugee camp: a guided-bomb raid would raze it and fail `defend_site`.
Leave civilian zones out of the automatic raid target choice (a directed attack may still aim at one on purpose: that is its job). Test: a campaign whose richest blue zone is civilian sends its raid elsewhere.
