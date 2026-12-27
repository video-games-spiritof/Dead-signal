class_name DroppedItem
extends Node2D
## Something a player put down from the inventory (Game.drops): walk over it to pick it up. Whoever dropped
## it has to step away first, and it stays there if you already carry Game.MAX_STACK of it.

const REACH := 14.0
const COLORS := {"medkit": Color(1.0, 0.3, 0.3), "shield": Color(0.4, 0.75, 1.0), "chip": Color(1.0, 0.45, 0.8),
	"key": Color(1.0, 0.8, 0.3), "ammo": Color(0.72, 0.85, 0.4), "overcharge": Color(1.0, 0.55, 0.15)}

var world: World
var id := 0
var kind := "medkit"
var count := 1
var by := 0  ## peer who dropped it, until they've stepped away
var _taken := false  ## gone, but not freed yet


## a special one glows in its own colour
static func tint(of: String) -> Color:
	return Game.MIXES[Game.mix_of(of)[0]]["color"] if ":" in of else COLORS[of]


func _ready() -> void:
	var l := Lamp.make(tint(kind), 1.4, 1.2)
	l.position = Vector2(0, -6)
	add_child(l)


func _process(_delta: float) -> void:
	if world.puppet or world.state != "play" or _taken:
		return  # the host decides who picks it up
	for p in world.alive_players():
		var close := p.global_position.distance_to(global_position) < REACH
		if p.peer_id == by:
			if not close:
				by = 0
		elif close and Game.room_for(p.peer_id, kind):
			_taken = true
			Game.pick_drop(id)
			p.take_item(kind, count)
			return
