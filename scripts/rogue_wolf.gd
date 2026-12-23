class_name RogueWolf
extends Dog
## White's cyber wolf, set on you (WhiteBoss). Fights like a hell hound.


func _init() -> void:
	super._init()
	max_hp = 14.0
	run_speed = 112.0
	dash_speed = 250.0
	bite_dmg = 2.0
	xp_value = 0
	medpack_chance = 0.0
	mech = true
	rogue = true


func _texture() -> Texture2D:
	return preload("res://assets/sprites/wolf.png")


func on_alert() -> void:
	world.sfx_at("servo", global_position, -2.0, 0.3)
