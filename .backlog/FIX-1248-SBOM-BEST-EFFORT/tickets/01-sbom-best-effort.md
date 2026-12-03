# 01 — SBOM step last, best effort, tool pinned

Status: ✅ done
Type: fix

## To do

- First, failing tests: the SBOM upload comes after `Move published-latest tag` and carries `continue-on-error: true`; no workflow runs `pip install cyclonedx-bom`; `pyproject.toml` pins `cyclonedx-bom` to an exact version.
- Move the step, mark it `continue-on-error`, pin the tool in the dev group and call it through `poetry run`.

## Done when

A failed SBOM step leaves `published-latest` moved and the `kit` and `standalone` jobs running, and the tool version comes from `poetry.lock`; with tests.

## Done

- `release.yml`: `Upload the SBOM to the release` is now the last step of the `release` job, after `Move published-latest tag`, with `continue-on-error: true`; the job succeeds even when it fails, so `kit` and `standalone` run. The header lists it as step 4.
- `pyproject.toml`: `cyclonedx-bom = "9.0.2"` in the dev group (installed by `poetry install` in both workflows); `poetry.lock` updated, additions only. The `pip install` line is gone from `release.yml` and `sbom.yml`.
- Tests (`test_ci_trigger_paths.py`, `TestTheReleaseCarriesItsSbom`): `test_the_sbom_cannot_hold_back_the_release`, `test_cyclonedx_bom_comes_from_poetry_lock`; both failed on the previous workflow.
- Docs: `doc/developer/GUIDE.md` / `.en.md`, the release workflow steps gain the SBOM as step 4.
- Not done: nothing tells anyone when the SBOM step fails, beyond the failed step in the log: `continue-on-error` keeps the job green, so check that `sbom.cyclonedx.json` is on the release.
