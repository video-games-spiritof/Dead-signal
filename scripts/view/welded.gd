class_name Welded
extends MeshInstance3D
## A monster's moving parts in one mesh: the graphics card moves each piece to where its part is, so the whole body
## is one or two draw calls instead of about ten. The parts themselves stay in the tree, not drawn: Actor turns them,
## and Fx3D.scatter takes them from there when the body comes apart.

static var _made: Dictionary = {}  ## first part's mesh, and how many parts -> the welded one

var _nodes: Array[Node3D] = []  ## every joint and part, parents first
var _up := PackedInt32Array()  ## each one's parent among them (-1: the body)
var _piece := PackedInt32Array()  ## each one's place among the welded pieces (-1: only a joint)
var _at: Array[Transform3D] = []
var _bones := RID()


## `body`: the model, `parts`: its meshes
func setup(body: Node3D, parts: Array) -> void:
	for n: Node in body.find_children("*", "Node3D", true, false):
		_up.append(_nodes.find(n.get_parent()))
		_nodes.append(n)
		_piece.append(parts.find(n))
	_at.resize(_nodes.size())
	mesh = of(parts)
	_bones = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(_bones, parts.size())
	custom_aabb = _reach(parts)
	tree_entered.connect(func() -> void: RenderingServer.instance_attach_skeleton(get_instance(), _bones))
	body.add_child(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bones.is_valid():
		RenderingServer.free_rid(_bones)


## the pieces go where the parts are; a hidden part's piece shrinks to nothing
func follow() -> void:
	for i in _nodes.size():
		var n := _nodes[i]
		var at := n.transform if n.visible else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		if _up[i] >= 0:
			at = _at[_up[i]] * at
		_at[i] = at
		if _piece[i] >= 0:
			RenderingServer.skeleton_bone_set_transform(_bones, _piece[i], at)


## room for any pose: as far as it goes standing still, and some more
func _reach(parts: Array) -> AABB:
	follow()
	var box := AABB()
	for i in _nodes.size():
		if _piece[i] >= 0:
			var b := _at[i] * (parts[_piece[i]] as MeshInstance3D).mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	return box.grow(.5)


## the welded mesh of these parts, made the first time (while loading: View3D.warm_step)
static func of(parts: Array) -> ArrayMesh:
	var key: Array = [(parts[0] as MeshInstance3D).mesh, parts.size()]
	if not _made.has(key):
		_made[key] = _weld(parts)
	return _made[key]


static func _weld(parts: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	for look in ["thing", "beast", "glow"]:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var made := PackedVector2Array()  # what faces are made of, where they are on them (Bake)
		var own := PackedFloat32Array()
		var index := PackedInt32Array()
		for i in parts.size():
			var from := (parts[i] as MeshInstance3D).mesh as ArrayMesh
			for s in from.get_surface_count():
				if from.surface_get_name(s) != look:
					continue
				var a := from.surface_get_arrays(s)
				var start := v.size()
				var many := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(many))
				for k in order:
					index.append(start + k)
				v.append_array(a[Mesh.ARRAY_VERTEX])
				n.append_array(a[Mesh.ARRAY_NORMAL])
				c.append_array(a[Mesh.ARRAY_COLOR])
				made.append_array(a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array())
				made.resize(v.size())
				own.append_array(a[Mesh.ARRAY_CUSTOM0] if a[Mesh.ARRAY_CUSTOM0] != null else PackedFloat32Array())
				own.resize(v.size() * 4)
				for k in many:
					bones.append_array([i, 0, 0, 0])
					weights.append_array([1.0, 0.0, 0.0, 0.0])
		if v.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = index
		if look == "thing":
			arrays[Mesh.ARRAY_TEX_UV] = made
			arrays[Mesh.ARRAY_CUSTOM0] = own
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if look == "thing" else 0)
		out.surface_set_name(out.get_surface_count() - 1, look)
		out.surface_set_material(out.get_surface_count() - 1, Bake.mat(look))
	return out
