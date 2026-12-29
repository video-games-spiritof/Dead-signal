class_name SetPiece
extends Node3D
## A small scene of its own (the title's station, the inside of the carriage): everything in it can be seen.


func _light_up(puddles: bool) -> void:
	var white := Image.create(4, 4, false, Image.FORMAT_R8)
	white.fill(Color.WHITE)
	Bake.set_sight(ImageTexture.create_from_image(white), Vector2(400, 400))
	Bake.set_shade(null, puddles)
	Bake.set_lit(0.0)
	position = Vector3(200, 0, 200)  # the shader looks that map up by position: stay inside it


func _air(back: Color, ambient: float) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = back
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.5, .6, .8)
	env.ambient_light_energy = ambient
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.2
	env.glow_enabled = true
	env.glow_intensity = .5
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	return env


func _omni(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	return l
