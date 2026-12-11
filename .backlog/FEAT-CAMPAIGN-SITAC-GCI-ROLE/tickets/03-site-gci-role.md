# 03 — The website's `gci` role: advanced view, real time and radar

Status: ⬜ ready

A `gci` role in the website's admin. A user with it gets the `advanced` view of the campaign map, and the « Temps réel » and « Radar » switches; the backend asks the bot's live route with `view=advanced` for him, never `full`.
A game master keeps `full`. A user with both roles gets `full`.

Done when: a GCI user sees his side and the detected enemy aircraft move in real time with the radar layer, never an undetected one; a pilot without the role sees no switch; the site's tests cover the view chosen per role.
