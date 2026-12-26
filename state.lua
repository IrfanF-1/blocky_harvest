-- Shared state tables (saved game, runtime world, screen, UI, fonts) plus saving, loading and old-save migration.
-- The tables are created once and modified in place, so every module can keep a reference to them.
local constants = require("source.constants")
local gameData = require("source.game_data")
local randomNumbers = require("source.random_numbers")
local MAX_ROWS, STARTING_COLUMNS, STARTING_ROWS = constants.MAX_ROWS, constants.STARTING_COLUMNS, constants.STARTING_ROWS
local TAB_BATTLE, TAB_FARM_AND_MARKET, UPGRADE_SUBTAB_FARM = constants.TAB_BATTLE, constants.TAB_FARM_AND_MARKET, constants.UPGRADE_SUBTAB_FARM
local SELLABLE_CROP_IDS, UPGRADE_DEFINITIONS = gameData.SELLABLE_CROP_IDS, gameData.UPGRADE_DEFINITIONS
local randomInteger = randomNumbers.randomInteger

local shared = {gameState = {}, worldState = {}, screenState = {}, fonts = {},
  uiState = {buttons = {}, blockHoldArea = nil, tooltipText = ""}, battleState = nil}
-- Stable references (the tables themselves are never replaced, only their contents):
--   gameState   = everything that is saved      worldState = runtime-only world data (weather, entities, timers)
--   screenState = which screen is showing       uiState    = clickable buttons and tooltip for the current frame
--   fonts       = loaded fonts                  shared.battleState = the current fight (nil when not fighting)
local gameState, worldState, screenState, uiState, fonts = shared.gameState, shared.worldState, shared.screenState, shared.uiState, shared.fonts

local function createNewGameState()
  local newState = {
    emeralds = 20, selectedTab = TAB_FARM_AND_MARKET, selectedUpgradeSubTab = UPGRADE_SUBTAB_FARM,
    selectedCropId = "wheat", activeTool = "plant",
    seedCounts = {wheat = 8}, produceCounts = {}, unlockedCrops = {wheat = true},
    gardenColumns = STARTING_COLUMNS, gardenRows = STARTING_ROWS, plots = {},
    upgradeLevels = {}, swordTier = 1, armorTier = 1, hasShield = false,
    goldenApples = 0, healingPotions = 0, boneMeal = 0,
    defeatedEnemies = {}, hasWon = false, worldClockSeconds = 0, totalEmeraldsEarned = 0, pillagersDefeated = 0,
  }
  return newState
end

local function fixGameState(state)
  state.seedCounts, state.produceCounts = state.seedCounts or {}, state.produceCounts or {}
  state.unlockedCrops, state.defeatedEnemies = state.unlockedCrops or {wheat = true}, state.defeatedEnemies or {}
  for _, cropId in ipairs(SELLABLE_CROP_IDS) do
    state.seedCounts[cropId] = state.seedCounts[cropId] or 0
    state.produceCounts[cropId] = state.produceCounts[cropId] or 0
  end
  state.upgradeLevels = state.upgradeLevels or {}
  for upgradeKey in pairs(UPGRADE_DEFINITIONS) do state.upgradeLevels[upgradeKey] = state.upgradeLevels[upgradeKey] or 0 end
  state.plots = state.plots or {}
  for rowIndex = 1, MAX_ROWS do state.plots[rowIndex] = state.plots[rowIndex] or {} end
  state.activeTool = "plant"
  state.selectedTab = state.selectedTab or TAB_FARM_AND_MARKET
  if state.selectedTab > TAB_BATTLE then state.selectedTab = TAB_FARM_AND_MARKET end
  state.selectedUpgradeSubTab = state.selectedUpgradeSubTab or UPGRADE_SUBTAB_FARM
  state.selectedCropId = state.selectedCropId or "wheat"
  for _, rowOfPlots in pairs(state.plots) do for _, plot in pairs(rowOfPlots) do plot.isHydrated = nil end end
  return state
end

-- Converts a save written by the old version (short field names) to the current names.
local LEGACY_FIELD_NAMES = {em = "emeralds", sel = "selectedCropId", seeds = "seedCounts", produce = "produceCounts",
  unlocked = "unlockedCrops", cols = "gardenColumns", rows = "gardenRows", grid = "plots", sword = "swordTier",
  armor = "armorTier", shield = "hasShield", apples = "goldenApples", potions = "healingPotions", bone = "boneMeal",
  beaten = "defeatedEnemies", won = "hasWon", clock = "worldClockSeconds", earned = "totalEmeraldsEarned", kills = "pillagersDefeated"}

local LEGACY_UPGRADE_NAMES = {fortune = "fortune", bees = "beeNests", farmer = "villagerFarmers", fence = "fences", golem = "ironGolems", rod = "lightningRod"}

local function migrateLegacySave(legacyData)
  local migrated = createNewGameState()
  for oldName, newName in pairs(LEGACY_FIELD_NAMES) do if legacyData[oldName] ~= nil then migrated[newName] = legacyData[oldName] end end
  migrated.upgradeLevels = {}
  for oldName, newName in pairs(LEGACY_UPGRADE_NAMES) do migrated.upgradeLevels[newName] = (legacyData.up or {})[oldName] or 0 end
  migrated.upgradeLevels.sharpness = legacyData.sharp or 0
  for _, rowOfPlots in pairs(migrated.plots or {}) do
    for _, plot in pairs(rowOfPlots) do
      if plot.t then plot.kind = (plot.t == "farm") and "farmland" or plot.t; plot.t = nil end
      if plot.crop then plot.cropId = plot.crop == "beet" and "beetroot" or plot.crop; plot.crop = nil end
      if plot.p then plot.growthProgress = plot.p; plot.p = nil end
    end
  end
  if migrated.selectedCropId == "beet" then migrated.selectedCropId = "beetroot" end
  for _, tableName in ipairs({"seedCounts", "produceCounts", "unlockedCrops"}) do
    if migrated[tableName].beet ~= nil then migrated[tableName].beetroot = migrated[tableName].beet; migrated[tableName].beet = nil end
  end
  return migrated
end

local function serialize(value)
  local valueType = type(value)
  if valueType == "number" then return string.format("%.14g", value)
  elseif valueType == "boolean" then return tostring(value)
  elseif valueType == "string" then return string.format("%q", value)
  elseif valueType == "table" then
    local entries = {}
    for key, entryValue in pairs(value) do
      local keyText = type(key) == "number" and ("[" .. string.format("%.14g", key) .. "]") or ("[" .. string.format("%q", key) .. "]")
      entries[#entries + 1] = keyText .. "=" .. serialize(entryValue)
    end
    return "{" .. table.concat(entries, ",") .. "}"
  end
  return "nil"
end

local function saveGame() pcall(love.filesystem.write, "save.lua", "return " .. serialize(gameState)) end

local function loadGame()
  if love.filesystem.getInfo("save.lua") then
    local loadedOk, chunk = pcall(love.filesystem.load, "save.lua")
    if loadedOk and chunk then
      local ranOk, savedData = pcall(chunk)
      if ranOk and type(savedData) == "table" then
        if savedData.em ~= nil then return fixGameState(migrateLegacySave(savedData)) end
        local freshState = createNewGameState()
        for key, value in pairs(savedData) do freshState[key] = value end
        return fixGameState(freshState)
      end
    end
  end
  return fixGameState(createNewGameState())
end

local function createWorldState()
  return {
    weather = "clear", weatherSecondsRemaining = randomInteger(60, 120),
    secondsUntilBees = randomInteger(40, 80), secondsUntilRaid = randomInteger(100, 160), secondsUntilTrader = randomInteger(160, 260),
    pillagers = {}, bees = {}, villagers = {}, ironGolems = {}, particles = {}, floatingTexts = {}, messageLog = {},
    claimedPlotKeys = {}, golemHitEffects = {},
    traderBonusSecondsRemaining = 0, villagerSearchSeconds = 0, lightningBolt = nil, secondsUntilLightning = 8,
    elapsedSeconds = 0, screenShakeSeconds = 0, bannerText = nil, bannerSecondsRemaining = 0,
    autosaveCountdown = 20, isRaidActive = false, clickCooldownSeconds = 0, skeletonFarmSeconds = 0,
  }
end

-- Empties `target` and fills it with the contents of `source` (keeps the same table identity).
local function replaceTableContents(target, source)
  for key in pairs(target) do target[key] = nil end
  for key, value in pairs(source) do target[key] = value end
end

-- Called once from love.load: loads the save file and creates a fresh world.
local function initializeGameAndWorld()
  replaceTableContents(gameState, loadGame())
  replaceTableContents(worldState, createWorldState())
  replaceTableContents(screenState, {mode = "farm", showWinOverlay = false, lastDraggedColumn = nil, lastDraggedRow = nil})
end

shared.replaceTableContents = replaceTableContents
shared.initializeGameAndWorld = initializeGameAndWorld
shared.createNewGameState = createNewGameState
shared.fixGameState = fixGameState
shared.migrateLegacySave = migrateLegacySave
shared.serialize = serialize
shared.saveGame = saveGame
shared.loadGame = loadGame
shared.createWorldState = createWorldState

return shared
