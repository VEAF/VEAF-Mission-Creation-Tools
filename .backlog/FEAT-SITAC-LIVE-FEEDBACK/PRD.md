# FEAT-SITAC-LIVE-FEEDBACK — the live map of a server, after its first evening

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: the deployment, then David's check in game

Pull requests: [VMCT 1514](https://github.com/VEAF/VEAF-Mission-Creation-Tools/pull/1514), [bot 28](https://github.com/VEAF/DCSServerBot/pull/28), [website 309](https://github.com/VEAF/website-2026/pull/309).

David, 2026-12-15, on the live map of the Open Training Syria (Public 2), the day FEAT-SITAC-LIVE-ANY-MISSION was deployed.

## What he saw

1. No way to say which role and which side he works for: the profile menu was hidden and the map was cut for blue.
2. Red aircraft and ground units were named by their group, whose name tells what they are.
3. The airfields were missing: their layer was off, and showed nothing at the zoom the map opens at.
4. The airspaces took blue and red: « bleu et rouge, c'est réservé aux trucs militaires, dans les 2 camps ».
5. A command at a point asked its confirmation with a red « Supprimer », then answered « La mission n'a pas répondu ». The cause: the bot's Lua hook is read when DCS starts, and DCS had started the day before the `campaignAction` command existed. The old hook drops a command it does not know, without a word.
6. The tasks make no sense outside a campaign, « sauf si on les note dans la SITAC pour orienter la tactique des joueurs humains ».

## Decisions (David, 2026-12-15: « orange », « gardées », « go pour le reste »)

- **A-a**: only a controller or a game master may pick red; everybody else stays on blue. The backend refuses it, not only the page.
- **B-a**: an enemy shows by its type. The game master reads its group in the sheet a click opens, in the « Maître de jeu » profile only. Campaign included.
- **C-a**: the ICAO class of an airspace is no longer a colour; it stays in the click card. Controlled zones are green, P, R and D are orange, the rest is white; the line and the hatching tell them apart.
- **D-a**: controllers and game masters write the notes, and any of them changes or deletes all of their side's; pilots read.
- **E-b**: a note survives a restart of the mission, and is deleted by hand. It belongs to a server and a theatre.
- **F-a**: a note shows on the website and on its side's F10 map.
- Added while building: the notes are not drawn while a campaign runs on the server, which has its own tasks. They are kept, and come back with the next mission that is not a campaign.

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The mission: true answers, airfields' sides, notes on the F10 map](tickets/01-mission-side.md) | VMCT |
| 02 | [The bot: enemy names masked, notes kept, an old hook said](tickets/02-bot.md) | `VEAF/DCSServerBot`, branch `veaf-3.0.5`, plugin `campaign` |
| 03 | [The website: side, profile, airfields, airspaces, commands, notes](tickets/03-site.md) | `VEAF/website-2026` |
| 04 | [Deployment and the in-game check](tickets/04-deploy-and-check.md) | the control session and David |
