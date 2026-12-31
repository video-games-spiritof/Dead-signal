# The 3D models

`assets/models/*.scn` (people, monsters, heroes, tools) are made by the scripts of this folder. You don't need them to play or to build the game: only to change what a character looks like.

1. `pip install bpy scikit-image` (Blender as a Python module) and `git clone https://github.com/makehumancommunity/mpfb2` (the human bodies come from it; its assets are public domain, CC0).
2. `MPFB=/path/to/mpfb2 OUT=/tmp/models python3 game.py` for the characters (add names to make only some: `python3 game.py zombie hero_red`), then `OUT=/tmp/models python3 tools_game.py` for the tools.
3. `godot --headless --path . -s res://tools/models/import_models.gd -- /tmp/models` writes the scenes.
4. `godot --path . res://tools/render_icons.tscn` refreshes the pictures of the menus.

| File | What's in it |
|---|---|
| `game.py` | the list of models, their joints and sizes; cuts each one into its moving parts |
| `marine.py`, `heroes_pal.py` | the five heroes: a slim suit under layered plates (`cut`: a plate with worn edges, `shell`: a plate bent around a limb, `pouch`, `groove`), a helmet (`helm`) and shoulders (`pauldron`) of their own; colours, build and thickness of the armour |
| `tools_game.py` | the heroes' tools, modelled on real ones: `prof` gives a side view its thickness, `rod` and `axle` are the round parts, `with part('slide')` a piece that moves |
| `chars.py`, `folk.py` | zombies, Prisoner, Doctor, Screamer, patient, baby, riders |
| `banshee.py` | the Banshee: `LOOKS` says how fine she is, her pose and hair; `lens` the tears of her robe |
| `reaper.py` | the roaming Death: `cranium` the skull, `hand` its bones, `scythe`, `fall` drops a cloth on the body (Blender's simulation; kept in `/tmp/cloth_*.npy`, so only what you change is simulated again), `tears` the ragged hems, `FINE` how many triangles |
| `beasts.py` | dogs, spiders, robots, skeletons, robed monsters |
| `machines.py` | the Junkyard's robot, drones and Foreman |
| `real.py` | what every monster goes through before it's cut: detail, shadows, duller colours, what each piece is made of |
| `cast.py`, `dress.py`, `body.py` | shared: bodies and poses, clothes, wounds, shapes, low-poly cut |

To give a monster a weapon: `('grip.R', (which way it leaves the fist on the thumb's side, radius of the handle))` in its pose, after `ik.R`, then draw it in `held(p, 'R')`: Z along the weapon, -Y where the knuckles point (the edge). If both hands hold it, its poses in `Models.POSES` must turn both arms alike, around X.
