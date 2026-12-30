# 02 — The website imposes the slot's side

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

1. The backend reads the side of the account's linked player, and cuts the live table and the notes for it. A pilot still cannot ask for a side (`403 side_forbidden`).
2. A bot too old to answer, or that does not answer: blue, as today, and no error on the page.
3. The page says which side it shows. On a slot change it drops what it held of the former side: units, notes, open sheets, trails.
4. The game master's « Pilote » preview keeps following the side he picked.
5. Tests: the six rules of the PRD.

## What was found

- The slots come with the blue table the pilots share, kept one second: no read of its own while a blue pilot watches, one a second at most when only red pilots do. Ten pilots cost what one does.
- Measured on a local bench (the plugin's real router, the website's backend and page, a made-up player): the map changes side about one second after the slot.
- On a server whose mission is a red campaign, the notes and the zones follow the campaign's side too; they stayed on blue.
- When the bot fails, a page open on red stays on red; a page that opens at that moment is on blue.
