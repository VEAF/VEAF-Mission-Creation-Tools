# 02 — The factory that feeds a cluster is shown, and says what it feeds

Status: ⬜ ready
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
