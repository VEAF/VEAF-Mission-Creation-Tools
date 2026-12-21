# 01 — The radio plan gives a channel to the players' rear bases

Status: ⬜ ready

`campaign_manager/radio_plan.py` (`airfields = [...]`, about l.118) puts on the VHF list only the airfields of the players' zones. A rear base the campaign keeps by its id (an airbase of the players' side in the template that is not a zone, like Akrotiri in the Israel campaign) gets no channel: a pilot taking off there has only channel 1 « Home Base », set by hand.
- Add those rear bases to the airfield channels, after the zones' airfields.
- The VHF list stops at 20 channels: with one more airfield, the last flight (Lion, a tanker) lost its VHF channel in the Israel build. Decide with the code what gives way when the list is full, say it in the doc, and make `campaign next` warn when a channel is dropped.
- Test: a campaign with a rear base outside the zones gives it a VHF channel; a full list warns.
- Doc FR + EN where the radio plan is described.
