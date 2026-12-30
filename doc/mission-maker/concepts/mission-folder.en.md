# The mission folder

## What it is {#what-it-is}

A version-controllable folder holding **everything**: the exploded DCS mission, your configuration,
your scripts, and the tools. It is your unit of work — the `.miz` is now just a build product.

## Creating it {#create-it}

> **The `.\` is required.** The default Windows terminal is PowerShell, which does not search the
> current directory — on purpose. `cmd.exe` accepts both forms, so `.\` works everywhere. See
> [PowerShell or Command Prompt?](../GUIDE.en.md#powershell-vs-cmd).

First put `veaf-tools-updater.exe` in an empty folder, then run it from that folder.
It lays down `veaf-tools.exe` and `published/`, where `prepare` finds the files it copies.
Without `published/`, `prepare` stops with an error.

```powershell
.\veaf-tools-updater.exe
.\veaf-tools.exe mission prepare --template minimal --theatre Caucasus
```

`prepare` fills the current folder: that folder is the mission folder.

Twelve files appear:

```
my-mission/
├── mission.yaml                     # the build configuration
├── src/
│   ├── mission/                     # the exploded DCS mission (extract writes here)
│   ├── options                      # the DCS options table injected into the .miz
│   ├── scripts/
│   │   ├── mission-script.lua       # your Lua
│   │   └── veafDynamicConfig.lua    # dynamic loading (dev/test)
│   ├── presets.yaml                 # radio presets
│   ├── waypoints.yaml               # named flight plans
│   ├── spawnables.yaml              # spawnable aircraft groups (empty = shipped catalogue)
│   ├── dynamic-slot-templates.yaml  # dynamic-slot templates (empty = shipped catalogue)
│   ├── warehouses.yaml              # stock and dynamic slots per airfield
│   ├── spawn-groups.yaml            # ground/sea groups for `_spawn`
│   └── versions.yaml                # weather/time variants
├── published/                       # VEAF scripts and tools (laid down by the updater)
└── .gitignore
```

`--theatre` lays down a synthetic blank mission in `src/mission`: the folder builds with no DCS
round-trip. Without it, `src/mission` stays empty and you must extract a `.miz` into it.

`--template` picks the module set of the generated `mission.yaml`: `minimal`, `standard`, `full`, or
`custom` (interactive). With no `--template`, the shipped default `mission.yaml` is copied as-is.
Whatever the tier, the four *opt-out* community scripts (`STTS`, `CTLD`, `CSAR`, `SKYNET`)
are written out explicitly as `true` or `false`: leaving them out would enable them (see
[the `mission.yaml` gotcha](mission-yaml.en.md#gotcha)).

## Filling it from an existing `.miz` {#from-a-miz}

```powershell
.\veaf-tools.exe mission extract my-mission.miz
```

The `.miz` is exploded into `src/mission/`. The round trip is **repeatable**: opening the built
`.miz` in the DCS editor, saving, re-extracting and rebuilding does not duplicate the VEAF triggers
— the build strips them before injecting them again.

## Comparing two versions of a mission {#compare-versions}

The DCS editor does not always write the mission's tables in the same order: after a mere save, comparing the two files directly can show thousands of lines that have not really changed.
`mission extract` solves this. It rewrites the mission, the warehouses and the texts with the keys always in the same order, so only your real changes are left.

- **Your folder is in Git**: extract the `.miz`, then run `git diff`.
- **You have two `.miz` files**: extract them into two empty folders, then compare the folders with your usual tool.

```powershell
.\veaf-tools.exe mission extract before.miz compare\before
.\veaf-tools.exe mission extract after.miz compare\after
git diff --no-index compare\before compare\after
```

`extract` removes the VEAF and community scripts, and the groups the build injects: the comparison does not show them.

This replaces the v5 "normalizers" (`veafMissionNormalizer` and the Lua dictionary normalizer). v6 has no tool to sort an arbitrary Lua file, such as a server's `options.lua`.

## The gotcha {#gotcha}

**The first argument of `build` is the mission's name, not its folder.**
The folder is the second argument, and defaults to the current directory.
Run from elsewhere, `.\veaf-tools.exe mission build ..\my-mission` takes `..\my-mission` for a name: the tool then works in the current directory, looks for `mission.yaml` and `published/` there, and does not find your mission.
Always run `.\veaf-tools.exe` **from** the mission folder.

And `.gitignore` is **never** overwritten, not even with `--force`: it is yours.

## Going further {#more}

- [Full guide — creating a new mission](../GUIDE.en.md)
- [CLI reference — `prepare`](../../CLI_REFERENCE.en.md#prepare) and [`extract`](../../CLI_REFERENCE.en.md#extract)
