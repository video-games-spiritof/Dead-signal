# Dead Signal

A top-down pixel-art survival horror game made in Godot 4. Pick one of 3 survivors and board a derelict ship. Reboot its 3 terminals while zombies, hell dogs and meat-bag guardians try to stop you.

## Run it

1. Install **Godot 4.5** (standard build, not .NET). Godot 4.4 also works.
2. In the Project Manager, click **Import**, pick `project.godot`, then press **F5** (or ▶).
3. The first import takes a few seconds while Godot processes the sprites and sounds.

The game uses the **Compatibility (OpenGL 3)** renderer, so it runs on Intel Macs and other low-end machines. The window opens at 1280×720 and can be resized.

## Characters

You choose your survivor after pressing Start. All three share the same XP levels: each level unlocks their next tool, and LB/RB switch between unlocked tools.

| | Red: **Engineer** | Green: **Bruiser** | White: **Occultist** |
|---|---|---|---|
| Health | 10 | 20 (×2) | 5 (×½) |
| Speed | normal | ×2 | normal |
| Style | guns, keeps the horde at range | melee only, huge damage at arm's length | traps and summons fight for her |
| LT | focus aim | **sprint** (stamina bar next to health) | focus aim |
| X / R | reload early (reload is automatic when empty) | **shove**: cone push-back with a stun (1.2 s cooldown) | **repel**: pulse that pushes everything away (5 s cooldown) |
| Lv 1 | Pistol | Knuckles: fast jabs | Spike trap: snaps on the first monster (7 dmg, 1.5 s stun), max 6 |
| Lv 2 | Shotgun | Cleaver: wide, heavy cuts | Bat shrine: keeps 3 bats hunting nearby monsters, lasts 25 s, max 2 |
| Lv 3 | Machine gun | Sledgehammer: 13 dmg, big knockback and stun | Web snare: slows monsters inside to 35%, lasts 14 s, max 3 |
| Lv 4 | Grenade | Ground pound: shockwave all around, stuns | Bone totem: turret that shoots bone shards, lasts 20 s, max 2 |

- The Occultist places structures just in front of her. When you go over a structure's limit, the oldest one disappears.
- Bosses shrug off most of a stun or slow.
- Med packs restore 40% of the survivor's max health.

## Controls (defaults, all rebindable)

| Action | Controller | Keyboard / mouse |
|---|---|---|
| Move | Left stick | WASD |
| Aim | Right stick (light aim assist) | Mouse |
| Attack / use tool | RT | Left click |
| Focus aim (slower walk, tighter spread) / sprint for the Bruiser | LT | Right click |
| Previous / next tool | LB / RB | Q / E, mouse wheel |
| Reload early / shove / repel (depends on character) | X | R |
| Interact (hold on a terminal) | A | F |
| Locator: trail to the nearest offline terminal | Y | Tab |
| Pause | Start | P / Esc |

On AZERTY and other layouts, keys are bound by **position**: WASD is ZQSD on an AZERTY keyboard, and menus show the key printed on your keyboard.

### Options menu

Open Options from the title screen or the pause menu:

- **Rebinding:** each action has one keyboard/mouse input and one controller input. Select one, then press the new key, mouse button, controller button, stick direction or trigger.
  - Esc cancels the capture, and Delete clears a keyboard binding.
  - If you assign an input that another action already uses, it's removed from that other action.
- **Reset to defaults.**

Settings are saved to `user://settings.cfg`. On macOS that's `~/Library/Application Support/Godot/app_userdata/Dead Signal/`.

## Rules

- **Goal:** bring all 3 terminals online. Each terminal is in a large room guarded by a **boss**. The terminal stays locked (red) until its boss is dead, turns amber when it's ready, and turns cyan when it's online. Hold Interact for 2.5 s to reboot it.
- **Health:** depends on the character, shown as the 5-segment bar at the bottom left and by the RIG light on the suit (green → yellow → red). Med packs heal 40% of max health. Dogs sometimes drop one, and every boss drops two.
- **Ammo:** unlimited. Guns reload automatically when the magazine is empty, and Reload (R / X) reloads early.
- **XP and levels:** kills give XP (zombie 1, dog 2, boss 12). Each level unlocks the next tool and equips it automatically. The Engineer's weapons:

| Level | XP | New weapon |
|---|---|---|
| 1 | 0 | **Pistol**: precise (±1.5°), moderate fire rate, 12-round magazine |
| 2 | 8 | **Shotgun**: 7 pellets, wide spread (±24°), 4 shells per reload |
| 3 | 24 | **Machine gun**: 24 rounds, about 4× the pistol's fire rate. Spreads out at range, but much tighter than the shotgun (±10°). Hold Focus to halve it |
| 4 | 50 | **Grenade**: 1 at a time, thrown about 130 px, explodes 1 s after landing, area damage blocked by walls |

## Monsters

- **Shambler (zombie):** slow, with a bone blade. It telegraphs each swing (0.45 s wind-up), lurches faster when close, and groans when it notices you.
- **Hell dog:** fast. It sprints toward you, crouches, then lunges in a straight line. Sidestep the lunge.
- **Meat-bag guardian (boss):** 150 HP. It sleeps until you enter its room. It fires bile volleys from its belly maw, and when you're close it does a belly slam (watch for the red ring). Below 40% HP it enrages and gets faster with wider volleys. It never leaves its room.
- **Vents:** monsters crawl out of wall vents now and then while you're nearby.

Gunfire is noise: shots wake every monster within earshot.

## Atmosphere

- The ship is dark. You only see what your flashlight cone and the small light around you reach, and walls cast real shadows.
- Drifting fog, a vignette, film grain and a red pulse when your health is low.
- Dead crew lie in blood pools across the ship.
- Broken lamps flicker in some rooms, some of them red emergency lights.

## Procedural map

`scripts/mapgen.gd` builds a 96×72-tile ship each run:

1. Place up to 20 non-overlapping rooms. The first 5 are big arenas.
2. Connect the rooms with a minimum spanning tree of 3-wide corridors, plus a few extra loops.
3. Start in a random small room. The 3 terminal rooms are chosen among the biggest rooms, as far from the start and from each other as possible (BFS distance).
4. Fill the rooms with monsters (dogs only further from the start), vents, med packs, corpses and lamps.

Every retry generates a new ship. The seed is `Game.run_seed`; set it to a fixed number to replay the same layout.

## Project layout

```
project.godot          config, Compatibility renderer, 640×360 base resolution
scenes/                title.tscn, charselect.tscn, world.tscn (the rest is built in code)
scripts/
  game.gd   (autoload) run state, characters + their tool tables, XP, settings, input map, UI theme
  sfx.gd    (autoload) sound pool, distance attenuation, ambient loop
  mapgen.gd            procedural ship (pure data)
  world.gd             builds tilemap, lights, A* grid, spawns, effects, game flow
  player.gd            twin-stick movement, aim, guns / melee / summons, abilities, flashlight
  enemy.gd             base monster AI: senses, line of sight, A* chase, damage, death
  zombie.gd dog.gd boss.gd
  terminal.gd medpack.gd vent.gd bullet.gd grenade.gd
  hud.gd               health, ammo, XP, terminals, boss bar, pause menu, end screens
  options.gd           options menu: rebinding (keyboard + controller)
  trap.gd shrine.gd bat.gd web.gd totem.gd   Occultist summons
  charselect.gd        character select screen
  title.gd locator.gd ring.gd slash.gd fx.gd flicker.gd
shaders/fog.gdshader   fog, vignette, grain, hurt pulse
assets/sprites/        generated pixel art (player, enemies, tiles, FX, lights)
assets/sfx/            generated sound effects
tools/                 Python scripts that generate every sprite and sound
```

## Tweaking

- Character stats: `Game.CHARACTERS`. Tool stats: `Game.WEAPONS` (red), `GREEN_TOOLS`, `WHITE_TOOLS`. XP thresholds: `Game.XP_LEVELS`. Default bindings: `Game.DEFAULT_BINDINGS`.
- Enemy stats: the `_init()` of each enemy script. Population and enemy cap: `world.gd` (`_spawn_population`, `MAX_ENEMIES`).
- Darkness: the `CanvasModulate` colour in `world.gd` `_build_layers`. Flashlight: `_cone` in `player.gd`.
- Camera zoom: `World.ZOOM`.

## Regenerating the art and sounds

All art and sounds come from the scripts in `tools/` (Python 3 with Pillow and NumPy):

```
cd tools
python3 gen_assets.py ..   # sprites -> assets/sprites, icon.png
python3 gen_sfx.py ..      # sounds  -> assets/sfx
```

The hero is hand-drawn as ASCII pixel grids in `tools/player_art.py`. The three colour variants are palette swaps (`HERO_PALETTES` in `gen_assets.py`).
