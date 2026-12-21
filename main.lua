-- BLOCKY HARVEST TYCOON  (LÖVE 11.x)
-- Minecraft mechanics used (researched):
--  * Crops grow through 8 stages; hydrated farmland grows ~2x faster than dry.
--  * Crops stop growing in the dark unless a light source (torch) is near.
--  * Bone meal advances a crop 2-5 stages; skeletons drop bones -> bone meal.
--  * Bees pollinate: +1 growth stage per visit (like bone meal). Bees stay home in rain.
--  * Rain hydrates all farmland; thunderstorms strike with lightning (rods protect).
--  * Pillager raids; iron golems defend; fences slow raiders.
--  * Sword tiers wood/stone/iron/diamond/netherite = 4/5/6/7/8 damage, 1.6 attacks/s.
--  * Mobs: Zombie, Skeleton, Spider, Creeper (fuse), Enderman (teleports), Evoker, Ravager.
--  * Bosses: Elder Guardian 80HP (Mining Fatigue), Wither 300HP (Wither effect),
--    Ender Dragon 200HP (healed by end crystals), Warden 500HP (30 dmg, sonic boom).

local lgraphics, lmath, lkeyboard, lmouse = love.graphics, love.math, love.keyboard, love.mouse
local floor, min, max, abs, sin, cos, sqrt = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.sqrt
local function rnd(a, b) return lmath.random(a, b) end
local function rf() return lmath.random() end

local TILE, FX, FY, MAXC, MAXR = 48, 24, 64, 12, 8
local PX, PW, DAY = 640, 460, 150
local WHITE, RED, GREEN, YELLOW, GREY, EMERALD = {1,1,1}, {1,0.4,0.4}, {0.5,1,0.5}, {1,0.9,0.4}, {0.7,0.7,0.7}, {0.4,1,0.6}

---------------------------------------------------------------- DATA
local CROPS = {
  {id="wheat",   name="Wheat Seeds",    item="Wheat",    seed=2,  sell=4,   time=15, unlock=0,    col={0.90,0.78,0.30}},
  {id="carrot",  name="Carrots",        item="Carrot",   seed=4,  sell=9,   time=22, unlock=40,   col={0.95,0.50,0.10}},
  {id="potato",  name="Potatoes",       item="Potato",   seed=6,  sell=14,  time=30, unlock=120,  col={0.85,0.70,0.40}},
  {id="beet",    name="Beetroot Seeds", item="Beetroot", seed=10, sell=24,  time=40, unlock=300,  col={0.65,0.10,0.25}},
  {id="melon",   name="Melon Seeds",    item="Melon",    seed=20, sell=55,  time=55, unlock=800,  col={0.40,0.80,0.30}, gourd=true},
  {id="pumpkin", name="Pumpkin Seeds",  item="Pumpkin",  seed=30, sell=100, time=70, unlock=2000, col={0.95,0.55,0.10}, gourd=true},
}
-- id table to the corresponding crops info
local CROPBY = {}
for _, c in ipairs(CROPS) do CROPBY[c.id] = c end

local SWORDS = {
  {name="Wooden Sword",   damage=4, unlock=0},
  {name="Stone Sword",    damage=5, unlock=120},
  {name="Iron Sword",     damage=6, unlock=500},
  {name="Diamond Sword",  damage=7, unlock=2200},
  {name="Netherite Sword",damage=8, unlock=9000}
}

local SWORDCOL = {
  {0.55,0.38,0.2},
  {0.55,0.55,0.55},
  {0.85,0.85,0.85},
  {0.3,0.95,0.95},
  {0.2,0.18,0.22}
}

local ARMORS = {
  {"No Armor",0,0},
  {"Leather Armor",0.20,150},
  {"Iron Armor",0.40,650},
  {"Diamond Armor",0.60,2800},
  {"Netherite Armor",0.70,11000}
}

local ARMORCOL = {
  {0,0,0},
  {0.55,0.35,0.2},
  {0.85,0.85,0.85},
  {0.3,0.9,0.9},
  {0.22,0.2,0.25}
}

local ENEMIES = {
  {id="zombie",  name="Zombie",         hp=20,  dmg=3,  rate=1.6, reward=15,    sc=6},
  {id="skeleton",name="Skeleton",       hp=20,  dmg=3,  rate=1.8, reward=25,    sc=6, drop="bone"},
  {id="spider",  name="Spider",         hp=16,  dmg=2,  rate=0.9, reward=30,    sc=8},
  {id="creeper", name="Creeper",        hp=20,  dmg=0,  rate=99,  reward=50,    sc=6, fuse=3.5, boom=16},
  {id="enderman",name="Enderman",       hp=40,  dmg=7,  rate=2.4, reward=120,   sc=5, dodge=0.3},
  {id="evoker",  name="Evoker",         hp=24,  dmg=6,  rate=2.5, reward=150,   sc=6},
  {id="ravager", name="Ravager",        hp=100, dmg=12, rate=2.8, reward=400,   sc=7},
  {id="elder",   name="Elder Guardian", hp=80,  dmg=8,  rate=2.2, reward=1000,  sc=8, boss=true, fatigue=true, float=200},
  {id="wither",  name="The Wither",     hp=300, dmg=6,  rate=2.0, reward=3500,  sc=8, boss=true, wither=true, regen=1, float=170},
  {id="dragon",  name="Ender Dragon",   hp=200, dmg=12, rate=2.2, reward=12000, sc=8, boss=true, crystals=true, float=150, final=true},
  {id="warden",  name="The Warden",     hp=500, dmg=30, rate=4.0, reward=25000, sc=7, boss=true, sonic=10},
}

local K = {
  black={0.08,0.08,0.1}, 
  white={1,1,1}, 
  green={0.36,0.62,0.36}, 
  teal={0.2,0.55,0.65}, 
  navy={0.25,0.25,0.6},
  bone={0.86,0.86,0.8}, 
  brown={0.45,0.3,0.15}, 
  grey={0.5,0.5,0.52}, 
  dgr={0.3,0.3,0.33}, 
  red={0.85,0.1,0.1},
  purple={0.75,0.3,0.95}, 
  skin={0.8,0.62,0.48}, 
  org={0.95,0.55,0.1}, 
  cy={0.3,0.9,0.9}, 
  cg={0.3,0.72,0.3}, 
  wd={0.2,0.35,0.4},
  hair={0.3,0.2,0.1}, 
  shirt={0.2,0.6,0.7}}
-- sprite = {w,h, {x,y,w,h,color}...} in sprite pixels
local SPRITES = {
  zombie={w=16,h=24,{4,0,8,8,K.green},{5,3,2,2,K.black},{9,3,2,2,K.black},{4,8,8,10,K.teal},{0,8,4,9,K.green},{12,8,4,9,K.green},{4,18,4,6,K.navy},{8,18,4,6,K.navy}},
  skeleton={w=16,h=24,{4,0,8,8,K.bone},{5,3,2,2,K.black},{9,3,2,2,K.black},{6,8,4,10,K.bone},{6,10,4,1,K.dgr},{6,13,4,1,K.dgr},{3,8,2,10,K.bone},{11,8,2,10,K.bone},{6,18,2,6,K.bone},{8,18,2,6,K.bone},{13,5,1,15,K.brown}},
  spider={w=16,h=12,{2,3,8,6,K.dgr},{10,2,6,7,K.black},{12,4,1,2,K.red},{14,4,1,2,K.red},{1,8,2,4,K.black},{4,8,2,4,K.black},{7,8,2,4,K.black},{10,8,2,4,K.black}},
  creeper={w=16,h=24,{4,0,8,8,K.cg},{5,2,2,2,K.black},{9,2,2,2,K.black},{7,4,2,3,K.black},{6,5,1,2,K.black},{9,5,1,2,K.black},{5,8,6,10,K.cg},{4,18,3,6,K.cg},{9,18,3,6,K.cg}},
  enderman={w=16,h=34,{5,0,6,6,K.black},{6,3,2,1,K.purple},{9,3,2,1,K.purple},{6,6,4,10,K.black},{4,6,2,18,K.black},{10,6,2,18,K.black},{6,16,2,18,K.black},{8,16,2,18,K.black}},
  evoker={w=16,h=26,{4,0,8,9,K.skin},{5,4,2,1,K.cy},{9,4,2,1,K.cy},{7,5,2,3,{0.65,0.5,0.4}},{3,9,10,17,K.grey},{1,12,14,4,K.dgr}},
  ravager={w=26,h=22,{2,6,20,10,{0.45,0.4,0.38}},{18,0,8,10,{0.38,0.34,0.32}},{22,-3,2,4,K.bone},{20,3,2,2,K.red},{4,16,4,6,K.dgr},{16,16,4,6,K.dgr}},
  elder={w=18,h=18,{2,2,14,14,K.teal},{5,5,8,8,{0.25,0.6,0.55}},{7,7,4,4,K.org},{8,8,2,2,K.black},{0,6,2,2,K.teal},{16,6,2,2,K.teal},{8,0,2,2,K.teal},{8,16,2,2,K.teal}},
  wither={w=24,h=30,{8,0,8,8,K.dgr},{9,3,2,2,K.white},{13,3,2,2,K.white},{0,5,7,7,K.dgr},{1,8,2,2,K.white},{4,8,2,2,K.white},{17,5,7,7,K.dgr},{18,8,2,2,K.white},{21,8,2,2,K.white},{10,8,4,12,K.dgr},{4,11,16,2,K.dgr},{4,15,16,2,K.dgr},{11,20,2,10,K.dgr}},
  warden={w=22,h=34,{5,0,12,9,K.wd},{2,1,3,6,K.wd},{17,1,3,6,K.wd},{4,9,14,14,K.wd},{9,13,4,6,K.cy},{0,9,4,20,K.wd},{18,9,4,20,K.wd},{5,23,5,11,K.wd},{12,23,5,11,K.wd}},
  dragon={w=40,h=24,{10,8,20,8,K.black},{30,6,8,7,K.black},{36,8,2,2,K.purple},{4,2,16,3,K.dgr},{6,0,8,3,K.dgr},{22,2,14,3,K.dgr},{2,12,8,3,K.black},{28,16,3,7,K.black},{14,16,3,7,K.black}},
  steve={w=16,h=32,{4,0,8,8,K.skin},{4,0,8,3,K.hair},{5,4,2,1,K.white},{9,4,2,1,K.white},{4,8,8,12,K.shirt},{0,8,4,12,K.skin},{12,8,4,12,K.skin},{4,20,4,12,K.navy},{8,20,4,12,{0.2,0.2,0.5}}},
  pillager={w=16,h=24,{4,0,8,10,{0.6,0.58,0.52}},{5,4,2,2,K.black},{9,4,2,2,K.black},{7,6,2,4,{0.5,0.45,0.4}},{4,10,8,10,{0.4,0.45,0.5}},{0,10,4,8,{0.35,0.35,0.4}},{12,10,4,8,{0.35,0.35,0.4}},{4,20,4,4,K.dgr},{8,20,4,4,K.dgr}},
  golem={w=16,h=20,{4,0,8,7,{0.75,0.75,0.72}},{5,3,2,1,K.black},{9,3,2,1,K.black},{7,5,2,3,{0.7,0.5,0.4}},{3,7,10,8,{0.7,0.7,0.68}},{0,7,3,11,{0.65,0.65,0.62}},{13,7,3,11,{0.65,0.65,0.62}},{5,15,3,5,K.dgr},{8,15,3,5,K.dgr},{3,9,2,5,{0.3,0.6,0.3}}},
}

local function drawSpr(sp, x, y, s, tint, flip)
  for i = 1, #sp do
    local r = sp[i]
    local rx = flip and (sp.w - r[1] - r[3]) or r[1]
    local c = r[5]
    if tint then lgraphics.setColor(min(1, c[1]*tint[1]+tint[4]), min(1, c[2]*tint[2]+tint[4]), min(1, c[3]*tint[3]+tint[4])) else lgraphics.setColor(c) end
    lgraphics.rectangle("fill", x + rx*s, y + r[2]*s, r[3]*s, r[4]*s)
  end
end

---------------------------------------------------------------- STATE
local S, W, B, T
local F = {}
local ui = {btns = {}, hold = nil}

local function newState()
  local s = {em=20, tab=1, sel="wheat", seeds={wheat=8}, produce={}, unlocked={wheat=true},
    cols=5, rows=4, grid={}, up={fortune=0,bees=0,farmer=0,fence=0,golem=0,rod=0},
    sword=1, sharp=0, armor=1, shield=false, apples=0, potions=0, bone=0,
    beaten={}, won=false, clock=0, earned=0, kills=0}
  for y = 1, MAXR do s.grid[y] = {} end
  return s
end
local function fixState(s)
  s.seeds, s.produce, s.unlocked, s.beaten = s.seeds or {}, s.produce or {}, s.unlocked or {wheat=true}, s.beaten or {}
  for _, c in ipairs(CROPS) do s.seeds[c.id] = s.seeds[c.id] or 0; s.produce[c.id] = s.produce[c.id] or 0 end
  s.up = s.up or {}
  for _, k in ipairs({"fortune","bees","farmer","fence","golem","rod"}) do s.up[k] = s.up[k] or 0 end
  s.grid = s.grid or {}
  for y = 1, MAXR do s.grid[y] = s.grid[y] or {} end
  return s
end

local function ser(v)
  local t = type(v)
  if t == "number" then return string.format("%.14g", v)
  elseif t == "boolean" then return tostring(v)
  elseif t == "string" then return string.format("%q", v)
  elseif t == "table" then
    local o = {}
    for k, x in pairs(v) do
      local ks = type(k) == "number" and ("[" .. string.format("%.14g", k) .. "]") or ("[" .. string.format("%q", k) .. "]")
      o[#o+1] = ks .. "=" .. ser(x)
    end
    return "{" .. table.concat(o, ",") .. "}"
  end
  return "nil"
end
local function saveGame() pcall(love.filesystem.write, "save.lua", "return " .. ser(S)) end
local function loadGame()
  if love.filesystem.getInfo("save.lua") then
    local ok, chunk = pcall(love.filesystem.load, "save.lua")
    if ok and chunk then
      local ok2, data = pcall(chunk)
      if ok2 and type(data) == "table" then
        local base = newState()
        for k, v in pairs(data) do base[k] = v end
        return fixState(base)
      end
    end
  end
  return fixState(newState())
end

local function newWorld()
  return {weather="clear", wt=rnd(60,120), nextBee=rnd(40,80), nextRaid=rnd(100,160), nextTrader=rnd(160,260),
    pill={}, bees={}, parts={}, floats={}, log={}, trade=0, farmT=0, golemT=0, bolt=nil, strike=8, time=0,
    shake=0, banner=nil, bannerT=0, autosave=20, raid=false, clickCd=0, lines={}}
end

---------------------------------------------------------------- HELPERS
local function cell(x, y) return S.grid[y] and S.grid[y][x] end
local function say(msg, col) table.insert(W.log, 1, {msg, col or WHITE}); if #W.log > 7 then table.remove(W.log) end end
local function float(x, y, s, col) W.floats[#W.floats+1] = {x=x, y=y, s=s, col=col or WHITE, t=1.3} end
local function burst(x, y, n, col) for i = 1, n do W.parts[#W.parts+1] = {x=x, y=y, vx=(rf()-0.5)*90, vy=-rf()*80-10, t=0.5+rf()*0.5, col=col} end end
local function cpos(x, y) return FX + (x-1)*TILE + TILE/2, FY + (y-1)*TILE + TILE/2 end
local function swordDmg() return SWORDS[S.sword][2] + S.sharp * 0.8 end
local function daylight()
  local t = S.clock % DAY
  if t < 90 then return 1 elseif t < 105 then return 1 - (t-90)/15 elseif t < 135 then return 0 else return (t-135)/15 end
end
local function phaseName() local d = daylight(); local t = S.clock % DAY
  if d >= 1 then return "Day" elseif d <= 0 then return "Night" elseif t < 120 then return "Dusk" else return "Dawn" end end
local function priceOf(id) return CROPBY[id].sell * (W.trade > 0 and 1.5 or 1) end
local function spend(n) if S.em >= n then S.em = S.em - n; return true end; return false end
local function fmt(n) n = floor(n); local s = tostring(n); return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end

-- sound: tiny procedural blips
local sfxCache = {}
local function sfx(freq, dur, vol)
  local key = freq .. "_" .. dur
  if not sfxCache[key] then
    local rate = 22050; local n = floor(rate * dur)
    local sd = love.sound.newSoundData(n, rate, 16, 1)
    for i = 0, n-1 do
      local env = 1 - i/n
      sd:setSample(i, ((floor(i * freq / rate * 2) % 2 == 0) and 1 or -1) * 0.25 * env)
    end
    sfxCache[key] = sd
  end
  local src = love.audio.newSource(sfxCache[key], "static"); src:setVolume(vol or 0.4); src:play()
end

---------------------------------------------------------------- FARM ACTIONS
local function harvest(c)
  local def = CROPBY[c.crop]
  local n = 1 + (rf() < 0.4 and 1 or 0) + S.up.fortune
  local sd = 1 + (rf() < 0.5 and 1 or 0)
  S.produce[c.crop] = S.produce[c.crop] + n
  S.seeds[c.crop] = S.seeds[c.crop] + sd
  if S.seeds[c.crop] > 0 then S.seeds[c.crop] = S.seeds[c.crop] - 1; c.p = 0 else c.crop = nil; c.p = 0 end
  return def, n, sd
end
local function harvestAt(x, y)
  local c = cell(x, y)
  if c and c.crop and c.p >= 1 then
    local def, n, sd = harvest(c)
    local px, py = cpos(x, y)
    float(px, py - 10, "+" .. n .. " " .. def.item .. "  +" .. sd .. " seed", GREEN); burst(px, py, 6, def.col); sfx(520, 0.06, 0.25)
    return true
  end
end
local function harvestAll() local n = 0
  for y = 1, S.rows do for x = 1, S.cols do if harvestAt(x, y) then n = n + 1 end end end
  if n == 0 then say("Nothing is ripe yet.", GREY) end
end
local function sellAll(id) local n = S.produce[id]
  if n > 0 then local g = floor(n * priceOf(id)); S.em = S.em + g; S.earned = S.earned + g; S.produce[id] = 0
    say("Sold " .. n .. " " .. CROPBY[id].item .. " for " .. g .. " emeralds", EMERALD); sfx(880, 0.08, 0.3) end
end
local function sellEverything() for _, c in ipairs(CROPS) do sellAll(c.id) end end

local function farmAction(x, y, drag)
  local c = cell(x, y)
  local px, py = cpos(x, y)
  if S.tool == 1 then
    if c and c.crop then harvestAt(x, y)
    elseif c and (c.t == "water" or c.t == "torch") then -- occupied
    elseif S.seeds[S.sel] > 0 then
      S.seeds[S.sel] = S.seeds[S.sel] - 1
      S.grid[y][x] = {t="farm", crop=S.sel, p=0}; burst(px, py, 4, {0.4,0.25,0.1}); sfx(300, 0.04, 0.2)
    elseif not drag then say("Out of " .. CROPBY[S.sel].name .. "! Buy more in the Market.", RED) end
  elseif drag then return
  elseif S.tool == 2 then
    if c and c.t == "water" then S.grid[y][x] = nil; S.em = S.em + 7; float(px, py, "+7", EMERALD)
    elseif c and c.crop then say("Clear the crop first.", RED)
    elseif spend(15) then S.grid[y][x] = {t="water"}; burst(px, py, 8, {0.3,0.5,1}); sfx(200, 0.1, 0.3)
    else say("A water bucket costs 15 emeralds.", RED) end
  elseif S.tool == 3 then
    if c and c.t == "torch" then S.grid[y][x] = nil
    elseif c and c.crop then say("Clear the crop first.", RED)
    elseif spend(5) then S.grid[y][x] = {t="torch"}; burst(px, py, 6, YELLOW)
    else say("A torch costs 5 emeralds.", RED) end
  elseif S.tool == 4 then
    if c and c.crop and c.p < 1 then
      if S.bone > 0 then S.bone = S.bone - 1; c.p = min(1, c.p + rnd(2, 5)/8); burst(px, py, 10, {0.5,1,0.5}); sfx(700, 0.06, 0.25)
      else say("No bone meal. Defeat skeletons or buy some!", RED) end
    end
  end
end

local function tileAt(mx, my)
  local x, y = floor((mx - FX)/TILE) + 1, floor((my - FY)/TILE) + 1
  if x >= 1 and x <= S.cols and y >= 1 and y <= S.rows then return x, y end
end

---------------------------------------------------------------- EVENTS
local function killPillager(i)
  local p = W.pill[i]; table.remove(W.pill, i)
  local r = p.cap and 15 or 8
  S.em = S.em + r; S.kills = S.kills + 1; float(p.x, p.y - 20, "+" .. r .. " emeralds", EMERALD); burst(p.x, p.y, 12, {0.6,0.6,0.6}); sfx(150, 0.1, 0.3)
  if #W.pill == 0 and W.raid then W.raid = false; S.em = S.em + 40; say("Raid repelled! Bonus +40 emeralds.", GREEN) end
end
local function startRaid()
  local n = min(10, 2 + floor(S.cols * S.rows / 14) + rnd(0, 1))
  W.banner, W.bannerT, W.raid = "PILLAGER RAID!", 3.5, true
  say("Pillagers are raiding your farm! Click them or build golems.", RED)
  for i = 1, n do
    local left = rnd(0, 1) == 0
    local px = left and (FX - 30 - rnd(0, 40)) or (FX + S.cols*TILE + 30 + rnd(0, 40))
    local cap = (i == 1)
    W.pill[#W.pill+1] = {x=px, y=FY + rnd(0, S.rows*TILE), hp=cap and 32 or 24, max=cap and 32 or 24, atk=0, flash=0, cap=cap}
  end
end
local function startBees()
  local cells = {}
  for y = 1, S.rows do for x = 1, S.cols do local c = cell(x, y); if c and c.crop and c.p < 1 then cells[#cells+1] = {x, y} end end end
  if #cells == 0 then return end
  local n = 2 + S.up.bees
  for i = 1, n do
    local tg = {}
    for k = 1, 3 do tg[k] = cells[rnd(1, #cells)] end
    W.bees[#W.bees+1] = {x=FX + rnd(0, S.cols*TILE), y=FY - 30, tg=tg, i=1, ph=rf()*6}
  end
  say("Bees are buzzing over your crops!", YELLOW)
end
local function updateEvents(dt)
  W.time = W.time + dt; S.clock = S.clock + dt
  W.wt = W.wt - dt
  if W.wt <= 0 then
    if W.weather ~= "clear" then W.weather = "clear"; W.wt = rnd(70, 150); say("The skies clear up.", GREY)
    elseif rf() < 0.7 then W.weather = "rain"; W.wt = rnd(40, 80); say("It starts to rain: crops grow 20% slower, bees stay home.", {0.5,0.6,1})
    else W.weather = "thunder"; W.wt = rnd(30, 60); say("A thunderstorm! Growth -40%. Get a lightning rod!", {0.7,0.6,1}) end
  end
  if W.weather == "thunder" then
    W.strike = W.strike - dt
    if W.strike <= 0 then W.strike = rnd(6, 12)
      local x, y = rnd(1, S.cols), rnd(1, S.rows); local px, py = cpos(x, y)
      W.bolt = {x=px, y=py, t=0.25}; W.shake = 0.3; sfx(90, 0.3, 0.5)
      if S.up.rod > 0 then say("Your lightning rod absorbed the strike!", GREEN)
      else local c = cell(x, y); if c and c.crop then c.crop = nil; c.p = 0; say("Lightning burned a crop!", RED); burst(px, py, 14, {1,0.6,0.1}) end end
    end
  end
  W.nextBee = W.nextBee - dt
  if W.nextBee <= 0 then
    W.nextBee = rnd(70, 120) / (1 + 0.6 * S.up.bees)
    if W.weather == "clear" and daylight() > 0.5 then startBees() else W.nextBee = 15 end
  end
  if T.mode ~= "battle" then W.nextRaid = W.nextRaid - dt
    if W.nextRaid <= 0 then W.nextRaid = rnd(110, 190); startRaid() end end
  W.nextTrader = W.nextTrader - dt
  if W.nextTrader <= 0 then W.nextTrader = rnd(180, 300); W.trade = 30; say("A Wandering Trader arrived! Crops sell for +50% for 30s.", EMERALD) end
  if W.trade > 0 then W.trade = W.trade - dt end
  if W.bannerT > 0 then W.bannerT = W.bannerT - dt end
  W.shake = max(0, W.shake - dt)
  if W.bolt then W.bolt.t = W.bolt.t - dt; if W.bolt.t <= 0 then W.bolt = nil end end
end

local function updateFarm(dt)
  local ws, ts = {}, {}
  for y = 1, S.rows do for x = 1, S.cols do local c = cell(x, y)
    if c and c.t == "water" then ws[#ws+1] = {x, y} elseif c and c.t == "torch" then ts[#ts+1] = {x, y} end end end
  local dl = daylight()
  for y = 1, S.rows do for x = 1, S.cols do
    local c = cell(x, y)
    if c and c.t == "farm" then
      local hyd = W.weather ~= "clear"
      if not hyd then for _, w in ipairs(ws) do if max(abs(w[1]-x), abs(w[2]-y)) <= 3 then hyd = true; break end end end
      local lit = dl >= 0.4
      if not lit then for _, t in ipairs(ts) do if max(abs(t[1]-x), abs(t[2]-y)) <= 3 then lit = true; break end end end
      c.hyd = hyd
      if c.crop and c.p < 1 then
        local r, why = 1, {}
        if not hyd then r = r * 0.5; why[#why+1] = "dry soil x0.5" end
        if W.weather == "rain" then r = r * 0.8; why[#why+1] = "rain x0.8" elseif W.weather == "thunder" then r = r * 0.6; why[#why+1] = "storm x0.6" end
        if not lit then r = 0; why[#why+1] = "too dark (place a torch)" end
        c.r, c.why = r, table.concat(why, ", ")
        c.p = min(1, c.p + dt * r / CROPBY[c.crop].time)
      end
    end
  end end
  -- villager farmers
  W.farmT = W.farmT + dt
  if S.up.farmer > 0 and W.farmT >= 3 then W.farmT = 0
    local left = S.up.farmer
    for y = 1, S.rows do for x = 1, S.cols do if left > 0 and harvestAt(x, y) then left = left - 1 end end end
  end
  -- pillagers
  local fence = S.up.fence
  for i = #W.pill, 1, -1 do
    local p = W.pill[i]; p.flash = max(0, p.flash - dt)
    local tc = p.tx and cell(p.tx, p.ty)
    if not p.leave and not (tc and tc.crop) then
      local cs = {}
      for y = 1, S.rows do for x = 1, S.cols do local c = cell(x, y); if c and c.crop then cs[#cs+1] = {x, y} end end end
      if #cs == 0 then p.leave = true else local t = cs[rnd(1, #cs)]; p.tx, p.ty = t[1], t[2] end
    end
    local gx, gy
    if p.leave then gx, gy = -80, p.y else gx, gy = cpos(p.tx, p.ty) end
    local dx, dy = gx - p.x, gy - p.y; local d = sqrt(dx*dx + dy*dy)
    if d > 6 then local sp = 45 * (1 - 0.18 * fence) * dt; p.x, p.y = p.x + dx/d*sp, p.y + dy/d*sp
    elseif p.leave then table.remove(W.pill, i); if #W.pill == 0 then W.raid = false end
    else
      p.atk = p.atk + dt
      if p.atk >= 2.5 * (1 + 0.35 * fence) then
        p.atk = 0; local c = cell(p.tx, p.ty); c.crop = nil; c.p = 0; p.tx = nil
        burst(gx, gy, 10, {0.5,0.3,0.1}); say("A pillager trampled a crop!", RED); sfx(120, 0.1, 0.3)
      end
    end
  end
  -- iron golems
  W.lines = {}
  if S.up.golem > 0 and #W.pill > 0 then
    W.golemT = W.golemT + dt
    if W.golemT >= 3.0 then W.golemT = 0
      for g = 1, S.up.golem do
        if #W.pill > 0 then
          local gx = FX + 10 + (g-1) * 40; local gy = FY + S.rows*TILE + 10
          local bi, bd = 1, 1e9
          for i, p in ipairs(W.pill) do local d = (p.x-gx)^2 + (p.y-gy)^2; if d < bd then bi, bd = i, d end end
          local p = W.pill[bi]; p.hp = p.hp - 14; p.flash = 0.2; W.lines[#W.lines+1] = {gx, gy, p.x, p.y, 0.25}
          float(p.x, p.y - 24, "-14", RED)
          if p.hp <= 0 then killPillager(bi) end
        end
      end
    end
  end
  -- bees
  for i = #W.bees, 1, -1 do
    local b = W.bees[i]; local tg = b.tg[b.i]; local gx, gy
    if tg then gx, gy = cpos(tg[1], tg[2]); gy = gy - 14 else gx, gy = FX + S.cols*TILE + 100, FY - 60 end
    local dx, dy = gx - b.x, gy - b.y; local d = sqrt(dx*dx + dy*dy)
    if d > 4 then local sp = 90 * dt; b.x, b.y = b.x + dx/d*sp, b.y + dy/d*sp + sin(W.time*12+b.ph)*0.6
    elseif tg then
      local c = cell(tg[1], tg[2])
      if c and c.crop and c.p < 1 then c.p = min(1, c.p + 0.125); burst(b.x, b.y + 12, 6, {0.5,1,0.4}) end
      b.i = b.i + 1
    else table.remove(W.bees, i) end
  end
  -- particles / floats
  for i = #W.parts, 1, -1 do local p = W.parts[i]; p.t = p.t - dt; p.x = p.x + p.vx*dt; p.y = p.y + p.vy*dt; p.vy = p.vy + 200*dt
    if p.t <= 0 then table.remove(W.parts, i) end end
  for i = #W.floats, 1, -1 do local f = W.floats[i]; f.t = f.t - dt; f.y = f.y - 25*dt; if f.t <= 0 then table.remove(W.floats, i) end end
end

---------------------------------------------------------------- BATTLE
local function startBattle(e)
  B = {e=e, hp=e.hp, php=20, cd=1, et=0, fuseT=0, fatigue=0, witherT=0, sonicT=0, hurtT=0, shake=0, fl={}, swing=0, lunge=0,
       flash=0, over=nil, blocking=false, crystals=e.crystals and {true,true,true,true} or nil}
  T.mode = "battle"
end
local function bfloat(x, y, s, col) B.fl[#B.fl+1] = {x=x, y=y, s=s, col=col or WHITE, t=1.1} end
local function hurtPlayer(d, pierce, label)
  if not pierce then d = d * (1 - ARMORS[S.armor][2]) end
  local blocked = false
  if B.blocking and not pierce then d = d * 0.2; blocked = true end
  d = floor(d * 10 + 0.5) / 10
  B.php = B.php - d; B.hurtT = 0; B.shake = 0.25; B.flash = 0.15
  bfloat(230, 330, (blocked and "Blocked " or (label or "")) .. "-" .. d, RED); sfx(blocked and 400 or 110, 0.1, 0.4)
end
local function winBattle()
  local e = B.e; local first = not S.beaten[e.id]
  local r = first and e.reward or floor(e.reward * 0.5)
  S.em = S.em + r; S.earned = S.earned + r; S.beaten[e.id] = true
  local msg = "Victory! +" .. r .. " emeralds" .. (first and "" or " (rematch: half reward)")
  if e.drop == "bone" then local n = rnd(1, 3); S.bone = S.bone + n; msg = msg .. "  +" .. n .. " bone meal" end
  B.over, B.msg = "win", msg
  if e.final and first then S.won = true; T.showWin = true end
  sfx(660, 0.2, 0.4)
end
local function loseBattle()
  local lost = floor(S.em * 0.1); S.em = S.em - lost
  B.over, B.msg = "lose", "You died! Lost " .. lost .. " emeralds."; sfx(80, 0.5, 0.5)
end
local function battleAttack()
  if B.over or B.blocking then return end
  local e = B.e
  local cdMax = 0.625 * (B.fatigue > 0 and 2.2 or 1)
  local strength = min(1, B.cd / cdMax)
  local dmg = swordDmg() * (0.2 + 0.8 * strength * strength)
  B.cd = 0; B.swing = 0.25
  if e.dodge and rf() < e.dodge then bfloat(700, 280, "Teleported away!", {0.8,0.4,1}); sfx(500, 0.05, 0.3); return end
  dmg = floor(dmg * 10 + 0.5) / 10
  B.hp = B.hp - dmg; B.flash = 0.12
  bfloat(700 + rnd(-20, 20), 300, "-" .. dmg .. (strength < 0.9 and " (weak!)" or ""), strength < 0.9 and GREY or YELLOW)
  if e.fuse then B.fuseT = max(0, B.fuseT - 1.2) end
  sfx(strength >= 0.9 and 260 or 180, 0.05, 0.35)
  if B.hp <= 0 then B.hp = 0; winBattle() end
end
local function updateBattle(dt)
  local e = B.e
  B.swing = max(0, B.swing - dt); B.lunge = max(0, B.lunge - dt); B.flash = max(0, B.flash - dt); B.shake = max(0, B.shake - dt)
  for i = #B.fl, 1, -1 do local f = B.fl[i]; f.t = f.t - dt; f.y = f.y - 30*dt; if f.t <= 0 then table.remove(B.fl, i) end end
  if B.over then return end
  local mx, my = lmouse.getPosition()
  local held = ui.hold and mx >= ui.hold.x and mx <= ui.hold.x+ui.hold.w and my >= ui.hold.y and my <= ui.hold.y+ui.hold.h and lmouse.isDown(1)
  B.blocking = S.shield and (lkeyboard.isDown("lshift", "rshift") or lmouse.isDown(2) or held) or false
  B.cd = B.cd + dt; B.hurtT = B.hurtT + dt
  if B.fatigue > 0 then B.fatigue = B.fatigue - dt end
  if B.hurtT > 4 then B.php = min(20, B.php + 0.5 * dt) end
  if B.witherT > 0 then B.witherT = B.witherT - dt; B.witherTick = (B.witherTick or 0) + dt
    if B.witherTick >= 1 then B.witherTick = 0; hurtPlayer(1, true, "Wither ") end end
  if e.regen then B.hp = min(e.hp, B.hp + e.regen * dt) end
  if B.crystals then local n = 0; for _, a in ipairs(B.crystals) do if a then n = n + 1 end end
    B.hp = min(e.hp, B.hp + 2 * n * dt) end
  if e.fuse then
    B.fuseT = B.fuseT + dt
    if B.fuseT >= e.fuse then
      hurtPlayer(e.boom); B.shake = 0.6
      B.over, B.msg = "flee", "The Creeper exploded! Hit it more often to delay the fuse."
      if B.php <= 0 then loseBattle() end
      return
    end
  else
    B.et = B.et + dt
    if B.et >= e.rate then
      B.et = 0; B.lunge = 0.25
      if e.id == "warden" then hurtPlayer(e.dmg, false, "Warden ") else hurtPlayer(e.dmg) end
      if e.fatigue then B.fatigue = 8; bfloat(230, 300, "Mining Fatigue!", {0.5,0.8,0.8}) end
      if e.wither then B.witherT = 5 end
    end
    if e.sonic then B.sonicT = B.sonicT + dt
      if B.sonicT >= 7 then B.sonicT = 0; hurtPlayer(e.sonic, true, "Sonic Boom "); B.shake = 0.5 end end
  end
  if B.php <= 0 then B.php = 0; loseBattle() end
end
local function useApple() if B.over then return end
  if S.apples > 0 and B.php < 20 then S.apples = S.apples - 1; B.php = min(20, B.php + 10); bfloat(230, 330, "+10", GREEN); sfx(600, 0.1, 0.3) end end
local function usePotion() if B.over then return end
  if S.potions > 0 and B.php < 20 then S.potions = S.potions - 1; B.php = min(20, B.php + 20); bfloat(230, 330, "+20", GREEN); sfx(700, 0.1, 0.3) end end

---------------------------------------------------------------- UI WIDGETS
local function txt(s, x, y, col, font, w, align)
  lgraphics.setFont(font or F.s)
  lgraphics.setColor(0, 0, 0, 0.6)
  if w then lgraphics.printf(s, x+1, y+1, w, align or "left") else lgraphics.print(s, x+1, y+1) end
  lgraphics.setColor(col or WHITE)
  if w then lgraphics.printf(s, x, y, w, align or "left") else lgraphics.print(s, x, y) end
end
local function button(label, x, y, w, h, fn, enabled, active)
  enabled = enabled ~= false
  local mx, my = lmouse.getPosition()
  local hov = enabled and mx >= x and mx <= x+w and my >= y and my <= y+h
  lgraphics.setColor(0, 0, 0); lgraphics.rectangle("fill", x-2, y-2, w+4, h+4)
  local base = not enabled and {0.28,0.28,0.28} or active and {0.3,0.6,0.3} or (hov and {0.45,0.5,0.78} or {0.5,0.5,0.5})
  lgraphics.setColor(base); lgraphics.rectangle("fill", x, y, w, h)
  lgraphics.setColor(1, 1, 1, 0.25); lgraphics.rectangle("fill", x, y, w, 3)
  lgraphics.setColor(0, 0, 0, 0.3); lgraphics.rectangle("fill", x, y+h-3, w, 3)
  lgraphics.setFont(F.s); lgraphics.setColor(0, 0, 0, 0.5); lgraphics.printf(label, x+1, y+(h-F.s:getHeight())/2+1, w, "center")
  lgraphics.setColor(enabled and WHITE or {0.6,0.6,0.6}); lgraphics.printf(label, x, y+(h-F.s:getHeight())/2, w, "center")
  if enabled then ui.btns[#ui.btns+1] = {x=x, y=y, w=w, h=h, fn=fn} end
end
local function panelBox(x, y, w, h) lgraphics.setColor(0, 0, 0, 0.55); lgraphics.rectangle("fill", x, y, w, h); lgraphics.setColor(0.6,0.6,0.6,0.8); lgraphics.rectangle("line", x, y, w, h) end
local function row(y, title, sub, label, fn, enabled, h)
  h = h or 58
  panelBox(PX, y, PW, h - 4)
  txt(title, PX + 10, y + 6, WHITE, F.m); txt(sub, PX + 10, y + 28, GREY, F.xs, PW - 150)
  button(label, PX + PW - 134, y + 10, 124, h - 24, fn, enabled)
end

---------------------------------------------------------------- DRAW: FARM
local function hash(a, b, c) local v = sin(a*12.9898 + b*78.233 + c*37.719) * 43758.5453; return v - floor(v) end
local function drawCrop(def, p, x, y)
  local st = p >= 1 and 8 or floor(p * 8)
  local t = st / 8
  local gr = {0.25, 0.65, 0.2}
  if def.gourd then
    local h = 6 + min(st, 7) * 2
    lgraphics.setColor(gr); lgraphics.rectangle("fill", x+22, y+TILE-6-h, 4, h)
    if st >= 8 then
      lgraphics.setColor(def.col); lgraphics.rectangle("fill", x+8, y+10, 32, 30)
      lgraphics.setColor(0, 0, 0, 0.25); for i = 0, 3 do lgraphics.rectangle("fill", x+12+i*7, y+10, 2, 30) end
    elseif st >= 5 then lgraphics.setColor(def.col[1]*0.6, def.col[2]*0.9, def.col[3]*0.6); lgraphics.rectangle("fill", x+14, y+28, 14, 12) end
    return
  end
  local cr = {gr[1] + (def.col[1]-gr[1]) * t, gr[2] + (def.col[2]-gr[2]) * t, gr[3] + (def.col[3]-gr[3]) * t}
  for j = 0, 1 do for i = 0, 2 do
    local bx, by = x + 7 + i*14, y + 22 + j*20
    local h = 4 + st * 2.2
    lgraphics.setColor(cr); lgraphics.rectangle("fill", bx, by - h + 14, 5, h)
    if st >= 8 then
      lgraphics.setColor(def.col)
      if def.id == "wheat" then lgraphics.rectangle("fill", bx-1, by - h + 12, 7, 6) else lgraphics.rectangle("fill", bx-1, by + 10, 7, 6) end
    end
  end end
end
local function drawFarm()
  local ox, oy = 0, 0
  if W.shake > 0 then ox, oy = (rf()-0.5)*8, (rf()-0.5)*8 end
  lgraphics.push(); lgraphics.translate(ox, oy)
  -- ground
  lgraphics.setColor(0.3, 0.5, 0.22); lgraphics.rectangle("fill", 8, FY - 8, 608, 400)
  for y = 1, MAXR do for x = 1, MAXC do
    local px, py = FX + (x-1)*TILE, FY + (y-1)*TILE
    if x > S.cols or y > S.rows then
      lgraphics.setColor(0.28, 0.45, 0.2, 0.6); lgraphics.rectangle("fill", px, py, TILE-1, TILE-1)
      lgraphics.setColor(0, 0, 0, 0.25); lgraphics.rectangle("fill", px+10, py+10, TILE-21, TILE-21)
    else
      local c = cell(x, y)
      if c and c.t == "farm" then lgraphics.setColor(c.hyd and {0.33,0.2,0.1} or {0.55,0.4,0.25}); lgraphics.rectangle("fill", px, py, TILE-1, TILE-1)
        lgraphics.setColor(0, 0, 0, 0.25); for i = 1, 3 do lgraphics.rectangle("fill", px, py + i*12 - 4, TILE-1, 2) end
      elseif c and c.t == "water" then
        lgraphics.setColor(0.2, 0.4, 0.85); lgraphics.rectangle("fill", px, py, TILE-1, TILE-1)
        lgraphics.setColor(1, 1, 1, 0.25); local o = (W.time * 12) % 12
        for i = 0, 3 do lgraphics.rectangle("fill", px + 6 + ((i*13 + o) % 34), py + 8 + i*10, 8, 2) end
      else
        lgraphics.setColor(0.36, 0.62, 0.25); lgraphics.rectangle("fill", px, py, TILE-1, TILE-1)
        for i = 1, 6 do lgraphics.setColor(0.25, 0.5, 0.18, 0.7); lgraphics.rectangle("fill", px + hash(x,y,i)*40, py + hash(y,x,i+9)*40, 4, 4) end
      end
      if c and c.t == "torch" then lgraphics.setColor(0.45, 0.3, 0.15); lgraphics.rectangle("fill", px+21, py+14, 6, 24); lgraphics.setColor(1, 0.75, 0.1); lgraphics.rectangle("fill", px+19, py+6, 10, 10) end
      if c and c.crop then drawCrop(CROPBY[c.crop], c.p, px, py)
        if c.r == 0 and c.p < 1 then txt("zZ", px+30, py+2, {0.7,0.7,1}, F.xs) end
        if c.p < 1 then lgraphics.setColor(0, 0, 0, 0.6); lgraphics.rectangle("fill", px+4, py+TILE-8, TILE-9, 4); lgraphics.setColor(0.4, 0.9, 0.4); lgraphics.rectangle("fill", px+4, py+TILE-8, (TILE-9)*c.p, 4)
        else txt("!", px+38, py+2, YELLOW, F.m) end end
    end
  end end
  -- fence
  if S.up.fence > 0 then
    local x0, y0, x1, y1 = FX - 6, FY - 6, FX + S.cols*TILE + 6, FY + S.rows*TILE + 6
    lgraphics.setColor(0.5, 0.35, 0.18); lgraphics.setLineWidth(2 + S.up.fence); lgraphics.rectangle("line", x0, y0, x1 - x0, y1 - y0); lgraphics.setLineWidth(1)
    for x = x0, x1, TILE do lgraphics.rectangle("fill", x-3, y0-5, 6, 10); lgraphics.rectangle("fill", x-3, y1-5, 6, 10) end
    for y = y0, y1, TILE do lgraphics.rectangle("fill", x0-3, y-3, 10, 6); lgraphics.rectangle("fill", x1-5, y-3, 10, 6) end
  end
  -- night overlay + torch glow
  local dl = daylight()
  local storm = W.weather == "thunder" and 0.25 or (W.weather == "rain" and 0.12 or 0)
  lgraphics.setColor(0.02, 0.03, 0.15, (1 - dl) * 0.6 + storm); lgraphics.rectangle("fill", 8, FY - 8, 608, 400)
  lgraphics.setBlendMode("add")
  for y = 1, S.rows do for x = 1, S.cols do local c = cell(x, y)
    if c and c.t == "torch" then local px, py = cpos(x, y); lgraphics.setColor(1, 0.7, 0.2, 0.12 * (1 - dl) + 0.03); lgraphics.circle("fill", px, py, TILE * 3.5) end end end
  lgraphics.setBlendMode("alpha")
  -- golems
  for g = 1, S.up.golem do drawSpr(SPRITES.golem, FX + 10 + (g-1)*40, FY + S.rows*TILE + 2, 1.5) end
  -- pillagers
  for _, p in ipairs(W.pill) do
    drawSpr(SPRITES.pillager, p.x - 16, p.y - 36, 2, p.flash > 0 and {1,0.4,0.4,0.3} or nil)
    if p.cap then lgraphics.setColor(0.2, 0.4, 0.85); lgraphics.rectangle("fill", p.x + 14, p.y - 44, 14, 10); lgraphics.setColor(0.45,0.3,0.15); lgraphics.rectangle("fill", p.x + 14, p.y - 44, 2, 28) end
    lgraphics.setColor(0, 0, 0, 0.7); lgraphics.rectangle("fill", p.x - 16, p.y - 42, 32, 4); lgraphics.setColor(1, 0.2, 0.2); lgraphics.rectangle("fill", p.x - 16, p.y - 42, 32 * p.hp / p.max, 4)
  end
  for _, l in ipairs(W.lines) do lgraphics.setColor(1, 0.8, 0.2, 0.8); lgraphics.line(l[1], l[2], l[3], l[4]) end
  -- bees
  for _, b in ipairs(W.bees) do
    lgraphics.setColor(1, 0.85, 0.1); lgraphics.rectangle("fill", b.x - 5, b.y - 3, 10, 6)
    lgraphics.setColor(0, 0, 0); lgraphics.rectangle("fill", b.x - 1, b.y - 3, 2, 6); lgraphics.rectangle("fill", b.x + 3, b.y - 3, 2, 6)
    lgraphics.setColor(1, 1, 1, 0.7); lgraphics.rectangle("fill", b.x - 4, b.y - 8, 4, 4)
  end
  -- weather
  if W.weather ~= "clear" then
    lgraphics.setColor(0.6, 0.7, 1, 0.5)
    for i = 1, 90 do local rx = FX + (hash(i, 1, 2) * 600 + W.time * 40) % 600; local ry = FY - 8 + (hash(i, 3, 4) * 400 + W.time * 500) % 400; lgraphics.line(rx, ry, rx - 4, ry + 10) end
  end
  if W.bolt then
    lgraphics.setColor(1, 1, 0.8); lgraphics.setLineWidth(3); local bx, by = W.bolt.x, W.bolt.y
    lgraphics.line(bx, FY - 8, bx + 12, by - 60, bx - 10, by - 30, bx, by); lgraphics.setLineWidth(1)
    lgraphics.setColor(1, 1, 1, 0.25); lgraphics.rectangle("fill", 0, 0, 1120, 700)
  end
  for _, p in ipairs(W.parts) do lgraphics.setColor(p.col[1], p.col[2], p.col[3], min(1, p.t * 2)); lgraphics.rectangle("fill", p.x, p.y, 4, 4) end
  for _, f in ipairs(W.floats) do txt(f.s, f.x - 30, f.y, {f.col[1], f.col[2], f.col[3]}, F.s) end
  lgraphics.pop()
  if W.bannerT > 0 then txt(W.banner, FX, FY + 150, RED, F.xl, 576, "center") end
end

local function drawToolbar()
  local y = 470
  local tools = {"1 Plant/Harvest", "2 Water (15)", "3 Torch (5)", "4 Bone Meal x" .. S.bone}
  for i, name in ipairs(tools) do button(name, FX + (i-1)*112, y, 108, 34, function() S.tool = i end, true, S.tool == i) end
  button("Harvest All (H)", FX + 4*112, y, 120, 34, harvestAll)
  -- hover tooltip
  local mx, my = lmouse.getPosition(); local hx, hy = tileAt(mx, my)
  local tip = ""
  if hx then local c = cell(hx, hy)
    if c and c.crop then local d = CROPBY[c.crop]; tip = d.item .. "  " .. floor(c.p * 100) .. "%" .. (c.p < 1 and ("   growth x" .. (c.r or 1) .. (c.why and c.why ~= "" and ("  (" .. c.why .. ")") or "")) or "   RIPE - click to harvest!")
    elseif c and c.t == "water" then tip = "Water: hydrates farmland within 3 tiles (rain hydrates everything)"
    elseif c and c.t == "torch" then tip = "Torch: crops within 3 tiles keep growing at night"
    elseif c and c.t == "farm" then tip = "Tilled farmland (" .. (c.hyd and "hydrated" or "dry - grows at half speed") .. ")"
    else tip = "Grass: plant to till it" end
  end
  txt(tip, FX, y + 42, YELLOW, F.xs, 590)
  -- log
  panelBox(FX, 530, 592, 160)
  for i, l in ipairs(W.log) do txt(l[1], FX + 8, 534 + (i-1)*21, {l[2][1], l[2][2], l[2][3]}, F.xs, 580) end
end

local function drawTopBar()
  lgraphics.setColor(0.12, 0.1, 0.08); lgraphics.rectangle("fill", 0, 0, 1120, 52)
  lgraphics.setColor(0.4, 0.28, 0.15); lgraphics.rectangle("fill", 0, 50, 1120, 3)
  lgraphics.setColor(0.2, 0.9, 0.5); lgraphics.polygon("fill", 24, 26, 34, 14, 44, 26, 34, 38)
  txt(fmt(S.em), 54, 12, EMERALD, F.l)
  local wn = W.weather == "clear" and "Clear" or (W.weather == "rain" and "Rain" or "Thunderstorm")
  txt("Day " .. (floor(S.clock / DAY) + 1) .. "  " .. phaseName() .. "   |   " .. wn .. (W.trade > 0 and ("   |   Trader +50% " .. floor(W.trade) .. "s") or ""), 200, 16, WHITE, F.s)
  local xs = {FX, FY}
end

---------------------------------------------------------------- DRAW: PANEL TABS
local TABS = {"Farm", "Market", "Upgrades", "Armory", "Battle"}
local function drawTabs()
  for i, n in ipairs(TABS) do button(n, PX + (i-1)*92, 12, 88, 32, function() S.tab = i end, true, S.tab == i) end
end
local function upCost(base, mul, lvl) return floor(base * mul ^ lvl) end

local function drawFarmTab()
  local y = 64
  txt("Seeds  (click to select what to plant)", PX, y, WHITE, F.m); y = y + 28
  for _, c in ipairs(CROPS) do
    local un = S.unlocked[c.id]
    panelBox(PX, y, PW, 38)
    if S.sel == c.id then lgraphics.setColor(0.3, 0.8, 0.3, 0.35); lgraphics.rectangle("fill", PX, y, PW, 38) end
    lgraphics.setColor(un and c.col or {0.3,0.3,0.3}); lgraphics.rectangle("fill", PX + 8, y + 8, 22, 22)
    txt(c.name, PX + 40, y + 2, un and WHITE or GREY, F.s)
    if un then txt("x" .. S.seeds[c.id] .. "    grows " .. c.time .. "s    sells " .. c.sell, PX + 40, y + 20, GREY, F.xs)
      ui.btns[#ui.btns+1] = {x=PX, y=y, w=PW, h=38, fn=function() S.sel = c.id end}
    else txt("Locked - unlock in Market (" .. c.unlock .. ")", PX + 40, y + 20, GREY, F.xs) end
    y = y + 42
  end
  y = y + 6
  button("Sell All Crops (S)", PX, y, 200, 34, sellEverything)
  txt("Total earned: " .. fmt(S.earned) .. "   Raiders slain: " .. S.kills, PX + 212, y + 8, GREY, F.xs)
  y = y + 48
  local tips = {"HOW TO PLAY",
    "- Click soil to plant (drag to paint). Click ripe crops to harvest.",
    "- Dry soil grows at half speed: place Water. Torches keep crops",
    "  growing at night. Rain hydrates but slows growth; storms slow more.",
    "- Bees pollinate (+1 stage) but won't fly in rain. Build nests!",
    "- Pillagers raid: CLICK them! Fences slow them, golems kill them.",
    "- Sell crops, upgrade, then craft gear and fight mobs and bosses.",
    "- Defeat the Ender Dragon to beat the game. Game autosaves."}
  for i, l in ipairs(tips) do txt(l, PX, y + (i-1)*18, i == 1 and YELLOW or GREY, F.xs) end
end

local function drawMarketTab()
  local y = 64
  button("Sell Everything", PX, y, 180, 32, sellEverything)
  txt(W.trade > 0 and "Wandering Trader: +50% prices!" or "Prices are normal", PX + 192, y + 8, W.trade > 0 and EMERALD or GREY, F.xs)
  y = y + 42
  for _, c in ipairs(CROPS) do
    panelBox(PX, y, PW, 66)
    lgraphics.setColor(c.col); lgraphics.rectangle("fill", PX + 8, y + 8, 20, 20)
    if S.unlocked[c.id] then
      txt(c.item .. "  x" .. S.produce[c.id] .. "   @" .. string.format("%.1f", priceOf(c.id)), PX + 36, y + 6, WHITE, F.s)
      txt("Seeds: " .. S.seeds[c.id], PX + 300, y + 6, GREY, F.s)
      button("Sell all (" .. floor(S.produce[c.id] * priceOf(c.id)) .. ")", PX + 8, y + 34, 130, 26, function() sellAll(c.id) end, S.produce[c.id] > 0)
      button("Buy 5 seeds (" .. c.seed * 5 .. ")", PX + 146, y + 34, 150, 26, function() if spend(c.seed * 5) then S.seeds[c.id] = S.seeds[c.id] + 5; sfx(500, 0.05, 0.2) end end, S.em >= c.seed * 5)
      local spare = max(0, S.seeds[c.id] - 10); local val = floor(spare * c.seed * 0.4)
      button("Sell spare seeds (" .. val .. ")", PX + 304, y + 34, 148, 26, function() local sp = max(0, S.seeds[c.id] - 10); S.em = S.em + floor(sp * c.seed * 0.4); S.seeds[c.id] = S.seeds[c.id] - sp end, spare > 0)
    else
      txt(c.name .. " - locked", PX + 36, y + 6, GREY, F.s)
      button("Unlock (" .. fmt(c.unlock) .. ")", PX + 8, y + 34, 150, 26, function() if spend(c.unlock) then S.unlocked[c.id] = true; S.seeds[c.id] = S.seeds[c.id] + 3; say("Unlocked " .. c.item .. "! +3 free seeds.", GREEN); sfx(800, 0.1, 0.3) end end, S.em >= c.unlock)
    end
    y = y + 70
  end
end

local function expandCost() return floor(40 * 1.55 ^ ((S.cols - 5) + (S.rows - 4))) end
local function canExpand() return S.cols < MAXC or S.rows < MAXR end
local function drawUpgradesTab()
  local y = 64
  local U = S.up
  row(y, "Expand Farm  (" .. S.cols .. "x" .. S.rows .. ")", "Adds a new row or column of plots. Max 12x8.", canExpand() and (fmt(expandCost()) .. " em") or "MAX",
    function() local c = expandCost(); if canExpand() and spend(c) then if (S.cols - 5) <= (S.rows - 4) and S.cols < MAXC or S.rows >= MAXR then S.cols = S.cols + 1 else S.rows = S.rows + 1 end; sfx(600, 0.1, 0.3) end end, canExpand() and S.em >= expandCost()); y = y + 62
  local list = {
    {"fortune", "Fortune", 3, 150, 3, "+1 crop per harvest per level."},
    {"bees", "Bee Nests", 5, 120, 1.8, "More bees, more often: +1 growth stage per visit. No rain!"},
    {"farmer", "Villager Farmers", 6, 200, 1.9, "Auto-harvest + replant one crop each every 3s."},
    {"fence", "Wooden Fence", 3, 100, 2.5, "Pillagers walk slower and trample slower."},
    {"golem", "Iron Golems", 3, 400, 2.2, "Smash a pillager (14 dmg) every 3 seconds."},
    {"rod", "Lightning Rod", 1, 250, 1, "Protects crops from thunderstorm strikes."},
  }
  for _, u in ipairs(list) do
    local lvl = U[u[1]]; local cost = upCost(u[4], u[5], lvl); local maxed = lvl >= u[3]
    row(y, u[2] .. "  (" .. lvl .. "/" .. u[3] .. ")", u[6], maxed and "MAX" or (fmt(cost) .. " em"),
      function() if lvl < u[3] and spend(cost) then U[u[1]] = U[u[1]] + 1; sfx(600, 0.1, 0.3) end end, not maxed and S.em >= cost); y = y + 62
  end
  row(y, "Bone Meal x" .. S.bone, "Instantly grows a crop 2-5 stages (tool 4).", "25 em", function() if spend(25) then S.bone = S.bone + 1 end end, S.em >= 25)
end

local function drawArmoryTab()
  local y = 64
  txt("Damage: " .. string.format("%.1f", swordDmg()) .. "   Protection: " .. floor(ARMORS[S.armor][2] * 100) .. "%   Shield: " .. (S.shield and "yes" or "no"), PX, y, YELLOW, F.s); y = y + 28
  local ns = SWORDS[S.sword + 1]
  row(y, ns and ns.name or "Netherite Sword (owned)", ns and ("Damage " .. ns.damage .. " (now " .. SWORDS[S.sword].damage .. ")") or "Best sword in the game!", ns and (fmt(ns.unlock) .. " em") or "MAX",
    function() local n = SWORDS[S.sword + 1]; if n and spend(n[3]) then S.sword = S.sword + 1; sfx(700, 0.1, 0.3) end end, ns ~= nil and S.em >= ns[3]); y = y + 62
  local sc = upCost(250, 2, S.sharp)
  row(y, "Sharpness  (" .. S.sharp .. "/5)", "+0.8 damage per level.", S.sharp >= 5 and "MAX" or (fmt(sc) .. " em"),
    function() if S.sharp < 5 and spend(sc) then S.sharp = S.sharp + 1 end end, S.sharp < 5 and S.em >= sc); y = y + 62
  local na = ARMORS[S.armor + 1]
  row(y, na and na[1] or "Netherite Armor (owned)", na and ("Cuts damage by " .. floor(na[2]*100) .. "%") or "Best armor!", na and (fmt(na[3]) .. " em") or "MAX",
    function() local n = ARMORS[S.armor + 1]; if n and spend(n[3]) then S.armor = S.armor + 1; sfx(700, 0.1, 0.3) end end, na ~= nil and S.em >= na[3]); y = y + 62
  row(y, "Shield", "Hold SHIFT / right-click / Block: take 80% less damage (can't attack).", S.shield and "OWNED" or "250 em",
    function() if not S.shield and spend(250) then S.shield = true end end, not S.shield and S.em >= 250); y = y + 62
  row(y, "Golden Apple  x" .. S.apples, "Heals 10 HP in battle (E).", "40 em", function() if spend(40) then S.apples = S.apples + 1 end end, S.em >= 40); y = y + 62
  row(y, "Potion of Healing  x" .. S.potions, "Heals 20 HP in battle (R).", "90 em", function() if spend(90) then S.potions = S.potions + 1 end end, S.em >= 90)
end

local function drawBattleTab()
  local y = 64
  txt("Defeat mobs in order to unlock bosses. Rematches pay half.", PX, y, GREY, F.xs); y = y + 20
  for i, e in ipairs(ENEMIES) do
    local open = (i == 1) or S.beaten[ENEMIES[i-1].id]
    panelBox(PX, y, PW, 40)
    txt(e.name .. (e.boss and "  [BOSS]" or ""), PX + 8, y + 3, open and (e.boss and {1,0.6,1} or WHITE) or GREY, F.s)
    txt(open and ("HP " .. e.hp .. "   reward " .. fmt(e.reward) .. (S.beaten[e.id] and "   (defeated)" or "")) or "Locked", PX + 8, y + 21, GREY, F.xs)
    button("Fight", PX + PW - 90, y + 6, 80, 28, function() startBattle(e) end, open)
    y = y + 44
  end
end

---------------------------------------------------------------- DRAW: BATTLE
local function drawHearts(x, y, hp)
  for i = 1, 10 do
    local hx = x + (i-1) * 26
    lgraphics.setColor(0.2, 0, 0); lgraphics.rectangle("fill", hx, y, 22, 22)
    local v = hp - (i-1) * 2
    if v >= 2 then lgraphics.setColor(0.9, 0.1, 0.1); lgraphics.rectangle("fill", hx + 2, y + 2, 18, 18)
    elseif v >= 1 then lgraphics.setColor(0.9, 0.1, 0.1); lgraphics.rectangle("fill", hx + 2, y + 2, 9, 18) end
  end
end
local function drawBattle()
  local e = B.e
  lgraphics.push()
  if B.shake > 0 then lgraphics.translate((rf()-0.5)*10, (rf()-0.5)*10) end
  local dragon = e.id == "dragon"
  lgraphics.setColor(dragon and {0.12,0.1,0.18} or {0.16,0.17,0.2}); lgraphics.rectangle("fill", 0, 0, 1120, 700)
  lgraphics.setColor(dragon and {0.8,0.8,0.6} or {0.33,0.58,0.24}); lgraphics.rectangle("fill", 0, 480, 1120, 220)
  lgraphics.setColor(dragon and {0.65,0.65,0.45} or {0.4,0.28,0.15}); lgraphics.rectangle("fill", 0, 500, 1120, 200)
  -- player
  local steve = SPRITES.steve
  drawSpr(steve, 160, 480 - 32*6, 6, B.flash > 0 and B.php < 20 and {1,0.5,0.5,0.2} or nil)
  if S.armor > 1 then local a = ARMORCOL[S.armor]
    lgraphics.setColor(a[1], a[2], a[3], 0.9); lgraphics.rectangle("fill", 160 + 4*6, 480 - 32*6 + 8*6, 8*6, 12*6); lgraphics.rectangle("fill", 160 + 3*6, 480 - 32*6, 10*6, 4*6) end
  -- sword
  local sc = SWORDCOL[S.sword]
  local ang = -1.0 + (B.swing > 0 and (0.25 - B.swing) * 8 or 0)
  local hx, hy = 160 + 14*6, 480 - 32*6 + 18*6
  lgraphics.setLineWidth(8); lgraphics.setColor(0.4, 0.28, 0.14); lgraphics.line(hx, hy, hx + cos(ang) * 28, hy + sin(ang) * 28)
  lgraphics.setColor(sc); lgraphics.line(hx + cos(ang) * 28, hy + sin(ang) * 28, hx + cos(ang) * 100, hy + sin(ang) * 100); lgraphics.setLineWidth(1)
  if B.blocking then lgraphics.setColor(0.45, 0.3, 0.15); lgraphics.rectangle("fill", 160 + 80, 480 - 150, 40, 70); lgraphics.setColor(0.7, 0.7, 0.7); lgraphics.rectangle("line", 160 + 80, 480 - 150, 40, 70) end
  -- enemy
  local sp = SPRITES[e.id]; local s = e.sc
  local ex = 700 - sp.w * s / 2 - (B.lunge > 0 and 80 * (B.lunge / 0.25) or 0)
  local ey = e.float and (e.float + sin(W.time * 2) * 8) or (480 - sp.h * s)
  local tint = nil
  if B.flash > 0 then tint = {1, 0.4, 0.4, 0.25}
  elseif e.fuse then local f = B.fuseT / e.fuse; if floor(B.fuseT * 8) % 2 == 0 and f > 0.3 then tint = {1, 1, 1, 0.5} end
    s = s * (1 + f * 0.15)
  elseif B.et > e.rate - 0.35 then tint = {1, 0.7, 0.7, 0.1} end
  drawSpr(sp, ex, ey, s, tint)
  -- dragon crystals
  if B.crystals then for i, a in ipairs(B.crystals) do if a then local cx, cy = 500 + i * 110, 90
    lgraphics.setColor(1, 0.4, 0.9); lgraphics.polygon("fill", cx, cy - 22, cx + 16, cy, cx, cy + 22, cx - 16, cy)
    lgraphics.setColor(1, 1, 1, 0.5); lgraphics.polygon("line", cx, cy - 22, cx + 16, cy, cx, cy + 22, cx - 16, cy)
    lgraphics.setColor(1, 0.4, 0.9, 0.5); lgraphics.line(cx, cy + 22, 700, ey + 30) end end
    txt("End crystals heal the dragon. Click them!", 500, 130, {1,0.6,1}, F.xs) end
  -- enemy bar
  if e.boss then
    lgraphics.setColor(0, 0, 0, 0.7); lgraphics.rectangle("fill", 300, 20, 520, 16)
    lgraphics.setColor(e.id == "dragon" and {0.7,0.2,0.8} or (e.id == "wither" and {0.3,0.3,0.35} or {0.6,0.2,0.7})); lgraphics.rectangle("fill", 302, 22, 516 * B.hp / e.hp, 12)
    txt(e.name .. "  " .. floor(B.hp) .. "/" .. e.hp, 300, 38, WHITE, F.s, 520, "center")
  else
    lgraphics.setColor(0, 0, 0, 0.7); lgraphics.rectangle("fill", 540, 30, 320, 14); lgraphics.setColor(0.9, 0.2, 0.2); lgraphics.rectangle("fill", 542, 32, 316 * B.hp / e.hp, 10)
    txt(e.name .. "  " .. floor(B.hp) .. "/" .. e.hp, 540, 48, WHITE, F.s, 320, "center")
  end
  if e.fuse then lgraphics.setColor(0, 0, 0, 0.7); lgraphics.rectangle("fill", 540, 76, 320, 10); lgraphics.setColor(1, 0.8, 0.2); lgraphics.rectangle("fill", 541, 77, 318 * B.fuseT / e.fuse, 8)
    txt("FUSE - keep hitting to delay the explosion!", 540, 88, YELLOW, F.xs, 320, "center") end
  if B.fatigue > 0 then txt("Mining Fatigue: slower attacks " .. floor(B.fatigue) .. "s", 20, 20, {0.5,0.9,0.9}, F.s) end
  if B.witherT > 0 then txt("Withered: -1 HP/s " .. floor(B.witherT) .. "s", 20, 44, {0.6,0.6,0.7}, F.s) end
  if e.sonic then txt("Sonic boom in " .. string.format("%.1f", 7 - B.sonicT) .. "s (ignores armor and shield)", 20, 68, {0.4,0.9,1}, F.xs) end
  for _, f in ipairs(B.fl) do txt(f.s, f.x - 40, f.y, {f.col[1], f.col[2], f.col[3]}, F.m) end
  -- hud
  drawHearts(60, 540, B.php)
  txt(string.format("%.1f HP", B.php), 330, 542, WHITE, F.s)
  local cdMax = 0.625 * (B.fatigue > 0 and 2.2 or 1); local st = min(1, B.cd / cdMax)
  lgraphics.setColor(0, 0, 0, 0.7); lgraphics.rectangle("fill", 60, 575, 260, 12); lgraphics.setColor(st >= 1 and {0.5,1,0.5} or {0.9,0.7,0.2}); lgraphics.rectangle("fill", 62, 577, 256 * st, 8)
  txt("Attack charge: wait for full charge for full damage", 60, 590, GREY, F.xs)
  local by = 625
  button("Attack (SPACE)", 60, by, 150, 40, battleAttack, not B.over)
  ui.hold = {x=220, y=by, w=130, h=40}
  button(S.shield and "Block (SHIFT)" or "No Shield", 220, by, 130, 40, function() end, S.shield and not B.over)
  button("Apple x" .. S.apples .. " (E)", 360, by, 130, 40, useApple, S.apples > 0 and not B.over)
  button("Potion x" .. S.potions .. " (R)", 500, by, 130, 40, usePotion, S.potions > 0 and not B.over)
  button("Flee (ESC)", 640, by, 120, 40, function() T.mode = "farm"; B = nil end, not B.over)
  if B.over then
    lgraphics.setColor(0, 0, 0, 0.7); lgraphics.rectangle("fill", 300, 220, 520, 190)
    txt(B.over == "win" and "VICTORY!" or (B.over == "lose" and "YOU DIED" or "RETREAT"), 300, 235, B.over == "win" and GREEN or RED, F.xl, 520, "center")
    txt(B.msg or "", 320, 295, WHITE, F.s, 480, "center")
    button("Continue", 460, 350, 200, 40, function() T.mode = "farm"; B = nil end)
  end
  lgraphics.pop()
end

local function drawWin()
  lgraphics.setColor(0, 0, 0, 0.8); lgraphics.rectangle("fill", 0, 0, 1120, 700)
  txt("YOU BEAT MINECRAFT!", 0, 230, {0.8,0.5,1}, F.xl, 1120, "center")
  txt("The Ender Dragon has fallen. Your farm feeds the whole world.", 0, 290, WHITE, F.m, 1120, "center")
  txt("Keep farming, or take on the Warden for 25,000 emeralds.", 0, 320, GREY, F.s, 1120, "center")
  button("Keep Playing", 460, 380, 200, 44, function() T.showWin = false end)
end

---------------------------------------------------------------- LOVE CALLBACKS
function love.load()
  lgraphics.setDefaultFilter("nearest", "nearest")
  lmath.setRandomSeed(os.time())
  F.xs, F.s, F.m, F.l, F.xl = lgraphics.newFont(12), lgraphics.newFont(14), lgraphics.newFont(17), lgraphics.newFont(26), lgraphics.newFont(44)
  T = {mode = "farm", showWin = false}
  W = newWorld()
  S = loadGame()
  S.tool = 1
  say("Welcome to Blocky Harvest! Plant wheat to begin.", GREEN)
end

function love.update(dt)
  dt = min(dt, 0.1)
  updateEvents(dt)
  updateFarm(dt)
  if T.mode == "battle" and B then updateBattle(dt) end
  W.clickCd = max(0, W.clickCd - dt)
  if T.mode == "farm" and not T.showWin and lmouse.isDown(1) and S.tool == 1 then
    local mx, my = lmouse.getPosition(); local x, y = tileAt(mx, my)
    if x and (x ~= T.lx or y ~= T.ly) then T.lx, T.ly = x, y; farmAction(x, y, true) end
  end
  W.autosave = W.autosave - dt
  if W.autosave <= 0 then W.autosave = 20; saveGame() end
end

function love.draw()
  ui.btns = {}; ui.hold = nil
  lgraphics.clear(0.18, 0.14, 0.1)
  if T.mode == "battle" and B then
    drawBattle()
  else
    drawTopBar(); drawFarm(); drawToolbar(); drawTabs()
    local t = S.tab
    if t == 1 then drawFarmTab() elseif t == 2 then drawMarketTab() elseif t == 3 then drawUpgradesTab() elseif t == 4 then drawArmoryTab() else drawBattleTab() end
  end
  if T.showWin then drawWin() end
end

function love.mousepressed(mx, my, b)
  for i = #ui.btns, 1, -1 do local r = ui.btns[i]
    if mx >= r.x and mx <= r.x + r.w and my >= r.y and my <= r.y + r.h then r.fn(); return end end
  if T.showWin then return end
  if T.mode == "battle" and B then
    if b == 1 and B.crystals and not B.over then
      for i, a in ipairs(B.crystals) do if a and abs(mx - (500 + i*110)) < 24 and abs(my - 90) < 28 then
        if B.cd >= 0.4 then B.crystals[i] = false; B.cd = 0; B.swing = 0.25; bfloat(500 + i*110, 100, "Crystal destroyed!", {1,0.5,1}); sfx(350, 0.15, 0.4)
        else bfloat(500 + i*110, 100, "Too soon!", GREY) end
        return end end
    end
    if b == 1 then battleAttack() end
    return
  end
  if b == 1 then
    -- hit pillagers first
    for i = #W.pill, 1, -1 do local p = W.pill[i]
      if abs(mx - p.x) < 22 and abs(my - (p.y - 12)) < 30 then
        if W.clickCd <= 0 then W.clickCd = 0.3; local d = floor(swordDmg()); p.hp = p.hp - d; p.flash = 0.2; float(p.x, p.y - 30, "-" .. d, RED); sfx(220, 0.05, 0.3)
          if p.hp <= 0 then killPillager(i) end end
        return end end
    local x, y = tileAt(mx, my)
    if x then T.lx, T.ly = x, y; farmAction(x, y, false) end
  end
end

function love.keypressed(k)
  if T.showWin then return end
  if T.mode == "battle" and B then
    if k == "space" then battleAttack() elseif k == "e" then useApple() elseif k == "r" then usePotion()
    elseif k == "escape" then if B.over then T.mode = "farm"; B = nil else T.mode = "farm"; B = nil end end
    return
  end
  if k == "1" or k == "2" or k == "3" or k == "4" then S.tool = tonumber(k)
  elseif k == "h" then harvestAll() elseif k == "s" then sellEverything()
  elseif k == "f5" then saveGame(); say("Game saved.", GREEN) end
end

function love.quit() saveGame() end
