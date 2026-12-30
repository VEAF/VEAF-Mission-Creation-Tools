# FEAT-CAMPAIGN-CHAINED-MISSIONS — a campaign of chained persistent missions, with objectives and a national economy

Status: ✅ done — closed by David, 2026-12-30: 01 to 05 shipped, not checked in game ([untested-in-production](../../docs/agents/untested-in-production.md)); the Israel campaign runs on the private campaign server since 2026-12-21 as « Le Rameau d'Olivier »

Origin: David, 2026-12-06, from the design note on an "Israel put to the ban" campaign on the Syria map (a fictional wargame). Framing by the control session, with the code read on `origin/develop` (4d4d20b0).

## Problem

A persistent campaign ("Bouclier de l'Oronte") is one mission that saves and reloads itself. It knows how to live — economy, factories, convoys, raids, save — but it has **no objective** (the documentation says objectives "play no role": victory is holding every zone) and **no next mission**: `campaign apply` is refused in persistent mode (`persistent_no_apply`, `campaign_worker.py`). A theatre of several hundred zones cannot be one living mission without hurting the server, and a campaign made of sectors needs an end for each sector.

## What David wants

A campaign is a **chain of persistent missions**. Each mission:

1. covers a limited sector (10 to 14 zones) to spare the server;
2. has **objectives** besides holding zones — destruction first (a factory, a depot), then capture, interception;
3. ends when its objectives are met; `campaign next` builds the next mission, further into the campaign;
4. starts from a **reduced bridgehead**: a few captured zones stay blue, not all of them;
5. carries a **national economy**: the enemy spends its economic capacity to defend itself; the more it is destroyed, the less it has, and the next mission is easier — while deeper sectors are better defended.

Players stay **blue**; the enemy stays red (decision of 2026-12-06: the inverted-coalition route is dropped). Red must therefore be able to field **Western or Israeli equipment**: garrison and SAM tables settable per campaign (ticket 05, mandatory).

## State of the code (read, not guessed)

- Objectives: `campaign_manager.py` already **parses** them in persistent mode but suppresses the "no objective" error; evaluation exists on the Python side for the multi-mission mode (`turn_manager.evaluate_objectives`), not in the persistent Lua.
- `campaign next`: `next_mission.py` (copy of `template/`, `src/campaign-data.yaml`, `CAMPAIGN` module, factual briefing) is built for the multi-mission mode from a Python state. What it does in persistent mode is **not read yet** (the persistent default folder invokes it in its header).
- Economy: a resource stock per side (`dynamic.resources.start`, `background_per_hour`, `factory.per_hour`), paid by every unit the AI commits; prices settable (`resources.prices`); the documentation carries an economy simulator.
- Garrison tables (`veafCasMission.lua`): `ARMOR_TYPES`, `INFANTRY_TYPES`, `INFANTRY_IFV_TYPES`, `LONG_RANGE_…`, `MEDIUM_RANGE_AIR_DEFENSE_GROUPS`, kept **by coalition, era and level**, read when a garrison is drawn. Blue already has `Merkava_Mk4`, `patriot`, `hawk`, `nasams`. Short-range air defence comes from the `veaf-units.yaml` groups, not from these tables.
- Per-campaign setting: `dynamic.air` (`dynamic_settings.py`) is read, validated and resolved into loadings — the model for a garrison block. `long_range_sams: { per_side, min_spacing }` is already settable.

## Scope

Seven tickets, **one PR** (the lot stays one PR however large). Ticket 05 does not depend on the registry and may land before 04.

| # | Ticket | Status |
|---|--------|--------|
| 01 | [Objectives in a persistent mission](tickets/01-objectives.md) | ✅ |
| 02 | [Campaign registry and mission result file](tickets/02-registry-and-result.md) | ✅ |
| 03 | [`campaign next` for persistent missions](tickets/03-campaign-next.md) | ✅ |
| 04 | [National capacity and the starting stock](tickets/04-national-capacity.md) | ✅ |
| 05 | [Garrison and SAM tables per campaign](tickets/05-garrison-tables.md) | ✅ |
| 06 | [Demonstration campaign: Israel in six missions](tickets/06-israel-campaign.md) | ✅ |
| 07 | [Second-wave objectives: escort a convoy, defend a civilian site](tickets/07-second-wave-objectives.md) | 🚫 |

Ticket 07 is a second wave (David, 2026-12-06): it does not slow the first pass and is taken after tickets 01 to 05.

Suggested checkpoints (David's time): after 01 (one mission with objectives, tried on an Oronte-like sector), after 03 (two chained missions flown in game), before 06.

## Decisions taken (defaults, to be revisited only on a finding)

1. The mission ends when **all its objectives** are met, not when every zone is held.
2. The bridgehead is **2 to 4 zones, chosen by the designer** in `campaign.yaml`, not computed.
3. The mission result is a **small file written by the Lua**, not a Python read of `persistent.state` (a Lua table of 200 KB to 1 MB).
4. The economy has **one factory per mission at least** and a **floor**, so a mission stays playable if the players destroyed nothing.
5. Bridges and exact objects (DCS ids found only in game, `offer_scenery_lookup`) come **after** this lot, once the scenery save is proven.
6. Who stops mission N and starts N+1 on the server: David, by `campaign next` then publication, as for Oronte.

## To read before sizing (nothing read yet)

- `next_mission.py`, `campaign_worker.py`: what `campaign next` does in persistent mode today, what it assumes of the state.
- `veafCampaignPersistent.lua`: where to hook the objective evaluation and the result file.
- How the zones of mission N+1 take over blue zones (declared owner, garrison drawn new or kept?).
- Save weight and zone wake-up on the Syria map for 12 to 13 zones.
- Short-range air defence for ticket 05 (the least known part).

## Obligations of every ticket (CLAUDE.md)

TDD; drop from the mypy `ignore_errors` list every worker substantially edited; raise `--cov-fail-under` when tests are added; stylua and luacheck for Lua; `CHANGELOG.md` under `[Unreleased]`, no version bump; documentation in French and English (`PERSISTENT_CAMPAIGN`, `CAMPAIGN`), `docs-check`, support-bot index refresh; `known-limitations.yaml` for every gap found; a step in `VEAF-Demo-Mission-v6`; MCP catalogue updated when an action changes (`campaign_next`, `campaign_validate`); `pr-code-review` before merge.

## Definition of Done

- A campaign of at least two persistent missions can be built, flown, ended by its objectives, and chained by `campaign next`, with a reduced bridgehead and a national capacity that changes the next mission's starting stock.
- Red can field equipment settable per campaign (Western or Israeli), validated at `campaign validate`.
- The Israel demonstration campaign exists and passes `campaign validate`.
- Quality gate green (ruff, mypy, pytest, stylua, luacheck, `test-lua`, `docs-check`), CHANGELOG entry, both languages documented.
