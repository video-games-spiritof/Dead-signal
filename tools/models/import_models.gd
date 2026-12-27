extends SceneTree
## Turns the JSON written by game.py and tools_game.py into the scenes of assets/models.
## godot --headless --path . -s res://tools/models/import_models.gd -- /folder/of/the/json


func _init() -> void:
	var from := OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(from):
		if file.ends_with(".json"):
			_make(JSON.parse_string(FileAccess.get_file_as_string(from.path_join(file))))
	quit()


func _make(d: Dictionary) -> void:
	var root := Node3D.new()
	root.name = d["name"]
	for k in d.get("meta", {}):
		var m: Variant = d["meta"][k]
		root.set_meta(k, Vector3(m[0], m[1], m[2]) if m is Array else m)
	var nodes := {}
	for p: Dictionary in d["parts"]:
		var n: Node3D = MeshInstance3D.new() if not (p["s"] as Array).is_empty() else Node3D.new()
		n.name = p["n"]
		n.position = Vector3(p["at"][0], p["at"][1], p["at"][2])
		(nodes[p["p"]] if p["p"] != null else root).add_child(n)
		n.owner = root
		nodes[p["n"]] = n
		if n is MeshInstance3D:
			(n as MeshInstance3D).mesh = _mesh(p["s"], cos(deg_to_rad(float(d.get("smooth", 0.0)))))
	var s := PackedScene.new()
	s.pack(root)
	ResourceSaver.save(s, "res://assets/models/%s.scn" % d["name"], ResourceSaver.FLAG_COMPRESS)
	root.free()


## one colour a face, or one a corner. `crease`: faces whose directions are closer than that (cosine) share their
## light, so that a round shape looks round; 1 keeps every face flat
func _mesh(surfaces: Array, crease: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var alive := {"g": 4, "v": [], "c": [], "a": []}  # a monster: one surface, what each face is made of is its colour's alpha
	var rest := []
	for s: Dictionary in surfaces:
		if float(s["g"]) < 4.0:
			rest.append(s)
			continue
		(alive["v"] as Array).append_array(s["v"])
		(alive["c"] as Array).append_array(s["c"])
		for f in (s["v"] as Array).size() / 9:
			(alive["a"] as Array).append(float(s["g"]) - 4.0)
	if not (alive["v"] as Array).is_empty():
		rest.push_front(alive)
	for s: Dictionary in rest:
		var pv: Array = s["v"]
		var pc: Array = s["c"]
		var each := pc.size() == pv.size()
		var tris := []
		var faces := PackedVector3Array()  # as long as their area
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var around := {}  # corner -> the faces that meet there
		for f in pv.size() / 9:
			var t := []
			for i in 3:
				t.append(Vector3(pv[f * 9 + i * 3], pv[f * 9 + i * 3 + 1], pv[f * 9 + i * 3 + 2]))
			var flat := ((t[2] - t[0]) as Vector3).cross(t[1] - t[0])
			if flat.length_squared() < 1e-14:
				continue
			for i in 3:
				var at := Vector3i(((t[i] as Vector3) * 2500.0).round())
				if not around.has(at):
					around[at] = []
				around[at].append(tris.size())
				var k := f * 9 + i * 3 if each else f * 3
				c.append(Color(pc[k], pc[k + 1], pc[k + 2], s["a"][f] if s.has("a") else 1.0))
			tris.append(t)
			faces.append(flat)
		for f in tris.size():
			for corner: Vector3 in tris[f]:
				var sum := faces[f]
				if crease < 1.0:
					for o: int in around[Vector3i((corner * 2500.0).round())]:
						if o != f and faces[o].normalized().dot(faces[f].normalized()) > crease:
							sum += faces[o]
				v.append(corner)
				n.append(sum.normalized())
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_name(mesh.get_surface_count() - 1, ["thing", "glow", "armour", "steel", "beast"][int(s["g"])])
	return mesh
