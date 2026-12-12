# 11 — Transponder from SRS, beside the typed callsign

Status: 🚫 wontfix — moved to [FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD](../../FEAT-CAMPAIGN-SITAC-CONTROLLER-CARD/PRD.md), tickets 01, 03 and 04 (David, 2026-12-12)

1. **Check first**: does the SRS server (2.4.x on dcs.veaf.org) publish each client's IFF codes (modes 1, 2, 3, 4 set in the SRS overlay), and can the bot's SRS extension read them with the player's name? Write the answer in the PRD. If it cannot, the ticket stops there.
2. **Bot**: the IFF codes join the live table entry of the matching player (by player name, as the bot already pairs SRS radios with players).
3. **Website**: « transpondeur » as a data block field (mode 3 by default), beside the callsign typed on the website ([VEAF/website-2026#269](https://github.com/VEAF/website-2026/issues/269)) when it exists.

Done when: a pilot who sets mode 3 to 4201 in SRS shows « 4201 » in his block within a few seconds; the tests of the bot and the website cover the field.
