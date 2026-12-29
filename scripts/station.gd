class_name Station
extends Fixture
## Subway route console on the station platform. Interact to choose another area. Online, the metro waits there
## until the whole team is in it (Net.request_ride).

var _in := 0.0  ## seconds the player at this machine has waited in the metro

func _ready() -> void:
	_put_lamp(Color(0.4, 0.8, 1.0), 2.4, Vector2(0, -14))
	_put_body(Vector2(12, 6))


## where the player stands when getting off the train
func arrival_point() -> Vector2:
	return global_position + Vector2(28, 10)


func _process(delta: float) -> void:
	_in = _in + delta if Net.waiting(Net.my_id) else 0.0
	if _in > 0.0:
		if world.is_displayed() and world.state == "play":
			world.hud.prompt = "WAITING FOR THE TEAM  ·  %s  ·  %s GET OFF" % [_crew(), Game.btn_for("interact")]
			if _in > 0.4 and Input.is_action_just_pressed("interact") and not world.hud.menu_open():
				Net.request_ride("")
		return
	# only the person at this machine uses this console (its menu is local UI)
	if _user() == null:
		return
	if Net.train() != "":
		world.hud.prompt = "%s GET IN THE METRO TO %s  ·  %s" % [Game.btn_for("interact"),
			str(Game.AREAS[Net.train()]["name"]).to_upper(), _crew()]
		if Input.is_action_just_pressed("interact"):
			Sfx.play("beep", -2.0, 0.0)
			Net.request_ride(Net.train())
		return
	world.hud.prompt = "%s TAKE THE SUBWAY" % Game.btn_for("interact")
	if Input.is_action_just_pressed("interact"):
		Sfx.play("beep", -2.0, 0.0)
		world.hud.open_subway_menu()


func _crew() -> String:
	var n := Net.riders()
	return "%d / %d" % [n.x, n.y]
