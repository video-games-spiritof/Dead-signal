# Dead Signal: Characters and Bosses Stats

Matches the code (`scripts/game.gd` and the boss scripts). Update it when the numbers change.
Damage is in player health points. Speeds are in px/s. Cooldowns are in seconds.

---

## 1. Characters

All characters use the same XP levels: **0 / 8 / 24 / 50 XP** unlock tools 1 to 4.
Med packs heal 40% of max health. Monsters drop them half as often as their listed chance, and bosses drop none.
Each of the first 4 computers brought online gives one upgrade (one per tool).
Everyone can sprint (hold Shift / L3): ×1.5 speed, no stamina.

| | Red: Engineer | Green: Bruiser | White: Occultist | Purple (unlockable) |
|---|---|---|---|---|
| HP | 20 | 25 | 15 | 15 |
| Speed | 82 | 82 | 82 | 94.3 (+15%) |
| Reload button | Early reload | — | — | — |
| Role | Gunner | Close combat | Builder | Assassin |

### Red: Engineer

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Pistol | 4 dmg, 0.6 s/shot, ±1.5° spread, mag 12, reload 0.9 s, bullet speed 520 | **Eagle:** 20 dmg, 0.9 s/shot, mag 5, reload 1.8 s, speed 900. Hold to aim: perfect accuracy and 30 dmg |
| 2 | Shotgun | 7 pellets × 2 dmg, 0.8 s/shot, ±24°, mag 4, reload 1.3 s | **Fire shotgun:** a trail of fire through the middle of the blast for 3 s |
| 3 | Grapple | 230 px range, 0.9 s cooldown, 2 dmg and 0.5 s stun on a monster, pull speed 430 | **Grapple+:** 3 s of ×2 speed and ×2 fire rate after a hit |
| 4 | Grenade | 10 dmg, 56 px radius, 1 s fuse, 130 px tap throw (220 px aimed), reload 2.2 s | **Cluster:** 3 smaller blasts around the first |

### Green: Bruiser

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Chainsaw | 4.4 dmg every 0.4 s (2.5 hits/s), 22 px reach, 60° arc (the blade sweeps ±30° while held), no knockback | **Chainsaw+:** 8.8 dmg, 44 px reach, +1 HP per kill |
| 2 | Stim pack | ×2 speed, +1 HP every 1.5 s, lasts 10 s, 20 s cooldown | **Stim+:** also 1 s of invincibility, then a shield of 25% max HP |
| 3 | Shock burst | 8 dmg in a 40 px radius, 0.4 s stun, then a dash backwards, 3 s cooldown | **Shock+:** 3 electric bolts orbit you for 5 s, hurting and slowing |
| 4 | Aspiration | Pulls and stuns (0.7 s) monsters within 110 px, 10 s cooldown | **Aspiration+:** leaves a ring of flames as wide as the pull for 4 s |

### White: Occultist

All of these creations can be destroyed. Monsters near them attack them instead of you. They vanish when White leaves the area.

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Cyber wolf | Instant, 1 at a time. Half your HP, twice your speed, bites for 2 per second. 6 s cooldown | **Wolf pack:** full HP, bites for 4, plus 2 small wolves with base stats |
| 2 | Mine | 3 s channel, up to 5. Deals 2 dmg in a 30 px blast, slows by 70% for 4 s, reveals targets for 5 s. 3 HP | **Seeker mine:** hidden underground; runs at monsters within ~80 px |
| 3 | Turret | 3 s channel, up to 3. 8 HP, 210 px range, 1 dmg per shot, 12 rounds, 2 s reload | **Medic turret:** 24 rounds, heals allies within 96 px for 1 HP every 2 s (0.67 each when several heal the same ally) |
| 4 | Mirror | Instant, up to 2, 4 HP. Teleports anything except bosses between the pair. 1.5 s cooldown | **Mirror+:** allies get +50% speed and attack speed for 5 s; monsters get −50% |

### Purple (unlocked by beating Purple in the vault)

| Lv | Tool | Base stats | Upgrade |
|---|---|---|---|
| 1 | Saber | 8 dmg, 120° arc, 32 px reach, one slash per second. Hold to charge (up to 3 s) for a dash of 70, 120 or 170 px | **Saber+:** 12 dmg; a charged slash does ×3 and leaves smoke for 3 s that hides you |
| 2 | Clone | 1 clone (bodies I and II), 12 s cooldown. If body I dies, every clone dies too | **Clone+:** 2 clones (bodies I, II and III) |
| 3 | Vanish | Stand still for 1 s to turn invisible until you move or get hit. 4 s cooldown | **Vanish+:** a 72 px blink toward your aim, and +0.5 HP/s while unseen |
| 4 | Net | 260 speed, 200 px range, stuns the first monster it catches for 2 s. 5 s cooldown | **Net+:** puts 4 mechanical spiders on the target for 10 s |

---

## 2. Bosses

### Rules for every boss

- Boss rooms are 1.5× bigger than before (21×16 arena layouts), and the boss stays inside its room. Its entrances have shutters: they lock 3 s after a player walks in (if still inside and nobody stands in a doorway), keeping everything else out, and open once the boss is dead or nobody living is inside.
- Knockback is reduced to 10–15% (riders and Purple take none). Bosses can't be pulled and shake off most stuns and slows.
- They heal **20% of max HP per second** while no living player is inside their room.
- XP: 12 for an area boss, 40 for a rider or Purple. Bosses drop no med packs.
- Every boss has an enraged mode.
- Online, every boss (riders and Purple included) has +100% max HP per extra player in the lobby: ×2 with two players, ×3 with three. The HP below are solo values.
- **4 s pause between two attacks:** after any attack or summon ends, a boss (riders and Purple included) waits 4 s before starting another. Cooldowns below still apply on top of it.

### Area bosses

#### Meat-bag guardian (Dormitory)
**200 HP · speed 24** · Sleeps until a player enters its arena.

| Attack | Details |
|---|---|
| Bile volley | 3 s charge (green ring closing in), then 5 shots over 60°, 4 dmg each. 8 s cooldown. The Barracks' round pillars stop them |
| Belly slam (AOE) | Red ring, 0.8 s wind-up, 8 dmg within 58 px. 10 s cooldown |

**Enrage below 40%:** speed 34. Cooldowns ×0.75 (volley 6 s, slam 7.5 s). Volley becomes 8 shots over 95°; 1.5 s after the volley, every glob still flying turns toward the nearest player's position at that moment. Slam wind-up drops to 0.6 s.

#### The Banshee (Laboratory)
**180 HP · speed 30** · Keeps 80–150 px away from you.

| Attack | Details |
|---|---|
| Scream | Spawns 3 undead babies every 3.5 s (max 8 alive). A baby has 2 HP, speed 72 and bites for 1 (every baby in the game) |
| Silk trap | 0.5 s wind-up, then thrown in a line (240 speed, 220 px range), every 7 s. Same effect as Purple's net: dazes the player it catches for 1.5 s and puts 4 mechanical spiders on them. Shooting it destroys it |

**Enrage below 40%:** speed 40.
- Scream: spawns fury babies instead (4 HP, speed 144, bite 2). When one dies it leaves a pool of rot for 2 s (14 px radius): half speed and 1 dmg per second inside.
- Silk trap: when it catches a player, every baby within 140 px of them pounces (a 0.4 s leap at 230 speed).

#### The Prisoner (Prison)
**300 HP · speed 20**

| Attack | Details |
|---|---|
| Cleaver | 1.2 s wind-up, 8 dmg at 34 px reach, 1.4 s recovery |
| Run and smash | Only when you're more than 68 px away. 2 s wind-up (red ring), then he runs at you at 2× speed for up to 3 s. If he reaches you, his punch stuns you for 2 s (no damage). 8 s cooldown |

**Enrage below 40%:** speed 30 (runs at 60).
- Cleaver: swings twice before recovering (the second wind-up is 0.7 s).
- Below 10% HP: he screams and heals back to 40% HP, even from a killing blow. 2 charges per fight.

#### The Foreman (Junkyard)
**300 HP · speed 18**

| Attack | Details |
|---|---|
| Sweep | A stream of bolts over 100°, one every 0.07 s for 1.5 s, 1 dmg each, every 3.6 s |
| Drones | Launches 2 turret drones (max 3 alive), every 10 s |
| Stomp | Red ring, 0.7 s wind-up, 2 dmg within 52 px, every 2.6 s |

**Overheat below 50%:** speed 24. Sweep covers 130° in 1.1 s, every 2.4 s. Drones every 8 s.

#### The Brood Queen (Bridge)
**320 HP · speed 22**

| Attack | Details |
|---|---|
| Barrage | 3 acid globs. Each leaves a pool for 4 s that deals 0.5 per tick. Every 3.6 s |
| Charge | 0.7 s rear-up, then a rush at 190 for 0.6 s, 2 dmg, every 5 s |

**Enrage below 50%:** speed 30. 5 globs every 2.6 s, and each barrage births 2 spitters (max 4 alive). Charge every 3.5 s.

#### The Head Doctor (Asylum)
**310 HP · speed 26**

| Attack | Details |
|---|---|
| Sedative darts | 3 darts 12° apart, 0.5 dmg each and half speed for 2 s, every 2.4 s |
| Lobotomy lunge | Red ring, 0.5 s wind-up, 2.5 dmg, every 3 s |
| Rounds | Calls 2 straitjacket patients (max 4 alive), every 10 s |

**Enrage below 50%:** speed 34. 5 darts every 1.6 s. Lunge every 2 s. Patients every 7 s.

#### The Lich (Crypt)
**320 HP · speed 20**

| Attack | Details |
|---|---|
| Frozen trail | 0.6 s cast, then a line of ice races from him toward you (190 px/s, ends 50 px past you, 240 px max, stops at walls). Each patch stays 4 s: 1 dmg per second and −50% speed inside. Every 3.4 s |
| Raise mages | 2 skeleton mages (max 4 alive), every 12 s |
| Blink | Teleports if you stay within 75 px for 1.5 s or deal him 30 dmg, at most once every 6 s. Invulnerable for 0.8 s while blinking |

**Skeleton mage:** 40 HP, speed 22. Drains 1 HP per second from a player within 140 px and in sight (no knockback, ignores invincibility frames; a shield soaks it first), and heals the Lich by the same amount. Mages die with the Lich.

**Enrage below 50%:** speed 26. Deep-frost trail: 1.5 dmg per second and −70% speed, every 2.4 s. The tip of the trail leaves a circle of ice (40 px radius, same stats). Raises 4 mages every 9 s (max 6 alive).

### Vault riders (one per run, in mask order; all enrage below 50%)

#### Conquest
**1,200 HP · speed 40**

| Attack | Details |
|---|---|
| Volley | 7 gold arrows 9° apart, 1.5 dmg each, every 2.4 s |
| Charge | 0.6 s rear-up, gallops at 300 for 1 s, 5 dmg, every 5 s |
| Arrow rain | 3 rings on and around each player, hitting 1.1 s later for 2 dmg, every 7 s |

**Enraged:** speed 52. Two fans of 9 arrows, every 1.6 s. Charges twice in a row, every 3.5 s. 5 rain spots every 5 s. Calls 2 hell hounds (max 4), every 12 s.

#### War
**1,400 HP · speed 46**

| Attack | Details |
|---|---|
| Sweep | A 120° cone with 74 px reach, 0.35 s wind-up, 3 dmg, every 1.8 s |
| Leap | Marks a spot for 1 s, lands for 3 dmg (36 px radius), then leaves a ring of fire for 4 s (1 dmg per tick), every 7 s |
| War horn | Calls 3 zombies (max 6 alive), every 14 s |

**Enraged:** speed 56. Every sweep comes twice, every 1.2 s. Leap every 5 s. A fire patch bursts every 2.5 s (0.8 s warning, then burns for 5 s).

#### Famine
**1,400 HP · speed 34**

| Attack | Details |
|---|---|
| Weighing | 0.8 s ring, then a 120 px pulse: −1 HP per player inside, and he heals 25 per player hit. Every 4 s |
| Grain clouds | A cloud on each player; inside it you move at half speed for 6 s. Every 5 s |
| Rot | A med pack lying in his hall rots away after 3 s |

**Enraged:** speed 42. Weighing every 3 s. 2 extra clouds around you, every 3.5 s. **All healing in the hall is halved.** Calls 3 undead babies (max 6 alive), every 10 s.

#### Death (pale rider)
**1,600 HP · speed 44** · While he's awake, the roaming Death leaves the ship.

| Attack | Details |
|---|---|
| Scythe sweep | A 140° arc with 76 px reach, 0.45 s wind-up, 4 dmg, every 2 s |
| Ghost charge | 0.7 s rear-up, then a charge at 280 through pillars, 4 dmg, every 6 s |
| Raise | Calls 2 wraiths (max 4 alive), every 12 s |
| Reaping mark | Every 15 s he marks a player. Unless the team deals him 60 dmg within 5 s, that player drops to 1 HP |

**Enraged:** speed 52. Scythe every 1.4 s. Charge every 4 s. Blinks around the hall every 6 s. **The lights go out** (flashlights only).

### Final boss: Purple (needs all 4 mask pieces)
**2,000 HP · speed 62** · Beating him unlocks Purple as a playable character.

| Attack | Details |
|---|---|
| Charged saber | Purple ring, 0.7 s charge, a dash of up to 220 px at 420, then a 120° slash for 4 dmg that leaves smoke for 3 s. Every 3.2 s |
| Clones | 2 clones with 120 HP each that slash for 2 dmg; they vanish when he dies. Every 15 s |
| Vanish | Fades out, stalks you unseen at ×1.3 speed for up to 2.2 s, then reappears with a slash. Hitting him reveals him. Every 10 s |
| Net | 240 speed, 220 px range. Dazes the player it catches for 1.5 s and puts 4 mechanical spiders on them (4 HP, speed 144, 1 dmg per bite). Shooting the net destroys it. Every 6 s |

**Enraged:** speed 74. Dashes twice in a row, every 2.2 s. Clones every 9 s. Vanish every 7 s. Net every 4.5 s.

### Not a boss: the roaming Death

It can't be killed. It moves at speed 70 (players move at 82) and, after a 3 s wind-up, hits one player still within 18 px and in its sight for 200 dmg (through shield and invincibility frames), then stands still for 4 s before hunting again. Dealing it 100 dmg knocks it down for 5 s. It moves to a neighbouring station every 60 s (3 s before, it stops and black smoke gathers around it), never straight back to the one it just left unless it's at the end of a line.
