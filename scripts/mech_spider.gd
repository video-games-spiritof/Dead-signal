class_name MechSpider
extends Baby
## A mechanical spider from Purple the boss's net: an undead baby's habits with twice its stats
## (health, speed, bite). No XP.


func _init() -> void:
	super._init()
	max_hp = 4.0
	speed = 144.0
	hurt_radius = 6.0
	bloodless = true
	mech = true
	sprite_offset = Vector2(0, -5)
	bite = 0.5  # doubled by hit_target: 1 per bite


func _texture() -> Texture2D:
	return preload("res://assets/sprites/spider.png")


func hit_target(amount: float, dir: Vector2) -> void:
	super.hit_target(amount * 2.0, dir)
