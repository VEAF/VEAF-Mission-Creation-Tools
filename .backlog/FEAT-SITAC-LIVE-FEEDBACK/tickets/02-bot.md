# 02 — The bot: enemy names masked, notes kept, an old hook said

Status: ✅ done (2026-12-15), not deployed

Repository: `VEAF/DCSServerBot`, plugin `campaign`.

1. In the `advanced` view, an enemy's group and unit names are replaced with neutral ids; the `full` view keeps them.
2. The live answer carries the airfields' sides, the own side's only in `advanced`.
3. The notes come on the existing action route (`kind: notes`), are kept in `Saves/veafSitacNotes.json` and sent to the mission when it asks or when they change.
4. The Lua hook says its version; a hook too old for actions gives `409 hook_outdated` in 3 s, in place of a 10 s silence.
