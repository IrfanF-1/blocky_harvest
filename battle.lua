-- Battle mechanics: attacking, blocking, healing, enemy behavior, rewards and defeat.
local keyboard = love.keyboard
local mouse = love.mouse
local constants = require("source.constants")
local helpers = require("source.helpers")
local shared = require("source.state")
local sound = require("source.sound")
local randomNumbers = require("source.random_numbers")
local COLORS = constants.COLORS
local earnEmeralds, formatNumber, getDamageReduction = helpers.earnEmeralds, helpers.formatNumber, helpers.getDamageReduction
local getMaxPlayerHealth, getSwordDamage, pointInRectangle = helpers.getMaxPlayerHealth, helpers.getSwordDamage, helpers.pointInRectangle
local gameState, screenState, uiState = shared.gameState, shared.screenState, shared.uiState
local playSoundEffect = sound.playSoundEffect
local randomFraction, randomInteger = randomNumbers.randomFraction, randomNumbers.randomInteger

local function startBattle(enemy)
  shared.battleState = {enemy = enemy, enemyHealth = enemy.maxHealth, playerHealth = getMaxPlayerHealth(), attackChargeSeconds = 1,
    enemyAttackTimer = 0, fuseSeconds = 0, miningFatigueSeconds = 0, witherEffectSeconds = 0, witherTickSeconds = 0, sonicTimer = 0,
    secondsSinceHurt = 0, screenShakeSeconds = 0, floatingTexts = {}, swingSeconds = 0, lungeSeconds = 0, hitFlashSeconds = 0,
    outcome = nil, outcomeMessage = nil, isBlocking = false, endCrystalsAlive = enemy.hasEndCrystals and {true, true, true, true} or nil}
  screenState.mode = "battle"
end

local function addBattleFloatingText(x, y, text, color)
  table.insert(shared.battleState.floatingTexts, {x = x, y = y, text = text, color = color or COLORS.white, secondsRemaining = 1.1})
end

local function hurtPlayer(rawDamage, ignoresProtection, labelPrefix)
  local damage = rawDamage
  if not ignoresProtection then damage = damage * (1 - getDamageReduction()) end
  local wasBlocked = false
  if shared.battleState.isBlocking and not ignoresProtection then damage = damage * 0.2; wasBlocked = true end
  damage = math.floor(damage * 10 + 0.5) / 10
  shared.battleState.playerHealth = shared.battleState.playerHealth - damage
  shared.battleState.secondsSinceHurt, shared.battleState.screenShakeSeconds, shared.battleState.hitFlashSeconds = 0, 0.25, 0.15
  addBattleFloatingText(230, 330, (wasBlocked and "Blocked " or (labelPrefix or "")) .. "-" .. damage, COLORS.red)
  playSoundEffect(wasBlocked and 400 or 110, 0.1, 0.4)
end

local function winBattle()
  local enemy = shared.battleState.enemy
  local isFirstVictory = not gameState.defeatedEnemies[enemy.id]
  local reward = isFirstVictory and enemy.emeraldReward or math.floor(enemy.emeraldReward * 0.5)
  earnEmeralds(reward); gameState.defeatedEnemies[enemy.id] = true
  local message = "Victory! +" .. formatNumber(reward) .. " emeralds" .. (isFirstVictory and "" or " (rematch: half reward)")
  if enemy.dropsBoneMeal then
    local boneMealDropped = randomInteger(1, 3); gameState.boneMeal = gameState.boneMeal + boneMealDropped
    message = message .. "  +" .. boneMealDropped .. " bone meal"
  end
  shared.battleState.outcome, shared.battleState.outcomeMessage = "win", message
  if enemy.isFinalBoss and isFirstVictory then gameState.hasWon = true; screenState.showWinOverlay = true end
  playSoundEffect(660, 0.2, 0.4)
end

local function loseBattle()
  local lostEmeralds = math.floor(gameState.emeralds * 0.1)
  gameState.emeralds = gameState.emeralds - lostEmeralds
  shared.battleState.outcome, shared.battleState.outcomeMessage = "lose", "You died! Lost " .. lostEmeralds .. " emeralds."
  playSoundEffect(80, 0.5, 0.5)
end

local function battleAttack()
  if not shared.battleState or shared.battleState.outcome or shared.battleState.isBlocking then return end
  local enemy = shared.battleState.enemy
  local chargeSecondsNeeded = 0.625 * (shared.battleState.miningFatigueSeconds > 0 and 2.2 or 1)
  local chargeStrength = math.min(1, shared.battleState.attackChargeSeconds / chargeSecondsNeeded)
  local damage = getSwordDamage() * (0.2 + 0.8 * chargeStrength * chargeStrength)
  shared.battleState.attackChargeSeconds, shared.battleState.swingSeconds = 0, 0.25
  if enemy.dodgeChance and randomFraction() < enemy.dodgeChance then
    addBattleFloatingText(700, 280, "Teleported away!", {0.8, 0.4, 1}); playSoundEffect(500, 0.05, 0.3); return
  end
  damage = math.floor(damage * 10 + 0.5) / 10
  shared.battleState.enemyHealth, shared.battleState.hitFlashSeconds = shared.battleState.enemyHealth - damage, 0.12
  addBattleFloatingText(700 + randomInteger(-20, 20), 300, "-" .. damage .. (chargeStrength < 0.9 and " (weak!)" or ""), chargeStrength < 0.9 and COLORS.grey or COLORS.yellow)
  if enemy.fuseSeconds then shared.battleState.fuseSeconds = math.max(0, shared.battleState.fuseSeconds - 1.2) end
  playSoundEffect(chargeStrength >= 0.9 and 260 or 180, 0.05, 0.35)
  if shared.battleState.enemyHealth <= 0 then shared.battleState.enemyHealth = 0; winBattle() end
end

local function updateBattle(deltaSeconds)
  local enemy = shared.battleState.enemy
  shared.battleState.swingSeconds = math.max(0, shared.battleState.swingSeconds - deltaSeconds)
  shared.battleState.lungeSeconds = math.max(0, shared.battleState.lungeSeconds - deltaSeconds)
  shared.battleState.hitFlashSeconds = math.max(0, shared.battleState.hitFlashSeconds - deltaSeconds)
  shared.battleState.screenShakeSeconds = math.max(0, shared.battleState.screenShakeSeconds - deltaSeconds)
  for textIndex = #shared.battleState.floatingTexts, 1, -1 do
    local floatingText = shared.battleState.floatingTexts[textIndex]
    floatingText.secondsRemaining, floatingText.y = floatingText.secondsRemaining - deltaSeconds, floatingText.y - 30 * deltaSeconds
    if floatingText.secondsRemaining <= 0 then table.remove(shared.battleState.floatingTexts, textIndex) end
  end
  if shared.battleState.outcome then return end
  local mouseX, mouseY = mouse.getPosition()
  local area = uiState.blockHoldArea
  local isHoldingBlockButton = area and pointInRectangle(mouseX, mouseY, area.x, area.y, area.width, area.height) and mouse.isDown(1)
  shared.battleState.isBlocking = gameState.hasShield and (keyboard.isDown("lshift", "rshift") or mouse.isDown(2) or isHoldingBlockButton) or false
  shared.battleState.attackChargeSeconds = shared.battleState.attackChargeSeconds + deltaSeconds
  shared.battleState.secondsSinceHurt = shared.battleState.secondsSinceHurt + deltaSeconds
  if shared.battleState.miningFatigueSeconds > 0 then shared.battleState.miningFatigueSeconds = shared.battleState.miningFatigueSeconds - deltaSeconds end
  if shared.battleState.secondsSinceHurt > 4 then shared.battleState.playerHealth = math.min(getMaxPlayerHealth(), shared.battleState.playerHealth + 0.5 * deltaSeconds) end
  if shared.battleState.witherEffectSeconds > 0 then
    shared.battleState.witherEffectSeconds = shared.battleState.witherEffectSeconds - deltaSeconds
    shared.battleState.witherTickSeconds = shared.battleState.witherTickSeconds + deltaSeconds
    if shared.battleState.witherTickSeconds >= 1 then shared.battleState.witherTickSeconds = 0; hurtPlayer(1, true, "Wither ") end
  end
  if enemy.regenerationPerSecond then shared.battleState.enemyHealth = math.min(enemy.maxHealth, shared.battleState.enemyHealth + enemy.regenerationPerSecond * deltaSeconds) end
  if shared.battleState.endCrystalsAlive then
    local crystalCount = 0
    for _, isAlive in ipairs(shared.battleState.endCrystalsAlive) do if isAlive then crystalCount = crystalCount + 1 end end
    shared.battleState.enemyHealth = math.min(enemy.maxHealth, shared.battleState.enemyHealth + 2 * crystalCount * deltaSeconds)
  end
  if enemy.fuseSeconds then
    shared.battleState.fuseSeconds = shared.battleState.fuseSeconds + deltaSeconds
    if shared.battleState.fuseSeconds >= enemy.fuseSeconds then
      hurtPlayer(enemy.explosionDamage); shared.battleState.screenShakeSeconds = 0.6
      shared.battleState.outcome, shared.battleState.outcomeMessage = "retreat", "The Creeper exploded! Hit it more often to delay the fuse."
      if shared.battleState.playerHealth <= 0 then loseBattle() end
      return
    end
  else
    shared.battleState.enemyAttackTimer = shared.battleState.enemyAttackTimer + deltaSeconds
    if shared.battleState.enemyAttackTimer >= enemy.attackIntervalSeconds then
      shared.battleState.enemyAttackTimer, shared.battleState.lungeSeconds = 0, 0.25
      hurtPlayer(enemy.attackDamage, false, enemy.id == "warden" and "Warden " or nil)
      if enemy.appliesMiningFatigue then shared.battleState.miningFatigueSeconds = 8; addBattleFloatingText(230, 300, "Mining Fatigue!", {0.5, 0.8, 0.8}) end
      if enemy.appliesWitherEffect then shared.battleState.witherEffectSeconds = 5 end
    end
    if enemy.sonicBoomDamage then
      shared.battleState.sonicTimer = shared.battleState.sonicTimer + deltaSeconds
      if shared.battleState.sonicTimer >= 7 then
        shared.battleState.sonicTimer = 0; hurtPlayer(enemy.sonicBoomDamage, true, "Sonic Boom "); shared.battleState.screenShakeSeconds = 0.5
      end
    end
  end
  if shared.battleState.playerHealth <= 0 then shared.battleState.playerHealth = 0; loseBattle() end
end

local function useGoldenApple()
  if not shared.battleState or shared.battleState.outcome then return end
  if gameState.goldenApples > 0 and shared.battleState.playerHealth < getMaxPlayerHealth() then
    gameState.goldenApples = gameState.goldenApples - 1
    shared.battleState.playerHealth = math.min(getMaxPlayerHealth(), shared.battleState.playerHealth + 10)
    addBattleFloatingText(230, 330, "+10", COLORS.green); playSoundEffect(600, 0.1, 0.3)
  end
end

local function useHealingPotion()
  if not shared.battleState or shared.battleState.outcome then return end
  if gameState.healingPotions > 0 and shared.battleState.playerHealth < getMaxPlayerHealth() then
    gameState.healingPotions = gameState.healingPotions - 1
    shared.battleState.playerHealth = math.min(getMaxPlayerHealth(), shared.battleState.playerHealth + 20)
    addBattleFloatingText(230, 330, "+20", COLORS.green); playSoundEffect(700, 0.1, 0.3)
  end
end

local function leaveBattle() screenState.mode = "farm"; shared.battleState = nil end

return {startBattle = startBattle, addBattleFloatingText = addBattleFloatingText, hurtPlayer = hurtPlayer, winBattle = winBattle, loseBattle = loseBattle, battleAttack = battleAttack, updateBattle = updateBattle, useGoldenApple = useGoldenApple, useHealingPotion = useHealingPotion, leaveBattle = leaveBattle}
