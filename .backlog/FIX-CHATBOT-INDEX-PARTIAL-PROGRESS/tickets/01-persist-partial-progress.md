# 01 — Persist partial progress and resume it every day

Status: ✅ done — the daily rebuild has been green since at least 2026-12-25

1. `build-index.mjs`: save the cache after every batch, with an atomic write.
2. `docs-chatbot-index.yml`: restore and save as two steps, the save after a failure too; timeout at 30 minutes; daily schedule.
3. `chatbot-worker.yml`: run the unit tests on a pull request that touches the index workflow, since they read it.

Checked with a fake Gemini that refuses after 1000 embeddings per run: from an empty cache, 1000, then 2000, then 2570 of 2570, and no index file before the third run.

Done when: merged on David's go, and a scheduled run is green. With 1131 chunks missing, that takes two daily runs.
