# 01 — The mission: true answers, airfields' sides, notes on the F10 map

Status: ✅ done (2026-12-15)

Repository: VMCT.

1. A website command is answered by what it did: an unreadable or unknown parameter refuses it, with its name. A marker typed in game is unchanged.
2. `veafLive` sends the airfields with their side when the lease opens or is renewed, and at each change.
3. `veafLive.setNotes` draws the website's notes for their side, read-only; the mission asks the bot for them at load, again every minute for ten minutes while it does not answer.

Covered by `test_veafLive.lua` (the notes are drawn again after a reload; those of another theatre are not) and `test_veafLive_websiteCommands.lua`.
