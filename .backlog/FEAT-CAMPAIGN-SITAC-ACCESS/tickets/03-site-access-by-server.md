# 03 — The website gives the view, real time and actions by server

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: `VEAF/website-2026`, `backend/app/services/campaign_view.py` and the campaign map page.

## What

`view_for`, `live_view_for` and `action_role` take the campaign (its `private` flag, ticket 01), not the user alone:

| User | Private campaign | Public campaign |
|---|---|---|
| Anonymous | `public`, no real time, no action, sign-up message | same |
| Logged in, not cadet nor member | same as anonymous | base pilot |
| Cadet or member | base pilot | base pilot |
| Controller role | base pilot, plus the scope tools | same |
| Game master role | `full`, real time, level 90 | same |

- **Base pilot**: the `advanced` view, real time in the `advanced` view, and actions at the level the bot computes from the user's Discord roles (ticket 01).
- **Sign-up message** for a visitor who cannot act: one line on the map page, saying that to take part in the campaign one signs up, with the link to the sign-up page.
- `ROLE_CAMPAIGN_ADVANCED` no longer decides anything (decision 3). Keep the role in the database so nothing breaks, mark it obsolete in the admin, and say so in the PR.
- The action request sends the user's Discord id to the bot. A user with no Discord id acts at the base level 0.

## Done when

- Tests cover every cell of the table above, on both a private and a public campaign.
- The `controller` and game master paths of FEAT-CAMPAIGN-SITAC-CONTROLLER still pass their tests.
