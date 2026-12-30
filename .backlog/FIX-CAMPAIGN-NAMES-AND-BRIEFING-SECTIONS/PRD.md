# FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS — a zone's `display_name` reaches the game, and a persistent campaign's dossier shows every section of `briefing.yaml`

Status: ✅ done

Origin: rebuilding « Le Rameau d'Olivier » (2026-12-21). The dossier called three red factories « Centrale de Hadera », « Raffinerie d'Ashdod », « Centrale d'Ashkelon », while the game showed « Hadera », « Ashdod », « Ashkelon »; and two warnings written for the pilots in `briefing.yaml` were never shown. David asked for this lot on 2026-12-21 (« Oui, crée-le »).

## The defects

1. `CampaignZone.display_name` (`campaign_manager/models.py`, l.162) feeds the dossier, the kneeboard pages and the strategic situation text, but `mission_data` (`campaign_manager/next_mission.py`, l.92) does not pass it to the scripts: it is absent from `veafCampaign.data` in `veaf-config.lua`. The F10 map, the Campaign menu and the website map built from the mission state show the zone's `name` only. The pilot reads one name in the dossier and another in the game.
2. `briefing_prose.py` reads and validates `intent`, `objectives` and `concept`, and the multi-mission deck (`briefing_deck.py`, l.629-631) shows them. The persistent campaign's dossier (`theatre_dossier.py`) and the DCS briefing read only `mission`, `situation`, `axes` and `rules_of_engagement`. The three other sections are silently dropped, and `campaign validate` says nothing. In the Rameau, `concept.attention` held « a failed objective stays failed » and the Patriot/Hawk stand-ins for Arrow, David's Sling and Iron Dome: no pilot ever saw them.

## Decisions (defaults, with their reason)

- **01:** the scripts receive the label and show it wherever a pilot reads a zone (F10 marks, Campaign menu, messages); `name` stays the key of the state, the objectives and the connections, so a rename of `display_name` never resets a campaign. *Why:* the dossier and the game must name a place the same way, and the key must not move with a cosmetic change.
- **02:** the persistent dossier shows `intent` and `concept` (with its `attention` paragraphs) the way the multi-mission deck does; `objectives` too, unless it duplicates the generated objectives page, in which case `campaign validate` warns that the section is not shown in a persistent campaign. *Why:* a text written for the pilots must reach them, or the author must be told it will not.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [A zone's `display_name` reaches the scripts and the game](tickets/01-display-name-in-game.md) | ✅ |
| 02 | [The persistent dossier shows `intent`, `objectives` and `concept`, or `validate` warns](tickets/02-briefing-sections-persistent.md) | ✅ |

One branch, one PR.

## What was built

- The website reads the zones from the `sitac` block and shows `name`: the block now carries `label`, and showing it is a change of the website, in its own issue.
- The dossier generates no objectives page, so the written `objectives` are shown, not warned about. What it still does not show, and `campaign validate` warns about: `subtitle`, and the tasks of `missions` that `axes` replace.
- The names of the waypoints in the aircraft are unchanged: they come from the first word of `name`.
- Tested on the Lua mocks, not in DCS: see [untested-in-production](../../docs/agents/untested-in-production.md).
