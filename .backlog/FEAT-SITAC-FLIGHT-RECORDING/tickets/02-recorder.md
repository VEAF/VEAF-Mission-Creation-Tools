# 02 — The buffer and the recorder

Status: ✅ done — VEAF/website-2026#335, deployed 2026-12-19
Type: feature
Unblocked on 2026-12-19 (David): built before the measure. The cadences of D12 are settings; the recorder logs its own size and compression time for ticket 01.

In the site: the per-server setting (D1), the rolling buffer (D2), the master switch (D3), saving from the buffer (D4), the recorder with its optional head from the buffer and its automatic stop (D5), the schedules (D6), the three roles in `MAPPABLE_ROLES` (D8), the storage of D13 with the radio copied from the gateway (D14), the retention (D15), D16 and D17.
In the SITAC: the master switch, the save and record buttons, the schedules, a red dot while the recorder runs.

Done when: tests cover the buffer's 2 h window, a save of part of it, a recorder started with and without a head, the stop 30 min after the starter left (and when the starter was never there), a schedule, two schedules that overlap, the master switch, each role, a backend restart in the middle (nothing lost but the gap); a real evening on Privé 1 recorded.
