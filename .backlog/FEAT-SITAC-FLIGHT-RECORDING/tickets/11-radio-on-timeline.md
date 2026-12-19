# 11 — Radio traffic on the timeline

Status: ✅ done — website-2026#343 and DCSServerBot#43, deployed 2026-12-19
Type: feature
Repository: `VEAF/website-2026`

David, 2026-12-19: show on the timeline where radio was recorded: a short tick for a single message, a coloured band when it lasts or when several messages come close together.

- Transmissions of the radio side chosen in the player (blue or red) are drawn on the time bar of the player and of the live map's timeshift, under the marks of ticket 07.
- Messages less than 15 s apart merge into one band; a lone short message is a tick.
- Hovering a tick or band says how many messages, who spoke and on which frequencies; a click jumps 2 s before its start.
- Data comes from the radio endpoint already used by ticket 10; fetch it for the whole visible period once, not per window.

Done when: tests cover the merging rule and the click; checked in a browser on Privé 2's buffer of 2026-12-19 (15:53–15:59 UTC).
