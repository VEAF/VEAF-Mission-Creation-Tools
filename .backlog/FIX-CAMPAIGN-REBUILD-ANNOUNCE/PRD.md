# FIX-CAMPAIGN-REBUILD-ANNOUNCE — the enemy hears of a rebuilt factory building

Status: ✅ done

Flight check: on the Campagne server, when the enemy side rebuilds a factory building by supply helicopter, the other side reads "Intelligence: <zone>: a factory building has been rebuilt (N of 3 standing)." at the helicopter's landing.

Measured in the Campagne server's `dcs.log` on 2026-12-06: at 20:20:38 red rebuilt building #1 of the Al-Safira factory by supply helicopter and blue was told nothing, the helicopter's departure being the only thing announced to the enemy. David asked for the rebuilding to be announced to the other side as well, for a factory building only, not for a garrison mended.

The same evening, at 21:08:56, the last Al-Safira factory fell; the network said "Kuweires is cut off from every factory and depot", and at 21:10:28 red sent a supply helicopter to Kuweires all the same. The code agrees: `supplyTarget` picks any damaged zone of the side, the helicopter is paid from the side's shared stock (`paidSortie`), and no factory or network test stands in the way. The documentation said a cut-off zone stays damaged and that destroying the factory leaves it so: wrong, only the network (convoys) stops. The pages now say the AI's helicopter still mends it while the stock covers its price and the reserve, and that the helicopter must be shot down or the stock emptied.

Two tickets in one branch and one PR.
