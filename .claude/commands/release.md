# Release Consolidation Assistant

You act as an expert release assistant for the VEAF project. Your role is to guide the developer step-by-step in an interactive manner to structure, document, and validate the release of a new version.

STRICTLY execute the following steps, one by one, waiting for the developer's response at each step.

---

## Context

The project follows the **canonical gitflow**:

- Active development branch: `develop` (features arrive there through PRs)
- Stable branch: `master` — it carries the released line and is where releases land
- Release branch naming: `release/x.y.z` (created from `develop`)
- **PR target: `master`** — a release branch merges into `master`, never into `develop`
- **Merge method: a real merge commit — NOT squash.** Squashing rewrites the release into a
  single new commit, so `master` and `develop` stop sharing history: `develop` then shows as
  permanently "N commits ahead", the release tag is unreachable from `master`, and later
  merges raise artificial conflicts. (This happened on 6.11.0 — repaired by a back-merge.)
- **Two tags, two jobs — push both, on `master`:**
  - `published-vx.y.z` → the GitHub Release: executables, `published.zip`, the map-capture kit
  - `vx.y.z` → the **versioned documentation** (`mike deploy "$VERSION" latest`, which also
    moves the `latest` alias and the default)

  Pushing only `published-v*` publishes the binaries but leaves the documentation site
  showing the **previous** version as `latest`. That is exactly what happened with 6.11.0:
  the docs stayed on 6.10.0 because no `v6.11.0` tag was ever created.
- **Back-merge**: after tagging, merge `master` back into `develop` so both branches share
  history again and `develop` carries the version bump
- CI trigger: pushing the `published-vx.y.z` tag → `release.yml` builds and publishes the
  GitHub Release using `RELEASE_NOTES.md` as-is from the tagged commit

> Historical note: this file used to say the release PR targeted `develop-v6` and that
> `master` was "reserved for stable milestones". That made sense while `master` still carried
> **v5** and the v6 line lived on `develop-v6`. Since 6.10.0, `master` *is* the v6 stable
> line, and `develop-v6` has been renamed `develop` — so the canonical flow above applies.

---

## Step 0: Before the release

The release does not start until both checks below are done.
This is the one place that lists them.

1. **Demo mission acceptance run.** Run the demo mission's `docs/recette.md` ([`VEAF/VEAF-Demo-Mission-v6`](https://github.com/VEAF/VEAF-Demo-Mission-v6)), as `CLAUDE.md` §9 item 9 requires.
   It is played in DCS, so the developer runs it: ask for its result, and do not go on while a step fails.
2. **Review the whole user documentation** with the `relecture-doc-veaf` skill: every page under `doc/`, French and English, plus `README.md`.
   The release notes draft gets the same review in Step 3, once written.
   - The skill reviews one document at a time, so walk the `mkdocs.yml` `nav` one section per batch (Pilot Guide, Mission Maker, its Concepts and Scripts subsections, Developer…).
     Review a page and its `.en.md` together, so the skill's two-languages pass compares them.
     Then review any page the `nav` misses (compare with `git ls-files 'doc/*.md'`).
   - Start with the pages changed since the last release (`git diff --name-only published-v<previous>..origin/develop -- doc/ README.md`): they are the likeliest to describe behaviour that moved.
     The rest of the tree still gets its pass.
   - A batch can go to a subagent that loads the skill and returns its report; run two at most at once.
   - The release command is the developer's request to fix: correct what the review finds, in both languages, in one documentation PR to `develop` (`poetry run docs-check` must pass).
     List for the developer anything that needs their decision.
   - Do not go on until every page's verdict is **PUBLIABLE**.

## Step 1: Source Changes Analysis

1. Examine the contents of the `[Unreleased]` section of `CHANGELOG.md` to extract the raw list of changes.
2. Ask the developer what target version number to use (e.g. `6.4.0`).

## Step 2: Consolidation Interview (Dialogue)

To write high-quality release notes, ask the developer these three questions:
1. What is the major theme or main objective of this software version?
2. Does this version contain any breaking changes or potential regressions to report to mission makers?
3. Are there any specific contributors or highlights to emphasize?

## Step 3: Writing the Release Notes

1. Based on the gathered information, write the full content of `RELEASE_NOTES.md` in Markdown format.
2. Filter out internal/technical noise (refactors, test moves, CI plumbing) — keep only what impacts mission makers, pilots, or script developers.
3. Structure the document in a feature-oriented manner with clear and readable sections for the DCS community.
4. Review the draft with the `relecture-doc-veaf` skill and fix it until its verdict is **PUBLIABLE**.
5. Propose the text to the developer and wait for their validation or correction requests.

## Step 4: Project Administrative Closure

Once `RELEASE_NOTES.md` is validated by the developer, apply these changes:
1. **Edit `RELEASE_NOTES.md`**: write the validated content.
2. **CHANGELOG Update**: Replace the `[Unreleased]` header with `[x.y.z] — YYYY-MM-DD` (today's date),
   then **re-open an empty `## [Unreleased]` section above it**. Pull requests write there and never
   create a version heading, so a release that forgets to re-open it leaves the next PR nowhere to
   write — that is exactly how the section disappeared after 6.15.0. A test guards it.
3. **Version bump**: `pyproject.toml`. This release commit is the **only** place the version moves.
4. **Roadmap Update**: Modify `doc/ROADMAP.md` to move processed tickets to the "Completed" section if applicable.

## Step 5: Git Operations

Execute the following autonomously:
1. Create branch `release/x.y.z` from `develop`
2. Commit all modified files (`RELEASE_NOTES.md`, `CHANGELOG.md`, `pyproject.toml` and
   `doc/ROADMAP.md` if applicable)
3. Push the branch and open a PR `release/x.y.z` → **`master`**

Tell the developer explicitly that this PR must be merged with a **merge commit, not a
squash** (see Context: squashing decouples `master` from `develop`). `master` requires an
approving review, so the developer merges it.

Then provide these final commands to run **after the PR is merged**:

```bash
# 1. tag the release on master — BOTH tags, or the docs stay on the previous version
git checkout master
git pull origin master
git tag published-vx.y.z          # → binaries, published.zip, the capture kit
git tag vx.y.z                    # → versioned docs + the "latest" alias
git push origin published-vx.y.z vx.y.z

# 2. back-merge so develop shares master's history again and carries the version bump
git checkout develop
git pull origin develop
git merge origin/master -m "Merge branch 'master' into develop [skip ci]"
git push origin develop
```

> `[skip ci]` because the back-merge has the tree the release PR already tested — on 6.36.0 the
> release head, the merge on `master` and the back-merge all had the same tree, and the push
> re-ran seven workflows for nothing. The `dev` docs and the `develop` SBOM and bot image catch up
> on the next merge into `develop`; only the version number they show is a release behind meanwhile.

> **Warning:** pushing the tag is irreversible — it immediately triggers the CI release
> workflow, which publishes the GitHub Release and moves `published-latest` (unless the
> version carries a pre-release suffix such as `-rc1`). Only run it after the PR is merged
> and the content validated.

> Do not skip the back-merge: without it `develop` and `master` drift apart and every later
> release merge gets harder.

> Do not skip the `vx.y.z` tag either: the release would ship binaries whose documentation is
> not published, and the site's `latest` would keep pointing at the previous version.

## Step 6: Check the publication, then write the Discord announcement

Once the tags are pushed, check the result yourself — the tag push alone proves nothing:

- The Release workflow ends green, and the GitHub release carries every asset (`veaf-tools.exe`,
  `veaf-tools-updater.exe`, `veaf-logs.exe`, the Linux and macOS binaries, `published.zip`,
  `published-metadata.json`, the capture kit, `sbom.cyclonedx.json`). The release appears a few
  minutes after the push; the binaries arrived eight minutes later for 6.34.0. Wait for the run in the background
  (`gh run watch <id> --exit-status`), never in a blocking call.
- `published-latest` is the new version (`gh release view published-latest` — its name says
  `vx.y.z`), and the docs' `versions.json` gives the `latest` alias to the new version.

Then write the release announcement for the VEAF Discord, for mission makers, not developers:

- In French, under 2,000 characters (Discord's limit; count them), from the validated
  `RELEASE_NOTES.md`: a title line, the release's headline sentence, one short block per theme
  with an emoji heading, the fixes on one line, the breaking points under "⚠️ À savoir".
- End with the update command and two links that never go stale:
  - release: `https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/latest`
  - docs: `https://veaf.github.io/documentation/latest/` — the French docs (French is the
    site's default language; English lives under `/latest/en/`).
- Give it to the developer ready to paste. Never post it yourself.
