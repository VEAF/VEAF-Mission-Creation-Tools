# 02 — The persistent dossier shows `intent`, `objectives` and `concept`, or `validate` warns

Status: ⬜ ready

- `theatre_dossier.py` shows `intent` and `concept` (phases and `attention`) for a persistent campaign, reusing the page builders of `briefing_deck.py` (`_intent_page`, `_concept_page`) rather than copying them.
- `objectives`: compare with what the dossier already generates. If the written section adds something, show it; if it would duplicate the generated page, do not show it and make `campaign validate` warn that `objectives` is not shown in a persistent campaign (FR + EN locale keys).
- Any other section `briefing_prose.py` accepts and the persistent dossier does not show gets the same `validate` warning, so no written text is dropped silently.
- Tests: a persistent campaign with `intent` and `concept.attention` has them in the dossier pages; a section not shown raises the warning; the multi-mission deck is unchanged.
- Doc FR + EN: the `briefing.yaml` reference says which sections a persistent campaign shows.
- `CHANGELOG.md` entry under `[Unreleased]`.
