# 01 — send through the bot

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)

`veafRadio._transmitViaDcsServerBot` builds `{command = "srsSay" | "srsPlay", text, file, frequencies, modulations, coalition, name, voice, lat, lon, alt}` and calls `dcsbot.sendBotTable` when `veafRadio.SRS_VIA_DCSSERVERBOT` is on and `dcsbot.sendBotTable` exists.
`_transmitViaSRS` tries it first and falls back to the exe path, unchanged, when it returns false.
The position comes from `coord.LOtoLL`, as for the exe's `-L/-O/-A` options; the fields are sent as written, since no shell is involved and the plugin validates them.

Tests: `TestVeafRadioViaDcsServerBot` in `test/lua/test_veafRadio.lua`.
