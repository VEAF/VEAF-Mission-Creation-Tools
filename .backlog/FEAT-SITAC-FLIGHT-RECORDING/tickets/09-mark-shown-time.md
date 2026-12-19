# 09 — Mark the shown time, not only the live one

Status: ✅ done — website-2026#342, deployed 2026-12-19
Type: feature
Repository: `VEAF/website-2026`

David, 2026-12-19: he wanted to drop a mark on the timeline itself while looking back, not only « now ».

- While shifted on the live map (ticket 08), « Marquer » drops the mark at the shown time, not at the live time; the dialog says which time.
- The same in the player of a buffer; in a saved recording, the mark is added to that recording.
- Same rights and text rules as ticket 07 (`ROLE_SITAC_RECORDER`, 80 characters, the author's name).
- Also: the site's message that still cites `-sitac mark` says `-rec mark` (the bot commands were renamed to `-rec` / `/rec`, DCSServerBot#42).

Done when: tests cover a mark at a past time on the map, in a buffer and in a saved recording; checked in a browser.
