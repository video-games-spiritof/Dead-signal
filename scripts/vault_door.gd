class_name VaultDoor
extends HoldSpot
## The Dormitory vault's door. Sealed until the team holds the three floppy disks
## (Game.VAULT_KEYS: red from the Prison, blue from the Asylum, green from the Crypt). Each disk
## found lights its slot. With all three, hold Interact to slot them in: the door slides open and
## the rider of the apocalypse waiting inside wakes up when he sees you.

const SEAL := Color(0.7, 0.4, 1.0)

var width := 48.0
var _shape: CollisionShape2D
var _was_open := false


func _ready() -> void:
	reach = 34.0
	tick = ["beep", 0.3, -6.0, 0.0]
	_shape = _put_body(Vector2(width, 16), Vector2(0, -8))
	_put_lamp(SEAL, 4.0, Vector2(0, -24))
	_put_ring(SEAL)


func is_open() -> bool:
	return Game.vault_open


func _process(delta: float) -> void:
	var open := is_open()
	if open != _was_open:
		_was_open = open
		_shape.set_deferred("disabled", open)
		world.forget_widths()
		_light.energy = 0.25
	if not open:
		_light.energy = 0.45 + 0.2 * sin(Time.get_ticks_msec() / 400.0)
	var n := Game.disks_found()
	if not open and _watched():
		world.hud.prompt = "HOLD %s: INSERT THE FLOPPY DISKS" % Game.btn_for("interact") \
			if n >= Game.VAULT_KEYS.size() else "VAULT SEALED  ·  FLOPPY DISKS %d / %d" % [n, Game.VAULT_KEYS.size()]
	if not world.puppet and not open and _tick_hold(delta, n >= Game.VAULT_KEYS.size() and _holder() != null):
		_unseal()
	_show_ring(not open, 44.0)


func _unseal() -> void:
	Game.vault_open = true
	Net.mark_global_dirty()
	world.sfx_at("clank", global_position, 4.0, -0.4)
	world.sfx_at("drag", global_position, 2.0, -0.3)
	world.shake_area(4.0)
	Net.global_say("THE VAULT IS OPEN", SEAL)
