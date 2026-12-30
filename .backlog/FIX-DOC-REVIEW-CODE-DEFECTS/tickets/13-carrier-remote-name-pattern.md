# 13 — `/carrier` never finds a carrier whose name is typed with its hyphen

Status: ⬜ ready

Found while writing the `veafRemote` page (DOC-REMOTE-AND-COMPARE, 2026-12-30), after the 6.43.0 review.

`findCarrier` in `veafCarrierOperations.executeCommandFromRemote` runs `name:lower():find(_name)` with what the pilot typed as a **Lua pattern**. In a pattern `-` is a quantifier, so `/carrier start CVN-71` does not match the group `CVN-71 Roosevelt` (checked in Lua 5.1: `("cvn-71"):find("cvn-71")` is nil).

With no match, `nil` goes to `startCarrierOperations`, `stopCarrierOperations` and `getAtcForCarrierOperations`, which concatenate it: the pilot sees nothing and the log gets a Lua error.

Done when the search is a plain one (`find(_name, 1, true)`), a name that matches nothing answers the pilot, and the `/carrier` section of `veafRemote.md` and `veafRemote.en.md` drops its warning.
