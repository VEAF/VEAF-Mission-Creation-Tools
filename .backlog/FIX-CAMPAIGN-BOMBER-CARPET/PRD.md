# FIX-CAMPAIGN-BOMBER-CARPET — a bomber raid must destroy something

Status: ⬜ ready

Flight check: on the Campagne server, a bought bomber raid on a zone kills units of its garrison.

Origin: Rex, 2026-11-29: "Les bombardiers ne font rien ? Il a largué des bombes sur la piste, aucune unité n'a été détruite", and "ça pourrait être sympa d'utiliser des JDAM pour que ça tape vraiment ce qu'il y a au sol".

## Read (2026-11-30)

One raid in the log of 2026-11-29: a blue B-1B from Hatay on Aleppo (bought for 1 300 credits, 17:35 UTC).
It released its 24 Mk-84 in 16 s, from 9 775 m to 5 065 m of its aim (`releases Mk_84, … m from its aim`): the bombs left the aircraft over 4.7 km of track, in salvos of three, not over the `CARPET_LENGTH = 100` m of `veafCampaignOps.lua` (line 178, set by David on 2026-11-16 to hit "tight on the target").
The log gives the aircraft's position, not the impacts: where the bombs fell is not known yet.
The bomber was shot down at 18:03 on its way home.

## Decided

| Ticket | What |
|---|---|
| [01](tickets/01-measure-the-carpet.md) | Measure where the bombs fell and why the carpet is long |
| [02](tickets/02-hit-the-garrison.md) | Make the raid hit the garrison |
