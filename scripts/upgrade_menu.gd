class_name UpgradeMenu
extends Control
## Skill upgrade picker, opened by the HUD once a computer is online and the player is out
## of danger. One card per tool; tools already upgraded are greyed out. Solo pauses the game.

var player: Player
var _first: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.04, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(110, 70)
	box.size = Vector2(420, 220)
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := Label.new()
	title.text = "SKILL UPGRADE — CHOOSE ONE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	box.add_child(title)
	var ups: Array = Game.UPGRADES[player.char_id]
	var base := Game.tools_for(player.char_id)
	for i in ups.size():
		var b := Button.new()
		var taken := player.has_up(i)
		b.text = "%s  →  %s\n%s" % [str(base[i]["name"]), str(ups[i]["set"]["name"]),
			"already upgraded" if taken else str(ups[i]["desc"])]
		b.add_theme_font_size_override("font_size", 10)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(420, 36)
		b.disabled = taken
		b.pressed.connect(_pick.bind(i))
		box.add_child(b)
		if _first == null and not taken:
			_first = b
	if _first:
		_first.grab_focus()
	Sfx.play("levelup", -2.0, 0.0)


func _pick(i: int) -> void:
	Sfx.play("online", -4.0, 0.0)
	Net.request_upgrade(i)
	get_tree().paused = false
	queue_free()
