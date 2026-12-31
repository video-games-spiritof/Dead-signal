# Dead Signal: Characters, Monsters and Bosses Stats

Matches the code (`scripts/game.gd`, the monster and boss scripts). Update it when the numbers change.
These are the code's values: the in-game Stats menu can override them locally for testing (`user://balance.cfg`).
Damage is in player health points. Speeds are in px/s. Cooldowns are in seconds.

---

## Music tape

One per run, started from the inventory. For 240 s: 10 credits per kill (paid in full, won or lost), move, attack and reload speed ×1.2, for the whole team. Extra tracks: 600 credits each.

## 1. Characters

All characters use the same XP levels: **0 / 8 / 24 / 50 XP** unlock tools 1 to 4.
Medkits heal 40% of max health. The Asylum's drug dispenser sells them for 50 credits, and shields that absorb 30 damage (one active at a time) for 100. The extraction site's ammo dispenser sells 10 ammo for 50 credits, and overcharge cells (+25% damage for 20 s, one active at a time) for 100. 99 of an item at most. They're in the lockers of fixed rooms: monsters never drop any.
Every tool but the first runs on ammo. **Cost per use / uses it comes with / uses per load (3 loads at most):** Shotgun 1 / 12 / 8, Grapple 2 / 5 / 5, Grenade 3 / 3 / 3, Stim 5 / 2 / 2, Shock burst 2 / 4 / 4, Aspiration 3 / 3 / 3, Mine 3 / 3 / 3, Turret 5 / 2 / 2, Mirror 4 / 2 / 2, Clone 5 / 2 / 2, Vanish 3 / 3 / 3, Vision 5 / 2 / 2. A run holds 130 to 210 ammo and 10 medkits: each area hides 1 or 2 finds of 10 ammo (one more for each teammate) and 1 medkit, the city 50 ammo and 2 medkits. The Soldier kit (shop, 4,000 credits) gives 2 medkits and 30 ammo at the start of every run.
Each computer brought online gives one chip. The slot machine (in the Cantina's hall) sells upgrades, one chosen among 3 drawn at random: 1 chip for the first spin of a run, then 2, 3... (1 less each with the Loaded machine). A tool takes two upgrades at most, which add up.
Everyone can sprint (hold Shift / L3): ×1.5 speed, no stamina. Keys 1–4 (D-pad) pick a tool directly.

| | Red: Engineer | Green: Bruiser | White: Occultist | Purple (unlockable) |
|---|---|---|---|---|
| HP | 20 | 25 | 15 | 15 |
| Speed | 82 | 82 | 82 | 94.3 (+15%) |
| Reload button | Early reload, load ammo when empty | Load ammo when empty | Load ammo when empty | Load ammo when empty |
| Role | Gunner | Close combat | Builder | Assassin |

### Red: Engineer

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Pistol | 4 dmg, 0.6 s/shot, ±1.5° spread, mag 12, reload 0.9 s, bullet speed 520 | **Eagle:** 20 dmg, 0.9 s/shot, mag 5, reload 1.8 s, speed 900. Hold to aim: perfect accuracy and 30 dmg |
| 2 | Shotgun | 7 pellets × 2 dmg, 0.8 s/shot, ±24°, mag 4, reload 1.3 s | **Fire shotgun:** a trail of fire through the middle of the blast for 3 s |
| 3 | Grapple | 230 px range, 0.9 s cooldown, 2 dmg and 0.5 s stun on a monster, pull speed 430 | **Grapple+:** 3 s of ×2 speed and ×2 fire rate after a hit |
| 4 | Grenade | 10 dmg, 56 px radius, 1 s fuse, 130 px tap throw (220 px aimed), reload 2.2 s | **Cluster:** 3 smaller blasts around the first |

**Side-grades** (bought in the shop, 1,000 credits each; they add up with the upgrade):

| Tool | Side-grade |
|---|---|
| Pistol | **Machine gun:** 2 dmg every 0.09 s, ±6° spread, mag 30, reload 1.5 s |
| Shotgun | **Breacher:** same damage, knockback up to 560 px/s; against a wall: 6 dmg and 1.5 s stun |
| Grapple | **Harpoon:** same range and damage, reels the monster in, then a 3 s stun |
| Grenade | **Vortex grenade:** 1 s fuse once stuck, pulls within 90 px (up to 240 px/s), then the usual 10 dmg in 56 px |
| Pistol | **Ricochet:** 2 bounces, ×1.5 dmg after each. (The Eagle and the Machine gun can't go together) |
| Shotgun | **Double barrel:** 2 shells per shot, 1.3 s/shot |
| Grapple | **Swap:** both trade places at 430 px/s, 2 dmg and 0.5 s stun |
| Grenade | **Napalm grenade:** flames in 56 px for 4 s, 2 dmg/s |

### Green: Bruiser

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Chainsaw | 4.4 dmg every 0.4 s (2.5 hits/s), 22 px reach, 60° arc (the blade sweeps ±30° while held), no knockback | **Chainsaw+:** +2 HP per kill |
| 2 | Stim pack | ×2 speed, +1 HP every 1.5 s, lasts 10 s, 20 s cooldown | **Stim+:** also 1 s of invincibility, then a shield of 25% max HP |
| 3 | Shock burst | 8 dmg in a 40 px radius, 0.4 s stun, then a dash backwards, 3 s cooldown | **Shock+:** 3 electric bolts orbit you for 5 s, hurting and slowing |
| 4 | Aspiration | Pulls and stuns (0.7 s) monsters within 110 px, 10 s cooldown | **Aspiration+:** leaves a ring of flames as wide as the pull for 4 s |

**Side-grades:**

| Tool | Side-grade |
|---|---|
| Chainsaw | **Cleave waves:** 3 dmg per monster, one wave per swing, 120 px |
| Stim pack | **Rage:** ×1.5 dmg, ×1.5 attack speed |
| Shock burst | **Hell's claw:** dragged at 340 px/s along the dash; ×0.5 speed for 3 s |
| Aspiration | **Exposed:** ×1.3 damage taken for 4 s, bosses included |
| Chainsaw | **Grinder:** +25% per hit on the same target, up to ×2.5 |
| Stim pack | **Second heart:** back at 30% HP, 2 s of invincibility, ends the stim |
| Shock burst | **New blood:** +5 HP after the dash |
| Aspiration | **Meat shield:** +2 shield per monster, up to 16 |

### White: Occultist

All of these creations can be destroyed. Monsters near them attack them instead of you. They vanish when White leaves the area.

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Cyber wolf | Instant, 1 at a time. Half your HP, twice your speed, bites for 2 per second (every wolf: -30% on bosses). 6 s cooldown | **Wolf pack:** full HP, bites for 4, plus 2 small wolves with base stats |
| 2 | Mine | 3 s channel, up to 5. Deals 2 dmg in a 30 px blast, slows by 70% for 4 s, reveals targets for 5 s. Hidden underground: monsters can't see or hit it | **Seeker mine:** pops out (3 HP) and runs at monsters within ~80 px |
| 3 | Turret | 3 s channel, up to 3. 8 HP, 210 px range, 1 dmg per shot, 12 rounds, 2 s reload | **Medic turret:** 24 rounds, heals allies within 96 px for 1 HP every 4 s, whatever the number of turrets |
| 4 | Mirror | Instant, up to 2, 4 HP. Teleports anything except bosses between the pair. 1.5 s cooldown | **Mirror+:** allies get +30% speed and attack speed for 5 s; monsters get −30% |

**Side-grades:**

| Tool | Side-grade |
|---|---|
| Cyber wolf | **Alpha:** 200% of your HP, 6 dmg, draws monsters within 160 px (not bosses) |
| Cyber wolf | **Martyr:** 12 dmg, 40 px, when killed (pups too) |
| Mine | **Goodbye gift:** 10 ammo if it kills |
| Mine | **Sticky fire:** 30 px, 4 s, 2 dmg/s, ×0.6 speed |
| Turret | **Second shot:** a bomb every 4 s: 36 px, 3 s, ×0.6 speed, no dmg |
| Turret | **Tesla:** 90 px, 2 dmg to 3 monsters every 0.6 s, same rounds and reload |
| Mirror | **Three mirrors:** up to 3, in a loop |
| Mirror | **Unexpected help:** a small wolf every 15 s, 1 at a time (half your HP, 2 dmg) |

### Purple (unlocked by beating Purple in the vault)

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Katana | 8 dmg, 120° arc, 32 px reach, one slash per second. Hold to charge (up to 3 s) for a dash of 70, 120 or 170 px that stops at the first monster in the way to slash it. For the first 2 s of a charge: defensive stance (half speed, immune to everything but the Death) | **Deadly smoke:** a charged slash does ×3 and leaves smoke for 3 s that hides you |
| 2 | Clone | 1 clone (bodies I and II), 12 s cooldown. If body I dies, every clone dies too, and he loses half of what they lose | **Clone+:** 2 clones (bodies I, II and III) |
| 3 | Vanish | Stand still for 1 s to turn invisible until you move or get hit. 4 s cooldown | **Vanish+:** +0.5 HP/s while unseen |
| 4 | Vision | Hold 3 s to record (up to 10 s of moves, katana, tools and knockbacks), tap to stop. Tap to replay it on the body you control, from where it stands, 2× faster. Holding 3 s again erases it | **Master of speed:** +1% katana attack speed per monster killed during a replay, for the rest of the run, no limit |

**Side-grades:**

| Tool | Side-grade |
|---|---|
| Katana | **Parry:** 8 dmg sent back up to 260 px, 0.4 s between two; the next slash that lands sends a shockwave: 8 dmg, 120 px |
| Katana | **Illusion:** back to the start of the dash if its slash kills nothing |
| Clone | **Hidden fuse:** 12 dmg, 40 px, when killed |
| Clone | **Crossing:** 8 dmg along the lines between the bodies, every 4 s |
| Vanish | **Ambush:** half speed unseen; next slash ×3 |
| Vanish | **Dread:** 110 px, 3 s |
| Vision | **Master of strength:** +1 katana dmg per kill during a replay, no limit |
| Vision | **Master of vitality:** +1 max HP per kill during a replay, no limit |

### Gold (unlocked at the memorial, 100,000 credits)

HP 20, speed 82. Tools 2 to 4 cost credits saved between runs, and he stands still while he works.

| Lv | Tool | Base | Upgrade |
|---|---|---|---|
| 1 | Chain | 200 px throw, 0.7 s cooldown, holds up to 260 px. Monster: 6 dmg/s, 3 on a boss (a hit every 0.25 s, no knockback), and it strikes the nearest other one within 240 px once a second for 3 (0.28 s wind-up, then a lunge; not bosses). Ally: +1% dmg per second, max +20% | **Golden chain:** 12 dmg/s; +2% per second, max +30% |
| 2 | Medkit | 10 credits, 1.5 s | **Protective medkit:** 40% of max HP, and a 10 HP shield |
| 3 | Ammo | 10 credits, 1.5 s: 10 ammo | **Explosive ammo:** 4 dmg within 26 px, once per attack |
| 4 | Forge | 30 credits, 2.5 s: a drone (50 bullets, 2 dmg, one every 0.35 s, 170 px) or a stasis module (3 charges, 110 px, 3 s; bosses 0.9 s) | **Bigger magazine:** 100 bullets, 6 charges |

Reloading a gadget: 1 ammo for each of the drone's bullets (50 at once at most), 10 for each charge of the stasis module.

| Tool | Side-grades |
|---|---|
| Chain | **Domination:** the chained monster hits the others for 6 a second (12 with Golden chain) and takes nothing from the chain. Not bosses. **Forked chain:** 2 more links, 95 px apart |
| Medkit | **Creatine medkit:** +8 dmg per attack for 10 s. **Energizing medkit:** ×1.2 speed and attack speed for 10 s |
| Ammo | **Crippling ammo:** -20% speed per attack, up to -80%, for 4 s after the last one. **Poisonous ammo:** +2 dmg/s per attack, up to 15, for 5 s after the last one |
| Forge | **Diamond neurons:** a net every 4 s, 2 s stun; stasis: 2 dmg/s. **First principles:** 10 credits |

Passive: 1 credit for each monster that dies in the room or corridor he's in.

### Devil deals

3 merchants per run (Dormitory, Prison, Asylum), one deal per player with each. The malus lasts 2 minutes, then the bonus until the end of the run. With the shop's Loyal customer, the first deal of a run has no malus; the Fourth card shows 4 deals instead of 3, the Second offer redraws them once per merchant. (T) = the malus hits the whole team. Multipliers apply on top of relics.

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
| **Glass Cannon** (shop) | Stats | -50% max health | +30% damage |
| **Blood Money** (shop) | Stats | +25% damage taken | +50% credits if the run is won |

---

## 2. Monsters

| Monster | Where | HP | Speed | XP | Attack |
|---|---|---|---|---|---|
| Shambler (zombie) | everywhere but the Asylum; in the Crypt, only the cemetery's horde (24, speed 52–70) | 12 | 27 | 1 | Claws: 0.45 s wind-up, 1 dmg at 20 px, 0.9 s recovery |
| Hell dog | packs of 3 | 6 | 105 (lunge 250) | 2 | Sprint, 0.32 s crouch, straight lunge for 2, then holds on for up to 0.6 s (no more damage) |
| Mutated hound | vents (2 of each area's are fake), key rooms, Cantina, Laboratory | 9 | 135 (lunge 300) | 2 | Same lunge, 3 dmg |
| Undead baby | Laboratory | 2 | 72 | 0 | Bite: 1 dmg, once a second |
| Fury baby | the enraged Banshee | 4 | 144 | 0 | Bite: 2 dmg, once a second; leaves rot for 2 s when it dies (½ speed, 1 dmg/s) |
| Sentry robot | Junkyard | 10 | 22 | 2 | 0.6 s lock-on, then a 3-bolt burst (1 dmg each, 170 px range), 1.8 s cooldown |
| Turret drone | Junkyard (pairs) | 5 | 58 | 2 | Circles at 85 px, 6 quick shots (0.5 each, 150 px range), 1.8 s cooldown |
| Spitter | Bridge | 6 | 30 | 2 | 0.5 s wind-up, acid glob (190 px range) leaving a pool for 4 s (0.5 dmg per tick) |
| Mimic | Bridge | 8 | 72 | 3 | Wakes within 46 px or when hit, then bites for 1.5 (0.25 s wind-up, 0.6 s recovery) |
| Straitjacket patient | Asylum | 8 | 26 (charge 170) | 2 | Charges headfirst for 1.5; dazed 1.4 s if it hits a wall |
| Screamer | Asylum | 6 | 28 | 2 | Never attacks: 0.6 s wind-up, then everyone in a 110 px ring who sees it is frozen for 0.8 s, and monsters come running |
| Skeleton archer | Crypt | 7 | 26 | 2 | 0.7 s draw, bone arrow for 2. First death: a bone pile that gets up 4 s later at half health |
| Wraith | Crypt | 6 | 32 | 2 | Through walls; drains 0.5 every 0.8 s in contact and heals itself by as much |
| Skeleton mage | raised by the Lich | 40 | 22 | 2 | Drains 0.5 HP/s within 140 px in sight (no knockback, ignores invincibility frames), heals the Lich by half of it |
| Mechanical spider | Purple's / the Banshee's net | 4 | 144 | 0 | Bites for 1 |
| White's wolf | White (his cell) | 14 | 112 (lunge 250) | 0 | Same lunge as the hell dog, 2 dmg |
| White's turret | White (his cell) | 22 | 0 | 0 | 5-shot burst (1.5 each, 190 px range), 2.2 s cooldown |
| White's mine | White (his cell) | 3 | 0 | 0 | Within 24 px: 0.55 s fuse, then 3 dmg in 34 px and ½ speed for 2 s |

### The extraction

In the city, while the pod gets ready (120 s in the circle) and until it leaves. No other monsters come there.

| | Alone | For each teammate |
|---|---|---|
| Zombies | 10 in the first wave, +3 each wave (37 at most) | +50% |
| Hell dogs | 2, +2 every 3 waves | +50% |
| Mutated hounds | +1 every 3 waves | +50% |
| Alive at once | about 46 | +14 |

A wave every 11 s, the first one 4 s after the call. Their zombies run at 60–84, +3 per wave (104 at most): faster than you walk (82), slower than you sprint (123).

**The pod: 200 HP.** From the call to the take-off, every monster goes for it. Its armour lets 30% of their damage through (`Extraction.ARMOR`). At 0 the run is lost. Left alone, it lasts about a minute. A player within 70 px who stands on a monster's way (26 px on each side) draws it for 4 s at most; then it goes back to the pod and nobody draws it for 5 s.

### The Death (roaming, not a boss)

It can't be killed. HP 100 (enough damage only knocks it down for 5 s), speed 70 (players 82, sprinting 123). After a 3 s wind-up (a ring closes in) it hits one player still within 18 px and in its sight for 200 dmg, through shield and invincibility frames, then stands still for 4 s. Held up for 4 s by an object, it goes through black smoke (0.9 s in, 0.9 s out) to a spot 44 to 110 px ahead, at least 40 px from any player. It moves to a neighbouring station every 2 minutes, never straight back to the one it just left unless it's at the end of a line; for the 3 s before, it stops and black smoke gathers around it.

---

## 3. Bosses

### Rules for every boss

- Boss rooms are 1.5× bigger than before (21×16 arena layouts), and the boss stays inside its room. Its entrances have shutters: they lock 3 s after a player walks in (if still inside and nobody stands in a doorway), keeping everything else out. A teammate waiting 1 s in front of one gets it opened until they're through. They all open once the boss is dead or nobody living is inside.
- Knockback is reduced to 10–15% (riders and Purple take none). Bosses can't be pulled and shake off most stuns and slows.
- They heal **20% of max HP per second** while no living player is inside their room.
- The Ravener is the exception: it has no room, roams the Cantina, and doesn't heal.
- XP: 12 for an area boss, 20 for Green or White, 40 for a rider or Purple.
- Every boss has an enraged mode.
- **Never stuck:** a boss who has stayed within 30 px for 5 s without getting to his target (out of sight, or blocked) walks toward the middle of the room for up to 3 s, then fights again. Mimics do the same after 2 s.
- Online, every boss (riders and Purple included) has +100% max HP per extra player in the lobby: ×2 with two players, ×3 with three. The HP below are solo values.
- **4 s pause between two attacks:** after any attack or summon ends, a boss (riders and Purple included) waits 4 s before starting another. Cooldowns below still apply on top of it.
- Standing still: after 8 s within 10 px of the same spot in a boss fight, 2 hell dogs (6 HP, no XP) come out of the nearest vent and go for that player. Never more than 2 at a time for each player.

### Area bosses

#### Meat-bag guardian (Dormitory)
**240 HP · speed 24** · Sleeps until a player enters its arena.

| Attack | Details |
|---|---|
| Bile volley | 3 s charge (green ring closing in), then 5 shots over 60°, 4 dmg each. 8 s cooldown. The Barracks' round pillars stop them |
| Belly slam (AOE) | Red ring, 0.8 s wind-up, 8 dmg within 58 px. 10 s cooldown |

**Enrage below 40%:** speed 34. Cooldowns ×0.75 (volley 6 s, slam 7.5 s). Volley becomes 8 shots over 95°; 1.5 s after the volley, every glob still flying turns toward the nearest player's position at that moment. Slam wind-up drops to 0.6 s.

#### The Banshee (Laboratory)
**216 HP · speed 30** · Keeps 80–150 px away from you.

| Attack | Details |
|---|---|
| Scream | Spawns 3 undead babies every 3.5 s (max 8 alive). A baby has 2 HP, speed 72 and bites for 1 (every baby in the game) |
| Silk trap | 0.5 s wind-up, then thrown in a line (240 speed, 220 px range), every 7 s. Same effect as Purple's net: dazes the player it catches for 1.5 s and puts 4 mechanical spiders on them. Shots go through it |

**Enrage below 40%:** speed 40.
- Dash: 95 px to her left or right in 0.28 s, then a silk trap at once, every 8 s. Not if something is in the way.
- Scream: spawns fury babies instead (4 HP, speed 144, bite 2). When one dies it leaves a pool of rot for 2 s (14 px radius): half speed and 1 dmg per second inside.
- Silk trap: when it catches a player, every baby within 140 px of them pounces (a 0.4 s leap at 230 speed).

#### The Prisoner (Prison)
**360 HP · speed 20**

| Attack | Details |
|---|---|
| Cleaver | From up to 140 px away. 1.2 s wind-up, 8 dmg at 34 px reach, 1.4 s recovery |
| Waves | With each swing: 3 crescents 34° apart (22° wide), 165 px/s over 190 px, 4 dmg once per swing; walls stop them |
| Throw | 0.9 s wind-up (aim locked for the last 0.35 s), 5 dmg to each player on its way, up to 300 px. Then he runs to it at 4× speed and takes 1.5 s to pull it out, unable to attack. 9 s cooldown (5.4 s enraged) |
| Run and smash | Only when you're more than 68 px away. 2 s wind-up (red ring), then he runs at you at 2× speed for up to 3 s. If he reaches you, his punch stuns you for 2 s (no damage). 8 s cooldown |

**Enrage below 40%:** speed 30 (runs at 60).
- Cleaver: swings twice before recovering (the second wind-up is 0.7 s).
- Below 10% HP: he screams and heals back to 40% HP, even from a killing blow. 2 charges per fight.

#### The Ravener (Cantina)
**144 HP · speed 76** (players 82) · No room: it prowls the area at half speed, starting at the far end from the station, and hunts whoever it sees within 230 px. It runs through other monsters.

| Attack | Details |
|---|---|
| Heavy bite | No wind-up: 7 dmg as soon as its target is within 27 px, then it shakes it for up to 0.6 s (no more damage) |
| Pounce | Crouch for 0.7 s (red ring closing in), charge at 200 for up to 0.9 s, then from 62 px a 0.42 s leap to where its target stands (ring): 9 dmg within 21 px. 0.9 s to recover, 2.5 s cooldown |

Between attacks it circles its target at about 125 px.

**Enrage below 50%:** speed 90, crouch 0.45 s, two pounces in a row (0.35 s crouch before the second), 1.5 s cooldown.

#### The Foreman (Junkyard)
**360 HP · speed 18**

| Attack | Details |
|---|---|
| Sweep | A stream of bolts over 100°, one every 0.07 s for 1.5 s, 1 dmg each, every 3.6 s |
| Drones | Launches 2 turret drones (max 3 alive), every 10 s |
| Stomp | Red ring, 0.7 s wind-up, 2 dmg within 52 px, every 2.6 s |

**Overheat below 50%:** speed 24. Sweep covers 130° in 1.1 s, every 2.4 s. Drones every 8 s.

#### The Brood Queen (Bridge)
**384 HP · speed 22**

| Attack | Details |
|---|---|
| Barrage | 3 acid globs. Each leaves a pool for 4 s that deals 0.5 per tick. Every 3.6 s |
| Charge | 0.7 s rear-up, then a rush at 190 for 0.6 s, 2 dmg, every 5 s |
| Cocoons | 5 along the walls, once each, **100 HP**, 2 spitters and 6 mechanical spiders (4 HP, 1 dmg per bite) in each. She rushes to the nearest whole one at 3× her speed (66, 90 enraged), tears it open in 1 s. First after 6 s, then every 12 s. Not while more than 2 spitters or 6 spiders from them are alive. Destroyed by players, nothing comes out |
| Ceiling drop | 0.8 s to climb out of reach, then her shadow follows a player for 2 s at 78 (a survivor walks at 82), stops and turns red for 0.55 s, and she crashes: 5 dmg within 36 px. Nothing hurts her up there; she stays put 1.2 s after landing. First after 10 s, then every 15 s |

**Enrage below 50%:** speed 30. 5 globs every 2.6 s. Charge every 3.5 s. A cocoon at once, then every 7 s. Ceiling drop every 10 s.
- **Feeding:** she runs to the nearest of her spitters, which freezes, and eats it in 1.5 s to heal 10% of her max HP. Kill it first and she gets nothing. Every 14 s, only while she's below 50%.

#### The Head Doctor (Asylum)
**372 HP · speed 26**

| Attack | Details |
|---|---|
| Syringes | 3 of them 12° apart, every 2.4 s. A hit takes 1 health a second for 3 s (3 in all) and halves your speed for 2 s. Another hit starts it over, they don't add up |
| Lobotomy lunge | Red ring, 0.5 s wind-up, 2.5 dmg, every 3 s |
| The bell | Rings it for 1.2 s, then 2 of the asylum's inmates (patients, sometimes one screamer) come running from off the screen; the shutters open for them. Every 10 s, not while more than 2 of them are alive |

**Enrage below 50%:** speed 34. 5 syringes every 1.6 s, 2 health a second for 3 s (6 in all). Lunge every 2 s. The bell every 7 s, and it brings 4.

#### The Lich (Crypt)
**384 HP · speed 20**

| Attack | Details |
|---|---|
| Frozen trail | 0.6 s cast, then a line of ice races from him toward you (190 px/s, ends 50 px past you, 240 px max, stops at walls). Each patch stays 4 s: 1 dmg per second and −50% speed inside. Every 3.4 s |
| Raise mages | 2 skeleton mages (max 4 alive), every 24 s |
| Blink | Teleports if you stay within 75 px for 1.5 s or deal him 30 dmg, at most once every 6 s. Invulnerable for 0.8 s while blinking |

**Skeleton mage:** 40 HP, speed 22. Drains 0.5 HP per second from a player within 140 px and in sight (no knockback, ignores invincibility frames; a shield soaks it first), and heals the Lich by half of that (0.25 HP per second). Mages die with the Lich.

**Enrage below 50%:** speed 26. Deep-frost trail: 1.5 dmg per second and −70% speed, every 2.4 s. The tip of the trail leaves a circle of ice (40 px radius, same stats). Raises 4 mages every 18 s (max 6 alive).

### Vault riders (one per run, in mask order; all enrage below 50%)

#### Conquest
**1,440 HP · speed 40**

| Attack | Details |
|---|---|
| Volley | 7 gold arrows 9° apart, 1.5 dmg each, every 2.4 s |
| Charge | 0.6 s rear-up, gallops at 300 for 1 s, 5 dmg, every 5 s |
| Arrow rain | 3 rings on and around each player, hitting 1.1 s later for 2 dmg, every 7 s |

**Enraged:** speed 52. Two fans of 9 arrows, every 1.6 s. Charges twice in a row, every 3.5 s. 5 rain spots every 5 s. Calls 2 hell hounds (max 4), every 12 s.

#### War
**1,680 HP · speed 46**

| Attack | Details |
|---|---|
| Sweep | A 120° cone with 74 px reach, 0.35 s wind-up, 3 dmg, every 1.8 s |
| Leap | Marks a spot for 1 s, lands for 3 dmg (36 px radius), then leaves a ring of fire for 4 s (1 dmg per tick), every 7 s |
| War horn | Calls 3 zombies (max 6 alive), every 14 s |

**Enraged:** speed 56. Every sweep comes twice, every 1.2 s. Leap every 5 s. A fire patch bursts every 2.5 s (0.8 s warning, then burns for 5 s).

#### Famine
**1,680 HP · speed 34**

| Attack | Details |
|---|---|
| Weighing | 0.8 s ring, then a 120 px pulse: −1 HP per player inside, and he heals 25 per player hit. Every 4 s |
| Grain clouds | A cloud on each player; inside it you move at half speed for 6 s. Every 5 s |

**Enraged:** speed 42. Weighing every 3 s. 2 extra clouds around you, every 3.5 s. **All healing in the hall is halved.** Calls 3 undead babies (max 6 alive), every 10 s.

#### Death (pale rider)
**1,920 HP · speed 44** · While he's awake, the roaming Death leaves the facility.

| Attack | Details |
|---|---|
| Scythe sweep | A 140° arc with 76 px reach, 0.45 s wind-up, 4 dmg, every 2 s |
| Ghost charge | 0.7 s rear-up, then a charge at 280 through pillars, 4 dmg, every 6 s |
| Raise | Calls 2 wraiths (max 4 alive), every 12 s |
| Reaping mark | Every 15 s he marks a player. Unless the team deals him 60 dmg within 5 s, that player drops to 1 HP |

**Enraged:** speed 52. Scythe every 1.4 s. Charge every 4 s. Blinks around the hall every 6 s. **The lights go out** (flashlights only).

### Final boss: Purple (needs all 4 mask pieces)
**2,400 HP · speed 62** · Beating him unlocks Purple as a playable character.

| Attack | Details |
|---|---|
| Charged katana | Purple ring, 0.7 s charge, a dash of up to 220 px at 420, then a 120° slash for 4 dmg that leaves smoke for 3 s. Every 3.2 s |
| Clones | 2 clones with 120 HP each that slash for 2 dmg; they vanish when he dies. Every 15 s |
| Vanish | Fades out, stalks you unseen at ×1.3 speed for up to 2.2 s, then reappears with a slash. Hitting him reveals him. Every 10 s |
| Net | 240 speed, 220 px range. Dazes the player it catches for 1.5 s and puts 4 mechanical spiders on them (4 HP, speed 144, 1 dmg per bite). Shooting the net destroys it. Every 6 s |

**Enraged:** speed 74. Dashes twice in a row, every 2.2 s. Clones every 9 s. Vanish every 7 s. Net every 4.5 s.

### Green and White (in their cells)

No room of their own: they hunt you anywhere in the area and never heal back. 4 s between two abilities (not the chainsaw, stim, mines or mirror).

| Green, 600 HP, speed 70 (78 below 50%) | |
|---|---|
| Chainsaw | 0.4 s to rev, then 2 dmg in a 80° arc, 36 px, as long as you stay in reach |
| Stim | ×1.7 speed and 4 HP/s for 3.5 s, every 14 s, when you're over 80 px away |
| Shock burst | 0.7 s ring, 4 dmg within 60 px, then a dash back; 8 s cooldown |
| Aspiration | 1 s ring, drags everyone within 130 px, 0.5 s daze; 11 s cooldown |
| Below 50% | Cooldowns run 1.5× faster; the aspiration leaves flames (46 px, 4 s) |

| White, 456 HP, speed 56 (64 below 50%) | |
|---|---|
| Wolves | 1 at a time (3 below 50%), 20 s cooldown |
| Turret | 1.2 s to build, 1 at a time (2 below 50%), 36 s cooldown |
| Mines | One every 12.8 s (8.8 s below 50%), up to 6 |
| Mirror | When you're within 52 px: reappears 95–170 px away, 28 s cooldown (20 s below 50%) |
