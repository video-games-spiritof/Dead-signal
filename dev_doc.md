# Dead Signal: developer document

Everything there is to know about the game and its code: building it, how each system works, the maps, the project layout. For what the game is and how to play, see the [README](README.md); for every number, [docs/STATS.md](docs/STATS.md).

- **Run and build:** [Run it](#run-it) · [Multiplayer](#multiplayer-up-to-3-players) · [Performance](#performance) · [Project layout](#project-layout) · [Tweaking](#tweaking) · [Art and sounds](#regenerating-the-art-and-sounds)
- **Players:** [Characters](#characters) · [Skill upgrades](#skill-upgrades) · [Side-grades](#side-grades) · [Relics](#hidden-relics) · [Devil deals](#devil-deals) · [Inventory](#inventory) · [Lockers](#lockers) · [Ammo](#ammo) · [Controls](#controls-defaults-all-rebindable) · [Rules](#rules) · [Credits](#credits) · [Music tape](#the-music-tape) · [Shop](#the-shop) · [Daily gift](#the-daily-gift) · [Achievements](#achievements)
- **The facility:** [Monsters](#monsters) · [Areas and the subway](#areas-and-the-subway) · [Doors and keys](#locked-doors-and-keys) · [Green and White](#green-and-white) · [The Death](#the-death) · [The vault](#the-vault-and-the-riders) · [Vents](#vent-bursts) · [Rooms](#hand-designed-rooms) · [Maps](#the-maps)

## Run it

1. Install **Godot 4.5** (standard build, not .NET). Godot 4.4 also works.
2. In the Project Manager, click **Import**, pick `project.godot`, then press **F5** (or ▶).
3. The first import takes a few seconds while Godot processes the sounds and pictures.

The game uses the **Compatibility (OpenGL 3)** renderer, so it runs on Intel Macs and other low-end machines. The window opens at 1280×720 and can be resized.

### Ready-made builds

The easiest way to play: open the repository's **[Releases](https://github.com/video-games-spiritof/dead-signal/releases/latest)** page and download the file for your system. The **latest** release is rebuilt on every push to `main`.

- **DeadSignal-windows.zip:** `DeadSignal.exe` (64-bit).
- **DeadSignal-macos.zip:** a universal app that runs on Intel Macs and Apple Silicon (M1 and later).
- **DeadSignal-linux.tar.gz:** a 64-bit binary for any distribution, Arch included.

Unzip it and run it.

Every push to any branch also builds the game (`.github/workflows/build.yml`, Godot 4.5.2): to test a branch, open the repository's **Actions** tab, click the latest **Build** run for that branch, and download an artifact from the bottom of the page.

The builds aren't signed, so the first launch needs one extra step:

- **macOS:** run `xattr -cr "Dead Signal.app"` in Terminal, or try to open the app once and then click **Open Anyway** in System Settings → Privacy & Security.
- **Windows:** in the SmartScreen warning, click **More info**, then **Run anyway**.
- **Linux:** `tar -xzf DeadSignal-linux.tar.gz && ./DeadSignal.x86_64`.

Export presets live in `export_presets.cfg`. To build locally, use **Project → Export** in Godot.

## Multiplayer (up to 3 players)

From the title screen, pick **HOST GAME** or **JOIN GAME**. Everyone chooses a name and a survivor; the host presses **START**.

### Inviting friends

1. The host clicks **HOST GAME**. After a few seconds the lobby shows an **invite code**; click **COPY** and send it to your friends (Discord, text…).
2. A friend clicks **JOIN GAME**, clicks **PASTE** (or types the code) and presses **CONNECT**.

The game tries three ways in, in this order:

1. **Direct:** the host's game asks the router to open UDP port **24680** (UPnP). If the router agrees, the code contains the host's public IP and friends connect straight to it.
2. **Punch-through:** a small relay server ([noray](https://github.com/foxssake/noray)) introduces the two computers so they can talk directly, even without UPnP.
3. **Relayed:** if that fails too, the traffic goes through the relay server. This works on almost any network, with a bit more lag.

The **Code or IP** field also accepts a plain address: the host's local IP on the same network (shown in the host's lobby), a Tailscale / ZeroTier IP, or a public IP with UDP 24680 forwarded by hand.

**Relay server:** the game uses `tomfol.io:8890`, a free noray server run by the netfox project for testing. It has traffic limits and no uptime guarantee. To use your own:

1. On any small Linux server with Docker, open TCP 8890 and UDP 8809 plus UDP 49152–51200, then run:
   `docker run -d --restart unless-stopped --network host -e NORAY_UDP_RELAY_MAX_INDIVIDUAL_TRAFFIC=1Mb ghcr.io/foxssake/noray:main`
2. Set `RELAY_HOST` (and `RELAY_PORT` if needed) at the top of `scripts/invite.gd`, then push so the builds update. Everyone must use builds pointing to the same server.

### How it plays

- **Before the start only:** nobody can join a run that has begun (they're told so).
- **Names are unique:** a second "Player" becomes "Player 2", because a saved run gives everyone their things back by name.
- **Host-authoritative:** the host runs the game; friends send their inputs and receive the world. Expect a little delay on clients with a slow connection.
- **What travels:** about 1 to 5 KB a second from the host to each friend, 10 with a horde on you, and 1 at most the other way (it was 40 to 58, and 14). There's no server but the relay, which only passes packets on, so this is also all it has to carry.
  - **Snapshots** (up to 20 a second, `scripts/sent.gd`): the host remembers what each friend already knows and only sends what changed. A change is sent 3 times and everything again every 2 s, because these packets can get lost. Monsters take 10 bytes each; those more than 480 px from a friend's eyes are sent 8 times less often.
  - **Shared state** (chips, loot, keys, upgrades...): only the parts that changed (`Net._send_global`).
  - **Controls:** 13 bytes, and fewer packets while they don't change.
  - Everything is compressed, so **both players need the same build**. The game checks it before anything else and says so if they don't match (`Net._on_build`): `tools/stamp_build.sh` gives each exported version its number, shown on the title screen. A game run from the editor is "dev".
  - **Nobody is sent an area before he's in it:** during a ride the host sends him nothing; he gets the whole area once it's built (`World.build_dump`).
- **One team, one area:** nobody rides the subway alone. Whoever picks a station gets into the metro and waits there, out of reach, watching the others (LB/RB or Q/E to switch). The others get in at the console, and it leaves once **everyone still alive** is inside.
  - Someone who's **down** counts: bring them back up, or wait for the end of their countdown. Those who died for good don't, and follow the team as spectators.
  - Interact again to **get off**, to help someone or to pick another station once the metro is empty.
  - While it waits, the locator leads to it, and the team list shows who's inside.
  - A friend whose computer is still loading the next area can't be hurt until it's done.
  - So only one area is ever loaded and simulated. Code: `Net.request_ride`, `Net._tick_train`, `Net._depart`.
- The top of the HUD lists friends with their health; teammates show as light-blue dots on the minimap.
- **Shared progress:** XP, level, kills, computers, relics, keys and opened doors are shared by the team.
- **Down, revive, death:**
  - A player who loses all their health is **down**: they lie on the floor and monsters ignore them. Everyone is told, and the team list shows a countdown.
  - A teammate has **30 s** to stand next to the body and **hold Interact (F / A) for 2 s**. A green ring shows the progress; letting go drains it, and getting hit while reviving starts it over. The player gets back up at **half health**.
  - If nobody makes it in time, the player **dies for good**: they spectate a living friend (LB/RB or Q/E to switch) for the rest of the run. Riding the subway no longer brings anyone back; only the Crypt's **resurrection stone** can (see below).
  - The run is lost when nobody is left standing, even if the last one standing just left the game.
  - In solo, losing all your health still ends the run.
- **In a crowd:** walking into monsters pushes them aside, and those behind them (up to 3 more in a row), at 60% of his pace, so a pack can't pin a player against a wall. They still bite meanwhile. Not the bosses, nor turrets, mines and disguised mimics (`Player._shoulder`, `Enemy.shove`).
- **Pause:** solo, only the pause menu (and its options) and the subway map stop the game. It goes on behind every other menu: inventory, lockers, slot machine, devil deals, dispenser, memorial. With a keyboard you can even walk away meanwhile; on a controller the stick moves through the menu. Online nothing stops it, unless the host is all alone in the run (`Net.shared`). At the end screen, only the host can start a new run.
- Monsters don't scale with the number of players, except bosses: a boss (riders and Purple included) has +100% health per extra player in the lobby (×2 with two players, ×3 with three).

## Characters

You start with only **Red**. **Green** and **White** are locked in cells in the facility: beat them there to play them (see [Green and White](#green-and-white)); until then their cards are dark shapes. Purple is the last one to unlock (see below). They all share the same XP levels: each level unlocks their next tool (not equipped automatically), LB/RB switch between unlocked tools, and every tool has its own cooldown.

| | Red: **Engineer** | Green: **Bruiser** | White: **Occultist** |
|---|---|---|---|
| Health | 20 | 25 (×1.25) | 15 (×0.75) |
| Speed | normal | normal | normal |
| X / R | reload early (reload is automatic when empty); with nothing left in the tool, load it from the inventory | load the tool in hand | load the tool in hand |
| Lv 1 | Pistol | **Chainsaw**: heavy, steady damage (4.4 per hit, 2.5 hits a second) in a 60° arc in front of you; held down, the blade sweeps left to right and back, with one continuous engine sound, no knockback so enemies stay in reach. with a two-stroke engine sound while it runs | **Cyber wolf** (instant, 1 at a time) |
| Lv 2 | Shotgun | **Stim pack**: ×2 speed, +1 HP every 1.5 s, for 10 s (20 s cooldown) | **Mine** (3 s channel, max 5) |
| Lv 3 | **Grapple** | **Shock burst**: damage all around, then a dash backwards (away from where you aim), 3 s cooldown | **Turret** (3 s channel, max 3) |
| Lv 4 | Grenade (tap: quick throw; hold: aim the landing spot, release to throw) | **Aspiration**: pulls every monster within a medium radius next to you and stuns them, 10 s cooldown | **Mirror** (instant, max 2) |

- **Grapple:** fires a hook (230 px range). When it hits a wall, object or monster, you're reeled in fast. A hooked monster takes a little damage and is stunned.
- **Bruiser utilities:** after using the stim or aspiration, you switch back to your last attack tool automatically.
- **Two Occultists** in a team each have their own wolf, mirrors and limits.
- **Every Occultist creation is destructible:** a monster that comes near one attacks it instead of you, and creations destroyed this way flash red on the minimap.
- **Cyber wolf:** appears right away and runs at the nearest monster (bites for 2 every second, 30% less on a boss: `Wolf.ON_BOSS`, pups and Alpha too). It has half your health and twice your speed, and stays near you when there's nothing to hunt. Casting it again replaces it (6 s cooldown).
- **Channelling (Occultist):** for the mine and the turret, hold RT and stand still for 3 s. Moving, releasing RT or getting hit cancels the build.
  - **Mine:** explodes when a monster steps on it: small damage (2), slows everything in the blast by 70% for 4 s and shows them on the minimap for 5 s. Up to 5; a 6th replaces the oldest. 3 HP.
  - **Turret:** shoots the closest monster it can see (210 px range): 12 rounds, then 2 s to reload. Up to 3; a 4th replaces the oldest. 8 HP.
  - **Mirror:** it has 4 HP. With two placed, anything that walks into one (you or a monster, not bosses) comes out of the other. A third mirror replaces the oldest.
- Bosses shrug off most of a stun or slow, can't be pulled, and are never knocked back: no shot, blast or shove moves them.
- **Boss room doors:** every entrance of a boss room has a shutter. Once a player has stood inside for 3 s (and nobody is in a doorway), they all slam shut: nothing gets in or out, shots included, so only what followed you in the first 3 s (and what the boss calls) fights you there. A teammate who waits in front of a shut door for 1 s gets it opened; it closes again once they're through. They all open as soon as the boss is dead or nobody living is inside (online: if everyone inside is down, so the others can come and help).
- **Never stand still in a boss fight:** after 8 s without moving, two hell dogs burst out of the nearest vent (the shortest way on foot, fake ones included), run to the boss room, get in through the shutters and go for whoever stood there. It starts again 8 s after they're dead. They give no XP. It holds for every boss, those who roam and the riders included (`World._tick_idle`).
- **Bosses don't stay stuck:** one who has stayed on the same spot for 5 s, out of his target's sight or blocked by something, goes toward the middle of the room for 3 s, then fights again. So keeping a pillar between you and him only works for a while. Mimics do it after 2 s (`Enemy._leave_spot`).
- **Bosses pace themselves:** after any attack or summon, a boss waits 4 s before starting the next one (it still moves). Riders and Purple too.
- A boss can't be whittled down from outside its room: while no living player is inside, it heals 20% of its health per second. The Ravener has no room, and doesn't heal.
- Medkits restore 40% of the survivor's max health. They're hidden in the [lockers](#lockers) of fixed rooms: monsters never drop any.
- Every tool but the first of each character runs on [ammo](#ammo).

### Purple (unlockable)

A masked assassin, unlocked for good by beating Purple in the Dormitory vault (see [The vault and the riders](#the-vault-and-the-riders)). **15 HP, +15% speed.**

| Level | Tool | What it does |
|---|---|---|
| 1 | **Katana** | **Tap:** a slash in an arc in front (8), one per second. **Hold** up to 3 s, then release: he dashes toward your aim and slashes at the end, or at the first monster in the way (the dash stops there). The charge ring only shows once the button is really held, not on a quick tap. While charging, Purple holds the katana flat above his head in a **defensive stance** for the first 2 s of the charge: he walks at half speed and nothing hurts him except the Death. After that the charge goes on, unprotected. 1 s of charge = short dash (70 px), 2 s = medium (120 px), 3 s = long (170 px). A purple ring shows the charge. |
| 2 | **Clone** | Summons a clone of himself and takes control of it; the body you leave stands still where it is. Press again to switch bodies. Clones have your health, damage and tools (but can't clone). 12 s cooldown. |
| 3 | **Vanish** | Stand still for 1 s: you turn invisible and monsters lose you, until you move or get hurt. Charging the katana doesn't give you away. |
| 4 | **Vision** | Purple records himself and plays it back. **Hold** the Vision button (the 4 key / D-pad left, or Attack with Vision selected) for 3 s: recording starts (holding it again later erases the old one). Play normally (moves, katana, every tool; knockbacks too) and **tap** it to stop, or it stops on its own at 10 s. **Tap** it again: whichever body you control replays the whole sequence from where it stands, twice as fast. Body switches and everything else in the recording are replayed too; only a tap on Vision stops it early. |

- **Bodies:** you're **I** (the original), your clones are **II** and **III**. Only you see the numbers. Switching (only with the clone skill) moves you to the next number. If the body you control dies, control passes to the next body; if **I** dies, every clone dies with him. **I loses half of what a clone loses**, wherever he is. Monsters attack bodies that stand near them (unless they're invisible). Clones don't ride the subway.

### Gold (unlockable)

A fallen king who has stopped fighting, and keeps the others standing. He is unlocked at [the memorial](#the-memorial) of the extraction site. **20 HP, normal speed.** His look comes from the main character of Cloud Haven: cracked golden mask, broken halo (its gems show his health), one dull shoulder, torn red cape. The cape is real cloth (`scripts/view/cape.gd`).

His last three tools don't run on ammo: he pays them with the **credits he has saved** between runs, standing still while he works. Moving or letting go cancels, and nothing is paid.

| Level | Tool | Price | What it does |
|---|---|---|---|
| 1 | **Chain** | free | Flies straight (200 px) and links to the first monster or ally it meets. A **monster** turns to gold, takes 6 damage a second (a boss: half) and turns at once on the nearest other monster: it rears back, lunges and strikes, once a second (within 240 px, 3 damage a blow, not bosses); with nobody else around, it keeps coming for you. An **ally** deals +1% damage per second, up to +20%, and loses it when the chain breaks. It holds until you throw it again, or until it's longer than 260 px or out of sight for 0.8 s. You can move and use your other tools meanwhile; held down, the button keeps the catch |
| 2 | **Medkit** | 10 | Makes one, in 1.5 s. Drop it from the inventory for a friend |
| 3 | **Ammo** | 10 | Makes 10, in 1.5 s |
| 4 | **Forge** | 30 | Makes a gadget in 2.5 s, for the ally in front of him or else for himself. **Reload** (R / X) switches between the two |

- **Gadgets** are one more weapon for whoever gets them. They show above the tools, load from the inventory like any weapon (it works for everyone), follow you between areas and are kept in the autosave. One player can carry both.
  - **Drone:** hovers next to you and shoots monsters that have noticed someone, within 170 px. 2 damage every 0.35 s, 50 bullets. **1 ammo = 1 bullet:** a load fills it up, or puts in what you have.
  - **Stasis module:** press **G** (controller: **B**) to stun every monster in sight within 110 px for 3 s (bosses: 0.9 s). 3 charges. **10 ammo = 1 charge.**
- **His due:** every monster that dies in the room or corridor he's in brings him 1 credit, whoever kills it, won or lost. Nothing says so before the end screen.
- Tools and gadgets: `Game.GOLD_TOOLS`, `Game.GADGETS`. Code: the "Gold" sections of `scripts/player.gd`.

## Skill upgrades

Upgrades come from the **slot machine** that shines against the north wall of the **Cantina's hall**, next to its computer. It stays there: stand by it and press Interact to pay a spin, so you come back to the Cantina with the chips you've earned. Each player spins with their own chips, and several can play at once. Each computer brought online gives **every player one chip** (a message says so, and where to spend it); the machine takes chips and shows **3 upgrades drawn at random**, from the list below and the [side-grades](#side-grades) you own. You keep one. Escape (B on a controller) leaves the machine without choosing: the spin is paid, and the same three cards wait there.

| Spin | 1st | 2nd | 3rd | 4th |
|---|---|---|---|---|
| Chips | 1 | 2 | 3 | 4 |
| With the **Loaded machine** ([shop](#the-shop)) | free | 1 | 2 | 3 |

- **Three upgrades a run**, for 6 chips; four with the Loaded machine. The 8th computer's chip can still be spent, before the extraction.
- **Rerolls:** the shop sells two, each usable once per run. A reroll replaces the 3 cards with another set.
- **Chips are personal:** in co-op everyone gets their own, and pays their own prices. They're shown in the inventory and don't stay between runs.
- **A tool takes two** at most: two versions add up (Eagle + Ricochet, Chainsaw+ + Grinder...). Only two can't go together, and are never offered on top of each other: the Eagle with the Machine gun.
- Every draw is fully random, so a second upgrade for the same tool can come up from the second spin on. It needs side-grades: without any, a tool only has its own upgrade.
- The draw is fixed by the run: quitting and resuming doesn't change it, and each player has their own.
- You can upgrade a tool you haven't unlocked yet; it arrives upgraded.

The game goes on while you choose, solo too. If you quit before choosing, the paid draw is waiting when you resume.

| | Tool | Upgrade |
|---|---|---|
| Red | Pistol | **Eagle** (sniper rifle): 20 damage (5x the pistol), 5 rounds, 0.9 s between shots. Tap to fire where you aim; hold to show a red crosshair, move it (mouse, or right stick with the tilt setting the distance, up to 320 px), and release to fire at it with perfect accuracy for 30 damage (+50%) |
| | Shotgun | A trail of fire down the middle of the blast, 3 s, damage over time |
| | Grapple | A successful grapple gives 3 s of x2 speed and x2 fire rate |
| | Grenade | **Cluster:** 3 smaller blasts go off around the first one |
| Green | Chainsaw | Each kill heals 2 HP |
| | Stim pack | Also 1 s of invincibility, then a shield of 25% of max health |
| | Shock burst | 3 electric bolts circle you for 5 s, hurting and slowing monsters |
| | Aspiration | Leaves a circle of flames as wide as the pull, 4 s |
| White | Cyber wolf | **Wolf pack:** the wolf gets your full health and bites for 4, and 2 small wolves (base stats) follow it |
| | Mine | **Seeker mine:** when a monster comes within ~80 px, it pops out of the ground and runs at it to explode |
| | Turret | **Medic turret:** 24 rounds, and heals allies within 96 px (1 HP every 4 s, however many turrets are around) |
| | Mirror | Allies going through get +30% speed and attack speed for 5 s; monsters get -30% |
| Purple | Katana | **Deadly smoke:** a charged slash deals x3 and leaves a smoke cloud for 3 s; monsters can't see whoever stands in it |
| | Clone | A second clone: up to three bodies (I, II, III) |
| | Vanish | Health slowly comes back (0.5 HP/s) while unseen |
| | Vision | **Master of speed:** every monster killed during a Vision replay, whatever kills it, gives +1% katana attack speed for the rest of the run, with no limit (kept in the save) |
| Gold | Chain | **Golden chain:** twice the damage; a chained ally grows stronger twice as fast, up to +30% |
| | Medkit | **Protective medkit:** makes a special medkit, which also gives a shield of 10 HP (not on top of another one) |
| | Ammo | **Explosive ammo:** makes special ammo. Each attack of a weapon loaded with it also makes a small explosion where it first hits: 4 damage, 26 px |
| | Forge | **Bigger magazine:** what he makes holds twice as much: 100 bullets, 6 charges |

- **Shield:** shown as a blue bar left of the health spine. It absorbs damage before health and stays until broken. A new shield refills it to 25% of max health; it never stacks above that.
- **White's builds** take the upgrade when they're built: rebuild older mines, turrets and mirrors (or cast the wolf again) to get it.
- Upgrade stats live in `Game.UPGRADES`.

## Side-grades

A side-grade is another version of a skill upgrade: a different way to play the tool. There are two per tool. All 40 are in the game.

- **Buying:** each one costs **1,000 credits** in the [shop](#the-shop), or comes out of a chest, and is yours for good. The shop only offers those of the characters you've unlocked.
- **Using it:** the side-grades you own join the draws of the slot machine, and add up with what the tool already has (see [Skill upgrades](#skill-upgrades)).
- **Multiplayer:** everyone picks among the side-grades they own themselves.
- They live in `Game.SIDE_GRADES`, the pair that can't go together in `Game.CLASHES`.

| | Tool | First side-grade | Second side-grade |
|---|---|---|---|
| Red | Pistol | **Machine gun:** 2 damage every 0.09 s, 30 rounds, 1.5 s reload. ±6°, so it misses more with distance | **Ricochet:** bullets bounce off walls twice, +50% damage after each bounce |
| | Shotgun | **Breacher:** same damage, but it sends monsters flying. One thrown against a wall or a tall object takes 6 more and is stunned for 1.5 s. Bosses don't move | **Double barrel:** 2 shells at once, then 1.3 s before the next shot instead of 0.8 |
| | Grapple | **Harpoon:** pulls the monster to you instead of you to it, stunned for 3 s. You still fly to walls, objects and bosses | **Swap:** you and the monster you hook trade places, over anything low. You still fly to walls, objects and bosses |
| | Grenade | **Vortex grenade:** sticks to the first monster or boss it touches, in flight or on the floor, pulls every monster within 90 px to it for 1 s (not bosses), then explodes as usual | **Napalm grenade:** the explosion leaves a circle of flames of its size for 4 s (2 damage a second) |
| Green | Chainsaw | **Cleave waves:** each swing throws a cutting wave 120 px ahead, 3 damage to everything on its way | **Grinder:** +25% damage per hit in a row on the same target, up to ×2.5 |
| | Stim pack | **Rage:** +50% damage and attack speed while it lasts | **Second heart:** if you'd die while it's active, it ends and you come back at 30% health |
| | Shock burst | **Hell's claw:** what the burst hits is dragged backwards with you (not bosses), and moves at half speed for 3 s | **New blood:** the dash ends with 5 HP back |
| | Aspiration | **Exposed:** everything in the pull's radius, bosses included, takes +30% damage from the whole team for 4 s | **Meat shield:** 2 points of shield per monster pulled, up to 16 |
| White | Cyber wolf | **Alpha:** one big wolf with twice your health that bites for 6. Monsters within 160 px that can see it go for it first (bosses don't) | **Martyr:** a wolf explodes when it's killed: 12 damage, 40 px radius |
| | Mine | **Goodbye gift:** a mine that kills at least one monster leaves 10 ammo behind | **Sticky fire:** the explosion leaves a small fire (30 px) for 4 s: 2 damage a second, and monsters in it move 40% slower |
| | Turret | **Second shot:** every 4 s, it also throws a bomb at its target. It does no damage, but leaves a circle (36 px) for 3 s where monsters move 40% slower. Slows don't add up: the strongest one counts | **Tesla:** 90 px range, an arc every 0.6 s that deals 2 damage to 3 monsters at once |
| | Mirror | **Three mirrors:** they make a loop, 1 → 2 → 3 → 1 | **Unexpected help:** every 15 s, a small wolf (base stats) comes out of the last mirror placed and hunts, unless the previous one is still around |
| Purple | Katana | **Parry:** a hit blocked in the defensive stance sends 8 damage back to whoever stands on that side, and your next slash that lands sends a shockwave 120 px ahead, through monsters: 8 damage | **Illusion:** when the slash that ends a dash kills nothing, he's back where the dash started |
| | Clone | **Hidden fuse:** a clone explodes when it's killed (12 damage, 40 px) | **Crossing:** switching bodies sends a shockwave in a straight line between all of them, walls or not: 8 damage to every monster on its way, once every 4 s |
| | Vanish | **Ambush:** you can walk unseen at half speed (no sprint). The slash that breaks it does ×3 | **Dread:** when you reappear, monsters within 110 px flee for 3 s, except bosses |
| | Vision | **Master of strength:** like Master of speed, with +1 katana damage for each kill | **Master of vitality:** like Master of speed, with +1 max health for each kill |
| Gold | Chain | **Domination:** a chained monster takes no damage from the chain, hits the others twice as hard (6 a second) and never comes for you. Not bosses, which take the chain's damage as usual (half) | **Forked chain:** it jumps on to 2 more monsters or allies, 95 px apart at most |
| | Medkit | **Creatine medkit:** the medkit also gives +8 damage per attack for 10 s | **Energizing medkit:** the medkit also gives +20% move and attack speed for 10 s |
| | Ammo | **Crippling ammo:** each attack also slows what it hits by 20%, up to 80%, until 4 s without a hit | **Poisonous ammo:** each attack also poisons what it hits: 2 damage a second more, up to 15, until 5 s without a hit |
| | Forge | **Diamond neurons:** every 4 s, the drones he makes also fire a net that stuns a monster for 2 s; his stasis modules deal 2 damage a second to what they hold | **First principles:** the forge costs 10 credits instead of 30 |

- **×3 bonuses add up**, they don't multiply: an Ambush on top of a Deadly smoke dash is ×5. After a parry, a ring around Purple shows that the next slash sends a shockwave.
- **Special medkits and ammo** are items of their own (`Game.MIXES`): Gold with two versions of a tool makes one item that does both. They can be dropped for a friend. See [Inventory](#inventory) and [Ammo](#ammo).
- **"Per attack"** (`scripts/strike.gd`): the pellets of a shotgun shot are one attack. They share the +8 of the creatine and make one explosion, one slow, one poison. Turrets, mines, wolves and the drone of whoever took the medkit get the +8 too.

## Hidden relics

Every area except the Dormitory holds one relic in its own themed room (see [Hand-designed rooms](#hand-designed-rooms)), always in the same place. Some are behind a [locked door](#locked-doors-and-keys). The locator never points to it, and the minimap only shows it (a gold star) once you've explored that spot. Hold Interact for 1.5 s next to it to take it. That gives **the whole team** a bonus for the rest of the run. In solo, the team is just you. Three of them aren't bonuses but **floppy disks**, the keys to the Dormitory vault (see [The vault and the riders](#the-vault-and-the-riders)).

| Area | Relic | Team bonus | Its room |
|---|---|---|---|
| Laboratory | **Vitality serum** in a specimen cabinet | Max health +20% (Engineer 24, Bruiser 30, Occultist 18). The extra health comes filled. | Open |
| Prison | **Red floppy disk** in a disk reader | Vault key (no bonus) | Open, 4 inmates |
| Cantina | **Espresso machine** on the counter | Move speed +10% | Locked |
| Junkyard | **Overclock chip** in a robot diagnostics rack | Attack speed +20% (every tool's cooldown) | Locked |
| Bridge | **Commander's deflector**, a shield pylon | A shield of 25% of max health. It comes back after 8 s without getting hurt | Locked |
| Asylum | **Blue floppy disk** in a disk reader | Vault key (no bonus) | Open |
| Crypt | **Green floppy disk** in a disk reader | Vault key (no bonus) | Open |

- Each relic can be taken once per run. Once taken it goes dark, and walking up to it shows what it gave.
- What you found shows in the [inventory](#inventory).
- Bonuses from different relics add up. Relic stats live in `Game.RELICS`.

## Devil deals

**Three merchants** wait in each run, always in the **Dormitory**, the **Prison** and the **Asylum**, each behind a [locked door](#locked-doors-and-keys): figures in a black monk's habit, their face hidden by a tarnished brass coin, behind a table covered in money. Each has his own candle-lit room, where no monster starts (they can still follow you in).

- **The deal:** interact with a merchant to see 3 deals (one stat, one skill, and a third of either type), and pick one or walk away (they don't change if you come back). A deal you've already taken never comes up again. You suffer the **malus** first. **After 2 minutes** it turns into the **bonus**, for the rest of the run. The clock is the run's: solo, it only stops while the game is paused.
- **One deal per merchant**, so 3 per run at most. While a malus is on, no other merchant deals with you ("Still on the curse?"): one malus at a time, but bonuses add up.
- **Multiplayer:** each player makes their own deals with each merchant, and only they are affected, except by the maluses marked (T), which hit the whole team (once, even if two players took them).
- Your malus shows in red under the minimap and the room's name, with the time left, and your bonuses in green. Deals are kept in the autosave.
- **From the [shop](#the-shop):** a first deal without malus in every run, a fourth card, other deals on request (once per merchant, none of the first ones comes back), and two contracts that join the draw. In co-op, everyone has the ones they bought.
- The locator never points to a merchant. Once you've explored his spot, he shows on the minimap as a red coin with a gold rim, dimmed once you've dealt with him.

| Deal | Type | Malus (2 minutes) | Bonus (rest of the run) |
|---|---|---|---|
| **Hunter of Titans** (T) | Stats | Boss cooldowns -40% (the pause between attacks too) | +20% damage to bosses |
| **Protein Shake** | Stats | +40% damage taken | +20% max health |
| **Lead Boots** | Stats | -20% move speed | +15% damage |
| **Blunt Blade** | Stats | -30% damage | +10% move speed |
| **Rusty Trigger** | Stats | Tool cooldowns +40% | +15% attack speed |
| **Undying Fool** | Skill | Limited to 1 health | When you die, you come back at once at the area's subway station with half your health (2 charges) |
| **Blind Faith** | Skill | No minimap, full map or locator | Monsters within 220 px always show on the map (not disguised mimics) |
| **Loud Mouth** | Skill | Your noise carries twice as far | Your attacks make no noise (a monster you hit still wakes up) |
| **Marked Soul** (T) | Skill | The Death always knows where you are: it rides toward your area and stays with you | The Death ignores you, unless you attack it (it forgets when it moves on) |
| **Leech** | Skill | Nothing heals you | Every 10th kill heals 1 health |
| **Broken Ankle** | Skill | No sprint | Sprint is ×1.8 instead of ×1.5 |
| **Glass Cannon** ([shop](#the-shop)) | Stats | -50% max health | +30% damage |
| **Blood Money** ([shop](#the-shop)) | Stats | +25% damage taken | +50% credits if the run is won |

- Damage deals count for everything you own: shots, blades, grenades, fire, bolts, mines, turrets and wolves.
- Deals live in `Game.DEALS`, the merchants' places in `ShipMaps.MAPS`, their room in `RoomTemplates.MERCHANT_ROOM`.

## Inventory

Press **I** (controller: **R3**, click the right stick) to open it; the same key, Esc or B closes it. The game goes on meanwhile, solo too: pick your moment.

- **Dropping:** medkits, ammo, shields, overcharge cells, chips and keys have a **Drop** button that puts one (ammo: 10) on the ground, for a teammate or for later. Walk over it to take it back (step away first if you dropped it). It stays there for the whole run, resumed or not (`Game.drops`, `scripts/dropped_item.gd`). What belongs to the whole team and gives a bonus (music tape, disks, relics, cell keys) can't be dropped.
- **99 of an item at most** (`Game.MAX_STACK`): beyond that, it stays on the ground.
- **Gold's special medkits and ammo** share the card of the plain ones: a button on it (1 / 2, 2 / 2...) shows the next kind you carry.
- **Medkits:** use one from the menu, or with **H** (controller: **LT**) without opening it. It isn't spent if you're at full health or if nothing can heal you (a special one is, for what it gives). The button takes the plain ones first. When your health is low, the HUD reminds you that you have one.
- **Ammo:** one button for each tool that runs on it, with what the tool has left, what a load adds and what it costs. Pick any of them, in your hands or not. Reload (R / X) loads the one in your hands once it has nothing left. See [Ammo](#ammo).
- **Shields:** bought from the [drug dispenser](#the-dispensers). Each absorbs 30 damage, and only one can be active at a time: a pale bar left of your health.
- **Overcharge cells:** bought from the [ammo dispenser](#the-dispensers). Each gives +25% to all your damage for 20 s (your turrets, mines and wolves too), one at a time: the time left shows next to your weapon's name. It adds up with the chain of an allied Gold (`Game.OVERCHARGE`, `Player.over_t`).
- **Music tape:** once someone has found it, anyone in the team can start it from here with **Play** (see [The music tape](#the-music-tape)).
- **Collected:** door keys, chips, halves of the cell keys, floppy disks, the mask piece and relics, with what each one does.
- **Devil deals:** your malus and bonuses.
- Medkits, ammo and chips are your own; the music tape, keys, disks and relics are the team's. All of it is kept in the autosave. The code is `scripts/inventory_menu.gd`.

### Lockers

Everything there is to find is in **lockers**: tall, bright blue, the same in every area, the city included. **Only lockers can be searched, and every locker can.** Drawers, desks, shelves, sarcophagi, wrecked cars and the rest are scenery. Stand next to one and press Interact. What it holds opens like the inventory: take things one by one, or press Interact again to take everything, then once more to close. The game goes on meanwhile; online, the first to take something has it.

- **Nine in each area, 15 in the city**, 6 of them out in the streets, against the buildings. The Dormitory has 11: **8 stand together in the storage**, 2 in the trainees' room, and the last, in the sergeant's room, always holds **the key and 10 ammo**.
- **Where they stand** is fixed, by hand, on every map (`scripts/room_layouts.gd`).
- **A whole run**, alone, holds **10 medkits** (1 in each area, 2 in the city) and **130 to 210 ammo** (10 or 20 in each area, 50 in the city). Each teammate adds 10 ammo per area, and a third to what's in the city.
- **Most are empty**, in the city too.
- **Fixed finds:** medkits, keys and the halves of the cell keys are always in the same rooms, which always have a locker. The [music tape](#the-music-tape) has one of its own to be in.
- **Ammo** can be in any of them, anywhere in the area (but Green's and White's cells).
- **A small blue light** glows on what hasn't been searched, a gold one where you left something, none on what's empty. The minimap shows the same, as dots, once you've explored the spot.
- Everything is drawn from the run's seed, and what has been searched or taken stays so for the whole run, resumed or not.
- Relics, floppy disks, safes, the slot machine and what players put down are still out in the open.
- The code is `scripts/stashes.gd` (`stand` puts one down, `fill` hides things) and `scripts/stash_menu.gd`. The host keeps the contents (`Game.loot`, `Game.searched`).

### Ammo

The first tool of each character (pistol, chainsaw, wolf, katana, and their upgrades) never runs out. **All the others do.** Ammo is one single item, and each tool takes more or less of it:

| | Tool | Ammo for one use | Comes with | One load | At most |
|---|---|---|---|---|---|
| Red | Shotgun | 1 a shell | 12 shells | 8 | 24 + the magazine |
| | Grapple | 2 | 5 | 5 | 15 |
| | Grenade | 3 | 3 | 3 | 9 + the one in hand |
| Green | Stim pack | 5 | 2 | 2 | 6 |
| | Shock burst | 2 | 4 | 4 | 12 |
| | Aspiration | 3 | 3 | 3 | 9 |
| White | Mine | 3 | 3 | 3 | 9 |
| | Turret | 5 | 2 | 2 | 6 |
| | Mirror | 4 | 2 | 2 | 6 |
| Purple | Clone | 5 a clone (switching bodies is free) | 2 | 2 | 6 |
| | Vanish | 3 | 3 | 3 | 9 |
| | Vision | 5 a replay (recording is free) | 2 | 2 | 6 |

- **Finding it:** 1 or 2 finds of 10 in each area, plus one for each teammate, and 5 in the city.
- **Loading:** pick the tool in the inventory, or press Reload (R / X) once the tool in hand has nothing left. Each time puts in one load, or less if you can't afford it. Nothing is spent on a full tool or on the first one.
- **What's left** shows under each tool, bottom right, in red at 0.
- An Aspiration that catches nothing, a build that's cancelled and a mirror with no room cost nothing.
- Upgrades and side-grades take the same ammo as the tool. A new upgrade still fills the magazine.
- The numbers are `"cost"`, `"load"` and `"start"` in the tool tables, `Game.AMMO_FOUND` and `Stashes.AMMO`.

### The dispensers

The **drug dispenser** is in the Asylum's pharmacy, the **ammo dispenser** on the platform of the extraction site. Interact with one to spend the credits you've **already earned** in earlier runs:

| Drug dispenser | Price | |
|---|---|---|
| **Medkit** | 50 credits | Gives back 40% of your max health |
| **Shield** | 100 credits | Absorbs 30 damage, one active at a time |

| Ammo dispenser | Price | |
|---|---|---|
| **Ammo** | 50 credits for 10 | For any weapon |
| **Overcharge cell** | 100 credits | +25% damage for 20 s, one active at a time |

Neither sells Gold's special medkits and ammo: only [he](#side-grades) makes them.

They go straight into your inventory. In co-op everyone pays with their own credits. A run saved by a computer is saved again after each purchase, so nothing paid is lost. A green cross (drugs) or an amber cartridge (ammo) marks them on the minimap once explored. The list is `Game.SOLD`, the prices are in `Game.PRICES` and in the Stats menu's shop entry; the code is `scripts/dispenser.gd` and `scripts/dispenser_menu.gd`.

## Minimap

A round minimap sits in the top-left corner:

- It reveals the facility as you explore.
- The area's computer (diamond) and the subway station (cyan square) are always shown, pinned to the rim when they're far away.
- The area's relic (gold star, dim once taken) only shows once you've explored the spot where it stands, and is never pinned to the rim.
- You're the blue arrow. Mines are small green boxes, wolves small cyan boxes, and turrets and mirrors have their own colours.
- Monsters are red dots, shown only while you can see them (your light plus line of sight) or for 5 s after a mine hits them or they destroy one of White's creations.
- Pings flash when a mine goes off (green) or one of White's creations gets destroyed (red).
- The slot machine (a pink square with a gold rim) shows once you've explored its spot.
- A merchant (a red coin with a gold rim) shows once you've explored the spot where he stands.
- The Dormitory vault door (a purple bar) shows once you've explored it, brighter once it's open.
- Locked doors show as bars once explored (gold: any key; light blue: no key needed; green / white: the cells; red: opens when the boss dies).
- [Lockers](#lockers) you've seen but not searched shows as a blue dot, gold if you left something in it.
- **Full-screen map:** press **M** (controller: **Back**) to show the whole explored area with the same markers, in solo or online; press again (or Esc / Start) to close. The game keeps running.

**The room you're in** is written under the minimap (nothing in corridors and streets). The names are in `ShipMaps.NAMES`, which the plans below use too.

## Controls (defaults, all rebindable)

| Action | Controller | Keyboard / mouse |
|---|---|---|
| Move | Left stick | WASD |
| Inventory | R3 (click the right stick) | I |
| Use a medkit | LT | H |
| Use a [stasis module](#gold-unlockable) | B | G |
| Cheer: raise your fist and shake it (teammates hear it, and so do monsters within 160 px) | none (can be set in the options) | C |
| Sprint (on / off, ×1.5 speed) | L3 (click the left stick) | Shift |
| Aim (or [auto-aim](#options-menu)) | Right stick (light aim assist) | Mouse |
| Attack / use tool | RT | Left click |
| Previous / next tool | LB / RB | Q / E, mouse wheel |
| Tool 1 / 2 / 3 / 4 (if unlocked) | D-pad up / right / down / left | 1 / 2 / 3 / 4 |
| Reload early (Engineer), load ammo when empty | X | R |
| Full-screen map (press again, or Esc, to close) | Back | M |
| Interact (hold on a computer or a relic, use the subway console) | A | F |
| Locator: trail to this area's computer (or the subway once it's online) | Y | Tab |
| Pause | Start | P / Esc |

On AZERTY and other layouts, keys are bound by **position**: WASD is ZQSD on an AZERTY keyboard, and menus show the key printed on your keyboard. The map is the exception: it follows the **letter M** on any layout.

### Options menu

Open Options from the title screen or the pause menu:

- **Auto-aim** (ON / OFF, off at first): a helping hand: when the red line passes within 20 px of a monster, your weapon turns to it (`Player.AUTO_NEAR`). It has to be in the light of your flashlight, within 230 px and in your line of sight. If there are several, the one closest to the line is picked. Point with the mouse or the right stick (or walk, on a controller): the beam stays where you point. You still pull the trigger. The Eagle and the grenades go for the same target. It keeps its target until another one is clearly closer to the line, ignores the Reaper and disguised Mimics, and otherwise you aim by hand. Online, everyone has their own setting.
- **Music tape:** the track that [the music tape](#the-music-tape) plays, among those you own. Press to switch.
- **Graphics** (LOW / MEDIUM / HIGH, medium at first): takes effect at once, even in the middle of a run. Text and menus are always sharp, and nobody sees further than the others: line of sight is the same on every setting.

  | | Low | Medium | High |
  |---|---|---|---|
  | Frames a second, at most | 30 | 60 | no limit (follows the screen) |
  | Size of the 3D picture | 60% | 80% | 100% |
  | Smooth edges (anti-aliasing) | no | no | 2x |
  | Flashlight shadows | no | yes, less precise | yes |
  | Lamps lit at once (nearest first) | 3 | 6 | all |
  | Film grain | no | yes | yes |
  | Stains and scratches on characters | no | yes | yes |
  | Relief and shine on the maps | no | yes | yes |
  | Blood and debris | a quarter | half | all |

- **Fullscreen** (ON / OFF).
- **Show the FPS** (ON / OFF): at the bottom left during a run. F3 does the same.
- **Rebinding:** each action has one keyboard/mouse input and one controller input. Select one, then press the new key, mouse button, controller button, stick direction or trigger.
  - Esc cancels the capture, and Delete clears a keyboard binding.
  - If you assign an input that another action already uses, it's removed from that other action.
- **Reset to defaults** (bindings only).
- **Erase all progress** (title screen only; press twice): unlocked characters, credits, everything from the shop, mask pieces, achievements and saved runs. Bindings and the Stats menu's values stay. Handy for tests.

Settings are saved to `user://settings.cfg`. On macOS that's `~/Library/Application Support/Godot/app_userdata/Dead Signal/`.

### Stats menu (balance testing)

Open **Stats** from the title screen to change the stats of every character, monster and boss, and the prices of the shop:

- **Characters:** HP, speed, damage (% of every tool's damage) and attack speed (%).
- **Shop:** the price of a side-grade, a key half, a chest, and everything for the slot machine and the devil deals (0 = free).
- **Monsters and bosses:** HP, speed (% of all their movement), damage (% of everything they deal: hits, shots, globs, pools, trails, drains) and XP.
- Pick an entry on the left, then LEFT / RIGHT on a stat (or the − / + buttons). Hold Shift, or use LB / RB, for steps ×10.
- Changed entries are marked with `*`, and a changed value shows the game's own value next to it. **Reset this one** / **Reset everything** go back to the code's values.

Changes are saved right away to `user://balance.cfg` (same folder as above) and stay after restarting the game: delete that file to clear them all. Online, the host's values rule the monsters; each player's own file rules their character.

## Rules

- **Autosave:** every time a computer comes online the run is saved (solo and online keep separate saves), and again whenever someone uses the slot machine. After a crash, **CONTINUE SOLO** on the title screen, or **CONTINUE SAVED RUN** in the host's lobby, picks it up at that area's station: computers stay online and their bosses gone, relics taken, the vault open (its rider gone if beaten), the resurrection stone used or not, keys, opened doors and safes, and everyone keeps their character, health, ammo, XP, medkits, chips and upgrades (online, players are matched by name). Lockers already searched stay empty. Monsters and White's builds start fresh. The save is deleted when the run ends or a new one starts.
- **Resurrection stone** (Crypt, in the Chapel): online, hold Interact next to it for 2 s to bring back a teammate who died for good (or, if nobody has, one who's down anywhere). They rise at its feet at half health. It cracks after one use.

- **Goal:** bring the 8 area computers online (Dormitory, Laboratory, Prison, Cantina, Junkyard, Bridge, Asylum, Crypt), in any order. A computer is never behind a locked door, and never in its area's boss room: rush the computers for a fast run, or fight the bosses for more credits. Hold Interact for 2.5 s to reboot it. It turns cyan when it's online. Then ride to the [extraction site](#the-extraction-site) and leave with the pod: that's a won run.
- **Health:** depends on the character, shown as the 5-segment bar at the bottom left and by the RIG light on the suit (green → yellow → red). Medkits heal 40% of max health. Monsters never drop any.
- **Ammo:** unlimited for the first tool of each character, scarce for the others (see [Ammo](#ammo)). Guns reload automatically when the magazine is empty (even one you switched away from mid-reload), and Reload (R / X) reloads early.
- **Sprint:** press Shift (L3 on a controller) to run 1.5× faster, and again to walk. *SPRINT* shows next to your health while it's on, and it stays on from one area to the next (`Game.sprinting`). No stamina: it's always there.
- **Hitboxes:** each body is a circle on the floor (`hurt_radius` of a monster), and a shot hits the first one it touches. Melee reach is measured to the edge of that circle.
- **XP and levels:** kills give XP (zombie 1; dog, robot, drone, spitter, patient, screamer, skeleton and wraith 2; mimic 3; boss 12; rider 40). Each level unlocks the next tool. Switch to it yourself with LB/RB. The Engineer's weapons:

| Level | XP | New weapon |
|---|---|---|
| 1 | 0 | **Pistol**: precise (±1.5°), 4 damage, one shot every 0.6 s, 12-round magazine |
| 2 | 8 | **Shotgun**: 7 pellets of 2 damage, wide spread (±24°), one shot every 0.8 s, 4 shells per reload |
| 3 | 24 | **Grapple**: hook that reels you in to whatever it hits (wall, object or monster), 0.9 s cooldown |
| 4 | 50 | **Grenade**: 1 at a time, explodes 1 s after landing, area damage blocked by walls. **Tap** to throw about 130 px ahead. **Hold** to show a landing reticle and aim it (mouse position, or right-stick direction with the tilt setting the distance, up to 220 px), then release to throw there |

## Monsters

- **Shambler (zombie):** slow, dead staff, mechanics and medics with bare, clawed hands. It telegraphs each swipe (0.45 s wind-up), lurches faster when close, and groans when it notices you.
- **Hell dogs:** come in **packs of 3** (Dormitory, Prison). A leader wanders and the others follow. When one notices you, the whole pack comes. Each dog sprints, crouches, then lunges in a straight line (2 damage). When it catches you it holds on for 0.6 s and shakes its head to tear the flesh off: that hurts no more than the bite, and it lets go if you get away.
- **Mutated hound:** bigger, red, faster, tougher, and bites for 3. Some guard rooms, others burst out of vents (see [Vent bursts](#vent-bursts)).
- **Undead babies** (laboratory): fast and fragile, green, with a faint glow of their own so they can be told from the dark floor (still only where you can see them), bite for 1, give no XP. They wait in the dark until they notice you.
- **The Banshee** (Laboratory boss, a failed experiment): 216 HP. Floats around her room and keeps her distance. When she sees you she screams and births 3 babies every 3.5 s (up to 8 alive), and every 7 s she throws a **silk trap** in a line: whoever it catches is dazed for 1.5 s and gets 4 mechanical spiders on them (shots don't stop it: dodge it). Her arms hang; both go up when she screams, one points at you when she throws. Below 40% HP she enrages: faster, every 8 s she **dashes** 95 px to her left or right and throws a silk trap at once from there, she births **fury babies** (twice the health, speed and bite) that leave a pool of rot for 2 s when they die (half speed, 1 damage a second), and when the silk trap catches someone, every baby within 140 px pounces on them. She never leaves her room.
- **The Prisoner** (Prison boss): huge executioner with an iron cage over his head and a giant cleaver. He has 360 HP, walks slowly, and swings very slowly (1.2 s wind-up), but hits for 8 at arm's length, and each swing sends **three waves** ahead of him in a fan (4, walls stop them): slip between two of them. He also **throws his cleaver** in a straight line (5, through players): it lands on the floor, he runs to it at 4 times his speed, then takes 1.5 s to wrench it out. He can't attack until he has it back: that's the moment to hurt him. When you keep your distance he does a **run and smash**: a 2 s wind-up (red ring), then he runs at you at twice his speed for up to 3 s; if he reaches you, his punch stuns you for 2 s (8 s cooldown). Below 40% HP he enrages: faster, and he swings the cleaver twice before recovering. Enraged, when he drops below 10% he screams and heals back to 40%, twice per fight. He shrugs off stuns, can't be pulled or teleported, and never leaves his room.
- **Sentry robot** (junkyard): slow security bot that keeps its distance and strafes. It locks on (its eye turns amber and it whines for 0.6 s), then fires a 3-round burst of red bolts (1 each). Sparks instead of blood, and it blows up when it dies.
- **Turret drone** (junkyard): fast and fragile (3 HP), comes in pairs. It circles you about 85 px away and rakes you with 6 quick shots (half a point each), then circles again. It follows corridors like everything else.
- **Spitter** (bridge): purple alien that keeps its distance and lobs acid globs where you're heading. The landing spot is marked on the floor while the glob flies. Each glob leaves an acid pool for 4 s that burns players (half a point about once a second).
- **Mimic** (bridge): looks exactly like the supply crates around it. It doesn't move, isn't on the minimap, and gunfire doesn't wake it. When someone comes within about 3 tiles, or it gets hit, it splits open, shrieks, and rushes them to bite for 1.5. Real crates block bullets; a mimic takes the hit and wakes up. Aim assist, wolves, turrets, seeker mines, mirrors and the aspiration ignore a mimic until it's revealed.
- **The Foreman** (Junkyard boss): 360 HP cargo-loader mech. It sweeps an arc of bolts across you with its rotary gun, launches 2 turret drones (up to 3 alive), and stomps when you're close (watch the red ring). Below 50% HP it overheats: faster, with wider sweeps. It never leaves its room.
- **The Ravener** (Cantina boss): a huge green mutant hound with no lair: it prowls the whole area, from room to room, until it finds you, then never lets go. 144 HP, little for a boss, but the worst bite in the facility. **Heavy bite:** 7 damage, instantly, to whoever is within reach, then he shakes them for 0.6 s (no more damage): keep away. **Pounce:** it crouches (red ring closing in), charges, then leaps where you stand (a ring marks the spot) and bites for 9: run sideways when it takes off. In between it circles you at a distance. Below 50% HP it enrages: faster, a shorter crouch, and two pounces in a row.
- **The Brood Queen** (Bridge boss): 384 HP alien matriarch. She lobs 3 acid globs on and around you, and charges in a straight line after rearing up (red ring), slamming for 2. Below 50% HP she gets faster, lobs 5 globs, and goes to her cocoons more often. **Five big silk cocoons** stand along the walls of her room, 2 spitters and 6 mechanical spiders trapped in each: she rushes to the nearest one at 3 times her speed (a green ring marks it) and tears it open in 1 s to set them on you. Once each, and she waits while too many are alive (`scripts/cocoon.gd`). Destroy one first (100 HP, any weapon: `scripts/cocoon_hull.gd`) and what's inside dies with it. **Ceiling drop:** she climbs out of reach, her shadow follows you for 2 s, turns red, and she crashes there for 5: keep walking. **Feeding** (below 50%): she runs to one of her spitters and eats it to heal 10%; kill it before she's done. She never leaves her room.
- **Straitjacket patient** (asylum): shuffles toward you, shakes for half a second, then charges headfirst in a straight line and hits for 1.5. If it misses and slams into a wall, it's dazed for 1.4 s.
- **Screamer** (asylum): a frail patient that never attacks and keeps its distance. When it sees you it raises its arms (yellow ring) and shrieks: everyone inside the ring who can see it is frozen for 0.8 s (no moving, no tools), and every monster within earshot comes running.
- **Skeleton archer** (crypt): keeps its distance, draws its bow for 0.7 s and looses a bone arrow (2 damage). The first time it dies it collapses into a pile of bones and gets back up 4 s later at half health, unless any hit finishes the pile off.
- **Wraith** (crypt): a ghost that drifts straight at you through walls and senses you through stone. In contact it drains half a point every 0.8 s and heals itself by as much. Bullets still stop at walls, so shoot it once it's in the open.
- **The Head Doctor** (Asylum boss): 372 HP. Fires fans of 3 syringes (1 health a second for 3 s, and half speed for 2 s), lunges with his orbitoclast for 2.5 when you're close (red ring), and **rings a bell**: 2 of the area's inmates come running from off the screen, and the shutters open for them (`World.call_in`). Below 50% HP he gets faster, fires 5 syringes that take 2 health a second, and the bell brings 4. He never leaves his room.
- **Skeleton mage** (raised by the Lich): 40 HP, hooded skeleton with an ice staff. It keeps its distance and, while you're within 140 px and in its sight, drains 0.5 HP a second from you (a blue beam; no knockback, it ignores invincibility frames) and gives half of it to the Lich. Mages crumble when the Lich dies.
- **The Lich** (Crypt boss): 384 HP. Casts a **frozen trail**: a line of ice races from his staff toward you and stays on the floor for 4 s; inside it you move at half speed and take 1 damage a second. He **raises 2 skeleton mages** (up to 4 alive). If you crowd him or hit him hard, he vanishes in a purple flash and reappears elsewhere in his tomb, at most once every 6 s (he can't be hurt while blinking). Below 50% HP he gets faster, his trail turns to deep frost (1.5 damage a second, 70% slow) and ends in a big circle of ice, and he raises 4 mages at a time (up to 6 alive). He never leaves his room.
- **The riders of the apocalypse** (the Dormitory vault): Conquest, War, Famine and Death; see [The vault and the riders](#the-vault-and-the-riders).
- **Meat-bag guardian** (Dormitory boss): 240 HP. It sleeps until you enter its room. Its belly maw swells for 3 s (a green ring closing in), then fires a bile volley (5 globs, 4 each), at most every 8 s. When you're close it does a belly slam for 8 (watch for the red ring), at most every 10 s. Below 40% HP it enrages: faster, cooldowns cut by a quarter (volley 6 s, slam 7.5 s), wider volleys (8 globs), and 1.5 s after each volley the globs turn and fly at where you are now. It never leaves its room.

Noise matters: gunshots and explosions wake every monster within earshot, but not a boss in his own room: he only wakes when someone steps in, or hurts him (`Enemy.minds`). Melee and the grapple are quieter.

## Areas and the subway

The facility has 8 areas, and the subway ends in a city: the [extraction site](#the-extraction-site). Each one is its own scene with its own fixed map, look and monsters:

| Area | Look | Monsters | Boss (in his own room, but the Ravener) |
|---|---|---|---|
| **Dormitory** (start) | metal plates, bunk beds, lockers, warm and red lamps, a sealed vault | zombies, 1 dog pack | **Meat-bag guardian** (and a rider of the apocalypse in the vault) |
| **Laboratory** | clinical white tiles: the front office of an administration (counters, waiting seats, queue ropes), an operation room, an innovation room full of green-glowing specimen tanks, and a kindergarten with a few stains of black blood | undead babies, mutated hounds, a few zombies, White in his cell | **The Banshee** (216 HP) |
| **Prison** | stone floors, bars on the walls, a warden's office, two lines of solitary cells, an interrogation room, a rest room with its card tables, cold blue tint | inmates (zombies), 1 dog pack, 3 mutated hounds on the key, Green in his cell | **The Prisoner** (360 HP) |
| **Cantina** | one huge checkered hall: a "Welcome" carpet at the way in, two rows of long tables, the slot machine and the computer against the north wall, and a kitchen in its north-east corner (fridge, sink, stoves, serving counter) that can be walked into from the west; a white cool room where wrapped carcasses hang from ropes, a smokers room, a poker room; the same checkered floor everywhere but in the cool room and the metro, warm tint | 20 zombies and 4 mutated hounds in the hall, more in the side rooms | **The Ravener** (144 HP), which roams the whole area |
| **Junkyard** | packed dirt, rusty sheet-metal fences, a truck loaded with wrecks in the middle of the yard, the guardian's wooden cabin, leaking drums of the pollution zone, a workshop | sentry robots, pairs of turret drones, a few zombies | **The Foreman** (360 HP) |
| **Bridge** | dark blue plates with a little alien resin, a research computer, a launch control room, supply crates, blue and violet lamps | spitters, mimics hiding among the crates, a few zombies | **The Brood Queen** (384 HP) |
| **Asylum** | the [drug dispenser](#the-dispensers); an old hospital: yellowed plaster over dark wood panelling, bricks showing here and there, tall barred windows with a pale light behind them, barbed wire nailed to the walls, amber lamps. A reception, three cells (a restraint chair, a bathtub), a pharmacy whose light keeps failing, brains in jars, a day room with a gramophone, an operating theatre. A long trail of dry black blood runs out of cell 2 to a body in the corridor | straitjacket patients, screamers | **The Head Doctor** (372 HP) |
| **Crypt** | a cathedral under the city: pointed arches, stained glass that colours the floor, red carpets, banners, candelabras, graves dug in the walls, sarcophagi, a throne of bones, and 27 stone angels that turn to you when you look away | skeleton archers, wraiths, and 24 zombies in the locked cemetery | **The Lich** (384 HP, with his skeleton mages) |

- **Subway:**
  - Every area starts at its subway station: a track along the north wall that runs into a tunnel at each end, a parked car, the platform and a route console.
  - Interact with the console to open the **subway map**. It looks like a neon network on the screen of an old terminal, to match [the menus](#the-menus-look). Your station glows red, the stations one ride away are green, and the ones further down the lines are grey; yellow brackets show the one you're picking. A small cyan square marks an area whose computer is online.
  - You can only ride to a green station. Pick one with the mouse, or with the stick / arrow keys and Interact (A / Enter), then ride the subway. The next area is built during the ride, which lasts until it's ready (2.2 s at least): the whole team stands in the carriage while the tunnel rushes past (`scripts/view/ride_scene.gd`), and a line below shows how far you are.
  - The line starts at the Dormitory, goes to the Cantina, then forks in two:

    ```
                          Prison —— Bridge —— Junkyard
                         /                            \
    Dormitory —— Cantina                                Extraction site
                         \                            /
                          Laboratory —— Asylum —— Crypt
    ```

    - **Line A:** Dormitory – Cantina – Prison – Bridge – Junkyard – Extraction site
    - **Line B:** Cantina – Laboratory – Asylum – Crypt – Extraction site
  - You can travel anytime (online, [the whole team goes](#how-it-plays)). The network lives in `Game.SUBWAY_LINES`, and the map layout in `Game.STATION_POS` (the bends of the lines in `SubwayMenu.BENDS`).
- **Kept as you left it:** each area is built the first time you visit and then stays in memory. Dead monsters stay dead and your computer progress stays. White's builds (mines, turrets, mirrors, wolves) don't: they vanish when White leaves the area.
- **Carried between areas:** your health, ammo, XP and level.
- **Cantina hall:** a hall zombie only leaves the hall once it has seen you or been hit; gunshots alone only make it stir.
- **Locator** (Y / Tab): shows the way to this area's computer, or to the subway once it's online. In the city it shows the way to the pod. It never shows the relic.
- **On the minimap:** the station is a cyan square and the computer is a diamond. The extraction pod is a ringed dot, shown from the start once all computers are online.

## The extraction site

The last map (`city` in the code): a big abandoned city that the desert is taking back, at the end of both subway lines, with no computer, no boss, no merchant and no Death. Only zombies and hell dogs, roaming the streets and the buildings one can walk into: a supermarket, a police station, a diner, a hospital, a park, and [a room for the dead](#the-memorial).

- **The wall:** a concrete wall bars the way out of the station. It sinks into the ground 3 s after a survivor gets there with all 8 computers online. You can ride there earlier, but not go any further than the platform.
- **Loot:** 2 medkits and 5 ammo finds (50), against 1 medkit and 1 or 2 ammo finds in the other areas; a third more for each teammate. They're in the [lockers](#lockers) of the buildings and of the streets (`Stashes.CITY`).
- **The ammo dispenser** is on the station's platform, past the train, so on this side of the wall: a last chance to [stock up](#the-dispensers).
- **The pod** stands in the middle of the landing pad, south-east. Hold Interact next to it for 1.5 s to call the extraction. Those of the city's monsters who are far from everyone go away, to make room for what comes.
- **Hold the circle for 2 minutes:** the countdown only runs while at least one living player stands in the circle (about 9 tiles around the pod). With nobody in it, it turns red and waits.
- **Waves:** one every 11 s, from one side of the square at first, then from all of them. They run faster than you walk. Numbers in [STATS.md](docs/STATS.md#the-extraction). They don't stop once the pod is ready.
- **Defend the pod:** it has **200 HP** (the bar under the countdown), and from the call on the dead are after it, not you. Stand on a monster's way and it goes for you, but for 4 s at most, then it's back on the pod (`Enemy._goes_for_pod`). A warning is given at 50% and 25%, and it smokes. If it's destroyed, **the run is lost**, wherever the players are; the pod can still be destroyed once it's ready, until it takes off. An alpha wolf or a decoy still draws them, and White's builds near them too.
- **Climb aboard:** at 0:00 the hatch opens. Press Interact next to the pod to get in: nothing can hurt you there. It takes off once every living player is aboard, wherever they are. Downed teammates can be brought back up first; those left down or dead share the win.
- **The run is won** when the pod has flown away. The autosave is kept until then: made with the last computer, it lets you try the city again after a crash, not after a death.
### The memorial

A quiet room south-west of the city, open, with no monster in it: a black stone, *In memory of the fallen ones*. Interact with it to offer credits you've saved, 100, 1,000, 10,000 or everything at once. What you give is kept from run to run (`user://progress.cfg`) and never comes back.

- Once **100,000 credits** have been given (`Game.PRICES`, "memorial" in the Stats menu's prices), **Gold** stands in front of it in your **next run**. Talk to him: *"I won't fight you. This is not who I am anymore. Let's escape this hell together."* He's then [playable](#gold-unlockable) from your next run on.
- **Online**, everyone has their own total. If one player has paid, everybody sees Gold, but only those who have paid unlock him.
- Code: `scripts/memorial.gd`, `scripts/memorial_menu.gd`, `scripts/gold_npc.gd`.

### Its code

- The pod: `scripts/extraction.gd` (states, countdown, waves, its health), `World._pave` and `World._city_dressing` (streets and what lies in them), `View3D._facade` and `View3D._roof` (buildings), `View3D._sand` (dust and drifts, piled up against the walls), `Bake.dust` (sand on the props), `View3D._tick_wind` (sand in the wind), `Props3D.pod`.

## Locked doors and keys

- **Keys** are in the [lockers](#lockers) of fixed rooms. Once taken, a key joins the team's keys (see the [inventory](#inventory)). **Any key opens any locked door**, in any area, and is used up. There are 8 keys for 8 doors, but not always in the same area: the Cantina has 1 key for 2 doors, the Laboratory 1 key and no door.
- **To open a door:** hold Interact next to it for 1 s. It stays open for the rest of the run.
- **Doors without a key:** the two of the Cantina's cool room the three exits of the Laboratory's hall and the guardian's cabin of the Junkyard are only shut. Press Interact to open one; it stays open too (`"key": "free"` in `ShipMaps`, light blue on the minimap and the plans).
- **Behind a locked door**, or one of those, monsters only appear when it opens, so they cost nothing until then.
- **Sealed doors** (red lock: Bridge, Junkyard, Crypt) take no key: they open when the area's boss dies.
- **The green cell** (Prison) and **the white cell** (Laboratory) need their own two-part keys: see [Green and White](#green-and-white).
- **Safes:** one behind a locked door in the Cantina, one in the Bridge's sealed room, behind the boss. Hold Interact for 3 s to crack one: **100 credits** each at the end of the run. The commander's own safe (Bridge, behind the locked door) is searched like a locker (`LootSafe`): the area's medkit, 10 ammo and 50 credits.

| Area | Keys | Locked doors |
|---|---|---|
| Dormitory | 1 | Merchant |
| Cantina | 1 | Espresso machine; safe |
| Prison | 1 | Merchant (and the green cell) |
| Laboratory | 1 | (the white cell) |
| Bridge | 1 | Commander's deflector (and a safe behind the boss) |
| Junkyard | 1 | Overclock chip |
| Asylum | 1 | Merchant |
| Crypt | 1 | The cemetery |

- **The cemetery** (Crypt, east of the chapel): rows of graves around a mausoleum, and the area's **medkit** in a locker. Opening its door wakes the 24 zombies in it: they all run out at whoever opened it (52 to 70 px/s, a survivor runs at 82). `World._let_out`; in a resumed run whose door is already open, they're ordinary zombies.

## Green and White

Green (the Bruiser) and White (the Occultist) start locked away. Each has a cell with its own key, in **two halves**:

| | Cell | First half | Second half |
|---|---|---|---|
| **Green** | Prison | Shop, 400 credits | Crypt, behind the Lich |
| **White** | Laboratory | Shop, 400 credits | Junkyard, behind the Foreman |

- **Both halves are kept for good**, even if the run is lost. The one in the facility goes to everyone in the run. They show in the inventory; a complete key isn't used up if you lose the fight: you can try again next run.
- **Opening a cell** (hold Interact for 1 s): he's in there killing the monsters locked up with him. When they're all dead, or as soon as you hurt him, he turns on you and hunts you through the whole area.
- **Beating him** makes him playable for good, for everyone in the run, win or lose. He counts as a boss: +20 credits at the end of the run.
- **On later runs** his cell stays open.
- **In multiplayer,** one player with the whole key is enough to open a cell. It only starts open once everyone in the team has beaten him.

| Rival | HP | Attacks | Below 50% |
|---|---|---|---|
| **The Bruiser** | 600 | **Chainsaw:** cuts whatever stays in front of him (2). **Stim:** ×1.7 speed for 3.5 s, heals a little. **Shock burst:** a green ring closes in, then a blast (4) throws you back. **Aspiration:** a wide ring closes in for 1 s, then drags everyone inside to him, dazed. | Faster, attacks come back sooner, the aspiration leaves flames |
| **The Occultist** | 456 | Keeps his distance and lets his creations fight: a **cyber wolf** (2, one at a time), a **turret** (1.5 a shot), **mines** (3, and half speed for 2 s). Get close and he steps through a **mirror**. They can all be destroyed, and die with him. | Three wolves, two turrets, more mines |

- The shared code is `scripts/rival.gd`, the prices and places are in `Game.RIVALS`, and each player's halves and unlocks are in `user://progress.cfg`.

## The Death

A grim reaper roams the facility. It can't be killed, and its only job is to make you afraid of meeting it.

- **Where it is:** it starts somewhere away from the Dormitory and the Cantina. Every 2 minutes it moves on to one of the stations next to its own on the subway map, wherever the players are. 3 s before it leaves, it stops where it is and black smoke gathers around it: it's about to vanish (and won't attack meanwhile). It keeps going along the line rather than turning straight back to the area it just left (except at the end of a line; it never goes to the extraction site), so leaving an area it's in really leaves it behind for a while.
- **Arriving:** when it reaches your area (or you ride into its area), it appears in a room away from everyone (never the station). The Death never shows a message: you hear a sharp **gasp**, then slow, tense music fades in and keeps playing until it leaves.
- **Hunting:** it drifts around the area, even far from you, until it sees someone. Then it runs at them at speed 70, a little slower than a survivor (82), so you can outrun it. If it reaches you, it raises its scythe for 3 s (a ring closes in) and swings: anyone still within 18 px, in its sight, takes 200 damage, through shield and invincibility: you drop at once. Then it stands over its victim for 4 s before hunting again, so a team standing together gets time to scatter instead of dropping one after another (down in multiplayer, where a teammate can still revive you; the end of the run in solo).
- **Never held up:** if something in its way keeps it on the same spot for 4 s, it vanishes in black smoke and comes out of another cloud 3 to 7 tiles further, toward its prey, but never within 40 px of a survivor. Nothing hurts it in between (`Reaper._check_held`, `_way_past`).
- **Fighting back:** 100 damage knocks it down for 5 s (it slumps, scythe on the floor). Then it gets up at full strength and hunts again. It's never knocked back, pulled or teleported, and gives no XP.
- The hop timer is `Game.DEATH_HOP`, and its behaviour lives in `scripts/reaper.gd`.

## The vault and the riders

The Dormitory holds a sealed **vault**, south of its west corridor: a big hall walled off inside its room, with one heavy door.

- **The keys:** the door has three slots for the **red** (Prison), **blue** (Asylum) and **green** (Crypt) floppy disks. Each disk the team finds lights its slot. With all three, hold Interact at the door for 2 s to slot them in; the door slides open for good. The disks are all it takes: no normal key is needed on the way.
- **The rider:** one of the four riders of the apocalypse waits inside, asleep until the door opens. He never leaves the hall and, like every boss, heals 20% of his health per second while nobody is inside. Four round pillars stand in the hall to break charges and line of sight. Nothing moves a rider, and each is worth 40 XP.
- **Which rider:** the riders come in order, one per run, by how many mask pieces you've saved: Conquest, then War, then Famine, then Death.

| Rider | HP | Attacks | Below 50% |
|---|---|---|---|
| **Conquest** (white horse; crowned archer in ivory and gold, plates like laurel leaves, long curly white hair) | 1,440 | **Volley:** a fan of 7 gold arrows (1.5 each). **Charge:** rears up (red ring), then gallops in a straight line, trampling for 5. **Arrow rain:** red rings on and around you; arrows land there 1.1 s later (2 each). | Faster; two fans of 9 arrows; charges twice in a row; calls 2 hell hounds every 12 s (up to 4) |
| **War** (red horse, horned knight, great sword) | 1,680 | **Sweep:** a red cone flashes, then his sword sweeps it (3). **Leap:** a ring marks a spot near you; he lands there (3 under him) and leaves a ring of fire that burns for 4 s. **War horn:** calls 3 zombies (up to 6). | Faster; every sweep comes twice; patches of the floor glow, then burst into fire for 5 s |
| **Famine** (black horse, hooded rider with scales) | 1,680 | **Weighing:** a sickly ring closes in, then a pulse drains 1 HP from everyone inside (120 px) and heals him 25 for each. **Grain clouds:** rotten grain on and around you, half speed inside for 6 s. | Faster; **all healing in the hall is halved** (medkits, stim, medic turret, regen); calls 3 undead babies every 10 s (up to 6) |
| **Death** (pale horse, the reaper) | 1,920 | **Scythe sweep:** a wide arc for 4 (it hurts here, it doesn't kill). **Ghost charge:** rears up, then charges straight through the pillars (4). **Raise:** calls 2 wraiths (up to 4). **Reaping mark:** marks a player; unless the team deals him 60 damage within 5 s, that player drops to 1 HP. | Faster; blinks around the hall like the Lich; **the lights die**, leaving only flashlights |

- While Death the rider is awake, the roaming Death is gone from the facility; it comes back once he falls.
- **The purple mask:** beating the rider gives the team a **piece of the purple mask** (shown in the inventory). It's only kept if the run is **won**: the end screen then says *Mask piece saved*, and the title screen shows the pieces you have.
  - Saved pieces live in `user://progress.cfg`. In multiplayer each player keeps their own progress, and the vault holds the rider that comes next for the host.
- **Purple, the last fight:** with all four pieces saved, the vault holds **Purple** himself, fully upgraded (2,400 HP). He dashes and slashes out of a charge (purple ring) and leaves smoke where he lands, splits into two clones (120 HP each; they vanish when he dies), fades out and slips toward you unseen before reappearing with a cut (hitting him brings him back), and throws nets: whoever is caught is dazed and gets 4 mechanical spiders on them (shoot the net in flight to tear it). Below 50% he's faster, dashes twice in a row and calls his clones back sooner.
  - Beating him **unlocks Purple as a playable character** right away, for everyone who was in the run (saved in `user://progress.cfg`). After that the vault keeps Purple, with no new reward.
- The riders live in `Game.RIDERS`, the keys in `Game.VAULT_KEYS`. Shared rider code is `scripts/rider.gd`; each rider has his own script.

## Credits

Each run pays **credits**, in full if it's **won** and half if it's **lost**, kept between runs and shown at the end screen and in [the shop](#the-shop), where they're spent.

| Time until the pod takes off | Credits |
|---|---|
| Under 5 min | 800 |
| Under 8 min | 250 |
| Under 13 min | 100 |
| Under 18 min | 50 |
| 18 min or more | 30 |

The clock (`Game.run_time`) stops when the pod takes off, so the city and its 2 minutes count.

- **Bosses:** +20 per boss killed, Green and White included. Killing **every area boss** (all 8) multiplies the boss credits by 1.5.
- The vault's boss (a rider or Purple) is optional: not needed for the ×1.5, but he pays 20 too, and the ×1.5 applies to him.
- **Safes** (Cantina, Bridge): +100 for each one cracked, +50 from the commander's.
- **Blood Money** (a [devil deal](#devil-deals)), once paid: +50% on the whole total, for the player who took it.
- Rebooting a computer without killing the area's boss pays nothing for that boss, unless you beat it before you leave.
- **Music tape:** 10 per monster killed while it plays, always paid in full (Blood Money doesn't raise them).
- **Lost run:** 50% of the credits for bosses and safes. The time bonus only counts for the share of the computers you brought online (4 of 8 = half of it), before the 50%: dying right away pays nothing. Blood Money needs a win.
- In multiplayer, every player still connected at the end gets the full amount, on their own machine.
- Quitting to the title pays nothing: a saved run pays when it ends. Credits live in `user://progress.cfg`, the amounts in `Game.CREDITS_*`.

## The music tape

Each run hides **one music tape** in a random room of a random area: always a room you can walk to without a key, never one that already holds something. It's in a [locker](#lockers).

Taking it starts nothing: it waits in the team's [inventory](#inventory). Press **Play** there when the moment is right and its track plays, for **4 minutes**. Until it ends:

- **every monster killed pays 10 credits**, kept in full at the end of the run, won or lost;
- **+20% move, attack and reload speed**.

- **The track** is the one picked in the [options](#options-menu). *Blood Rain* is there from the start; *Bone Saw*, *Black Plague*, *Night Shift*, *Last Train Out* and *Afterglow* are in [the shop](#the-shop).
- **Multiplayer:** anyone can press Play, the whole team gets the bonuses and the credits, and each player hears their own track.
- The time left and the credits earned show under the computers, top right. It goes on during subway rides. When the game is paused (solo), the music plays on but the time left waits; if the track ends first, it starts again. The track is loud on purpose (`Sfx.TAPE_DB`): the hum of the area stops, and a limiter on the output keeps shots and music from crackling together. The Death's own music stays silent meanwhile (you still hear the gasp).
- It's kept in the autosave, played or not, time left and credits included.
- Code: `Stashes._hide_tape`, `Game.TAPES` / `TAPE_*`, `Sfx.play_tape`. The tracks are `assets/music/<id>.ogg` (`metal_2` Blood Rain, `metal_1` Bone Saw, `phonk_1` Black Plague, `phonk_2` Night Shift, `synthwave_1` Last Train Out, `synthwave_2` Afterglow), all exactly 4 minutes: free tracks supplied by hand, cleared of their vocals, slowed down a touch and extended. **Their authors and licences still have to be written down here.**

## The shop

Open **SHOP** from the title screen. Everything bought there is yours for good, on this machine.

| For sale | Price | What it does |
|---|---|---|
| **Side-grade** | 1,000 | The other version of a tool's upgrade, for a character you've unlocked (see [Side-grades](#side-grades)). 8 per character |
| **First half of a cell key** | 400 | Green's or White's. With the half lying in the facility, it opens his cell (see [Green and White](#green-and-white)) |
| **Soldier kit** | 4,000 | You start every run with **2 medkits and 30 ammo** in your inventory (online, for whoever owns it) |
| **Second chance**, **Third chance** | 1,000 each | One reroll at the [slot machine](#skill-upgrades) each, every run |
| **Loaded machine** | 3,000 | Every spin of the slot machine costs 1 chip less, every run |
| **Loyal customer** | 2,000 | The first deal of every run has no malus (see [Devil deals](#devil-deals)) |
| **Second offer** | 1,000 | Once per merchant, ask him for other deals |
| **Fourth card** | 1,600 | Merchants show 4 deals instead of 3 |
| **Contracts:** Glass Cannon, Blood Money | 600 each | A new deal that merchants can offer you |
| **Music tapes:** Bone Saw, Black Plague, Night Shift, Last Train Out, Afterglow | 600 each | Another track for [the music tape](#the-music-tape), to pick in the options |
| **Chest** | 2,000 | 3 different things from this shop, at random |

- **The chest** can give anything in the shop, the Soldier kit and the Loaded machine included, but never something you already own. It needs at least 3 things left to give: with only Red unlocked, there are 24 in all (his 8 side-grades, the 2 key halves, the Soldier kit, the 3 slot machine perks, the 5 devil deal items and the 5 tapes).
- **Trying other prices:** the [Stats menu](#stats-menu-balance-testing) has a **Shop** entry with all the prices. At 0, everything is free. What you buy that way stays bought: **Erase all progress** in the options takes it back, with everything else.
- **Planned:** character skins, and items that open hidden rooms.
- What's for sale is in `Game.shop_items()`, the prices in `Game.PRICES`, the screen in `scripts/shop_menu.gd`.

## The daily gift

Once a day, a **small safe** waits on the platform of the title screen. Open it and it gives **one thing from the shop**, at random, for good.

- **A new day starts at 6 AM**, on this computer's clock (`Game.GIFT_HOUR`). One safe a day; what isn't opened is lost.
- **The 7th day in a row**, it's a **regular safe** with **3 things**. Then the count starts over. A day without opening the safe also brings it back to day 1.
- It can be anything in the shop, the Soldier kit and the Loaded machine included, for the characters you've unlocked, never something you already own. Once nothing is left, each thing is replaced by **500 credits**.
- Kept in `user://progress.cfg`; **Erase all progress** resets it, with everything else.
- Code: `Game.open_gift` and `Game.GIFT_*`, `scripts/title.gd`, `TitleScene.show_safe`. What comes out shows in `scripts/won_menu.gd`.

**Opening it** is a show of its own, the same for the small safe, the regular one and the shop's chest (`scripts/won_menu.gd`): it shakes, its door flies open on a rain of coins, and each thing is drawn on a slot machine reel, one stopping after the other, over a casino tune (`assets/music/casino.ogg`). 4 s for one thing, 6 for three; any button skips to the end. What's inside is already yours when it starts. The tune and the sounds of the reels are ours, made by `tools/gen_casino.py`.

## Achievements

**60** of them, listed under **ACHIEVEMENTS** on the title screen with their picture and, for those that count something, how far you are. When one is unlocked, a card slides in from the bottom right corner: title, picture, what it was for. Several at once wait for their turn. They're the game's own for now, to be linked to Steam later with the same ids. (Steam allows 100 achievements to a new game.)

| Achievement | How | Id |
|---|---|---|
| Heartburn | Kill the Meat-bag Guardian | `boss_boss` |
| Bad Dog | Kill the Ravener | `boss_ravener` |
| Early Release | Kill the Prisoner | `boss_prisoner_boss` |
| Quiet, Please | Kill the Banshee | `boss_banshee_boss` |
| Regicide | Kill the Brood Queen | `boss_queen` |
| Laid Off | Kill the Foreman | `boss_foreman` |
| Second Opinion | Kill the Head Doctor | `boss_doctor` |
| Rest in Pieces | Kill the Lich | `boss_lich` |
| Out of Fuel | Beat the Bruiser in his cell | `boss_green_boss` |
| Broken Mirror | Beat the Occultist in his cell | `boss_white_boss` |
| Conquered | Kill Conquest, the first rider | `boss_conquest` |
| Peace Treaty | Kill War, the second rider | `boss_war` |
| Full Stomach | Kill Famine, the third rider | `boss_famine` |
| Death of Death | Kill Death, the last rider | `boss_pale_rider` |
| Unmasked | Beat Purple in the vault | `boss_purple_boss` |
| Heavy Machinery | Unlock the Bruiser | `char_green` |
| Good Company | Unlock the Occultist | `char_white` |
| Behind the Mask | Unlock the Assassin | `char_purple` |
| A Fallen Emperor | Unlock Gold | `char_gold` |
| First Blood | Die for the first time | `death_1` |
| Old Habits | Die 20 times | `death_20` |
| Signal Received | Escape for the first time | `win_1` |
| Frequent Flyer | Escape 20 times | `win_20` |
| Overtime | Escape with the Engineer | `win_red` |
| Bulldozer | Escape with the Bruiser | `win_green` |
| Creature Comforts | Escape with the Occultist | `win_white` |
| Clean Cut | Escape with the Assassin | `win_purple` |
| The King Returns | Escape with Gold | `win_gold` |
| Window Shopping | Own 10 things from the shop | `shop_10` |
| Sold Out | Unlock everyone and own everything in the shop | `shop_all` |
| Safe Cracker | Crack a safe in the facility | `safe_1` |
| Inside Job | Crack 20 safes in the facility | `safe_20` |
| Press Play | Play a music tape | `tape_1` |
| Mixtape | Play every music tape | `tape_all` |
| Untouchable | Escape without ever losing health | `no_hit` |
| Hanging by a Thread | Escape with 1 health left | `one_hp` |
| Blink and Miss It | Kill a boss less than 4 seconds after its first wound | `boss_fast` |
| That Was Quick | Die less than 4 seconds after a boss fight's first blow | `dead_fast` |
| Full Sweep | Kill all 8 area bosses in one run | `sweep` |
| Express Line | Escape in under 5 minutes | `express` |
| Pacifist-ish | Escape without killing any area boss | `pacifist` |
| Bare Essentials | Escape using only your first tool | `basics` |
| No One Left Behind | Escape online with the whole team alive | `together` |
| Second Wind | Revive 10 teammates | `revive_10` |
| Deal With Him | Take 3 devil deals in one run | `deals` |
| Not Today | Knock the Death down | `reaper` |
| Fallen Ones | Fill the memorial with 100,000 credits | `memorial` |
| Regular | Open the weekly safe | `weekly` |
| Jackpot | Take 4 upgrades in one run | `jackpot` |
| Morale | Cheer next to a boss | `morale` |
| Collector | Find the 4 relics and the 3 floppy disks in one run | `collector` |
| Hold the Line | Finish the extraction countdown without it ever pausing | `hold` |
| Grave Mistake | Open the cemetery and kill everything that rises | `cemetery` |
| Cursed, Not Beaten | Kill a boss while a devil deal's malus is on you | `cursed` |
| Back From the Dead | Bring a teammate back with the resurrection stone | `stone` |
| Three's a Crowd | Escape online in a team of three | `trio` |
| Pest Control | Kill 1,000 monsters, all runs together | `kills_1000` |
| Pump It | Kill 50 monsters during a single music tape | `pump_it` |
| A Bit Too Optimistic | Die while cheering | `optimist` |
| Signal Recovered | Unlock every other achievement | `all` |

- **Online**, what the team does counts for everyone: bosses, wins, safes, the Death, Express Line, Pacifist-ish, Full Sweep. What you do yourself is yours: deaths, revives, deals, upgrades, cheering. Untouchable, Hanging by a Thread and Bare Essentials are judged for each player who's alive at the end.
- **Dying** counts once it's for good: being down and revived doesn't.
- **Under 4 seconds** (`Awards.QUICK`): from the first health the boss loses to his death; or, the other way round, from the first health he takes from you to yours.
- **Safes:** the ones cracked in the Cantina and on the Bridge, not the title screen's. The weekly one has its own.
- **Pest Control:** a run's kills, the whole team's, are added when it ends, won or lost.
- **Pump It:** the whole team's kills count, and everyone gets it.
- **A Bit Too Optimistic:** online, being knocked down while cheering is enough.
- **Hold the Line:** somebody of the team is in the circle from the call to 0:00.
- **Grave Mistake:** all 24, whoever kills them.
- **Untouchable:** a shield or armor may take the blow. A clone's or the life drained from you counts as health lost.
- **Bare Essentials:** nothing but your first tool, for the whole run. What was hurt or used is kept in the saved run (`Game.marks`).
- What your saved progress already proves (characters, shop, memorial) is given as soon as the game starts.
- Kept in `user://awards.cfg`; **Erase all progress** resets them too.
- Code: `scripts/awards.gd` (the list, `Awards.LIST`, and the card), `scripts/awards_menu.gd`, `Net.award` (the host sees what happens and tells whoever earned it). A new one is a line in `LIST`, a call to `Net.award(peer, id)` where it's earned, and a picture in `tools/render_icons.gd` (`_awards`).

## Vent bursts

Vents can be seen on the walls. Step into certain corridors and the nearest one's cover starts to rattle, then flies off across the floor, and a mutated hound (sometimes 2 or 3) leaps out of the open duct. Most rattle for 2 s first, and the hound waits up to 5 s for you to be near enough to see it; some only go off once you've taken a key, on your way out.

**Fake vents** rattle the same way, bang one last time, and nothing comes out. Each area has two. The spots are the same every run, but which of an area's vents are the fake ones is drawn again each time (`World._draw_fakes`), except for those set off by a key. The Prison only has fakes.

Each vent goes off once per run. They're the `vents` of each map in `ShipMaps.MAPS` (the spot that sets one off); `World._plan_vents` picks the wall, always one that faces the camera.

### Checking the logs

`godot -d --path .` runs the game with the debugger on: errors, and the warnings the editor shows, are printed in the terminal. There should be none (whole-number divisions are meant, that warning is off in `project.godot`).

## Performance

The game targets old integrated GPUs (Intel Macs):

- **F3** (or the options) shows the frames per second and the slowest frame of the last second (about 17 ms at a steady 60 FPS).
- **Few draw calls:** floors, walls and furniture are merged into 14×14-tile meshes; blood, chunks, sparks and smoke are one draw call each; everything that burns, bubbles or freezes on the floor takes three in all (`scripts/view/patches.gd`); every ring, warning and beam is one mesh.
- **Graphics levels:** what each one changes is `Graphics.LEVELS` (`scripts/graphics.gd`). Smooth edges cost the most: about half of the drawing time, measured without a graphics card.
- **Welded monsters:** the parts of a monster are one mesh (`scripts/view/welded.gd`), whose pieces the graphics card moves. In a crowded room, that's about 60% fewer draw calls for the whole picture (301 to 106 in the Cantina). Bosses, and anything see-through, are still drawn part by part.
- **Few materials:** the whole game uses one small shader in a few variants, in flat colours, over one sheet of 13 materials (`assets/textures/surfaces.png`). Characters add a little noise computed on the spot.
- **Darkness is free:** the maps' materials aren't worked out where the player can't see, which is most of the screen.
- **Lighting:** only your own flashlight casts shadows. Lamps don't.
- **Loading:** three moments, so that nothing is prepared in the middle of a fight:
  - in the menus, every model is built in the background, one per frame (`scripts/loading.gd`, `View3D.warm_step`);
  - behind the loading screen, every material is shown once (`View3D._warm_up`), and what's left of the models is built;
  - during a ride, the next area is built a slice per frame (`Game.prepare_area`, `View3D.build_step`).
- **Clearing:** also during a ride, the pictures of the areas left behind are freed (7 to 28 MB each; `Game._drop_views`). They're built again on the way back. The areas themselves stay as you left them.
- **Line of sight:** its map only covers what's around the player, and is only redrawn when he moves or a door opens (`scripts/view/sight.gd`).
- **Walls:** only the faces the camera can see are built.
- **No glow effect:** it cost about a fifth of each picture and barely showed.
- **Hordes:** the cemetery's monsters appear two per frame.
- **Monsters:** those out of sight or more than 21 tiles away aren't drawn. Those more than 650 px (40 tiles) away are paused, even when hunting. Line of sight is cached and refreshed about 5 times a second.
- **Effects:** rapid hits such as the chainsaw share one blood splash and sound per monster every 0.12 s, blood bursts are capped per frame, and floor stains at 400.

## Atmosphere

- **No fast flashing:** a monster that's hurt turns grey for an instant, never white, and at most 2.5 times a second whatever hits it; once every 4 s while Gold's chain holds it (`Enemy.BLINK_GAP`, `HELD_GAP`). Keep it that way: quick white flashes can trigger seizures.
- **Rebooting an area's computer turns its lights on**, for the rest of the run: rooms and corridors can all be made out, even those you don't see into, and the minimap shows monsters further away. Monsters out of your sight still don't show (`World.lit`, `View3D._tick_lights`). Death the rider still puts out the lights of the Dormitory.
- Until then, it's almost black. You see what your flashlight and the small light around you reach, and it casts real shadows.
- **What you can't see is black:** other rooms, around corners, behind a shut door. Walls are twice your height at the back of a room and a low edge at its front, so they never hide you. Each one's height is set when the area is built (`View3D._wall_top`) and never changes. A room's back wall has one height all along, and the faces turned to the outside of the facility aren't drawn.
- Vignette, film grain and a red pulse when your health is low.
- Dead staff lie in blood pools across the facility: patients in the Asylum, skeletons in the Crypt. The bodies, bone piles and whoever is in the tanks are the monsters' own models, posed and merged into the furniture (`Models.figure`).
- The title screen looks onto an empty subway station (`scripts/view/title_scene.gd`, drawn live).
- Broken lamps flicker in some rooms, some of them red emergency lights.

### The menus' look

Every button is the screen of an old terminal: green letters between corner brackets. The selected one lights up from left to right with a tick, dark letters on bright green, scan lines and a blinking arrow; under the mouse it's a darker green. Cards (deals, upgrades, survivors, ammo to load) keep a dark screen so that their pictures and texts stay readable, and only their frame lights up.

- All of it is `scripts/term_style.gd`, a `StyleBox` that draws itself, no picture. `TermStyle.dress` puts it in the theme every menu uses (`Game.ui_theme`).
- Two variations, through `theme_type_variation`: `MenuItem` (vertical menus, words on the left) and `CardButton`. What holds buttons uses the `Screen` panel, without brackets.

### The survivors' motions

Each one is a few key poses in `Moves.KEYS` (`scripts/view/moves.gd`, the format is explained at its top) and `Hero3D` glides from one to the next at every picture, so they're as smooth as the frame rate. A new motion takes over from the pose he's in, never with a jump.

- **Guns:** recoil through the shoulders, the slide goes back, casings fly. The shotgun is pumped and the Eagle's bolt pulled after each shot. **Reloads** last as long as the game says (`reload`): magazine out, a new one from the belt, slide pulled; the drum of the machine gun comes off; the shotgun takes as many shells as are missing, one by one.
- **Katana:** one way, then back the other, with a trail of light; a whole turn at the end of a charged dash.
- **Gold's chain:** the cannon kicks back and up, then he leans into it and holds on. It's the claw at the end of his chain cannon that flies off, on real links rolled around its barrel, and is wound back in after (`Hero3D._draw_chain`, `Fx3D.chain`). **Grenade:** arm back while aiming, thrown over the shoulder, the next one taken from the belt and its pin pulled.
- **The others:** stim injected in the arm, shock burst slammed on the floor, aspiration, wolf and mirrors summoned with both hands, building, hammering at the forge, drawing a weapon.
- **Cheering:** the fist shakes and he dances with it (`Hero3D._dance`): knees bent on each beat, swaying from one foot to the other, shoulders against hips, nodding. Walking, only his upper body does.
- **Moving parts** (slide, pump, bolt, magazine, plunger, hook) are separate parts of the tools' models; how far each goes back is `Models.TRAVEL`.
- **Online** nothing more is sent: each machine works it out from the cooldowns, reloads and shots it already knows of (`Hero3D._watch`, `_doing`).
- They're only for the eye: damage, speed and timing are the same as before. The red line comes from where the gun rests, so it doesn't shake.

## Hand-designed rooms

Each area's map uses rooms drawn in detail (`scripts/room_templates.gd`):

| Area | Boss arena (21×16) | Set piece (10×8) | Relic room (10×8) |
|---|---|---|---|
| Dormitory | **The Barracks:** four round stone pillars that stop the Meat-bag's bile | — | — |
| Laboratory | **The Kindergarten:** open floor, cradles to go around | — | — |
| Prison | **The Isolation Room:** nothing but open floor | **Solitary Wing:** two lines of cells | — |
| Cantina | — (the Ravener roams) | — | **Staff Room:** tables |
| Junkyard | **The Crusher Yard:** open floor, three piles of tyres that stop light and shots | — | **Scrapper's Shack:** workbenches |
| Bridge | **The Broken Portal:** open floor, and the shattered portal she came through against the north wall, its glass strewn in front | — (the Command Room is laid out by hand) | — |
| Asylum | **The Operatory Block:** open floor around the Head Doctor's operating table | — | — |
| Crypt | **The Tomb:** open floor, the sarcophagi and the throne along the walls | — | — |

The Dormitory also gets **the Vault** (22×16): a ring of wall with a 3-tile door (`D`) on its south side, four round pillars inside, and the rider's start (`B`).

The Dormitory, the Prison and the Asylum also have **a Merchant's room** (11×8): candles in the corners and a devil deal merchant (`M`) behind his table.

- Boss rooms are a little bigger than their arena, which keeps open floor around it, and the boss never leaves his room. He starts where the layout says.
- Layouts use a few symbols: `#` pillar, `o` / `p` themed props (solid cover), `B` boss start, `R` relic, `D` vault door, `M` merchant. Every layout keeps its outer ring clear, so corridors can enter anywhere, and every floor cell reachable. `python3 tools/check_templates.py` checks all of them.

## The maps

The 9 maps are fixed: same rooms, corridors, doors, keys and monsters every run. They live in `scripts/ship_maps.gd` (`ShipMaps.MAPS`), in tiles, with the format explained at the top of the file.

1. `scripts/mapgen.gd` turns an area's data into a 116×84-tile grid: rooms and corridors, then the hand-designed layouts, whose pillars become real walls. Round columns (the Barracks) also carry a "bullet cover" shape a little south of their base, so a shot that looks like it hits the column does.
2. `scripts/world.gd` places the station, computer, boss, doors and relic, `scripts/stashes.gd` the lockers and what's in them, then every room you can reach gets its monsters. The rest is filled when its door opens.
3. Everything in the rooms is placed by hand and never changes (`scripts/room_layouts.gd`: a letter and a number for each place, as on a chessboard). A room can have its own floor and walls (`RoomLayouts.FLOORS`, `WALLS`). What stands outside of the rooms is in `RoomLayouts.TRAILS`; the city's wrecks and street lamps come from dice that always fall the same way (`World._city_dressing`). In the Cantina, the lockers stand together in the hall (3) and in the storeroom (5); the last one is in the poker room, with the key. In the Laboratory: 4 in the hall, 3 in the operation room (key and medkit), 2 in White's cell. In the Prison: 3 in the infirmary (medkit), 2 in the interrogation room (the key), 2 in the rest room, 2 in Green's cell. In the Junkyard: 3 in the yard, 2 in the drone nest (medkit), 2 in the pollution zone (the key), 2 in the workshop (half of White's key). On the Bridge: 2 in the crate store, 2 in the command room, 2 in the research room (the key), 1 in the commander's quarters (the medkit is in the safe next to it), 2 in the safe room. In the Asylum: 3 in the reception, 1 in cell 2 (the key), 3 in the pharmacy (medkit), 2 in the day room. In the Crypt: 2 in the nave, 1 in the ossuary (the key), 2 in the chapel, 2 in the treasury (half of Green's key), 2 in the cemetery (medkit). In the city: 3 in the supermarket, 2 in the police station, 1 in the diner, 3 in the hospital, and three pairs in the streets.

**Every object is solid** (`World._solid_prop`): players and monsters walk around it. Tall ones (lockers, tables, tanks, crates, cars, the subway car...) also stop shots and block sight; low ones (beds, chairs, the Cantina's long tables and counter, wheelchairs, candle stands, instrument trays, sofas, low tables, televisions, the storage's big table) don't: shots, shockwaves, chains and blows pass over them, both ways, and a lunging or charging monster leaps over them. What lies flat on the floor (corpses, bones, blood, glass, shackles) isn't in the way. Monsters' paths go around all of it. **Bosses** are wider than a corridor's cell: they have maps of their own, one per size, of where their whole body fits (`World.find_wide_path`), and slide around whatever still stands in their way (`Enemy._go_round`).

A new run starts in the Dormitory's trainees' room, not at the subway.

After changing a map, run `python3 tools/check_maps.py`: it checks that rooms don't overlap, corridors connect, everything can be reached, and no key or computer is behind a locked door that could get you stuck.

### Plans

North is up. An orange circle is the spot that sets a vent off (hounds, or a fake), with the number of hounds when it's always the same. Monster names are short: hound = mutated hound, robot = sentry robot, drone = turret drone, baby = undead baby, patient = straitjacket patient, archer = skeleton archer.

The plans are drawn from `ShipMaps.MAPS`: run `python3 tools/draw_maps.py` after changing a map.

#### Dormitory

The run starts in the south, in the **trainees' room**, below the **main hall**. The computer is east, in **lounge A**, past the dogs' corridor and the guard room, and the key lies just behind it in the **sergeant's room**: the vent there goes off on your way out, once you've taken the key. The boss is in the **training range**, east of the metro. The west leads to the **storage** (1 medkit), to the merchant in **lounge B** (1 key) and to the **vault** (3 floppy disks).

![Plan of the Dormitory](docs/maps/dormitory.svg)

#### Cantina

The computer and the [slot machine](#skill-upgrades) stand in the hall, right after the subway, with the whole zombie mass around them. The Ravener starts at the far end and prowls. The rest is optional: 1 key for 2 doors, the espresso machine and the safe, so opening both takes a key from another area.

![Plan of the Cantina](docs/maps/cantina.svg)

#### Prison

Two ways to the computer from the solitary wing: north through the infirmary (1 medkit), or south through the interrogation room (the key) and its 3 hounds; it stands in the rest room. The boss is off the northern one. The red disk is west, with the merchant behind it.

![Plan of the Prison](docs/maps/prison.svg)

#### Laboratory

The hall's three exits are shut, but need no key. The computer is straight ahead, south of the hall. The innovation room (the serum) can be reached from it, or by the western corridor and its two vents. The Banshee is beyond it, in the kindergarten, and White's cell to the west.

![Plan of the Laboratory](docs/maps/laboratory.svg)

#### Bridge

Two ways to the computer: through the crate store (3 mimics; there is one more in the hub, the junction, the research room and the safe room) or through the junction (2 vents). The boss is east, and guards the safe. The command room is a launch control: three lines of posts and the launch director's desk, all facing the big screen. Nothing spawns there. The safe in the commander's quarters is searched like a locker, and always holds the area's medkit, 10 ammo and 50 credits.

![Plan of the Bridge](docs/maps/bridge.svg)

#### Junkyard

The computer is west of the yard, in the guardian's cabin: his hell dog jumps at whoever opens the door (`Dog.ambush`). The boss has two entrances, from the drone nest and from the pollution zone (the key), both with a vent, and guards half of White's key.

![Plan of the Junkyard](docs/maps/junkyard.svg)

#### Asylum

One long corridor leads from the reception to the computer. A trail of dry blood (`RoomLayouts.TRAILS`) leads from cell 2 to a body in the corridor. In cell 2, taking the key sets off the vent on your way out. The boss can be reached from the day room or the pharmacy.

![Plan of the Asylum](docs/maps/asylum.svg)

#### Crypt

The computer is reached through the ossuary (and its key), or through the boss. The green disk is east, behind the chapel and its resurrection stone, and the cemetery further east, behind a locked door (1 key). The Lich guards half of Green's key.

**The stone angels** (`scripts/stone_angel.gd`) hide their faces and hurt nobody. But when a player near one doesn't look at her (out of his sight, or out of his flashlight's direction) for 0.7 s, she turns to him, lowering her hands if he's within 190 px, with a scrape of stone. Each player has his own, so nothing is sent online. Once the computer is back and the lights are on, seeing her is enough to hold her still.

![Plan of the Crypt](docs/maps/crypt.svg)

#### Extraction site

Streets 7 tiles wide around blocks of buildings. The landing pad can be reached from the north, the west and the south, and the waves come from there.

- **Station:** the last train, its doors open, never left.
- **Police station:** somebody was left in the cell, handcuffed (the monster `inmate`, a zombie; `"inmate"` in `ShipMaps`). He can't get out (`Enemy.jailed`) but hits whoever stands against the bars, and shots go through them. A player dragged in there by a grapple is put back outside (`World._let_go`).
- **Park:** a swing moves with nobody on it, and stops when a player comes within 60 px (`scripts/swing.gd`). **Diner:** a jukebox plays an old record, louder as you come near (`scripts/jukebox.gd`); the music tape covers it. Each player has his own of both: nothing is sent.
- **Landing pad:** 16 lamps around it, red, blinking during the countdown, green once the pod is ready (`Props3D.pad_lights`).
- **North street:** the army's checkpoint, and "COLONY'S DEAD" painted on its burnt truck. **South street:** a car that spun across the road.

![Plan of the extraction site](docs/maps/city.svg)

## Project layout

```
project.godot          config, Compatibility renderer, 640×360 base resolution for the menus
export_presets.cfg     Windows / macOS (universal) / Linux export presets
.github/workflows/     CI: builds all three platforms on every push
scenes/                title, charselect, lobby, subway (the ride), and one scene per area:
                       dormitory.tscn laboratory.tscn prison.tscn cantina.tscn junkyard.tscn bridge.tscn
                       asylum.tscn crypt.tscn city.tscn (World + `area`)
scripts/
  game.gd   (autoload) run state, areas + subway travel (scene swapping, kept areas),
                       characters + tool tables, XP, settings, input map, UI theme
  sfx.gd    (autoload) sound pool, distance attenuation, ambient loop
  balance.gd (autoload) stats menu overrides (user://balance.cfg), applied to players and monsters
  awards.gd  (autoload) achievements (user://awards.cfg) and the card that announces them
  awards_menu.gd       the list of achievements (title screen)
  sent.gd              what each friend was already sent, so that snapshots only hold what changed
  net.gd    (autoload) multiplayer: lobby, ENet host/join, inputs, snapshots, events,
                       down / revive / death, spectating
  player_input.gd      one player's inputs (read locally or received from the network)
  lobby.gd             host / join screen (invite code, copy / paste)
  invite.gd            invite codes: UPnP port opening + noray relay (punch-through, relay)
  ship_maps.gd         the 9 maps: rooms, corridors, doors, keys, monsters, vents
  mapgen.gd            turns a map into tiles (pure data), stamps the hand-designed rooms
  locked_door.gd safe.gd loot_safe.gd   locked doors, safes, the commander's safe
  memorial.gd memorial_menu.gd gold_npc.gd   the city's memorial, what's offered to it, and Gold in front of it
  extraction.gd        the extraction pod: circle, countdown, waves, take-off
  room_layouts.gd      the rooms furnished by hand (every area)
  stashes.gd stash_menu.gd   the lockers and what they hold, their menu
  dispenser.gd dispenser_menu.gd   the drug (Asylum) and ammo (extraction site) dispensers and their menu
  dropped_item.gd      what players put on the ground
  fixture.gd hold_spot.gd   bases of what one uses by standing next to it (lamp, body, prompt), and of what takes a moment of
                       holding Interact (ring, sound): computers, safes, relics, the resurrection stone, the vault, locked doors
  ui.gd game_menu.gd run_menu.gd   labels; bases of the menus: the title's, and those opened during a run
  slot_machine.gd      the slot machine in the Cantina's hall: Interact pays a spin
  inventory_menu.gd    inventory: medkits, ammo, music tape, chips, keys, disks, relics, deals
  room_templates.gd    hand-designed rooms: boss arenas, set pieces, relic rooms
  world.gd             one area: floor plan, lamps, A* grid, station, computer, boss, fauna, effects. It simulates, it draws nothing
  player.gd            twin-stick movement, aim, guns / melee / summons, abilities, flashlight
  enemy.gd             base monster AI: senses, line of sight, A* chase, damage, death, and what several of them do (walking,
                       calling others, blinking away)
  zombie.gd dog.gd boss.gd baby.gd banshee.gd prisoner.gd
  ravener.gd           the Cantina's roaming boss
  robot.gd drone.gd foreman.gd   Junkyard monsters and boss
  spitter.gd mimic.gd queen.gd   Bridge monsters and boss
  cocoon.gd cocoon_hull.gd   the Brood Queen's cocoons, and what the shots hit of them
  patient.gd screamer.gd doctor.gd   Asylum monsters and boss
  skeleton.gd wraith.gd lich.gd skeleton_mage.gd   Crypt monsters, boss and his mages
  glob.gd              acid glob lobbed by spitters and the Brood Queen
  reaper.gd            the Death: unkillable reaper that hops between areas
  terminal.gd bullet.gd grenade.gd
  relic.gd             hidden relic: hold Interact for a permanent team bonus (or a vault key)
  merchant.gd deal_menu.gd   the devil deal merchants, their menu
  stone_angel.gd       the Crypt's statues, that turn when nobody looks
  swing.gd jukebox.gd  the park's swing and the diner's jukebox, in the city
  res_stone.gd         the Crypt's resurrection stone (one use)
  boss_door.gd         boss room shutters
  cleave_wave.gd thrown_cleaver.gd   the Prisoner's waves and his thrown cleaver
  hitbox.gd            what a shot touches
  pose.gd lamp.gd prop.gd   what an actor shows, a light, a piece of furniture: plain data for the 3D view
  view/                the picture, in low-poly:
    view3d.gd          draws the World on screen: ship, camera, doors, lamps, vents, loading
    banshee_moves.gd   how the Banshee moves: joints on springs, robe and hair that hang and stream
    shroud.gd          the Death's robe, that swings from its belt
    horse.gd           how a rider's horse walks, trots, gallops and rears
    maul.gd            how dogs, wolves and the Ravener bite: lunge, hold on, shake their head, tear off
    actor.gd hero3d.gd monsters; survivors (two-handed grip, flashlight)
    moves.gd           what the survivors do with their hands: firing, reloading, slashing, throwing...
    welded.gd          a monster's parts in one mesh
    models.gd          loads every character (assets/models), with its attack poses
    props3d.gd         furniture, computer, doors, relics...
    cape.gd            Gold's cape: cloth
    fx3d.gd            shots, blood, smoke, rings, beams
    patches.gd         burning ground, pools of poison and slime, rotten grain, ice: the floor, flames, sparks, fumes, crystals
    set_piece.gd       base of the two scenes below: their light and air
    title_scene.gd     the subway station behind the title screen
    ride_scene.gd      the inside of the carriage, during a ride
    sight.gd bake.gd   what the player sees; mesh builder and the shader
  vault_door.gd        the Dormitory vault door: three disk slots, opens with all three
  rival.gd green_boss.gd white_boss.gd   Green and White in their cells
  rogue_wolf.gd rogue_turret.gd rogue_mine.gd   White's creations, set on you
  rider.gd             base of the riders of the apocalypse (vault bosses)
  conquest.gd war.gd famine.gd pale_rider.gd   the four riders
  hud.gd               health, ammo, XP, terminals, boss bar, pause menu, end screens
  options.gd           options menu: auto-aim, music tape, graphics, rebinding (keyboard + controller)
  term_style.gd        how every button, text field and scrollbar looks
  graphics.gd          the picture's settings: low / medium / high, fullscreen, FPS
  won_menu.gd          what a chest or a daily safe held
  shop_menu.gd         shop (title screen): spends the credits: side-grades, the Soldier kit, halves of the cell keys, slot machine and devil deal perks, the chest
  stats_menu.gd        stats menu: edit any character's / monster's stats (balance testing)
  hook.gd              Engineer grapple
  strike.gd            one attack, and what special ammo and creatine add to it
  creation.gd          base of White's mine, turret and mirror: being hit, being destroyed
  wolf.gd mine.gd turret.gd mirror.gd   Occultist creations (wolf.gd also makes Purple's spiders)
  purple_body.gd purple_net.gd   Purple's clone bodies; the net thrown by Gold's drones, Purple the boss and the Banshee
  purple_boss.gd mech_spider.gd  Purple the boss (and his clones), his net's spiders
  upgrade_menu.gd      slot machine screen: the reels, the 3 cards, the reroll, Escape to leave
  hazard.gd bolts.gd   upgrade effects: fire / poison patches, electric bolts; hostile floors: aliens' acid,
                       War's fire, Famine's grain, the Lich's frost, the Banshee's rot
  minimap.gd           round minimap (explored area, terminals, pings)
  charselect.gd        character select screen
  station.gd subway_menu.gd subway.gd   subway console, subway map (destination picker), ride scene
  loading.gd           loading screen; prepares the models behind the menus
  title.gd locator.gd ring.gd slash.gd beam.gd flicker.gd
shaders/overlay.gdshader   vignette, grain, hurt pulse
shaders/circle_mask.gdshader   round clip for the minimap
shaders/patch.gdshader shaders/flame.gdshader shaders/ice.gdshader   what lies on the floor and hurts, and what rises from it
assets/icons/          pictures of the menus and the HUD (rendered from the models)
assets/sfx/            sound effects
assets/music/          the tracks of the music tape, the casino tune, the jukebox's song
tools/                 map checks and plans, sounds, menu pictures, automated stress test (soak.tscn)
```

## Tweaking

- Upgrades drawn per spin: `Game.UPGRADE_CHOICES`. Side-grades: `Game.SIDE_GRADES`. Shop prices: `Game.PRICES`. Slot machine: `Game.spin_price()`, `Game.PERKS`. Relic bonuses: `Game.RELICS`. Devil deals: `Game.DEALS`, `Game.MALUS_TIME`. Lost runs: `Game.LOST_SHARE`. Vault keys: `Game.VAULT_KEYS`. Riders of the apocalypse: `Game.RIDERS`.
- Character stats: `Game.CHARACTERS`. Tool stats: `Game.WEAPONS` (red), `GREEN_TOOLS`, `WHITE_TOOLS`, `PURPLE_TOOLS`. Ammo: `"cost"`, `"load"`, `"start"` in those tables, `Game.AMMO_FOUND`, `Stashes.AMMO`. Soldier kit: `Game.KIT`. XP thresholds: `Game.XP_LEVELS`. Default bindings: `Game.DEFAULT_BINDINGS`.
- Enemy stats: the `_init()` of each enemy script. Monsters per room: `ShipMaps.MAPS`.
- Rooms, corridors, doors, keys and vents: `scripts/ship_maps.gd` (then run `python3 tools/check_maps.py`, and `python3 tools/draw_maps.py` to redraw the plans).
- Floor and corridor tiles, lamp colours: `Game.AREAS`. Flashlight: `Hero3D._lights`.
- Boss arenas, set pieces and relic rooms: `scripts/room_templates.gd` (then run `python3 tools/check_templates.py`).
- Camera: `PITCH`, `DIST` and `WALL_H` in `scripts/view/view3d.gd`. Floors and walls of each area: `FLOORS` and `WALLS`, same file.
- [docs/STATS.md](docs/STATS.md) lists every character, tool and boss number in one place: keep it in sync.
- To try numbers without touching the code, use the in-game **Stats** menu (overrides in `user://balance.cfg`, not in the code or `docs/STATS.md`).

## Regenerating the art and sounds

The heroes, their tools and the monsters are low-poly scenes in `assets/models` (flat colours, no textures), cut into parts that `scripts/view/actor.gd` (monsters) and `scripts/view/hero3d.gd` (heroes) move by code. They're made by the Python scripts of `tools/models` ([how to change one](tools/models/README.md)); the heroes wear layered armour over a dark suit, each with his own helmet, around 18,000 triangles. The shadows between the plates, the worn edges and the dirt are painted in their colours, one per corner (`finish` in `marine.py`); their armour and tools have two materials of their own that shine and show scratches (`armour` and `steel` in `Bake.KINDS`). **The monsters** get the same shadows and wear (`tools/models/real.py`) and share one material, `beast`: the alpha of a face's colour says whether it's cloth, bone, flesh or steel, so a horde takes no more draw calls than before. Those that come in hordes have about 4,000 triangles, bosses 6,000 to 11,000, the Banshee 94,000 (`tools/models/banshee.py`: real proportions, a cloth robe torn across, hair lock by lock). The roaming Death has 71,000 (`tools/models/reaper.py`): an anatomical skull and hand bones, a rusty farm scythe, and a hood, cape, robe and sleeves that Blender's cloth simulation drops on its body before they're torn. Its robe swings from the belt as it glides (`scripts/view/shroud.gd`). Judge its brightness in the game, not in a lit preview: bone, eyes and blade have to read in the dark from the high camera, so its head is tilted up toward it. **The riders** are being redone one by one (`tools/models/riders.py`); Conquest is the first, with 112,000 triangles. His long hair has three bones among the horse's: the first follows his head, the others lag behind and stream (`Horse._hair`). His horse (`tools/models/horse.py`) has the bones and proportions of a real one: it's a single mesh on a `Skeleton3D`, and `scripts/view/horse.gd` finds a place on the ground for each hoof, then bends the leg to reach it (walk, trot or gallop by speed, and rearing). When its rider dies it falls on its side (`Fx3D._topple`). War, Famine and Death still ride the old one, moved part by part. The Banshee has motions of her own (`scripts/view/banshee_moves.gd`): springs for her joints, two small chains of points for her robe and hair, and a shader that bends the meshes along them (`Bake.VEIL`). The Junkyard's machines are in `machines.py`. Hands really close on what they hold: `grip` in `body.py` turns the wrist and wraps each finger round the handle, `meet` brings the second hand to it (Death's scythe, the bows), and `held()` in `cast.py` gives the frame the weapon is drawn in; the human bodies come from [MakeHuman](https://github.com/makehumancommunity/mpfb2)'s public domain (CC0) base. Furniture and a few machines are code: `scripts/view/props3d.gd` and `scripts/view/models.gd`.

```
godot --path . res://tools/render_icons.tscn   # pictures of the menus and the HUD, from the models -> assets/icons, icon.png (the metro of the title screen)
cd tools && python3 gen_sfx.py ..               # sounds -> assets/sfx (Python 3 with NumPy)
cd tools && python3 gen_casino.py ..            # the music and sounds of a safe being opened (NumPy and ffmpeg)
cd tools && python3 gen_jukebox.py ..           # the diner's song and the swing's creak (NumPy and ffmpeg)
```

**The maps** are drawn by code (`props3d.gd`, `view3d.gd`), and every face is made of something: painted metal, steel, wood, stone, cloth, tiles, earth, resin, asphalt, tread plate, blocks or rubber. `Bake.guess` picks it from the colour; set `b.stuff = Bake.WOOD` to choose (`PROP_OF`, `FLOOR_OF` and `WALL_OF` in `view3d.gd` do it by piece of furniture, floor and wall). The sheet gives each material its stains, relief and wear; the shader (`MADE_OF` in `bake.gd`) adds rubbed and rounded edges, rust, dirt, puddles (title screen only), and a shadow at the foot of what stands on the floor (`View3D._build_shade`). `python3 tools/make_surfaces.py` makes the sheet again.

Red's pistol, Eagle and reload (`red_pistol`, `sniper`, `red_reload`), the zombies, dogs, aliens, Banshee, chainsaw, the hits you take and the lockers you open are recordings supplied by hand, trimmed and levelled: `zombie_*`, `dog_growl`, `hound_growl` (the same, lower), `alien*`, `banshee_*`, `chainsaw`, `player_hit`, `cheer` and `container_open`. `Sfx.VOICES` limits how many of each long one can be heard at once, so a horde doesn't cover the rest.

