# 03 — One colour per radio

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../../docs/agents/untested-in-production.md)
Type: feature

David, 2026-12-17: « ajoute aussi une couleur par radio, avec un effet coloré sur le pilote qui parle (comme maintenant mais en couleur) ».

Today a pilot who talks pulses in green on the map, in red on the guard, whatever the radio that hears him (`campaign-speaking`, `campaign-speaking-guard`).
With several radios open, nothing says which one.

1. **The colour.** Each radio has one, chosen from a fixed palette with a small button beside its name in `RadioTuning.vue`. It is shown without opening anything, on the map's radio tool and on the radio page. Each radio starts with its own: radio 1 keeps today's green.
2. **The palette.** Ten colours, one per possible radio, told apart on the map's light and dark backgrounds. No red nor blue: they are the two sides' colours, and red is the guard's.
3. **The map.** The pilot who talks pulses as today, in the colour of the radio that hears him, and his microphone badge takes it too. Both drawings follow: `CampaignMap.vue` and the radar's `CampaignScopeLayer.vue`. `Speaker` carries the radio's colour, and `speakingPlayers` gives it back.
4. **The panel.** The frame and the name of a radio that receives take its colour instead of the green.
5. **The guard** stays red, whatever the radio: it is an alarm.
6. **Heard on several radios at once**: one ring per colour, one inside the other, two at most, the lowest radio numbers first.
7. **Where it is kept.** In the browser, by radio number, beside the push-to-talk keys (`pttKeys.ts`). Removing a radio shifts the colours as it shifts the keys.

Done when: tests cover the default colours, a chosen colour kept after a reload, an unknown stored value, the speaker's colour on both drawings, the guard, two radios at once, and a radio removed.

To check on the site: two radios on two frequencies, a pilot talks on one then on the other: his symbol changes colour with the radio.
