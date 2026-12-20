# 01 — A red attack aimed at a chosen target

Status: ⬜ ready

A campaign declares in `campaign.yaml` an attack red sends at a precise target: a zone, a convoy (ticket 02), a civilian site (ticket 03), an interdicted area (ticket 04).
- **What**: an assault convoy, a strike (CAS or bomber), or both, drawn from the existing raid and assault code.
- **When**: at a time, at an interval, or when an objective opens; only while players are on the server (or a setting says otherwise).
- **Paid** from red's stocks like any sortie, and bound by the rule of the PRD (budget, reserve, back-off, one at a time, logs, worst-case test).
- The players are told like any enemy column or raid (intel delay, SITAC line).

Done when: a declared attack leaves on time toward its target, is refused with a log line when the budget or the back-off says no, and the worst-case test passes; `campaign validate` checks the block; the campaign doc describes it.
