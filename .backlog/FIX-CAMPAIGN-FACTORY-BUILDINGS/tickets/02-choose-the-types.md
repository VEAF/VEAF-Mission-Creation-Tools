# 02 — Choose the factory and depot types from the measure

Status: 🚫 wontfix (David, 2026-12-04) — ticket 01 found no type a 2000 lb bomb does not destroy; the default types stay
Type: fix

## Read

A factory is 3 buildings drawn from `dynamic.factory.types`, a depot 3 from `network.depot_types`; the zone works while any building stands.
The type of building `i` is `types[(i-1) % #types + 1]`.
Recorded buildings keep their type in the campaign save (`entry.structures[i].type`): an existing factory keeps its buildings until its zone is redrawn.

## To do (after ticket 01)

- From the table, keep in the defaults the types a 2000 lb bomb destroys and drop the others (the `Tech combine`, if the measure confirms it); also decide whether a type that is too fragile should go.
  Update every place the default lives: `veafCampaign.lua` (`factory.types`, `network.depot_types`), `dynamic_settings.py`, the shipped `src/defaults/campaign-folder-persistent/campaign.yaml` and its comments, `doc/mission-maker/PERSISTENT_CAMPAIGN.md` and `.en.md`.
  `veafDcsSpawner.SHAPE_NAMES` keeps every entry: a mission maker's own list is still honoured.
- Tests first: a drawn factory has no dropped type with the default settings; a mission maker's own `types:` list is honoured, a dropped type included.
- Existing factories keep their buildings: say so in the CHANGELOG and the docs, with the way to destroy a tough one (a game master's `-shell` marker, with the figures ticket 01 measured).
- Reuse the work of the stopped session if it still fits: local branch `fix/factory-drop-tech-combine`, one WIP commit, not pushed. Rewrite its `known-limitations.yaml` entry from ticket 01's table.
- Docs FR + EN, CHANGELOG entry (`[Unreleased]`, appended at the end), `poetry run docs-check`.

## Done when

The default types are the ones the measure says a 2000 lb bomb destroys; with tests.

## Why not

Ticket 01's table: all four buildings tried fall to a GBU-31(V)3/B. The WIP branch `fix/factory-drop-tech-combine` is not used.

## Flight check

On the Campagne server: a newly drawn factory has no building a bomb cannot destroy, and its 3 buildings all fall to bombs.
