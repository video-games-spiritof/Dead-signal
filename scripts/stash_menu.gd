class_name StashMenu
extends InventoryMenu
## What lies in a locker, or in the commander's safe (Stashes): take things one by one, or all of it with Interact, which also
## closes it once empty. The game goes on meanwhile.

const CREDITS := preload("res://assets/icons/credits.png")

var world: World
var id := 0
var _takes: Array[Button] = []


func _title() -> String:
	return "SAFE" if world.stashes.is_safe(id) else "LOCKER"


func _process(_delta: float) -> void:
	var p := _me()
	if p == null or p.dead or p.world != world or world.state != "play" or not world.stashes.reaches(p, id):
		close()
	elif _state() != _shown:
		_draw_page()
		_focus()


func _state() -> String:
	var me := Net.my_id
	return str([world.stashes.contents(id), Game.medkits_of(me), Game.item_count(me, "ammo"), Game.item_count(me, "shield"), Game.item_count(me, "overcharge"), Game.keys])


func _focus() -> void:
	for b: Button in _takes + [_back]:
		if not b.disabled:
			b.grab_focus()
			return


func _left() -> void:
	Ui.label(_page, "INSIDE", Rect2(40, 50, 260, 14), 10, DIM)
	_y = 66.0
	_takes.clear()
	var inside := world.stashes.contents(id)
	var kinds: Array[String] = []
	for kind: String in inside:
		if not kind in kinds:
			kinds.append(kind)
	for kind in kinds:
		var n := inside.count(kind)
		var about := _about(kind)
		var b := _card(kind, about[0] + ("  x%d" % (n * Game.AMMO_FOUND) if kind == "ammo" else ("  x%d" % n if n > 1 else "")), about[2], about[1], false)
		var full := kind in ["medkit", "ammo"] and not Game.room_for(Net.my_id, kind)
		b.text = "Inventory full" if full else "Take"
		b.disabled = full
		b.pressed.connect(_take.bind(kind))
		_takes.append(b)
	if kinds.is_empty():
		Ui.label(_page, "Empty.", Rect2(40, _y + 4, 260, 20), 14, DIM.lightened(0.2))
	var hint := "%s  %s" % [Game.btn_for("interact"), "Close" if kinds.is_empty() else "Take everything"]
	Ui.label(_page, hint, Rect2(40, 328, 300, 16), 10, BLUE)


## [name, what it does, colour]
func _about(kind: String) -> Array:
	match kind:
		"medkit":
			return ["MEDKIT", "Heals 40% of your max health.", GREEN]
		"ammo":
			return ["AMMO", "Loads any weapon but your first.", DroppedItem.COLORS["ammo"]]
		"key":
			return ["KEY", "Opens any locked door.", GOLD]
		"half":
			var who := world.stashes.half_id()
			return ["%s CELL KEY: HALF" % who.to_upper(), "Yours for good.", Game.RIVALS[who]["color"]]
		"credits":
			return ["%d CREDITS" % Game.CREDITS_COMMANDER, "Paid at the end of the run.", GOLD]
	return ["MUSIC TAPE", "To play: +20%% speed, %d credits a kill." % Game.TAPE_CREDITS, Game.TAPE_COLOR]


func _art(item: String) -> Array:
	if item == "half":
		return [HALVES, Rect2(half_frame(world.stashes.half_id(), Game.HALF_SHIP) * 64, 0, 64, 40)]
	if item == "credits":
		return [CREDITS, Rect2(0, 0, 64, 40)]
	return super(item)


func _right() -> void:
	Ui.label(_page, "YOU CARRY", Rect2(336, 50, 260, 14), 10, DIM)
	_y = 66.0
	var me := Net.my_id
	for row: Array in [["medkit", "MEDKIT", GREEN], ["ammo", "AMMO", DroppedItem.COLORS["ammo"]], ["shield", "SHIELD", BLUE], ["overcharge", "OVERCHARGE CELL", DroppedItem.COLORS["overcharge"]]]:
		if Game.item_count(me, row[0]) > 0:
			_row(ITEMS, region(row[0]), "%s  x%d" % [row[1], Game.item_count(me, row[0])], "", row[2])
	for kind: String in Game.specials(me, "medkit") + Game.specials(me, "ammo"):
		_row(ITEMS, region(kind), "%s  x%d" % [Game.kind_name(kind), Game.item_count(me, kind)], "", DroppedItem.tint(kind))
	if Game.keys > 0:
		_row(KEY_ICON, Rect2(0, 0, 64, 40), "KEY  x%d" % Game.keys, "", GOLD)
	if _y == 66.0:
		Ui.label(_page, "Nothing yet.", Rect2(338, _y, 260, 20), 10, DIM)


func _take(kind: String) -> void:
	Net.request_loot(id, kind)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var left := world.stashes.contents(id).filter(func(kind: String) -> bool:
			return not kind in ["medkit", "ammo"] or Game.room_for(Net.my_id, kind))
		for kind: String in left:
			_take(kind)
		if left.is_empty():
			close()
	else:
		super(event)
