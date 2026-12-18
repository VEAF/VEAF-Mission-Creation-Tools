# 01 — Measure a real evening

Status: ⬜ ready
Type: spike

Before the recorder is written, measure on a real evening on Privé 1 (live feed of the bot, site backend):

- the size of one frame per view (blue, red, game master), aircraft and ground apart;
- the size of one flight of 3 h at the cadence of D4, raw and compressed (gzip, zstd), as full frames and as differences between frames;
- the CPU time of the backend to compress one frame.

Done when: the figures are written in this ticket, with the format chosen (full frames every N s plus differences, or full frames only) and D4 confirmed or changed.
