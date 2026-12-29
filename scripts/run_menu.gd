class_name RunMenu
extends GameMenu
## A menu opened during a run (Hud._open_menu): the pause button leaves it too.


func _unhandled_input(event: InputEvent) -> void:
	if is_back(event) or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
