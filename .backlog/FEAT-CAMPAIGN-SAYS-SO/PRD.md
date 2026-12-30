# FEAT-CAMPAIGN-SAYS-SO — the mission says itself that it is a campaign

Status: ✅ done

[VEAF/website-2026#356](https://github.com/VEAF/website-2026/issues/356): the servers page of the site shows the campaign map icon on a server whose box « Serveur de campagne » an admin ticked.
The box is wrong the day that server runs an Open Training, and neither the bot nor the mission said what runs.
Done before the missions are rebuilt for the lots of 2026-12-30, so that they are rebuilt once.

## Decisions

| # | Question | Decision |
|---|---|---|
| D1 | What the mission sends | `campaign` in the existing `campaignMissionStarted`: `{ name, folder, persistent }`, or `false` for a mission with no campaign. `folder` is the save folder's name, by which the bot finds the save |
| D2 | A mission built before | It sends no `campaign`: the bot tells « does not say » from « none », and changes nothing for it |
| D3 | A server paused before the first message | The mission sends it after 5 s of mission time, which a server paused while empty may never reach. The bot asks for it (`veafLive.announceMission`), as it does for the radio channels, and after its own restart too |
| D4 | Which campaign gets the campaign map icon | A persistent one: the bot serves the map of no other |

## Tickets

- [01](tickets/01-mission-says-its-campaign.md) — the mission's message
- The bot's part is VEAF/DCSServerBot#46, the site's VEAF/website-2026#373.

## Order of the deployment

The bot, then a restart of DCS with the missions rebuilt, then the site.
In any other order nothing breaks: a server whose campaign is not known shows the live map icon, and its campaign's map stays in the site's list of campaigns.

## Closed without an in-game check

What to look at when production answers is in `docs/agents/untested-in-production.md`.
No step for the demo mission: it is not a campaign, and for it nothing changes on the site.
