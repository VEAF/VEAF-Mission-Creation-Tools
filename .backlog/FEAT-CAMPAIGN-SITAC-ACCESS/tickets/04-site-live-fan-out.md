# 04 — Real time: one bot read per campaign and view, whatever the viewers

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

Repository: `VEAF/website-2026`, `backend/app/services/dcsbot.py` (`get_campaign_live`, `open_campaign_lease`).

## Why

Opening real time to every base pilot (decision 4) must not multiply the bot's work by the number of viewers. Today each browser's request every second becomes one bot read.

## What

- The website reads the bot's live table **once per campaign and view per refresh period** and serves every browser from that answer. The backend runs a single uvicorn worker, so an in-memory cache is shared by all requests.
- Concurrent requests for the same campaign and view while a read is in flight wait for that read; they do not start their own.
- The lease (the mission writes its live table only while someone watches) is opened once for all viewers and renewed while at least one viewer remains.
- Push to the browsers (SSE or WebSocket) instead of polling is optional; it is worth it only if the measure below shows polling the website is a cost.

## Done when

- A test with N concurrent viewers of the same campaign and view counts one bot read per period.
- Measured on the dev bench: bot reads per second with 1 and with 10 viewers, before and after; the figures go in the PR.
