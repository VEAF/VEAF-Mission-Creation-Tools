# FIX-CAMPAIGN-RADIO-REAR-BASES — a rear base gets its radio channel, the AWACS answers to its plan name

Status: ⬜ ready

Origin: building the Israel campaign mission on 2026-12-21. Akrotiri, a blue rear base with dynamic slots that is not a campaign zone, got no VHF channel from `campaign next`; it was added by hand to the generated `src/presets.yaml`, which the next `campaign next` would erase. On the same build the AWACS named « Magic » in the radio plan answered as « Overlord 1-1 » in DCS, a defect inherited from the Oronte template. David asked for this lot on 2026-12-21 (« Oui, ouvre-le »).

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [The radio plan gives a channel to the players' rear bases](tickets/01-rear-base-channel.md) | ⬜ |
| 02 | [The AWACS callsign matches its name in the radio plan](tickets/02-awacs-callsign.md) | ⬜ |

One branch, one PR.
