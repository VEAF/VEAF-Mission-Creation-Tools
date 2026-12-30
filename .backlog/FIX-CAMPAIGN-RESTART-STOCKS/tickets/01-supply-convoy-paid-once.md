# 01 — A supply convoy is paid back once

Status: ✅ done
Type: fix

The save kept a supply convoy without its `kind`, so the load treated it as an assault: its vehicles joined the counter-attacks' reserve and their price the stock, on top of the delivery `veafCampaignLogistics.save` already pays back.

- The save writes `kind`, and `applySave` leaves a supply convoy to the logistics.
- A save with no `kind` tells a supply convoy by its name, `<from> - <to> supply`, numbered or not. #1567 took them all for assaults, but supply convoys were saved before this fix.
- Found on the way: a delivery whose convoy was just retired stays in the list until the next beat, and a save written in between paid it back a second time. `save` now skips it.

Unchanged: a restart pays back the whole delivery, even when the convoy had lost vehicles, as the documentation says.
