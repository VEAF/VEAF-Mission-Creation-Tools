# FEAT-SITAC-CARD-CONTENT — choose with checkboxes what the labels and the sheets of the aircraft show, and one colour per radio

Status: ✅ done — shipped, not checked in game; closed 2026-12-30 (David: production is the test), what to look for is in [untested-in-production](../../docs/agents/untested-in-production.md)

David, 2026-12-17, during a flight on Privé 1: « le réglage de la fiche par défaut doit permettre de choisir avec les checkboxes ce qu'on veut mettre sur la fiche ».
He chose both parts below the same evening, then added a third: a colour per radio, shown on the pilot who talks ([ticket 03](tickets/03-radio-colours.md)).

Two things are called « fiche » by the users, and neither is set from the « Fiches » tab of the Radar panel (FEAT-SITAC-CARD-COMMON-SETTINGS):

- **The label** beside the aircraft on the map (« Étiquette »). Its common checkboxes exist, at rest and on hover, but in the toolbar's « Réglages » (`ScopeSettings.vue`). On an aircraft's own sheet, the same checkboxes sit next to the card's other settings, so David looked for the common ones in « Fiches ».
- **The sheet** that opens on a click on an aircraft (`CampaignScopeLayer.vue`, `ContactCardForm.vue`). Its content is fixed.

## Decisions

The two parts are David's choice. The details are proposed by the control session; each one holds unless David says otherwise.

| # | Question | Decision |
|---|---|---|
| D1 | Where the label's common checkboxes go | In the « Fiches » tab, for those who have it (Contrôleur and Maître de jeu). The others keep them in « Réglages », their only place. Never in both at once: « Réglages » then says where they went |
| D2 | What can be hidden on the sheet | Group, fuel, weapons, bullseye, BRAA lines, transponder, position, mission, zone, report settings (distance, coordinates, circle), notes |
| D3 | What always stays | The name and the callsign, the type and the side, altitude, speed and heading, « non détecté », the buttons, the label's choice, and the respawn question, which waits for an answer |
| D4 | By default | Everything is ticked: nobody's sheet changes until they untick something |
| D5 | Whose setting | The user's own, in their browser, as the common settings are |
| D6 | One aircraft's sheet | No setting aircraft by aircraft: the sheet opens on a click, one common choice is enough. The label keeps its own per aircraft |
| D7 | A hidden field that holds a value | It is kept: hiding never erases, and saving a card leaves a hidden field as it was. A small line on the sheet says that some fields are hidden, and opens the setting |
| D8 | The radios' colours | A fixed palette without red nor blue; the guard stays red; the choice stays in the browser |

## Tickets

| # | Ticket | Repository |
|---|---|---|
| 01 | [The site](tickets/01-site.md) | `VEAF/website-2026` |
| 02 | [Documentation](tickets/02-doc.md) | VMCT (this one) |
| 03 | [One colour per radio](tickets/03-radio-colours.md) | `VEAF/website-2026` |

The site alone: no mission to rebuild, no bot to update.
