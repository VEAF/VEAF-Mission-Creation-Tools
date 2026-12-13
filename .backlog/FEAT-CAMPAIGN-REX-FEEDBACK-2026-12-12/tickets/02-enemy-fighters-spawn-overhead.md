# 02 — Enemy fighters spawn under the players' noses

Status: ⬜ ready

Rex, 2026-12-12: « les MiG-29 spawnent même quand on est juste au-dessus de l'aéroport où ils apparaissent, c'est pas sympa, surtout si l'aéroport est attaqué, mais en soi, pourquoi pas ».

Read first how the enemy CAP and QRA choose their airfield (`veafCampaignOps.lua`, `followFighters`, the air threat of FEAT-CAMPAIGN-AIR-THREAT). Then propose to David, in the PRD, one of:
- pick another enemy airfield when a players' aircraft is within N km (10?) of the chosen one;
- spawn anyway (a real air base launches its alert fighters when it is attacked): leave as is and say so.

Done when: David has chosen, and the chosen behaviour has its test.
