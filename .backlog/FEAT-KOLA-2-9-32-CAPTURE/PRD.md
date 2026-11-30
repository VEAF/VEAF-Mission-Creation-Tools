# FEAT-KOLA-2-9-32-CAPTURE — Kola captured again on DCS 2.9.32

Status: ✅ done

Follows FEAT-AIRDROMES-DUMP-UNION: DCS 2.9.32.30490 (2026-11-26) added Honningsvåg, Hasvik and Vardø to Kola, a map not installed on David's PC (`kola-airfields-added-by-dcs-2-9-32-unknown`).
Reaper captured it with `veaf-tools dcs capture-map --parking` and sent the two files on 2026-11-29.

Checked by hand before they were committed, read as JSON only: same shape as the other dumps; the 37 airbases of the previous dump keep their ids and names, none moved by more than 10 m (four longitudes differ in the sixth decimal); three added, `Honningsvag` (38), `Hasvik` (39) and `Vardo` (40), inside Kola's bounds; the parking dump covers the 40 airbases with 1 249 stands.

The airdrome table goes from 830 to 833 airfields; Kola gains its parking data, so only Iraq and Nevada ship none (`ai-ground-start-needs-a-parking-capture`, docs of the dynamic slots and of the pipeline).
`kola-airfields-added-by-dcs-2-9-32-unknown` is fixed in 6.41.0, and the capture guide lists Kola as captured again.

One ticket.
