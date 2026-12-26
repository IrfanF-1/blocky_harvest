-- Farm mechanics: planting, harvesting, selling, bone meal, uprooting, and what each click does for the active tool.
local constants = require("source.constants")
local gameData = require("source.game_data")
local helpers = require("source.helpers")
local shared = require("source.state")
local sound = require("source.sound")
local randomNumbers = require("source.random_numbers")
local COLORS, EMERALD_CHANCE_BY_LEVEL, EMERALD_CROP_SELL_PRICE = constants.COLORS, constants.EMERALD_CHANCE_BY_LEVEL, constants.EMERALD_CROP_SELL_PRICE
local TORCH_COST, WATER_BUCKET_COST = constants.TORCH_COST, constants.WATER_BUCKET_COST
local CROP_BY_ID, SELLABLE_CROP_IDS = gameData.CROP_BY_ID, gameData.SELLABLE_CROP_IDS
local addLogMessage, earnEmeralds, formatNumber = helpers.addLogMessage, helpers.earnEmeralds, helpers.formatNumber
local getPlot, getSellPrice, plotCenter = helpers.getPlot, helpers.getSellPrice, helpers.plotCenter
local setPlot, spawnFloatingText, spawnParticles = helpers.setPlot, helpers.spawnFloatingText, helpers.spawnParticles
local spendEmeralds = helpers.spendEmeralds
local gameState = shared.gameState
local playSoundEffect = sound.playSoundEffect
local randomFraction, randomInteger = randomNumbers.randomFraction, randomNumbers.randomInteger

local function rollForEmeraldCrop()
  local level = gameState.upgradeLevels.emeraldLuck
  if level <= 0 then return false end
  return randomFraction() < EMERALD_CHANCE_BY_LEVEL[math.min(level, #EMERALD_CHANCE_BY_LEVEL)]
end

-- Puts a freshly planted crop into the plot (the seed must already have been paid for).
local function plantCrop(plot, cropId)
  plot.kind = "farmland"
  plot.growthProgress = 0
  if rollForEmeraldCrop() then
    plot.cropId, plot.originalCropId = "emerald", cropId
    addLogMessage("A rare EMERALD crop sprouted! Worth " .. formatNumber(EMERALD_CROP_SELL_PRICE) .. "!", COLORS.emerald)
  else
    plot.cropId, plot.originalCropId = cropId, nil
  end
end

-- Harvests a ripe plot and replants it automatically when seeds are available.
local function harvestPlot(plot)
  local harvestedCropId = plot.cropId
  local replantCropId = plot.originalCropId or harvestedCropId
  local producedAmount, recoveredSeeds
  if harvestedCropId == "emerald" then
    producedAmount, recoveredSeeds = 1, 1
  else
    producedAmount = 1 + (randomFraction() < 0.4 and 1 or 0) + gameState.upgradeLevels.fortune
    recoveredSeeds = 1 + (randomFraction() < 0.5 and 1 or 0)
  end
  gameState.produceCounts[harvestedCropId] = gameState.produceCounts[harvestedCropId] + producedAmount
  gameState.seedCounts[replantCropId] = gameState.seedCounts[replantCropId] + recoveredSeeds
  plot.cropId, plot.originalCropId, plot.growthProgress = nil, nil, 0
  if gameState.seedCounts[replantCropId] > 0 then
    gameState.seedCounts[replantCropId] = gameState.seedCounts[replantCropId] - 1
    plantCrop(plot, replantCropId)
  end
  return CROP_BY_ID[harvestedCropId], producedAmount, recoveredSeeds
end

local function harvestPlotAt(column, row)
  local plot = getPlot(column, row)
  if plot and plot.cropId and plot.growthProgress >= 1 then
    local definition, producedAmount, recoveredSeeds = harvestPlot(plot)
    local centerX, centerY = plotCenter(column, row)
    spawnFloatingText(centerX, centerY - 10, "+" .. producedAmount .. " " .. definition.produceName .. "  +" .. recoveredSeeds .. " seed", COLORS.green)
    spawnParticles(centerX, centerY, 6, definition.color)
    playSoundEffect(520, 0.06, 0.25)
    return true
  end
  return false
end

local function harvestAllPlots()
  local harvestedCount = 0
  for row = 1, gameState.gardenRows do
    for column = 1, gameState.gardenColumns do
      if harvestPlotAt(column, row) then harvestedCount = harvestedCount + 1 end
    end
  end
  if harvestedCount == 0 then addLogMessage("Nothing is ripe yet.", COLORS.grey) end
end

local function sellCrop(cropId)
  local amount = gameState.produceCounts[cropId]
  if amount > 0 then
    local earned = math.floor(amount * getSellPrice(cropId))
    earnEmeralds(earned)
    gameState.produceCounts[cropId] = 0
    addLogMessage("Sold " .. amount .. " " .. CROP_BY_ID[cropId].produceName .. " for " .. formatNumber(earned) .. " emeralds", COLORS.emerald)
    playSoundEffect(880, 0.08, 0.3)
  end
end

local function sellEverything() for _, cropId in ipairs(SELLABLE_CROP_IDS) do sellCrop(cropId) end end

-- Bone meal: instant growth (upgrade) or +2..5 stages, optionally over an area (upgrade).
local function useBoneMealAt(column, row)
  local radius = gameState.upgradeLevels.areaGrowth
  local plotsToGrow = {}
  for neighborRow = row - radius, row + radius do
    for neighborColumn = column - radius, column + radius do
      local plot = getPlot(neighborColumn, neighborRow)
      if plot and plot.cropId and plot.growthProgress < 1 and neighborColumn >= 1 and neighborColumn <= gameState.gardenColumns and neighborRow <= gameState.gardenRows then
        table.insert(plotsToGrow, {plot = plot, column = neighborColumn, row = neighborRow})
      end
    end
  end
  if #plotsToGrow == 0 then return end
  if gameState.boneMeal <= 0 then addLogMessage("No bone meal. Defeat skeletons, build a skeleton farm, or buy some!", COLORS.red); return end
  gameState.boneMeal = gameState.boneMeal - 1
  for _, target in ipairs(plotsToGrow) do
    if gameState.upgradeLevels.instantGrowth > 0 then target.plot.growthProgress = 1
    else target.plot.growthProgress = math.min(1, target.plot.growthProgress + randomInteger(2, 5) / 8) end
    local centerX, centerY = plotCenter(target.column, target.row)
    spawnParticles(centerX, centerY, 8, {0.5, 1, 0.5})
  end
  playSoundEffect(700, 0.06, 0.25)
end

-- Right-click: uproot a crop, or pick up water/torches (partial refund).
local function removeAtPlot(column, row)
  local plot = getPlot(column, row)
  if not plot then return end
  local centerX, centerY = plotCenter(column, row)
  if plot.cropId then
    plot.cropId, plot.originalCropId, plot.growthProgress = nil, nil, 0
    spawnParticles(centerX, centerY, 8, {0.4, 0.25, 0.1}); playSoundEffect(160, 0.06, 0.3)
    spawnFloatingText(centerX, centerY - 10, "Uprooted", COLORS.grey)
  elseif plot.kind == "water" then
    setPlot(column, row, nil); earnEmeralds(math.floor(WATER_BUCKET_COST / 2)); spawnFloatingText(centerX, centerY, "Water removed", COLORS.grey)
  elseif plot.kind == "torch" then
    setPlot(column, row, nil); earnEmeralds(math.floor(TORCH_COST / 2)); spawnFloatingText(centerX, centerY, "Torch removed", COLORS.grey)
  end
end

local function handlePlotClick(column, row, isDragging)
  local plot = getPlot(column, row)
  local centerX, centerY = plotCenter(column, row)
  local tool = gameState.activeTool
  if tool == "plant" then
    if plot and plot.cropId then harvestPlotAt(column, row)
    elseif plot and (plot.kind == "water" or plot.kind == "torch") then return
    elseif gameState.seedCounts[gameState.selectedCropId] > 0 then
      gameState.seedCounts[gameState.selectedCropId] = gameState.seedCounts[gameState.selectedCropId] - 1
      if not plot then plot = {kind = "farmland"}; setPlot(column, row, plot) end
      plantCrop(plot, gameState.selectedCropId)
      spawnParticles(centerX, centerY, 4, {0.4, 0.25, 0.1}); playSoundEffect(300, 0.04, 0.2)
    elseif not isDragging then
      addLogMessage("Out of " .. CROP_BY_ID[gameState.selectedCropId].seedName .. "! Buy more in the Farm & Market tab.", COLORS.red)
    end
  elseif isDragging then return
  elseif tool == "water" then
    if plot and plot.kind == "water" then removeAtPlot(column, row)
    elseif plot and plot.cropId then addLogMessage("Clear the crop first.", COLORS.red)
    elseif spendEmeralds(WATER_BUCKET_COST) then setPlot(column, row, {kind = "water"}); spawnParticles(centerX, centerY, 8, COLORS.water); playSoundEffect(200, 0.1, 0.3)
    else addLogMessage("A water bucket costs " .. WATER_BUCKET_COST .. " emeralds.", COLORS.red) end
  elseif tool == "torch" then
    if plot and plot.kind == "torch" then removeAtPlot(column, row)
    elseif plot and plot.cropId then addLogMessage("Clear the crop first.", COLORS.red)
    elseif spendEmeralds(TORCH_COST) then setPlot(column, row, {kind = "torch"}); spawnParticles(centerX, centerY, 6, COLORS.yellow)
    else addLogMessage("A torch costs " .. TORCH_COST .. " emeralds.", COLORS.red) end
  elseif tool == "bone_meal" then
    useBoneMealAt(column, row)
  end
end

return {rollForEmeraldCrop = rollForEmeraldCrop, plantCrop = plantCrop, harvestPlot = harvestPlot, harvestPlotAt = harvestPlotAt, harvestAllPlots = harvestAllPlots, sellCrop = sellCrop, sellEverything = sellEverything, useBoneMealAt = useBoneMealAt, removeAtPlot = removeAtPlot, handlePlotClick = handlePlotClick}
