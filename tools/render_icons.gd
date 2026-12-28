extends Node
## Renders the pictures of the menus and the HUD (assets/icons, icon.png) from the 3D models:
##   godot --path . res://tools/render_icons.tscn
## Needs a real display (not --headless).

const OUT := "res://assets/icons/"

var _port: SubViewport
var _cam: Camera3D
var _stage: Node3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var white := Image.create(4, 4, false, Image.FORMAT_R8)
	white.fill(Color.WHITE)
	Bake.set_sight(ImageTexture.create_from_image(white), Vector2(100, 100))
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.msaa_3d = Viewport.MSAA_4X
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_port)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(.8, .85, 1)
	we.environment.ambient_light_energy = .35
	_port.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.25
	_port.add_child(sun)
	var rim := DirectionalLight3D.new()  # from behind: it draws the edges of what is dark
	rim.rotation_degrees = Vector3(-25, 145, 0)
	rim.light_energy = .8
	rim.light_color = Color(.65, .8, 1)
	_port.add_child(rim)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_port.add_child(_cam)
	_stage = Node3D.new()
	_port.add_child(_stage)
	await _heroes()
	await _icon()
	we.environment.ambient_light_energy = .9  # small and on black: they need more light
	sun.light_energy = 1.8
	await _tools()
	we.environment.ambient_light_energy = .5
	sun.light_energy = 1.5
	await _rest()
	await _items()
	await _awards()
	get_tree().quit()


func _shot(size: Vector2i, look: Vector3, wide: float, pitch: float = 12.0) -> Image:
	_port.size = size
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.size = wide
	var a := deg_to_rad(pitch)
	_cam.position = look + Vector3(0, sin(a), cos(a)) * 12.0
	_cam.rotation = Vector3(-a, 0, 0)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _port.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()
	return img


func _hero(who: String, icon: int, yaw: float, cheer: float = 0.0) -> Hero3D:
	var h := Hero3D.new()
	h._cheer = cheer
	h.pose_for_picture(who, icon, yaw)
	_stage.add_child(h)
	h.settle()
	return h


func _heroes() -> void:
	for q in [["red", 1], ["green", 4], ["white", 14], ["purple", 15], ["gold", 21]]:
		_hero(q[0], q[1], .35)
		(await _shot(Vector2i(288, 288), Vector3(.05, .87 if q[0] != "gold" else 1.02, 0), 1.92 if q[0] != "gold" else 2.25)).save_png(OUT + "hero_%s.png" % q[0])


## the game's own icon: the metro of the title screen
func _icon() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1024, 1024)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var scene := TitleScene.new()
	view.add_child(scene)
	scene.set_process(false)  # the camera stays put, no lamp fails
	scene._cam.fov = 45
	scene._cam.position = Vector3(-.35, 1.95, 4.0)
	scene._cam.look_at(scene.global_position + Vector3(-1.95, 1.55, -1.5))
	for n in scene.get_children():
		if n is WorldEnvironment:  # brighter than on the title screen, to be read at any size
			n.environment.tonemap_exposure = 2.6
	for i in 4:
		await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("res://icon.png")
	view.queue_free()


## one column per tool, in the order of their "icon"
func _tools() -> void:
	var sheet := Image.create(160 * 27, 80, false, Image.FORMAT_RGBA8)
	for i in 27:
		var n := Node3D.new()
		_stage.add_child(n)
		var look := Vector3.ZERO
		var wide := 1.0
		match i:
			0, 1, 2, 3, 4, 5, 6, 7, 15, 18, 20, 21, 24:
				var t := Models.tool(i)
				Models.tool_mesh(n, t)
				n.rotation = Vector3(0, PI / 2 - .25, .12)
				var box := (n.get_child(0).get_node("body") as MeshInstance3D).get_aabb()
				if i == 21:  # with what comes out of it
					box = box.merge((n.get_child(0).get_node("lead") as MeshInstance3D).get_aabb())
				look = n.basis * box.get_center()
				wide = maxf(1.0, maxf(box.size.z * 1.12, box.size.y * 2.3))
			11:
				n.add_child(Models.mirror())
				n.rotation.y = .5
				look = Vector3(0, .92, 0)
				wide = 4.0
			12:
				n.add_child(Models.make("wolf"))
				n.rotation.y = PI / 2 - .4
				look = Vector3(0, .52, 0)
				wide = 2.4
			13:
				n.add_child(Models.mine(false))
				look = Vector3(0, .12, 0)
				wide = 1.25
			14:
				n.add_child(Models.turret(false))
				n.rotation.y = PI / 2 - .5
				look = Vector3(0, .55, 0)
				wide = 2.4
			16, 17, 19:
				if i == 16:
					_hero("purple", 14, .3).position = Vector3(.42, 0, -.4)
				var h := _hero("purple", 14, .3)
				if i == 17:
					h.ghost()
				look = Vector3(.2 if i == 16 else 0.0, 1.42 if i != 19 else 1.55, 0)
				wide = 2.3 if i != 19 else 1.1
			22, 23, 25, 26:
				var made := MeshInstance3D.new()
				made.mesh = {22: Props3D.medpack(), 23: Props3D.ammo(), 25: Props3D.gold_drone(), 26: Props3D.stasis_module()}[i]
				made.rotation.y = .5
				n.add_child(made)
				look = made.mesh.get_aabb().get_center()
				wide = maxf(made.mesh.get_aabb().size.x * 1.7, made.mesh.get_aabb().size.y * 2.7)
			_:
				n.queue_free()
				continue
		sheet.blit_rect(await _shot(Vector2i(160, 80), look, wide), Rect2i(0, 0, 160, 80), Vector2i(i * 160, 0))
	sheet.save_png(OUT + "tools.png")


func _rest() -> void:
	_stage.add_child(Models.merchant())
	(await _shot(Vector2i(256, 192), Vector3(0, 1.60, 0), 1.8, 4.0)).save_png(OUT + "merchant.png")
	var keys := Image.create(64 * 4, 40, false, Image.FORMAT_RGBA8)
	for i in 4:
		var c: Color = Game.RIVALS["green" if i < 2 else "white"]["color"]
		_key(c * .8, "bow" if i % 2 == 0 else "teeth")
		keys.blit_rect(await _shot(Vector2i(64, 40), Vector3(.02, 0, 0), 1.05), Rect2i(0, 0, 64, 40), Vector2i(i * 64, 0))
	keys.save_png(OUT + "key_halves.png")
	_key(Color(.85, .62, .2), "")
	(await _shot(Vector2i(64, 40), Vector3(.02, 0, 0), 1.05)).save_png(OUT + "key.png")
	var b := Bake.new()  # a quarter of Purple's mask
	b.ball(.5, Color(.36, .15, .50), Vector3(-.25, -.25, 0), Vector3(1.2, 1.3, .6), 12)
	b.ball(.13, Models.BLACK, Vector3(-.02, -.02, .27), Vector3(1.2, .8, .4), 8)
	b.node(_stage)
	var mask: Image = await _shot(Vector2i(64, 64), Vector3(.1, .1, 0), .78, 0.0)
	mask.save_png(OUT + "mask_piece.png")


## what the inventory shows (InventoryMenu.ITEM_ORDER)
func _items() -> void:
	var sheet := Image.create(64 * InventoryMenu.ITEM_ORDER.size(), 64, false, Image.FORMAT_RGBA8)
	for i in InventoryMenu.ITEM_ORDER.size():
		var n := MeshInstance3D.new()
		match InventoryMenu.ITEM_ORDER[i]:
			"medkit":
				n.mesh = Props3D.medpack()
			"slots":
				n.mesh = Props3D.slot_machine()
			"chip":
				n.mesh = Props3D.chip()
			"shield":
				n.mesh = Props3D.shield()
			"ammo":
				n.mesh = Props3D.ammo()
			"overcharge":
				n.mesh = Props3D.overcharge()
			"tape":
				n.mesh = Props3D.tape()
			_:
				n.mesh = Props3D.relic(InventoryMenu.ITEM_ORDER[i], false)
		n.rotation.y = .4
		_stage.add_child(n)
		var box := Transform3D(n.basis) * n.mesh.get_aabb()
		var img: Image = await _shot(Vector2i(256, 256), box.get_center(), maxf(box.size.x, box.size.y + box.size.z * .3) * 1.12, 22.0)
		img.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, 64, 64), Vector2i(i * 64, 0))
	sheet.save_png(OUT + "items.png")


## the achievements (Awards.LIST), each on its own tile
func _awards() -> void:
	var cell := Awards.CELL
	var sheet := Image.create(cell * Awards.COLUMNS, cell * ceili(float(Awards.LIST.size()) / Awards.COLUMNS), false, Image.FORMAT_RGBA8)
	for i in Awards.LIST.size():
		var id: String = Awards.LIST.keys()[i]
		var n := Node3D.new()
		_stage.add_child(n)
		var back := Color(.13, .17, .23)
		var pitch := 14.0
		var closer := 1.0
		n.rotation.y = .4
		if id.begins_with("boss_") and id != "boss_fast":
			if id in ["boss_green_boss", "boss_white_boss", "boss_purple_boss"]:
				_figure(n, id.get_slice("_", 1), 0.0)
			else:
				n.add_child(Models.make(id.trim_prefix("boss_")))
			back = Color(.30, .10, .09)
			closer = .7
		elif id.begins_with("char_"):
			_figure(n, id.trim_prefix("char_"), 0.0)
			back = {"green": Color(.12, .27, .14), "white": Color(.33, .35, .40), "purple": Color(.25, .13, .36), "gold": Color(.38, .28, .08)}[id.trim_prefix("char_")]
			closer = .7
		else:
			match id:
				"win_red", "win_green", "win_white", "win_purple", "win_gold":  # the fist in the air
					_figure(n, id.trim_prefix("win_"), 0.0, 0.0, 1.0)
					back = Color(.08, .32, .32)
					closer = .7
				"collector":
					var row := ["bridge", "laboratory", "cantina", "junkyard"]
					for k in row.size():
						var m := _mesh(n, Props3D.relic(row[k], false))
						m.position = Vector3((k - 1.5) * 1.1, 0, 0)
					back = Color(.38, .28, .08)
					n.rotation.y = .2
				"hold":
					var b := Bake.new()
					b.hoop(1.6, .07, Color(.45, 1, .7), Vector3(0, .1, 0), Vector2.ONE, 40, true)
					b.node(n)
					_figure(n, "red", 0.0)
					n.rotation.y = 0.0
					pitch = 28.0
				"cemetery":
					for k in 3:
						var m := Models.make("zombie")
						m.position = Vector3([0, -.8, .8][k], 0, [.5, .1, .1][k])
						n.add_child(m)
					var b := Bake.new()
					Props3D._tomb(b, Vector3(-.75, 0, -.7), 1)
					Props3D._tomb(b, Vector3(.8, 0, -.7), 2)
					b.node(n)
					n.rotation.y = 0.0
				"cursed":
					n.add_child(Models.make("boss"))  # and the merchant, next to him
					var monk := Models._load("monk")
					monk.position = Vector3(1.3, 0, .9)
					monk.scale = Vector3.ONE * 1.25
					n.add_child(monk)
					n.rotation.y = 0.0
					back = Color(.30, .10, .09)
				"stone":
					_mesh(n, Props3D.res_stone(false)).position = Vector3(-.5, 0, -.3)
					_figure(n, "white", .55, .2, 1.0)
					back = Color(.12, .27, .20)
					n.rotation.y = 0.0
				"trio":
					for k in 3:
						_figure(n, ["gold", "red", "purple"][k], [0, -.95, .95][k], [-.3, .3, .3][k], 1.0)
					back = Color(.08, .32, .32)
					n.rotation.y = 0.0
				"pump_it":
					_mesh(n, Props3D.tape()).transform = Transform3D(Basis(Vector3.RIGHT, .9).scaled(Vector3.ONE * 2.2), Vector3(.55, .3, .9))
					_figure(n, "red", -.35, 0.0, 1.0)
					back = Color(.33, .10, .27)
					n.rotation.y = 0.0
				"optimist":
					var reaper := Models.make("death")
					reaper.position = Vector3(.75, 0, -.8)
					n.add_child(reaper)
					_figure(n, "red", -.35, .3, 1.0)
					n.rotation.y = 0.0
				"kills_1000":
					n.add_child(Models.make("zombie"))
					closer = .5
				"death_1", "death_20":
					var b := Bake.new()
					for k in 3 if id == "death_20" else 1:
						Props3D._tomb(b, Vector3([0, -.95, .95][k], 0, [0, -.5, -.5][k]), k)
					b.node(n)
					n.rotation.y = .15
				"win_1":
					_mesh(n, Props3D.pod("lit"))
				"win_20":
					_mesh(n, Props3D.pod("open"))
				"shop_10", "shop_all":
					var b := Bake.new()
					Models.crate(b)
					for k in 3 if id == "shop_all" else 1:
						b.node(n).position = Vector3([0, -.8, .75][k], 0, [0, -.45, -.5][k])
					pitch = 24.0
				"safe_1":
					_mesh(n, Props3D.safe(true))
				"safe_20":
					for k in 3:
						_mesh(n, Props3D.safe(k > 0)).position = Vector3([0, -1.0, 1.0][k], 0, [.4, -.4, -.4][k])
				"weekly":
					_mesh(n, Props3D.safe(false))
					back = Color(.38, .28, .08)
				"tape_1":
					_mesh(n, Props3D.tape())
					back = Color(.33, .10, .27)
					pitch = 50.0
				"tape_all":
					for k in 3:
						var t := _mesh(n, Props3D.tape())
						t.position.y = k * t.mesh.get_aabb().size.y
						t.rotation.y = [0.0, .5, -.4][k]
					back = Color(.33, .10, .27)
					pitch = 35.0
				"no_hit":
					_mesh(n, Props3D.shield())
				"one_hp":
					_mesh(n, Props3D.medpack())
					pitch = 30.0
				"boss_fast", "basics":
					Models.tool_mesh(n, Models.tool(15 if id == "boss_fast" else 0))
					n.rotation = Vector3(0, PI / 2 - .25, .5)
				"dead_fast":
					var b := Bake.new()
					Props3D._corpse(b, b, Vector3.ZERO, 0)
					b.node(n)
					pitch = 50.0
				"sweep":
					for k in 3:
						var m := Models.make(["doctor", "boss", "lich"][k])
						m.position = Vector3([0, -1.3, 1.3][k], 0, [.5, -.4, -.4][k])
						n.add_child(m)
					back = Color(.30, .10, .09)
					n.rotation.y = 0.0
				"express":
					var car := Prop.new()
					car.what = "train"
					var b := Bake.new()
					Props3D.add(b, b, car)
					car.free()
					b.node(n)
				"pacifist":
					n.add_child(Models.make("pup"))
					back = Color(.12, .27, .20)
				"together":
					for k in 3:
						_figure(n, ["red", "green", "white"][k], [0, -.75, .8][k], [.3, -.3, -.3][k])
					n.rotation.y = 0.0
				"revive_10":
					_mesh(n, Props3D.res_stone(false))
					back = Color(.12, .27, .20)
				"deals":
					n.add_child(Models.merchant())
					back = Color(.30, .10, .09)
				"reaper":
					n.add_child(Models.make("death"))
					closer = .7
				"memorial":
					_mesh(n, Props3D.memorial())
					back = Color(.38, .28, .08)
				"jackpot":
					_mesh(n, Props3D.slot_machine())
				"morale":
					_figure(n, "red", 0.0, 0.0, 1.0)
					closer = .7
				"all":
					for k in 5:
						_figure(n, ["gold", "red", "purple", "green", "white"][k], [0, -.8, .8, -1.5, 1.5][k], [.6, .2, .2, -.4, -.4][k])
					back = Color(.45, .33, .08)
					n.rotation.y = 0.0
		await get_tree().process_frame
		var box := _bounds(n)
		var tall := box.size.y * cos(deg_to_rad(pitch)) + box.size.z * sin(deg_to_rad(pitch))
		var look := box.get_center()
		if box.size.x > tall * .9:
			closer = 1.0
		else:
			look.y += box.size.y * (1.0 - closer) * .42  # someone tall: closer, on the head and the chest
		var img: Image = await _shot(Vector2i(256, 256), look, maxf(box.size.x, tall) * 1.1 * closer, pitch)
		var tile := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		for y in 256:  # lighter at the top
			tile.fill_rect(Rect2i(0, y, 256, 1), back.lerp(back.darkened(.6), y / 255.0))
		tile.blend_rect(img, Rect2i(0, 0, 256, 256), Vector2i.ZERO)
		tile.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile, Rect2i(0, 0, cell, cell), Vector2i(i % Awards.COLUMNS, i / Awards.COLUMNS) * cell)
	sheet.save_png(OUT + "awards.png")


func _mesh(to: Node3D, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	to.add_child(m)
	return m


func _figure(to: Node3D, who: String, x: float, z: float = 0.0, cheer: float = 0.0) -> void:
	var h := _hero(who, {"red": 1, "green": 4, "white": 14, "purple": 15, "gold": 21}[who], 0.0, cheer)
	h.reparent(to, false)
	h.position = Vector3(x, 0, z)


func _bounds(n: Node3D) -> AABB:
	var all := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree():
			var box := m.global_transform * m.get_aabb()
			all = box if all.size == Vector3.ZERO else all.merge(box)
	return all


func _key(c: Color, half: String) -> void:
	var b := Bake.new()
	if half != "teeth":
		b.hoop(.17, .05, c, Vector3(-.26, 0, 0), Vector2.ONE, 10)
		b.limb(Vector3(-.1, 0, 0), Vector3(.12, 0, 0), .045, .045, c, 6)
	if half != "bow":
		b.limb(Vector3(.12 if half == "" else .02, 0, 0), Vector3(.44, 0, 0), .045, .045, c, 6)
		for x in [.26, .39]:
			b.box(Vector3(.07, .19, .07), c, Vector3(x, -.11, 0))
	b.node(_stage)
