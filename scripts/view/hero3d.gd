class_name Hero3D
extends Node3D
## A survivor on screen: a Player, a body Purple left standing, or Green, White and Purple as bosses.
## Two-handed grip on whatever tool he holds; the flashlight and the glow of his health are his too.

const FIST := .09  ## from the wrist to the middle of the fist
const TWIST := .32
const PUMP := 24.0  ## how fast his fist shakes when he cheers, and he dances with it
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
var _cds: Array[float] = []  ## his tools' cooldowns, as last seen: one that jumps up was just used
var _muzzle := 0.0
var _move := ""  ## what he's doing with his hands (Moves.KEYS)
var _move_t := 0.0
var _playing := ""  ## the motion, reload or stance the pose comes from
var _was := 0.0  ## how far it was at the last picture
var _pose: Dictionary = Moves.ZERO
var _from: Dictionary = Moves.ZERO  ## the pose it takes over from
var _mix := 1.0
var _rounds := 1  ## shells this reload puts in
var _keep := -1  ## a tool that's put away at once stays in his hands until its motion ends
var _back_swing := false
var _charged := 0.0  ## s: the slash that comes ends a charge
var _frame := 0
var _grip := Vector3(-.10, .24, .44)  ## where he holds his tool, before any motion
var _lean := 0.0
var _turned := 0.0  ## where his body faces
var _slide: Node3D
var _mag: Node3D
var _lead: Node3D
var _item: MeshInstance3D  ## what his left hand brings
var _trail: Array = []  ## the blade's last places: [guard, point, how long ago]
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
	_item = MeshInstance3D.new()
	_item.visible = false
	_top.add_child(_item)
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
			_act("", delta)
			_animate(delta, false, 0.0, false, true)
		_:
			_boss(delta, node as Enemy)


func _player(delta: float, p: Player, mine: bool) -> void:
	_aim = p.aim
	var tool := p.current()
	_watch(p, delta)
	_hold(_keep if _keep >= 0 else int(tool["icon"]))
	if p.muzzle_t > 0.0:
		view.fx.puff(tip, .1 + p.muzzle_t * 1.6, Color(1, .85, .4, .95))
	_cheer = move_toward(_cheer, 1.0 if p.cheer_t > .15 else 0.0, delta * 8.0)
	var tint := Color(.8, 1.4, .8) if p.stim_t > 0.0 else (Color(1.35, 1.2, .7) if p.boost_t > 0.0 else (Color(1.45, .95, .65) if p.over_t > 0.0 else Color.WHITE))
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
	_act(_doing(p), delta, 1.0 - p.reloading / maxf(p.reload_total, .01) if p.reloading > 0.0 else 0.0)
	_animate(delta, p.dead, p.saw_angle, p.stance_shown(), p.building or p.pulling)
	if _lead:  # it's at the other end
		_lead.visible = p.rope_to == null and _chain_tip == null and p.chain_head == null and p.chain_ends.is_empty()
	_draw_chain(p, delta)
	if not p.dead:
		var k := str(tool["kind"])
		if (k == "gun" or k == "hook") and not p.building:
			var end := view.world.ray_end(p.global_position, p.global_position + p.aim * (230.0 if k == "hook" else 180.0))
			if end.distance_to(p.global_position) > 14.0:  # it doesn't shake with the gun
				var from := body.global_transform * (Vector3(0, _tall + .05, float(_tool["tip"])) + _grip)
				view.fx.line(from, Fx3D.flat(end, from.y), .035, Color(.3, .8, 1, .3) if k == "hook" else Color(1, .15, .1, .3))
		if p.rope_to != null:
			view.fx.rope(p, p.rope_to)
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
	_act("", delta)
	_animate(delta, false, 0.0, false, false)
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
		if p.frame == 9 and _frame != 9:
			_slash()
		_frame = p.frame
	var a := p.self_modulate.a * p.modulate.a
	body.visible = a > .12
	_dress("flash" if p.modulate.r > 2.0 else ("ghost" if a < .85 else ""), Color(p.modulate.r, p.modulate.g, p.modulate.b))
	_health(1.0)
	_act("", delta)
	_animate(delta, false, saw, false, false)


func _dress(look: String, tint: Color) -> void:
	if look == "flash":
		tint = Color.WHITE
	if look != _look or not tint.is_equal_approx(_tint):
		_look = look
		_tint = tint
		Bake.dress(_meshes, look, tint)


## Gold's: the end of his weapon flies off on its chain, holds what it caught, and is wound back in once it lets go
var _chain_tip = null  ## Vector3: where its cuff is


func _draw_chain(p: Player, delta: float) -> void:
	if _tool.get("id", "") != "shackle" and p.chain_head == null and p.chain_ends.is_empty():
		_chain_tip = null
		return
	var from := _gun.global_transform * Vector3(0, .085, .60)
	var size := _gun.global_basis.get_scale().x
	if p.dead:
		_chain_tip = null
	elif p.chain_head != null:
		_chain_tip = Fx3D.flat(p.chain_head, .8)
		view.fx.chain(from, _chain_tip, size, .012)
	elif not p.chain_ends.is_empty():
		for q: Array in p.chain_ends:
			_chain_tip = Fx3D.flat(q[0], .8)
			view.fx.chain(from, _chain_tip, size, .045)
			from = _chain_tip
		_chain_tip = Fx3D.flat(p.chain_ends[0][0], .8)
	elif _chain_tip != null:
		_chain_tip = (_chain_tip as Vector3).move_toward(from, delta * 38.0)
		if (_chain_tip as Vector3).distance_to(from) < .8:
			_chain_tip = null
		else:
			view.fx.chain(from, _chain_tip, size, .02)


func _hold(icon: int) -> void:
	if icon == _icon:
		return
	_icon = icon
	for c in _gun.get_children():
		_gun.remove_child(c)
		c.queue_free()
	_tool = Models.tool(icon)
	Models.tool_mesh(_gun, _tool)
	_slide = null
	_mag = null
	_lead = null
	for n: Node in _gun.find_children("*", "MeshInstance3D", true, false):
		if Models.TRAVEL.has(String(n.name)):
			_slide = n
		elif n.name == "mag" or _tool["id"] == "grenade":
			_mag = n
		elif n.name == "lead":
			_lead = n
	if _tool["id"] in ["pistol", "shotgun", "machinegun", "eagle"]:
		_item.mesh = Models.round_for(_tool["id"])
	if kind == "player" and _keep < 0 and _move not in ["throw", "sign", "cast"]:
		_play("draw")
	_collect()


# ------------------------------------------------------------------ what he does with his hands
func _play(id: String) -> void:
	_move = id
	_move_t = 0.0
	_playing = ""  # the same one again starts over


## the katana, one way then back the other; a whole turn after a charge
func _slash() -> void:
	if _charged > 0.0:
		_play("spin")
		_back_swing = false
	else:
		_play("slash_b" if _back_swing else "slash_a")
		_back_swing = not _back_swing
	_charged = 0.0
	_trail.clear()


## what he just used, from what everyone knows of him (so friends see the same)
func _watch(p: Player, delta: float) -> void:
	_charged = maxf(0.0, _charged - delta)
	if p.chan > 0.0 and str(p.current()["kind"]) == "saber":
		_charged = .7
	if _keep >= 0 and (_move not in ["inject", "suck"] or p.reloading > 0.0 or p.dead):
		_keep = -1
	if p.muzzle_t > _muzzle + .01 and str(p.current()["kind"]) == "gun":
		_keep = -1
		_hold(int(p.current()["icon"]))
		_play("fire%d" % _icon)
		view.fx.flash(tip, Color(1, .8, .4), 4.0)
	_muzzle = p.muzzle_t
	if _cds.size() != p.tool_cd.size():
		_cds.assign(p.tool_cd)
	for i in _cds.size():
		var used := p.tool_cd[i] > _cds[i] + .1 and not (p.tool_cd_total[i] == .8 and p.uses_left(i) <= 0)  # (not empty: Player._dry)
		_cds[i] = p.tool_cd[i]
		if not used:
			continue
		var w := p.tool(i)
		if str(w["kind"]) != "gun":
			_keep = -1
		match str(w["kind"]):
			"hook":
				_play("fire2")
			"grenade":
				_play("throw")
			"saber":
				_slash()
			"burst":
				_play("burst")
			"chain":
				_play("chain")
				view.fx.flash(tip, Color(1, .72, .35), 1.6)
				view.fx.burst(tip, p.aim, 5, Color(.45, .43, .40), 2.2, .05)
			"stim", "vacuum":  # his last weapon is already back in his hands
				_keep = int(w["icon"])
				_play("inject" if w["kind"] == "stim" else "suck")
			"summon", "place", "clone":
				_play("cast")
			"vanish", "vision":
				_play("sign")


## what he's in the middle of, when no motion plays
func _doing(p: Player) -> String:
	if p.reloading > 0.0 and _icon in [0, 1, 3, 18, 20]:
		if _playing != "reload":
			_rounds = clampi(int(p.current().get("mag", 1)) - p.ammo[p.weapon], 1, 8)
			if p.weapon > 0:
				_rounds = clampi(_rounds, 1, maxi(1, p.stock[p.weapon]))
		if _move != "throw":
			_move = ""
		return "reload"
	if p.building:
		return "work"
	match _icon:
		2:
			return "towed" if p.rope_to != null else ""
		3:
			return "cocked" if p._g_hold > .12 else ""
		4:
			return "saw" if p._saw_t > 0.0 else ""
		15:
			return "ready" if not p.stance_shown() and (p.chan > 0.0 or (_charged > 0.0 and vel.length() > 9.0)) else ""
		21:
			return "tug" if not p.chain_ends.is_empty() else ""
	return ""


## the pose of this picture: the motion that plays, else `doing`. `k`: how far a reload is
func _act(doing: String, delta: float, k: float = 0.0) -> void:
	var id := _move if _move != "" else doing
	if id != _playing:
		_playing = id
		_from = _pose.duplicate()
		_from["b"] = wrapf(_from["b"], -PI, PI)
		_mix = 0.0
		_was = 0.0
	var to: Dictionary = Moves.ZERO
	var keys: Array = []
	if _move != "":
		keys = Moves.KEYS[_move]
		_move_t += delta
		k = minf(1.0, _move_t / float(Moves.LEN[_move]))
	elif doing == "reload":
		keys = Moves.shells(_rounds) if _icon == 1 else Moves.KEYS["reload%d" % _icon]
	elif doing != "":
		keys = Moves.KEYS[doing]
		k = 0.0
	if not keys.is_empty():
		to = Moves.at(keys, k)
		for e in Moves.events(keys, _was, k):
			_happens(e)
		_was = k
	_mix = minf(1.0, _mix + delta / (.05 if _move != "" else .13))
	_pose = Moves.blend(_from, to, smoothstep(0.0, 1.0, _mix))
	if _move != "" and k >= 1.0:
		_move = ""


func _happens(what: String) -> void:
	if not shown or not is_inside_tree():
		return
	var side := Vector2(-_aim.y, _aim.x)
	var at := _gun.global_transform * Vector3(-.05, .10, .14)
	match what:
		"casing":
			view.fx.burst(at, side, 1, Color(.62, .12, .10) if _icon == 1 else Color(.88, .68, .26), 2.8, .07 if _icon != 18 else .10)
		"drop":
			view.fx.burst(_gun.global_transform * Vector3(0, -.15, .02), Vector2.ZERO, 1, Color(.14, .14, .16), .8, .16)
		"spark":
			var c: Color = {5: Color(.4, 1, .75), 6: Color(.7, .95, 1), 3: Color(.8, .8, .7)}.get(_icon, Color(.75, .55, 1))
			view.fx.burst(_gun.global_transform * Vector3(0, .05, minf(.5, _tool["tip"])), Vector2.ZERO, 2 if _icon == 3 else 6, c, 2.4, .05, true)


## the light the katana's edge leaves behind it
func _blade(delta: float) -> void:
	for q: Array in _trail:
		q[2] += delta
	while not _trail.is_empty() and _trail[0][2] > .13:
		_trail.pop_front()
	if _icon == 15 and _move in ["slash_a", "slash_b", "spin"] and _was < .52:
		_trail.append([_gun.global_transform * Vector3(0, .02, .35), _gun.global_transform * Vector3(0, .12, 1.28), 0.0])
	for i in range(1, _trail.size()):
		var a: Array = _trail[i - 1]
		var b: Array = _trail[i]
		var c := Color(.86, .72, 1, .55 * (1.0 - float(b[2]) / .13))
		view.fx.tri(a[0], a[1], b[1], c)
		view.fx.tri(a[0], b[1], b[0], c)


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


func _animate(delta: float, down: bool, saw: float, stance: bool, still: bool) -> void:
	if down:  # flat on his back
		body.rotation = Vector3(lerp_angle(body.rotation.x, -PI / 2, minf(1.0, delta * 8.0)), body.rotation.y, 0)
		body.position.y = .42
		_gun.visible = false
		_item.visible = false
		_move = ""
		_wear(delta, true)
		return
	_gun.visible = true
	body.position.y = 0.0
	body.rotation.x = 0.0
	_turned = lerp_angle(_turned, atan2(_aim.x, _aim.y), minf(1.0, delta * 22.0))
	body.rotation.y = _turned + float(_pose["b"])
	var walk := vel.length() if not still else 0.0
	var fast := walk > 6.5
	var back := 1.0
	var turn := 0.0
	if walk > .5:
		_ph += delta * (13.0 if fast else 9.5)
		turn = wrapf(atan2(vel.x, vel.y) - _turned, -PI, PI)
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
	_lean = lerpf(_lean, .14 if fast else .02, minf(1.0, delta * 8.0))
	var chest_turn: Vector3 = _pose["t"]
	_top.rotation = Vector3(_lean + chest_turn.x, chest_turn.y - (saw * .45 if _icon == 4 else 0.0), sin(_ph) * .035 * on + chest_turn.z)
	(_top.get_node("head") as Node3D).rotation.y = sin(_ph * .5) * .04 - _top.rotation.y * .8  # he keeps his eyes on what he aims at
	_dance(on)
	# a gun is shouldered: his chest turns to bring the left hand forward
	var twist := 0.0 if stance or str(_tool["id"]) in ["none", "saber", "net", "grenade"] else -TWIST
	var chest := _top.get_node("body") as Node3D
	chest.rotation.y = lerpf(chest.rotation.y, twist, minf(1.0, delta * 12.0))
	var lift: Vector3 = _pose["p"]
	var turned: Vector3 = _pose["r"]
	var shake: float = _pose["j"]
	if shake > 0.0:
		lift += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * .014 * shake
	if _playing == "work":
		var beat := absf(sin(_t * 6.5))
		lift += Vector3(0, .34 * beat, -.08 * beat) if _icon >= 24 else Vector3(sin(_t * 11.0) * .05, sin(_t * 8.0) * .05, 0)
		if _icon >= 24 and beat < .12 and randf() < .5:
			view.fx.burst(_gun.global_transform * Vector3(0, 0, .3), Vector2.ZERO, 2, Color(1, .7, .25), 2.5, .05, true)
	elif _playing == "tug":
		lift += Vector3(0, 0, -.07 * maxf(0.0, sin(_t * 5.0)))
	_grip = _grip.lerp(Vector3(-.42, 1.12, .24) if stance else Vector3(-.10, .24 + (.03 * sin(_ph * 2.0) if walk > .5 else 0.0), .44), quick)
	if stance:  # the katana flat over his head
		_gun.position = _grip
		_gun.rotation = Vector3(0, PI / 2, 0)
	else:
		_gun.position = _grip + lift
		_gun.rotation = turned + Vector3(-.45 if _icon == 15 and _playing in ["", "draw"] else 0.0, -saw * (.55 if _icon == 4 else 1.0), 0)
	if _slide:
		_slide.position = (Models.TRAVEL[String(_slide.name)] as Vector3) * float(_pose["s"])
	var gone: bool = _pose["o"] == 1
	if _mag:
		_mag.visible = not gone
	# both hands on the tool, unless the motion wants one of them elsewhere
	var hold := _gun.transform
	var left := Vector3(.40, 1.10, .24)
	_reach("r", _gun.position if stance else hold * (_pose["q"] as Vector3))
	if not stance:
		left = (hold * ((_tool["l"] as Vector3) + (_pose["m"] as Vector3))).lerp(_pose["l"], _pose["lw"])
	_reach("l", left)
	_item.visible = _pose["v"] == 1 and _item.mesh != null
	if _item.visible:
		_item.basis = _gun.basis
		_item.position = left - _gun.basis * _item.mesh.get_aabb().get_center() + Vector3(0, .04, 0)
	if _cheer > 0.0:  # his free fist goes up in the air and shakes
		var fist := Vector3(.30, 1.18 + .11 * sin(_t * PUMP), .10 + .05 * sin(_t * PUMP + .8))
		_reach("l", (hold * (_tool["l"] as Vector3)).lerp(fist, smoothstep(0.0, 1.0, _cheer)))
	tip = _gun.global_transform * Vector3(0, .05, float(_tool["tip"]))
	if view and _tool["id"] == "saber":
		_blade(delta)
	_wear(delta, false)


## While he cheers, all of him goes with his fist: he drops on his knees' bend as it comes down, sways from one foot to
## the other every second time, shoulders against hips, and nods. Walking, only his upper body does.
func _dance(walking: float) -> void:
	var k := smoothstep(0.0, 1.0, _cheer)
	var dip := (.5 - .5 * sin(_t * PUMP)) * k
	var sway := sin(_t * PUMP / 2.0) * k
	var head := _top.get_node("head") as Node3D
	head.rotation.x = .20 * dip
	head.rotation.z = sway * .14
	_top.rotation += Vector3(.10 * dip, sway * .26, sway * .15)
	_top.position.y -= .03 * dip
	var stand := 1.0 - walking
	_hips.rotation.z = -sway * .20 * stand
	body.position = Vector3(sway * .10 * stand, 0, 0).rotated(Vector3.UP, body.rotation.y) + Vector3(0, -.055 * dip * stand, 0)
	if k <= 0.0 or walking > 0.0:
		return
	for i in 2:  # the foot he isn't on comes up
		var free := maxf(0.0, sway if i == 0 else -sway)
		(_legs[i] as Node3D).rotation.x = -.32 * dip - .75 * free
		(_legs[i + 2] as Node3D).rotation.x = .64 * dip + 1.05 * free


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
		_animate(.05, false, 0.0, false, false)


func ghost() -> void:
	_dress("ghost", Color.WHITE)
