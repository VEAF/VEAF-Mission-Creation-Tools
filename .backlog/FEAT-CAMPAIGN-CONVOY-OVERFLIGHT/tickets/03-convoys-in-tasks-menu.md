# 03 — The enemy convoys in the in-game « Tâches » menu

Status: ⬜ ready
Type: feature
Depends on: 01 (the detected level of a convoy)

David, 2026-12-16: « ajoute aussi, en jeu, les convois ennemis dans le menu des missions. Avec pas plus de détails que dans le message qu'on affiche aux pilotes quand ils se connectent, sauf si le convoi est renseigné/détecté ».

## What

F10 → Autres → VEAF → Campagne → Tâches (`veafCampaignEconomy.reportTasks`) lists the enemy convoys on the road after the tasks, by what the side knows of each:

| What the side knows | What the menu says |
|---|---|
| Not reported yet | Nothing: the menu never gives a convoy away before its intelligence report |
| Reported (« renseigné ») | The line of the login reminder (`onPlayerBirth`), word for word: kind, from, to, distance left |
| Detected (a low pass, ticket 01, or a radar sees one of its vehicles) | The same line, then: its living vehicles by type with their count, air defence first; its position now, as bearing and distance from the bullseye and as MGRS; for a low pass, the minutes left |

1. One function builds the convoy's line for the login reminder and for the menu: the two texts cannot drift apart.
2. The vehicles are listed as a garrison's are (`veafCampaignEconomy.compositionText`): same type names, same order.
3. No enemy convoy known: no empty heading.
4. These are not tasks: no number, no reward, nothing added to `veafCampaignEconomy.tasks` nor to the website's missions.
5. With `intel.hidden: false`, say in the pull request what a convoy shows, and follow what a garrison does in that case.

## Done when

Lua tests cover the three levels, the same line in the reminder and in the menu, a convoy that goes back from detected to reported, and the menu without any convoy. The texts exist in French and in English.
