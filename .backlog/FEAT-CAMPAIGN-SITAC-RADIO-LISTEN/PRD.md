# FEAT-CAMPAIGN-SITAC-RADIO-LISTEN — finer radio rights on the SITAC, with a listen-only role

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Status before it closed: shipped (site #283); waiting for David's check of the listen-only role

Origin: David, 2026-12-13: « affiner la granularité de la radio sur la SITAC, avec un rôle qui ne peut que écouter ».

## What exists (read 2026-12-13, website-2026 `main`)

- One role gates everything: `ROLE_RADIO` (`backend/app/auth/permissions.py`, `can_send_radio`; admins always; an active radio ban wins over the role, `services/radio_rules.py`).
- On the campaign map, `CampaignWorkspace.vue` opens the live radio (`useSharedLiveRadio()`) and shows `RadioTool` only when `auth.canSendRadio`: whoever may hear may also send, and whoever may not send hears nothing.

## Proposal (recommendations, to confirm with David when the lot starts)

1. **Two roles**: a new `ROLE_RADIO_LISTEN` hears the live radio on the SITAC (and sees what the map shows of it), and cannot send; `ROLE_RADIO` sends and includes listening; `ROLE_ADMIN` includes both.
2. **Granted like the other site roles**, from a Discord role, so a game master or a guest controller can be given listen-only.
3. **A radio ban** keeps the right to listen and removes sending (it is a sanction on sending), unless David wants it to cut listening too.
4. Backend: every live-radio route checks `can_listen_radio`, every send route keeps `can_send_radio`. Frontend: `auth.canListenRadio` opens the live radio, `auth.canSendRadio` shows the send tools.

## Decisions

- 2026-12-13, David: the four recommendations above are accepted.
- 2026-12-13, David: a virtual role « Invité » in the site's Discord role screen, same PR. It means "no Discord role": every user holds it, Discord role or not; it is a fixed entry that cannot be deleted, and its website roles (e.g. `ROLE_RADIO_LISTEN`) go to every user in addition to those of their real Discord roles. Stored as `discord_role_id = "guest"` in `discord_role_mapping`, applied by the role sync at login and every hour. A user who never linked Discord gains its roles but does not lose them when the mapping is removed.

## Scope

| # | Ticket | Repository |
|---|---|---|
| 01 | Role, permission checks on the live-radio and send routes, tests | `VEAF/website-2026` |
| 02 | Campaign workspace: listen without send tools; vitest | `VEAF/website-2026` |
| 03 | Discord role mapping and documentation (site admin doc, VMCT campaign doc where it names who hears the radio) | `VEAF/website-2026`, VMCT |

One PR on website-2026, plus a doc touch in VMCT if a page names the radio rights.
