# Dead Signal

A top-down pixel-art survival horror game made in Godot 4. You play a blue drop-trooper (in the style of Halo's ODST) aboard a derelict ship overrun by aliens. Reboot its 3 terminals while drones, stalkers and Brood Mothers try to stop you.

## Run it

1. Install **Godot 4.5** (standard build, not .NET). Godot 4.4 also works.
2. In the Project Manager, click **Import**, pick `project.godot`, then press **F5** (or ▶).
3. The first import takes a few seconds while Godot processes the sprites and sounds.

The game uses the **Compatibility (OpenGL 3)** renderer, so it runs on Intel Macs and other low-end machines. The window opens at 1280×720 and can be resized.

## Controls (defaults, all rebindable)

| Action | Controller | Keyboard / mouse |
|---|---|---|
| Move | Left stick | WASD |
| Aim | Right stick (light aim assist) | Mouse |
| Fire | RT | Left click |
| Focus aim (slower walk, tighter spread, brighter laser) | LT | Right click |
| Previous / next weapon | LB / RB | Q / E, mouse wheel |
| Reload (manual) | X | R |
| Interact (hold on a terminal) | A | F |
| Locator: trail to the nearest offline terminal | Y | Tab |
| Pause | Start | P / Esc |

On AZERTY and other layouts, keys are bound by **position**: WASD is ZQSD on an AZERTY keyboard, and menus show the key printed on your keyboard.

### Options menu

Open Options from the title screen or the pause menu:

- **Rebinding:** each action has one keyboard/mouse input and one controller input. Select one, then press the new key, mouse button, controller button, stick direction or trigger.
  - Esc cancels the capture, and Delete clears a keyboard binding.
  - If you assign an input that another action already uses, it's removed from that other action.
- **Auto-reload:** off by default, so you reload guns yourself. When a gun is empty, the HUD flashes `EMPTY — RELOAD [R]` and the trigger clicks. Grenades always re-arm on their own.
- **Reset to defaults.**

Settings are saved to `user://settings.cfg`. On macOS that's `~/Library/Application Support/Godot/app_userdata/Dead Signal/`.

## Rules

- **Goal:** bring all 3 terminals online. Each terminal is in a large room guarded by a **Brood Mother**. The terminal stays locked (red) until she's dead, turns amber when it's ready, and turns cyan when it's online. Hold Interact for 2.5 s to reboot it.
- **Health:** 10 HP, shown as the 5-segment bar at the bottom left and by the status light on the suit (green → yellow → red). Med packs heal 4. Stalkers sometimes drop one, and every Brood Mother drops two.
- **Ammo:** unlimited magazines. Guns only need reloading.
- **XP and levels:** kills give XP (drone 1, stalker 2, Brood Mother 12). Each level unlocks the next weapon and equips it automatically.

| Level | XP | New weapon |
|---|---|---|
| 1 | 0 | **Pistol**: precise (±1.5°), moderate fire rate, 12-round magazine |
| 2 | 8 | **Shotgun**: 7 pellets, wide spread (±24°), 4 shells per reload |
| 3 | 24 | **Machine gun**: 24 rounds, about 4× the pistol's fire rate. Spreads out at range like the shotgun, but a bit tighter (±16°). Hold Focus to halve it |
| 4 | 50 | **Grenade**: 1 at a time, thrown about 130 px, explodes 1 s after landing, area damage blocked by walls |

## Aliens

- **Drone:** slow biped with scything claws. It telegraphs each swipe (0.45 s wind-up), lurches faster when close, and hisses when it notices you.
- **Stalker:** fast insectoid quadruped. It sprints toward you, crouches, then lunges in a straight line. Sidestep the lunge.
- **Brood Mother (boss):** 150 HP, a bloated egg sac with a chitin crown. She sleeps until you enter her room. She fires acid volleys from her belly maw, and when you're close she does a belly slam (watch for the red ring). Below 40% HP she enrages and gets faster with wider volleys. She never leaves her room.
- **Vents:** aliens crawl out of wall vents now and then while you're nearby.

Gunfire is noise: shots wake every alien within earshot. Aliens bleed green acid.

## Atmosphere

- The ship is dark. You only see what your flashlight cone and the small light around you reach, and walls cast real shadows.
- Drifting fog, a vignette, film grain and a red pulse when your health is low.
- Hive creep, alien eggs and resin-covered walls spread through the rooms far from the start and the Brood Mother nests.
- Broken lamps flicker in some rooms, some of them red emergency lights.

## Procedural map

`scripts/mapgen.gd` builds a 96×72-tile ship each run:

1. Place up to 20 non-overlapping rooms. The first 5 are big arenas.
2. Connect the rooms with a minimum spanning tree of 3-wide corridors, plus a few extra loops.
3. Start in a random small room. The 3 terminal rooms are chosen among the biggest rooms, as far from the start and from each other as possible (BFS distance).
4. Fill the rooms with aliens (stalkers only further from the start), vents, med packs, hive growth and lamps.

Every retry generates a new ship. The seed is `Game.run_seed`; set it to a fixed number to replay the same layout.

## Project layout

```
project.godot          config, Compatibility renderer, 640×360 base resolution
scenes/                title.tscn, world.tscn (the rest is built in code)
scripts/
  game.gd   (autoload) run state, XP, weapon table, settings, rebindable input map, UI theme
  sfx.gd    (autoload) sound pool, distance attenuation, ambient loop
  mapgen.gd            procedural ship (pure data)
  world.gd             builds tilemap, lights, A* grid, spawns, effects, game flow
  player.gd            twin-stick movement, aim, weapons, reload, flashlight, laser sight
  enemy.gd             base alien AI: senses, line of sight, A* chase, damage, death
  drone.gd stalker.gd boss.gd
  terminal.gd medpack.gd vent.gd bullet.gd grenade.gd
  hud.gd               health, ammo, XP, terminals, boss bar, pause menu, end screens
  options.gd           options menu: rebinding (keyboard + controller), auto-reload
  title.gd locator.gd ring.gd fx.gd flicker.gd
shaders/fog.gdshader   fog, vignette, grain, hurt pulse
assets/sprites/        generated pixel art (marine, aliens, tiles, hive decals, FX, lights)
assets/sfx/            generated sound effects
tools/                 Python scripts that generate every sprite and sound
```

## Tweaking

- Weapon stats: `Game.WEAPONS`. XP thresholds: `Game.XP_LEVELS`. Default bindings: `Game.DEFAULT_BINDINGS`.
- Alien stats: the `_init()` of each enemy script. Population and enemy cap: `world.gd` (`_spawn_population`, `MAX_ENEMIES`).
- Darkness: the `CanvasModulate` colour in `world.gd` `_build_layers`. Flashlight: `_cone` in `player.gd`.
- Camera zoom: `World.ZOOM`.

## Regenerating the art and sounds

All art and sounds come from the scripts in `tools/` (Python 3 with Pillow and NumPy):

```
cd tools
python3 gen_assets.py ..   # sprites -> assets/sprites, icon.png
python3 gen_sfx.py ..      # sounds  -> assets/sfx
```

The marine is hand-drawn as ASCII pixel grids in `tools/player_art.py`. Edit those strings to change his look.
