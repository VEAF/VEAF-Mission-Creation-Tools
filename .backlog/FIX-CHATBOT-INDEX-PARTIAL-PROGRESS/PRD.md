# FIX-CHATBOT-INDEX-PARTIAL-PROGRESS — an index rebuild keeps what it paid for

Status: ✅ done — closed by David, 2026-12-30: the daily rebuild has been green since at least 2026-12-25

Found on 2026-12-15 after merging #1515: the last green run of `Rebuild docs chatbot index` was on 2026-12-08 (`3fd31e13`).
Since then the documentation assistant answers from the documentation of that day.

## The measurement (run logs, 2026-12-15)

| Run | To embed | End |
|---|---|---|
| 2026-12-08 14:29 UTC | 19 | success, the last one |
| 2026-12-08 17:13 UTC | 892 | killed by the job's timeout |
| 2026-12-12 to 2026-12-15, first two runs of each day | 899 to 1065 | killed by the job's timeout |
| every later run of those days | up to 1131 | daily Gemini quota spent |

**The first cause is the timeout, not the quota.**
892 chunks fit in a day's 1000, but at 50 chunks every 61 s they need 18 minutes, and the job had 10 (`timeout-minutes`, added by f29a1f6a8 on 2026-10-22).
Each killed run had embedded about 500 chunks and saved none: `main()` wrote `.embed-cache.json` only at the end, and `actions/cache` saves only when the job succeeds.
Two killed runs spent the day's quota, every day.
Meanwhile the documentation grew, and since 2026-12-14 the missing chunks exceed 1000: no single run can finish any more.

Replaying `chunkMarkdown` over `doc/` at `3fd31e13` and at `develop` gives the same 1131 missing chunks as the log.

## Decisions

- The cache is written after every batch, and the workflow saves it whatever the outcome, under a key of its own: a key is written only once, so one derived from `doc/` would be refused on a re-run.
- The timeout goes to 30 minutes: a full day's quota takes about 20.
- The run still **fails** when the quota stops it. The index is stale, red says so, and the upload is skipped.
- A daily `schedule` at 08:17 UTC, after the reset in both winter and summer time. Nothing re-ran the workflow before; only a documentation merge did.

## Not covered

The Worker embeds each visitor's question with the same model. If the repository secret and the Worker's secret belong to the same Google project, a rebuild that spends the day's quota leaves the assistant unable to search until the reset. To check with David.

Tickets: [01](tickets/01-persist-partial-progress.md).
