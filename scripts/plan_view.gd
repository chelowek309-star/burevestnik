extends Control
## One floor plan from scripts/rooms.gd, inked onto a sheet: walls solid,
## windows as gaps, doors with their swing, furniture as letters.

const TITLE_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const TEXT_FONT := preload("res://assets/fonts/PTSans-Regular.ttf")
const BOLD_FONT := preload("res://assets/fonts/PTSans-Bold.ttf")
const HAND_FONT := preload("res://assets/fonts/Caveat.ttf")

const SHEET := Color("#f4eef7")
const INK := Color("#1b1522")
const FADED := Color("#665f94")
const RED := Color("#b6103e")

var plan := {}

var _cell := Vector2.ZERO
var _org := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _at(grid: Array, x: int, y: int) -> String:
	if y < 0 or y >= grid.size():
		return " "
	var row: String = grid[y]
	if x < 0 or x >= row.length():
		return " "
	return row[x]


func _draw() -> void:
	if plan.is_empty() or size.x < 40.0:
		return
	var grid: Array = plan.get("grid", [])
	if grid.is_empty():
		return
	var cols: int = String(grid[0]).length()
	var rows: int = grid.size()
	var pad := 16.0
	var head := 42.0
	var foot := 20.0
	_cell = Vector2(minf((size.x - pad * 2.0) / cols, (size.y - pad - head - foot) / rows),
			minf((size.x - pad * 2.0) / cols, (size.y - pad - head - foot) / rows))
	var span := Vector2(cols, rows) * _cell
	_org = Vector2((size.x - span.x) * 0.5, pad + head + ((size.y - pad - head - foot) - span.y) * 0.5)

	draw_rect(Rect2(Vector2.ZERO, size), SHEET)
	draw_rect(Rect2(Vector2.ZERO, size), Color(FADED, 0.35), false, 1.0)
	draw_string(HAND_FONT, Vector2(pad, 30), String(plan.get("name", "")),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28, RED)
	var sub := String(plan.get("sub", ""))
	var sub_w := TEXT_FONT.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(TEXT_FONT, Vector2(size.x - sub_w - pad, 26), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(FADED, 0.9))
	draw_line(Vector2(pad, 38), Vector2(size.x - pad, 38), Color(RED, 0.35), 1.4)

	# graph paper, one faint square per step of the floor
	for x in cols + 1:
		draw_line(_org + Vector2(x * _cell.x, 0), _org + Vector2(x * _cell.x, span.y),
				Color(FADED, 0.10), 1.0)
	for y in rows + 1:
		draw_line(_org + Vector2(0, y * _cell.y), _org + Vector2(span.x, y * _cell.y),
				Color(FADED, 0.10), 1.0)

	for y in rows:
		for x in cols:
			_cell_drawn(_at(grid, x, y), x, y, grid)
	var scale_note := "1 клетка — шаг"
	var w := HAND_FONT.get_string_size(scale_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(HAND_FONT, Vector2(size.x - w - pad, size.y - 8), scale_note,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(FADED, 0.8))


func _cell_drawn(c: String, x: int, y: int, grid: Array) -> void:
	var at := _org + Vector2(x, y) * _cell
	var box := Rect2(at, _cell)
	match c:
		"#":
			draw_rect(box, Color(INK, 0.86))
		"=":
			# a window: the wall carries on, and a pane of paper sits in it
			draw_rect(box, Color(INK, 0.86))
			var across := _at(grid, x - 1, y) == "#" or _at(grid, x + 1, y) == "#" \
					or _at(grid, x - 1, y) == "=" or _at(grid, x + 1, y) == "="
			var thin := box.grow(-_cell.x * 0.26) if across else box.grow(-_cell.y * 0.26)
			draw_rect(thin, Color(SHEET, 0.95))
			draw_rect(thin, Color(INK, 0.5), false, 1.0)
			draw_line(thin.get_center() - (Vector2(0, thin.size.y * 0.5) if across
					else Vector2(thin.size.x * 0.5, 0)), thin.get_center()
					+ (Vector2(0, thin.size.y * 0.5) if across else Vector2(thin.size.x * 0.5, 0)),
					Color(INK, 0.35), 1.0)
		"+":
			# a door: an opening and the quarter the leaf sweeps
			var side := (1.0 if _at(grid, x + 1, y) == "#" else -1.0) * _cell.x
			var hinge := at + Vector2(0, _cell.y)
			draw_line(hinge, hinge + Vector2(side, 0), Color(INK, 0.5), 1.2)
			draw_arc(hinge, absf(side), -PI * 0.5 if side > 0.0 else PI, 0.0 if side > 0.0 else PI * 1.5,
					10, Color(INK, 0.22), 1.0)
		"?":
			draw_circle(box.get_center(), _cell.x * 0.32, Color(RED, 0.16))
			draw_arc(box.get_center(), _cell.x * 0.32, 0.0, TAU, 18, Color(RED, 0.7), 1.4)
			draw_string(BOLD_FONT, box.get_center() + Vector2(-4, 7), "?", HORIZONTAL_ALIGNMENT_LEFT,
					-1, 18, RED)
		".":
			draw_circle(box.get_center(), 1.2, Color(FADED, 0.25))
		" ":
			pass
		_:
			# furniture: the letter itself, the way it is written on a plan
			var letter_size := int(clampf(_cell.y * 0.52, 11.0, 20.0))
			var tw := BOLD_FONT.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x
			draw_string(BOLD_FONT, box.get_center() + Vector2(-tw * 0.5, letter_size * 0.36), c,
					HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, Color(INK, 0.8))
