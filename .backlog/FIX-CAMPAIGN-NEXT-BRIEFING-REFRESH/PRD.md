# FIX-CAMPAIGN-NEXT-BRIEFING-REFRESH — `campaign next` on an existing mission folder can rewrite the DCS briefing, and says when it is stale

Status: ✅ done

Origin: renaming the Israel campaign to « Le Rameau d'Olivier » (2026-12-21). `campaign next` on the existing mission folder kept the old operation name in the DCS briefing; the session had to delete the folder and recreate it. David asked for this lot on 2026-12-21 (« Oui, crée-le »).

## The defect

`prepare_next_mission` (`campaign_manager/next_mission.py`, about l.813) calls `set_briefing` only when it creates the mission folder.
A refresh leaves the briefing alone on purpose, since what a mission maker typed on top of it is design.
So a change to `briefing.yaml` or to `campaign.name` never reaches the DCS briefing (`sortie`, `situation`, `blue_task`) of a folder that already exists, and nothing says so.
It bites every persistent campaign, whose single mission folder is refreshed for its whole life.

## Decision (default, with its reason)

Keep the refresh conservative, and make the stale briefing visible and fixable:
- on a refresh, compare the stored fields with what `dcs_briefing` produces now; when they differ, warn and name the option below;
- a new option `campaign next --refresh-briefing` rewrites the three fields from `briefing.yaml`, on a folder that exists.

*Why not rewrite always:* it would erase a briefing typed by hand in the Mission Editor, which the current rule protects.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [Warn on a stale DCS briefing and add `--refresh-briefing`](tickets/01-refresh-briefing.md) | ✅ |

One branch, one PR.

## What was built

A field `briefing.yaml` no longer gives is left as it is: nothing tells a text of the template from an old one of ours.
With an error in `briefing.yaml`, `--refresh-briefing` is refused and the briefing is not compared.
The stored text is compared with the briefing in French and in English, so a refresh in the other language calls nothing stale.
