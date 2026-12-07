# 02 — A group that loses its radar or command post is placed again, whole

Status: ⬜ ready (after ticket 01)

Read first how `veafCampaign.placeGarrisonGroup` retries today (up to 10 times, only for concrete and buildings), and which units of which air-defence groups cannot be left out: the radar and the command post of the IRIS-T SLM, and the equivalent of the other batteries (Patriot, NASAMS, Hawk, the long- and medium-range sites). Find the list in the group definitions rather than writing a new one.

When the placed group lacks one of those units after `recordPlaced`, place it again from another point, and keep the attempt that holds all of them. If no attempt does, keep the best one and write a warning that names the missing unit; a site without radar must never be recorded in silence.

Test: Lua test where the first draw drops the radar and the second keeps everything (the second is recorded), and where every draw drops it (the warning is logged).

Done when: a battery cannot be recorded without its radar or command post unless a warning says so; `CHANGELOG.md` has its line; the campaign page in `doc/` (FR and EN) says the site is placed again.
