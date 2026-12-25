class_name GoldNpc
extends Node2D
## Gold, in front of the memorial, in the run after somebody paid for it all (Game.gold_here). Talking to him makes
## him playable for good, for those who paid.

const RANGE := 30.0
const WORDS := "I won't fight you. This is not who I am anymore. Let's escape this hell together."

var world: World
var facing := Vector2.UP  ## the stone; then whoever comes to him


func _process(delta: float) -> void:
	var p := world.player
	var near := is_instance_valid(p) and not p.dead and p.global_position.distance_to(global_position) < RANGE * 1.6
	var to := global_position.direction_to(p.global_position) if near else Vector2.UP
	facing = Vector2.from_angle(lerp_angle(facing.angle(), to.angle(), minf(1.0, delta * 4.0)))
	if not near or not p.is_local() or world.state != "play" or p.global_position.distance_to(global_position) > RANGE:
		return
	world.hud.prompt = "%s TALK TO GOLD" % Game.btn_for("interact")
	if Input.is_action_just_pressed("interact"):
		world.hud.speak("GOLD", WORDS, Color(1.0, 0.78, 0.36))
		Sfx.play("beep", -6.0, -0.6)
		if Game.meet_gold():
			Sfx.play("levelup", 0.0, -0.2)
			Game.say("GOLD IS NOW A SURVIVOR  ·  PLAY HIM IN YOUR NEXT RUNS", Color(1.0, 0.8, 0.4))
