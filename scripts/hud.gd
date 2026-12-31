class_name Hud
extends CanvasLayer
## On-screen UI: RIG health spine, weapon/ammo, XP, terminals, messages,
## boss bar, prompts, plus pause and end-of-run screens.

var world: World
var prompt := ""  ## set every frame by whatever wants to show a prompt

var _draw_node: HudDraw
var _msg: Label
var _msg_t := 0.0
var _prompt: Label
var _closed_at := -1000
var _speech: Control
var _count: Label  ## the extraction's countdown
var _gadgets: Dictionary = {}  ## kind -> [picture, what it has left]
var _shots: Array[Label] = []  ## under each weapon's picture: what it has left
var _level: Label
var _terms: Label
var _weapon: Label
var _sprint: Label
var _boss_name: Label
var _panel: ColorRect
var _panel_title: Label
var _panel_body: Label
var _panel_kind := ""  # "" | pause | dead | won
var _queue: Array = []  ## messages waiting for their turn: [text, color]
var _pause_menu: VBoxContainer
var _pause_buttons: Array[Button] = []
var _options: OptionsMenu
var _subway: Control  ## the open station, merchant or inventory menu
var _weapon_icons: Array[TextureRect] = []
var _team: Label  ## multiplayer: friends' health and area
var _spect: Label
var _tape: Label  ## what the music tape has left
var _room: Label  ## the room one is in, under the minimap
var _malus: Label  ## my deals, under it
var _bonus: Label
var _upgrade: UpgradeMenu
var _minimap: Minimap
var _full_map: Control
var _calm_t := 0.0  ## seconds without a monster close by (the upgrade menu waits for calm)


class HudDraw:
	extends Control
	var hud: Hud

	func _draw() -> void:
		hud.draw_widgets(self)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_node = HudDraw.new()
	_draw_node.hud = self
	_draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw_node)
	_minimap = Minimap.new()
	_minimap.world = world
	_minimap.position = Vector2(8, 8)
	add_child(_minimap)
	_full_map = Control.new()  # full-screen map (M / Back), drawn by the minimap
	_full_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_full_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_map.visible = false
	_full_map.draw.connect(func() -> void: _minimap.draw_full(_full_map, Rect2(40, 24, 560, 312)))
	var map_layer := CanvasLayer.new()  # above the world's own layers (lights, glow)
	map_layer.layer = 90
	add_child(map_layer)
	map_layer.add_child(_full_map)

	_level = _label(Vector2(100, 8), 12, Color(1.0, 0.85, 0.45))
	_terms = _label(Vector2(400, 8), 11, Color(0.55, 0.95, 1.0))
	_terms.size = Vector2(228, 16)
	_terms.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sprint = _label(Vector2(34, 328), 9, Color(0.55, 1.0, 0.75))
	_weapon = _label(Vector2(308, 296), 12, Color(0.9, 0.92, 0.95))
	_weapon.size = Vector2(320, 16)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_msg = _label(Vector2(0, 58), 15, Color.WHITE)
	_msg.size = Vector2(640, 20)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count = _label(Vector2(0, 30), 20, Color.WHITE)
	_count.size = Vector2(640, 26)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt = _label(Vector2(0, 300), 12, Color(0.6, 1.0, 1.0))
	_prompt.size = Vector2(640, 20)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name = _label(Vector2(0, 318), 10, Color(1.0, 0.55, 0.45))
	_boss_name.size = Vector2(640, 14)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.text = "GUARDIAN"
	_team = _label(Vector2(220, 6), 9, Color(0.7, 0.8, 0.9))
	_team.size = Vector2(200, 40)
	_team.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tape = _label(Vector2(430, 40), 9, Game.TAPE_COLOR)
	_tape.size = Vector2(200, 30)
	_tape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_room = _label(Vector2(10, 96), 11, Color(0.92, 0.94, 0.97))
	_malus = _label(Vector2(10, 114), 9, Color(1.0, 0.45, 0.35))
	_bonus = _label(Vector2(10, 114), 9, Color(0.5, 1.0, 0.6))
	_spect = _label(Vector2(0, 280), 12, Color(1.0, 0.8, 0.5))
	_spect.size = Vector2(640, 16)
	_spect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spect.visible = false

	var weapons_tex: Texture2D = preload("res://assets/icons/tools.png")
	var tools := Game.tools()
	for i in tools.size():
		var at := AtlasTexture.new()
		at.atlas = weapons_tex
		at.region = Rect2(int(tools[i]["icon"]) * 160, 0, 160, 80)
		var pic := TextureRect.new()
		pic.texture = at
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.size = Vector2(40, 20)
		pic.position = Vector2(628 - 40 - (tools.size() - 1 - i) * 44, 318)
		add_child(pic)
		_weapon_icons.append(pic)
		var left := _label(pic.position + Vector2(0, 10), 9, Color.WHITE)
		left.size = Vector2(40, 12)
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_shots.append(left)

	_panel = ColorRect.new()
	_panel.color = Color(0, 0, 0, 0.78)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	add_child(_panel)
	_panel_title = _label(Vector2(0, 110), 30, Color(1.0, 0.3, 0.25))
	_panel_title.size = Vector2(640, 40)
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.reparent(_panel)
	_panel_body = _label(Vector2(0, 160), 12, Color(0.85, 0.88, 0.9))
	_panel_body.size = Vector2(640, 120)
	_panel_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_body.reparent(_panel)

	_pause_menu = VBoxContainer.new()
	_pause_menu.theme = Game.ui_theme()
	_pause_menu.position = Vector2(250, 170)
	_pause_menu.size = Vector2(140, 90)
	_pause_menu.add_theme_constant_override("separation", 5)
	_pause_menu.visible = false
	_panel.add_child(_pause_menu)
	for spec in [["RESUME", _set_pause.bind(false)], ["OPTIONS", _open_options], ["QUIT TO TITLE", _to_title]]:
		var b := Button.new()
		b.text = spec[0]
		b.add_theme_font_size_override("font_size", 13)
		b.theme_type_variation = "MenuItem"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(spec[1])
		_pause_menu.add_child(b)
		_pause_buttons.append(b)


func _enter_tree() -> void:
	if not Game.message.is_connected(_on_message):
		Game.message.connect(_on_message)
		Game.message_next.connect(_on_message_next)


func _exit_tree() -> void:
	if Game.message.is_connected(_on_message):
		Game.message.disconnect(_on_message)
		Game.message_next.disconnect(_on_message_next)


func _label(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Ui.label(self, "", Rect2(pos, Vector2.ZERO), font_size, color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


func _on_message_next(text: String, color: Color) -> void:
	_queue.append([text, color])


func _on_message(text: String, color: Color) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_msg_t = 3.0


func _process(delta: float) -> void:
	if is_instance_valid(_subway) or is_instance_valid(_upgrade):  # online, he can die (or the run end) with a menu open
		var me := world.player_by_peer(Net.my_id)
		if me == null or me.dead or world.state != "play":
			for m: Variant in [_subway, _upgrade]:
				if is_instance_valid(m):
					(m as Node).queue_free()
			get_tree().paused = false
	if _panel_kind == "pause" and not Net.shared():
		get_tree().paused = true  # nothing else (an area that finishes loading) may start the game again behind it
	_msg_t -= delta
	if _msg_t <= 0.0 and not _queue.is_empty() and not menu_open():
		var next: Array = _queue.pop_front()
		_on_message(next[0], next[1])
		_msg_t = 5.0  # it's long, and it says what to do
	_msg.modulate.a = clampf(_msg_t, 0.0, 1.0)
	_msg.visible = not menu_open()  # their titles stand there
	var p := world.player
	_level.text = "LV %d" % Game.level + ("  MAX" if Game.level >= Game.MAX_LEVEL else "")
	_terms.text = "%s   COMPUTERS %d / %d" % [str(world.data["name"]), Game.online_count(), Game.AREA_ORDER.size()]
	var room := world.gen.room_at(Vector2i((p.global_position / World.TILE).floor())) if p else -1
	_room.text = "" if room < 0 else ShipMaps.room_name(world.area, world.gen.names[room]).to_upper()
	if p:
		var w := p.current()
		_weapon.text = str(w["name"]) + ("  RELOADING" if p.reloading > 0.0 else "")
		if str(w.get("what", "")) == "wolf":  # your pack: the wolf, plus its pups once upgraded
			_weapon.text += "  %d/%d" % [p.wolf_count(), 1 + int(w.get("pups", 0))]
		elif str(w["kind"]) == "craft":  # what he makes, and what it costs
			_weapon.text = "%s   %d / %d CREDITS" % [w["name"] if w["what"] != "gadget" else str(Game.GADGETS[p.craft_kind()]["name"]).get_slice(" ", 0), w["credits"], p.funds()]
		elif w.has("what"):
			var n := world.structure_count(str(w["what"]), p.peer_id)
			_weapon.text += ("  %d/%d" % [n, int(w["max"])]) if int(w["max"]) > 0 else ("  x%d" % n)
		if p.stim_t > 0.0:
			_weapon.text += "  STIM %ds" % ceili(p.stim_t)
		if not p.mixes.is_empty() and not (p.mixes[p.weapon] as Array).is_empty():  # Gold's ammo in it, and how much
			var next: Array = p.mixes[p.weapon][0]
			_weapon.text += "  %s %d" % [Game.kind_name("ammo:" + str(next[0])).trim_suffix(" AMMO"), next[1]]
		if p.creatine_t > 0.0:
			_weapon.text += "  CREATINE %ds" % ceili(p.creatine_t)
		if p.over_t > 0.0:
			_weapon.text += "  OVERCHARGE %ds" % ceili(p.over_t)
		if p.energy_t > 0.0:
			_weapon.text += "  ENERGY %ds" % ceili(p.energy_t)
	for i in _weapon_icons.size():
		var unlocked := i < Game.level
		_weapon_icons[i].visible = unlocked
		if p:  # the upgraded pistol is another gun
			(_weapon_icons[i].texture as AtlasTexture).region.position.x = int(p.tool(i)["icon"]) * 160
		_weapon_icons[i].modulate = Color.WHITE if p and i == p.weapon else Color(1, 1, 1, 0.35)
		_shots[i].visible = unlocked and i > 0 and p != null
		if _shots[i].visible:
			var n := p.uses_left(i)
			_shots[i].text = str(n)
			_shots[i].modulate = Color(1.0, 0.35, 0.3) if n == 0 else Color(1, 1, 1, 1.0 if i == p.weapon else 0.6)
	_update_gadgets(p)
	var blind := Game.deal_flag(Net.my_id, "no_map")
	_full_map.visible = _full_map.visible and not blind
	_minimap.visible = not _full_map.visible and not blind
	_update_deals()
	_update_team()
	var left := ceili(Game.tape_left)
	_tape.text = "" if left <= 0 else "%s  %d:%02d\n+20%% speed    %d credits" % [Game.TAPES[Game.current_tape()], left / 60, left % 60, Game.tape_credits]
	_tick_upgrade(delta)
	if prompt == "" and p and p.is_local() and not p.dead and p.hp <= p.max_hp * 0.35 and p.medkit_at_hand() != "" and p.heal_mult() > 0.0:
		prompt = "%s USE A %s  (%d)" % [Game.btn_for("heal"), Game.kind_name(p.medkit_at_hand()), Game.item_count(p.peer_id, p.medkit_at_hand())]
	if prompt == "" and p and p.is_local() and not p.dead and p.uses_left() == 0 and p.loads(p.weapon, p.ammo_for()) > 0:
		prompt = "%s LOAD %s  (%d)" % [Game.btn_for("reload"), Game.kind_name(p.ammo_for()), Game.item_count(p.peer_id, p.ammo_for())]
	_tick_count()
	_sprint.text = "SPRINT" if Game.sprinting and p and p.is_local() and not p.dead else ""
	_prompt.text = prompt
	prompt = ""
	_boss_name.visible = world.active_boss != null and not world.active_boss.dead
	_boss_name.text = world.boss_name
	_draw_node.queue_redraw()
	if _full_map.visible:
		_full_map.queue_redraw()


## A spin just paid at the slot machine (spin_now): open the picker there and then. Otherwise (a run resumed with a
## pick still to make), once nothing has been close for a moment, so it never pops up in the middle of a fight.
var spin_now := false
static var _put_off := false  ## he left the reels without choosing: they only open again at the machine


func _tick_upgrade(delta: float) -> void:
	var p := world.player
	if p == null or not p.is_local() or p.dead or Game.picks_left(p.peer_id) <= 0 \
			or world.state != "play" or is_instance_valid(_upgrade):
		_calm_t = 0.0
		return
	var danger := p.building or p.pulling
	for e: Enemy in world.enemies:
		if not e.dead and not e.disguised and e.global_position.distance_to(p.global_position) < 220.0:
			danger = true
			break
	if Game.upgrade_offers(p.peer_id, p.char_id).is_empty():  # nothing to choose until he owns more side-grades
		return
	_calm_t = 0.0 if danger else _calm_t + delta
	if _put_off and not spin_now:
		return
	if _calm_t < 2.0 and not spin_now:
		if prompt == "":
			prompt = "UPGRADE READY: GET SOMEWHERE SAFE TO CHOOSE"
		return
	if _panel_kind != "" or is_instance_valid(_subway):
		return
	_calm_t = 0.0
	spin_now = false
	_put_off = false
	_upgrade = UpgradeMenu.new()
	_upgrade.player = p
	_upgrade.left.connect(func() -> void: _put_off = true)
	_upgrade.tree_exited.connect(func() -> void: _closed_at = Time.get_ticks_msec())
	add_child(_upgrade)


func _update_deals() -> void:
	var bonus: Array[String] = []
	_malus.text = ""
	for d: Dictionary in Game.deals.get(Net.my_id, []):
		var info: Dictionary = Game.DEALS[d["id"]]
		if not d["on"]:
			var left := ceili(Game.malus_left(Net.my_id))
			_malus.text = "%s\n%s\n(bonus in %d:%02d)" % [info["name"], info["malus"], left / 60, left % 60]
		elif d["id"] == "leech":
			bonus.append("%s  %d/10" % [info["name"], d["n"]])
		elif info.has("n"):
			bonus.append(("%s  x%d" % [info["name"], d["n"]]) if int(d["n"]) > 0 else "%s  used up" % info["name"])
		else:
			bonus.append(str(info["name"]))
	_bonus.text = "\n".join(bonus)
	_bonus.position.y = 166.0 if _malus.text != "" else 114.0


func _update_team() -> void:
	_team.visible = Net.online
	if not Net.online:
		_spect.visible = false
		return
	var lines: Array[String] = []
	for id in Net.players:
		if id == Net.my_id:
			continue
		var d: Dictionary = Net.players[id]
		var status := "%d/%d" % [ceili(float(d["hp"])), int(d["mhp"])]
		if bool(d.get("gone", false)):
			status = "DEAD"
		elif float(d.get("down", 0.0)) > 0.0:
			status = "DOWN %ds" % ceili(float(d["down"]))
		elif Net.waiting(id):
			status = "IN THE METRO"
		lines.append("%s   %s" % [str(d["name"]), status])
	_team.text = "\n".join(lines)
	var me_dead := bool(Net.players.get(Net.my_id, {}).get("gone", false))  # down: still your own view
	_spect.visible = (me_dead or Net.waiting(Net.my_id)) and world.state == "play"
	if _spect.visible:
		_spect.text = ("IN THE METRO   ·   WATCHING" if Net.waiting(Net.my_id) else "YOU DIED   ·   SPECTATING") + " %s   ·   %s / %s to switch" % [
			Net.spectating_name(), Game.btn_for("prev_weapon"), Game.btn_for("next_weapon")]


## Gold's gadgets, above the weapons: what's left in each, and the key of the stasis module
func _update_gadgets(p: Player) -> void:
	var x := 628.0
	for kind: String in Game.GADGETS:
		if not _gadgets.has(kind):
			var at := AtlasTexture.new()
			at.atlas = preload("res://assets/icons/tools.png")
			at.region = Rect2(int(Game.GADGETS[kind]["icon"]) * 160, 0, 160, 80)
			var icon := TextureRect.new()
			icon.texture = at
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.size = Vector2(36, 18)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(icon)
			var l := _label(Vector2.ZERO, 10, Color.WHITE)
			l.size = Vector2(60, 14)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_gadgets[kind] = [icon, l]
		var g: Dictionary = p.gadgets.get(kind, {}) if p else {}
		var pic: TextureRect = _gadgets[kind][0]
		var text: Label = _gadgets[kind][1]
		pic.visible = not g.is_empty()
		text.visible = pic.visible
		if g.is_empty():
			continue
		text.text = ("%s  " % Game.btn_for("stasis") if kind == "stasis" else "") + str(int(g["n"]))
		text.modulate = Color(1.0, 0.35, 0.3) if int(g["n"]) == 0 else Color.WHITE
		text.position = Vector2(x - 60, 279)
		pic.position = Vector2(x - (80 if kind == "stasis" else 58), 276)
		x -= 90.0


func _tick_count() -> void:
	var x := world.extraction
	_count.visible = x != null and world.state == "play" and x.state in [Extraction.COUNT, Extraction.READY]
	if not _count.visible:
		return
	if x.state == Extraction.READY:
		var n := x.crew()
		_count.text = "POD READY" + ("  ·  ABOARD %d / %d" % [n.x, n.y] if n.y > 1 else "")
	else:
		var s := ceili(x.left)
		_count.text = "%d:%02d" % [s / 60, s % 60] + ("" if x.held else "  RETURN TO THE CIRCLE")
	_count.modulate = Extraction.GREEN if x.held or x.state == Extraction.READY else Extraction.RED


func draw_widgets(c: Control) -> void:
	var p := world.player
	if p == null:
		return
	# XP bar
	c.draw_rect(Rect2(100, 26, 110, 4), Color(0, 0, 0, 0.6))
	c.draw_rect(Rect2(100, 26, 110 * Game.xp_progress(), 4), Color(1.0, 0.8, 0.3))
	# one box per area computer, in subway order
	var n := Game.AREA_ORDER.size()
	for i in n:
		var on := Game.terminals_online.has(Game.AREA_ORDER[i])
		var r := Rect2(628 - (n - i) * 14, 26, 10, 10)
		c.draw_rect(r, Color(0.35, 0.9, 1.0) if on else Color(0.1, 0.12, 0.14))
		c.draw_rect(r, Color(0.35, 0.9, 1.0, 0.8), false, 1.0)
	# RIG spine (5 segments of max_hp / 5 each), bottom-left
	var segs := 5
	var seg_hp := float(p.max_hp) / segs
	var hpf := p.hp / p.max_hp
	var col := Color(0.3, 1.0, 0.7) if hpf > 0.5 else (Color(1.0, 0.85, 0.2) if hpf > 0.25 else Color(1.0, 0.2, 0.15))
	var blink := hpf <= 0.3 and int(Time.get_ticks_msec() / 200.0) % 2 == 0
	c.draw_rect(Rect2(14, 236, 14, 112), Color(0, 0, 0, 0.55))
	for i in segs:
		var fill := clampf((p.hp - i * seg_hp) / seg_hp, 0.0, 1.0)  # bottom segment first
		var r := Rect2(17, 330 - i * 21, 8, 18)
		c.draw_rect(r, Color(0.08, 0.1, 0.1))
		if fill > 0.0:
			c.draw_rect(Rect2(r.position + Vector2(0, 18 * (1.0 - fill)), Vector2(8, 18 * fill)),
				col if not blink else col.darkened(0.6))
		c.draw_rect(r, Color(col, 0.6), false, 1.0)
	# shield (upgrades), left of the spine
	if p.shield > 0.0:
		var sk := clampf(p.shield / p.max_hp, 0.0, 1.0)
		c.draw_rect(Rect2(9, 236 + 112 * (1.0 - sk), 3, 112 * sk), Color(0.45, 0.75, 1.0))
	if p.armor > 0.0:  # the dispenser's shield, further left
		var ak := p.armor / Game.SHIELD_HP
		c.draw_rect(Rect2(4, 236 + 112 * (1.0 - ak), 3, 112 * ak), Color(0.8, 0.95, 1.0))
	# ammo pips (guns) or cooldown bar (melee / summons), bottom-right
	var w := p.current()
	if not p.uses_ammo():
		var k := p.build_progress if p.building else p.readiness()
		c.draw_rect(Rect2(548, 312, 80, 4), Color(0.2, 0.2, 0.22))
		c.draw_rect(Rect2(548, 312, 80 * k, 4), Color(1.0, 0.85, 0.4) if k >= 1.0 else Color(0.6, 0.55, 0.4))
	else:
		_draw_ammo(c, p, w)
	_draw_boss(c)


func _draw_ammo(c: Control, p: Player, w: Dictionary) -> void:
	var mag := int(w["mag"])
	var ammo := p.ammo[p.weapon]
	var pip_w := 3.0 if mag > 12 else 5.0
	var x0 := 628.0 - mag * (pip_w + 1.0)
	for i in mag:
		var r := Rect2(x0 + i * (pip_w + 1.0), 312, pip_w, 4)
		c.draw_rect(r, Color(1.0, 0.85, 0.4) if i < ammo else Color(0.2, 0.2, 0.22))
	if p.reloading > 0.0:
		var k := 1.0 - p.reloading / p.reload_total
		c.draw_rect(Rect2(x0, 308, (628.0 - x0) * k, 2), Color(0.5, 0.9, 1.0))


func _draw_boss(c: Control) -> void:
	var x := world.extraction
	if x != null and _count.visible:  # what the pod has left, under the countdown
		var k := clampf(x.hp / Extraction.HP, 0, 1)
		var tone := Extraction.GREEN if k > 0.5 else (Color(1.0, 0.75, 0.3) if k > 0.25 else Extraction.RED)
		c.draw_rect(Rect2(245, 58, 150, 5), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(245, 58, 150 * k, 5), tone)
		c.draw_rect(Rect2(245, 58, 150, 5), Color(tone, 0.7), false, 1.0)
		c.draw_string(c.get_theme_default_font(), Vector2(245, 73), "POD  %d / %d" % [ceili(x.hp), Extraction.HP], HORIZONTAL_ALIGNMENT_CENTER, 150, 8, tone)
	var b := world.active_boss
	if b != null and is_instance_valid(b) and not b.dead:
		c.draw_rect(Rect2(170, 332, 300, 6), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(170, 332, 300 * clampf(b.hp / b.max_hp, 0, 1), 6), Color(0.8, 0.15, 0.1))
		c.draw_rect(Rect2(170, 332, 300, 6), Color(1, 0.5, 0.4, 0.7), false, 1.0)


# ------------------------------------------------------------------ panels
func show_end(won: bool, mask_piece: bool, pay: Dictionary) -> void:
	if Net.is_host():
		Game.clear_save()  # the run is over: nothing to resume
	Sfx.set_tension(false)  # the Death's music never follows you out of an area
	_panel_kind = "won" if won else "dead"
	_panel.visible = true
	_panel_body.visible = true
	_pause_menu.visible = false
	_panel_title.text = "EXTRACTED" if won else "SIGNAL LOST"
	_panel_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.85) if won else Color(1.0, 0.3, 0.25))
	var t := int(Game.run_time)
	var actions := "%s  New run        %s  Title" % [Game.btn("A", "ENTER"), Game.btn("B", "ESC")]
	if Net.online and not Net.is_host():
		actions = "Waiting for the host to start a new run…        %s  Leave" % Game.btn("B", "ESC")
	var mask := ""
	if mask_piece:
		mask = "MASK PIECE SAVED  %d / %d\n\n" % [Game.mask_pieces, Game.MASK_PIECES]
	elif Game.mask_this_run:
		mask = "The mask piece is lost\n\n"
	var money := "CREDITS  +%d%s\n\n" % [pay["total"], "    (music tape +%d)" % pay["tape"] if pay["tape"] > 0 else ""]
	if won:
		money = "CREDITS  +%d    (total %d)\nTime +%d    Bosses (%d) +%d%s%s\n\n" % [pay["total"], Game.credits, pay["time"], Game.bosses_killed.size(), pay["bosses"],
			"  (all killed: x%s)" % Game.CREDITS_ALL_BOSSES if pay["all"] else "",
			("    Safes +%d" % pay["safe"] if pay["safe"] > 0 else "")
			+ ("    Blood Money +%d" % pay["deal"] if pay["deal"] > 0 else "")
			+ ("    Music tape +%d" % pay["tape"] if pay["tape"] > 0 else "")]
	if pay["gold"] > 0:
		money = "%s\nGold's due: %d fell where he stood +%d\n\n" % [money.trim_suffix("\n\n"), pay["gold"], pay["gold"]]
	_panel_body.text = "Time %d:%02d    Kills %d    Level %d    Computers %d/%d\n\n%s%s%s" % [
		t / 60, t % 60, Game.kills, Game.level, Game.online_count(), Game.AREA_ORDER.size(), money, mask, actions]


func _set_pause(on: bool) -> void:
	get_tree().paused = on and not Net.shared()  # the game keeps running for your friends
	_panel.visible = on
	_panel_kind = "pause" if on else ""
	_pause_menu.visible = on
	_panel_body.visible = not on
	if on:
		_panel_title.text = "PAUSED"
		_panel_title.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
		_pause_buttons[0].grab_focus()


func _open_options() -> void:
	_options = OptionsMenu.new()
	add_child(_options)
	_options.closed.connect(_pause_buttons[1].grab_focus)


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_options) or is_instance_valid(_subway):
		return
	if _panel_kind == "" and _full_map.visible and event.is_action_pressed("pause"):
		toggle_map()  # Esc (or Start) closes the full map before it would pause
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and _panel_kind == "" and not is_instance_valid(_upgrade) \
			and world.state == "play" and world.player and world.player.is_local() and not world.player.dead:
		_open_menu(InventoryMenu.new())
		get_viewport().set_input_as_handled()
	elif _panel_kind == "" and event.is_action_pressed("pause") and world.state == "play":
		_set_pause(true)
		get_viewport().set_input_as_handled()
	elif _panel_kind == "pause":
		if event.is_action_pressed("pause") or event.is_action_pressed("back"):
			_set_pause(false)
			get_viewport().set_input_as_handled()
	elif _panel_kind == "dead" or _panel_kind == "won":
		if event.is_action_pressed("confirm") and Net.is_host():
			get_tree().paused = false
			if Net.online:
				Net.restart()
			else:
				Game.launch()
		elif event.is_action_pressed("back") and (not event is InputEventKey or event.is_action_pressed("ui_cancel")):
			_to_title()  # Escape or B, not Backspace


func _to_title() -> void:
	Game.quit_to_title()


## Subway console: pick another area (the current one isn't listed). Pauses the game.
func toggle_map() -> void:
	if not _full_map.visible and Game.deal_flag(Net.my_id, "no_map"):
		Game.say("BLIND FAITH: NO MAP", Color(1.0, 0.5, 0.4))
		return
	_full_map.visible = not _full_map.visible


func open_subway_menu() -> void:
	if _panel_kind != "" or is_instance_valid(_subway):
		return
	var m := SubwayMenu.new()
	m.current_area = world.area
	_open_menu(m)


## a menu over the game (the pause and the end screens stop the player by themselves)
## a menu was closed a moment ago: the button that did it isn't for the game
func just_closed() -> bool:
	return Time.get_ticks_msec() - _closed_at < 200


## Only the pause menu (its options too) and the metro map stop the game, solo: it goes on behind every other one
func menu_open() -> bool:
	return _panel_kind != "" or is_instance_valid(_subway) or is_instance_valid(_upgrade)


## what lies in a locker
func open_stash(id: int) -> bool:
	if _panel_kind != "" or menu_open():
		return false
	var m := StashMenu.new()
	m.world = world
	m.id = id
	_open_menu(m)
	return true


func open_dispenser(sells: String) -> void:
	if _panel_kind == "" and not menu_open():
		var m := DispenserMenu.new()
		m.sells = sells
		_open_menu(m)


func open_memorial() -> void:
	if _panel_kind == "" and not menu_open():
		_open_menu(MemorialMenu.new())


## somebody talks to the player
func speak(who: String, words: String, color: Color) -> void:
	if is_instance_valid(_speech):
		_speech.queue_free()
	_speech = ColorRect.new()
	(_speech as ColorRect).color = Color(0.02, 0.02, 0.03, 0.88)
	_speech.position = Vector2(150, 226)
	_speech.size = Vector2(340, 58)
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_speech)
	var edge := ColorRect.new()
	edge.color = color
	edge.size = Vector2(3, 58)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech.add_child(edge)
	var name_tag := _label(Vector2(14, 5), 11, color)
	name_tag.text = who
	name_tag.reparent(_speech, false)
	var said := _label(Vector2(14, 20), 12, Color.WHITE)
	said.size = Vector2(316, 34)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.text = words
	said.reparent(_speech, false)
	var t := _speech.create_tween()
	t.tween_interval(8.0)
	t.tween_property(_speech, "modulate:a", 0.0, 0.6)
	t.tween_callback(_speech.queue_free)


## this area isn't on screen any more: whatever was open must not be there on the way back
func shut() -> void:
	for m: Variant in [_upgrade, _options]:
		if is_instance_valid(m):
			(m as Node).queue_free()
	_full_map.visible = false
	if _panel_kind == "pause":
		_panel.visible = false
		_panel_kind = ""


## the merchant's deals
func open_deal_menu() -> void:
	if _panel_kind != "" or is_instance_valid(_subway) or is_instance_valid(_upgrade):
		return
	var m := DealMenu.new()
	m.area = world.area
	_open_menu(m)


func _open_menu(menu: Control) -> void:
	menu.tree_exited.connect(func() -> void: _closed_at = Time.get_ticks_msec())
	_subway = menu
	var above := CanvasLayer.new()  # above the world's own layers (lights, glow)
	above.layer = 100
	add_child(above)
	above.add_child(_subway)
	_subway.tree_exited.connect(above.queue_free)
