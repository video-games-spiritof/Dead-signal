class_name CocoonHull
extends Enemy
## What can be hurt of a whole cocoon (Cocoon): a monster that does nothing, so that every weapon works on it. It isn't
## one for anything else: nothing aims at it by itself, it's not on the minimap, it gives no XP and isn't a kill.

var cocoon: Cocoon


func _init() -> void:
	max_hp = 100.0
	speed = 0.0
	hurt_radius = 15.0
	body_radius = 4.0
	xp_value = 0
	heavy = true
	disguised = true
	green_blood = true
	sprite_offset = Vector2(0, -16)


func _ready() -> void:
	super._ready()
	collision_layer = 0  # the cocoon itself is solid (World._solid_prop)
	collision_mask = 0
	for c in world.cocoons:
		if cocoon == null or c.global_position.distance_to(global_position) < cocoon.global_position.distance_to(global_position):
			cocoon = c
	if cocoon:
		cocoon.hull = self


## it stands just in front of the cocoon, where it can be seen from
static func spot(c: Cocoon) -> Vector2:
	var w := c.way()
	return c.position + w * (14.0 if w.x != 0.0 else 11.0)


func _physics_process(delta: float) -> void:
	if dead or puppet:
		return
	flash = maxf(0.0, flash - delta)
	exposed = maxf(0.0, exposed - delta)
	tick_status(delta)
	if not dead:
		sprite.modulate = status_tint()


func alert() -> void:
	pass


## not a kill: no XP, no credits, nothing comes out
func die(_dir: Vector2) -> void:
	vanish()
	if cocoon and not cocoon.torn:
		world.tear_cocoon(cocoon, false)
