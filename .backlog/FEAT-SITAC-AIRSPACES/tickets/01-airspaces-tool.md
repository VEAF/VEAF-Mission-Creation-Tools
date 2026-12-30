# 01 — The airspaces tool: fetch, clip, write

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: VMCT, `veaf_build` (next to `airfield-diagrams`).

## What

1. `poetry run veaf-build airspaces --theatre <T>` (or all the theatres of decision 1):
   - reads the key from `--api-key`, the `OPENAIP_API_KEY` variable, or `%USERPROFILE%\.openaip-key`; never prints it, never writes it;
   - fetches `GET https://api.core.openaip.net/api/airspaces?country=XX` for each country of the theatre (paged, with a pause: the API is rate-limited), and caches the raw answers outside the repository;
   - keeps the types useful to a controller: CTR, TMA, CTA, ATZ, MATZ, restricted (R), danger (D), prohibited (P), TRA, TSA; drops FIR, UIR, airways and the rest;
   - clips each polygon to the theatre's extent (the bounds the map capture kit already knows), and drops what falls outside;
   - writes one compact file per theatre, committed: name, type, class, floor and ceiling (with their unit and reference: FL, ft MSL, ft AGL, GND), frequencies, and the source (`openAIP`, with the fetch date).
2. The theatre → countries table is data (a YAML), not code: the coverage table of the PRD.
3. `--merge` adds the hand-drawn zones of ticket 02 to the theatre's file.

## Done when

- Tests against a stubbed API (HTTP stubbed, not mocked at the function): paging, a 401, a 429 with a retry, clipping, the type filter, a polygon crossing the theatre's edge.
- The files of the theatres of decision 1 are generated and committed, with their counts in the PR.
- A test asserts no file the tool writes contains the key.
