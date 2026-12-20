# veafCommands — The marker-command dispatcher

**Module ID:** `COMMANDS` | **File:** `veafCommands.lua`

---

## Purpose

The **single entry point** for every command players type into an F10 marker. One DCS event handler
is registered; it then tries each module in a fixed order until one consumes the command.

This page is for **developers** and module authors: a mission maker configures nothing here.

---

## What the module guarantees

**Every command declares its security tier, and forgetting is refused at load time.** Four handlers
out of nine had drifted to "no check at all" with nothing noticing (`SECREV-2`): the tier is now an
argument with no default, and a module that does not declare one does not register.

| Declared value | Meaning |
|----------------|---------|
| `ADMIN` · `SENIOR_PILOT` · `KNOWN_PILOT` | The dispatcher applies the check **before** the handler, on the identity of the marker's author |
| `OPEN` | Open to everyone — said explicitly, rather than achieved by leaving the tier out |
| `veafCommands.SECURITY_HANDLED` | The handler checks for itself, because it reads a password out of the marker text; the dispatcher does not double-check |

The old `L0` / `L1` / `L9` names are accepted for one release and log their deprecation once per
name. An unknown name raises an assertion at registration.

**An unknown tier at dispatch time denies the command** rather than letting it through: registration
already forbids one, so reaching that state means the table was edited at run time.

---

## The order of attempts {#priorities}

Handlers are tried in ascending priority. The first to return `true` consumes the event and the
marker is removed.

A handler that declares its keyphrase (`_move`, `_opposition`…) is only tried when the marker text contains it.
The security check comes after that: a marker reading "RDV here" therefore triggers no password prompt.

| Priority | Module |
|----------|--------|
| 10 | `veafShortcuts` — aliases, which rewrite themselves into raw commands |
| 20 | `veafSpawn` |
| 30 | `veafNamedPoints` |
| 40 | `veafCasMission` |
| 50 | `veafSecurity` |
| 60 | `veafMove` |
| 62 | `veafGroundAI` |
| 70 | `veafRadio`, `veafOpposition` (`_opposition`), `veafCampaignEconomy` (`_task`, persistent campaign) |
| 80 | reserved for `veafRemote`, which registers no handler today |

Aliases come first **by construction**: they translate `-sa6` into `_spawn group, name ...` before
any module sees the text.

---

## The bypass path {#bypass}

`veafInterpreter` runs, at mission start, the commands the mission maker wrote into **unit names**.
That path **bypasses the security check** deliberately: those commands come from the mission's
author, not from a player. It is pinned by a test, so that changing it has to be deliberate.

---

## A mission's marker policy {#marker-policy}

A mission can restrict markers beyond their module's tier, with `veafCommands.markerPolicy`.
It is a function that receives the marker text and answers `nil` (nothing to add), `"ADMIN"` (administrators only) or `"disabled"` (turned off in this mission).
The persistent campaign uses it to reserve or turn off what would be cheating there.
Only a player's marker goes through that policy; the commands of `veafInterpreter` do not.
A refused marker is reported to its author.

## A command typed outside the F10 map {#execute-as}

`veafCommands.executeAs(pos, text, side, level, author)` runs a marker command that comes from elsewhere than the F10 map, the website's map for instance.
It goes through the same handlers, the same marker policy and the same tier checks as a marker a player places; `level` stands for the author's.
It returns whether the command ran, and otherwise why: `policy`, `level`, `unknown`, `not_run`, `refused` or `error`.

---

## `mission.yaml` configuration

None. The module is infrastructure: it always loads.

---

## See also

- [veafSecurity](veafSecurity.en.md) — the tiers, and what an unlisted pilot has to do
- [veafShortcuts](veafShortcuts.en.md) — aliases, served first
- [veafInterpreter](veafInterpreter.en.md) — commands inside unit names
