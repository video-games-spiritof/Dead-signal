class_name Hero3D
extends Node3D
## A survivor on screen: a Player, a body Purple left standing, or Green, White and Purple as bosses.
## Two-handed grip on whatever tool he holds; the flashlight and the glow of his health are his too.

const FIST := .09  ## from the wrist to the middle of the fist
const TWIST := .32
const LAMP_AT := Vector3(.06, 1.0, .75)  ## his flashlight, under the barrel
const HIGH_AT := Vector3(.06, 1.6, .4)

var view: View3D
var node: Node2D
var who := "red"
var kind := ""  ## "player" | "clone" | "boss"
var body: Node3D
var lamp: SpotLight3D
var shown := true
var vel := Vector2.ZERO
var tip := Vector3.ZERO  ## the end of his tool, in the scene
var _high: SpotLight3D
var _beam := 0.0  ## where the flashlight points
var _aura: OmniLight3D
var _last := Vector2.ZERO
var _top: Node3D
var _hips: Node3D
var _gun: Node3D
var _rig_mat: StandardMaterial3D
var _arms: Dictionary = {}  ## side -> [upper arm, forearm and fist, shoulder, their lengths]
var _legs: Array = []  ## left and right thigh, left and right shin
var _tall := 0.0  ## height of his hips
var _meshes: Array = []
var _icon := -1
var _tool: Dictionary = {}
var _ph := 0.0
var _t := randf() * 9.0
var _see_t := 0.0
var _kick := 0.0
var _swing := 0.0
var _cd := 0.0
var _look := ""
var _tint := Color.WHITE
var _aim := Vector2.DOWN
var _tag: Label3D
var _drone: MeshInstance3D
var _cheer := 0.0  ## how far up his fist is (Player.cheer_t)
var _cape: Cape  ## Gold's


func setup(v: View3D, n: Node2D, what: String, char_id: String, size: float) -> void:
	view = v
	node = n
	kind = what
	who = char_id
	_build(size)
	_last = n.global_position
	position = Fx3D.flat(_last)
	if kind == "player":
		_lights()
	if kind == "clone" or (kind == "player" and (Net.online or who == "purple")):  # a name, or a body's number
		_tag = Label3D.new()
		_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tag.no_depth_test = true
		_tag.font_size = 40
		_tag.outline_size = 12
		_tag.pixel_size = .0095
		_tag.position.y = 2.35
		add_child(_tag)


func _build(size: float) -> void:
	body = Models.hero(who)
	body.scale = Vector3.ONE * size
	add_child(body)
	_top = body.get_node("top")
	_hips = body.get_node("hips")
	_gun = _top.get_node("gun")
	for side in ["l", "r"]:
		_arms[side] = [_top.get_node("upper_" + side), _top.get_node("fore_" + side), body.get_meta("sh_" + side), body.get_meta("len_upper_" + side), body.get_meta("len_fore_" + side)]
	if who == "gold":
		_cape = Cape.new(body, _top.get_node("body"))
		add_child(_cape)
	_legs = [_hips.get_node("leg_l"), _hips.get_node("leg_r"), _hips.get_node("leg_l/shin_l"), _hips.get_node("leg_r/shin_r")]
	_tall = _top.position.y
	_rig_mat = StandardMaterial3D.new()
	_rig_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(_top.get_node("body/rig") as MeshInstance3D).material_override = _rig_mat
	_collect()


func _collect() -> void:
	_meshes = body.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.name != "rig")
	if kind == "player":
		for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):  # never in his own light
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look = "?"


func _lights() -> void:
	lamp = SpotLight3D.new()
	lamp.light_color = Color(1, .95, .82)
	lamp.light_energy = 9.0
	lamp.spot_range = 16.0
	lamp.spot_angle = Player.BEAM
	lamp.spot_attenuation = .7
	lamp.spot_angle_attenuation = .6
	lamp.shadow_bias = .05
	lamp.position = LAMP_AT
	lamp.rotation_degrees = Vector3(-6, 180, 0)
	body.add_child(lamp)
	_high = SpotLight3D.new()  # bosses are too tall for the beam: this part of it only touches them
	_high.light_color = lamp.light_color
	_high.light_energy = 3.2
	_high.spot_range = 14.0
	_high.spot_angle = 27.0
	_high.spot_attenuation = .7
	_high.position = HIGH_AT
	_high.rotation_degrees = Vector3(16, 180, 0)
	_high.light_cull_mask = Actor.TALL_LAYER
	body.add_child(_high)
	_aura = OmniLight3D.new()
	_aura.position = Vector3(0, 2.4, 0)
	_aura.light_color = Color(.72, .84, .92)
	_aura.light_energy = .55
	_aura.omni_range = 3.6
	add_child(_aura)


func tick(delta: float) -> void:
	_t += delta
	var at := node.global_position
	var step := at - _last
	_last = at
	if step.length() > 48.0:
		position = Fx3D.flat(at)
		step = Vector2.ZERO
	vel = vel.lerp(step / 16.0 / maxf(delta, .001), minf(1.0, delta * 14.0))
	position = position.lerp(Fx3D.flat(at), 1.0 - exp(-delta * 40.0))
	var mine: bool = node == view.world.player
	_see_t -= delta
	if _see_t <= 0.0:
		_see_t = .12
		shown = mine or view.shows(at, .6)
	if kind == "player" and (node as Player).aboard:
		shown = false
	visible = shown
	if lamp:
		lamp.shadow_enabled = mine and Graphics.now("shadow") > 0
	if not shown:
		return
	match kind:
		"player":
			_player(delta, node as Player, mine)
		"clone":
			_clone(delta, node as PurpleBody)
		"npc":
			_hold(14)
			_aim = (node as GoldNpc).facing
			_health(1.0)
			_animate(delta, false, 0.0, 0.0, false, true)
		_:
			_boss(delta, node as Enemy)


func _player(delta: float, p: Player, mine: bool) -> void:
	_aim = p.aim
	var tool := p.current()
	_hold(int(tool["icon"]))
	var cd := p.tool_cd[p.weapon]
	if cd > _cd + .15 and _cd < .1:
		_swing = 1.0
	_cd = cd
	if p.muzzle_t > 0.0:
		if _kick < .5:
			view.fx.flash(tip, Color(1, .8, .4), 4.0)
		_kick = 1.0
		view.fx.puff(tip, .1 + p.muzzle_t * 1.6, Color(1, .85, .4, .95))
	_cheer = move_toward(_cheer, 1.0 if p.cheer_t > .15 else 0.0, delta * 8.0)
	var tint := Color(.8, 1.4, .8) if p.stim_t > 0.0 else (Color(1.35, 1.2, .7) if p.boost_t > 0.0 else Color.WHITE)
	_dress("ghost" if p.invisible else "", tint)
	body.visible = true
	var blink := p.iframes <= 0.0 or int(p.iframes * 20.0) % 2 == 0 or p.dead
	_top.visible = blink
	_hips.visible = blink
	_point_lamps(delta, atan2(p.look.x, p.look.y) if not p.dead else body.rotation.y)
	lamp.light_energy = (2.0 if p.dead else 9.0) * (1.0 if lamp.shadow_enabled or not mine else 1.45)  # without shadows it's drawn dimmer
	_high.light_energy = 0.0 if p.dead else 3.2
	_aura.light_energy = (.55 if mine else .3) * (.5 if p.dead else 1.0)
	_health(p.hp / maxf(1.0, p.max_hp))
	var busy := sin(PI * clampf(1.0 - p.reloading / maxf(p.reload_total, .01), 0, 1)) if p.reloading > 0.0 else 0.0
	_animate(delta, p.dead, busy, p.saw_angle, p.stance_shown(), p.building or p.pulling)
	if not p.dead:
		var k := str(tool["kind"])
		if (k == "gun" or k == "hook") and not p.building:
			var end := view.world.ray_end(p.global_position, p.global_position + p.aim * (230.0 if k == "hook" else 180.0))
			if end.distance_to(p.global_position) > 14.0:
				view.fx.line(tip, Fx3D.flat(end, tip.y), .035, Color(.3, .8, 1, .3) if k == "hook" else Color(1, .15, .1, .3))
		if p.rope_to != null:
			view.fx.rope(p, p.rope_to)
		var end := tip
		for q: Array in p.chain_ends:
			var to := Fx3D.flat(q[0], .8)
			view.fx.links(end, to, Color(1, .62, .18) if q[1] else Color(1, .85, .45))
			end = to
		if p.chain_head != null:
			view.fx.links(tip, Fx3D.flat(p.chain_head, .8), Color(1, .70, .25))
	if p.chain_bonus > 0.0:  # Gold's chain is on him: how strong he's got
		view.fx.arc(p.global_position, 12.0, -PI / 2, -PI / 2 + TAU * minf(1.0, p.chain_bonus / .2), 2.0, Color(1, .8, .3, .7))
	_fly_drone(p)
	if _tag:
		if who == "purple" and p.is_local():
			_tag.visible = not p.dead and view.world.structure_list("clone").any(func(n: Node) -> bool: return (n as PurpleBody).owner_peer == p.peer_id)
			_tag.text = PurpleBody.ROMAN[clampi(p.body_no, 0, 3)]
			_tag.modulate = Color(.85, .6, 1)
		else:
			_tag.visible = not p.is_local()
			_tag.text = Net.name_of(p.peer_id)
			_tag.modulate = Color(.7, .85, 1)


## the drone Gold made for him
func _fly_drone(p: Player) -> void:
	var on: bool = not p.dead and int((p.gadgets.get("drone", {}) as Dictionary).get("n", 0)) > 0
	if on and _drone == null:
		_drone = MeshInstance3D.new()
		_drone.mesh = Props3D.gold_drone()
		_drone.top_level = true
		add_child(_drone)
	if _drone:
		_drone.visible = on
		if on:
			_drone.global_position = Fx3D.flat(p.drone_at(), 1.75 + sin(_t * 3.0) * .06)
			_drone.rotation = Vector3(0, atan2(p.aim.x, p.aim.y), sin(_t * 2.1) * .08)


func _clone(delta: float, c: PurpleBody) -> void:
	_hold(15)
	_dress("flash" if c.pose.modulate.r > 2.0 else ("ghost" if c.invisible else ""), Color.WHITE)
	_health(c.hp / maxf(1.0, c.max_hp))
	_animate(delta, false, 0.0, 0.0, false, false)
	_tag.text = PurpleBody.ROMAN[clampi(c.body_no, 0, 3)]
	_tag.modulate = Color(.85, .6, 1)
	_tag.visible = c.owner_peer == Net.my_id


func _boss(delta: float, e: Enemy) -> void:
	var p := e.sprite
	var to := (e as Rival).facing() if e is Rival else Vector2.ZERO
	var saw := 0.0
	if to == Vector2.ZERO:
		var them := view.nearest_foe(self)
		to = vel if vel.length() > 8.0 else (them - _last if them != Vector2.INF else vel)
	if to.length() > .1:
		_aim = _aim.slerp(to.normalized(), minf(1.0, delta * 9.0)).normalized() if absf(_aim.angle_to(to)) < 3.0 else to.normalized()
	if e is Rival:
		_hold((e as Rival).held)
		saw = (e as Rival).hand_shake()
	else:
		_hold(15)
		if p.frame == 9 and _swing <= 0.0:
			_swing = 1.0
	var a := p.self_modulate.a * p.modulate.a
	body.visible = a > .12
	_dress("flash" if p.modulate.r > 2.0 else ("ghost" if a < .85 else ""), Color(p.modulate.r, p.modulate.g, p.modulate.b))
	_health(1.0)
	_animate(delta, false, 0.0, saw, false, false)


func _dress(look: String, tint: Color) -> void:
	if look == "flash":
		tint = Color.WHITE
	if look != _look or not tint.is_equal_approx(_tint):
		_look = look
		_tint = tint
		Bake.dress(_meshes, look, tint)


func _hold(icon: int) -> void:
	if icon == _icon:
		return
	_icon = icon
	for c in _gun.get_children():
		_gun.remove_child(c)
		c.queue_free()
	_tool = Models.tool(icon)
	Models.tool_mesh(_gun, _tool)
	_collect()


## his flashlight stays where he points, even when auto-aim turns him a little away from it
func _point_lamps(delta: float, yaw: float) -> void:
	_beam = lerp_angle(_beam, yaw, minf(1.0, delta * 22.0))
	var off := wrapf(_beam - body.rotation.y, -PI, PI)
	lamp.position = LAMP_AT.rotated(Vector3.UP, off)
	lamp.rotation.y = PI + off
	_high.position = HIGH_AT.rotated(Vector3.UP, off)
	_high.rotation.y = PI + off


func _health(k: float) -> void:
	k = clampf(k, 0, 1)
	_rig_mat.albedo_color = (Color(1, .2, .15).lerp(Color(1, .85, .2), k * 2.0) if k < .5 else Color(1, .85, .2).lerp(Color(.3, 1, .7), k * 2.0 - 1.0)) * 2.2


func _animate(delta: float, down: bool, busy: float, saw: float, stance: bool, still: bool) -> void:
	_kick = maxf(0.0, _kick - delta * 6.0)
	_swing = maxf(0.0, _swing - delta * 4.5)
	if down:  # flat on his back
		body.rotation = Vector3(lerp_angle(body.rotation.x, -PI / 2, minf(1.0, delta * 8.0)), body.rotation.y, 0)
		body.position.y = .42
		_gun.visible = false
		_wear(delta, true)
		return
	_gun.visible = true
	body.position.y = 0.0
	body.rotation.x = 0.0
	body.rotation.y = lerp_angle(body.rotation.y, atan2(_aim.x, _aim.y), minf(1.0, delta * 22.0))
	var walk := vel.length() if not still else 0.0
	var fast := walk > 6.5
	var back := 1.0
	var turn := 0.0
	if walk > .5:
		_ph += delta * (13.0 if fast else 9.5)
		turn = wrapf(atan2(vel.x, vel.y) - body.rotation.y, -PI, PI)
		if absf(turn) > PI / 2.0:  # walking backwards
			turn = wrapf(turn + PI, -PI, PI)
			back = -1.0
	var swing := sin(_ph) * (.85 if fast else .6) * (1.0 if walk > .5 else 0.0) * back
	var quick := minf(1.0, delta * 20.0)
	_hips.rotation.y = lerp_angle(_hips.rotation.y, turn, minf(1.0, delta * 14.0))
	var on := 1.0 if walk > .5 else 0.0
	var up := cos(_ph) * back
	(_legs[0] as Node3D).rotation.x = lerpf((_legs[0] as Node3D).rotation.x, swing, quick)
	(_legs[1] as Node3D).rotation.x = lerpf((_legs[1] as Node3D).rotation.x, -swing, quick)
	(_legs[2] as Node3D).rotation.x = lerpf((_legs[2] as Node3D).rotation.x, maxf(0.0, -up) * (1.1 if fast else .8) * on, quick)
	(_legs[3] as Node3D).rotation.x = lerpf((_legs[3] as Node3D).rotation.x, maxf(0.0, up) * (1.1 if fast else .8) * on, quick)
	_top.position.y = _tall + absf(cos(_ph)) * .05 * on
	_top.rotation.x = lerpf(_top.rotation.x, .14 if fast else .02, minf(1.0, delta * 8.0))
	_top.rotation.z = sin(_ph) * .035 * on
	(_top.get_node("head") as Node3D).rotation.y = sin(_ph * .5) * .04
	# a gun is shouldered: his chest turns to bring the left hand forward
	var twist := 0.0 if stance or str(_tool["id"]) in ["none", "saber", "net", "grenade"] else -TWIST
	var chest := _top.get_node("body") as Node3D
	chest.rotation.y = lerpf(chest.rotation.y, twist, minf(1.0, delta * 12.0))
	if stance:  # the katana flat over his head
		_gun.position = _gun.position.lerp(Vector3(-.42, 1.12, .24), quick)
		_gun.rotation = Vector3(0, PI / 2, 0)
	else:
		var blade := _icon == 15 or _icon == 4
		var sweep := lerpf(1.3, -1.3, 1.0 - _swing) if _swing > 0.0 and _icon == 15 else 0.0
		_gun.position = _gun.position.lerp(Vector3(-.10, .24 + (.03 * sin(_ph * 2.0) if walk > .5 else 0.0), .44 - _kick * .1), quick)
		_gun.rotation = Vector3(-_kick * .3 - busy * .5 - (.45 if blade and _swing <= 0.0 and _icon == 15 else 0.0), -saw + sweep, busy * .5)
		if _icon == 3 and _swing > 0.0:  # the throw
			_gun.position += Vector3(0, sin(_swing * PI) * .4, sin(_swing * PI) * .1)
	# both hands on the tool; to reload, the left one goes down to the belt and back
	var hold := _gun.transform
	if stance:
		_reach("r", _gun.position)
		_reach("l", Vector3(.40, 1.10, .24))
	else:
		_reach("r", _gun.position)
		_reach("l", (hold * (_tool["l"] as Vector3)).lerp(Vector3(.34, .06, .34), smoothstep(.15, .85, busy)))
	if _cheer > 0.0:  # his free fist goes up in the air and shakes
		var fist := Vector3(.30, 1.18 + .11 * sin(_t * 24.0), .10 + .05 * sin(_t * 24.0 + .8))
		_reach("l", (hold * (_tool["l"] as Vector3)).lerp(fist, smoothstep(0.0, 1.0, _cheer)))
	tip = _gun.global_transform * Vector3(0, .05, float(_tool["tip"]))
	_wear(delta, false)


func _wear(delta: float, down: bool) -> void:
	if _cape and is_inside_tree():
		_cape.down = down
		_cape.tick(delta)


## bends an arm from the shoulder until its fist is at `to`, elbow down and out
func _reach(side: String, to: Vector3) -> void:
	var arm: Array = _arms[side]
	var from := Basis(Vector3.UP, (_top.get_node("body") as Node3D).rotation.y) * (arm[2] as Vector3)
	var a: float = arm[3]
	var b := float(arm[4]) + FIST
	var d := to - from
	var l := clampf(d.length(), .15, a + b - .002)
	to = from + d.normalized() * l
	var along := (a * a - b * b + l * l) / (2.0 * l)
	var out := Vector3(1.0 if side == "l" else -1.0, -1.1, -.2)
	out = (out - d.normalized() * out.dot(d.normalized())).normalized()
	var elbow := from + d.normalized() * along + out * sqrt(maxf(0.0, a * a - along * along))
	_lay(arm[0], from, elbow)
	_lay(arm[1], elbow, to)


## an arm piece runs along its own +Z: lays it from a towards b
func _lay(n: Node3D, a: Vector3, b: Vector3) -> void:
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z).normalized() if absf(z.y) < .99 else Vector3.RIGHT
	n.transform = Transform3D(Basis(x, z.cross(x), z), a)


# ------------------------------------------------------------------ pictures (tools/render_icons.gd)
func pose_for_picture(char_id: String, icon: int, yaw: float) -> void:
	who = char_id
	kind = "picture"
	_build(1.0)
	_hold(icon)
	_aim = Vector2.from_angle(PI / 2 - yaw)
	_health(1.0)


func settle() -> void:
	for i in 40:
		_animate(.05, false, 0.0, 0.0, false, false)


func ghost() -> void:
	_dress("ghost", Color.WHITE)
