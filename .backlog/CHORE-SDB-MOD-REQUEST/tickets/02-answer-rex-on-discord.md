# 02 — Answer Rex on Discord once David has decided

Status: ⬜ ready
Type: chore (communication)
Files: none

Rex asked twice and has had no answer. First on **2026-11-22 15:57**, then again on **2026-12-02 21:59**, in `#🪲retours-et-suggestions-outils-veaf`, thread *Retours sur la campagne dynamique*.

The message to answer, the 2026-12-02 one:

```powershell
Start-Process "discord://-/channels/471061487662792715/1572010616795959566/1577791332062335187"
```

His first ask, with the link to the mod: id `1574076370466644001`, same channel.

**Wait for David's decision before writing anything.** The answer is his call, not the session's. This ticket closes after he has said yes or no.

What the answer owes him, whichever way it goes:

- He was **right** about the warehouses: ours are unlimited, so stocking the mod's own `ModernF15E_GBU_39` item would never have been the problem.
- He was **wrong** about the mod being optional, and the reason is worth giving plainly: the SDBs only work in multiplayer if the mission carries the mod's static object, and any mod unit in a mission locks out every client that lacks the mod. Not an integrity-check setting we could relax — the join button goes dead. It is not like the Hercules, where a pilot without the mod just cannot take that slot.
- The cost is on **every** campaign pilot, not only the F-15E ones.
- The mod's author himself lists multiplayer parity as still to be verified, in the v2.8.0 README.

Two rules on the posting itself, both from `.claude/skills/discord-thread/`:

- Rex is talking to **David** in a plain discussion channel, not to the support bot. So it goes out as David, through the Discord MCP (`discord__send_message`), in **his** voice — short lines, spoken tone, no bold headings, no bulleted emoji.
- Posting needs David's explicit go on the exact text. Draft it, show it, wait.

Say what would change our mind, so the no is not a door closed: versioned release assets we can pin, and the author reporting multiplayer parity as verified. He is the one who follows this mod, he will see it before we do.
