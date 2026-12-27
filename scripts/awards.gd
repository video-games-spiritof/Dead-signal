extends Node
## Achievements (autoload "Awards"): what can be unlocked, what has been, and the notification that slides in from the
## corner. They belong to this machine (user://awards.cfg). What happens in a run is seen by the host, who tells whoever
## earned it (Net.award). The ids are the ones to declare on Steam.

const PATH := "user://awards.cfg"
const PICTURES := "res://assets/icons/awards.png"  ## not preloaded: a fresh copy of the project imports it after this
const CELL := 96  ## a picture in the sheet...
const COLUMNS := 9  ## ...in the order of LIST
const QUICK := 4.0  ## a boss fight over in less than that, from the first wound
const SHOWN := 5.0  ## seconds
const SIZE := Vector2(196, 70)
const GOLD := Color(1.0, 0.85, 0.4)

## id: {"name", "desc"}, and for those that count something, "of" (what, see count()) and "n"
const LIST: Dictionary = {
	"boss_boss": {"name": "Heartburn", "desc": "Kill the Meat-bag Guardian"},
	"boss_ravener": {"name": "Bad Dog", "desc": "Kill the Ravener"},
	"boss_prisoner_boss": {"name": "Early Release", "desc": "Kill the Prisoner"},
	"boss_banshee_boss": {"name": "Quiet, Please", "desc": "Kill the Banshee"},
	"boss_queen": {"name": "Regicide", "desc": "Kill the Brood Queen"},
	"boss_foreman": {"name": "Laid Off", "desc": "Kill the Foreman"},
	"boss_doctor": {"name": "Second Opinion", "desc": "Kill the Head Doctor"},
	"boss_lich": {"name": "Rest in Pieces", "desc": "Kill the Lich"},
	"boss_green_boss": {"name": "Out of Fuel", "desc": "Beat the Bruiser in his cell"},
	"boss_white_boss": {"name": "Broken Mirror", "desc": "Beat the Occultist in his cell"},
	"boss_conquest": {"name": "Conquered", "desc": "Kill Conquest, the first rider"},
	"boss_war": {"name": "Peace Treaty", "desc": "Kill War, the second rider"},
	"boss_famine": {"name": "Full Stomach", "desc": "Kill Famine, the third rider"},
	"boss_pale_rider": {"name": "Death of Death", "desc": "Kill Death, the last rider"},
	"boss_purple_boss": {"name": "Unmasked", "desc": "Beat Purple in the vault"},
	"char_green": {"name": "Heavy Machinery", "desc": "Unlock the Bruiser"},
	"char_white": {"name": "Good Company", "desc": "Unlock the Occultist"},
	"char_purple": {"name": "Behind the Mask", "desc": "Unlock the Assassin"},
	"char_gold": {"name": "Long Live the King", "desc": "Unlock Gold"},
	"death_1": {"name": "First Blood", "desc": "Die for the first time", "of": "deaths", "n": 1},
	"death_20": {"name": "Old Habits", "desc": "Die 20 times", "of": "deaths", "n": 20},
	"win_1": {"name": "Signal Received", "desc": "Escape for the first time", "of": "wins", "n": 1},
	"win_20": {"name": "Frequent Flyer", "desc": "Escape 20 times", "of": "wins", "n": 20},
	"win_red": {"name": "Overtime", "desc": "Escape with the Engineer"},
	"win_green": {"name": "Bulldozer", "desc": "Escape with the Bruiser"},
	"win_white": {"name": "Creature Comforts", "desc": "Escape with the Occultist"},
	"win_purple": {"name": "Clean Cut", "desc": "Escape with the Assassin"},
	"win_gold": {"name": "The King Returns", "desc": "Escape with Gold"},
	"shop_10": {"name": "Window Shopping", "desc": "Own 10 things from the shop", "of": "shop", "n": 10},
	"shop_all": {"name": "Sold Out", "desc": "Unlock everyone and own everything in the shop"},
	"safe_1": {"name": "Safe Cracker", "desc": "Crack a safe in the facility", "of": "safes", "n": 1},
	"safe_20": {"name": "Inside Job", "desc": "Crack 20 safes in the facility", "of": "safes", "n": 20},
	"tape_1": {"name": "Press Play", "desc": "Play a music tape", "of": "tapes", "n": 1},
	"tape_all": {"name": "Mixtape", "desc": "Play every music tape", "of": "tapes", "n": 6},
	"no_hit": {"name": "Untouchable", "desc": "Escape without ever losing health"},
	"one_hp": {"name": "Hanging by a Thread", "desc": "Escape with 1 health left"},
	"boss_fast": {"name": "Blink and Miss It", "desc": "Kill a boss less than 4 seconds after its first wound"},
	"dead_fast": {"name": "That Was Quick", "desc": "Die less than 4 seconds after a boss fight's first blow"},
	"sweep": {"name": "Full Sweep", "desc": "Kill all 8 area bosses in one run"},
	"express": {"name": "Express Line", "desc": "Escape in under 5 minutes"},
	"pacifist": {"name": "Pacifist-ish", "desc": "Escape without killing any area boss"},
	"basics": {"name": "Bare Essentials", "desc": "Escape using only your first tool"},
	"together": {"name": "No One Left Behind", "desc": "Escape online with the whole team alive"},
	"revive_10": {"name": "Second Wind", "desc": "Revive 10 teammates", "of": "revives", "n": 10},
	"deals": {"name": "Deal With Him", "desc": "Take 3 devil deals in one run"},
	"reaper": {"name": "Not Today", "desc": "Knock the Death down"},
	"memorial": {"name": "Fallen Ones", "desc": "Fill the memorial with 100,000 credits"},
	"weekly": {"name": "Regular", "desc": "Open the weekly safe"},
	"jackpot": {"name": "Jackpot", "desc": "Take 4 upgrades in one run"},
	"morale": {"name": "Morale", "desc": "Cheer next to a boss"},
	"collector": {"name": "Collector", "desc": "Find the 4 relics and the 3 floppy disks in one run"},
	"hold": {"name": "Hold the Line", "desc": "Finish the extraction countdown without it ever pausing"},
	"cemetery": {"name": "Grave Mistake", "desc": "Open the cemetery and kill everything that rises"},
	"cursed": {"name": "Cursed, Not Beaten", "desc": "Kill a boss while a devil deal's malus is on you"},
	"stone": {"name": "Back From the Dead", "desc": "Bring a teammate back with the resurrection stone"},
	"trio": {"name": "Three's a Crowd", "desc": "Escape online in a team of three"},
	"kills_1000": {"name": "Pest Control", "desc": "Kill 1,000 monsters, all runs together", "of": "kills", "n": 1000},
	"pump_it": {"name": "Pump It", "desc": "Kill 50 monsters during a single music tape"},
	"optimist": {"name": "A Bit Too Optimistic", "desc": "Die while cheering"},
	"all": {"name": "Signal Recovered", "desc": "Unlock every other achievement"},
}

var got: Dictionary = {}  ## id -> true
var counts: Dictionary = {}  ## what -> how many ("deaths", "wins", "safes", "revives", "kills")
var tapes: Dictionary = {}  ## the tracks played
var _layer: CanvasLayer
var _queue: Array[String] = []
var _card: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 110  # over everything, the loading screen too
	add_child(_layer)
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		got = cfg.get_value("awards", "got", {})
		counts = cfg.get_value("awards", "counts", {})
		tapes = cfg.get_value("awards", "tapes", {})
	check_progress.call_deferred()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("awards", "got", got)
	cfg.set_value("awards", "counts", counts)
	cfg.set_value("awards", "tapes", tapes)
	Game.write(cfg, PATH)


## "Erase all progress"
func erase() -> void:
	got = {}
	counts = {}
	tapes = {}
	_queue.clear()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


# ------------------------------------------------------------------ earning them (on this machine)
func unlock(id: String) -> void:
	if got.has(id) or not LIST.has(id):
		return
	got[id] = true
	_save()
	_queue.append(id)
	if _card == null:
		_next()
	if got.size() == LIST.size() - 1:  # only the last one is left
		unlock("all")


## one more of something, or several
func count(what: String, n: int = 1) -> void:
	counts[what] = int(counts.get(what, 0)) + n
	_save()
	_look(what)


## a track of the music tape starts
func play_tape(id: String) -> void:
	if not tapes.has(id):
		tapes[id] = true
		_save()
		_look("tapes")


## how many so far
func total(what: String) -> int:
	match what:
		"tapes":
			return tapes.size()
		"shop":
			return Game.things_owned()
	return int(counts.get(what, 0))


func _look(what: String) -> void:
	for id: String in LIST:
		if LIST[id].get("of", "") == what and total(what) >= int(LIST[id]["n"]):
			unlock(id)


## what the saved progress shows: characters, shop, memorial. Whenever it's saved, and when the game starts
func check_progress() -> void:
	if not is_node_ready():  # the progress is loaded before this
		return
	var all := true
	for c in ["green", "white", "purple", "gold"]:
		if Game.is_unlocked(c):
			unlock("char_" + c)
		else:
			all = false
	_look("shop")
	if all and Game.chest_pool().is_empty():
		unlock("shop_all")
	if Game.gold_given > 0 and Game.memorial_left() == 0:
		unlock("memorial")


# ------------------------------------------------------------------ earning them (host: Net tells whoever it's for)
func boss_killed(e: Enemy) -> void:
	Net.award_all("boss_" + e.kind)
	if e.wounded_at >= 0.0 and Game.run_time - e.wounded_at < QUICK:
		Net.award_all("boss_fast")
	for peer in Net.player_ids():
		if not Game.pending_deal(peer).is_empty():
			Net.award(peer, "cursed")
	if Game.all_bosses_killed():
		Net.award_all("sweep")


## the pod is away
func run_won() -> void:
	Net.award_all("wins")
	for peer in Net.player_ids():
		Net.award(peer, "win_" + Net.char_of(peer))
	if Net.online and Net.players.size() >= 3:
		Net.award_all("trio")
	if Game.run_time < 300.0:
		Net.award_all("express")
	if not Game.AREA_ORDER.any(func(a: String) -> bool: return Game.bosses_killed.has(a)):
		Net.award_all("pacifist")
	if Net.online and Net.players.size() > 1 and Net.living() == Net.players.size():
		Net.award_all("together")
	var w := Game.areas.get(Game.current_area) as World
	if w == null:
		return
	for p in w.alive_players():
		var marks: Dictionary = Game.marks.get(p.peer_id, {})
		if not marks.has("hurt"):
			Net.award(p.peer_id, "no_hit")
		if not marks.has("tools"):
			Net.award(p.peer_id, "basics")
		if p.hp <= 1.0:
			Net.award(p.peer_id, "one_hp")


# ------------------------------------------------------------------ the notification
static func picture(id: String) -> AtlasTexture:
	var i := LIST.keys().find(id)
	var at := AtlasTexture.new()
	at.atlas = load(PICTURES)
	at.region = Rect2(i % COLUMNS * CELL, i / COLUMNS * CELL, CELL, CELL)
	return at


func _next() -> void:
	if _queue.is_empty():
		return
	var id: String = _queue.pop_front()
	_card = _make_card(id)
	_layer.add_child(_card)
	# bottom right; during a run, just above the tools
	var y := (278.0 if get_tree().current_scene is World else 354.0) - _card.size.y
	_card.position = Vector2(642, y)
	Sfx.play("levelup", -4.0, 0.0)
	var tw := create_tween()
	tw.tween_property(_card, "position:x", 634.0 - SIZE.x, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(SHOWN if _queue.is_empty() else 2.5)  # quicker when others wait
	tw.tween_property(_card, "position:x", 642.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_card.queue_free()
		_card = null
		_next())


## the title, the picture under it, and what it was for
func _make_card(id: String) -> Control:
	var card := Panel.new()
	card.theme = Game.ui_theme()
	card.size = SIZE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.065, 0.09, 0.96)
	box.border_color = GOLD.darkened(0.35)
	box.set_border_width_all(1)
	card.add_theme_stylebox_override("panel", box)
	_text(card, str(LIST[id]["name"]), Rect2(8, 3, SIZE.x - 16, 16), 12, GOLD)
	var tr := TextureRect.new()
	tr.texture = picture(id)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = Vector2(8, 22)
	tr.size = Vector2(42, 42)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tr)
	_text(card, "ACHIEVEMENT UNLOCKED", Rect2(57, 20, SIZE.x - 62, 12), 8, Color(0.55, 0.62, 0.7))
	var room := Rect2(57, 31, SIZE.x - 62, 34)
	room.size.y = maxf(room.size.y, _tall(str(LIST[id]["desc"]), room.size.x, 9))
	_text(card, str(LIST[id]["desc"]), room, 9, Color(0.86, 0.9, 0.95))
	card.size.y = maxf(card.size.y, room.end.y + 6)  # a long one gets a taller card
	return card


## how high a text of this width is, on as many lines as it takes
static func _tall(text: String, width: float, font_size: int) -> float:
	var font := Game.ui_theme().default_font if Game.ui_theme().default_font else ThemeDB.fallback_font
	var line := font.get_height(font_size) - 2.0
	return ceilf(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width - 2.0, font_size).y / font.get_height(font_size)) * line + 3.0


static func _text(to: Control, text: String, r: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if r.size.y > 20.0 else TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", -2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)
	l.position = r.position
	l.size = r.size  # last: before the text may wrap or has its size, it would be made as wide as the text
	return l
