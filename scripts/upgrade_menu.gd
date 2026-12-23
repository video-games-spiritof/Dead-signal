class_name UpgradeMenu
extends Control
## Skill upgrade picker, opened by the HUD once a computer is online and the player is out
## of danger. One card per tool, two if you own its side-grade; tools already upgraded are greyed out. Solo pauses the game.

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
	var who := player.char_id
	var own: Array = Game.sides.get(who, [])
	var wide := 600.0 if not own.is_empty() else 420.0
	var box := VBoxContainer.new()
	box.position = Vector2((640.0 - wide) / 2.0, 60)
	box.size = Vector2(wide, 220)
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := Label.new()
	title.text = "SKILL UPGRADE — CHOOSE ONE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	box.add_child(title)
	var base := Game.tools_for(who)
	for i in base.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		_option(row, i, str(base[i]["name"]), Game.UPGRADES[who][i], player.has_up(i) and not Game.has_side(player.peer_id, i))
		if i in own:
			_option(row, i + Game.SIDE, str(base[i]["name"]), Game.SIDE_GRADES[who][i], Game.has_side(player.peer_id, i))
	if _first:
		_first.grab_focus()
	Sfx.play("levelup", -2.0, 0.0)


## one card: the upgrade of a tool, or its side-grade
func _option(row: HBoxContainer, pick: int, tool_name: String, up: Dictionary, chosen: bool) -> void:
	var taken := player.has_up(pick % Game.SIDE)
	var b := Button.new()
	b.text = "%s  →  %s\n%s" % [tool_name, str(up["set"]["name"]), "already upgraded" if chosen else str(up["desc"])]
	b.add_theme_font_size_override("font_size", 10)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.0
	b.disabled = taken
	if pick >= Game.SIDE:
		b.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	b.pressed.connect(_pick.bind(pick))
	row.add_child(b)
	if _first == null and not taken:
		_first = b


func _pick(i: int) -> void:
	Sfx.play("online", -4.0, 0.0)
	Net.request_upgrade(i)
	get_tree().paused = false
	queue_free()
