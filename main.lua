-- Entry point: wires the modules together and defines the LÖVE callbacks.
local graphics = love.graphics
local lovemath = love.math
local constants = require("source.constants")
local helpers = require("source.helpers")
local panelView = require("source.draw_panel")
local battleView = require("source.draw_battle")
local gardenView = require("source.draw_garden")
local shared = require("source.state")
local controls = require("source.controls")
local battle = require("source.battle")
local simulation = require("source.simulation")
local COLORS = constants.COLORS
local addLogMessage = helpers.addLogMessage
local drawActiveTab, drawTabs = panelView.drawActiveTab, panelView.drawTabs
local drawBattle, drawWinOverlay = battleView.drawBattle, battleView.drawWinOverlay
local drawGarden, drawGardenFooter, drawTopBar = gardenView.drawGarden, gardenView.drawGardenFooter, gardenView.drawTopBar
local fonts, initializeGameAndWorld, saveGame = shared.fonts, shared.initializeGameAndWorld, shared.saveGame
local screenState, uiState, worldState = shared.screenState, shared.uiState, shared.worldState
local handleKeyPressed, handleMousePressed, updateMouseDragPlanting = controls.handleKeyPressed, controls.handleMousePressed, controls.updateMouseDragPlanting
local updateBattle = battle.updateBattle
local updateWorld = simulation.updateWorld


function love.load()
  graphics.setDefaultFilter("nearest", "nearest")
  lovemath.setRandomSeed(os.time())
  fonts.tiny, fonts.small, fonts.medium = graphics.newFont(12), graphics.newFont(14), graphics.newFont(17)
  fonts.large, fonts.huge = graphics.newFont(26), graphics.newFont(44)
  initializeGameAndWorld()
  addLogMessage("Welcome to Blocky Harvest! Plant wheat to begin.", COLORS.green)
end

function love.update(deltaSeconds)
  deltaSeconds = math.min(deltaSeconds, 0.1)
  updateWorld(deltaSeconds)
  if screenState.mode == "battle" and shared.battleState then updateBattle(deltaSeconds) end
  worldState.clickCooldownSeconds = math.max(0, worldState.clickCooldownSeconds - deltaSeconds)
  updateMouseDragPlanting()
  worldState.autosaveCountdown = worldState.autosaveCountdown - deltaSeconds
  if worldState.autosaveCountdown <= 0 then worldState.autosaveCountdown = 20; saveGame() end
end

function love.draw()
  uiState.buttons, uiState.blockHoldArea, uiState.tooltipText = {}, nil, ""
  graphics.clear(0.18, 0.14, 0.1)
  if screenState.mode == "battle" and shared.battleState then
    drawBattle()
  else
    drawTopBar(); drawGarden(); drawTabs(); drawActiveTab(); drawGardenFooter()
  end
  if screenState.showWinOverlay then drawWinOverlay() end
end

function love.mousepressed(mouseX, mouseY, mouseButton) handleMousePressed(mouseX, mouseY, mouseButton) end
function love.keypressed(key) handleKeyPressed(key) end
function love.quit() saveGame() end
