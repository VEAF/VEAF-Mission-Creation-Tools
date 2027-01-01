# Shipped without an in-game check

Read this page **first when somebody reports a fault in production**: a server, a campaign, the live map (SITAC), the web radio, the replays, the Discord bot.
It lists what was built and tested on the mocks, and never checked in the real game or on the real site.
If the fault matches an entry, the entry says what the code was expected to do, where to look first, and which lot holds the detail.

On 2026-12-30 David closed these checks: nobody flies for them, production is the test.
So "closed" in the backlog means "shipped, unverified" for the lots named here.

**How to use it**

1. Search the page with the words of the report, in French or in English: each entry starts with the symptom as a player would say it.
2. Compare the entry's *Needs* with *What is live* below: a feature the mission was not built with is not a fault.
3. Open the lot: `.backlog/<LOT>/PRD.md`, or `.backlog/archive/<LOT>.md` once archived. An R number is a procedure in [`DCS-SESSION-TODO.md`](../../DCS-SESSION-TODO.md), with the meaning of each outcome.
4. When production answers, for or against, **delete the entry**. If it is a fault, open a lot that names the old one.
5. A new lot shipped without its check adds an entry here instead of waiting for David.

File names without a path are in `src/scripts/veaf/`. *Bot* is `VEAF/DCSServerBot`, branch `veaf-3.0.5`; *site* is `VEAF/website-2026`; *gateway* is `VEAF/VEAF-SRS-Gateway`.

## What is live

Read on the servers on 2026-12-30. Refresh this table when it matters: the version is in `dcs.log`, near the mission's load.

| Where | What runs |
|---|---|
| Privé 1, Privé 2, Public 1 (Open Training) | missions built with 6.44.0 |
| Public 2 | server stopped |
| Campagne, public (`Campagne_Oronte`) | 6.43.0 by its own words; the lots say it was rebuilt from `develop` up to 2026-12-16, so it holds the work merged by then and **not** what came after |
| Campagne, private (`Campagne_Rameau_Olivier`) | 6.44.0 by its own words, restarted from scratch on 2026-12-21; its published page describes the humanitarian convoy and the refugee camp, so it was built from a `develop` that holds FEAT-CAMPAIGN-DIRECTED-OBJECTIVES |
| Bot | 3.0.5.7, up to date with `veaf-3.0.5` |
| Site | up to date with `main` (deployed 2026-12-29) |
| Gateway | up to date with `main` |
| Support bot | built from the commit of 2026-10-05 |

**To watch after it goes live**, not deployed on 2026-12-30: on the public campaign, FEAT-CAMPAIGN-DIRECTED-OBJECTIVES and the lots merged after 2026-12-16 (FIX-CONVOY-SPLIT-LOSS, FEAT-SITAC-LIVE-GAPS, FEAT-SITAC-LIVE-WEATHER, and maybe the flight level of FEAT-CAMPAIGN-SITAC-WEAPONS 06, merged that evening).
For that campaign, read "Needs: mission 6.44.0" as "merged by 2026-12-16".

## Live map of a server (SITAC, outside a campaign)

- **A pilot sees the wrong side's map, or stays on blue in a red slot** (« je suis rouge et je vois la carte bleue »).
  The side comes from the slot, by UCID. Suspects: account not linked to the DCS player, second seat of a multicrew aircraft (DCS may give side 0), bot not answering `slots=true`.
  Look: bot `plugins/campaign/slots.py`; site `backend/app/api/campaign.py`. Lot FEAT-SITAC-PILOT-SIDE-BY-SLOT (bot 29, site 314). Needs: bot, site.
- **The « Contrôleur » profile is missing, or does not open with radar and real time on.**
  Look: site `useCampaignProfile.ts`, `CampaignProfileMenu.vue`. A chosen profile is remembered in the browser and wins; a game master's campaign opens on « Maître de jeu ». Lot FEAT-SITAC-CONTROLLER-PROFILE (site 320, 322). Needs: site.
- **A tactical note does not show on the F10 map, shows to the other side, or is lost after a mission restart** (expected back at t+1 min).
  Look: `veafLive.lua` (`setNotes`, `askNotes`, `dcs.log` « cannot draw the note »); bot `plugins/campaign/notes.py`. An outdated hook is reported by the bot: DCS must restart after a bot update that changes the hook. Lot FEAT-SITAC-LIVE-FEEDBACK (VMCT 1514, bot 28, site 309). Needs: mission 6.44.0, bot, site.
- **The static targets of a combat zone are missing from the live map, stay after their destruction, or a training zone's targets show to one side only** (« on ne voit pas les cibles de la CZ »).
  Expected: the statics of an active zone show as ground units; a `training: true` zone's targets show to both sides, any other's only when a radar sees them. A base's decoration never shows. Check first that the zone was active.
  Look: `veafLive.groundRefs`, `veafCombatZone.activeZoneStatics` and `activeTrainingNames`. Lot FIX-SITAC-LIVE-ZONE-STATICS. Needs: a mission built after 6.44.0.
- **A ground target the pilots see is missing from the live map, shows too easily, or a lost one follows the vehicle** (« on est dessus et la carte ne montre rien », « je vois des cibles derrière la montagne »).
  Expected, on a campaign too: a low pass (under 1 500 m, in the zone's circle or within 3 km of a vehicle), a pod (twice the height, 15 km at most, 60 s) or a CTLD JTAC (10 km) detects the whole zone for an hour, any other group for 10 min; once nobody sees it, it stays at its last known position. Terrain is not tested, on purpose. Outside a campaign, only while the map is watched or recorded. The pod's rule is an estimate: too many or too few targets means tuning `veafLive.POD`.
  Look: `dcs.log` « detected by »; `veafLive.watch`, `sees`, `contactOn`, `POD_AIRCRAFT` (the pod is guessed from the type); bot `plugins/campaign/reader.py` (`_as_last_seen`). With an older bot, a lost target shows at its **true** position: that is the sign. Lot FEAT-SITAC-GROUND-CONTACTS (bot 45). Needs: a mission built after 6.44.0, bot.
- **A lost ground target does not fade on the live map, fades too early, or is hard to read** (« je ne vois plus les cibles sur le fond Satellite »).
  Expected: full while seen; once lost, 70, 60, 50 then 40 % by the share of its time left, its threat circle with it, and « Perdu de vue, dernier contact il y a … » in the tooltip and the card. The game master's own view never fades. The steps were judged on a made-up dark background, never on the real imagery. Look: website-2026 `utils/campaign.ts` (`lostContact`, `LOST_OPACITIES`, `asLastSeen`). Same lot, website-2026 375. Needs: the two parts above, site.
- **The live map slows the mission since the ground targets are detected by the pilots.**
  A pass every 10 s, spread over the ground pass's batches: 3.5 ms of Lua for 460 units and 10 players on the mocks, DCS's own time not measured. Look: `veafLive.groundUnits`, `veafLive.WATCH_SECONDS`. Same lot.
- **An airfield's weather on the map shows a negative cloud base.** It should show the coverage alone when the airfield is above the clouds. Look: `_sitacCloudsOf` in `veafWeather.lua`. Same lot, ticket 03; same need, for a campaign too.
- **The side list, the airfield colours or the neutral airspaces are wrong on the live map.**
  Look: `veafLive.airfields`; site `airfieldsLayer.ts`. Same lot, FEAT-SITAC-LIVE-FEEDBACK.
- **The live map of a server stays empty, or a pilot shows up late** (expected within 2 min), **or the feed never stops once everybody left.**
  The mission sends only while a lease runs. Look: `veafLive.lease`; bot `plugins/campaign/live.py`. No VMCT mission, or one built before 6.44.0, sends nothing. Lot FEAT-SITAC-LIVE-ANY-MISSION (bot 27, site 308). Needs: mission 6.44.0, bot, site.
- **The servers page of the site shows the wrong map icon: the satellite dish on a campaign, or the campaign map on an Open Training; or a campaign that runs is said « Stopped » and its real time is refused** (« la campagne n'a plus son icône », « le temps réel dit que le serveur ne tourne pas »).
  Expected: the mission says which campaign it runs 5 s after its start; when nothing came, the bot asks 10 s after the start, and when it starts itself. An unknown mission shows the satellite dish.
  First check the order: bot updated, DCS restarted since (it reads the bot's `lua/commands.lua` at its start), mission rebuilt, site updated. Then compare the campaign's folder in `Missions\Saves` with the name sent.
  Look: `veafLive.announceMission`, `veafCampaign.saveFolderName`; bot `plugins/campaign/service.py` (`_as_of`, `running_campaign`), `listener.py`, and `campaign` in its `/servers`; site `_campaign_fields` in `backend/app/api/dcsbot.py`. Lot FEAT-CAMPAIGN-SAYS-SO (bot 46, site 373). Needs: a mission built after 6.44.0, bot, site.
- **The enemy's bullseye or missiles show to a controller of the other side.** This is a leak of information: treat it at once.
  Blue missiles alone under « Contrôleur » blue were seen right on 2026-12-17; the red bullseye was never looked at. Look: the per-side cut in bot `plugins/campaign/live.py`; R65 item 4. Lot FEAT-SITAC-LIVE-GAPS (bot 33, site 325). Needs: mission 6.44.0, bot, site.
- **The weather panel is empty or differs from `/atis`, or the map slows the mission when it opens.**
  The mission reads 5 airfields a tick (`veafLive.WEATHER_AIRFIELDS_PER_TICK`), once per mission; the cost in DCS was never measured. A static weather whose temperature moves with the time of day would leave the map on the first reading. Look: `dcs.log` « no weather for the live map »; R68. Lot FEAT-SITAC-LIVE-WEATHER (VMCT 1532, bot 34, site 329). Needs: mission 6.44.0, bot, site.
- **An aircraft's label or sheet ignores the checkboxes, or loses the mission, zone or note of a contact when a field is hidden.**
  Look: site `ScopeBlockFields.vue`, `ScopeSheetFields.vue`, `campaignScopePrefs.ts`. Lot FEAT-SITAC-CARD-CONTENT (site 328). Needs: site.
- **The pilot who talks does not take the colour of the radio, or two radios share one.**
  Look: site `radioColours.ts`, `campaignSpeaking.ts`. The guard stays red on purpose. Same lot, FEAT-SITAC-CARD-CONTENT.
- **A BRAA line is missing from a contact's sheet, or comes back after its deletion.**
  One list feeds the sheet, the map and the BRAA tab. Look: site `CampaignScopeLayer.vue`, `ScopePanel.vue`. Lot FEAT-SITAC-BRAA-ON-SHEET (site 304). Needs: site.
- **A controller sees the enemy's airfields or control zones, or his own are missing after a capture.**
  Restricted, prohibited and danger areas stay visible to everyone; an airspace tied to no airfield is hidden. Look: site `ownSideAirspace.ts`. Lot FEAT-SITAC-ATC-OWN-SIDE (site 304). Needs: site.
- **A SAM shows its DCS type instead of its NATO name, or a wrong one.**
  Look: site `campaignUnitNameMessages.ts`. A western system keeps its usual name. Lot FEAT-SITAC-NATO-NAMES (site 303). Needs: site.
- **An airspace is badly drawn or placed (Damascus CTA above all, drawn by hand), or a zone is missing in Syria or the Caucasus.**
  Look: site `airspacesLayer.ts` and `frontend/public/airspaces/`; an airfield with no source has no zone on purpose. Lot FEAT-SITAC-AIRSPACES (VMCT 1503, site 299). Needs: site.
- **An airfield diagram is shifted, or has no runway.**
  MarianasWWII, Iraq, Kola and Nevada have no captured runway yet: that is missing data, still open in the lot. Elsewhere, look: site `airfieldsLayer.ts` and `frontend/public/airfields/`. Lot FEAT-SITAC-AIRFIELD-DIAGRAMS (VMCT 1498, site 295, 298). Needs: site.
- **The radio or the map broke after the deployment of 2026-12-29** (replay at one second, recording start and stop).
  David never checked them with a connected account. Look: site 368 (`sitac_recorder.py`, `useReplayGlide.ts`) and 369 (ghost recording, bot answer kept 5 s). Jerky aircraft following is known: website-2026 issue 361. Needs: site.
- **The server or the site slows down while the SITAC records** (« ça rame depuis qu'on enregistre »).
  The recorder's cost was estimated, never measured on a real group flight. It logs its sizes, its frames per view and its compression time for each recording. Look: site `sitac_recorder.py`, `sitac_store.py`. Lot FEAT-SITAC-FLIGHT-RECORDING ticket 01 (site 335). Needs: bot, site.

## Live map of a campaign

- **A missile, a bomb or a rocket salvo is not drawn, or its impact is missing or up to a second's flight off.**
  One poll a second: a short shot may never show, and that is accepted. Only the game master sees every impact. Look: `veafLive.lua` (`followWeapon`, `liveWeapons`), `veafCampaign.lua` (impacts). Lot FEAT-CAMPAIGN-SITAC-WEAPONS 01 to 04 (VMCT 1505, bot 26, 31, site 302, 318). Needs: mission 6.44.0, bot, site.
- **An impact reads « Arme inconnue »** (AGM-88F mod first).
  Look: site 319. Same lot, ticket 05.
- **The flight level on a card differs from the aircraft's altimeter on 1013.**
  Expected within 1. The mission computes `pressure_altitude`; without it the site falls back to the altitude above the sea. Look: `veafLive.lua`, `veafCampaign.lua`; site `campaignScope.ts`. Same lot, ticket 06 (bot 32, site 321).
- **Radar vectors, trails, data blocks, BRAA, filters, track list or threat circles misbehave with real aircraft.**
  Look: site `CampaignScopeLayer.vue`, `campaignScope.ts`; bot `plugins/campaign/reader.py` for a field that is missing. Lot FEAT-CAMPAIGN-SITAC-CONTROLLER parts A and B (bot 20, 22, site 290, 292). Needs: mission 6.44.0, bot, site.
- **The transponder or IDENT does not show, or shows on another aircraft.**
  SRS gives it, joined by DCS unit, else by player name. Look: gateway `GET /transponders` (9, 10); bot `plugins/campaign/transponders.py`. Same lot, tickets 17 and 18 (bot 24, site 294).
- **The contact card is missing, belongs to the wrong pilot after a respawn, or shows an odd callsign.**
  The card needs the mission's start in real time, which production gives only through `io` and `lfs` (`os` is sanitized). What `getCallsign` answers for a client or dynamic slot was never measured. Look: `veafCampaign.wallClock`, `veafLive.wallClock`; site `campaign_control.py`, `ContactCardForm.vue`. Lots FIX-CAMPAIGN-WALLCLOCK-NO-OS and FEAT-CAMPAIGN-SITAC-CONTROLLER 16 and 19 (VMCT 1497). Needs: mission 6.44.0, bot, site.
- **A cadet, a member or a visitor can do too much or too little on the map** (purchase refused, secured command accepted, no real time).
  Expected: a cadet sees and buys, secured commands refused; a member acts at level 10; a visitor sees the public view only. Look: bot `plugins/campaign/actions.py`; site `backend/app/api/campaign.py`, `permissions.py`. If the bot is overloaded, check that ten viewers still cost one read a second. Lot FEAT-CAMPAIGN-SITAC-ACCESS (VMCT 1499, bot 25, site 296). Needs: mission 6.44.0, bot, site.
- **An action from the map does nothing in the mission: smoke, `_task`, purchase; or a smoke lands kilometres away.**
  « La mission n'a pas répondu »: read `dcs.log` for `website action`, then the bot's log for `campaignAction`. A command above the user's level that runs anyway reopens the lot at once. Look: `veafCampaignEconomy.lua` (`websiteAction`, `onTaskMarker`); bot `plugins/campaign/actions.py`; R63. Lot FEAT-CAMPAIGN-SITAC-GAME-MASTER (bot 21, site 291). Needs: mission 6.44.0, bot, site.
- **A game master's task never ends, does not pay, or vanishes after a restart.**
  Look: `veafCampaignEconomy.lua` (tasks), the `tasks` key of `persistent.state`; R63 items 1 to 5. Same lot.
- **An elevation or a point's MGRS differs from the F10 map.**
  Look: bot `plugins/campaign/point.py`; site 293. Lot FEAT-CAMPAIGN-SITAC-ELEVATION (VMCT 1496, bot 23). Needs: mission 6.44.0, bot, site.
- **A destroyed unit vanishes instead of turning grey, or a pilot sees a wreck he should not.**
  A pilot sees an enemy wreck only in a detected zone, or if a player made the kill. Look: `veafCampaign.sitacLosses`. Lot FEAT-CAMPAIGN-SITAC-LOSSES (VMCT 1488, bot 17, site 287). Needs: mission 6.44.0, bot, site.
- **One wreck is missing after a convoy was attacked**, a truck killed as the convoy split.
  Look: `veafGroundAI.convoyRespawnListeners`, `veafCampaign.convoyVehicleNames`; R67. Lot FIX-CONVOY-SPLIT-LOSS. Needs: mission 6.44.0.
- **Enemy units show or hide without reason** (« renseigné » against « détecté »).
  Bought intelligence and a spy inform: composition, no unit on the map. A low pass, a drone, a JTAC or a radar detects. A pilot's sight does not count. Look: `veafCampaign.sitacUnitRefs`, `veafLive.radarScan`. Lot FEAT-CAMPAIGN-SITAC-ENEMY-VISIBILITY (VMCT 1479, 1480, bot 15, site 282). Needs: mission 6.44.0, bot, site.
- **The tanker's or AWACS's line is not where the aircraft flies**, more than 10 min after a move.
  Look: `veafMove.moveTanker` records the orbit; `veafCampaign.sitacSupport` reads it. Lot FIX-CAMPAIGN-SITAC-SUPPORT-ORBIT (VMCT 1477). Needs: mission 6.44.0.
- **A restore of a campaign save fails or loads the wrong save.**
  No restore was ever done in production. A copy is taken before each restore: look for it first. It replaces the campaign's state, so never run one to test. Look: bot `plugins/campaign/history.py`; site `campaign_history.py`. Lot FEAT-CAMPAIGN-SAVE-HISTORY (VMCT 1482, bot 16, site 284 to 286). Needs: bot, site.

## Web radio and SRS

- **A push-to-talk key talks on the wrong radio, or a saved key is lost.**
  Look: site `pttKeys` in `useLiveRadio.ts`, `useRadioHotkeys.ts`. Lot FEAT-WEB-RADIO-PTT-PER-RADIO (site 304). Needs: site.
- **A listen-only user can talk, or hears nothing.**
  Look: site `can_listen_radio` and `can_send_radio` in `permissions.py`; the « Invité » entry gives its roles to every user. Lot FEAT-CAMPAIGN-SITAC-RADIO-LISTEN (site 283). Needs: site.
- **A mission message, a beacon or `_radio transmit` is not heard on SRS, or a command window opens on the DCS machine.**
  With the bot, the message goes to the gateway; without it, the old executable runs, and it opens the window. Look: `veafRadio._transmitViaDcsServerBot`, `veafRadio.SRS_VIA_DCSSERVERBOT`; bot `plugins/srsgateway/`. Lot FEAT-SRS-GATEWAY-BRIDGE (bot 6). Needs: mission 6.43.0, bot, gateway.
- **The troops-in-contact call of a convoy is silent on SRS.**
  Look: the entry above, then R45 item 3. Lot FEAT-CONVOY-UNDER-FIRE.

## Replays

- **The radio of a Tacview download is not read, is not placed on the flight, or drifts** (« la radio est décalée »).
  The first try failed with Opus; the tracks have been constant-bitrate MP3 since 2026-12-21, and nobody opened one in Tacview since. Expected in the zip: `Radio bleus <time>.mp3` and `Radio rouges <time>.mp3`, placed by the time in their name.
  Drift after a server pause: site `replay_clock.py` and bot route `/api/v1/replays/{id}/clock`. Placement or bookmarks: site `replay_radio.py`, `acmi_bookmarks.py`. Sound: gateway `mp3.py`, `recording.py`. Only Privé 1, Privé 2 and Campagne are recorded.
  VEAF-Servers issue 59 (site 333, 348 to 351, 359, bot 44, gateway 14 to 16). Needs: bot, site, gateway.
- **An error « attempt to concatenate a nil value » in `commands.lua` when a player leaves.** Answered: none in 79 disconnections from 2026-12-20 to 2026-12-30, on five servers. Kept as a reference only.

## Campaign in the game

The `[CAMPAIGN …]` lines of `dcs.log` are written only when the campaign's debug is on.

- **A low pass over an enemy convoy does not show it on the map.**
  Under 3 km and 1 500 m, for 10 min; the check looks at the path flown since the last one. Look: `veafCampaignEconomy.checkOverflights`, `dcs.log` « detected by overflight ». Lot FEAT-CAMPAIGN-CONVOY-OVERFLIGHT (VMCT 1519). Needs: mission 6.44.0.
- **Pilots say nobody told them about an enemy column** (« on n'a eu aucun message »).
  Expected: the list of the reported columns on taking a slot, to that group only, and one alert at 15 km from the target (`intel_close_km`), assaults only. Lot FIX-CAMPAIGN-CONVOY-INTEL-REMINDER (VMCT 1478). Needs: mission 6.44.0.
- **Red puts up too many CAP, or none; or never concentrates its defence.**
  The air stock's figures come from a simulation. Look: `[CAMPAIGN STATUS]` for both stocks, `[CAMPAIGN DECISION]` for a refusal and its cause. Tune `air.per_base_per_hour`, `air.concentrate_horizon_minutes`. Lot FEAT-CAMPAIGN-AIR-ECONOMY (VMCT 1492, bot 19, site 289). Needs: mission 6.44.0, bot, site.
- **A bought capture helicopter does not take off or disappears, or a second purchase gives no answer.** (Seen by Rex on 2026-12-12.)
  Look: `dcs.log` « supply helicopter » and its lost state, « refused [ » for a purchase; look at what stands around the take-off point. Lot FEAT-CAMPAIGN-REX-FEEDBACK-2026-12-12 ticket 01. Needs: mission 6.44.0.
- **An enemy fighter takes off under a player's guns.**
  A field with a flying enemy player within 10 km is refused. Look: `veafCampaignOps.canTakeOffFrom`, `dcs.log` « a player of the other side flies ». Same lot, ticket 02.
- **The enemy is too weak or too strong; no Tor or Pantsir in the red zones.**
  A zone kept from the save keeps its old garrison until it is redrawn: this is expected. Look: `[CAMPAIGN AIRDEF]`. Same lot, ticket 03.
- **No friendly CAP answers a red fighter.**
  Look: `dcs.log` « blue cannot pay a CAP », « blue sends no CAP »; `cap: [red, blue]` in the built mission. Same lot, ticket 07.
- **No friendly convoy leaves on its own, too many are lost, or its escort task never ends** (« nos convois ne partent jamais »).
  Needs `attacks: [red, blue]` in the built mission. One at a time; two lost in a row toward a zone stop them there for an hour: this is expected. How far a convoy gets without help was never measured. Look: `dcs.log` « sends an assault on its own », « blue sends no assault on »; `veafCampaignEvents.sendAssault`, `reviewAssaults`. Same lot, ticket 04. Needs: a mission built from `develop` after 2026-12-30.
- **A convoy under fire does not call, calls for nothing, or the credits lost look unfair.**
  Only while a player flies, once per convoy; DCS names no shooter for some shell hits, and those do not count. Look: `dcs.log` « calls for support », « CREDITS - »; `veafCampaignEvents.callForSupport`, `taskState`; `events.support_penalty`. Same lot, ticket 05. Same need.
- **The JTAC drone never joins an attack, comes over the wrong zone, or stays on the map.**
  Look: `dcs.log` « JTAC [ », « sends no JTAC »; the air stock's budget may hold it back; `veafCampaignEvents.attackedZone`, `followJtac`. CTLD's lasing with two drones up (codes 1687 and 1688) was never seen. Same lot, ticket 05. Same need.
- **Chained missions: an objective is not met, the mission's result is missing, the next mission starts with the wrong stock or garrisons.**
  Never flown end to end. Look: `veafCampaignObjectives.lua` (« objective #n »), `persistent.result` in the save's folder and its closing keyword, `campaign_manager/registry.py`, `veafCasMission.applyTypeTables`. Lot FEAT-CAMPAIGN-CHAINED-MISSIONS 01 to 05. Needs: mission 6.43.0.
- **No CTLD logistics on a blue rear base, or a base stays asleep with a friendly pilot over it.**
  Look: `dcs.log` « followCampaignOwner », « zone [X] wakes for », « reclassified A→B »; settings `friendly_wake_*`, which are estimates; R61. Lot FIX-CAMPAIGN-FRIENDLY-BASE-LOGISTICS (VMCT 1450). Needs: mission 6.43.0.
- **A Fat Cow's FARP does not refuel, or turns contested.**
  An enemy ejected pilot nearby used to flip it. The fix is in CTLD (VEAF/CTLD 361), vendored here with 2.2.1 then 2.2.2, and was not seen again on the campaign. Look: the coalition logged at the deployment. Lot FIX-FATCOW-FARP-NO-SERVICE. Needs: mission 6.43.0.
- **A bomber raid stays on the runway, or a B-1B starts in the air.**
  Starting in the air is the intended fallback when no known field is near: `veafCampaignOps.BOMBER_RUNWAY_FIELDS` holds Akrotiri and Gaziantep only; Hatay has no taxi path for it. A stuck flight is refunded. Lot FIX-CAMPAIGN-BOUGHT-FLIGHT-STUCK (VMCT 1481). Needs: mission 6.44.0.
- **A bomber blows up in flight with no enemy near.** Known defect, cause not found, **not fixed**: hit by its own GBU-38 on 2026-12-08.
  Seen once: a B-1B at 8 147 m, 28 km from its aim, hit 6 s after its first release. With the campaign's debug on, `dcs.log` follows the bomber and its nearest bomb every second after a release (`RELEASE_TRACK_SECONDS`); ticket 01 says how to read the lines.
  Leads not checked: a hard turn after the release, the altitude, one `AttackUnit` per unit. The route itself was read and does not turn the bomber into its bombs. Lot FIX-CAMPAIGN-BOMBER-OWN-BOMB, dropped by David on 2026-12-30: reopen it if this happens again.
- **Destroyed buildings stand again after a restart, or the wrong ones are destroyed.**
  The scenery has its own file since 6.43.0. Known hole: a disk that refuses the first write next to a stale file of another campaign. Look: `veafCampaign.destroyedScenery`, `dcs.log` « cannot write the destroyed scenery ». Lot FEAT-CAMPAIGN-SCENERY-SAVE (VMCT 1414). Needs: mission 6.43.0.
- **The humanitarian convoy leaves under the wrong flag, or a declared static's destruction does not count.**
  Without `UN Peacekeepers` in the mission's blue coalition, it leaves under blue's first country, and `dcs.log` says so. Look: `veafCampaignDirected.lua` (« humanitarian convoy », « declared group »). Lot FEAT-CAMPAIGN-DIRECTED-OBJECTIVES (VMCT 1540). Live on the private campaign since 2026-12-21. Needs: a mission built from `develop` after 2026-12-20.
- **After a restart, an airfield's weapons are wrong, or a side has gained points or reserve vehicles from nowhere.**
  Expected: the weapons aboard a transport are back at the airfield they were loaded from, and a supply convoy on the road is paid back once. What DCS's `getInventory` and `setItem` really do was never measured. Weapons lost, or points gained, before this fix stay so. Look: `veafCampaignLogistics.warehouseWithCargo`, `veafCampaign.applySave`. Lot FIX-CAMPAIGN-RESTART-STOCKS. Needs: a mission built from `develop` after 2026-12-30.
- **A bomber's carpet, the impact log or the shop's smoke misses the garrison's vehicles, or a factory's label names the wrong zones.**
  Expected: all three read where the vehicles are now, and the label follows a capture or a lost building at the next beat. The time saved by not searching the supply network again was counted on the mocks, never measured in DCS. Look: `veafCampaign.garrisonUnitPoint`; `veafCampaignLogistics.supplyDelays` (`supplySignature`). Lot FIX-CAMPAIGN-POSITIONS-AND-SPARE. Needs: a mission built from `develop` after 2026-12-30.
- **An older campaign lot misbehaves.** These were already closed, each with a flight check nobody ran; most have been live for weeks, which is the best test they had.

  | What goes wrong | Lot |
  |---|---|
  | Supply convoys too slow (70 km/h) or assaults (55 km/h) | FIX-CAMPAIGN-CONVOY-SPEED |
  | A repair convoy never comes, or a garrison reappears in view | FEAT-CAMPAIGN-SUPPLY-STAGING, FEAT-CAMPAIGN-SUPPLY-CONVOYS |
  | A convoy stays in contact for hours, or does not close in | FIX-CAMPAIGN-CONVOY-STUCK-IN-CONTACT, FIX-GROUNDAI-CLOSE-IN-REACHABLE |
  | Two red convoys on the road for one or two strikers | FEAT-CAMPAIGN-CONVOYS-FOLLOW-STRIKERS |
  | The enemy learns of an assault at once, not after 20 min | FEAT-CAMPAIGN-INTEL-DELAY |
  | An assault arrow drawn twice, or sliding on the F10 map | FIX-CAMPAIGN-ARROW-ALTITUDE |
  | A pilot who is not logged in cannot order an assault | FIX-CAMPAIGN-ASSAULT-ORDER-OPEN |
  | The save is lost or cut after a crash; the server hitches when it saves | FEAT-CAMPAIGN-SAVE-INCREMENTAL |
  | The capture time, a respawn's callsign, a garrison near the centre | FIX-CAMPAIGN-SIXTH-SERVER-FLIGHT |
  | A garrison comes with no air defence (`cannot find group`) | FIX-SPAWN-DATA-LOAD-ORDER |
  | A garrison does not scatter; the wrong template on a captured field | FIX-CAMPAIGN-REX-FIELD-REPORTS |
  | A new battery (Tor, Pantsir, IRIS-T, Rapier, SA-11, SA-6, SA-3) is wrong | FEAT-CAMPAIGN-AIR-DEFENCE-VARIETY |
  | A campaign SAM never wakes, or never goes dark | FEAT-CAMPAIGN-SKYNET |
  | A bomber raid misses; where a bomb fell | FIX-CAMPAIGN-BOMBER-CARPET, FEAT-CAMPAIGN-IMPACT-LOG |
  | Red air is harmless, or the light sweep never comes | FEAT-CAMPAIGN-AIR-THREAT |
  | A ground kill pays nothing | FIX-CAMPAIGN-GROUND-KILLS-UNPAID |
  | « Mes gains » is wrong; prices out of balance (`ECONOMY SUMMARY`) | FEAT-CAMPAIGN-PILOT-EARNINGS-MENU, FIX-CAMPAIGN-ECONOMY-BALANCE |
  | A zone upgrade, a CAS or a SEAD flight bought and not delivered | FEAT-CAMPAIGN-SHOP-UPGRADES |
  | The shop's JTAC drone ignores its Target Selection | FIX-SHOP-JTAC-CTLD-CONTROL |
  | Objective waypoints and the navigation page disagree | FEAT-CAMPAIGN-OBJECTIVE-WAYPOINTS |
  | A date in the campaign's name in the server browser | FEAT-CAMPAIGN-MISSION-FILE |
  | The campaign map does not follow the save | FEAT-CAMPAIGN-SITAC-STATE |
  | The dynamic campaign costs more FPS than Foothold | FEAT-DYNAMIC-CAMPAIGN |
- **A zone still has two names, or a menu, a mark or a message shows the wrong one.**
  Expected: the `display_name` of `campaign.yaml` on the F10 map, in the Campaign menu and in the messages; the website's map shows `name` until it reads `label`, and the aircraft's waypoints keep the first word of `name`. Look: `veafCampaign.zoneLabel`; `label` in the mission's `src/campaign-data.yaml`. Lot FIX-CAMPAIGN-NAMES-AND-BRIEFING-SECTIONS 01. Needs: a campaign mission built after 2026-12-30.

## Open Training and any VMCT mission

- **A delayed or repeated marker command never comes, or asks for a password** (« j'ai mis `-armor!600` et rien n'est apparu »).
  Before this lot that was the rule on a server with security on. Expected now: it runs at the level its author had when he dropped the marker. Look: `dcs.log` « You have to give the correct », `veafSecurity.scheduleForAuthor`. Lot FIX-DELAYED-MARKER-LEVEL. Needs: a mission built after 6.44.0.
- **A fighter escort leaves its AWACS or tanker and lands.** Known defect, **not fixed**: DCS does not escort a group added by script (`-awacs`, `-escort` on a spawned aircraft); an editor aircraft is escorted.
  Three hypotheses and the run that separates them are in ticket 01. Lot FIX-DCS-CHECKS-2026-12-07, still open.
- **« Escort me » answers nothing, or its escort does not follow.**
  Look: `dcs.log` « Escort me » (each click has a line). No line: the click reached another menu entry. The neutral aircraft case is unknown; R41, R47 item 5. Lot FEAT-AWACS-ESCORT-COMMANDS. Needs: mission 6.28.0.
- **A CAP does not fire, or chases a target far out of its zone.**
  Since 6.44.0 only the watchdog engages: the template's own `EngageTargets` is left out. A CAP that holds fire is the risk named in the review; the fallback is an `EngageTargetsInZone`. Look: `veafAircraftSpawn.firstWaypointOptions`, `veafSpawn.CAP_COLD_CUTOFF` (an estimate); R42. Lots FIX-DCS-CHECKS-2026-12-07 ticket 02 and FEAT-CAP-WATCHDOG 03 (VMCT 1484). Needs: mission 6.44.0.
- **A moved tanker is absent from DCS's Tanker menu** for more than a minute or so.
  It took 151 s before 6.44.0. Look: `veafMove.moveTanker` (it now faces its leg); the `wcTanker::onEvent:4` line dates its return. Lot FIX-DCS-CHECKS-2026-12-07 ticket 03. Needs: mission 6.44.0.
- **A FARP just laid is missing from the CTLD menu of a landed helicopter.**
  Look: `veafGrass.buildFarpUnits`. A field that changes hands has the same gap in CTLD, not fixed. An `Invisible FARP` does not die from explosions: DCS, known. Same lot, ticket 05. Needs: mission 6.44.0.
- **A FARP laid by a trigger is missing, or its escort stands in the trees or on a pad.**
  A scripted FARP is never refused: with no clear ground the escort ignores the trees, then takes the requested bearing. Look: `dcs.log` « built anyway since a script asked for it », `veafSpawn.spawnFarp`. Lot FIX-SKYNET-OFF-SPAWN-AND-SCRIPTED-FARP 02 (VMCT 1557). Needs: a mission built after 6.44.0.
- **A combat zone of destroyed buildings does not announce its end** (« Verrou de Goudaouta », 2026-12-17). Known defect, **not fixed**.
  Look: R66. Lot FIX-COMBATZONE-BUILDING-COMPLETION, still ready.
- **The combat missions are not under MISSIONS, or « Activer la mission » sits at the VEAF root.**
  Look: `veafCombatMission.lua`, and the order of `initialize()` in the generated `veaf-config.lua`. Lot FIX-COMBATMISSION-MENU-MISSING (VMCT 1085). Needs: mission 6.30.0.
- **A blue menu shows to a red slot, a dynamic slot above all.**
  Look: `veafRadio.humanGroups[<id>].coalition` must be 1 or 2, never nil; R58. Issue 1317.
- **The whole F10 menu stops answering after many hours, or `commandCount enormous` in `dcs.log`.** The fix is designed, **not coded**.
  Freed commands are parked for ever (`veafRadio._parkedCommand`, group 999999); a DCS ceiling at 8 191 per menu node is suspected, from reading `wRadio.dll`. Look: `dcs.log` of the server, `MissionCommandMenu …, commandCount enormous`, when a client joins; `RADIO.menu_stats` logs the parked total.
  Fix, if the line shows: park the commands in submenus of a thousand each (ticket 04). Lot FEAT-RADIO-MENU-WATCH, dropped by David on 2026-12-30: reopen it then.
- **« Next page » is not the last entry of a menu page.** Look: `veafRadio.lua`. Lot FIX-RADIO-NEXT-PAGE-IN-F10.
- **A listed pilot is refused a secured command, or an unlisted one is accepted.**
  Look: `veaf-pilots.txt` and the hook's level, sent with each slot change; `dcs.log` « with no known level », with `VEAF-REMOTE` and `VEAF-SECURITY` at debug; R38. Lots FIX-SECU-VERB-AND-LOG-NOISE, FIX-SECURITY-GROUP-LEVEL. Needs: mission built after the second, and the hook 2.7.1.
- **A targeting pod sees a combat zone's vehicles cold, or not at all.**
  Reported on Senaki and Zugdidi in October. The scripts do hand `coldAtStart = false`; what DCS makes of it is unknown. R35. Lot FIX-COMBATZONE-DEAD-UNIT-HAS-NO-GROUP 02.
- **A red SAM network stays dark or stays lit; the SKYNET menu does not come back.**
  Skynet 3.7.0 changed how a network wakes and how it answers a HARM. Look: R56 items 1 to 5, `veafSkynetIadsHelper.lua`. An upstream fault goes to Flogas. Lot CHORE-BUMP-SKYNET-AND-CTLD 01 (VMCT 1382). Needs: mission 6.42.0.
- **A SAM that appears in a network switched off by a script never emits, or emits in a network left dark.**
  It should take the state the other sites were left in, lit by default. Look: `_applyDeactivatedState` in `veafSkynetIadsHelper.lua`. Lot FIX-SKYNET-OFF-SPAWN-AND-SCRIPTED-FARP 01 (VMCT 1556). Needs: a mission built after 6.44.0.
- **A crate section is missing from the CTLD *Request Equipment* menu, or dropped troops do not go where expected.**
  CTLD 2.3.0 hides a section with nothing to offer the player, and those `hiddenCrateSections` lists; a troop template's `dropOrder` routes its group. Look: `ctld-config.yaml`; `dcs.log` « hiddenCrateSections », « unknown dropOrder », « ordered to march ». An upstream fault goes to `VEAF/CTLD`. Lot CHORE-VENDOR-CTLD-2-3-0. Needs: a mission built after 6.44.0.
- **An AI Fat Cow ignores an order.** Look: `dcs.log` « CTLDFatCowManager: cow ». Same lot, ticket 02.
- **The TRANSPORT MISSION menu misses an entry, or an entry only answers « Pas de mission de transport »** while one runs.
  The menu is built once at the start and never changes. Look: `veafTransportMission.buildRadioMenu`, `isRunning`. Lot FIX-REVIEW-ISSUES-2026-12-28 ticket 01. Needs: mission 6.45.0.
- **`-cas` or `_cas` targets are on the wrong side**, or `dcs.log` says « is not on side … the side wins ».
  A written `side` wins over a country of the other side. Look: `veaf.countryOnSide`. Same lot, ticket 06. Needs: mission 6.45.0.
- **A QRA scrambles where it never did, or on the wrong side.**
  With no `enemy_coalitions`, it now takes the other side as its enemy. Look: `VeafQRACore:start`. Lot FIX-DOC-REVIEW-CODE-DEFECTS ticket 02. Needs: mission 6.45.0.
- **`/weather fog` is refused, or `/carrier` answers that no carrier matches.**
  The fog needs level 10 for the whole group (`/secu elevate`). Look: `veafWeather._mayChangeFog`, `findCarrier` in `veafCarrierOperations.lua`. Same lot, tickets 03 and 13. Needs: mission 6.45.0.
- **An aircraft moved with `_move group` climbs, dives or stalls.**
  Without `alt` it keeps its altitude; the speed is in m/s, 20 by default, too slow for an airplane. Look: `veafMove.moveGroup`. Same lot, ticket 01. Needs: mission 6.45.0.
- **`_spawn unit, …, immortal` still takes damage, or a carrier's heading is a few degrees off.**
  Look: `SetImmortal` in `veafSpawn.spawnUnit`; `veaf.getNorthCorrection`. Same lot, tickets 07 and 09. Needs: mission 6.45.0.
- **A sanctuary does not react to a shot.**
  A weapon whose target has no `isExist` is ignored. Look: `dcs.log` « weapon target with no isExist method »: category 5 is scenery and harmless; 1 or 3 means real targets are skipped, and the guard must change. R50. Lot FIX-SANCTUARY-WEAPON-TARGET-NO-ISEXIST (VMCT 1139). Needs: mission 6.30.0.
- **A QRA scrambles with the opposition at 0 aircraft, or never comes back.**
  Look: « opposition fixed at 0 aircraft, no scramble »; `scale_with_opposition` in the built mission; R51. Lots FEAT-OPPOSITION-ZERO-AIRCRAFT, FEAT-OPPOSITION-SCALES-WITH-PLAYERS (R46). Needs: mission 6.31.0.
- **Labels, external views or the F10 view per role are not what `mission.yaml` asks; the deck lights do not change.**
  No saved mission used the per-role shape: it was read in the editor's code. Look: `optionsViewExtended` in the `.miz`; `dcs.log` « deck lights »; R52. Lot FEAT-FORCED-MISSION-OPTIONS. Needs: mission 6.31.0.
- **A dashed drawing shows solid on the F10 map; the game master slots are missing.**
  Look: R49. Lot FIX-OPEN-TRAINING-CAUCASUS-FINDINGS 03. Needs: mission 6.30.0.
- **An outgunned friendly convoy stays under fire, or bogs down off the road.**
  Falling back toward an airbase and `GROUNDAI.convoys` from `mission.yaml` were never seen whole. Look: `veafGroundAI.lua`; R45 item 2. Lot FEAT-CONVOY-UNDER-FIRE (VMCT 1099). Needs: mission 6.29.0.
- **A QRA still scrambles in *Marteau du Golan* built with `--profile TRAINING`.** Look: R53. Lot FIX-MARTEAU-PLAY-FINDINGS 06 (VMCT 1221). Needs: mission 6.35.0.
- **Ground units of a zone end up at sea** (Snowfox, ZU-23 at Abu Musa).
  An offset counted twice was fixed; five cycles rebuilt from the editor's figures did not show the fault. Ask for the `.miz`. Lot FIX-TRIPACK-FIELD-REPORTS 04. Needs: mission 6.21.0.
- **A module's error stops the whole VEAF configuration.** Look: `dcs.log` at load. Lots FIX-DEMO-MISSION-FINDINGS 02 and 03, FIX-BUNDLE-LOCAL-LIMIT.
- **Foothold loads with groups missing from its scripts.** The loading in steps was read in the built mission and never watched in the game. Lot FEAT-CUSTOM-SCRIPT-LOAD-DELAY (archived), item 4 of the session list.
- **A kill on a static counts for the wrong side, or not at all.** DCS says it fixed this in 2.9.31; not measured. Look: `veafCampaign.readPlayerKill`; R55. Lot CHORE-DCS-2932-DATA-REGEN 04.
- **The hook reports a slot change with no player.** Harmless: the hook accepts it. Measured on DCS 2.9.29; on 2.9.30 the order of the events was the same. R20.

- **The combat zones are not at the top of the VEAF radio menu, on a mission that renames the menu.** Look: `veafRadio.addRootMenu` and its `rankKey`. Lot FIX-OPEN-TRAINING-ALIGNMENT 01. Needs: a mission built after 6.44.0.

## Mission maker's tools

- **The combat log lacks gun hits or kills, or counts the rounds wrong.** What DCS says of a gun's shells was never measured. R54. Lot FEAT-COMBAT-LOG 03 (VMCT 1222, 1223). Needs: mission 6.35.0 with `COMBATLOG` on.
- **`dcs farp-spot` proposes a bad spot, or none.** Look: R62 item 3 (Merizo: 1.2 km away, 2.5 m over 80 m). Lot FIX-FARP-PLACEMENT 03 (VMCT 1125). Needs: tools 6.30.0.
- **The recon photos stop, are empty, or miss a zone.** Look: R62 item 6. Lot FIX-RECON-OT-FINDINGS (VMCT 1312). Needs: tools 6.38.0.
- **A briefing page is missing, out of order or blank in the kneeboard, a JPEG above all.** Look: R62 item 2. Lot FIX-COWORK-SESSION-FINDINGS 08. Needs: tools 6.32.0.
- **« No clear-ground catalogue covers this place », or units in the trees on the Marianas.** Missing data, still open: lots FIX-OPEN-TRAINING-MARIANAS-FINDINGS 07 and FEAT-CLEAR-GROUND-COVERAGE.
- **A startup checklist shows an old picture, leaks to the other pilot, or does not match what a pilot does** (F-14B(U), F-16C). Look: items 3, 5 and 8 of the session list. Lots FEAT-ASSIST-FOLLOWUP 01 to 03, FEAT-ASSIST-AUTHORING 06.

## Discord, site and documentation

- **`@bot bug` or `@bot suggest` in an `/ask` thread does nothing, or files an issue without a confirmation.** Look: `services/support-bot/`. Lot FEAT-SUPPORT-ASK-ESCALATE. Live since the bot of 2026-10-05.
- **A GitHub comment relayed to Discord is badly laid out**: a code block cut inside the quotation, or a quotation that stops at a blank line. Look: `relay._quoted_parts` only. Lot FIX-RELAY-RENDERS-MARKDOWN. Live since the bot of 2026-10-05.
- **A page of the site looks wrong: a button's hover, a narrow screen.** Tailwind 4 was compared by screenshots, without hovers or a phone's width. Look: site `frontend/src/assets/css/main.css`. Lot CHORE-WEBSITE-CI-AND-TAILWIND 02 (site 306). Needs: site.
- **The « Replays » menu shows twice, or an entry leads to `/sitac/recordings`.** Since site 345 the old entry is a duplicate that redirects: remove it by hand in *Admin → Menu*. Not known to be done.
- **The published campaign pages miss the links to the supply explanation.** Look: VEAF-Servers PR 63, merged on 2026-12-13, then the publication of the pages. Lot CHORE-CAMPAIGN-FOLLOWUPS-2026-12-07 01.
