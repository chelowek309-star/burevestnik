extends RefCounted
## Interiors of the camp buildings. Every room is drawn far away from the camp
## on the same isometric grid, so people, paths and the camera work in there
## exactly as they do outside.
##
## A room is not one picture: the same building kind may hold several plans
## (different furniture, different floor, different things to find), and every
## door of the camp leads into its own one. Surfaces come from generated
## textures, furniture from generated sprites and from the camp's own props.

const CELL := 0.25
const WALL_H := 82.0
const BASE := Vector2(520.0, 520.0)      # the tile the first room stands on
const STRIDE := Vector2(0.0, 36.0)       # every next room is built further down
const WORLD_JSON := "res://assets/sprites/world/world.json"
const PIECES_JSON := "res://assets/sprites/interior/interior.json"
const PIECES := "res://assets/sprites/interior/%s.png"

## Pieces that already exist as camp props: they are reused inside.
const WORLD_PROPS := ["crate", "barrel", "milkcan", "bench", "washstand", "woodpile", "stump"]

const FLOORS := {"boards": "floorboards_tex", "tiles": "tilefloor_tex"}
const WALL_TEX := "wallpanel_tex"

const TITLES := {
	"dorm": ["Палата 3-го отряда", "Палата 2-го отряда", "Палата младших",
			"Палата 1-го отряда", "Палата 4-го отряда"],
	"canteen": ["Столовая", "Столовая — раздача", "Столовая — мойка"],
	"club": ["Клуб", "Клуб — зал", "Клуб — за кулисами"],
	"medpoint": ["Медпункт", "Медпункт — изолятор"],
	"staffhouse": ["Дом персонала", "Дом персонала — кабинет", "Дом персонала — комната вожатых"],
	"shed": ["Склад", "Склад — мастерская", "Склад — кладовая"],
}

## Plans. Rows along the walls, an aisle down the middle, the door at the front.
const LAYOUTS := {
	"dorm": {
		"name": "Палата 3-го отряда",
		"size": Vector2(12, 9),
		"floor": "boards",
		"windows": [0, 1],
		"props": [["bed", 2.0, 1.7], ["bed", 4.6, 1.7], ["bed", 7.2, 1.7], ["bed", 9.8, 1.7],
				["nightstand", 3.3, 2.3], ["nightstand", 5.9, 2.3], ["nightstand", 8.5, 2.3],
				["nightstand", 11.1, 2.3],
				["wardrobe", 1.4, 5.2], ["wardrobe", 10.8, 5.2],
				["table", 6.1, 5.4], ["shelf", 1.4, 7.4]],
		"spots": [["drawer", 3.3, 3.0, "тумбочка у окна"],
				["drawer", 5.9, 3.0, "тумбочка Вероники"],
				["drawer", 8.5, 3.0, "тумбочка Лёвки"],
				["drawer", 11.1, 3.0, "тумбочка Насти"],
				["note", 1.4, 6.7, "Расписание на стене"]],
	},
	"canteen": {
		"name": "Столовая",
		"size": Vector2(14, 10),
		"floor": "tiles",
		"windows": [0, 1, 2],
		"props": [["table", 3.0, 3.0], ["table", 6.4, 3.0], ["table", 9.8, 3.0], ["table", 12.8, 3.0],
				["table", 3.0, 6.4], ["table", 6.4, 6.4], ["table", 9.8, 6.4], ["table", 12.8, 6.4],
				["shelf", 13.0, 1.5], ["shelf", 13.0, 8.6], ["shelf", 1.2, 1.6],
				["samovar", 2.6, 8.8], ["barrel", 1.2, 5.0]],
		"spots": [["note", 13.0, 2.3, "Полка с банками"], ["drawer", 13.0, 7.9, "Шкаф с посудой"],
				["note", 2.6, 8.1, "Самовар"]],
	},
	"club": {
		"name": "Клуб",
		"size": Vector2(13, 11),
		"floor": "boards",
		"windows": [0, 1, 2],
		"props": [["piano", 6.5, 1.9], ["bench", 3.4, 4.6], ["bench", 6.5, 4.6], ["bench", 9.6, 4.6],
				["bench", 3.4, 7.0], ["bench", 6.5, 7.0], ["bench", 9.6, 7.0],
				["table", 1.4, 2.6], ["table", 11.6, 2.6],
				["shelf", 1.3, 9.5], ["shelf", 11.7, 9.5]],
		"spots": [["note", 6.5, 2.6, "Сцена"], ["note", 11.7, 8.9, "Стол киномеханика"],
				["drawer", 1.3, 8.9, "Шкаф с реквизитом"]],
	},
	"medpoint": {
		"name": "Медпункт",
		"size": Vector2(10, 8),
		"floor": "tiles",
		"windows": [0, 1],
		"props": [["bed", 2.2, 1.8], ["bed", 4.8, 1.8], ["cabinet", 7.9, 1.9],
				["table", 2.6, 5.8], ["sofa", 6.4, 5.8], ["shelf", 8.9, 5.9]],
		"spots": [["note", 2.6, 5.1, "Стол доктора"], ["drawer", 7.9, 2.6, "Стеклянный шкаф"]],
	},
	"staffhouse": {
		"name": "Дом персонала",
		"size": Vector2(11, 9),
		"floor": "boards",
		"windows": [0, 1],
		"props": [["table", 2.6, 2.0], ["wardrobe", 8.9, 2.0], ["sofa", 5.7, 4.8],
				["samovar", 2.6, 5.6], ["shelf", 9.4, 7.4], ["table", 6.4, 7.2]],
		"spots": [["note", 2.6, 2.7, "Бумаги на столе"], ["drawer", 8.9, 2.7, "Шкаф с документами"],
				["drawer", 9.4, 6.8, "Платяной шкаф"]],
	},
	"shed": {
		"name": "Склад",
		"size": Vector2(10, 8),
		"floor": "boards",
		"windows": [1],
		"props": [["shelf", 1.6, 1.8], ["shelf", 4.2, 1.8], ["shelf", 6.8, 1.8],
				["woodpile", 2.0, 4.4], ["crate", 4.6, 4.4], ["barrel", 8.4, 4.2],
				["table", 2.4, 6.4], ["wardrobe", 8.8, 6.6]],
		"spots": [["drawer", 2.4, 5.8, "Шкаф с инструментом"], ["note", 8.8, 6.0, "Верстак"],
				["drawer", 1.6, 2.5, "Полка с банками"]],
	},
}

## What a second, third and fourth plan of the same building adds.
const EXTRAS := {
	"dorm": [
		[["bunk", 11.0, 6.6], ["crate", 4.8, 7.4]],
		[["bunk", 2.0, 6.6], ["bench", 8.4, 7.4], ["milkcan", 6.2, 7.6]],
		[["bunk", 11.0, 6.6], ["bunk", 2.0, 6.6], ["table", 6.1, 5.4]],
		[["bench", 4.8, 7.2], ["crate", 8.6, 7.4], ["milkcan", 11.2, 7.4]],
	],
	"canteen": [
		[["barrel", 6.8, 8.8], ["crate", 12.9, 7.9]],
		[["crate", 1.2, 3.2], ["barrel", 12.9, 8.6]],
		[["samovar", 8.2, 8.8], ["crate", 1.2, 7.9]],
	],
	"club": [
		[["piano", 6.5, 1.9], ["crate", 12.2, 3.4]],
		[["bench", 11.6, 6.8], ["crate", 1.3, 3.4]],
		[["bench", 1.3, 6.8], ["table", 6.5, 9.5]],
	],
	"medpoint": [
		[["sofa", 6.4, 5.8], ["cabinet", 8.9, 1.9]],
		[["bed", 7.4, 1.8], ["sofa", 2.6, 5.8]],
	],
	"staffhouse": [
		[["sofa", 5.7, 4.8], ["samovar", 9.0, 5.6]],
		[["bench", 1.6, 2.6], ["crate", 6.0, 2.4]],
		[["samovar", 6.4, 2.6], ["sofa", 2.6, 5.8]],
	],
	"shed": [
		[["crate", 6.4, 4.6], ["barrel", 1.6, 5.6], ["milkcan", 8.8, 1.9]],
		[["barrel", 8.8, 1.9], ["crate", 4.6, 5.6], ["crate", 6.4, 5.0]],
		[["woodpile", 8.8, 3.0], ["crate", 1.6, 4.6], ["barrel", 5.0, 5.4]],
	],
}

var rooms := {}
var _baked := {}
var _world := {}
var _pieces := {}
var _glow_tex: GradientTexture2D = null
var _textures := {}


func kinds() -> Array:
	return LAYOUTS.keys()


func plans(kind: String) -> int:
	return 1 + (EXTRAS.get(kind, []) as Array).size()


## Builds one room once and keeps it: the node with the whole interior, the
## walk grid of the room, where Valerka stands, what can be touched inside.
func room(kind: String, index := 0) -> Dictionary:
	var key := "%s_%d" % [kind, index % plans(kind)]
	if rooms.has(key):
		return rooms[key]
	if _world.is_empty():
		_world = _load_json(WORLD_JSON)
		_pieces = _load_json(PIECES_JSON)
	if _glow_tex == null:
		_glow_tex = _glow()

	var slot := rooms.size()
	var origin: Vector2 = BASE + STRIDE * float(slot)
	var spec: Dictionary = LAYOUTS.get(kind, LAYOUTS["dorm"])
	var size: Vector2 = spec["size"]
	var node := Node2D.new()
	node.name = "room_" + key
	node.y_sort_enabled = true

	_textures[node] = load(PIECES % FLOORS.get(String(spec.get("floor", "boards")),
			"floorboards_tex"))
	_floor(node, origin, size, _textures[node] as Texture2D)
	_walls(node, origin, size)
	for i: int in (spec.get("windows", [0]) as Array):
		_window(node, origin, size, i)
	_lamp(node, origin + size * 0.5)

	var blocks: Array[Rect2] = []
	var props: Array = (spec["props"] as Array).duplicate()
	var extra: Array = EXTRAS.get(kind, [])
	if not extra.is_empty():
		for piece: Array in extra[index % extra.size()]:
			props.append(piece)
	var door_at := Vector2(origin.x + size.x * 0.5, origin.y + size.y - 1.4)
	var placed: Array[Vector2] = []
	for piece: Array in props:
		var at := origin + Vector2(float(piece[1]), float(piece[2]))
		if at.distance_to(door_at) < 2.2:
			continue                      # keep the doorway and the step in clear
		var crowded := false
		for other: Vector2 in placed:
			if at.distance_to(other) < 1.55:
				crowded = true
				break
		if crowded:
			continue                      # never let two pieces stand in each other
		placed.append(at)
		_add_prop(node, String(piece[0]), at, blocks)

	var spots: Array = []
	for spot: Array in spec["spots"]:
		spots.append({"kind": String(spot[0]), "at": origin + Vector2(float(spot[1]),
				float(spot[2])), "label": String(spot[3]), "taken": false})

	var exit := Vector2(origin.x + size.x * 0.5, origin.y + size.y - 0.45)
	var grid := _grid(origin, size, blocks)
	var spawn: Vector2 = grid.center(grid.nearest_free(grid.cell_of(
			Vector2(origin.x + size.x * 0.5, origin.y + size.y - 1.5))))
	for s: Dictionary in spots:
		if (s["at"] as Vector2).distance_to(spawn) < 2.0:
			s["taken"] = true

	var room := {"kind": kind, "index": index, "name": _title(kind, spec, index), "node": node,
			"grid": grid, "origin": origin, "size": size, "spots": spots, "spawn": spawn,
			"exit": exit, "bounds": _bounds(origin, size)}
	rooms[key] = room
	return room


func _title(kind: String, spec: Dictionary, index: int) -> String:
	var list: Array = TITLES.get(kind, [String(spec["name"])])
	return String(list[index % list.size()])


# ------------------------------------------------------------------- drawing

func _floor(node: Node2D, origin: Vector2, size: Vector2, tex: Texture2D) -> void:
	var poly := Polygon2D.new()
	# a small apron on the open sides, so a piece standing at the door step is
	# never half hanging over the dark outside the room
	poly.polygon = _quad(origin, size + Vector2(0.9, 0.9))
	if tex != null:
		var tiled := String(tex.resource_path).contains("tile")
		var per := 3.4 if tiled else 2.6                       # tiles in the world
		var period := int(round(per * 64.0))                    # 2x the screen pixels: sharp on zoom
		var baked := _bake(tex, Vector2i(maxi(1, int(round(size.x / per))),
				maxi(1, int(round(size.y / per)))), not tiled, period)
		poly.texture = baked
		var w := baked.get_width()
		var h := baked.get_height()
		# uv of a Polygon2D is in texture pixels, not in shares
		poly.uv = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		poly.modulate = Color(0.92, 0.89, 0.99)
	else:
		poly.color = Color("#4a4054")
	poly.z_index = -100
	node.add_child(poly)


## Tiles a generated piece into one big image, because a polygon has no
## repeating sampler: the surface must already be as wide as the room.
func _bake(tex: Texture2D, reps: Vector2i, mirror: bool, period: int) -> Texture2D:
	var key := "%s|%dx%d|%s|%d" % [tex.resource_path, reps.x, reps.y, mirror, period]
	if _baked.has(key):
		return _baked[key]
	var src := tex.get_image()
	if src == null:
		return tex
	src.decompress()
	if src.get_width() != period:
		# the tile is drawn one repeat per `period` pixels: shrinking it once
		# here keeps the plank seams crisp instead of smearing them at run time
		var small := Image.new()
		small.copy_from(src)
		small.resize(period, period, Image.INTERPOLATE_LANCZOS)
		src = small
	var tw := src.get_width()
	var th := src.get_height()
	var big := Image.create(tw * reps.x, th * reps.y, false, src.get_format())
	for gy: int in reps.y:
		for gx: int in reps.x:
			var piece := src
			if mirror and (gx % 2 == 1 or gy % 2 == 1):
				piece = src.duplicate() as Image
				if gx % 2 == 1:
					piece.flip_x()
				if gy % 2 == 1:
					piece.flip_y()
			big.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()),
					Vector2i(gx * tw, gy * th))
	big.generate_mipmaps()
	var out := ImageTexture.create_from_image(big)
	_baked[key] = out
	return out


## The two back walls, papered with the generated plank texture.
func _walls(node: Node2D, origin: Vector2, size: Vector2) -> void:
	var tex: Texture2D = load(PIECES % WALL_TEX)
	for wall: PackedVector2Array in [_wall(origin, origin + Vector2(size.x, 0)),
			_wall(origin, origin + Vector2(0, size.y))]:
		var poly := Polygon2D.new()
		poly.polygon = wall
		if tex != null:
			var run := wall[0].distance_to(wall[1])
			var per := 2.4
			var baked := _bake(tex, Vector2i(maxi(1, int(round(run / (per * 32.0)))), 1),
					true, int(round(per * 64.0)))
			poly.texture = baked
			poly.uv = PackedVector2Array([Vector2(0, 0), Vector2(baked.get_width(), 0),
					Vector2(baked.get_width(), baked.get_height()),
					Vector2(0, baked.get_height())])
			poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			poly.modulate = Color(0.96, 0.93, 1.0)
		else:
			poly.color = Color(0.17, 0.14, 0.21)
		poly.z_index = -60
		node.add_child(poly)
		var top := Line2D.new()
		top.points = PackedVector2Array([wall[2], wall[3]])
		top.width = 3.0
		top.default_color = Color(0.06, 0.05, 0.09, 0.95)
		top.z_index = -59
		node.add_child(top)


## A window of its own art, laid onto the plane of the wall it hangs in.
func _window(node: Node2D, origin: Vector2, size: Vector2, index: int) -> void:
	var tex: Texture2D = load(PIECES % "window2")
	if tex == null:
		return
	var along_x := index % 2 == 0
	var length: float = size.x if along_x else size.y
	var share := 0.24 + 0.26 * float(index / 2)
	var at := origin + (Vector2(length * share, 0.0) if along_x
			else Vector2(0.0, length * share))
	var dir := Vector2(1.0, -1.0).normalized() if along_x else Vector2(-1.0, -1.0).normalized()
	var holder := Node2D.new()
	holder.position = iso(at) - Vector2(0, WALL_H * 0.55)
	holder.transform = Transform2D(dir, Vector2(0, -1), Vector2.ZERO)
	var sprite := Sprite2D.new()
	sprite.texture = tex
	var kw := 0.62 * piece_scale("window2")
	sprite.scale = Vector2(kw, kw)
	sprite.z_index = -57
	holder.add_child(sprite)
	node.add_child(holder)
	var light := Sprite2D.new()
	light.texture = _glow_tex
	light.scale = Vector2(2.2, 1.7)
	light.modulate = Color(0.78, 0.82, 1.0, 0.22)
	light.material = CanvasItemMaterial.new()
	(light.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.position = iso(at) + Vector2(0, -30)
	light.z_index = -50
	node.add_child(light)


## The lamp: its own art on a cord, and the pool of light it throws.
func _lamp(node: Node2D, centre: Vector2) -> void:
	var tex: Texture2D = load(PIECES % "lamp")
	var at := iso(centre) + Vector2(0, -150)
	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		var kl := piece_scale("lamp")
		sprite.scale = Vector2(kl, kl)
		sprite.position = at + Vector2(0, float(tex.get_height()) * kl * 0.5)
		sprite.z_index = 4
		node.add_child(sprite)
	var glow := Sprite2D.new()
	glow.texture = _glow_tex
	glow.scale = Vector2(0.7, 0.7)
	glow.modulate = Color(1.0, 0.88, 0.62, 0.85)
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.position = at + Vector2(0, 70)
	glow.z_index = 5
	node.add_child(glow)
	var light := PointLight2D.new()
	light.texture = _glow_tex
	light.texture_scale = 3.2
	light.color = Color(1.0, 0.80, 0.55)
	light.energy = 0.72
	light.shadow_enabled = false
	light.position = iso(centre) + Vector2(0, -20)
	node.add_child(light)
	var halo := Sprite2D.new()
	halo.texture = _glow_tex
	halo.scale = Vector2(2.2, 2.2)
	halo.modulate = Color(1.0, 0.84, 0.58, 0.11)
	halo.material = CanvasItemMaterial.new()
	(halo.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.position = light.position
	halo.z_index = -40
	node.add_child(halo)


## Painted pieces come twice as large as the room draws them, so that zooming
## the camera in shows the ink lines instead of blur.
func piece_scale(name: String) -> float:
	if _pieces.has(name):
		return float((_pieces[name] as Dictionary).get("scale", 1.0))
	return 1.0


# ------------------------------------------------------------------ furniture

func _add_prop(node: Node2D, name: String, at: Vector2, blocks: Array[Rect2]) -> void:
	var sprite := Sprite2D.new()
	sprite.centered = false
	var half := Vector2(0.5, 0.4)
	if name in WORLD_PROPS and _world.has(name):
		var meta: Dictionary = _world[name]
		var scale := float(meta["scale"])
		var anchor: Array = meta["anchor"]
		sprite.texture = load("res://assets/sprites/world/%s.png" % name)
		sprite.scale = Vector2(scale, scale)
		sprite.offset = Vector2(-float(anchor[0]) * scale, -float(anchor[1]) * scale)
	else:
		sprite.texture = load(PIECES % name)
		if sprite.texture != null:
			var k := piece_scale(name)
			sprite.scale = Vector2(k, k)
			sprite.offset = Vector2(-sprite.texture.get_width() * 0.5,
					-sprite.texture.get_height())
	if sprite.texture == null:
		sprite.queue_free()
		return
	var w := float(sprite.texture.get_width()) * sprite.scale.x
	var h := float(sprite.texture.get_height()) * sprite.scale.y
	half = Vector2(clampf(w / 64.0 * 0.42, 0.28, 1.05), clampf(h / 64.0 * 0.5, 0.24, 1.1))
	sprite.position = iso(at)
	node.add_child(sprite)
	blocks.append(Rect2(at - half, half * 2.0))


# ------------------------------------------------------------------- geometry

func iso(at: Vector2) -> Vector2:
	return Vector2((at.x - at.y) * 32.0, (at.x + at.y) * 16.0)


func _quad(origin: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([iso(origin), iso(origin + Vector2(size.x, 0)),
			iso(origin + size), iso(origin + Vector2(0, size.y))])


func _wall(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := iso(from)
	var b := iso(to)
	return PackedVector2Array([a, b, b - Vector2(0, WALL_H), a - Vector2(0, WALL_H)])


func _bounds(origin: Vector2, size: Vector2) -> Rect2:
	var points := _quad(origin, size)
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box.grow_individual(40.0, WALL_H + 60.0, 40.0, 40.0)


func _grid(origin: Vector2, size: Vector2, blocks: Array[Rect2]) -> RefCounted:
	var Grid := load("res://scripts/grid.gd")
	var w := int(round(size.x / CELL)) + 2
	var h := int(round(size.y / CELL)) + 2
	var solid := PackedByteArray()
	solid.resize(w * h)
	for y in h:
		for x in w:
			var at := origin - Vector2(CELL, CELL) + (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			var bad: bool = at.x < origin.x or at.y < origin.y \
					or at.x > origin.x + size.x or at.y > origin.y + size.y
			if not bad:
				for r: Rect2 in blocks:
					if r.has_point(at):
						bad = true
						break
			solid[y * w + x] = 1 if bad else 0
	return Grid.new({"x0": origin.x - CELL, "y0": origin.y - CELL, "cell": CELL,
			"w": w, "h": h, "data": Marshalls.raw_to_base64(solid)})


func _load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data if data is Dictionary else {}


func _glow() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
