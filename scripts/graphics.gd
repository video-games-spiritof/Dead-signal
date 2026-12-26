class_name Graphics
extends RefCounted
## The picture's settings (options menu): how detailed it is, the frame limit, fullscreen. They're this computer's only,
## and none of them changes what can be seen: line of sight is the same for everyone.

enum {LOW, MEDIUM, HIGH}
const NAMES := ["LOW", "MEDIUM", "HIGH"]
const LIMITS := [0, 60, 30]  ## frames a second at most (0: as many as the screen shows)

## scale: size of the 3D picture (words and menus stay sharp); smooth: its edges; shadow: size of the flashlight's shadows
## (0: none); lamps: how many are lit at once, nearest first; mess: how much blood and debris flies and stays
const LEVELS := [
	{"scale": .6, "smooth": Viewport.MSAA_DISABLED, "shadow": 0, "lamps": 3, "grain": 0.0, "mess": .25},
	{"scale": .8, "smooth": Viewport.MSAA_DISABLED, "shadow": 1024, "lamps": 6, "grain": 1.0, "mess": .5},
	{"scale": 1.0, "smooth": Viewport.MSAA_2X, "shadow": 2048, "lamps": 99, "grain": 1.0, "mess": 1.0},
]

static var level := MEDIUM
static var limit := 0
static var fullscreen := false
static var show_fps := false


static func now(what: String) -> Variant:
	return LEVELS[level][what]


static func read(cfg: ConfigFile) -> void:
	level = clampi(int(cfg.get_value("graphics", "level", MEDIUM)), LOW, HIGH)
	limit = int(cfg.get_value("graphics", "limit", 0))
	if limit not in LIMITS:
		limit = 0
	fullscreen = bool(cfg.get_value("graphics", "fullscreen", false))
	show_fps = bool(cfg.get_value("graphics", "fps", false))


static func write(cfg: ConfigFile) -> void:
	cfg.set_value("graphics", "level", level)
	cfg.set_value("graphics", "limit", limit)
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "fps", show_fps)


static func apply(screen: Viewport) -> void:
	screen.scaling_3d_scale = now("scale")
	screen.msaa_3d = now("smooth")
	if now("shadow") > 0:
		screen.positional_shadow_atlas_size = now("shadow")
	Engine.max_fps = limit
	if DisplayServer.get_name() == "headless":
		return
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
