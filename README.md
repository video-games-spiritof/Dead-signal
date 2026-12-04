# Dead Signal

A top-down pixel-art survival horror game made in Godot 4. Pick one of 3 survivors and board a derelict ship. Reboot its 3 terminals while zombies, hell dogs and meat-bag guardians try to stop you.

## Run it

1. Install **Godot 4.5** (standard build, not .NET). Godot 4.4 also works.
2. In the Project Manager, click **Import**, pick `project.godot`, then press **F5** (or ▶).
3. The first import takes a few seconds while Godot processes the sprites and sounds.

The game uses the **Compatibility (OpenGL 3)** renderer, so it runs on Intel Macs and other low-end machines. The window opens at 1280×720 and can be resized.

## Characters

After Start you pick a survivor from three cards that show only the characters. All three share the same XP levels: each level unlocks their next tool (not equipped automatically), LB/RB switch between unlocked tools, and every tool has its own cooldown.

| | Red: **Engineer** | Green: **Bruiser** | White: **Occultist** |
|---|---|---|---|
| Health | 10 | 20 (×2) | 5 (×½) |
| Speed | normal | normal | normal |
| LT | focus aim | **sprint** (stamina bar next to health) | focus aim |
| X / R | reload early (reload is automatic when empty) | **shove**: cone push-back with a stun (1.2 s cooldown) | **repel**: pulse that pushes everything away (5 s cooldown) |
| Lv 1 | Pistol | **Chainsaw**: continuous damage, swung left-right in front of you (no knockback, enemies stay in reach) | **Bat shrine** (3 s channel, max 5) |
| Lv 2 | Shotgun | **Stim pack**: ×2 speed and attack speed, +1 HP every 1.5 s, for 10 s (20 s cooldown) | **Snare trap** (3 s channel, no limit) |
| Lv 3 | **Grapple** | **Shock burst**: damage all around, then a dash backwards (away from where you aim), 3 s cooldown | **Healing fountain** (3 s channel, no limit) |
| Lv 4 | Grenade | **Aspiration**: pulls every monster within a medium radius next to you and stuns them, 10 s cooldown | **Mirror** (instant, max 2) |

- **Grapple:** fires a hook (230 px range). When it hits a wall, object or monster, you're reeled in fast. A hooked monster takes a little damage and is stunned.
- **Bruiser utilities:** after using the stim or aspiration, you switch back to your last attack tool automatically.
- **Channelling (Occultist):** hold RT and stand still. Moving, releasing RT or getting hit cancels the build.
  - **Bat shrine:** spawns a bat as soon as it's built, then one every 5 s (at most 5 alive per shrine). Each bat flies to the nearest monster. Bats have a small hidden health pool and wear out as they bite. Up to 5 shrines; building a 6th removes the oldest. Shrines are destructible: monsters next to one attack it instead of you.
  - **Snare trap:** slows monsters that step on it by 70% for 4 s and re-arms after 1.5 s. Monsters can destroy snares (3 hits). A monster caught by a snare, or one that destroys it, shows on the minimap for 5 s.
  - **Healing fountain:** permanent; heals 1 HP every 2 s while you stand within 32 px.
  - **Mirror:** with two placed, anything that walks into one (you or a monster, not bosses) comes out of the other. A third mirror replaces the oldest.
- Bosses shrug off most of a stun or slow and can't be pulled.
- Med packs restore 40% of the survivor's max health.

## Minimap

A round minimap sits in the top-left corner:

- It reveals the ship as you explore.
- The 3 terminals are always shown (red, amber or cyan) and stay pinned to the rim when they're far away.
- You're the blue arrow. Snare traps are small green boxes, and shrines, fountains and mirrors have their own colours.
- Monsters are red dots, shown only while you can see them (your light plus line of sight) or for 5 s after a snare catches them or they destroy one.
- Pings flash when a snare catches something (green) or gets destroyed (red).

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
- **XP and levels:** kills give XP (zombie 1, dog 2, boss 12). Each level unlocks the next tool. Switch to it yourself with LB/RB. The Engineer's weapons:

| Level | XP | New weapon |
|---|---|---|
| 1 | 0 | **Pistol**: precise (±1.5°), moderate fire rate, 12-round magazine |
| 2 | 8 | **Shotgun**: 7 pellets, wide spread (±24°), 4 shells per reload |
| 3 | 24 | **Grapple**: hook that reels you in to whatever it hits (wall, object or monster), 0.9 s cooldown |
| 4 | 50 | **Grenade**: 1 at a time, thrown about 130 px, explodes 1 s after landing, area damage blocked by walls |

## Monsters

- **Shambler (zombie):** slow, with a bone blade. It telegraphs each swing (0.45 s wind-up), lurches faster when close, and groans when it notices you.
- **Hell dogs:** roam the ship in **packs of 3**. A leader wanders between rooms and the others follow. When one notices you, the whole pack comes. Each dog sprints, crouches, then lunges in a straight line.
- **Mutated hound:** bigger, red, faster, tougher, and bites for 2. It only appears in the vent event (see Random events).
- **Banshee** (laboratory, a failed experiment): floats around her room and keeps her distance. When she sees you she screams and births 2 **undead babies** every 4 s, with up to 6 alive at once. Babies are fast and fragile, bite for half a point, and give no XP. The banshee never leaves her room.
- **The Prisoner** (prison): huge executioner with an iron cage over his head and a giant cleaver. He has 70 HP, walks very slowly, and swings very slowly (1.2 s wind-up), but hits for 4 at arm's length. He shrugs off stuns and can't be pulled or teleported.
- **Meat-bag guardian (boss):** 150 HP. It sleeps until you enter its room. It fires bile volleys from its belly maw, and when you're close it does a belly slam (watch for the red ring). Below 40% HP it enrages and gets faster with wider volleys. It never leaves its room.

Noise matters: gunshots and explosions wake every monster within earshot. Melee and the grapple are quieter.

## Rooms

Besides the start room and the 3 terminal rooms, each ship gets themed rooms, each with its own floor and props. A name appears the first time you enter one:

- **Cantina** (the 2 biggest free rooms): tables surrounded by lots of zombies, plus **3 med packs**. The zombies never leave the cantina until you have stepped inside it. Once you have, they follow you anywhere.
- **Prison block** (2): cell bars on the walls, shackles on the floor, and the Prisoner.
- **Laboratory** (2): clinical white tiles, specimen tanks glowing green along the wall (some shattered, with glass and fluid on the floor), operating tables with leather restraints, surgical trays and blood. It's the banshee's lair.
- **Plain rooms:** at most 2 lone shamblers each. Dog packs start in plain rooms far from the start, and a few stragglers stand in corridors.

## Random events

Scripted scares on a timer. The first comes after about 50 s, then one every 70–120 s:

- **Vent burst:** while you walk through a corridor, a wall vent 5–11 tiles away (in view) bursts open and a mutated hound charges at you.

## Performance

The game targets old integrated GPUs (Intel Macs):

- **Lighting:** only the flashlight casts shadows, without filtering. Lamps, terminals and the player's aura are unshadowed.
- **Fog:** the fog shader uses 3 noise octaves plus one detail layer.
- **Monsters:** monsters more than 650 px away are paused, even when hunting. Line of sight is cached and refreshed about 5 times a second, and snares scan for monsters every 0.1 s.
- **Effects:** rapid hits such as the chainsaw share one blood splash and sound per monster every 0.12 s, blood bursts are capped per frame, and floor decals are capped at 250.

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
4. Theme some rooms (cantina, prison, laboratory) and fill them. Spawn dog packs, med packs, corpses and lamps.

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
  zombie.gd dog.gd boss.gd baby.gd banshee.gd prisoner.gd
  terminal.gd medpack.gd bullet.gd grenade.gd
  hud.gd               health, ammo, XP, terminals, boss bar, pause menu, end screens
  options.gd           options menu: rebinding (keyboard + controller)
  hook.gd              Engineer grapple
  trap.gd shrine.gd bat.gd fountain.gd mirror.gd   Occultist builds
  minimap.gd           round minimap (explored area, terminals, pings)
  charselect.gd        character select screen
  title.gd locator.gd ring.gd slash.gd fx.gd flicker.gd
shaders/fog.gdshader   fog, vignette, grain, hurt pulse
shaders/circle_mask.gdshader   round clip for the minimap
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
