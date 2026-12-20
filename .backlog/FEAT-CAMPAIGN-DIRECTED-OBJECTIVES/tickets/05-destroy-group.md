# 05 — Destroy a named group: `destroy_group`

Status: ⬜ ready

Generalise `destroy_battery` (« this group is dead ») to any group declared in `campaign.yaml`, statics or vehicles: a radar site, a command post, aircraft on the ground, ships in a port. It replaces objectives of the Israel scenario that cannot be measured today.

Done when: the objective is met when every unit of the group is destroyed; `campaign validate` refuses an unknown group; tests cover statics and vehicles.
