extends Node2D
## Camp flagpole with a waving red flag, drawn with the same dark ink outline.

const INK := Color("2a2038")

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var base := PackedVector2Array([Vector2(-11, 0), Vector2(0, -6), Vector2(11, 0), Vector2(0, 6)])
	draw_colored_polygon(base, Color("8d868c"))
	base.append(base[0])
	draw_polyline(base, INK, 1.2, true)
	draw_line(Vector2.ZERO, Vector2(0, -158), INK, 4.6, true)
	draw_line(Vector2(-0.6, -1), Vector2(-0.6, -156), Color("bdb6c2"), 2.0, true)
	draw_circle(Vector2(0, -161), 3.2, Color("c29c4c"))

	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 11:
		var u := i / 10.0
		var wave := sin(_time * 3.2 - u * 7.0) * 3.4 * u
		top.append(Vector2(2.0 + u * 44.0, -155.0 + wave + u * 2.0))
		bottom.append(Vector2(2.0 + u * 44.0, -128.0 + wave * 1.2 + u))
	bottom.reverse()
	var cloth := top + bottom
	draw_colored_polygon(cloth, Color("a5303e"))
	cloth.append(cloth[0])
	draw_polyline(cloth, INK, 1.4, true)
