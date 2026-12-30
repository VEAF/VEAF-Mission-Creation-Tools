# 01 — A SAM added to a deactivated network takes its neighbours' state

Status: ✅ done

`deactivateNetwork` lights every site by default, then stops Skynet. A group that spawned afterwards went through `iads:addSAMSite`, which ends in `goDark()`, and nothing lit it again.

- [x] `deactivateNetwork` keeps the state it applied (`deactivatedState`), and `addGroupToNetwork` applies it to the element it adds: every way in is covered (birth event, combat zone, campaign, marker).
- [x] The group stays attached, as #261 decided, so `activateNetwork` still takes it back.
- [x] A spawn no longer rebuilds the point defences of a deactivated network: that walks every site, and in `Dcs` mode it switches radars on in a network left dark. `activateNetwork` builds them again.
- [x] Tests for the three states, for a reactivated network and for the point defences.
