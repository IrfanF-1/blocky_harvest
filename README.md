# Blocky Harvest Tycoon (LÖVE 11.x)

Run: install LÖVE from https://love2d.org, then from this folder run `love .`
Autosaves every 20s (F5 saves now). Saves from older versions are migrated automatically.

## Controls
- Left-click: plant / harvest (drag to paint). Right-click: uproot a crop, or pick up water/torch.
- Water bucket, torch and bone meal are in the garden's side menu (click again, or press Esc/1, to go back to plant/harvest).
- Hotkeys: 1 plant, 2 water, 3 torch, 4 bone meal, H harvest all, S sell all, F5 save.
- Click pillagers to hit them during a raid.
- Battle: SPACE/click attack, SHIFT or right-click block, E golden apple, R potion, ESC flee.

## Project layout
```
main.lua                  entry point: LÖVE callbacks only (load / update / draw / input / quit)
conf.lua                  window settings
source/
  constants.lua           layout sizes, balance numbers, tab ids, colors
  game_data.lua           crops, sword/armor tiers, enemies, upgrade definitions
  random_numbers.lua      randomInteger / randomFraction
  sprites.lua             blocky mob/character sprites + drawSprite
  icons.lua               8x8 pixel-art icons (bucket, torch, bone meal, seeds, emerald)
  state.lua               shared state tables, save / load / old-save migration
  helpers.lua             plot lookup, grid math, messages, particles, emerald accounting, stat getters
  sound.lua               procedural sound effects
  farming.lua             plant, harvest, sell, bone meal, uproot, click-per-tool behavior
  upgrades.lua            buying upgrades, expanding the garden
  world_events.lua        weather, lightning, raids, bees, trader, skeleton farm
  workers.lua             villager farmers + iron golems (movement and AI)
  simulation.lua          per-frame crop growth, pillagers, bees, effects; updateWorld()
  battle.lua              battle mechanics (attack, block, heal, enemy AI, rewards)
  ui_widgets.lua          buttons, icon buttons, text, panel rows
  draw_garden.lua         garden, crops, tool menu, entities, weather, top bar, message log
  draw_panel.lua          right-hand tabs: Farm & Market, Upgrades (Farm / Bone Meal / Armory), Battle
  draw_battle.lua         battle screen and victory overlay
  controls.lua            mouse clicks, drag-planting, keyboard shortcuts
```
Each file starts with a comment saying what it is for. Shared tables (`gameState`, `worldState`,
`screenState`, `uiState`, `fonts`) live in `state.lua`; the current fight is `shared.battleState`.
Grid positions are always (column, row), starting at 1; read plots with `getPlot(column, row)`.
