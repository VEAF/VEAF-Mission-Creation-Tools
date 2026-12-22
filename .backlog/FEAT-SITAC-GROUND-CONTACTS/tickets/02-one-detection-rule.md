# 02 — One rule, and the last known positions

Status: ⬜ ready
Type: feature

1. Take the campaign's detection by the players (low pass over a zone, low pass near a convoy, JTAC) out into a piece that `veafLive` and the campaign both call. The campaign's settings keep their names, their values and their messages.
2. Outside a campaign: an active combat zone (`veafCombatZone`) is detected as a campaign's zone, its statics included; any other enemy group as a convoy. Each side detects the other.
3. Add the high aircraft with a pod (D2), by the rule of ticket 01.
4. Keep, per side and per unit, the last known position, the time it was last seen and the time it leaves. The position moves only while the unit is seen: a player in range now, a JTAC, a radar. Between two passes it stays where it was.
5. A contact leaves when its time is over or when it is destroyed. A mission restart forgets all.
6. Send, per side, the last known position, its age and the time left. Keep `detected` readable by the present bot and site.
7. Update the pages on the campaign's intelligence and on the SITAC, in both languages.

**Measure the cost** of a pass on the Syria Open Training (460 ground units) with 10 players.

**Done when**, on a side's view with no AI radar around: a low pass shows the zone; a vehicle that drives off unseen stays where it was last seen; seen again, it moves; at the end of its time it leaves. The same in a campaign, whose present tests still pass but for the positions.
