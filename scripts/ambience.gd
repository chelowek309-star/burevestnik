extends Node2D
## Small moving details drawn in code: campfire flames, glints on the river,
## fireflies and the sparkle over things worth searching. One node per kind;
## `kind` selects what to draw.

var kind := "fire"
var points := PackedVector2Array()
var phases := PackedFloat32Array()

var _time := 0.0


func _ready() -> void:
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if kind == "fireflies":
		unshaded.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if kind != "water":
		material = unshaded


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	match kind:
		"fire":
			_draw_fire()
		"water":
			_draw_water()
		"fireflies":
			_draw_fireflies()
		"sparkle":
			_draw_sparkles()


func _flame(base: Vector2, w: float, h: float, seed_: float, color: Color) -> void:
	var sway := sin(_time * 7.3 + seed_) * w * 0.35 + sin(_time * 13.1 + seed_ * 2.0) * w * 0.18
	var tall := h * (0.82 + 0.18 * sin(_time * 11.0 + seed_ * 3.0))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-w, 0), base + Vector2(-w * 0.75, -tall * 0.34), base + Vector2(-w * 0.2 + sway * 0.4, -tall * 0.55),
		base + Vector2(sway, -tall), base + Vector2(w * 0.42 + sway * 0.3, -tall * 0.48),
		base + Vector2(w * 0.85, -tall * 0.28), base + Vector2(w, 0), base + Vector2(0, w * 0.45)]), color)


func _draw_fire() -> void:
	_flame(Vector2(-4, 0), 8.0, 24.0, 1.0, Color("#b4432f"))
	_flame(Vector2(5, 1), 7.0, 20.0, 4.0, Color("#c0552f"))
	_flame(Vector2(0, 2), 7.0, 29.0, 2.0, Color("#e08a3a"))
	_flame(Vector2(0, 3), 4.5, 17.0, 5.0, Color("#f6c65c"))
	for i in 9:
		var u := fmod(_time * (0.35 + 0.04 * i) + i * 0.37, 1.0)
		var p := Vector2(sin(i * 7.7 + _time * 2.0) * (4.0 + u * 10.0), -12.0 - u * 58.0)
		draw_rect(Rect2(p, Vector2(1.6, 1.6)), Color(1.0, 0.62, 0.25, 1.0 - u))


## The part of the camp the camera sees: nothing else needs drawing.
func _view() -> Rect2:
	return (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(40)


func _draw_water() -> void:
	var view := _view()
	for i in points.size():
		var p := points[i]
		if not view.has_point(p):
			continue
		var t := _time * 0.55 + phases[i]
		var a := maxf(0.0, sin(t))
		if a <= 0.02:
			continue
		var drift := Vector2(fmod(t, TAU) * 3.0, fmod(t, TAU) * -0.6)
		var length := 5.0 + 9.0 * fmod(phases[i] * 3.7, 1.0)
		draw_line(p + drift, p + drift + Vector2(length, -length * 0.16), Color(0.62, 0.74, 0.9, 0.36 * a), 1.4)


func _draw_fireflies() -> void:
	var view := _view()
	for i in points.size():
		if not view.has_point(points[i]):
			continue
		var ph := phases[i]
		var p := points[i] + Vector2(sin(_time * 0.6 + ph) * 14.0 + sin(_time * 1.7 + ph * 3.0) * 4.0,
				cos(_time * 0.45 + ph * 2.0) * 7.0)
		var a := clampf(sin(_time * 1.3 + ph * 5.0) * 1.4, 0.0, 1.0)
		if a <= 0.02:
			continue
		draw_circle(p, 3.6, Color(0.62, 0.85, 0.35, 0.10 * a))
		draw_circle(p, 1.3, Color(0.80, 0.95, 0.55, 0.85 * a))


## A little four-pointed star that breathes over a thing to search.
func _draw_sparkles() -> void:
	for i in points.size():
		var p := points[i]
		var pulse := 0.5 + 0.5 * sin(_time * 3.2 + i * 1.7)
		var r := 3.5 + 3.5 * pulse
		var color := Color(1.0, 0.90, 0.66, 0.55 + 0.45 * pulse)
		draw_circle(p, r + 3.0, Color(color, 0.10 + 0.08 * pulse))
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(1.3, -1.3), p + Vector2(r, 0),
				p + Vector2(1.3, 1.3), p + Vector2(0, r), p + Vector2(-1.3, 1.3), p + Vector2(-r, 0),
				p + Vector2(-1.3, -1.3)]), color)
