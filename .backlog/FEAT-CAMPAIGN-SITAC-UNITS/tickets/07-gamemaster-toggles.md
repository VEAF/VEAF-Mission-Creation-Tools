# 07 — The game master's map starts as a pilot's, and switches on what only the game master sees

Status: ✅ done (David, 2026-12-07: deployed on the site and tested)
Type: feature
Repository: `VEAF/website-2026`

## Read

The PRD of the lot, decision 3. David, 2026-12-06, looking at the full view: a game master should not see everything at once. **By default the map shows what a standard pilot sees**; the extras only the game master can see are **switched on by hand**, one by one.

The `full` view already carries all of it: every unit with its `detected` flag, both sides' resources, both sides' supply. Nothing is added in VMCT or in the bot: this is the site hiding it until asked.

## To do (tests first)

- In the `full` view, **the default is the advanced pilot's view**: enemy units with `detected = false` hidden; the enemy's stock and the enemy's supply hidden. The players' side is shown whole.
- A **switch per extra**, in the map's layer control (the same control as the other layers), each off by default and each shown **only in the full view**:
  - enemy units not detected;
  - the enemy's supply network (routes, deliveries, factories);
  - the enemy's resources (stock and production), in the header and the panel.
- The switches are the **page's own**: a pilot or a visitor never sees them, and the backend does not change (the `full` view is still only for the game master role).
- The choice **stays across the 30 s refresh**, as the hidden layers already do; it is kept for the page (and for the full-screen tab if it is cheap), not saved on the account.
- Names in `useCampaignMessages.ts` (fr and en); the level line keeps saying « Vue maître de jeu ».
- Docs (the campaign page of the site, README) and CHANGELOG.

## Done when

A game master opens the map and sees the same things as an advanced pilot; each switch adds exactly its own extra and nothing else; an advanced pilot and a visitor have no such switch; with tests.

## Open (David)

- "A standard pilot" is read as the **advanced pilot** (detected units, the players' supply). If the default should be the visitor's view (no units), say so: it is one line.
