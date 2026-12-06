class_name Rider
extends Enemy
## A rider of the apocalypse (Game.RIDERS): the boss of the Dormitory vault. Asleep until the
## vault door is opened, never leaves the hall (World sets `home`), and beating him gives the team
## the next piece of the purple mask (kept if the run is won). Subclasses: Conquest, War, Famine,
## PaleRider.

var display_name := "THE RIDER"
var mad := false  ## below 50% health
var _minions: Array[Enemy] = []


func _init() -> void:
	heavy = true
	is_boss = true
	medpack_chance = 0.0
	xp_value = 40
	sense_range = 260.0
	frames = 6
	sprite_offset = Vector2(0, -26)
	hurt_radius = 24.0
	body_radius = 16.0


## asleep behind the vault door until it's opened
func alert() -> void:
	if Game.vault_open:
		super.alert()


func on_alert() -> void:
	world.sfx_at("neigh", global_position, 4.0, 0.0)
	world.sfx_at("roar", global_position, 0.0, 0.3)
	world.shake_area(6.0)
	world.on_boss_awake(self, display_name)


func take_damage(amount: float, dir: Vector2, knockback: float) -> void:
	super.take_damage(amount, dir, 0.0)
	if not mad and not dead and hp < max_hp * 0.5:
		mad = true
		on_enraged()


## below 50% health (once)
func on_enraged() -> void:
	pass


## living players inside the hall
func players_in_hall() -> Array[Player]:
	var out: Array[Player] = []
	for p in world.alive_players():
		if home.grow(40.0).has_point(p.global_position):
			out.append(p)
	return out


## a point kept inside the hall
func in_hall(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, home.position.x + 12.0, home.end.x - 12.0),
		clampf(p.y, home.position.y + 12.0, home.end.y - 12.0))


## hurt every living player inside an arc in front of him
func hit_arc(dir: Vector2, reach: float, arc_deg: float, dmg: float) -> int:
	var n := 0
	for p in world.alive_players():
		var to := p.global_position - global_position
		if to.length() <= reach and absf(rad_to_deg(dir.angle_to(to))) <= arc_deg / 2.0:
			p.hurt(dmg, to.normalized())
			n += 1
	return n


## hurt every living player within `r` of a point
func hit_around(at: Vector2, r: float, dmg: float) -> int:
	var n := 0
	for p in world.alive_players():
		if p.global_position.distance_to(at) <= r:
			p.hurt(dmg, (p.global_position - at).normalized())
			n += 1
	return n


func minions_alive() -> int:
	for i in range(_minions.size() - 1, -1, -1):
		if not is_instance_valid(_minions[i]) or _minions[i].dead:
			_minions.remove_at(i)
	return _minions.size()


## call `count` monsters of a kind around him (up to `cap` alive)
func call_minions(kind: String, count: int, cap: int) -> void:
	for i in count:
		if minions_alive() >= cap:
			break
		var at := in_hall(global_position + Vector2.from_angle(TAU * i / maxf(1.0, count) + randf()) * 30.0)
		var e := world.spawn_enemy(at, kind)
		if e:
			e.alert()
			_minions.append(e)


func on_death() -> void:
	world.sfx_at("neigh", global_position, 4.0, -0.5)
	world.shake_area(12.0)
	for i in 6:
		world.spawn_spark(global_position + Vector2(randf_range(-24, 24), randf_range(-40, 0)))
	world.spawn_medpack.call_deferred(global_position + Vector2(-16, 0))
	world.spawn_medpack.call_deferred(global_position + Vector2(16, 0))
	on_rider_down()
	if puppet or world.state != "play":  # not when the run is already won (every monster dies)
		return
	if Game.rider_gives_piece() and not Game.mask_this_run:
		Game.mask_this_run = true
		Net.mark_global_dirty()
		Net.global_say("A PIECE OF THE PURPLE MASK — WIN THE RUN TO KEEP IT", Color(0.75, 0.45, 1.0))
	else:
		Net.global_say("%s FALLS AGAIN" % display_name.get_slice(",", 0), Color(0.9, 0.85, 0.75))


## extra clean-up when he dies (every machine for visuals, host for game state)
func on_rider_down() -> void:
	pass
