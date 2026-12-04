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
var _level: Label
var _terms: Label
var _weapon: Label
var _boss_name: Label
var _panel: ColorRect
var _panel_title: Label
var _panel_body: Label
var _panel_kind := ""  # "" | pause | dead | won
var _pause_menu: VBoxContainer
var _pause_buttons: Array[Button] = []
var _options: OptionsMenu
var _subway: SubwayMenu
var _weapon_icons: Array[TextureRect] = []
var _horde: Label  ## The Horde: phase / countdown under the launch bar
var _team: Label  ## multiplayer: friends' health and area
var _spect: Label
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
	_full_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_full_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_map.visible = false
	_full_map.draw.connect(func() -> void: _minimap.draw_full(_full_map, Rect2(40, 24, 560, 312)))
	add_child(_full_map)

	_level = _label(Vector2(100, 8), 12, Color(1.0, 0.85, 0.45))
	_terms = _label(Vector2(400, 8), 11, Color(0.55, 0.95, 1.0))
	_terms.size = Vector2(228, 16)
	_terms.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon = _label(Vector2(470, 296), 12, Color(0.9, 0.92, 0.95))
	_weapon.size = Vector2(158, 16)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_msg = _label(Vector2(0, 58), 15, Color.WHITE)
	_msg.size = Vector2(640, 20)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt = _label(Vector2(0, 300), 12, Color(0.6, 1.0, 1.0))
	_prompt.size = Vector2(640, 20)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name = _label(Vector2(0, 318), 10, Color(1.0, 0.55, 0.45))
	_boss_name.size = Vector2(640, 14)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.text = "GUARDIAN"
	_horde = _label(Vector2(170, 15), 9, Color(0.9, 0.85, 0.75))
	_horde.size = Vector2(300, 28)
	_horde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_horde.visible = false
	_team = _label(Vector2(220, 6), 9, Color(0.7, 0.8, 0.9))
	_team.size = Vector2(200, 40)
	_team.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spect = _label(Vector2(0, 280), 12, Color(1.0, 0.8, 0.5))
	_spect.size = Vector2(640, 16)
	_spect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spect.visible = false

	var weapons_tex: Texture2D = preload("res://assets/sprites/weapons.png")
	var tools := Game.tools()
	for i in tools.size():
		var at := AtlasTexture.new()
		at.atlas = weapons_tex
		at.region = Rect2(int(tools[i]["icon"]) * 20, 0, 20, 10)
		var tr := TextureRect.new()
		tr.texture = at
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = Vector2(40, 20)
		tr.position = Vector2(628 - 40 - (tools.size() - 1 - i) * 44, 318)
		add_child(tr)
		_weapon_icons.append(tr)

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
		b.pressed.connect(spec[1])
		_pause_menu.add_child(b)
		_pause_buttons.append(b)



func _enter_tree() -> void:
	if not Game.message.is_connected(_on_message):
		Game.message.connect(_on_message)


func _exit_tree() -> void:
	if Game.message.is_connected(_on_message):
		Game.message.disconnect(_on_message)


func _label(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _on_message(text: String, color: Color) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_msg_t = 3.0


func _process(delta: float) -> void:
	_msg_t -= delta
	_msg.modulate.a = clampf(_msg_t, 0.0, 1.0)
	var p := world.player
	_level.text = "LV %d" % Game.level + ("  MAX" if Game.level >= Game.MAX_LEVEL else "")
	_terms.text = "%s   COMPUTERS %d / %d" % [str(world.data["name"]), Game.online_count(), Game.AREA_ORDER.size()]
	_update_horde()
	if p:
		var w := p.current()
		_weapon.text = str(w["name"]) + ("  RELOADING" if p.reloading > 0.0 else "")
		if w.has("what"):
			var n := world.structure_count(str(w["what"]))
			_weapon.text += ("  %d/%d" % [n, int(w["max"])]) if int(w["max"]) > 0 else ("  x%d" % n)
		if p.stim_t > 0.0:
			_weapon.text += "  STIM %ds" % ceili(p.stim_t)
	for i in _weapon_icons.size():
		var unlocked := i < Game.level
		_weapon_icons[i].visible = unlocked
		_weapon_icons[i].modulate = Color.WHITE if p and i == p.weapon else Color(1, 1, 1, 0.35)
	_update_team()
	_tick_upgrade(delta)
	_prompt.text = prompt
	prompt = ""
	_boss_name.visible = world.active_boss != null and not world.active_boss.dead
	_boss_name.text = world.boss_name
	_draw_node.queue_redraw()
	if _full_map.visible:
		_full_map.queue_redraw()


## Pending skill upgrade: open the picker once nothing has been close for a moment,
## so it never pops up in the middle of a fight.
func _tick_upgrade(delta: float) -> void:
	var p := world.player
	if p == null or not p.is_local() or p.dead or Game.picks_left(p.peer_id) <= 0 \
			or world.state != "play" or is_instance_valid(_upgrade):
		_calm_t = 0.0
		return
	var danger := p.building or p.pulling
	for e: Enemy in world.enemies:
		if not e.dead and e.global_position.distance_to(p.global_position) < 220.0:
			danger = true
			break
	_calm_t = 0.0 if danger else _calm_t + delta
	if _calm_t < 2.0:
		if prompt == "":
			prompt = "UPGRADE READY — get somewhere safe"
		return
	if _panel_kind != "" or is_instance_valid(_subway):
		return
	_calm_t = 0.0
	_upgrade = UpgradeMenu.new()
	_upgrade.player = p
	add_child(_upgrade)


## The Horde: launch sequence, day / night, Nexus and computers
func _update_horde() -> void:
	var h := Game.horde
	_horde.visible = not h.is_empty()
	if h.is_empty():
		return
	var line := ""
	if str(h["phase"]) == "day":
		var t := ceili(float(h["t"]))
		line = "DAY  ·  NIGHT %d IN %d:%02d" % [int(h["wave"]) + 1, t / 60, t % 60]
	else:
		line = "NIGHT %d  ·  %d LEFT" % [int(h["wave"]), int(h["left"])]
	var damaged: Array[String] = []
	var terms: Dictionary = h.get("terms", {})
	for a in Game.AREA_ORDER:
		if Game.terminals_online.has(a) and float(terms.get(a, Terminal.MAX_HP)) < Terminal.MAX_HP - 0.5:
			damaged.append("%s %d%%" % [str(Game.AREAS[a]["name"]), int(terms[a])])
	_horde.text = line + ("\nDAMAGED: " + ", ".join(damaged) if not damaged.is_empty() else "")


func _update_team() -> void:
	_team.visible = Net.online
	_team.position.y = 50.0 if _horde.visible else 6.0
	if not Net.online:
		_spect.visible = false
		return
	var lines: Array[String] = []
	for id in Net.players:
		if id == Net.my_id:
			continue
		var d: Dictionary = Net.players[id]
		var status := "DOWN" if bool(d["dead"]) else "%d/%d" % [ceili(float(d["hp"])), int(d["mhp"])]
		lines.append("%s   %s   %s" % [str(d["name"]), status, str(Game.AREAS[str(d["area"])]["name"])])
	_team.text = "\n".join(lines)
	var me_dead := bool(Net.players.get(Net.my_id, {}).get("dead", false))
	_spect.visible = me_dead and world.state == "play"
	if _spect.visible:
		_spect.text = "SPECTATING %s   ·   %s / %s to switch   ·   back when they ride the subway" % [
			Net.spectating_name(), Game.btn_for("prev_weapon"), Game.btn_for("next_weapon")]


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
	# ammo pips (guns) or cooldown bar (melee / summons), bottom-right
	var w := p.current()
	if not p.uses_ammo():
		var k := p.build_progress if p.building else p.readiness()
		c.draw_rect(Rect2(548, 312, 80, 4), Color(0.2, 0.2, 0.22))
		c.draw_rect(Rect2(548, 312, 80 * k, 4), Color(1.0, 0.85, 0.4) if k >= 1.0 else Color(0.6, 0.55, 0.4))
	else:
		_draw_ammo(c, p, w)
	_draw_boss(c)
	_draw_horde(c)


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


## The Horde: launch bar (top centre) and the Nexus health under it
func _draw_horde(c: Control) -> void:
	var h := Game.horde
	if h.is_empty():
		return
	var k := clampf(float(h["launch"]), 0.0, 1.0)
	c.draw_rect(Rect2(220, 6, 200, 7), Color(0, 0, 0, 0.7))
	c.draw_rect(Rect2(220, 6, 200 * k, 7), Color(0.4, 0.9, 1.0))
	c.draw_rect(Rect2(220, 6, 200, 7), Color(0.6, 0.9, 1.0, 0.8), false, 1.0)
	c.draw_string(ThemeDB.fallback_font, Vector2(150, 13), "LAUNCH", HORIZONTAL_ALIGNMENT_RIGHT, 66, 8,
		Color(0.6, 0.9, 1.0))
	c.draw_string(ThemeDB.fallback_font, Vector2(424, 13), "%d%%" % int(k * 100.0), HORIZONTAL_ALIGNMENT_LEFT,
		40, 8, Color(0.6, 0.9, 1.0))
	var nk := clampf(float(h["nexus"]) / maxf(float(h["nexus_max"]), 1.0), 0.0, 1.0)
	c.draw_rect(Rect2(270, 42, 100, 3), Color(0, 0, 0, 0.7))
	c.draw_rect(Rect2(270, 42, 100 * nk, 3), Color(0.35, 0.85, 1.0).lerp(Color(1.0, 0.3, 0.2), 1.0 - nk))
	c.draw_string(ThemeDB.fallback_font, Vector2(200, 46), "NEXUS", HORIZONTAL_ALIGNMENT_RIGHT, 66, 8,
		Color(0.6, 0.9, 1.0))


func _draw_boss(c: Control) -> void:
	var b := world.active_boss
	if b != null and is_instance_valid(b) and not b.dead:
		c.draw_rect(Rect2(170, 332, 300, 6), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(170, 332, 300 * clampf(b.hp / b.max_hp, 0, 1), 6), Color(0.8, 0.15, 0.1))
		c.draw_rect(Rect2(170, 332, 300, 6), Color(1, 0.5, 0.4, 0.7), false, 1.0)


# ------------------------------------------------------------------ panels
func show_end(won: bool) -> void:
	_panel_kind = "won" if won else "dead"
	_panel.visible = true
	_panel_body.visible = true
	_pause_menu.visible = false
	_panel_title.text = "EVAC SIGNAL SENT" if won else "SIGNAL LOST"
	_panel_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.85) if won else Color(1.0, 0.3, 0.25))
	var t := int(Game.run_time)
	var actions := "%s  New ship        %s  Title" % [Game.btn("A", "ENTER"), Game.btn("B", "BACKSPACE")]
	if Net.online and not Net.is_host():
		actions = "Waiting for the host to start a new ship…        %s  Leave" % Game.btn("B", "BACKSPACE")
	_panel_body.text = "Time %d:%02d    Kills %d    Level %d    Computers %d/4\n\n%s" % [
		t / 60, t % 60, Game.kills, Game.level, Game.online_count(), actions]
	if not Game.horde.is_empty():
		var h := Game.horde
		_panel_title.text = "THE SHIP BREAKS FREE" if won else "THE HORDE WINS"
		var nights := int(h["wave"]) - (0 if won or str(h["phase"]) == "day" else 1)
		_panel_body.text = "Time %d:%02d    Kills %d    Nights survived %d    Launch %d%%\n\n%s" % [
			t / 60, t % 60, Game.kills, nights, int(float(h["launch"]) * 100.0), actions]


func _set_pause(on: bool) -> void:
	get_tree().paused = on and not Net.online  # the game keeps running for your friends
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
	if _panel_kind == "" and event.is_action_pressed("pause") and world.state == "play":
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
				Game.start_run()
		elif event.is_action_pressed("back"):
			_to_title()


func _to_title() -> void:
	Game.quit_to_title()


## Subway console: pick another area (the current one isn't listed). Pauses the game.
func toggle_map() -> void:
	_full_map.visible = not _full_map.visible
	_minimap.visible = not _full_map.visible


func open_subway_menu() -> void:
	if _panel_kind != "" or is_instance_valid(_subway):
		return
	_subway = SubwayMenu.new()
	_subway.current_area = world.area
	add_child(_subway)
