class_name HalfKey
extends Sprite2D
## The half of Green's or White's cell key lying on the ship (ShipMaps "item": "half"). Walk over it:
## everyone in the run keeps it for good. Only there while someone in the team still lacks it.

const SHEET := preload("res://assets/sprites/key_halves.png")  ## green shop, green ship, white shop, white ship

var world: World
var id := ""  ## Game.RIVALS
var _t := 0.0


static func frame_of(rival: String, flag: int) -> int:
	return (0 if rival == "green" else 2) + (0 if flag == Game.HALF_SHOP else 1)


func _ready() -> void:
	texture = SHEET
	hframes = 4
	frame = frame_of(id, Game.HALF_SHIP)
	var l := PointLight2D.new()
	l.texture = preload("res://assets/sprites/light_radial.png")
	l.texture_scale = 0.3
	l.color = Game.RIVALS[id]["color"]
	l.energy = 1.2
	l.shadow_enabled = false  # perf
	add_child(l)


func here() -> bool:
	return Game.cells["halves"].has(id)


func _process(delta: float) -> void:
	visible = here()
	if not visible:
		return
	_t += delta * 3.0
	offset.y = -8.0 + sin(_t) * 1.5
	if world.puppet or world.state != "play":
		return
	for p in world.alive_players():
		if p.global_position.distance_to(global_position) < 16.0:
			Game.find_half(id)
			world.sfx_at("levelup", global_position, 0.0, 0.0)
			Net.global_say("HALF OF THE %s KEY  ·  YOURS FOR GOOD" % id.to_upper(), Game.RIVALS[id]["color"])
			return
