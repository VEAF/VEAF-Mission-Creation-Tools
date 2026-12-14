# 01 — Reminder of the enemy columns on the road when a pilot takes a slot

Status: ✅ done (merged and deployed; in-game check in the PRD)

On a player's birth in an aircraft, the campaign sends to that player's group the enemy convoys with `reported` true, not `ended`, of the player's side's enemy: kind, from, to, and the distance left to the target as `followConvoyProgress` measures it.
Uses the group messages already used for the player's own reports, not `announce` to the side.

Done when: unit tests cover a pilot told of one reported column, nothing told of a column not yet reported or ended, and nothing sent when there is none; the message exists in FR and EN.
