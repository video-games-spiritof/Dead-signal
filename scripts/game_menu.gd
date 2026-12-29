class_name GameMenu
extends Control
## A screen over the title or over the game: how it covers what's behind it, and how one leaves it.

signal closed


## the whole screen, in `color` (none: it draws its own)
func _cover(color: Color = Color.TRANSPARENT) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Game.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if color.a > 0.0:
		var bg := ColorRect.new()
		bg.color = color
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(bg)


static func is_back(event: InputEvent) -> bool:
	return event.is_action_pressed("back") or event.is_action_pressed("ui_cancel")


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
