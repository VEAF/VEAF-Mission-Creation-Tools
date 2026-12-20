# NATO names of the air defences

The VEAF website's campaign map (the SITAC) names an air defence unit the way it is named on the radio: « SA-11 Gadfly », not « SA-11 Buk LN 9A310M1 ».
The DCS type is still shown right after it, smaller.

This page says where the names come from, how the website's file is produced, and how to add a type.
The tools described here are those of the VMCT repository (Python, outside the game); no mission script is involved.

## The table {#table}

The table is written by hand in `src/python/veaf-tools/veaf_libs/data/dcsUnits-nato-names.yaml`.
It sits next to `dcsUnits.yaml`, the units database `dcsUnits.lua` is rendered from.

It has one entry per air defence type of `dcsUnits.yaml`: a type of category `Air Defence`, or one carrying the `Air Defence` attribute (the SA-18 and Stinger teams are infantry).
These are the launchers, radars, command posts, AAA, MANPADS, and also the generators and searchlights DCS files under that category.

```yaml
- type: "SA-11 Buk LN 9A310M1"
  name: "SA-11 Gadfly"
  nato: true
  role: launcher
  radar: "Fire Dome"
  source: dcs
  quote: ["SAM SA-11 Buk \"Gadfly\" Fire Dome TEL"]
```

| Field | What it says |
|---|---|
| `type` | the DCS type, as in `dcsUnits.yaml` |
| `name` | what is said on the radio: the NATO number and reporting name (« SA-11 Gadfly »), or the system's usual name when it has no NATO name (« Hawk », « Bofors 40mm ») |
| `nato` | `true` when `name` or `radar` is a NATO designation |
| `role` | the unit's job in its site, when it helps: `search-radar`, `track-radar`, `search-track-radar`, `early-warning`, `launcher`, `command-post`, `gun`, `manpads`, `rangefinder`, `searchlight`, `generator`; absent for a self-contained system (Tor, Tunguska, Gepard) |
| `radar` | the NATO name of the unit's radar, when DCS gives it (« Snow Drift », « Flap Lid-A ») |
| `source` | a key of `sources`, at the top of the file |
| `quote` | the exact text of the source that carries the name |

Western systems (Patriot, Hawk, NASAMS, Rapier, Roland, IRIS-T) have no NATO name: they keep their usual name, with `nato: false`.
So do the AAA with no NATO name, the period guns and the generators.

### Where the names come from {#sources}

No name is written from memory: every entry quotes the text that carries it.

| Source | What it gives |
|---|---|
| `dcs` | the type's display name in DCS (`DisplayName`), read in the [Quaggles/dcs-lua-datamine](https://github.com/Quaggles/dcs-lua-datamine) dump at VMCT's pinned version; the DCS encyclopedia articles carry the same titles |
| `f14-rwr` | Heatblur's F-14 radar warning receiver script, shipped with DCS (`Mods/aircraft/F14/Cockpit/Scripts/RWR/rwr.lua`) |

DCS names the two early-warning radars 1L13 and 55G6 by their Soviet designation only.
Their NATO names, Box Spring and Tall Rack, therefore come from the F-14 script.

For the SA-18, the table keeps the name DCS gives, « SA-18 Grouse », the Igla-S included.

### What the tests check {#checks}

- every air defence type of `dcsUnits.yaml` has its entry, and no entry is for another type;
- a type is listed once;
- every entry has a `name`, a `nato` set to `true` or `false`, at least one quote, and no field outside the table above;
- `role` and `source` take a known value;
- every word of `name` and `radar` is in one of the `quote` texts.

The last check guards against a name written from memory: a « SA-11 Grizzly » is refused.
When a new DCS version adds an air defence type, the tests fail until it has its entry.

## Add a type {#add}

1. Find the type's name in DCS: its `DisplayName` in the dump, or the title of its encyclopedia article (`MissionEditor/data/scripts/Enc/SAM/`).
2. Add the entry to the table, in the alphabetical order of the types, with that text in `quote`.
3. If DCS does not give the NATO name, find a published source, add it under `sources:` (name, reference) and quote it.
4. Run `poetry run pytest test/python/veaf_build/test_dcs_data_nato_names.py`.

## Produce the website's file {#generate}

```powershell
poetry run veaf-build nato-names --output "D:\dev\_VEAF\website-2026\frontend\public\units"
```

The command checks the table as the tests do, then writes `nato-names.json`: each type's name, `nato`, role and radar, without the quotes.
Without `--output`, it writes to `build\nato-names\`.
A fault in the table stops the command, which writes nothing.

The website [`VEAF/website-2026`](https://github.com/VEAF/website-2026) serves the file as is, from `frontend/public/units/`.
After a change to the table, regenerate the file in the website's copy and open a PR.
