extends RefCounted
## Walkability grid (baked by tools/make_world.py) and pathfinding in tile space.

var origin: Vector2
var cell: float
var size: Vector2i
var solid: PackedByteArray

var _astar := AStarGrid2D.new()


func _init(data: Dictionary) -> void:
	origin = Vector2(data["x0"], data["y0"])
	cell = data["cell"]
	size = Vector2i(int(data["w"]), int(data["h"]))
	solid = Marshalls.base64_to_raw(data["data"])
	_astar.region = Rect2i(Vector2i.ZERO, size)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	for y in size.y:
		for x in size.x:
			if solid[y * size.x + x] != 0:
				_astar.set_point_solid(Vector2i(x, y))


func cell_of(t: Vector2) -> Vector2i:
	return Vector2i(((t - origin) / cell).floor())


func center(c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * cell


func is_free_cell(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y and solid[c.y * size.x + c.x] == 0


## True when a walker of the given radius (tiles) fits at tile position t.
func is_free(t: Vector2, radius := 0.16) -> bool:
	return (is_free_cell(cell_of(t + Vector2(radius, 0))) and is_free_cell(cell_of(t - Vector2(radius, 0)))
			and is_free_cell(cell_of(t + Vector2(0, radius))) and is_free_cell(cell_of(t - Vector2(0, radius))))


func nearest_free(c: Vector2i, max_ring := 14) -> Vector2i:
	if is_free_cell(c):
		return c
	for ring in range(1, max_ring + 1):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var p := c + Vector2i(dx, dy)
				var d := float(dx * dx + dy * dy)
				if d < best_d and is_free_cell(p):
					best = p
					best_d = d
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## Smoothed list of tile positions leading from `from` to (near) `to`.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := nearest_free(cell_of(from))
	var b := nearest_free(cell_of(to))
	if a.x < 0 or b.x < 0:
		return out
	var ids := _astar.get_id_path(a, b, true)
	if ids.is_empty():
		return out
	var points := PackedVector2Array()
	for id in ids:
		points.append(center(id))
	if cell_of(to) == ids[ids.size() - 1] and is_free(to):
		points[points.size() - 1] = to
	# string pulling: skip points that can be reached in a straight line
	var current := from
	var i := 0
	while i < points.size():
		var j := mini(points.size() - 1, i + 24)
		while j > i and not _clear_line(current, points[j]):
			j -= 1
		current = points[j]
		out.append(current)
		i = j + 1
	return out


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := int(ceilf(a.distance_to(b) / 0.2))
	for k in range(1, steps + 1):
		if not is_free(a.lerp(b, float(k) / steps), 0.22):
			return false
	return true
