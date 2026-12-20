# 03 — The recorder's auto-stop message says what the code does

Status: ⬜ ready
Type: fix
Repository: `VEAF/website-2026`

- The SITAC recorder's auto-stop checks whether the one who started it still holds a slot (`sitac_recorder.py:452`), while the bot's message says « après ton départ du serveur ». Align the message on the code.
