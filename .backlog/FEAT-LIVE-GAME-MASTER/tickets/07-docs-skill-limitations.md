# 07 — Documentation, skill, known limitations

Status: ⏸ paused

Repositories: VMCT, `VEAF/DCSServerBot` (the plugin README).

- A page `doc/.../game-master-live.md` and its `.en.md`, in the `nav`: for whoever runs a session — the bot key to give Claude and where it goes, what the three actions do, what they cannot do (no raw Lua, no autonomous loop), the journal and how to grep it.
- The support bot's page index refreshed (`refresh_doc_pages.py`).
- The `veaf-mission-authoring` skill (plugin) gains a short section: during a flight, read with `live_situation` before acting, give the coalition explicitly, say where things were put, and which side Claude plays (D3).
- The page says how to give Claude a free hand (D2): allowing the live actions in Claude Code's permissions, for the session or for good.
- `known-limitations.yaml`: ticket 05's measurement; then `docs/agents/dcs-runtime-traps.md` regenerated.
- The bot plugin's README documents the routes of ticket 02 and their keys.
- `CHANGELOG.md`, `[Unreleased]`, one entry at the end.
