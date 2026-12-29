class_name Ui
extends RefCounted
## What every menu and the HUD are made of.


## A line of text, or a paragraph (`wrapped`) in the box `at`.
static func label(to: Node, text: String, at: Rect2, font_size: int, color: Color, centered: bool = false, wrapped: bool = false) -> Label:
	var l := Label.new()
	if wrapped:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	l.position = at.position
	l.size = at.size  # last: before the text may wrap or has its size, it would be made as wide as the text
	return l
