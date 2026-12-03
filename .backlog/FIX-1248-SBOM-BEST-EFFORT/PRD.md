# FIX-1248-SBOM-BEST-EFFORT — the release SBOM can no longer hold back the release

Status: ✅ done — checked for real by the next release run: the SBOM attached, or, if the step failed (the job stays green, the step shows the failure), every other asset and `published-latest` in place

Issue [#1248](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/1248), found by an automated review of `develop`. David chose option 1 (2026-12-03): best effort, after the `published-latest` move, `continue-on-error`, the tool pinned through Poetry.

## Read (2026-12-03)

- `release.yml` uploaded the SBOM in a step placed between `Publish to GitHub` and `Move published-latest tag`, with no `continue-on-error`. It began with `poetry run pip install cyclonedx-bom`, unpinned: the only package of the workflow taken outside `poetry.lock`.
- A failure there (PyPI down, a `cyclonedx-bom` major that changes the `cyclonedx-py poetry` options) would have stopped the `release` job after the binaries were published: `published-latest` left on the previous version, and the `kit` and `standalone` jobs (`needs: release`) skipped.
- `sbom.yml` (develop pushes) had the same unpinned line; there a failure only costs an artifact.
- `cyclonedx-bom` 9.0.2 (latest on 2026-12-03) still accepts `cyclonedx-py poetry --of JSON -o sbom.cyclonedx.json`: measured locally, 127 components.

## Decided

One lot, one ticket, one branch `fix/1248-sbom-best-effort`; the PR closes #1248.

| # | Ticket |
|---|---|
| 01 | [SBOM step last, best effort, tool pinned](tickets/01-sbom-best-effort.md) |
