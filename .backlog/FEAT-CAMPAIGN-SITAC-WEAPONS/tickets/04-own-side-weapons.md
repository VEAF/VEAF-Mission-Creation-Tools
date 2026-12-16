# 04 — A pilot and a controller see their own side's weapons in flight

Status: ⬜ ready
Type: feature
Repositories: `VEAF/DCSServerBot`, then `VEAF/website-2026`

David, 2026-12-16, after an AMRAAM a blue pilot fired did not show on his map: « le GM voit toutes les armes, le pilote (contrôleur) uniquement les armes de son camp ». It replaces decision 1.

## What

| View | Weapons in flight |
|---|---|
| Game master (`full`) | All, as today |
| Controller and pilot (`advanced`) | Those fired by the side the view is cut for, only |
| Public | None |

1. **Bot**: `reader.live_view_of` keeps, in the `advanced` cut, the weapons whose `side` is the view's side, through a whitelist of keys. A weapon without a side is left out. An enemy weapon never leaves the bot, even aimed at the reader.
2. **Website backend**: `_read_campaign_live` empties `weapons` below `full` today; it keeps the own side's instead, and filters again by side. A bot too old keeps sending none: nothing breaks.
3. **Website frontend**: the « Pilote » and « Contrôleur » previews of a game master show the own side's weapons; the layer « Armes en vol » is offered to these views.
4. **A pilot in a red slot** (FEAT-SITAC-PILOT-SIDE-BY-SLOT) sees red's weapons, never blue's.
5. **Impacts stay the game master's**: an impact says what it hit, which may be an enemy nobody detected.

## Done when

Tests in both repositories cover the three views, both sides, and a weapon without a side. The README of each repository says the new rule. On the campaign, a blue missile shows in the Pilot view while it flies, and an enemy SAM shot does not.
