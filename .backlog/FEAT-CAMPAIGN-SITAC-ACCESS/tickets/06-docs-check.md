# 06 — Documentation and the in-game check

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repositories: VMCT (`doc/`, FR and EN), `VEAF/website-2026` (the help pages of the campaign map and of the radio).

## What

- Rewrite who sees and does what on the campaign map and the radio: the table of ticket 03, the levels from the Discord roles, the private/public rule tied to the server's password.
- Say that `ROLE_CAMPAIGN_ADVANCED` is obsolete and what replaced it.
- Run `poetry run docs-check`; refresh the support bot's page index if a page is added or retitled (CLAUDE.md §7).

## In-game check (Oronte, private), each step with its game-time deadline

1. t+2 min: a cadet account sees the `advanced` view in real time and buys a shop item; the purchase is announced in game with his name.
2. t+4 min: the same cadet is refused a `SENIOR_PILOT` marker command from the map, with the reason.
3. t+6 min: a member (Membre VEAF, level 10) runs that command from the map.
4. t+8 min: a logged-in account that is neither cadet nor member sees the `public` view and the sign-up message, and acts on nothing.
5. Ten browsers on real time: the bot's log shows one live read per period, not ten.
