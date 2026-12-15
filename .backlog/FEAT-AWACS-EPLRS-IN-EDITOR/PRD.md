# FEAT-AWACS-EPLRS-IN-EDITOR — an AWACS placed in the Mission Editor without its datalink

Status: 🔄 in-progress

David, 2026-12-14, on an AWACS group in the Mission Editor (E-3A « Overlord », advanced actions: « AWACS », « EPLRS(on) », « Autoriser l'échange de position dans la formation = on »): « Il me semble que la case EPLRS doit être en ON pour que celui-ci envoie les données sur les datalink des F16 et F/A18 ».

What exists: an AWACS spawned by VEAF (`-awacs`, the campaign's `awacs` air command) already gets EPLRS on by default (`veafAircraftSpawn.lua`, `eplrsTask`, FEAT-AWACS-ESCORT-COMMANDS).
An AWACS placed by hand in the Mission Editor gets nothing from VEAF: if the mission maker removes or never has the « EPLRS(on) » action, nothing tells him.

One ticket: [01](tickets/01-measure-then-check.md).
