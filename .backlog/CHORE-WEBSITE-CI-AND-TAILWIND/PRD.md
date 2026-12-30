# CHORE-WEBSITE-CI-AND-TAILWIND — the website's CI runs no test, and tailwind 4 waits

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

Found on 2026-12-15 while folding 34 Dependabot PRs into `VEAF/website-2026` #305 (merged and deployed the same day).

1. **The CI builds the Docker images and nothing else**: no `pytest`, no `vitest`, no `ruff`. A regression goes to `main` with a green CI.
2. `ruff check` reports 4 errors already on `main`.
3. `npm run lint` does not run: eslint is not in the frontend's `devDependencies`.
4. tailwindcss 3.4 → 4 (Dependabot #194, closed) was held back: a rewrite (config in CSS, a new PostCSS plugin package, the `veaf-*` theme to port).

Tickets: [01](tickets/01-ci-runs-the-tests.md), [02](tickets/02-tailwind-4.md).
