# 01 — Runway data DCS mixes up, read by two mission scripts

Status: ⬜ ready

On an airfield with several runways, `Airbase:getRunways()` gives each runway its own heading but the name and the length of another one (measured 2026-12-14 on 10 theatres, known limitation `getrunways-mixup`).
VMCT #1502 fixed the build-time generator: runway k takes the name of element 2k−1, its length is measured between its two runway spawn points (`Term_Type` 16), its centre is set between them.

Two runtime scripts still read the raw data:
1. `veafAirbases.lua` (around line 275) builds the runways the ATIS uses to announce the runway in use; it corrects the names by hand, field by field. Replace the hand corrections with the same rule as the generator, or with the runway data the build already produces.
2. `veafCampaignOps.runwayLength` (around line 492) takes the longest of the lengths. If DCS only swaps the lengths between runways, the maximum is still right and nothing is to do. Measure it first on Ben Gurion and Ramat David (Syria), whose lengths the generator corrected, and close this part as 🚫 if the maximum is right.

Done when: the ATIS announces the right runway on Ramat David and Ben Gurion with no hand correction left, a Lua test covers the rule, and the `runwayLength` measurement is written here.
