# 01 — The CAVOK line no longer repeats itself

Status: ✅ done
Type: fix

`weather.atis_cavok` in `veafI18n.lua` said « Plafond et visibilité OK, CAVOK » and "Ceiling and visiblity OK, CAVOK": CAVOK already means that, and the English had a typo.
It now reads `CAVOK (aucun nuage sous 5000 ft, visibilité 10 km ou plus)` and `CAVOK (no cloud below 5000 ft, visibility 10 km or more)`.
The thousands take no separator, like the other heights the ATIS prints ("Max wind 0-2000 ft", "4500ft AGL").
