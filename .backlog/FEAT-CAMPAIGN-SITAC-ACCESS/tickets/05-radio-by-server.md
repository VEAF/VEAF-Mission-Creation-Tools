# 05 — The radio follows the server's rule

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: `VEAF/website-2026` (`backend/app/auth/permissions.py`, `services/radio_rules.py`, the radio page); `VEAF/VEAF-SRS-Gateway` only if the gateway itself checks who may speak.

## What

- The radio page works per DCS server (each has its SRS port). Who may listen and speak follows the server's `private` flag (ticket 01):
  - private server: cadets and members listen and speak;
  - public server: every logged-in account listens and speaks.
- `ROLE_RADIO` and `ROLE_RADIO_LISTEN`, set by hand, still grant access on top, for guests (decision 5).
- The radio bans (`RadioBan`) and the send limit keep applying to everyone.
- An anonymous visitor gets the same sign-up message as on the map.

## Done when

- Tests cover a cadet, a member, a logged-in guest, an anonymous visitor and a hand-set role, on a private and a public server, for listening and for speaking.
