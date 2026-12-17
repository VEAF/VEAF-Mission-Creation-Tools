# 01 — The nine defects

Status: ✅ done

### 1. QRA chains without assignment are lost

- **What `convert-v5` does:** `_extract_qra_chains` (`mission_builder/config_migrator.py`, about line 1108) only anchors on `x = VeafQRA:new()` (`_QRA_START_RE`). A chain written without assignment, such as `VeafQRA:new():setName(...)...:start()` inside `if veaf then ... end`, is neither extracted nor reported. The result is `modules.QRA: true` with no definitions, and the two QRA disappear.
- **What it should do:** also anchor on a bare `VeafQRA:new()`, and keep the same `:start()` end detection. If a `VeafQRA:new()` is found but cannot be parsed, write a warning in the report.
- **v5 source:** two chains, `QRA_Saint_Omer` and `QRA_Etaples`. Each has `setRandomGroupsToDeployByEnemyQuantity(n, {Bf109, Fw190A8, Fw190D9}, ceil(n/2))` for n = 1..10, `setDelayBeforeActivating(60)`, `setDelayBeforeRearming(600)`, and `VeafQRA.ToggleAllSilence(false)`.
- **Hand fix (reference):** `modules.QRA` with `enabled: true`, `silence_all: false`, and two `definitions` (coalition RED, enemy BLUE, trigger zone = name). There are 10 `groups_by_enemy_count` entries, `random_pick: ceil(n/2)`, `delay_before_activating: 60`, `delay_before_rearming: 600`, `react_on_helicopters: false`, and no `airport_link`.

### 2. `veafCombatMission.AddMission(...)` is lost

- **What `convert-v5` does:** `_ADD_MISSIONS_RE` (`config_migrator.py`, about line 1263) only matches `veafCombatMission.AddMissionsWithSkillAndScale(`. A mission added with `veafCombatMission.AddMission(VeafCombatMission:new()...:initialize())` is ignored and not reported.
- **What it should do:** also match `AddMission(` and reuse `_parse_combat_mission`, which already handles `[[...]]` briefings, `setSecured`, `setRadioMenuEnabled` and elements.
- **Hand fix (reference):** top-level `combat_missions` with `Escort-B17-raid-Etaples` (`secured: true`, `radio_menu_enabled: true`, the v5 briefing as a block scalar) and one element `B17` holding the four `B17_raid_Etaples_*` groups.

### 3. `veaf.config.ww2: false` is carried as a value; the era is not set

- **What `convert-v5` does:** `_extract_module_settings` (`config_migrator.py`, about line 741) takes `veaf.config.ww2 = false` as a scalar setting. It ignores that the v5 script then sets it to `true` from `env.mission.theatre` (`thechannel`, `normandy`). The result is `module_settings: veaf.config.ww2: false` and no `mission.era`.
- **What it should do:** drop `veaf.config.ww2` from `module_settings`. Write `mission.era: WW2` when the theatre is a WW2 one (TheChannel, Normandy, MarianasWWII) or when the v5 script sets `ww2 = true`.
- **Hand fix (reference):** `mission.era: WW2`, and the `veaf.config.ww2` line removed. The builder already detects the era when it is missing, so the wrong `false` was the real risk.

### 4. Dead code is converted

- **What `convert-v5` does:** `veafSecurity.authenticated = false` inside `if (false) then ... end` is extracted into `module_settings` (same function as defect 3).
- **What it should do:** skip assignments inside a block that is always false (`if false then`, `if (false) then`, and `if X and false then`, the pattern v5 uses to disable Sanctuary).
- **Hand fix (reference):** line removed.

### 5. Modules are enabled from their `if xxx then` guard, not from what v5 loaded

- **What `convert-v5` does:** `_active_module_ids` (`config_migrator.py`, about line 349) enables a module when `missionConfig.lua` has a guarded `initialize`. On the Channel it gave `CSAR: true`, although the v5 triggers never loaded `CSAR.lua`. It also gave `CARRIER: true`, `CTLD: true` and SKYNET enabled with `veafSkynet.DynamicSpawn` and `DelayForStartup` settings, for a mission that has no carrier, helicopter, CTLD zone, radar or SAM.
- **What it should do:** for the community scripts (CSAR, CTLD, SKYNET, and the rest), enable only what the v5 triggers or `mapResource` actually loaded. The AIEN check already does this (`_v5_mission_names`, `v5_converter.py`, about line 1303). Optionally, report a loaded module that has no content to act on (for example SKYNET with no SAM or EWR in the mission).
- **Hand fix (reference):** `SKYNET: false`, `CTLD: false`, `CSAR: false` and `CARRIER: false`, each with a one-line reason. The WW2 precedent is Normandy-v6, which has none of these.

### 6. The simplified radio presets are wrong for warbirds

- **What `convert-v5` does:** the radio converter (`mission_builder/v5_pipeline_converters.py`, `channel_lists` projection) writes a simplified `presets.yaml`, plus a faithful `presets.v5.yaml` that the build does not load. On the Channel, the simplified file:
  - gives the Bf 109 K-4 VHF frequencies (121.5, 120.x) outside its FuG 16 band (38–42 MHz), where the v5 file had 39, 38.4, 41 and 42;
  - empties Mosquito radios 2 and 3 (HF 3–10 MHz in v5), and puts UHF channels on its radio 4;
  - empties TF-51D radio 2.

  Radios built from the two files differ on every client unit of 15 of the 19 type/coalition pairs. The warning lists 14 approximated aircraft but does not say that some of them get frequencies their radio cannot tune.
- **What it should do:** when a projected aircraft would get a channel outside its radio's valid range, or lose a radio, use the faithful v5 entries for it. Otherwise, make the faithful file the default `presets.yaml` when the v5 file carries warbird or special entries.
- **Hand fix (reference):** `presets.v5.yaml` renamed to `presets.yaml`, header comment rewritten.

### 7. `mapResource` keeps the v5 script entries

- **What `convert-v5` does:** after the promotion (`mission_builder/mission_promoter.py`, `promote_mission_to_v6`), `src/mission/l10n/DEFAULT/mapResource` still has the nine v5 `DictKey_ActionText_*` entries (`mist.lua`, `DCS-SimpleTextToSpeech.lua`, `CTLD.lua`, `WeatherMark.lua`, `skynet-iads-compiled.lua`, `Hercules_Cargo.lua`, `HoundElint.lua`, `veaf-scripts.lua`, `missionConfig.lua`). No trigger reads them, and the files are not in the `.miz`. Each build carries them into the `.miz` again.
- **What it should do:** when the v5 load triggers are removed, also remove the `mapResource` entries that only those triggers used.
- **Hand fix (reference):** the nine lines removed (commit `816332b`).

### 8. `mission.name` comes from `MISSION_NAME` in `missionConfig.lua`, not from `build.cmd`

- **What `convert-v5` does:** `_extract_identity_and_security` (`config_migrator.py`, about line 933) takes `veaf.config.MISSION_NAME` (`VEAF-Open-Training-Mission-WW2-TheChannel`). The published `.miz` name was set by `set MISSION_NAME=VEAF_OpenTraining_WW2_TheChannel_ICAO_EGLL` in `build.cmd`. The v6 build was therefore named differently from the server file, and the publishing tool could not find it.
- **What it should do:** when `build.cmd` sets `MISSION_NAME`, use it for `mission.name`, because it is the `.miz` name, and say so in the report. It is also the obvious source for `--icao` (the `_ICAO_XXXX` suffix) when the option is not given.
- **Hand fix (reference):** `mission.name: VEAF_OpenTraining_WW2_TheChannel_ICAO_EGLL`.

### 9. An empty `dynamic-slot-templates.yaml` is created

- **What `convert-v5` does:** the aircraft-groups conversion writes `src/dynamic-slot-templates.yaml` with no template (`coalitions: {}`) and sets `pipeline.dynamic_slot_templates: false`. Every build then warns "orphan file".
- **What it should do:** do not write the file when it has no template.
- **Hand fix (reference):** file deleted.

---

Not defects (for the record): `src/versions.yaml` is kept with `pipeline.weather: false`, which is the Open Training policy (the server sets the weather). The converter writes `weather: true`, as it should for a generic mission.

## Outcome

Converting `f19121f` gives the `mission.yaml` of the hand-fixed mission for defects 1–5 and 8, with two differences that are not the converter's to write: `weather: false` (see above) and the `LOCAL_TEST` profile.
Every client type that had a v5 radio entry gets the same channels from `presets.yaml` as from the v5 file; the F4U-1D had none.
`mapResource` holds only the four v6 entries, and there is no `dynamic-slot-templates.yaml`.

Choices:

- Defect 2: v6 only generates `AddMissionsWithSkillAndScale`, so a v5 `AddMission` is offered at every skill and scale. The hand fix does the same; the report says it.
- Defect 5: "nothing to act on" turns a module off only on a WW2 mission. Elsewhere the module stays on, as in v5, and the report says it: a script can spawn at run time what the mission file does not hold.
- Defect 6: the override is per aircraft, so the simplified plan stays the default file.
- Defect 7: the clean-up runs at each build that migrates a v5 mission, not only at the promotion.

The review of the pull request found more of the same kind, fixed in it:

- A QRA chain with no `:start()` ran up to the next one, whoever it belonged to, and took what stood between. BFR declares 77 QRAs and arms none, since every `:start()` is a comment: all 77 came out armed.
- What an extractor cannot read whole is now named: a group list that is not all literal names, an element or a briefing held in a variable, a computed `veaf.config.ww2`, the settings of a module left off.
- The theatre is `MarianaIslandsWWII`, not `MarianasWWII`.
- `veaf.config.ww2 = false` on a mission with warbirds gives `era: MODERN`, or the build would deduce WW2 from the units.

Not covered: a call of `missionConfig.lua` that no extractor knows (`veafSkynet.addCommandCenterOfCoalition`, a function of the mission's own) is still dropped without a word. A generic net for those would be its own lot.
