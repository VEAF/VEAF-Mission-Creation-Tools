# CHORE-VENDOR-CTLD-2-3-0 — take CTLD 2.3.0

Status: ✅ done — 2026-12-30, not checked in game ([untested-in-production](../../docs/agents/untested-in-production.md))

VMCT was on CTLD `2.2.2`; `published-v2.3.0` shipped on 2026-12-23 (drift watch, issue [#1560](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1560)).
A verbatim sync, done the way `CHORE-VENDOR-CTLD-2-2-1` did it.

## What 2.3.0 changes in the engine

- **« Parachute All » no longer freezes the server** (VEAF/CTLD#385). Below the minimum altitude, with two troop groups aboard, the loop never ended.
- **No more empty crate submenus** in *Request Equipment*: a section shows only when it offers the player something.
- **`hiddenCrateSections`** (new list, empty by default): the crate sections kept out of that menu. The crates still work everywhere else.
- **`dropOrder`** per troop template, `zoneThenEnemyThenWander` by default, which is the 2.2.2 behaviour. It replaces the undocumented `specificParams.task`, whose two values are still read.

## Effect on the VMCT scripts

None to adapt.

- `veafCampaign.ctldTroopTemplate` reads `_droppedTemplates[group].name`, which stays; the neighbouring field `specificParams` becomes `dropOrder`, so only its comment changes.
- No script, mission template or shipped configuration names `specificParams.task`.
- CTLD publishes the same 38 event names from literal calls in both versions.

## The catalogue moves to `2.8.0`

`ctld.configDefault` goes from `2.7.0` to `2.8.0`; the only new key is `mm_facing.hiddenCrateSections`, dated `2.8.0` in `ctld.configListSince`.
VMCT reads both from the vendored file: `prepare`, `validate` and `ctld-upgrade` follow with no code change. A `2.7.0` file gets a `validate` warning, and `ctld-upgrade` writes the empty list.

## Measured

- The vendored file is the `published-v2.3.0` asset with its line endings normalised (CRLF → LF); the 2.2.2 one, taken the same way, was byte-identical to the file it replaces.
- « Parachute All » at 5 m with two groups aboard, both engines run under the Lua mocks: 2.2.2 loops (stopped by hand after 1,000 messages), 2.3.0 sends one message and keeps both groups aboard.

## Not claimed

- Not flown. The entry is in `untested-in-production`.
- **CTLD `2.4.0`** (2026-12-29) is not taken here: it lays AA systems out along the aircraft's heading and drops `aaLaunchers`, so it changes play and needs its own lot.
- No step in the demo mission: with the shipped configuration, a player sees nothing new to try.
