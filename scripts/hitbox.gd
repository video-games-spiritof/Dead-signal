class_name Hitbox
extends RefCounted
## Pixel hitboxes: a shot hits a monster (or a player) when it crosses an opaque pixel of the frame
## that's on screen right now, wherever that pixel is drawn (offset, flip, scale, hover included).
## Shots are tested where they're drawn (ground point minus their height), so what you see is what
## you hit.

static var _images: Dictionary = {}  ## Texture2D -> Image (decompressed once)


static func _image(tex: Texture2D) -> Image:
	var img: Image = _images.get(tex)
	if img == null:
		img = tex.get_image()
		if img == null:
			return null
		if img.is_compressed():
			img.decompress()
		_images[tex] = img
	return img


## the frame's rectangle in the sprite's local space
static func _frame_rect(s: Sprite2D) -> Rect2:
	var size := s.texture.get_size() / Vector2(s.hframes, s.vframes)
	var pos := s.offset - size / 2.0 if s.centered else s.offset
	return Rect2(pos, size)


## does the segment a -> b (global, as drawn on screen) cross an opaque pixel of `s`?
## `pad` widens the test by that many pixels (the shot's own thickness).
static func segment_hits(s: Sprite2D, a: Vector2, b: Vector2, pad: int = 1) -> bool:
	if s == null or s.texture == null or not s.is_visible_in_tree():
		return false
	var inv := s.global_transform.affine_inverse()
	var la := inv * a
	var lb := inv * b
	var r := _frame_rect(s)
	var seg_box := Rect2(la, Vector2.ZERO).expand(lb)
	if not seg_box.grow(pad + 1.0).intersects(r):
		return false
	var img := _image(s.texture)
	if img == null:  # no pixels to read (headless): the frame's rectangle will do
		return seg_box.grow(pad).intersects(r)
	var fsize := Vector2i(r.size)
	var origin := Vector2i(s.frame_coords) * fsize
	var steps := maxi(1, ceili(la.distance_to(lb)))
	for i in steps + 1:
		var p := la.lerp(lb, float(i) / steps) - r.position
		if s.flip_h:
			p.x = r.size.x - p.x
		if s.flip_v:
			p.y = r.size.y - p.y
		var cx := floori(p.x)
		var cy := floori(p.y)
		for dy in range(-pad, pad + 1):
			for dx in range(-pad, pad + 1):
				var x := cx + dx
				var y := cy + dy
				if x < 0 or y < 0 or x >= fsize.x or y >= fsize.y:
					continue
				if img.get_pixel(origin.x + x, origin.y + y).a > 0.1:
					return true
	return false


## distance from `p` (global) to the frame's on-screen rectangle (0 inside): melee reach
static func distance_to(s: Sprite2D, p: Vector2) -> float:
	var r := s.global_transform * _frame_rect(s)
	var c := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return c.distance_to(p)


## the frame's rectangle on screen (global)
static func screen_rect(s: Sprite2D) -> Rect2:
	return s.global_transform * _frame_rect(s)
