# 01 — The Contrôleur profile

Status: ⬜ ready
Type: feature
Repository: `VEAF/website-2026`

## What

1. `PROFILES` gains `controller`, offered to a controller and to a game master only, on a campaign's map and on a server's. It is cut from the same view as Pilote (`advanced`): no change in the bot, none in what the backend serves.
2. **A controller's map opens on it.** The profile a reader picked himself is still remembered and wins.
3. **At its first opening** real time and radar are on, and the layers are set for controlling: control zones, threat circles, aircraft, notes and airfields on; supply, connections and territory off. Every one stays a switch, and the reader's own choices are kept apart from those of the other profiles.
4. **The tools go with the profile**: contact cards, control zones, tactical notes and the choice of the side show in Contrôleur and Maître de jeu, not in Pilote. The pilots' own rights do not change: what a pilot could do or read, he still can.
5. **A game master previews** Pilote and Contrôleur as they really are, tools included; what he cannot do in the preview is not offered.
6. The backend's rights stay on the role, never on the profile the page shows.
7. Texts in French and in English.

## Done when

Tests cover each role against each profile, the opening defaults, a remembered choice, and both previews. Checked in a browser with each profile.
