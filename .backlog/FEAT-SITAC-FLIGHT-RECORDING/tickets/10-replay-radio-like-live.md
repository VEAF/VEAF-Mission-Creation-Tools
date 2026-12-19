# 10 — Replayed radio as good as the live radio

Status: ✅ done — website-2026#342, deployed 2026-12-19
Type: feature
Repository: `VEAF/website-2026`

David, 2026-12-19, after hearing the radio of a buffer: it works, but it is the bare microphone, the volume is low, and one cannot tell who speaks nor on which frequency.
Each recorded transmission already carries `sender`, `unit`, `frequency_mhz`, `coalition` and `kind` (`srs` or `web`).

- Play the replayed radio through the live radio's audio engine (`useLiveRadio`): the same radio effects (filters, noise, NATO tone, clicks) and automatic gain, with the same « Effets radio » checkbox and stored setting; plus a volume control.
- A « who speaks » display exactly like the live radio's, and the speaking aircraft highlighted on the map (matched by pilot name in the shown frame).
- A read-only panel of the frequencies used in the period, the active one lit.
- In the player and in the timeshift of the live map (ticket 08).

Done when: tests cover the engine reuse, the speaker match and the frequency list; checked in a browser on a real buffer with radio.
