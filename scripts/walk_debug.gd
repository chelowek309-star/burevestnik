extends Node2D
## Debug overlay for the baked walk grid: every solid cell is painted red, so it
## is easy to see where a building's hitbox sits against its walls. Only created
## when the game is run with `--walkdebug`; it never shows up in the camp itself.

const TILE := Vector2(64, 32)
const HALF := 620.0                     # how much world around the hero to paint

var grid                      # the Grid from camp.gd (untyped: the class lives there)
var focus := Vector2.ZERO


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if grid == null:
		return
	# the screen box is a diamond in tile space, so take all four corners
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-(1 << 30), -(1 << 30))
	for corner: Vector2 in [Vector2(-HALF, -HALF * 0.5), Vector2(HALF, -HALF * 0.5),
			Vector2(-HALF, HALF * 0.5), Vector2(HALF, HALF * 0.5)]:
		var c := _cell(focus + corner)
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var i0 := maxi(0, lo.x - 1)
	var i1 := mini(grid.size.x, hi.x + 2)
	var j0 := maxi(0, lo.y - 1)
	var j1 := mini(grid.size.y, hi.y + 2)
	var fill := Color(0.95, 0.12, 0.18, 0.30)
	var edge := Color(1.0, 0.25, 0.2, 0.75)
	var hw: float = grid.cell * TILE.x * 0.25     # half width of one cell
	var hh: float = grid.cell * TILE.y * 0.25
	for j in range(j0, j1):
		for i in range(i0, i1):
			if grid.solid[j * grid.size.x + i] == 0:
				continue
			var t: Vector2 = grid.origin + (Vector2(i, j) + Vector2(0.5, 0.5)) * grid.cell
			var p := Vector2((t.x - t.y) * TILE.x * 0.5, (t.x + t.y) * TILE.y * 0.5)
			var quad := PackedVector2Array([p + Vector2(0, -hh), p + Vector2(hw, 0),
					p + Vector2(0, hh), p + Vector2(-hw, 0)])
			# only the rim of a blocked area: the outline shows where the wall is
			var rim := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not grid.is_free_cell(Vector2i(i, j) + d):
					continue
				rim = true
				break
			if not rim:
				continue
			draw_colored_polygon(quad, fill)
			quad.append(quad[0])
			draw_polyline(quad, edge, 0.9)


func _cell(at: Vector2) -> Vector2i:
	var t := Vector2(at.x / TILE.x + at.y / TILE.y, at.y / TILE.y - at.x / TILE.x) as Vector2
	return grid.cell_of(t)
