# 01 — Measure the need, then check the missions

Status: 🔄 in-progress
Repository: VMCT (build tools; a known limitation).

1. Measure first, it is a belief, not a fact yet: on the local server, one E-3A with « EPLRS(on) » and one without, an F-16C and an F/A-18C each. Does each jet's datalink show the AWACS's surveillance tracks with and without EPLRS? Deadline: t+15 min of game time. Write the four results here with the DCS version.
2. If EPLRS is needed: add a `kind: dcs` entry to `known-limitations.yaml` with the measurement, and make `veaf-tools mission build` (or its check step) warn on any AWACS group whose first waypoint has no EPLRS action, naming the group. Decide with David whether the tool should also add it by itself.
3. If it is not needed: close as 🚫 with the measurement.

Done when: the measurement is written, and, if needed, the warning exists with its test.
