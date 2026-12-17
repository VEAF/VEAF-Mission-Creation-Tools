# 02 — The simulated RWR, in the mission

Status: ⬜ ready
Type: feature
Needs: 01

A module every mission loads, as `veafLive`, players and AI alike, nothing to install.

1. **Who hears what.** The radars that emit, against the aircraft of the other side that have an RWR (`hasSensors(Unit.SensorType.RWR)`), within range and with nothing in between. DCS's own RWR detection is used where ticket 01 says it can be trusted.
2. **The error of a bearing** (PRD, D2 to D4), from a small table: the radar's power and mode, the aircraft tracked or not, the quality of the RWR by type of aircraft, a better one with an ELINT pod. A type missing from the table gets a common value.
3. **The fix.** The bearings crossed into a position and an ellipse (two axes, an angle), kept for each side and each radar. Bearings almost parallel give a long ellipse, never a false point. One bearing alone gives a direction.
4. **The life of a fix** (PRD, D5): its last reading, its ageing, its end.
5. **The message** to the bot, by side, without the radar's position nor its name (PRD, D8), under a number of its own.

The geometry is a pure function, tested without DCS.

Done when: Lua tests cover one aircraft flying at the radar and one flying across, two aircraft at a right angle and side by side, a scan against a track for the aircraft tracked and for another one, an aircraft that stays in place a long time (the error stops shrinking), a radar that goes off, one that moves, and the message without any true position; the cost in DCS is written here.

To check in game: the real radar falls inside its ellipse about as often as the ellipse claims.
