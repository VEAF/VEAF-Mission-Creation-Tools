# The SITAC's airfield diagrams

The campaign map of the VEAF website has an "Aérodromes" layer, off by default.
It draws each airfield at its place, in vector: the runways with their numbers and length, the parking stands, the frequencies, the TACAN, and each ILS with its extended centreline.
Everything comes from DCS's own data; no real-world chart is used.

This page says where the data come from, how the website's files are produced, and how the website gets them.
The tools described here are the VMCT repository's (Python, outside the game); no mission script is involved.

## Where the data come from {#sources}

| What is drawn | Source in VMCT | How it is produced |
|---|---|---|
| Airfield name, position, elevation | `veaf_libs/data/airdrome-positions.yaml` | `veaf-build update-dcs-data --airdromes` |
| Tower frequencies (UHF, VHF, FM) and TACAN | `veaf_libs/data/airfield-frequencies.yaml`, the ATIS's table | `veaf-build update-dcs-data --airfield-freqs` |
| ILS (frequency, callsign, axis) | `veaf_build/dcs_data/airfield_freq_dumps/<Theatre>.json` | read from the install's `Beacons.lua`, with the TACAN |
| Parking stands | `veaf_libs/data/parking/<Theatre>.json` | `veaf-build update-dcs-data --parking` |
| Runways | `veaf_build/dcs_data/airbase_dumps/runways/<Theatre>.json` | captured in game, `Airbase:getRunways()` |

The runways need a running DCS: the terrains' configuration is encrypted in the install, and only the game reads it.
They are captured with the frequencies, one map after the other (see [the DCS data](dcs-data.en.md)):

```powershell
poetry run veaf-build update-dcs-data --airfield-freqs --capture --dcs-path "C:\jeux\DCS World"
```

For a player without a copy of the repository, the capture kit does the same: `.\veaf-tools.exe dcs capture-map --runways` writes `runways/<Map>.json`, to put in `veaf_build/dcs_data/airbase_dumps/runways/`.

The TACAN and the ILS are files of the install: `--airfield-freqs --dcs-path` without `--capture` reads them again without starting DCS.

### What DCS does not give {#limits}

- **Taxiways**: no scripting function returns them. The install keeps them in `Mods/terrains/<Map>/AirfieldsTaxiways/*.rn4`, a binary road-network format VMCT does not read.
- Traffic patterns, VFR entry points, regulated areas: DCS does not know them.

### What DCS returns wrong {#multi-runway}

At a field with several runways, `Airbase:getRunways()` mixes the runways up.
Each element does have its own course.
But element k carries the name, length and width of runway ceil(k / 2), and its position sometimes falls on its runway's axis, far from its centre.
Measured on the captures of ten theatres, among others at Ramat David, Ben Gurion, Cologne and Abu Dhabi (trap `getrunways-mixup` in `veaf_libs/data/known-limitations.yaml`).

The generator corrects it this way:

- runway k takes the name of element 2k − 1, else a parallel runway's, else the number its course gives;
- a name that matches neither direction of the runway is replaced by the number its course gives;
- the length is measured between the two runway spawn points (`Term_Type` 16) DCS puts at each end, on the axis; when the element's position is off, the centre is moved between those two points;
- the width stays the one DCS gives;
- an ILS is attached to a runway only when its axis is within 5° of the runway's and its localizer within 200 m of the centreline.

The capture also keeps the perimeter DCS computes for each runway (`Disposition.getRunwayPerimetr`), when the function exists.
When that perimeter is there, the length and width are measured on it; none of the current captures holds one.

## Producing the website's files {#generate}

```powershell
poetry run veaf-build airfield-diagrams --output build\airfield-diagrams
```

The command writes one `airfields-<Theatre>.json` file per theatre (`--theatre` to write only some).
Each file is compact: coordinates rounded to 5 decimals (about a metre), lengths to the metre, and only what the website draws.

Positions go through the projection the rest of VMCT uses (`veaf_libs.coordinates`): the diagram falls on the SITAC's units.
An ILS course is a **true** course.
The DCS terrain's axes follow grid north, which departs from true north: 5.8° at Batumi.

With no runway captured, an ILS starts at the foot of its glideslope on the localizer's axis, a few hundred metres past the threshold.
With the runways, it starts at the threshold of the runway it serves.

### The format {#format}

```json
{
  "theatre": "Caucasus",
  "airfields": [
    {
      "id": 22, "name": "Batumi", "lat": 41.6096, "lon": 41.60024, "elevation": 10,
      "runways": [{"ends": [{"number": "13", "lat": 41.61571, "lon": 41.59096}, {"number": "31", "lat": 41.60348, "lon": 41.60951}], "length": 2070, "width": 60}],
      "parking": [[41.60705, 41.60932, 104]],
      "freqs": {"uhf": 260.0, "vhf": 131.0, "fm": 40.4},
      "tacan": "16X",
      "ils": [{"freq": 110.3, "callsign": "ILU", "course": 131.4, "runway": "13", "threshold": [41.61571, 41.59096]}]
    }
  ]
}
```

- `runways` exists only for a theatre whose runways are captured (one file per theatre in `veaf_build/dcs_data/airbase_dumps/runways/`); an empty list means "captured, no runway".
- A parking stand's third number is DCS's `Term_Type`: 40 helipad, 68 hardened shelter, 72 medium open stand (airplanes only), 100 tight stand for a small fighter, 104 large open stand (reference: `veaf_libs/dcs_parking.py`). The spawn points on the runway (16) are not stands and are not written.
- `freqs`, `tacan` and `ils` are missing when the airfield has none.

## How the website gets the files {#website}

The website [`VEAF/website-2026`](https://github.com/VEAF/website-2026) serves the files as they are, from `frontend/public/airfields/`.
They are committed there: an airfield does not move, and the website calls nothing live.

After a capture that changes a theatre:

1. Generate the files straight into the website's copy:

   ```powershell
   poetry run veaf-build airfield-diagrams --output "D:\dev\_VEAF\website-2026\frontend\public\airfields"
   ```

2. Open a pull request on the website with the changed files.
