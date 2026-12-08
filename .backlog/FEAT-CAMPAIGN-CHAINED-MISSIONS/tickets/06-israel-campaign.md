# 06 — Demonstration campaign: Israel in six missions

Status: ⬜ ready

Write, with these tools, the fictional campaign that motivated the lot: six chained persistent missions on the Syria map, from north to south, players blue (coalition under a UN mandate led by France), Israel red with Western equipment (ticket 05). The supporting scenario note is `campagne-israel-missions-enchainees.md`, in the shared notes folder of the control session.

- Frame it as an **alternative history** in the briefing: Israel left South Lebanon in 2000 and Gaza in 2005; the League of Nations is the UN here; the real references are resolutions 242, 338, 425, 497 and 1701, and the precedent of a French-led coalition under mandate (Daguet, 1991, resolution 678). Neutral, technical tone; no political position.
- Exclude by design the nuclear sites and drinking water, and say so in the briefing.
- Coordinates of non-airfield sites (refineries, power plants, ports, towns) are approximate in the note: validate each with `geocode` before writing `campaign.yaml`.
- Map: Syria (covers Gaza measured at 43 m, the Golan, Lebanon, Cyprus, the Negev down to 30.85° N; not Eilat nor Sinai). SinaiMap in a persistent campaign is **not verified**; ask David which modules the pilots own (Mirage 2000C, F1, Rafale).
- The VEAF Campagne server carries one campaign at a time: this one starts after "Bouclier de l'Oronte" or on another instance.

Done when: the six missions exist, `campaign validate` passes on each, two of them were chained and flown (checkpoint before this ticket), and the demo mission `VEAF-Demo-Mission-v6` has its step.
