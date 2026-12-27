# FIX-ATIS-CAVOK — the ATIS says CAVOK under a clear sky, and says it once

Status: ✅ done

Origin: a controller reported on VEAF-Academy, whose text copies VMCT's ATIS, that « Plafond et visibilité OK, CAVOK » is redundant. Reading the source also showed that a clear sky is not announced CAVOK. David approved both fixes in one PR (2026-12-27); a twin PR fixes the app.

## What was read on 2026-12-27

- `veafWeatherData:isCavok()` answers false with no clouds since the module's first version (#272, 2024-12-02). Neither the commits nor #272 and #273 give a reason for it.
- Its two callers are `toStringAtis` (the ATIS and the slot welcome brief) and `_sitacCloudsOf`. The « SKC » code is a METAR draft, commented out, that does not call it.
- `_sitacCloudsOf` returns before it calls `isCavok` when there are no clouds, so the `sitac` contract (`clouds` absent) holds without a change.
- A fog that covers the airfield lowers `VisibilityMeters`, so the visibility test is enough to refuse CAVOK.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [The CAVOK line no longer repeats itself](tickets/01-cavok-text.md) | ✅ |
| 02 | [A clear sky is CAVOK](tickets/02-clear-sky-is-cavok.md) | ✅ |

One branch, one PR. Tested on the Lua mocks, not in DCS.
