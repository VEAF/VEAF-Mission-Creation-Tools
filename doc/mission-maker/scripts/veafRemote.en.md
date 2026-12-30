# veafRemote — Remote commands

**Module ID:** `REMOTE` | **File:** `veafRemote.lua`

---

## Purpose

Connects the mission to the DCS server. This module:

- runs in the mission the commands typed in the **chat** (`/atis`, `/alias`, `/carrier`…);
- keeps each player's level and the unit they sit in, which [veafSecurity](veafSecurity.en.md) reads to allow a secured command.

---

## Requirements {#requirements}

- A **dedicated server** with the [VEAF server hook](veafServerHook.en.md). The hook reads the chat and passes the command to the mission. Without it (in single player, for example), no chat command works.
- A pilot listed in [`veaf-pilots.txt`](veafServerHook.en.md) with a level of **1 or more**. Any other player's command is refused with no answer on screen.

A chat line that starts with `/` is never shown to the other players, even when the command is refused.

---

## Enable

```yaml
modules:
  REMOTE: true
```

The module has no other setting. Each command belongs to another module, and exists only when that module is active in the mission.

---

## Available commands {#commands}

A command is written `/<name> <text>`. The name is case-insensitive.

| Command | Module needed | Effect |
|---------|---------------|--------|
| `/atis`, `/atc`, `/weather` | `WEATHER` | Weather and information on the nearest airfield: see [veafWeather](veafWeather.en.md#chat-commands) |
| `/air list`, `/air start <mission>`, `/air stop <mission>` | `COMBATMISSION` | Combat missions: see [veafCombatMission](veafCombatMission.en.md#remote) |
| `/carrier …` | `CARRIER` | Carrier operations: see [below](#carrier) |
| `/alias …` | `SHORTCUTS` | Runs an alias without placing a marker: see [below](#alias) |
| `/secu elevate` | `SECURITY` | Raises your group to your level for 2 minutes: see [veafSecurity](veafSecurity.en.md) |
| `/point` | `NAMEDPOINTS` | Only answers that named points have no remote command |

When the name is unknown, the mission answers the pilot with the list of available commands. When you typed the beginning of exactly one name (`/sec elevate`), it suggests the full command but does not run it.

The commands `/send`, `/pause`, `/restart`, `/restartnow`, `/halt`, `/haltnow` and `/code` are handled by the server and never reach this module: see [veafServerHook](veafServerHook.en.md).

### `/carrier` {#carrier}

| Command | Effect |
|---------|--------|
| `/carrier list` | Lists the carrier groups |
| `/carrier start <name> [minutes]` | Starts air operations, for 45 minutes by default |
| `/carrier stop <name>` | Stops air operations |
| `/carrier atc <name>` | Shows the carrier's information |

`<name>` is a part of the group's name, **in one word**. For the group `CVN-71 Roosevelt`, type `CVN-71`, `71` or `roosevelt`. When no group matches, the mission tells you. With no name, it is the mission's only carrier, when there is one.

```
/carrier start roosevelt 60
```

### `/alias` {#alias}

```
/alias [position] -<alias> [options]
```

The position is written **without spaces**, in MGRS or as latitude and longitude:

```
/alias 37TGG1234512345 -sa6
/alias N42:30:00E041:30:00 -sa6
/alias -airstart Strike-North
```

- A position after the alias works too, as on a marker: `-sa6#<named point>`.
- With no position, only the aliases that do not need one work, such as `-airstart`.
- The [alias's tier](veafShortcuts.en.md#alias-level) applies with your level, as for a marker.

See [the list of aliases](../../ALIASES.en.md).

---

## Adding your own command {#custom-command}

In `mission-script.lua`, give a name and a function to `veafRemote.registerRemoteModule`:

```lua
veafRemote.registerRemoteModule("backup", function(parameters)
  local pilot, pilotName, unitName, command = unpack(parameters)
  if pilot.level < veafSecurity.LEVEL_SENIOR_PILOT then
    veafRemote.answerPilot(unitName, "This command is for trusted members only.")
    return false
  end
  veafRemote.answerPilot(unitName, "Backup requested: " .. command)
  return true
end)
```

The pilot then types `/backup north`.

| Value received | Content |
|----------------|---------|
| `pilot` | A table `{ name, level }`: the pilot's name and level |
| `pilotName` | The pilot's name |
| `unitName` | The unit they sit in |
| `command` | The text typed after the command's name |

- The name holds only unaccented letters and digits. Avoid the server's names, such as `send` or `pause`: the hook keeps them for itself.
- **Check the level yourself.** The hook only requires level 1.
- `veafRemote.answerPilot` shows the message to that pilot only. A spectator, who has no unit, gets nothing.

---

## A command does not answer {#troubleshooting}

Search `dcs.log`, on the server:

| Message | Cause |
|---------|-------|
| No `VEAFHOOK` line | The hook is not installed, or the server has not been restarted since |
| `Unknown pilot [...] sent chat message` | The pilot is not in `veaf-pilots.txt` |
| `Player ... was denied running command` | Their level is too low |
| `typed an unknown command` | The name is wrong, or the command's module is not active |
| `Error when [...] tried running` | The command failed; the error follows on the same line |

---

## What about the old `_remote` command? {#legacy}

The `_remote` marker and the SLMOD bridge no longer exist: this module now only receives the chat. A `_remote` marker does nothing.

---

## See also

- [veafServerHook](veafServerHook.en.md) — install the hook and list the pilots
- [veafSecurity](veafSecurity.en.md) — levels and passwords
