------------------------------------------------------------------
-- VEAF assets (important groups in a mission) management functions for DCS World
-- By zip (2018)
--
-- Features:
-- ---------
-- * Manages the assets that exist the map (tankers, awacs, ...)
--
-- See the documentation : https://veaf.github.io/documentation/
------------------------------------------------------------------

veafAssets = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global settings. Stores the script constants
-------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Identifier. All output in DCS.log will start with this.
veafAssets.Id = "ASSETS"

-- trace level, specific to this module
--veafAssets.LogLevel = "trace"

veaf.loggers.new(veafAssets.Id, veafAssets.LogLevel)

veafAssets.Assets = {
  -- list the assets common to all missions below
}

veafAssets.RadioMenuName = "menu.assets.root"

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Do not change anything below unless you know what you are doing!
-------------------------------------------------------------------------------------------------------------------------------------------------------------

veafAssets.rootPath = nil

veafAssets.assets = {}

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Radio menu and help
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafAssets._buildAssetRadioMenu(menu, title, element)
  -- An entry with a `coalition` (coalition.side.RED / BLUE) is shown to that side only, in a submenu scoped
  -- to it: with red playable, a red tanker's frequency used to show in the blue menu too
  -- (FIX-OPEN-TRAINING-SYRIA-FINDINGS ticket 13).
  if element.disposable or element.information or element.coalition then -- in this case we need a submenu
    local radioMenu = veafRadio.addSubMenu(element.description, menu, element.coalition)
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.assets.respawn", element.description),
      radioMenu,
      veafAssets.respawn,
      element.name,
      veafRadio.USAGE_ForAll
    )
    if element.information then
      veafRadio.addCommandToSubmenu(
        veaf.t("menu.assets.info", element.description),
        radioMenu,
        veafAssets.info,
        element.name,
        veafRadio.USAGE_ForGroup
      )
    end
    if element.disposable then
      veafRadio.addSecuredCommandToSubmenu(
        veaf.t("menu.assets.dispose", element.description),
        radioMenu,
        veafAssets.dispose,
        element.name,
        veafRadio.USAGE_ForAll
      )
    end
  else
    veafRadio.addCommandToSubmenu(
      veaf.t("menu.assets.respawn", element.description),
      menu,
      veafAssets.respawn,
      element.name,
      veafRadio.USAGE_ForAll
    )
  end
end

--- Build the initial radio menu
function veafAssets.buildRadioMenu()
  -- don't create an empty menu
  if veaf.length(veafAssets.assets) == 0 then
    return
  end

  veafAssets.rootPath = veafRadio.addRootMenu(veafAssets.RadioMenuName, nil, "menu.assets.root")
  if not veafRadio.skipHelpMenus then
    veafRadio.addCommandToSubmenu(veaf.t("menu.common.help"), veafAssets.rootPath, veafAssets.help, nil, veafRadio.USAGE_ForGroup)
  end

  veafRadio.addPaginatedRadioElements(veafAssets.rootPath, veafAssets._buildAssetRadioMenu, veafAssets.assets, "description", "sort")
  veafRadio.refreshRadioMenu()
end

function veafAssets.info(parameters)
  local name, unitName = veaf.safeUnpack(parameters)
  veaf.loggers.get(veafAssets.Id):debug("veafAssets.info " .. name)
  local theAsset = nil
  for _, asset in pairs(veafAssets.assets) do
    if asset.name == name then
      theAsset = asset
    end
  end
  if theAsset then
    local group = Group.getByName(theAsset.name)
    veaf.loggers.get(veafAssets.Id):trace(string.format("assets[%s] = '%s'", theAsset.name, theAsset.description))
    local text = veaf.t("assets.inactive", theAsset.description)
    if group then
      veaf.loggers.get(veafAssets.Id):debug("found asset group")
      local nAlive = 0
      for _, unit in pairs(group:getUnits()) do
        veaf.loggers.get(veafAssets.Id):trace("unit life = " .. unit:getLife())
        if unit:getLife() >= 1 then
          nAlive = nAlive + 1
        end
      end
      if nAlive > 0 then
        if nAlive == 1 then
          text = veaf.t("assets.active_one", theAsset.description)
        else
          text = veaf.t("assets.active", theAsset.description, nAlive)
        end
        if theAsset.information then
          text = text .. theAsset.information
        end
      end
    end
    veaf.outTextForGroup(unitName, text, 30)
  end
end

function veafAssets.dispose(name)
  veaf.loggers.get(veafAssets.Id):debug("veafAssets.dispose " .. name)
  local theAsset = nil
  for _, asset in pairs(veafAssets.assets) do
    if asset.name == name then
      theAsset = asset
    end
  end
  if theAsset then
    veaf.loggers.get(veafAssets.Id):debug("veafSpawn.destroy " .. theAsset.name)
    local group = Group.getByName(theAsset.name)
    if group then
      for _, unit in pairs(group:getUnits()) do
        Unit.destroy(unit)
      end
    end
    trigger.action.outText(veaf.t("assets.disposed", theAsset.description), 30)
  end
end

function veafAssets.respawn(name)
  veaf.loggers.get(veafAssets.Id):debug("veafAssets.respawn " .. name)
  local theAsset = nil
  for _, asset in pairs(veafAssets.assets) do
    if asset.name == name then
      theAsset = asset
    end
  end
  if theAsset then
    -- `mist.respawnGroup(name, true)` was a wrapper around the teleport with no point and the group's
    -- own route, which is this chain without an `at`: the asset comes back where the Mission Editor
    -- drew it.
    VeafGroupSpawn:new():forGroup(name):withRoute(veaf.getGroupRoute(name)):respawn()
    if theAsset.linked then
      veaf.loggers.get(veafAssets.Id):trace(string.format("veafAssets[%s].linked=%s", name, veaf.p(theAsset.linked)))
      -- there are linked groups to respawn
      if type(theAsset.linked) == "string" then
        theAsset.linked = { theAsset.linked }
      end
      -- the escort, linked under its own name, is put back by veafMove.respawnEscort below
      local escortName = veafMove and veafMove.escortGroupName(name)
      for _, linkedGroup in pairs(theAsset.linked) do
        if linkedGroup ~= escortName then
          veaf.loggers.get(veafAssets.Id):trace(string.format("respawning linked group [%s]", linkedGroup))
          VeafGroupSpawn:new():forGroup(linkedGroup):withRoute(veaf.getGroupRoute(linkedGroup)):respawn()
        end
      end
    end
    -- Respawning the asset gave it a new DCS group id, which silently invalidates the Escort task of
    -- its escort -- the escort keeps flying, runs out of route and goes home about ten minutes later
    -- (#107). This is the repair the teleport path has always done; keyed on the escort's name, not
    -- on `linked`, because the escort does not have to be respawned for its task to break.
    -- Guarded on veafMove's presence: the shipped bundle always carries it, but a mission that loads
    -- a hand-picked subset of the scripts through `custom_scripts` may not, and a nil index here
    -- would kill the respawn outright.
    if veafMove then
      -- The escort comes back with its charge, and only then is the task repaired. Repairing alone
      -- was not enough: the asset reappears at its mission start position while its escort keeps
      -- flying, measured ~80 km apart minutes after a respawn on 2026-08-28 -- outside the Escort
      -- task's own 60 000 m engagementDistMax, so the repaired escort had a charge it could not
      -- reach. Both halves are needed, and the order is the asset, then its escort, then the repair:
      -- the repair reads Group.getID of the freshly created asset, and looks the escort up as a live
      -- group.
      veafMove.respawnEscort(name)
      veafMove.reestablishEscortTask(name)
    end
    local text = veaf.t("assets.respawned", theAsset.description)
    if theAsset.jtac then
      if veaf.isCtldReady() then
        veafSpawn.JTACAutoLase(name, theAsset.jtac, theAsset)
        text = text .. veaf.t("assets.lasing", theAsset.jtac)
      end
    end
    trigger.action.outText(text, 30)
  end
end

function veafAssets.help(unitName)
  veaf.loggers.get(veafAssets.Id):trace(string.format("help(%s)", unitName or ""))
  veaf.outTextForGroup(unitName, veaf.t("assets.help"), 30)
end

function veafAssets.get(assetName)
  return veafAssets.assets[assetName]
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------
-- initialisation
-------------------------------------------------------------------------------------------------------------------------------------------------------------

function veafAssets.buildAssetsDatabase()
  veafAssets.assets = {}
  for _, asset in ipairs(veafAssets.Assets) do
    veafAssets.assets[asset.name] = asset
  end
end

function veafAssets.initialize()
  veafAssets.buildAssetsDatabase()
  veafAssets.buildRadioMenu()
  -- start any action-bound asset (e.g. jtacs)
  for name, asset in pairs(veafAssets.assets) do
    if asset.jtac then
      if veaf.isCtldReady() then
        veafSpawn.JTACAutoLase(name, asset.jtac, asset)
      end
    end
  end
end

veaf.loggers.get(veafAssets.Id):info(veaf.loggers.get(veafAssets.Id):getVersionInfo())

--- Enable/Disable error boxes displayed on screen.
env.setErrorMessageBoxEnabled(false)

veaf.registerModule(veafAssets.Id, veafAssets.initialize, { enable = true }, 160)
