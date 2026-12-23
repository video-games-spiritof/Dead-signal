class_name UpgradeMenu
extends Control
## Skill upgrade picker, opened by the HUD once a computer is online and the player is out of danger:
## 3 cards drawn at random (Game.upgrade_offers), upgrades and the side-grades you own. Solo pauses the game.

const CARD := Vector2(184, 176)
const TOOLS := preload("res://assets/icons/tools.png")
const GOLD := Color(1.0, 0.85, 0.4)
const BLUE := Color(0.62, 0.8, 1.0)

var player: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.04, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label(self, "SKILL UPGRADE", Vector2(0, 46), 640, 18, GOLD)
	_label(self, "Choose one", Vector2(0, 70), 640, 10, Color(0.6, 0.65, 0.7))
	var offers := Game.upgrade_offers(player.peer_id, player.char_id)
	var x0 := (640.0 - offers.size() * CARD.x - (offers.size() - 1) * 14.0) / 2.0
	for i in offers.size():
		var b := _card(offers[i])
		b.position = Vector2(x0 + i * (CARD.x + 14.0), 96)
		if i == 0:
			b.grab_focus()
	Sfx.play("levelup", -2.0, 0.0)


func _card(pick: int) -> Button:
	var i := pick % Game.SIDE
	var side := pick >= Game.SIDE
	var base: Dictionary = Game.tools_for(player.char_id)[i]
	var up := Game.pick_info(player.char_id, pick)
	var adds := player.has_up(i)
	var b := Button.new()
	b.size = CARD
	b.pressed.connect(_pick.bind(pick))
	b.mouse_entered.connect(b.grab_focus)
	add_child(b)
	var at := AtlasTexture.new()
	at.atlas = TOOLS
	at.region = Rect2(int((up["set"] as Dictionary).get("icon", base["icon"])) * 160, 0, 160, 80)
	var tr := TextureRect.new()
	tr.texture = at
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = Vector2(CARD.x / 2.0 - 44, 8)
	tr.size = Vector2(88, 44)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tr)
	_label(b, str(up["set"]["name"]), Vector2(6, 58), CARD.x - 12, 14, BLUE if side else Color.WHITE)
	_label(b, "%s  -  %s" % [str(base["name"]), "SIDE-GRADE" if side else "UPGRADE"], Vector2(6, 78), CARD.x - 12, 9, BLUE if side else GOLD)
	_label(b, str(up["desc"]), Vector2(10, 98), CARD.x - 20, 10, Color(0.8, 0.85, 0.9))
	if adds:  # goes on top of what the tool already has
		_label(b, "+ " + str(player.tool(i)["name"]), Vector2(6, 156), CARD.x - 12, 9, Color(0.5, 1.0, 0.6))
	return b


func _label(to: Control, text: String, pos: Vector2, width: float, font_size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = Vector2(width, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)


func _pick(pick: int) -> void:
	Sfx.play("online", -4.0, 0.0)
	Net.request_upgrade(pick)
	get_tree().paused = false
	queue_free()
