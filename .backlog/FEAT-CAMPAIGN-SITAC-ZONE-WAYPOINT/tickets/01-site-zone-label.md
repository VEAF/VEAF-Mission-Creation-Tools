# 01 — The zone label carries its waypoint number

Status: ⬜ ready

In `VEAF/website-2026`, `CampaignMap.vue`: the label passed to `icon()` for a zone is `WP<n> - <name>` when `zone.waypoint` is set, the name alone otherwise. The format is one message of `useCampaignMessages.ts` (FR and EN), so the language selector keeps it.

Done when: the map shows « WP2 - Minakh » for a zone with waypoint 2 and the name alone for a zone without one; a test covers both labels.
