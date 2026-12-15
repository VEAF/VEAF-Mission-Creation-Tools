# 02 — `ROLE_CAMPAIGN_MAP` still offered in the admin lists

Status: ✅ done — VEAF/website-2026#307, merged 2026-12-15

Since FEAT-CAMPAIGN-SITAC-ACCESS, the campaign view no longer reads `ROLE_CAMPAIGN_MAP`: everybody gets the public view, cadets and members the advanced one.
The website's admin still offers it as « Carte de campagne : visiteur », and preselects it in the Discord role form (`frontend/src/views/admin/DiscordRolesView.vue`, lines 18 and 26; `UsersView.vue`, line 69).
David removed the mappings that used it on 2026-12-14.

Mark it « obsolète, sans effet » as `ROLE_CAMPAIGN_ADVANCED` already is, and preselect a role that still does something (`ROLE_CAMPAIGN_CONTROLLER`).

Done when: neither list presents it as a working role, the form no longer preselects it, and a test covers the form's default.

## Done (2026-12-15)

Both lists label `ROLE_CAMPAIGN_MAP` « Carte de campagne : visiteur (obsolète, sans effet) », and the Discord role form preselects `ROLE_CAMPAIGN_CONTROLLER`; `DiscordRolesView.spec.ts` covers the default (VEAF/website-2026#307).
