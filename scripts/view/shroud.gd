class_name Shroud
extends RefCounted
## The Death's robe, for the eye only: below the belt it hangs from a chain of points (the Banshee's), so it swings,
## streams behind when it glides and settles when it stops. The shader (Bake.VEIL, piece 4) bends the mesh along it.

const BELT := 1.08  ## its height in the body's own space
const LONG := 1.45  ## from there to the last rags
const STEP := 1.0 / 60.0
const LOOKS := {"": "veil", "flash": "veil_flash", "gilded": "veil_gilded"}

var _body: MeshInstance3D
var _mat: ShaderMaterial
var _chain := BansheeMoves.Chain.new()
var _t := randf() * 20.0
var _acc := 0.0


func _init(a: Actor) -> void:
	_body = a.parts["body"]
	_body.extra_cull_margin = 1.5
	_chain.link = LONG * a.body.scale.x / 3.0
	_chain.reach = [.20, .34, .50]
	_chain.loose = .95
	dress("", Color.WHITE)


## after Bake.dress: the cloth keeps a material that bends
func dress(look: String, tint: Color) -> void:
	_mat = null
	if not LOOKS.has(look):  # see-through: it isn't there for long
		return
	_mat = Bake.veil(LOOKS[look], 4)
	_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_mat.set_shader_parameter("elbow", Vector3(BELT, LONG, 0))
	_body.material_override = null
	for s in _body.mesh.get_surface_count():
		if (_body.mesh as ArrayMesh).surface_get_name(s) == "beast":
			_body.set_surface_override_material(s, _mat)


func tick(delta: float) -> void:
	_t += delta
	var belt := _body.global_transform * Vector3(0, BELT, 0)
	if _chain.at.is_empty() or _chain.at[0].distance_to(belt) > 3.0:  # just here
		_chain.hang(belt)
	_acc = minf(_acc + delta, .1)
	var n := int(_acc / STEP)
	_acc -= n * STEP
	var from := _chain.at[0]
	for i in n:
		_chain.step(from.lerp(belt, float(i + 1) / n), Vector3(sin(_t * .9) + .5 * sin(_t * 2.1), 0, cos(_t * .77) + .5 * sin(_t * 1.7 + 1.0)) * .9)
	if _mat == null:
		return
	var inv := _body.global_transform.affine_inverse()
	for i in 3:
		_mat.set_shader_parameter(["drag_a", "drag_b", "drag_c"][i], inv * _chain.at[i + 1] - Vector3(0, BELT - LONG * (i + 1) / 3.0, 0))
	_mat.set_shader_parameter("wind", clampf((_chain.at[3] - _chain.was[3]).length() / STEP * .22, 0.0, 1.0))
	_mat.set_shader_parameter("clock", fmod(_t, 628.0))
