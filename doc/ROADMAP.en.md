# Roadmap

**The roadmap lives in the repository, not here**:
[`ROADMAP.md`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/ROADMAP.md) holds the
execution order of the open lots, and
[`.backlog/`](https://github.com/VEAF/VEAF-Mission-Creation-Tools/tree/develop/.backlog) the scope
and status of each. Both are kept current alongside the code; this page was not, and still claimed
that the `master` branch carried a v5 release when it moved to v6 on 18 July 2026.

What follows is deliberately short: the three long-term axes, with no dates and no statuses, to place
the project. No delivery date is committed.

## The three axes

**Persistent campaign.** A dynamic, persistent campaign built entirely on VEAF tooling.
The path went through three steps: drop MiST, then persistence, then the campaign.
All three have shipped: the VEAF scripts no longer call MiST and it is no longer injected by default, and the [persistent campaign](mission-maker/persistent-campaign/overview.en.md) runs on a server and resumes where it stopped.
The axis goes on with what the campaign can do, not with its foundations.

**AI-assisted tooling.** Describe a mission in French or English and get its `mission.yaml` with its
spawns and zones — at *design time*, using the mission maker's own AI tooling rather than VEAF
infrastructure. An MCP server already delivers editing a `.miz` and mutating what it contains.
Further along the same axis, a game master improvising a campaign live while the player flies.

**The DCS bridge.** `veaf-dcs-bridge` links a running DCS to an outside program.
The tools use it to check a running mission (`mission-check`, `smoke-test`), take the reconnaissance photos, and survey a map's ground and airfields.
Persistence does not depend on it, and the website's live map (the [SITAC](mission-maker/persistent-campaign/site-map.en.md)) goes through DCSServerBot, the servers' bot.

## What already happened

The v6 cycle is complete and published; `master` carries v6. Each version's notable changes are in
the
[changelog](https://github.com/VEAF/VEAF-Mission-Creation-Tools/blob/develop/CHANGELOG.md).
