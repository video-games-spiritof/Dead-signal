class_name DealMenu
extends Control
## The merchant's offer: 3 deal cards, a stat, a skill and an item (Game.deal_offers), or walk away. Each card shows its malus, then
## the bonus that replaces it once a boss dies. Pauses the game while open (solo).

const CARD := Vector2(184, 178)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.5, 1.0, 0.6)
const GOLD := Color(1.0, 0.82, 0.4)

var area := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = not Net.online
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.02, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var face := AtlasTexture.new()
	face.atlas = preload("res://assets/sprites/merchant.png")
	face.region = Rect2(0, 0, 32, 24)
	var portrait := TextureRect.new()
	portrait.texture = face
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.position = Vector2(288, 12)
	portrait.size = Vector2(64, 48)
	add_child(portrait)
	_label(self, "\"Suffer first. Then I pay.\"", Vector2(0, 64), 640, 13, GOLD)
	var offers := Game.deal_offers(Net.my_id, area)
	var x0 := (640.0 - offers.size() * CARD.x - (offers.size() - 1) * 14.0) / 2.0
	for i in offers.size():
		var b := _card(offers[i])
		b.position = Vector2(x0 + i * (CARD.x + 14.0), 92)
		if i == 0:
			b.grab_focus()
	var no := Button.new()
	no.text = "Walk away"
	no.position = Vector2(265, 290)
	no.size = Vector2(110, 24)
	no.pressed.connect(_close)
	add_child(no)


func _card(id: String) -> Button:
	var d: Dictionary = Game.DEALS[id]
	var b := Button.new()
	b.size = CARD
	b.pressed.connect(_pick.bind(id))
	b.mouse_entered.connect(b.grab_focus)
	add_child(b)
	_label(b, str(d["name"]), Vector2(8, 10), CARD.x - 16, 13, Color.WHITE)
	_label(b, str(d["type"]), Vector2(8, 28), CARD.x - 16, 9, GOLD)
	var team := Net.online and bool(d.get("team", false))
	_label(b, "FOR THE WHOLE TEAM, UNTIL A BOSS DIES" if team else "UNTIL A BOSS DIES", Vector2(8, 48), CARD.x - 16, 8, Color(0.7, 0.65, 0.65))
	_label(b, str(d["malus"]), Vector2(8, 60), CARD.x - 16, 11, RED)
	_label(b, "THEN, FOR THE REST OF THE RUN", Vector2(8, 104), CARD.x - 16, 8, Color(0.65, 0.7, 0.65))
	_label(b, str(d["bonus"]), Vector2(8, 116), CARD.x - 16, 11, GREEN)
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


func _pick(id: String) -> void:
	Sfx.play("online", -4.0, -0.4)
	Net.request_deal(id)
	_close()


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
