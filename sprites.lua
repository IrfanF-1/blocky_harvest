-- Blocky character sprites (lists of colored rectangles) and the function that draws them.
local graphics = love.graphics

local PALETTE = {
  black = {0.08, 0.08, 0.1}, white = {1, 1, 1}, green = {0.36, 0.62, 0.36}, teal = {0.2, 0.55, 0.65},
  navy = {0.25, 0.25, 0.6}, bone = {0.86, 0.86, 0.8}, brown = {0.45, 0.3, 0.15}, grey = {0.5, 0.5, 0.52},
  darkGrey = {0.3, 0.3, 0.33}, red = {0.85, 0.1, 0.1}, purple = {0.75, 0.3, 0.95}, skin = {0.8, 0.62, 0.48},
  orange = {0.95, 0.55, 0.1}, cyan = {0.3, 0.9, 0.9}, creeperGreen = {0.3, 0.72, 0.3}, wardenBlue = {0.2, 0.35, 0.4},
  hair = {0.3, 0.2, 0.1}, shirt = {0.2, 0.6, 0.7}, villagerRobe = {0.45, 0.3, 0.2}, ironGrey = {0.72, 0.72, 0.7},
}

local function pixelBox(x, y, width, height, color) return {x = x, y = y, width = width, height = height, color = color} end

local function makeSprite(width, height, boxes) boxes.width, boxes.height = width, height; return boxes end

local SPRITES = {
  zombie = makeSprite(16, 24, {pixelBox(4,0,8,8,PALETTE.green), pixelBox(5,3,2,2,PALETTE.black), pixelBox(9,3,2,2,PALETTE.black), pixelBox(4,8,8,10,PALETTE.teal), pixelBox(0,8,4,9,PALETTE.green), pixelBox(12,8,4,9,PALETTE.green), pixelBox(4,18,4,6,PALETTE.navy), pixelBox(8,18,4,6,PALETTE.navy)}),
  skeleton = makeSprite(16, 24, {pixelBox(4,0,8,8,PALETTE.bone), pixelBox(5,3,2,2,PALETTE.black), pixelBox(9,3,2,2,PALETTE.black), pixelBox(6,8,4,10,PALETTE.bone), pixelBox(6,10,4,1,PALETTE.darkGrey), pixelBox(6,13,4,1,PALETTE.darkGrey), pixelBox(3,8,2,10,PALETTE.bone), pixelBox(11,8,2,10,PALETTE.bone), pixelBox(6,18,2,6,PALETTE.bone), pixelBox(8,18,2,6,PALETTE.bone), pixelBox(13,5,1,15,PALETTE.brown)}),
  spider = makeSprite(16, 12, {pixelBox(2,3,8,6,PALETTE.darkGrey), pixelBox(10,2,6,7,PALETTE.black), pixelBox(12,4,1,2,PALETTE.red), pixelBox(14,4,1,2,PALETTE.red), pixelBox(1,8,2,4,PALETTE.black), pixelBox(4,8,2,4,PALETTE.black), pixelBox(7,8,2,4,PALETTE.black), pixelBox(10,8,2,4,PALETTE.black)}),
  creeper = makeSprite(16, 24, {pixelBox(4,0,8,8,PALETTE.creeperGreen), pixelBox(5,2,2,2,PALETTE.black), pixelBox(9,2,2,2,PALETTE.black), pixelBox(7,4,2,3,PALETTE.black), pixelBox(6,5,1,2,PALETTE.black), pixelBox(9,5,1,2,PALETTE.black), pixelBox(5,8,6,10,PALETTE.creeperGreen), pixelBox(4,18,3,6,PALETTE.creeperGreen), pixelBox(9,18,3,6,PALETTE.creeperGreen)}),
  enderman = makeSprite(16, 34, {pixelBox(5,0,6,6,PALETTE.black), pixelBox(6,3,2,1,PALETTE.purple), pixelBox(9,3,2,1,PALETTE.purple), pixelBox(6,6,4,10,PALETTE.black), pixelBox(4,6,2,18,PALETTE.black), pixelBox(10,6,2,18,PALETTE.black), pixelBox(6,16,2,18,PALETTE.black), pixelBox(8,16,2,18,PALETTE.black)}),
  evoker = makeSprite(16, 26, {pixelBox(4,0,8,9,PALETTE.skin), pixelBox(5,4,2,1,PALETTE.cyan), pixelBox(9,4,2,1,PALETTE.cyan), pixelBox(7,5,2,3,{0.65,0.5,0.4}), pixelBox(3,9,10,17,PALETTE.grey), pixelBox(1,12,14,4,PALETTE.darkGrey)}),
  ravager = makeSprite(26, 22, {pixelBox(2,6,20,10,{0.45,0.4,0.38}), pixelBox(18,0,8,10,{0.38,0.34,0.32}), pixelBox(22,-3,2,4,PALETTE.bone), pixelBox(20,3,2,2,PALETTE.red), pixelBox(4,16,4,6,PALETTE.darkGrey), pixelBox(16,16,4,6,PALETTE.darkGrey)}),
  elder = makeSprite(18, 18, {pixelBox(2,2,14,14,PALETTE.teal), pixelBox(5,5,8,8,{0.25,0.6,0.55}), pixelBox(7,7,4,4,PALETTE.orange), pixelBox(8,8,2,2,PALETTE.black), pixelBox(0,6,2,2,PALETTE.teal), pixelBox(16,6,2,2,PALETTE.teal), pixelBox(8,0,2,2,PALETTE.teal), pixelBox(8,16,2,2,PALETTE.teal)}),
  wither = makeSprite(24, 30, {pixelBox(8,0,8,8,PALETTE.darkGrey), pixelBox(9,3,2,2,PALETTE.white), pixelBox(13,3,2,2,PALETTE.white), pixelBox(0,5,7,7,PALETTE.darkGrey), pixelBox(1,8,2,2,PALETTE.white), pixelBox(4,8,2,2,PALETTE.white), pixelBox(17,5,7,7,PALETTE.darkGrey), pixelBox(18,8,2,2,PALETTE.white), pixelBox(21,8,2,2,PALETTE.white), pixelBox(10,8,4,12,PALETTE.darkGrey), pixelBox(4,11,16,2,PALETTE.darkGrey), pixelBox(4,15,16,2,PALETTE.darkGrey), pixelBox(11,20,2,10,PALETTE.darkGrey)}),
  warden = makeSprite(22, 34, {pixelBox(5,0,12,9,PALETTE.wardenBlue), pixelBox(2,1,3,6,PALETTE.wardenBlue), pixelBox(17,1,3,6,PALETTE.wardenBlue), pixelBox(4,9,14,14,PALETTE.wardenBlue), pixelBox(9,13,4,6,PALETTE.cyan), pixelBox(0,9,4,20,PALETTE.wardenBlue), pixelBox(18,9,4,20,PALETTE.wardenBlue), pixelBox(5,23,5,11,PALETTE.wardenBlue), pixelBox(12,23,5,11,PALETTE.wardenBlue)}),
  dragon = makeSprite(40, 24, {pixelBox(10,8,20,8,PALETTE.black), pixelBox(30,6,8,7,PALETTE.black), pixelBox(36,8,2,2,PALETTE.purple), pixelBox(4,2,16,3,PALETTE.darkGrey), pixelBox(6,0,8,3,PALETTE.darkGrey), pixelBox(22,2,14,3,PALETTE.darkGrey), pixelBox(2,12,8,3,PALETTE.black), pixelBox(28,16,3,7,PALETTE.black), pixelBox(14,16,3,7,PALETTE.black)}),
  steve = makeSprite(16, 32, {pixelBox(4,0,8,8,PALETTE.skin), pixelBox(4,0,8,3,PALETTE.hair), pixelBox(5,4,2,1,PALETTE.white), pixelBox(9,4,2,1,PALETTE.white), pixelBox(4,8,8,12,PALETTE.shirt), pixelBox(0,8,4,12,PALETTE.skin), pixelBox(12,8,4,12,PALETTE.skin), pixelBox(4,20,4,12,PALETTE.navy), pixelBox(8,20,4,12,{0.2,0.2,0.5})}),
  pillager = makeSprite(16, 24, {pixelBox(4,0,8,10,{0.6,0.58,0.52}), pixelBox(5,4,2,2,PALETTE.black), pixelBox(9,4,2,2,PALETTE.black), pixelBox(7,6,2,4,{0.5,0.45,0.4}), pixelBox(4,10,8,10,{0.4,0.45,0.5}), pixelBox(0,10,4,8,{0.35,0.35,0.4}), pixelBox(12,10,4,8,{0.35,0.35,0.4}), pixelBox(4,20,4,4,PALETTE.darkGrey), pixelBox(8,20,4,4,PALETTE.darkGrey)}),
  villager = makeSprite(16, 24, {pixelBox(4,0,8,10,PALETTE.skin), pixelBox(4,3,8,1,PALETTE.brown), pixelBox(5,4,2,2,{0.2,0.6,0.3}), pixelBox(9,4,2,2,{0.2,0.6,0.3}), pixelBox(7,6,2,4,{0.65,0.47,0.38}), pixelBox(4,10,8,14,PALETTE.villagerRobe), pixelBox(2,13,12,4,{0.55,0.4,0.28}), pixelBox(5,22,6,2,PALETTE.brown)}),
  ironGolem = makeSprite(16, 20, {pixelBox(4,0,8,7,PALETTE.ironGrey), pixelBox(5,3,2,1,PALETTE.black), pixelBox(9,3,2,1,PALETTE.black), pixelBox(7,5,2,3,{0.7,0.5,0.4}), pixelBox(3,7,10,8,{0.7,0.7,0.68}), pixelBox(0,7,3,11,{0.65,0.65,0.62}), pixelBox(13,7,3,11,{0.65,0.65,0.62}), pixelBox(5,15,3,5,PALETTE.darkGrey), pixelBox(8,15,3,5,PALETTE.darkGrey), pixelBox(3,9,2,5,{0.3,0.6,0.3})}),
  ironGolemPunching = makeSprite(16, 20, {pixelBox(4,0,8,7,PALETTE.ironGrey), pixelBox(5,3,2,1,PALETTE.black), pixelBox(9,3,2,1,PALETTE.black), pixelBox(7,5,2,3,{0.7,0.5,0.4}), pixelBox(3,7,10,8,{0.7,0.7,0.68}), pixelBox(0,-2,3,11,{0.65,0.65,0.62}), pixelBox(13,-2,3,11,{0.65,0.65,0.62}), pixelBox(5,15,3,5,PALETTE.darkGrey), pixelBox(8,15,3,5,PALETTE.darkGrey), pixelBox(3,9,2,5,{0.3,0.6,0.3})}),
}

local TINT_HURT = {red = 1, green = 0.4, blue = 0.4, brightnessBoost = 0.25}

local TINT_WINDUP = {red = 1, green = 0.7, blue = 0.7, brightnessBoost = 0.1}

local TINT_FUSE_FLASH = {red = 1, green = 1, blue = 1, brightnessBoost = 0.5}

local function drawSprite(sprite, x, y, scale, tint, isMirrored)
  for _, box in ipairs(sprite) do
    local boxX = isMirrored and (sprite.width - box.x - box.width) or box.x
    local color = box.color
    if tint then
      graphics.setColor(math.min(1, color[1] * tint.red + tint.brightnessBoost),
                        math.min(1, color[2] * tint.green + tint.brightnessBoost),
                        math.min(1, color[3] * tint.blue + tint.brightnessBoost))
    else
      graphics.setColor(color)
    end
    graphics.rectangle("fill", x + boxX * scale, y + box.y * scale, box.width * scale, box.height * scale)
  end
end

return {PALETTE = PALETTE, pixelBox = pixelBox, makeSprite = makeSprite, SPRITES = SPRITES, TINT_HURT = TINT_HURT, TINT_WINDUP = TINT_WINDUP, TINT_FUSE_FLASH = TINT_FUSE_FLASH, drawSprite = drawSprite}
