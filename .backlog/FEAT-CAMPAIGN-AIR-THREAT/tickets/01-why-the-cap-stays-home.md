# 01 — Why the CAP does not come, and why there are too few

Status: ⬜ ready
Type: investigation then fix

## To do

- Read the CAP's task and options in the campaign code (patrol zone, engagement range, `veafOpposition`): does the CAP leave its orbit for a player in its range, and how far.
- Count from the Campagne log (`CAMPAIGN DECISION` / `CAMPAIGN FLIGHT` lines, 2026-11-26 to 2026-11-29) how many red fighters were up at a time, against the number of players.
- Write the cause in this ticket, then fix it with a failing test first: engagement that commits toward a player in range; `cap_per_players` and `max_flights` retuned from the count.
- Docs: the campaign page. CHANGELOG entry.

## Done when

The cause is written, a red CAP commits on a player in its range, and the count of fighters follows the players; with tests.

## Flight check

On the Campagne server: an air-to-air armed blue pilot near a red zone is engaged by red fighters.
