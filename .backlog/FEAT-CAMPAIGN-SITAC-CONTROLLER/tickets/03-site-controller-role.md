# 03 — The website's `controller` role: advanced view, real time and radar

Status: ✅ done — [VEAF/website-2026#290](https://github.com/VEAF/website-2026/pull/290), deployed 2026-12-14; the « Radar » switch is ticket 04, shown while real time is on, so it reaches the controller with it

A `controller` role in the website's admin, shown « Contrôleur » (GCI and air traffic control). A user with it gets the `advanced` view of the campaign map, and the « Temps réel » and « Radar » switches; the backend asks the bot's live route with `view=advanced` for him, never `full`.
A game master keeps `full`. A user with both roles gets `full`.

Done when: a controller sees his side and the detected enemy aircraft move in real time with the radar layer, never an undetected one; a pilot without the role sees no switch; the site's tests cover the view chosen per role.
