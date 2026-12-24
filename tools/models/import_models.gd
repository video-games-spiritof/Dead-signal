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
			(n as MeshInstance3D).mesh = _mesh(p["s"])
	var s := PackedScene.new()
	s.pack(root)
	ResourceSaver.save(s, "res://assets/models/%s.scn" % d["name"], ResourceSaver.FLAG_COMPRESS)
	root.free()


## flat faces: one normal and one colour for the three corners of each
func _mesh(surfaces: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s: Dictionary in surfaces:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var pv: Array = s["v"]
		var pc: Array = s["c"]
		for f in pc.size() / 3:
			var t := []
			for i in 3:
				t.append(Vector3(pv[f * 9 + i * 3], pv[f * 9 + i * 3 + 1], pv[f * 9 + i * 3 + 2]))
			var flat := ((t[2] - t[0]) as Vector3).cross(t[1] - t[0])
			if flat.length_squared() < 1e-14:
				continue
			for i in 3:
				v.append(t[i])
				n.append(flat.normalized())
				c.append(Color(pc[f * 3], pc[f * 3 + 1], pc[f * 3 + 2]))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_name(mesh.get_surface_count() - 1, "glow" if int(s["g"]) == 1 else "thing")
	return mesh
