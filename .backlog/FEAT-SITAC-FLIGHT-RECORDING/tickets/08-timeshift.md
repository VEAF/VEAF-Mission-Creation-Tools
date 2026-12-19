# 08 — Timeshift on the live map (DVR)

Status: ✅ done — website-2026#341 and DCSServerBot#41, deployed 2026-12-19
Type: feature
Repository: `VEAF/website-2026`
Blocked by: 03, and the fix of the replay flicker (seek back while paused) in progress on 2026-12-19

David, 2026-12-19: the live SITAC and the 2 h buffer should be one thing, like a DVR: « je regarde en direct ; j'agis sur la commande pour revenir en arrière, ça montre la barre de progression, je suis en x1 mais dans le passé (léger différé) ; je joue avec la barre pour remonter plus ou moins dans le temps ; et quand je veux j'ai un bouton pour revenir au direct ».
Today the buffer opens in a separate player screen, so going between delayed and live is not easy: that is what this ticket removes.

- Live: a slim time bar at the bottom of the campaign map, its right end on « DIRECT », for whoever may see the buffer (`ROLE_SITAC_BUFFER`, D8); nothing for others.
- ⏪ (or the left arrow) steps back 30 s: the bar grows, playback goes on at ×1 in the past, a banner says « Différé −0:30 ».
- Dragging the bar moves anywhere in the buffer; gaps are skipped as in the player.
- A « DIRECT » button, always visible while shifted, returns to real time in one click; at a speed above ×1 the timeshift catches up and snaps back to live by itself.
- While shifted, everything follows the shown time — aircraft, zones, notes, cards, radio — and nothing live is drawn over it; editing SITAC objects is disabled while shifted.
- The marks of ticket 07 show on the same bar; « save from here to there » (D4) is reachable from it.
- Reuses the player of ticket 03 (windows, radio from the gateway, latest-seek-wins); the separate player screen stays for saved recordings.

Done when: tests cover going back, dragging, returning live, catching up, the role, no live object drawn while shifted; checked in a browser on a real buffer.
