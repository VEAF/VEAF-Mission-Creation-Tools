# 01 — `side` wins over an alias's country

Status: ⬜ ready
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- In an alias that already fixes a country, `side` does not replace it (`veafSpawnCore.lua:392-399`); 29 aliases are concerned, and `-arty, side red` spawned a blue battery. A written `side` drops the other side's country; test: `side red` gives red.
