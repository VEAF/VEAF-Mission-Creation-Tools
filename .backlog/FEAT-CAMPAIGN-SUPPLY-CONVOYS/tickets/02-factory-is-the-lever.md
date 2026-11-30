# 02 — The factory that feeds a cluster is shown, and says what it feeds

Status: ✅ done
Type: feature

## Read

Rex, 2026-11-29: zones cut off from the rest of the map "se répare[nt] à 100 %", then "Ah bah j'ai rien dit, Al Saphira c'est une usine". A zone fed by a factory in its own cluster is repaired by design; the map and the network text do not make the factory the obvious target (`veafCampaignLogistics.networkText`, `campaign.network.zone` / `campaign.network.cut`).

A zone no source reaches is also repaired today, after `network.isolated_seconds` (3600 s, `dispatchDeliveries`), at its own cost. That is a second reason a cut-off cluster heals.

## To do

- Decide with the measurement of the Campagne save: which zones are factories, which clusters they feed.
- The network text (and the map drawing of a factory zone) says "factory: feeds X, Y, Z", and a zone's line says which factory feeds it.
- A zone that no source reaches is not repaired (David's rule to confirm at the go: reco, a cut-off zone is never repaired by the network; players' CTLD supplies still work). `network.isolated_seconds` stays as a setting that turns the rule off when set.
- Tests: a cut-off zone gets no delivery; a zone fed by a factory still does; the text names the factory.
- Docs (FR and EN): the campaign page, the network section. CHANGELOG entry.

## Done when

A player reads from the map and the network text which factory keeps a cluster alive, and a cluster with no factory stays damaged; with tests.

## Flight check

On the Campagne server: destroy the factory of a cluster, and its zones stay damaged.

## Done (2026-11-30)

- The network text (`veafCampaignLogistics.networkText`): a factory's line says "factory, feeds X, Y" (nearest first, `veafCampaignLogistics.fedBy`), "factory down" with no building standing, "feeds no other zone" when it reaches nobody; a zone fed by a factory says "N min from the Z factory" (a depot keeps the old wording); a cut-off zone says "stays damaged until a factory reaches it" while the rule is on.
- The F10 label of a factory (`VeafCampaignZone:kindSuffix`) adds "feeds X, Y". It is redrawn with the zone's other events, not at every beat: a capture elsewhere changes the list at the factory's next redraw. The network menu is always current.
- A zone no source reaches is not ordered a delivery and nothing is paid (`dispatchDeliveries`), said once in the debug log. `network.isolated_seconds` is absent by default (Lua defaults, shipped `campaign.yaml`, where it is a comment) and turns the old rule back on when set.
- Both sides, blue's included: a blue zone no blue factory (Payas, in the Oronte campaign) or depot reaches stays damaged too; the players' CTLD supplies keep working.
- Not done: the Campagne server's own `campaign.yaml` (outside this repository) carries `isolated_seconds: 3600` if it was copied from the shipped default; the line must be removed there for the rule to apply.
- Tests: `TestCampaignNetwork` in `test_veafCampaignV15.lua`. Docs: `PERSISTENT_CAMPAIGN` FR and EN.
