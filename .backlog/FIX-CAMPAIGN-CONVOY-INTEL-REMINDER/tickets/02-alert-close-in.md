# 02 — Alert when an enemy assault column closes in on its target

Status: ✅ done (merged and deployed; in-game check in the PRD)

In `followConvoyProgress`, an assault convoy already reported whose distance to its target falls under `intel_close_km` (data table setting, default 15) gets `closeReported = true` and its enemy side gets one `announce` (kind `intel`), naming the target and the distance.
The flag lives in the convoy's record, so a restart of the mission does not repeat the alert.

Done when: unit tests cover the alert at the threshold, no second alert after a turn back, no alert for a supply convoy or a convoy not yet reported, and the setting read from the data table; the message exists in FR and EN.
