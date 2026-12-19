# 07 — Marks in the timeline

Status: ✅ done — website-2026#341 and DCSServerBot#41, deployed 2026-12-19
Type: feature
Repositories: `VEAF/website-2026`, `VEAF/DCSServerBot` (plugin `sitac`)
Blocked by: 03, 05

David's idea, 2026-12-19: « `-sitac mark toto`, et on a une marque "toto" dans la timeline, avec le nom du pilote qui l'a faite ».

- DCS chat `-sitac mark <text>` and Discord `/sitac mark server:<server> text:<text>`; a « Marquer » button on the campaign map for whoever may record.
- The site writes a `mark` line (real time, text, author's name) in the buffer of that server and in any recording running there; a server whose buffer is paused (nobody in a slot) refuses with a message.
- The player shows each mark on the time bar: hover gives « text — pilot », a click seeks 30 s before it. A list of the marks beside the player.
- Format `veaf-sitac-recording` stays version 1: an unknown line is skipped by older readers.
- Rights: the same as saving (`ROLE_SITAC_RECORDER`), unless David decides otherwise; the text is limited in length and shown escaped.

Done when: tests cover the command from chat, Discord and the map, a paused buffer, a player without the role, the marks drawn and the seek; tried in game.
