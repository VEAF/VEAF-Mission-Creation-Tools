# 05 — Website actions outside a campaign

Status: ✅ done (2026-12-15)

Repositories: VMCT, the bot.

Today a website action goes to `veafCampaignEconomy.websiteAction` (~2208), which runs the VEAF command through `veafCommands.executeAs` with the user's level.
Outside a campaign, the same commands exist (spawn, markers, radio), but there is no `veafCampaignEconomy`.

1. Move the generic part (level, author, `executeAs`, the answer) out of the campaign economy, so any VMCT mission answers the bot's action route; the campaign keeps its own checks (campaign over, policy).
2. The bot's action route works per server as in ticket 03.

Done when: from the live map of an Open Training server, a game master runs a VEAF marker command and the mission answers it.
