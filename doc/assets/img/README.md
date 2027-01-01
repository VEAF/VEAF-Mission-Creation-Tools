# Documentation images

Screenshots and diagrams referenced from the documentation pages.

## Layout

One folder per section of the documentation, created when its first image arrives.

| Folder | Used by |
|--------|---------|
| `mission-maker/` | Mission Maker Guide (`doc/mission-maker/`) |
| `pilot/` | Pilot Guide (`doc/pilot/`) |
| `tools/` | CLI / tooling docs, when they get their first image |

## Conventions

- Width ≥ 1280 px when possible.
- **PNG for a cropped detail, JPEG for a full map or cockpit shot.** The rule used to say PNG everywhere, and it is the wrong default for half of what goes in here: a DCS map is a terrain texture, so it is photographic and PNG buys nothing. Measured on the first four screenshots committed (the spotter-view walk-through, 1600 px wide): **6.0 MB as PNG against 1.1 MB as JPEG at quality 88**, for no visible difference. A cropped screenshot of flat UI colour is the other way round, so `spotter-view-shapes.png` stays a PNG.
- **A diagram that carries text exists in both languages**, as `name.fr.svg` and `name.en.svg` (e.g. `campaign-zone-cycle.fr.svg`): the French page links the `.fr` file, the English page the `.en` file.
- File names are lower-case and hyphen-separated (e.g. `mission-maker/spotter-view-1-at-rest.jpg`).
- **Screenshots of veaf.org never come from the live site signed in**: they are taken on a local build of the website with invented pilots and missions (its `frontend/bench/` shows how to serve one with no backend), so no player name or private data can slip in. The French interface serves both languages.
- Every image a page references must exist in this folder: a missing file renders as a broken image on the published site.
