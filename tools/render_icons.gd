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
	Bake.set_eye(Vector2(0, 999))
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
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_port.add_child(_cam)
	_stage = Node3D.new()
	_port.add_child(_stage)
	await _heroes()
	await _tools()
	await _rest()
	await _items()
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


func _hero(who: String, icon: int, yaw: float) -> Hero3D:
	var h := Hero3D.new()
	h.pose_for_picture(who, icon, yaw)
	_stage.add_child(h)
	h.settle()
	return h


func _heroes() -> void:
	for q in [["red", 1], ["green", 4], ["white", 14], ["purple", 15]]:
		_hero(q[0], q[1], .35)
		(await _shot(Vector2i(288, 288), Vector3(.05, .84, 0), 2.1)).save_png(OUT + "hero_%s.png" % q[0])
	_hero("red", 1, .45)
	var img: Image = await _shot(Vector2i(256, 256), Vector3(.06, 1.14, 0), 1.55)
	var bg := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	bg.fill(Color(.045, .05, .07))
	bg.blend_rect(img, Rect2i(0, 0, 256, 256), Vector2i.ZERO)
	bg.save_png("res://icon.png")


## one column per tool, in the order of their "icon"
func _tools() -> void:
	var sheet := Image.create(160 * 21, 80, false, Image.FORMAT_RGBA8)
	for i in 21:
		var n := Node3D.new()
		_stage.add_child(n)
		var look := Vector3.ZERO
		var wide := 1.0
		match i:
			0, 1, 2, 3, 4, 5, 6, 7, 15, 18, 20:
				var t := Models.tool(i)
				Models.tool_mesh(n, t)
				n.rotation = Vector3(0, PI / 2 - .25, .12)
				var box := (n.get_child(0) as MeshInstance3D).get_aabb()
				look = n.basis * ((n.get_child(0) as Node3D).position + box.get_center())
				wide = maxf(1.0, maxf(box.size.z * 1.12, box.size.y * 2.3))
			11:
				n.add_child(Models.mirror())
				n.rotation.y = .5
				look = Vector3(0, .92, 0)
				wide = 4.0
			12:
				n.add_child(Models.wolf(false))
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
				look = Vector3(.2 if i == 16 else 0.0, 1.32 if i != 19 else 1.33, 0)
				wide = 2.3 if i != 19 else 1.1
			_:
				n.queue_free()
				continue
		sheet.blit_rect(await _shot(Vector2i(160, 80), look, wide), Rect2i(0, 0, 160, 80), Vector2i(i * 160, 0))
	sheet.save_png(OUT + "tools.png")


func _rest() -> void:
	for q in [["zombie", .5, 1.75], ["dog", -1.0, 1.9]]:
		var m := Models.make(q[0])
		m.rotation.y = q[1]
		for part in (Models.POSES.get(q[0], {}) as Dictionary).get("rest", {}):
			(m.find_child(part, true, false) as Node3D).rotation = Models.POSES[q[0]]["rest"][part]
		_stage.add_child(m)
		(await _shot(Vector2i(256, 256), Vector3(0, .72, 0), q[2] * 1.1)).save_png(OUT + "%s.png" % q[0])
	_stage.add_child(Models.merchant())
	(await _shot(Vector2i(256, 192), Vector3(0, 1.45, 0), 1.7, 4.0)).save_png(OUT + "merchant.png")
	var keys := Image.create(64 * 4, 40, false, Image.FORMAT_RGBA8)
	for i in 4:
		var c: Color = Game.RIVALS["green" if i < 2 else "white"]["color"]
		_key(c * .8, "bow" if i % 2 == 0 else "teeth")
		keys.blit_rect(await _shot(Vector2i(64, 40), Vector3(.02, 0, 0), 1.05), Rect2i(0, 0, 64, 40), Vector2i(i * 64, 0))
	keys.save_png(OUT + "key_halves.png")
	_key(Color(.85, .62, .2), "")
	(await _shot(Vector2i(64, 40), Vector3(.02, 0, 0), 1.05)).save_png(OUT + "key.png")
	var b := Bake.new()  # a quarter of Purple's mask
	b.ball(.5, Models.HEROES["purple"]["main"], Vector3(-.25, -.25, 0), Vector3(1.2, 1.3, .6), 12)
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
				var b := Bake.new()
				b.cyl(.5, .5, .16, Color(.95, .95, .95), Vector3.ZERO, Vector3(90, 0, 0), 16)
				b.cyl(.36, .36, .18, Color(.80, .16, .50), Vector3.ZERO, Vector3(90, 0, 0), 14)
				b.cyl(.15, .15, .20, Color(.95, .95, .95), Vector3.ZERO, Vector3(90, 0, 0), 10)
				for a in 6:
					b.box(Vector3(.12, .15, .19), Color(.80, .16, .50), Vector3(cos(TAU * a / 6), sin(TAU * a / 6), 0) * .43, Vector3(0, 0, 60 * a - 90))
				n.mesh = b.mesh()
			_:
				n.mesh = Props3D.relic(InventoryMenu.ITEM_ORDER[i], false)
		n.rotation.y = .4
		_stage.add_child(n)
		var box := Transform3D(n.basis) * n.mesh.get_aabb()
		var img: Image = await _shot(Vector2i(256, 256), box.get_center(), maxf(box.size.x, box.size.y + box.size.z * .3) * 1.12, 22.0)
		img.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, 64, 64), Vector2i(i * 64, 0))
	sheet.save_png(OUT + "items.png")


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
