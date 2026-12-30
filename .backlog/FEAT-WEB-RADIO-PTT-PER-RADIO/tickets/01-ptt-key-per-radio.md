# 01 — A push-to-talk key per radio

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Repository: `VEAF/website-2026`, live radio (`frontend/src/composables/useLiveRadio.ts`, `useRadioHotkeys.ts`, `RadioTool.vue`).

1. Each radio of the web client gets its own push-to-talk key, set like today's key (capture the next key pressed); none by default except the current global key, which keeps working on the selected radio.
2. Pressing a radio's key transmits on that radio only, whatever radio is selected; releasing it stops.
3. A key already used (another radio's key, the global key, the 1 to 0 selection keys) is refused with the reason, as today.
4. Saved in the browser, per radio, with the existing radio preferences; an old saved global key still loads.
5. Two keys held at once: decide and write down the rule (transmit on both, or the first one wins); SRS's own behaviour is the reference.

Done when: the keys are saved and reloaded, pressing radio 2's key transmits on radio 2 while radio 1 is selected, tests cover the conflicts and the old preference, and the radio help page says how to set them.
