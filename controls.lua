-- Player input: mouse clicks, drag-planting and keyboard shortcuts.
local mouse = love.mouse
local constants = require("source.constants")
local battle = require("source.battle")
local helpers = require("source.helpers")
local shared = require("source.state")
local farming = require("source.farming")
local worldEvents = require("source.world_events")
local sound = require("source.sound")
local COLORS = constants.COLORS
local addBattleFloatingText, battleAttack, leaveBattle = battle.addBattleFloatingText, battle.battleAttack, battle.leaveBattle
local useGoldenApple, useHealingPotion = battle.useGoldenApple, battle.useHealingPotion
local addLogMessage, getSwordDamage, pointInRectangle = helpers.addLogMessage, helpers.getSwordDamage, helpers.pointInRectangle
local spawnFloatingText, tileAtScreenPosition = helpers.spawnFloatingText, helpers.tileAtScreenPosition
local gameState, saveGame, screenState = shared.gameState, shared.saveGame, shared.screenState
local uiState, worldState = shared.uiState, shared.worldState
local handlePlotClick, harvestAllPlots, removeAtPlot = farming.handlePlotClick, farming.harvestAllPlots, farming.removeAtPlot
local sellEverything = farming.sellEverything
local killPillager = worldEvents.killPillager
local playSoundEffect = sound.playSoundEffect

-- Holding the left mouse button and dragging across tiles keeps planting/harvesting.
local function updateMouseDragPlanting()
  if screenState.mode == "farm" and not screenState.showWinOverlay and mouse.isDown(1) and gameState.activeTool == "plant" then
    local mouseX, mouseY = mouse.getPosition()
    local column, row = tileAtScreenPosition(mouseX, mouseY)
    if column and (column ~= screenState.lastDraggedColumn or row ~= screenState.lastDraggedRow) then
      screenState.lastDraggedColumn, screenState.lastDraggedRow = column, row
      handlePlotClick(column, row, true)
    end
  end
end

local function handleMousePressed(mouseX, mouseY, mouseButton)
  for buttonIndex = #uiState.buttons, 1, -1 do
    local clickable = uiState.buttons[buttonIndex]
    if pointInRectangle(mouseX, mouseY, clickable.x, clickable.y, clickable.width, clickable.height) then clickable.onClick(); return end
  end
  if screenState.showWinOverlay then return end
  if screenState.mode == "battle" and shared.battleState then
    if mouseButton == 1 and shared.battleState.endCrystalsAlive and not shared.battleState.outcome then
      for crystalIndex, isAlive in ipairs(shared.battleState.endCrystalsAlive) do
        if isAlive and math.abs(mouseX - (500 + crystalIndex * 110)) < 24 and math.abs(mouseY - 90) < 28 then
          if shared.battleState.attackChargeSeconds >= 0.4 then
            shared.battleState.endCrystalsAlive[crystalIndex] = false; shared.battleState.attackChargeSeconds, shared.battleState.swingSeconds = 0, 0.25
            addBattleFloatingText(500 + crystalIndex * 110, 100, "Crystal destroyed!", {1, 0.5, 1}); playSoundEffect(350, 0.15, 0.4)
          else addBattleFloatingText(500 + crystalIndex * 110, 100, "Too soon!", COLORS.grey) end
          return
        end
      end
    end
    if mouseButton == 1 then battleAttack() end
    return
  end
  if mouseButton == 1 then
    for pillagerIndex = #worldState.pillagers, 1, -1 do   -- hit pillagers first
      local pillager = worldState.pillagers[pillagerIndex]
      if math.abs(mouseX - pillager.x) < 22 and math.abs(mouseY - (pillager.y - 24)) < 28 then
        if worldState.clickCooldownSeconds <= 0 then
          worldState.clickCooldownSeconds = 0.3
          local damage = math.floor(getSwordDamage())
          pillager.health, pillager.hitFlashSeconds = pillager.health - damage, 0.2
          spawnFloatingText(pillager.x, pillager.y - 50, "-" .. damage, COLORS.red); playSoundEffect(220, 0.05, 0.3)
          if pillager.health <= 0 then killPillager(pillagerIndex) end
        end
        return
      end
    end
    local column, row = tileAtScreenPosition(mouseX, mouseY)
    if column then screenState.lastDraggedColumn, screenState.lastDraggedRow = column, row; handlePlotClick(column, row, false) end
  elseif mouseButton == 2 then
    local column, row = tileAtScreenPosition(mouseX, mouseY)
    if column then removeAtPlot(column, row) end
  end
end

local function handleKeyPressed(key)
  if screenState.showWinOverlay then return end
  if screenState.mode == "battle" and shared.battleState then
    if key == "space" then battleAttack() elseif key == "e" then useGoldenApple() elseif key == "r" then useHealingPotion()
    elseif key == "escape" then leaveBattle() end
    return
  end
  if key == "1" or key == "escape" then gameState.activeTool = "plant"
  elseif key == "2" then gameState.activeTool = "water"
  elseif key == "3" then gameState.activeTool = "torch"
  elseif key == "4" then gameState.activeTool = "bone_meal"
  elseif key == "h" then harvestAllPlots()
  elseif key == "s" then sellEverything()
  elseif key == "f5" then saveGame(); addLogMessage("Game saved.", COLORS.green) end
end

return {updateMouseDragPlanting = updateMouseDragPlanting, handleMousePressed = handleMousePressed, handleKeyPressed = handleKeyPressed}
