# 01 — The common settings

Status: ⬜ ready
Type: feature
Repository: `VEAF/website-2026`

## The trap

Today the form saves the three settings with every save (`ContactCardForm.vue`, `save`): typing a callsign alone writes the type's default distance and format on the card.
Such a card would then look set by hand, and the common setting would never reach it.
`show_circle` is not nullable in the database: « not set » and « off » are the same value.

## What

1. A card tells, setting by setting, « set by hand » from « not set ». A save writes a setting only when the controller changed it on that card, or when it was already set there; « not set » is null. `show_circle` becomes nullable, with a migration; on existing cards, false becomes null.
2. A controller and a game master set, in one place, the report distance, the coordinate format and the report circle of all the cards. Each is optional, and one button goes back to the aircraft types' own values.
3. The value used is D3's, everywhere a setting is used: the form, the circle drawn on the radar, the position as displayed. The circle of the common setting shows on every friendly aircraft that has a contact card to open, whether a card was saved or not.
4. The form tells a value set by hand from a common one, and gives it back to the common setting in one click.
5. The setting is kept in the browser, apart per campaign or server if the neighbouring preferences are, else like them. It applies at once to the aircraft on the map and to those that arrive later. The backend never receives it.
6. Respawn: the settings set by hand follow the card as today; the others stay « not set ».
7. Texts in French and in English.

## Done when

Tests cover the three levels for each setting, the callsign saved alone, a new aircraft, a respawn, a second controller who sees no change, and the migration. Checked in a browser.
