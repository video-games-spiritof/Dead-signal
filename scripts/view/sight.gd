class_name Sight
extends SubViewport
## What the player can see from where he stands. The GPU draws a small map of it each time he moves (4 pixels
## per tile, only around him): white where no wall is in between. Every material reads it, so whatever is behind a wall,
## around a corner or in the next room is simply black.

const PX := 4
const REACH := 24  ## tiles: nothing further is seen

var _mat: ShaderMaterial
var _img: Image
var _walls: ImageTexture
var _rect: ColorRect  ## what gets drawn: a square around him
var _eye := Vector2.INF


func _init() -> void:
	size = Vector2i(MapGen.W, MapGen.H) * PX
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS


func setup() -> void:
	_img = Image.create(MapGen.W, MapGen.H, false, Image.FORMAT_R8)
	_walls = ImageTexture.create_from_image(_img)
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = "
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D walls : filter_nearest;
uniform vec2 map;
uniform vec2 eye;
uniform vec2 origin;
uniform float side;
void fragment() {
	vec2 to = origin + UV * side;
	vec2 d = to - eye;
	float far = length(d);
	float seen = 1.0;
	if (far > 24.0) {
		seen = 0.0;
	} else {
		// from the eye, one grid line at a time, until a wall or the target's own cell
		vec2 dir = d / max(far, 0.0001);
		dir = mix(dir, vec2(0.00001), lessThan(abs(dir), vec2(0.00001)));
		vec2 cell = floor(eye);
		vec2 goal = floor(to);
		vec2 grow = abs(1.0 / dir);
		vec2 way = sign(dir);
		vec2 next = (way * (cell - eye) + way * 0.5 + 0.5) * grow;
		for (int i = 0; i < 48; i++) {
			if (cell == goal || min(next.x, next.y) > far) { break; }
			if (next.x < next.y) { next.x += grow.x; cell.x += way.x; }
			else { next.y += grow.y; cell.y += way.y; }
			if (cell == goal) { break; }
			if (texture(walls, (cell + 0.5) / map).r > 0.5) { seen = 0.0; break; }
		}
	}
	COLOR = vec4(vec3(seen), 1.0);
}"
	_mat.set_shader_parameter("walls", _walls)
	_mat.set_shader_parameter("map", Vector2(MapGen.W, MapGen.H))
	_mat.set_shader_parameter("side", float(REACH * 2 + 1))
	_rect = ColorRect.new()
	_rect.size = Vector2.ONE * (REACH * 2 + 1) * PX
	_rect.material = _mat
	add_child(_rect)


## `solid`: 255 for each cell that blocks the view (walls and shut doors)
func refresh(solid: PackedByteArray) -> void:
	_img = Image.create_from_data(MapGen.W, MapGen.H, false, Image.FORMAT_R8, solid)
	_walls.update(_img)
	redraw()


## the next picture gets a new map, even if he doesn't move
func redraw() -> void:
	_eye = Vector2.INF


func look_from(eye: Vector2) -> void:
	if eye.is_equal_approx(_eye):
		return
	_eye = eye
	var corner := (eye * PX).floor() - Vector2.ONE * REACH * PX
	_rect.position = corner
	_mat.set_shader_parameter("origin", corner / PX)
	_mat.set_shader_parameter("eye", eye)
	Bake.set_eye(eye)
	render_target_update_mode = SubViewport.UPDATE_ONCE
