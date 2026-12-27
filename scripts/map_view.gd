extends Control
## The camp map, drawn by hand on paper instead of photographed from above.
##
## Everything is laid out in world pixels — the same space the camera uses — so
## up on the sheet is up on the screen and a player can walk by it. The sheet is
## built once per opening from four lists the camp hands over: roofs, woods,
## the river and the painted rectangles of the ground.

const NOISE := preload("res://assets/world/noise.png")
const TITLE_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const HAND_FONT := preload("res://assets/fonts/Caveat.ttf")

const PAPER := Color("#efe7d6")
const INK := Color("#332a2c")
const WATER := Color("#b7c9d9")
const WATER_INK := Color("#5d7690")
const WOODS := Color("#6f7a55")
const WASH := Color("#d6cbb6")
const OCHRE := Color("#a9743e")
const CRIMSON := Color("#a3123c")
const SOLID := ["dorm", "dorm_b", "dorm_c", "dorm_d", "dorm_e", "canteen", "club", "medpoint",
		"staffhouse", "oldhouse"]
const SMALL := ["shed", "watertower", "stage", "gate", "busstop"]

var bounds := Rect2()              # world box from the layout
var area := Rect2()                # where the sheet goes on screen
var roofs: Array = []              # [{kind: String, q: PackedVector2Array}] — 4 world corners
var woods: Array = []              # PackedVector2Array of world points for bushes and trees
var river := PackedVector2Array()
var river_half := 190.0
var ground := {}                   # tile rectangles: square, court, field; swamp in world pixels
var statue := Vector2.ZERO
var fires: Array = []
var decks: Array = []              # tile rectangles of bridges and piers

var _s := 1.0
var _org := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _p(w: Vector2) -> Vector2:
	return _org + w * _s


## A tile point or rectangle turned into world pixels, the way camp.iso does it.
static func iso(t: Vector2) -> Vector2:
	return Vector2((t.x - t.y) * 32.0, (t.x + t.y) * 16.0)


func _tile_quad(r: Array) -> PackedVector2Array:
	return PackedVector2Array([
		iso(Vector2(r[0], r[1])), iso(Vector2(r[2], r[1])),
		iso(Vector2(r[2], r[3])), iso(Vector2(r[0], r[3]))])


func _draw() -> void:
	if bounds.size.x <= 1.0 or area.size.x <= 1.0:
		return
	_s = minf(area.size.x / bounds.size.x, area.size.y / bounds.size.y)
	_org = area.position + (area.size - bounds.size * _s) * 0.5 - bounds.position * _s
	_sheet()
	_water()
	_wood()
	_washes()
	_roofs()
	_decks()
	_fires()
	_frame()


# ----------------------------------------------------------------------- paper

func _sheet() -> void:
	draw_rect(area, PAPER)
	draw_texture_rect(NOISE, area, true, Color(0.36, 0.30, 0.22, 0.16))
	# the sheet darkens a little towards its edges, like paper under a lamp
	for i in 14:
		var a := Rect2(area.position + Vector2(i, i), area.size - Vector2(i, i) * 2.0)
		draw_rect(a, Color(INK, 0.012), false, 1.0)


func _frame() -> void:
	var thin := Color(INK, 0.55)
	draw_rect(area, thin, false, 2.0)
	draw_rect(Rect2(area.position + Vector2(7, 7), area.size - Vector2(14, 14)), Color(INK, 0.28), false, 1.0)
	# corner ticks: a surveyor's sheet, not a poster
	var L := 26.0
	for c: Vector2 in [area.position + Vector2(7, 7), Vector2(area.end.x - 7, area.position.y + 7),
			area.end - Vector2(7, 7), Vector2(area.position.x + 7, area.end.y - 7)]:
		var dx := 1.0 if c.x < area.get_center().x else -1.0
		var dy := 1.0 if c.y < area.get_center().y else -1.0
		draw_line(c, c + Vector2(L * dx, 0), Color(INK, 0.7), 2.4)
		draw_line(c, c + Vector2(0, L * dy), Color(INK, 0.7), 2.4)
	var cap := "снято от руки · июль"
	var w := HAND_FONT.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(HAND_FONT, Vector2(area.end.x - w - 26, area.end.y - 22), cap,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(INK, 0.55))
	_compass(Vector2(area.position.x + 54, area.end.y - 62))


func _compass(at: Vector2) -> void:
	draw_circle(at, 26.0, Color(PAPER, 0.9))
	draw_arc(at, 26.0, 0.0, TAU, 40, Color(INK, 0.55), 1.8)
	for i in 4:
		var a := -PI * 0.5 + PI * 0.5 * i
		var tip := at + Vector2(cos(a), sin(a)) * 22.0
		draw_line(at + Vector2(cos(a), sin(a)) * 6.0, tip, Color(INK, 0.5), 1.2)
	# the north needle, red like the ink of a proof mark
	var north := Vector2(0, -1)
	draw_colored_polygon(PackedVector2Array([at + north * 22.0, at + Vector2(-5, 2), at + Vector2(5, 2)]),
			Color(CRIMSON, 0.9))
	draw_colored_polygon(PackedVector2Array([at - north * 20.0, at + Vector2(-5, -2), at + Vector2(5, -2)]),
			Color(INK, 0.5))
	draw_string(TITLE_FONT, at + Vector2(-7, -28), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.7))


# ----------------------------------------------------------------------- water

## The river runs past the camp; cut it where the sheet ends, so the band stops
## at the paper instead of painting over the frame.
func _clipped() -> PackedVector2Array:
	var out := PackedVector2Array()
	var box := bounds.grow(-2.0)
	for i in river.size():
		var a: Vector2 = river[i]
		if i > 0:
			var b: Vector2 = river[i - 1]
			var seg := _cut(b, a, box)
			if seg.size() == 2:
				if out.is_empty():
					out.append(seg[0])
				out.append(seg[1])
		else:
			out.append(a.clamp(box.position, box.end))
	return out


## The part of the segment ab that lies inside box, or nothing.
func _cut(a: Vector2, b: Vector2, box: Rect2) -> PackedVector2Array:
	var d := b - a
	var walls := [Vector2(-d.x, a.x - box.position.x), Vector2(d.x, box.end.x - a.x),
			Vector2(-d.y, a.y - box.position.y), Vector2(d.y, box.end.y - a.y)]
	var t0 := 0.0
	var t1 := 1.0
	for wall: Vector2 in walls:
		var p := wall.x
		var q := wall.y
		if absf(p) < 0.00001:
			if q < 0.0:
				return PackedVector2Array()
			continue
		var u := q / p
		if p < 0.0:
			t0 = maxf(t0, u)
		else:
			t1 = minf(t1, u)
		if t0 > t1:
			return PackedVector2Array()
	return PackedVector2Array([a + d * t0, a + d * t1])


func _water() -> void:
	if river.size() < 2:
		return
	var pts := PackedVector2Array()
	for w: Vector2 in _clipped():
		pts.append(_p(w))
	var wide: float = river_half * 2.0 * _s
	draw_polyline(pts, Color(WATER, 0.92), wide)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in pts.size():
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var n: Vector2 = (b - a).orthogonal().normalized() * wide * 0.5
		left.append(pts[i] + n)
		right.append(pts[i] - n)
	draw_polyline(left, Color(WATER_INK, 0.8), 1.8)
	draw_polyline(right, Color(WATER_INK, 0.8), 1.8)
	# two hand strokes down the middle, the way water is shown on old plans
	for k in 3:
		var shift: float = (k - 1) * wide * 0.22
		var line := PackedVector2Array()
		for w: Vector2 in river:
			line.append(_p(w) + Vector2(0, shift))
		draw_polyline(line, Color(WATER_INK, 0.18), 1.0)


# ---------------------------------------------------------------------- ground

func _washes() -> void:
	for key: String in ["court", "field", "square"]:
		if not ground.has(key):
			continue
		var quad := PackedVector2Array()
		for w: Vector2 in _tile_quad(ground[key]):
			quad.append(_p(w))
		draw_colored_polygon(quad, Color(WASH, 0.96))
		var loop := quad.duplicate()
		loop.append(quad[0])
		draw_polyline(loop, Color(INK, 0.45), 1.6)
		_hatch(quad, 8.0, 0.16)
	if ground.has("swamp"):
		var sw: Array = ground["swamp"]
		var c := _p(Vector2(sw[0], sw[1]))
		var rad := Vector2(sw[2], sw[3]) * _s
		draw_set_transform(c, 0.0, Vector2.ONE)
		draw_colored_polygon(_blob(rad, 26), Color(WATER, 0.45))
		draw_polyline(_blob(rad, 26, true), Color(WATER_INK, 0.5), 1.4)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 7:                                  # reeds
			var t := float(i) / 7.0
			var at := c + Vector2(-rad.x * 0.8 + rad.x * 1.6 * t, rad.y * sin(t * 5.0) * 0.55)
			draw_line(at, at + Vector2(1.5, -7), Color(WOODS, 0.6), 1.2)


func _blob(rad: Vector2, steps: int, close := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + (1 if close else 0):
		var a := TAU * float(i % steps) / steps
		var wobble: float = 0.86 + 0.14 * sin(a * 3.0 + 0.7)
		out.append(Vector2(cos(a) * rad.x, sin(a) * rad.y) * wobble)
	return out


## Short diagonal ticks inside a quad — the pencil texture of a flat place.
func _hatch(quad: PackedVector2Array, step: float, ink := 0.13) -> void:
	var box := Rect2(quad[0], Vector2.ZERO)
	for p: Vector2 in quad:
		box = box.expand(p)
	var y: float = box.position.y
	while y < box.end.y:
		var x: float = box.position.x
		while x < box.end.x:
			if _inside(quad, Vector2(x, y)):
				draw_line(Vector2(x, y), Vector2(x + 3.0, y + 3.0), Color(INK, ink), 1.0)
			x += step
		y += step


func _inside(poly: PackedVector2Array, p: Vector2) -> bool:
	var hit := false
	var n := poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			hit = not hit
	return hit


# ----------------------------------------------------------------------- woods

func _wood() -> void:
	for i in woods.size():
		var p := _p(woods[i])
		if not area.has_point(p):
			continue
		# a hash of the position keeps the stipple from falling into a grid
		var h := fposmod(sin(p.x * 12.9898 + p.y * 78.233) * 43758.545, 1.0)
		var r: float = 1.0 + h * 1.2
		draw_circle(p, r, Color(WOODS, 0.26 + h * 0.26))
		if i % 2 == 0:                     # firs stand out of the bushes
			var tip: float = r * (2.2 + h * 1.4)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -tip), p + Vector2(-r * 1.15, r * 0.6),
					p + Vector2(r * 1.15, r * 0.6)]), Color(WOODS, 0.38))


# ----------------------------------------------------------------------- roofs

func _roofs() -> void:
	# far roofs first: the sheet is drawn south to north, so nothing hides wrongly
	var order: Array = roofs.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["q"] as PackedVector2Array)[0].y < (b["q"] as PackedVector2Array)[0].y)
	for roof: Dictionary in order:
		var quad := PackedVector2Array()
		for w: Vector2 in roof["q"]:
			quad.append(_p(w))
		var kind: String = roof["kind"]
		var small: bool = kind in SMALL
		var span: float = quad[0].distance_to(quad[2])
		var tall: float = clampf(span * 0.30, 5.0, 22.0) * (0.55 if small else 1.0)
		var face := Color(OCHRE, 0.6) if small else Color(INK, 0.42)
		# the two walls that face the viewer
		var centre := Vector2.ZERO
		for p: Vector2 in quad:
			centre += p
		centre /= 4.0
		for i in 4:
			var a: Vector2 = quad[i]
			var b: Vector2 = quad[(i + 1) % 4]
			if (a + b).y * 0.5 < centre.y:
				continue
			draw_colored_polygon(PackedVector2Array([a, b, b - Vector2(0, tall), a - Vector2(0, tall)]), face)
		var top := PackedVector2Array()
		for p: Vector2 in quad:
			top.append(p - Vector2(0, tall))
		var plate: Color = Color(OCHRE, 0.85) if small else Color("#eee4cf")
		if kind == "oldhouse":
			plate = Color("#d8cbb4")
		draw_colored_polygon(top, plate)
		var loop := top.duplicate()
		loop.append(top[0])
		draw_polyline(loop, Color(INK, 0.85 if kind != "oldhouse" else 0.4), 2.0 if not small else 1.5)
		_hatch(top, 7.0 if not small else 5.0)
		# the ridge of the roof, running with the long wall
		var best := 0
		for i in 4:
			if quad[i].distance_to(quad[(i + 1) % 4]) > quad[best].distance_to(quad[(best + 1) % 4]):
				best = i
		var mid_a: Vector2 = (top[best] + top[(best + 3) % 4]) * 0.5
		var mid_b: Vector2 = (top[(best + 1) % 4] + top[(best + 2) % 4]) * 0.5
		draw_line(mid_a, mid_b, Color(INK, 0.45 if kind != "oldhouse" else 0.25), 1.2)
		if kind == "oldhouse":
			# the one house nobody keeps: a cross over the chimney corner
			draw_line(top[0], top[2], Color(CRIMSON, 0.5), 1.2)
			draw_line(top[1], top[3], Color(CRIMSON, 0.5), 1.2)


## Bridges and piers: two rails and a few planks over the water.
func _decks() -> void:
	for d: Array in decks:
		var quad := PackedVector2Array()
		for w: Vector2 in _tile_quad(d):
			quad.append(_p(w))
		draw_colored_polygon(quad, Color("#e0d3b8"))
		var loop := quad.duplicate()
		loop.append(quad[0])
		draw_polyline(loop, Color(INK, 0.55), 1.3)
		for i in range(1, 4):
			var t := float(i) / 4.0
			draw_line(quad[0].lerp(quad[1], t), quad[3].lerp(quad[2], t), Color(INK, 0.25), 1.0)


## The fire pits: a small red flame on the spot the camp sings around.
func _fires() -> void:
	for f: Array in fires:
		var p := _p(iso(Vector2(f[0], f[1])))
		if not area.has_point(p):
			continue
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(4, 1), p + Vector2(0, 5),
				p + Vector2(-4, 1)]), Color(CRIMSON, 0.55))


# ----------------------------------------------------------------------- data

## Grows the four lists the sheet needs out of the raw layout.
static func prepare(layout: Dictionary) -> Dictionary:
	var roofs: Array = []
	var woods := PackedVector2Array()
	var objects: Array = layout.get("objects", [])
	for o: Dictionary in objects:
		var kind := String(o.get("sprite", ""))
		var foot: Array = o.get("foot", [])
		if foot.size() != 4:
			continue
		var quad := PackedVector2Array([iso(Vector2(foot[0], foot[1])), iso(Vector2(foot[2], foot[1])),
				iso(Vector2(foot[2], foot[3])), iso(Vector2(foot[0], foot[3]))])
		if kind in SOLID or kind in SMALL:
			# a drawn plan always makes the houses a little bigger than they are,
			# otherwise a barracks five tiles long is a smudge on the sheet
			var mid: Vector2 = (quad[0] + quad[2]) * 0.5
			var grown := PackedVector2Array()
			for p: Vector2 in quad:
				grown.append(mid + (p - mid) * 1.45)
			roofs.append({"kind": kind, "q": grown})
		elif kind in ["bush", "pine", "birch"]:
			# every third tree is enough to read as a wood and keeps the sheet light
			woods.append((quad[0] + quad[2]) * 0.5)
	var river := PackedVector2Array()
	for p: Array in layout.get("river", []):
		river.append(Vector2(p[0], p[1]))
	var spec: Dictionary = layout.get("ground", {})
	var ground := {}
	for key: String in ["square", "court", "field"]:
		if spec.has(key):
			ground[key] = spec[key]
	if spec.has("swamp"):
		ground["swamp"] = spec["swamp"]
	var b: Array = layout["bounds"]
	return {"bounds": Rect2(b[0], b[1], b[2], b[3]), "roofs": roofs, "woods": woods,
		"river": river, "river_half": float(layout.get("river_half", 190.0)), "ground": ground,
		"statue": spec.get("statue", [0, 0]), "decks": spec.get("decks", []), "fires": spec.get("fires", [])}
