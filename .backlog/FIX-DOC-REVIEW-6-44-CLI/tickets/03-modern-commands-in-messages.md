# 03 — Messages name the `mission <cmd>` commands

Status: ✅ done
Type: fix
Repository: `VEAF/VEAF-Mission-Creation-Tools`

- Messages still advise the flat commands (`veaf-tools build`, `validate`, `ctld-upgrade`, `password-hash`): `locales/fr.json`, `en.json:526`, `validate.ctld_catalogue_missing`, the help of `convert-v5`, the `mission.yaml` that `prepare` writes. Use `mission <cmd>`.
- With it, the four minor ones: the comments of `spawn-groups.yaml` write `_spawn unit <alias>` without `, name`; `generate_mission_yaml` writes `My-Mission` in English in French too; the comment of `veafCampaign.lua:166` says only level 5 drew a Tor (with the ±1 die, level 4 did too).

Outcome: done, except the `veafCampaign.lua:166` comment, which went to the Lua lot [FIX-DOC-REVIEW-6-44-LUA](../../FIX-DOC-REVIEW-6-44-LUA/PRD.md).
