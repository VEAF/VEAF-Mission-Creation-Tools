# 06 — `_destroy` without `radius` destroys nothing

Status: ⬜ ready

`_destroy` forces `radius` to 0 when it is not given, while the code's own fallback is 150 m: a marker without `radius` destroys nothing and says nothing.

Done when `_destroy` without `radius` uses the 150 m fallback (or refuses with a message); tested.
