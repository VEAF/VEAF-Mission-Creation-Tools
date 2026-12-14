# 02 — The bot's action route: role, level, rate, trace

Status: 🔄 in progress

A route of the campaign plugin, behind the website's key: it takes the user's name and website role, maps the role to the VEAF level (advanced pilot and controller: pilot; game master: admin; anything else refused), limits the rate per user, passes the action to the mission and returns its answer.

Done when: the plugin's tests cover the role-to-level mapping, a visitor refused, the rate limit, and the answer passed back.
