# 01 — After the release: documentation links and the public artifact

Status: ⬜ ready (after the release of 2026-12-07)

- `VEAF-Servers`, `docs/site/campagne.md`: switch the links from `/documentation/dev/` to `/documentation/latest/` (the comment in the file says so), then republish the pages: from `D:\dev\_VEAF\VEAF-Servers\tools`, `python -m veafservers publish-pages [--what-if]`.
- The public artifact « Campagne dynamique VEAF »: it still says that a zone cut off from every factory stays damaged, and that destroying the factory that feeds it leaves it so. The code says the network no longer repairs it, but the AI helicopter, paid from the side's shared stock, still can (PR #1421). Correct the text with `edit_version`, and add the intelligence announce the other side hears when a factory building is rebuilt.

Done when: the site links resolve under `/latest/`, and the artifact says what the documentation says.
