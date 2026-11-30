# FEAT-CAMPAIGN-AIR-THREAT — the red air threat comes to the players

Status: ⬜ ready

Flight check: on the Campagne server, a blue pilot flying near a red zone meets red fighters that come to him, and a Su-25 or L-39 sweep now and then.

Origin: Rex, 2026-11-29: "La menace air-air n'est vraiment pas dangereuse même avec un appareil armé air-air en vol, ils ne viennent pas vers nous, et il n'y a pas vraiment assez d'avions ennemis", and the idea of Su-25 or L-39 with R-60M that take off to fight A-10s or helicopters when no dedicated fighter is up.

## Read (2026-11-30)

The shipped air settings are `air = { strike_seconds = 900, max_flights = 4, cap_per_players = 3, cap_helicopter_chance = 25 }` (`veafCampaign.lua`, line 152).
The log shows red CAP decisions (`red CAP over [Hama] … radius 22 km`); whether the CAP leaves its patrol to meet a player is not known.

## Decided

| Ticket | What |
|---|---|
| [01](tickets/01-why-the-cap-stays-home.md) | Find why the CAP does not come, and the numbers that make it too few |
| [02](tickets/02-light-sweeps.md) | Light sweeps: Su-25 / L-39 with R-60M that hunt A-10s and helicopters |
