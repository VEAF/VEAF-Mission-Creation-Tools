# 01 — One mission entry for a remote command

Status: ⏸ paused

Repository: VMCT.

The website's marker path (`veafCampaignEconomy.websiteAction`, `kind = "marker"`) runs `veafCommands.executeAs(pos, text, side, level, author)` and answers the bot.
It lives in the campaign economy module, so a mission without a campaign has no entry.

## What

- Move the marker path to a module every VEAF mission loads (for example `veafRemote` or `veafCommands`), with the same request and answer (`{key, id, ok, reason, message}`), and the same level check.
- `veafCampaignEconomy.websiteAction` keeps its `campaign` kinds (the shop, upgrades, assaults) and hands its `marker` kind to the new entry, so the website does not change.
- The answer gives the groups a `_spawn` created, read back from `executeAs`, so Claude can name them and destroy them later.
- The coalition is explicit in the request: the marker default (the opposite of the player's) has no meaning without a player.

## Done when

- Tests (written first): a marker command in a mission with no campaign; the same in a campaign mission, through the website's existing request; a level too low refused; the spawned groups returned.
