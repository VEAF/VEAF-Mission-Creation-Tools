# 01 — The website's CI runs the tests, ruff and the linter

Status: ⬜ ready
Repository: `VEAF/website-2026`.

1. A CI job on every pull request: backend `ruff check` and `pytest`, frontend `vitest run` and `npm run lint`, besides the Docker builds.
2. Fix the 4 `ruff` errors on `main`, and add eslint (with the config the repo's `CLAUDE.md` implies) so `npm run lint` runs; fix what it finds, or scope the rules and say why.
3. Make the new jobs required for merging, as the Docker builds are.

Done when: a PR that breaks a test is red.
