# 02 — A FARP a script asks for is never refused

Status: ✅ done

`spawnFarp` refuses a FARP whose escort has nowhere to go, because somebody at the marker reads the message. A trigger's command is silent: the players got a captured FARP with no escort, no supply and no CTLD zone. On Sharko's server the refusal came from the tree probe, on an open field (known limitation `disposition-small-query-blocks-open-grass`).

- [x] With `silent`, the search runs again without the tree probe; if units, statics or buildings take every bearing, the escort goes on the requested one, as for an editor's FARP. `dcs.log` keeps a warning. The tents, props and windsock ignore the trees too, or they would fall back onto an occupied spot.
- [x] A marker's FARP is still refused, with its message (ruling of 2026-08-27).
- [x] Tests for the three cases.

Why the probe answers « no » there is still unknown; an editor's `FARP` platform under the spot is Sharko's lead, not verified.
