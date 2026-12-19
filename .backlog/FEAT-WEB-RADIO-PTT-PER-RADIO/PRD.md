# FEAT-WEB-RADIO-PTT-PER-RADIO — one push-to-talk key per radio in the web radio

Status: 🧑 waiting-human

David, 2026-12-14: « permettre de paramétrer une touche pour chaque radio, indépendamment ».

Today the website's live radio (campaign map and radio page, `VEAF/website-2026`) has a single push-to-talk key (`useLiveRadio.ts`, `PTT_KEY` `veaf.liveRadio.ptt`, default `Space`) that transmits on the selected radio; keys 1 to 0 select the radio (`useRadioHotkeys`).
A pilot used to SRS expects one key per radio, as in SRS's own client: press the key of radio 2 to talk on radio 2 without selecting it first.

One ticket: [01](tickets/01-ptt-key-per-radio.md).
