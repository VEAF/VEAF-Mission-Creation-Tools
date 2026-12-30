# 07 — spawn settings read nowhere

Status: ✅ done

`veafSpawn.IlluminationFlareAglAltitude` is declared and never read. `_spawn unit` accepts `skill`, `spacing` and `immortal` and ignores them without a word.

Done when each one is applied or removed (with a message for a marker parameter that does nothing); tested.

## Done

`skill` and `immortal` are applied; `spacing` means nothing for one unit, and the command says so.
