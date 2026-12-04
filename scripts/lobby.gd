extends Control
## Multiplayer lobby. Host: opens the game on port 24680 and starts when ready.
## Join: type the host's IP. Everyone picks a name and a survivor (sprites only).

var _name: LineEdit
var _ip: LineEdit  ## join: invite code or IP
var _code: LineEdit  ## host: invite code to share
var _lan := ""
var _status: Label
var _list: Label
var _start: Button
var _connect: Button
var _mode: Button  ## host: Normal / The Horde
var _char_buttons: Dictionary = {}
var _hosting := false
var mode := ""  ## "host" or "join", set by the title screen before showing this scene


func _ready() -> void:
	theme = Game.ui_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var host := (mode if mode != "" else Game.lobby_mode) == "host"
	_label("HOST A GAME" if host else "JOIN A GAME", Vector2(0, 14), 22, Color(0.85, 0.15, 0.12), 640)

	_label("Name", Vector2(150, 48), 11, Color(0.7, 0.75, 0.8), 80)
	_name = LineEdit.new()
	_name.text = Net.my_name
	_name.position = Vector2(230, 44)
	_name.size = Vector2(180, 22)
	_name.max_length = 16
	_name.text_changed.connect(func(_t: String) -> void: _send_me())
	add_child(_name)

	# survivor choice: sprites only
	for i in Game.CHARACTER_ORDER.size():
		var id := Game.CHARACTER_ORDER[i]
		var b := Button.new()
		b.position = Vector2(222 + i * 68, 74)
		b.custom_minimum_size = Vector2(60, 60)
		b.size = Vector2(60, 60)
		var at := AtlasTexture.new()
		at.atlas = load(str(Game.CHARACTERS[id]["texture"]))
		at.region = Rect2(0, 0, 32, 32)
		b.icon = at
		b.expand_icon = true
		b.pressed.connect(_pick.bind(id))
		add_child(b)
		_char_buttons[id] = b

	if host:
		_start = Button.new()
		_start.text = "START"
		_start.position = Vector2(250, 304)
		_start.size = Vector2(140, 26)
		_start.pressed.connect(func() -> void: Net.start_game())
		add_child(_start)
		_mode = Button.new()
		_mode.position = Vector2(96, 304)
		_mode.size = Vector2(148, 26)
		_mode.pressed.connect(_toggle_mode)
		add_child(_mode)
		_label("Invite code", Vector2(120, 148), 11, Color(0.7, 0.75, 0.8), 110)
		_code = LineEdit.new()
		_code.editable = false
		_code.placeholder_text = "preparing…"
		_code.position = Vector2(230, 144)
		_code.size = Vector2(180, 24)
		add_child(_code)
		_small_button("COPY", Vector2(416, 144), _copy_code)
	else:
		_label("Code or IP", Vector2(120, 148), 11, Color(0.7, 0.75, 0.8), 110)
		_ip = LineEdit.new()
		_ip.placeholder_text = "paste the host's code"
		_ip.position = Vector2(230, 144)
		_ip.size = Vector2(180, 24)
		_ip.text_submitted.connect(func(_t: String) -> void: _on_connect())
		add_child(_ip)
		_small_button("PASTE", Vector2(416, 144), _paste_code)
		_connect = Button.new()
		_connect.text = "CONNECT"
		_connect.position = Vector2(250, 304)
		_connect.size = Vector2(140, 26)
		_connect.pressed.connect(_on_connect)
		add_child(_connect)
	var back := Button.new()
	back.text = "BACK"
	back.position = Vector2(396, 304)  # same row as START / CONNECT: nothing can overlap
	back.size = Vector2(100, 26)
	back.pressed.connect(_back)
	add_child(back)

	_status = _label("", Vector2(0, 176), 9, Color(0.6, 0.85, 1.0), 640)
	_list = _label("", Vector2(0, 214), 10, Color(0.85, 0.88, 0.9), 640)
	Net.invite.status.connect(_on_invite_status)
	Net.invite.code_changed.connect(_on_code)
	Net.lobby_changed.connect(_refresh)
	Net.connection_failed.connect(func(r: String) -> void: _status.text = r)
	_pick(Game.character)
	if host:
		_host()
		_start.grab_focus()
	else:
		_connect.grab_focus()


func _label(text: String, pos: Vector2, font_size: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, font_size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _pick(id: String) -> void:
	Game.character = id
	for k in _char_buttons:
		(_char_buttons[k] as Button).modulate = Color.WHITE if k == id else Color(0.4, 0.4, 0.45)
	_send_me()


func _send_me() -> void:
	Net.update_me(_name.text.strip_edges() if _name.text.strip_edges() != "" else "Player", Game.character)


func _host() -> void:
	var err := Net.host_game(_name.text)
	if err != OK:
		_status.text = "Could not open port %d (error %d).\nIs another copy of the game already hosting on this computer?" % [Net.PORT, err]
		return
	_hosting = true
	var ips: Array[String] = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254"):
			ips.append(a)
	if ips.size() > 0:
		_lan = "Same network: friends can also type %s" % ", ".join(ips)
	_refresh()


func _on_invite_status(text: String) -> void:
	_status.text = text + ("\n" + _lan if _lan != "" else "")


func _on_code(c: String) -> void:
	if _code:
		_code.text = c
		_code.placeholder_text = "no code"


func _copy_code() -> void:
	if _code.text != "":
		DisplayServer.clipboard_set(_code.text)
		_status.text = "Code copied. Send it to your friends."


func _paste_code() -> void:
	_ip.text = DisplayServer.clipboard_get().strip_edges()


func _small_button(text: String, pos: Vector2, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(56, 24)
	b.pressed.connect(action)
	add_child(b)


func _on_connect() -> void:
	if _ip.text.strip_edges() == "":
		_status.text = "Paste the code your host sent you (or type their IP)."
		return
	Net.join_game(_ip.text.strip_edges(), _name.text)


func _refresh() -> void:
	var lines: Array[String] = []
	for id in Net.players:
		var d: Dictionary = Net.players[id]
		lines.append("%s%s  ·  %s" % [str(d["name"]), "  (host)" if int(id) == 1 else "",
			str(Game.CHARACTERS[str(d["char"])]["name"])])
	_list.text = "\n".join(lines) + ("\n\nWaiting for the host to start…" if not Net.is_host() and Net.online else "")
	if _start:
		_start.disabled = not _hosting
	if _mode:
		_mode.text = "MODE: %s" % ("THE HORDE" if Net.game_mode == "horde" else "NORMAL")
	if Net.online:
		_list.text = "Mode: %s\n%s" % ["The Horde (defend the Nexus until launch)" if Net.game_mode == "horde"
			else "Normal (reboot the 4 computers)", _list.text]


func _toggle_mode() -> void:
	Sfx.play("beep", -4.0, 0.0)
	Net.set_mode("normal" if Net.game_mode == "horde" else "horde")


func _back() -> void:
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") and not (_name.has_focus() or (_ip and _ip.has_focus())):
		get_viewport().set_input_as_handled()
		_back()
