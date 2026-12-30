# 03 — code defects found by the review

Status: ⏸ paused — with the lot (David, 2026-12-30)

Found by the 6.43.0 review of CLI_REFERENCE and TOOLS_REFERENCE, not fixed:

1. `src/python/veaf-tools/veaf_tools/command_tree.py`: the docstring says 25 commands and "four machine-only commands" (L3, L10-11, L188), the comment at L218 "four tool commands, five groups"; the code has 49 commands, 16 machine-only, 6 tool commands and 6 groups.
2. `veaf_build/cli.py:253`: the help of `publish --force` says it overwrites with `--clobber`; the code deletes the release and creates it again.
3. `veaf_build/cli.py:65-75`: `publish` and `build-and-publish` without `--version` look for a `package.json` the repository does not have, while `build` takes its version from `pyproject.toml`.
4. `veaf-tools-config.example.yaml`: `releaseAssetName`, `metadataAssetName`, `verifyChecksum`, `autoConfirm` and `publish.*` are read by no tool.

Items 2 and 3 are fixed by [FIX-DOC-REVIEW-6-44-CLI ticket 06](../../FIX-DOC-REVIEW-6-44-CLI/tickets/06-veaf-build-version.md): this ticket keeps items 1 and 4.

Also stale: the root `ROADMAP.md` ("Refreshed 2026-08-19").

The updater's suffixed versions moved to [FIX-DOC-REVIEW-CODE-DEFECTS ticket 05](../../FIX-DOC-REVIEW-CODE-DEFECTS/tickets/05-updater-suffixed-version.md).

Each fix comes with its test (CLAUDE.md §4).
