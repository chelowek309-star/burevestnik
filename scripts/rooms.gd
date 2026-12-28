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
# высота стен этой комнаты: у чердака она ниже, и он сразу читается как чердак
var _h := WALL_H
const BASE := Vector2(520.0, 520.0)      # the tile the first room stands on
const STRIDE := Vector2(0.0, 36.0)       # every next room is built further down
const WORLD_JSON := "res://assets/sprites/world/world.json"
const PIECES_JSON := "res://assets/sprites/interior/interior.json"
const PIECES := "res://assets/sprites/interior/%s.png"

## Pieces that already exist as camp props: they are reused inside.
const WORLD_PROPS := ["crate", "barrel", "milkcan", "bench", "washstand", "woodpile", "stump"]

const FLOORS := {"boards": "floorboards_tex", "tiles": "tilefloor_tex"}
const WALL_TEX := "wallpanel_tex"

## Дом за рекой, вторая глава. Не «здание лагеря», а изба, которая до войны была
## детским домом: сени, горница со свечой, детская, подвал, чердак.
const HOUSE := ["seni", "candle", "nursery", "cellar", "attic"]

const TITLES := {
	"dorm": ["Палата 3-го отряда", "Палата 2-го отряда", "Палата младших",
			"Палата 1-го отряда", "Палата 4-го отряда"],
	"canteen": ["Столовая", "Столовая — раздача", "Столовая — мойка"],
	"club": ["Клуб", "Клуб — зал", "Клуб — за кулисами"],
	"medpoint": ["Медпункт", "Медпункт — изолятор"],
	"staffhouse": ["Дом персонала", "Дом персонала — кабинет", "Дом персонала — комната вожатых"],
	"seni": ["Сени"],
	"candle": ["Комната со свечой"],
	"nursery": ["Детская"],
	"cellar": ["Подвал"],
	"attic": ["Чердак"],
	"shed": ["Склад", "Склад — мастерская", "Склад — кладовая"],
}

## Plans. Furniture stands where it stands in a room: beds in a row against
## the back wall with a nightstand between each, wardrobes and shelves along
## the walls, tables with what belongs to them, the middle kept free to walk.
## The places are solved so that no two painted sprites climb onto each
## other (see `placed()`); every search place names the piece it belongs to.
const LAYOUTS := {
	"dorm": {
		"name": "Палата 3-го отряда",
		"size": Vector2(12, 8),
		"floor": "boards",
		"windows": [0, 1],
		"decor": [["rug", 6.25, 4.05]],
		"walls": [["poster", 0, 0.50], ["clock", 1, 0.72]],
		"lamp": [6.75, 4.25],
		"props": [
			["bed", 1.6, 1.15], ["nightstand", 3.85, 1.15], ["bed", 6.05, 1.15],
			["nightstand", 8.11, 1.04], ["bed", 10.26, 1.01], ["wardrobe", 0.9, 4.6],
			["table", 6.4, 4.15], ["bench2", 9.2, 4], ["wash2", 1.89, 7.12]
		],
		"spots": [
			["drawer", 3.85, 1.15, "тумбочка у окна", "nightstand"], ["drawer", 8.11, 1.04, "тумбочка Вероники", "nightstand"],
			["note", 10.26, 1.01, "Расписание над койкой", "bed"], ["note", 6.4, 4.15, "Стол у окна", "table"]
		],
	},
	"canteen": {
		"name": "Столовая",
		"size": Vector2(12, 8),
		"floor": "boards",
		"windows": [0, 1, 2],
		"decor": [],
		"walls": [["poster", 0, 0.47], ["clock", 1, 0.74]],
		"lamp": [5.8, 4.4],
		"props": [
			["table", 1.8, 1.2], ["table", 4.4, 1.2], ["table", 7, 1.2],
			["samovar", 9.4, 1.2], ["table", 2.6, 4.4], ["table", 5.4, 4.4],
			["table", 8.2, 4.4], ["table", 2.28, 6.52], ["pantry", 11.22, 1.28],
			["wardrobe", 11.22, 5.28]
		],
		"spots": [
			["note", 11.22, 1.28, "Полка с банками", "pantry"], ["drawer", 11.22, 5.28, "Шкаф с посудой", "wardrobe"],
			["note", 9.4, 1.2, "Самовар", "samovar"]
		],
	},
	"club": {
		"name": "Клуб",
		"size": Vector2(12, 11),
		"floor": "boards",
		"windows": [0, 1, 2],
		"decor": [["stage", 2.6, 1.7]],
		"walls": [["poster", 0, 0.78], ["poster", 1, 0.22]],
		"lamp": [7.4, 5.6],
		"reserved": [Vector4(0, 0, 5.6, 4.2)],
		"reserved_except": ["piano"],
		"props": [
			["piano", 3.9, 2.9], ["shelf", 10.8, 2.4], ["table", 1.8, 9],
			["bench3", 6, 4.8], ["bench3", 8.3, 4.8], ["bench3", 10.6, 4.8],
			["bench3", 6, 7], ["bench3", 8.3, 7], ["bench3", 10.6, 7]
		],
		"spots": [
			["note", 3.9, 2.9, "Сцена", "piano"], ["note", 1.8, 9, "Стол киномеханика", "table"],
			["drawer", 10.8, 2.4, "Шкаф с реквизитом", "shelf"]
		],
	},
	"medpoint": {
		"name": "Медпункт",
		"size": Vector2(9, 7),
		"floor": "tiles",
		"windows": [0, 1],
		"decor": [],
		"walls": [["clock", 0, 0.55], ["poster", 1, 0.22]],
		"lamp": [4.6, 4.1],
		"props": [
			["bed", 1.6, 1.15], ["bed", 4.9, 1.15], ["cabinet", 8.4, 1.3],
			["table", 1.9, 4.2], ["sofa", 5.92, 4.08], ["shelf", 8.5, 4.4],
			["wash2", 1, 6.1]
		],
		"spots": [
			["note", 1.9, 4.2, "Стол доктора", "table"], ["drawer", 8.4, 1.3, "Стеклянный шкаф", "cabinet"]
		],
	},
	"staffhouse": {
		"name": "Дом персонала",
		"size": Vector2(10, 8),
		"floor": "boards",
		"windows": [0, 1],
		"decor": [["rug", 5.6, 4.0]],
		"walls": [["poster", 0, 0.28], ["clock", 1, 0.74]],
		"lamp": [5.6, 3.9],
		"props": [
			["wardrobe", 8.4, 1.6], ["shelf", 8.9, 5.4], ["sofa", 5.7, 3],
			["samovar", 5.7, 4.7], ["table", 1.9, 2], ["bench2", 2.1, 4.35],
			["table", 1.9, 6.9]
		],
		"spots": [
			["note", 1.9, 2, "Бумаги на столе", "table"], ["drawer", 8.4, 1.6, "Шкаф с документами", "wardrobe"],
			["drawer", 8.9, 5.4, "Полка с папками", "shelf"]
		],
	},
	"shed": {
		"name": "Склад",
		"size": Vector2(8, 7),
		"floor": "boards",
		"windows": [1],
		"decor": [],
		"walls": [["poster", 0, 0.55]],
		"lamp": [4.4, 5.2],
		"props": [
			["pantry", 1.5, 1.2], ["pantry", 3.9, 1.2], ["woodpile", 1.09, 3.41],
			["crate", 4.4, 3.35], ["barrel", 6.8, 2.4], ["workbench", 6.41, 5.61],
			["wardrobe", 0.98, 5.82]
		],
		"spots": [
			["drawer", 1.5, 1.2, "Полка с банками", "pantry"], ["note", 6.41, 5.61, "Верстак", "workbench"],
			["drawer", 0.98, 5.82, "Шкаф с инструментом", "wardrobe"]
		],
	},

	# ---------------------------------------------------------- дом за рекой --
	# Дом решает не удобством, а тем, что в нём осталось. В сенях — поленница,
	# лавка и ящик с инструментом вокруг одного пятачка у двери; в горнице всё
	# стоит вокруг стола с керосинкой; в детской койки в ряд и стол, на котором
	# складывают бельё; в подвале полки вдоль стены и ящики у выхода; на чердаке
	# только хлам под крышей и слуховое окно.
	"seni": {
		"name": "Сени",
		"size": Vector2(8, 6),
		"floor": "boards",
		"floor_tint": Color(0.84, 0.80, 0.76),
		"wall_tint": Color(0.84, 0.80, 0.76),
		"lamp_power": 0.72,
		"windows": [0],
		"decor": [],
		"walls": [["clock", 1, 0.30]],
		"lamp": [5.0, 2.0],
		"doors": [["candle", 1, 0.40, "в горницу"], ["cellar", 0, 0.50, "в подвал"],
				["attic", 1, 0.93, "на чердак"]],
		"props": [
			["woodpile", 1.25, 1.30], ["bench2", 4.90, 1.25], ["wash2", 7.25, 1.30],
			["crate", 6.60, 3.20], ["wardrobe", 0.95, 4.30]
		],
		"spots": [
			["note", 4.90, 1.25, "Лавка у входа", "bench2", "candle_stub"],
			["drawer", 6.60, 3.20, "Ящик с инструментом", "crate"],
			["drawer", 0.95, 4.30, "Шкаф в сенях", "wardrobe"]
		],
	},
	"candle": {
		"name": "Комната со свечой",
		"size": Vector2(9, 7),
		"floor": "boards",
		"floor_tint": Color(0.84, 0.80, 0.76),
		"wall_tint": Color(0.84, 0.80, 0.76),
		"lamp_power": 0.78,
		"windows": [1, 2],
		"decor": [["rug", 4.5, 3.0]],
		"walls": [["poster", 0, 0.30]],
		"lamp": [4.50, 3.00],
		"doors": [["nursery", 0, 0.72, "в детскую"]],
		"props": [
			["bed", 1.55, 1.15], ["shelf", 7.90, 1.35], ["table", 4.50, 3.00],
			["bench2", 2.40, 4.40], ["wardrobe", 8.20, 4.60]
		],
		"spots": [
			["note", 4.50, 3.00, "Стол с керосинкой", "table", "notebook"],
			["drawer", 8.20, 4.60, "Шкаф с одеждой", "wardrobe"],
			["note", 7.90, 1.35, "Полка с посудой", "shelf", "wax"]
		],
	},
	"nursery": {
		"name": "Детская",
		"size": Vector2(13, 7),
		"floor": "boards",
		"floor_tint": Color(0.86, 0.82, 0.80),
		"wall_tint": Color(0.86, 0.82, 0.80),
		"lamp_power": 0.70,
		"windows": [0, 4],
		"decor": [["rug", 5.6, 3.1]],
		"walls": [["poster", 1, 0.34], ["clock", 1, 0.70]],
		"lamp": [4.00, 5.20],
		"props": [
			["bed", 1.60, 1.15], ["bed", 5.40, 1.15], ["bed", 9.20, 1.15],
			["bed", 12.10, 1.15], ["nightstand", 0.95, 3.70], ["table", 4.00, 5.40],
			["bench2", 8.20, 4.40], ["shelf", 12.05, 5.60]
		],
		"spots": [
			["note", 4.00, 5.40, "Стол, где складывают бельё", "table", "letter"],
			["drawer", 0.95, 3.70, "Тумбочка у окна", "nightstand"],
			["note", 12.05, 5.60, "Полка с игрушками", "shelf"]
		],
	},
	"cellar": {
		"name": "Подвал",
		"size": Vector2(9, 7),
		"floor": "boards",
		"floor_tint": Color(0.48, 0.43, 0.40),
		"wall_tint": Color(0.60, 0.56, 0.54),
		"lamp_power": 0.50,
		"wall_h": 70.0,
		"window_drop": 0.62,
		"windows": [1],
		"decor": [],
		"walls": [],
		"lamp": [4.4, 4.0],
		"props": [
			["pantry", 1.40, 1.20], ["pantry", 3.80, 1.20], ["barrel", 7.40, 1.30],
			["crate", 1.30, 4.60], ["crate", 6.90, 5.20]
		],
		"spots": [
			["drawer", 1.40, 1.20, "Полка с банками", "pantry", "photo"],
			["note", 7.40, 1.30, "Бочка в углу", "barrel", "boot"],
			["drawer", 1.30, 4.60, "Ящик под лестницей", "crate", "door_inside"]
		],
	},
	"attic": {
		"name": "Чердак",
		"size": Vector2(9, 7),
		"floor": "boards",
		"floor_tint": Color(0.72, 0.68, 0.74),
		"wall_tint": Color(0.74, 0.70, 0.70),
		"lamp_power": 0.45,
		"wall_h": 58.0,
		"window_drop": 0.55,
		"windows": [1],
		"decor": [],
		"walls": [],
		"lamp": [4.4, 3.6],
		"props": [
			["woodpile", 1.50, 5.60], ["barrel", 2.80, 1.30], ["crate", 4.60, 1.20],
			["crate", 7.40, 1.20], ["bench2", 6.60, 5.00]
		],
		"spots": [
			["drawer", 4.60, 1.20, "Ящики под крышей", "crate", "mirror"],
			["note", 6.60, 5.00, "Лавка у слухового окна", "bench2"],
			["note", 1.50, 5.60, "Поленница", "woodpile"]
		],
	},
}

## What a second, third and fourth plan of the same building adds — a crate
## in the corner, a samovar, a spare bench — the pieces that still fit.
const EXTRAS := {
	"dorm": [
		[["bench2", 3.4, 4.2]],
		[["nightstand", 10.6, 3.6]],
		[["table", 10.6, 7.05]],
		[["samovar", 11.48, 3.32]]
	],
	"canteen": [
		[["table", 8.02, 6.77]],
		[["samovar", 11, 3.4]],
		[["samovar", 9.6, 6.6]]
	],
	"club": [
		[["bench3", 3.6, 7.6]],
		[["samovar", 3.6, 7.6]],
		[["bench3", 1.4, 6]]
	],
	"medpoint": [
		[["samovar", 3, 3.4]],
		[["bench2", 7.8, 6.2]],
		[["samovar", 7.8, 5.8]]
	],
	"staffhouse": [
		[["table", 8.4, 7]],
		[["samovar", 5, 0.6]],
		[["bench2", 3.4, 0.6]]
	],
	"shed": [
		[["milkcan", 7, 1]],
		[["crate", 6.6, 0.6]],
		[["barrel", 5.8, 3]]
	],
}

var rooms := {}
var _baked := {}
var _boxes := {}          # piece -> the box its painting takes, around its feet
var _world := {}
var _pieces := {}
var _glow_tex: GradientTexture2D = null
var _textures := {}


func kinds() -> Array:
	return LAYOUTS.keys()


func plans(kind: String) -> int:
	return 1 + (EXTRAS.get(kind, []) as Array).size()


## The pieces and the camp's props, read once.
func _ensure() -> void:
	if _world.is_empty():
		_world = _load_json(WORLD_JSON)
		_pieces = _load_json(PIECES_JSON)


## The box the painting of a piece really takes on the screen, measured around
## the point where it stands. The empty margins of the png are cut away, so two
## pieces are spaced by what is drawn, not by the size of their files.
func drawn_box(name: String) -> Rect2:
	if _boxes.has(name):
		return _boxes[name]
	_ensure()
	var texture: Texture2D = null
	var k := 1.0
	var offset := Vector2.ZERO
	if name in WORLD_PROPS and _world.has(name):
		var meta: Dictionary = _world[name]
		k = float(meta["scale"])
		var anchor: Array = meta["anchor"]
		offset = Vector2(-float(anchor[0]), -float(anchor[1]))
		texture = load("res://assets/sprites/world/%s.png" % name)
	else:
		k = piece_scale(name)
		texture = load(PIECES % name)
		if texture != null:
			offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	var out := Rect2(offset * k, Vector2(64, 96) * k)
	if texture != null:
		var used := Rect2(Vector2.ZERO, texture.get_size())
		var image := texture.get_image()
		if image != null:
			if image.is_compressed():
				image.decompress()
			used = Rect2(_painted_rect(image))
		out = Rect2((offset + used.position) * k, used.size * k)
	_boxes[name] = out
	return out


## The part of a png that is really painted: the margins are cut away, and so is
## the faint halo a lossy export leaves around the ink.
func _painted_rect(image: Image) -> Rect2i:
	var full := Rect2i(Vector2i.ZERO, image.get_size())
	if image.get_format() != Image.FORMAT_RGBA8:
		var copy := image.duplicate() as Image
		copy.convert(Image.FORMAT_RGBA8)
		image = copy
	if image.get_format() != Image.FORMAT_RGBA8:
		return image.get_used_rect()
	var data := image.get_data()
	var w := image.get_width()
	var h := image.get_height()
	var left := w
	var right := -1
	var top := h
	var bottom := -1
	var i := 3
	for y in h:
		for x in w:
			if data[i] > 10:
				if x < left:
					left = x
				if x > right:
					right = x
				if y < top:
					top = y
				if y > bottom:
					bottom = y
			i += 4
	if right < 0:
		return full
	return Rect2i(left, top, right - left + 1, bottom - top + 1)


## How large a piece is drawn, in screen pixels.
func drawn_size(name: String) -> Vector2:
	_ensure()
	var texture: Texture2D = null
	var k := 1.0
	if name in WORLD_PROPS and _world.has(name):
		k = float((_world[name] as Dictionary)["scale"])
		texture = load("res://assets/sprites/world/%s.png" % name)
	else:
		k = piece_scale(name)
		texture = load(PIECES % name)
	if texture == null:
		return Vector2.ZERO
	return Vector2(texture.get_width(), texture.get_height()) * k


## How much of the floor a piece takes, in tiles: the box Valerka cannot walk
## through. It is measured from the drawing, so a wide bed and a narrow stool
## stand in their own places.
func footprint(name: String) -> Vector2:
	var d := drawn_size(name)
	if d == Vector2.ZERO:
		return Vector2.ZERO
	return Vector2(clampf(d.x / 64.0 * 0.42, 0.28, 1.05), clampf(d.y / 64.0 * 0.5, 0.24, 1.1))


## The furniture that really stands in a room: the plan's own pieces, plus what
## the second, third and fourth plan adds (EXTRAS). A piece is left out when it
## would stand in a wall, in the doorway, or in another piece — that is why no
## two sprites are ever drawn into each other.
func placed(kind: String, index := 0) -> Array:
	var spec: Dictionary = LAYOUTS.get(kind, LAYOUTS["dorm"])
	var size: Vector2 = spec["size"]
	var door := Vector2(size.x * 0.5, size.y - 1.4)
	var raw: Array = (spec["props"] as Array).duplicate()
	var extra: Array = EXTRAS.get(kind, [])
	if not extra.is_empty():
		for piece: Array in extra[index % extra.size()]:
			raw.append(piece)
	var out: Array = []
	for piece: Array in raw:
		var name := String(piece[0])
		var at := Vector2(float(piece[1]), float(piece[2]))
		var half := footprint(name)
		if half == Vector2.ZERO:
			continue                              # no art for it, so it is not there
		var box := Rect2(at - half, half * 2.0)
		if box.position.x < 0.1 or box.position.y < 0.1 \
				or box.end.x > size.x - 0.1 or box.end.y > size.y - 0.1:
			continue                              # it would stand inside a wall
		if at.distance_to(door) < 2.0:
			continue                              # keep the doorway and the step in clear
		var painted := Rect2(iso(at) + drawn_box(name).position, drawn_box(name).size)
		var crowded := false
		for other: Dictionary in out:
			if (other["box"] as Rect2).grow(0.05).intersects(box):
				crowded = true
				break
			# what is painted must not climb onto what is painted beside it
			var cut: Rect2 = painted.intersection(other["painted"] as Rect2)
			if cut.size.x <= 0.0 or cut.size.y <= 0.0:
				continue
			var area := cut.size.x * cut.size.y
			var small: float = minf(painted.size.x * painted.size.y,
					(other["painted"] as Rect2).size.x * (other["painted"] as Rect2).size.y)
			if area > 0.015 * small:
				crowded = true
				break
		if crowded:
			continue                              # never let two pieces stand in each other
		out.append({"name": name, "at": at, "half": half, "box": box, "painted": painted})
	return out


## What can be looked at in a room. A place is always tied to the piece it
## belongs to: the label sits at the piece, the search happens at the piece, and
## if the piece is not there the place is not there either — no searching air.
func spots_of(kind: String, index := 0) -> Array:
	var spec: Dictionary = LAYOUTS.get(kind, LAYOUTS["dorm"])
	var pieces := placed(kind, index)
	var out: Array = []
	for spot: Array in (spec["spots"] as Array):
		var want := String(spot[4]) if spot.size() > 4 else ""
		var near := Vector2(float(spot[1]), float(spot[2]))
		var best := {}
		var best_d := 1.6
		for piece: Dictionary in pieces:
			if want != "" and String(piece["name"]) != want:
				continue
			var d: float = near.distance_to(piece["at"] as Vector2)
			if d < best_d:
				best = piece
				best_d = d
		if best.is_empty():
			continue                              # nothing stands there: nothing to search
		out.append({"kind": String(spot[0]), "at": best["at"], "box": best["box"],
				"h": drawn_size(String(best["name"])).y, "label": String(spot[3]),
				"prop": String(best["name"]), "taken": false,
				# что в этой вещи лежит: id улики из story.gd ("" — ничего)
				"clue": String(spot[5]) if spot.size() > 5 else ""})
	return out


## Builds one room once and keeps it: the node with the whole interior, the
## walk grid of the room, where Valerka stands, what can be touched inside.
func room(kind: String, index := 0) -> Dictionary:
	var key := "%s_%d" % [kind, index % plans(kind)]
	if rooms.has(key):
		return rooms[key]
	_ensure()
	if _glow_tex == null:
		_glow_tex = _glow()

	var slot := rooms.size()
	var origin: Vector2 = BASE + STRIDE * float(slot)
	var spec: Dictionary = LAYOUTS.get(kind, LAYOUTS["dorm"])
	_h = float(spec.get("wall_h", WALL_H))
	var size: Vector2 = spec["size"]
	var node := Node2D.new()
	node.name = "room_" + key
	node.y_sort_enabled = true

	_textures[node] = load(PIECES % FLOORS.get(String(spec.get("floor", "boards")),
			"floorboards_tex"))
	_floor(node, origin, size, _textures[node] as Texture2D, spec.get("floor_tint", null))
	_walls(node, origin, size, spec.get("wall_tint", null))
	_decor(node, origin, spec)
	for i: int in (spec.get("windows", [0]) as Array):
		_window(node, origin, size, i, float(spec.get("window_drop", 0.40)))
	for item: Array in (spec.get("walls", []) as Array):
		_wall_piece(node, origin, size, int(item[1]), float(item[2]), String(item[0]), 0.55)
	# the lamp hangs over the group the room is built around, not over its middle
	var lamp_at: Array = spec.get("lamp", [])
	_lamp(node, origin + (Vector2(float(lamp_at[0]), float(lamp_at[1]))
			if lamp_at.size() >= 2 else size * 0.5), float(spec.get("lamp_power", 1.0)))

	var pieces := placed(kind, index)
	_shadows(node, origin, pieces)
	var blocks: Array[Rect2] = []
	for piece: Dictionary in pieces:
		blocks.append(Rect2((piece["box"] as Rect2).position + origin, (piece["box"] as Rect2).size))
		_add_prop(node, piece, origin)

	var spots: Array = []
	for spot: Dictionary in spots_of(kind, index):
		var copy := spot.duplicate()
		copy["at"] = (spot["at"] as Vector2) + origin
		copy["box"] = Rect2((spot["box"] as Rect2).position + origin, (spot["box"] as Rect2).size)
		copy["clue"] = String(spot.get("clue", ""))
		spots.append(copy)

	var doors: Array = []
	for item: Array in (spec.get("doors", []) as Array):
		var to := String(item[0])
		if not LAYOUTS.has(to):
			continue                              # a door to nowhere is not a door
		var wall := int(item[1])
		var share := float(item[2])
		_doorway(node, origin, size, wall, share)
		doors.append({"at": _door_at(origin, size, wall, share), "to": to,
				"label": String(item[3])})

	var exit := Vector2(origin.x + size.x * 0.5, origin.y + size.y - 0.45)
	var grid := _grid(origin, size, blocks)
	var spawn: Vector2 = grid.center(grid.nearest_free(grid.cell_of(
			Vector2(origin.x + size.x * 0.5, origin.y + size.y - 1.5))))
	for s: Dictionary in spots:
		# the tile Valerka stands on to reach into the piece: the closest free one
		s["near"] = grid.center(grid.nearest_free(grid.cell_of((s["box"] as Rect2).get_center())))
		if (s["at"] as Vector2).distance_to(spawn) < 2.0:
			s["taken"] = true

	var room := {"kind": kind, "index": index, "name": _title(kind, spec, index), "node": node,
			"grid": grid, "origin": origin, "size": size, "spots": spots, "props": pieces,
			"spawn": spawn, "exit": exit, "bounds": _bounds(origin, size),
			"doors": doors, "exit_to": String(spec.get("exit_to", ""))}
	rooms[key] = room
	return room


func _title(kind: String, spec: Dictionary, index: int) -> String:
	var list: Array = TITLES.get(kind, [String(spec["name"])])
	return String(list[index % list.size()])


# ------------------------------------------------------------------- drawing

func _floor(node: Node2D, origin: Vector2, size: Vector2, tex: Texture2D, tint: Variant = null) -> void:
	var poly := Polygon2D.new()
	# a small apron on the open sides, so a piece standing at the door step is
	# never half hanging over the dark outside the room
	poly.polygon = _quad(origin, size + Vector2(0.9, 0.9))
	if tex != null:
		var tiled := String(tex.resource_path).contains("tile")
		var per := 2.0 if tiled else 2.6                       # tiles in the world
		var period := int(round(per * 64.0))                    # 2x the screen pixels: sharp on zoom
		var baked := _bake(tex, Vector2i(maxi(1, int(round(size.x / per))),
				maxi(1, int(round(size.y / per)))), not tiled, period)
		poly.texture = baked
		var w := baked.get_width()
		var h := baked.get_height()
		# uv of a Polygon2D is in texture pixels, not in shares
		poly.uv = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		poly.modulate = Color(0.78, 0.75, 0.86) if tiled else Color(0.86, 0.83, 0.94)
	else:
		poly.color = Color("#4a4054")
	if tint != null:
		poly.modulate = poly.modulate * (tint as Color)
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
func _walls(node: Node2D, origin: Vector2, size: Vector2, tint: Variant = null) -> void:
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
			if tint != null:
				poly.modulate = poly.modulate * (tint as Color)
		else:
			poly.color = Color(0.17, 0.14, 0.21)
		poly.z_index = -60
		node.add_child(poly)
		# плинтус: a dark board where the wall meets the floor, so the room does
		# not look like two flat pictures glued together
		var skirting := Line2D.new()
		skirting.points = PackedVector2Array([wall[0], wall[1]])
		skirting.width = 7.0
		skirting.default_color = Color(0.09, 0.07, 0.12, 0.9)
		skirting.z_index = -58
		node.add_child(skirting)
		var shadow := Line2D.new()
		shadow.points = PackedVector2Array([wall[0] + Vector2(0, -6), wall[1] + Vector2(0, -6)])
		shadow.width = 12.0
		shadow.default_color = Color(0.04, 0.03, 0.06, 0.28)
		shadow.z_index = -59
		node.add_child(shadow)
		var top := Line2D.new()
		top.points = PackedVector2Array([wall[2], wall[3]])
		top.width = 3.0
		top.default_color = Color(0.06, 0.05, 0.09, 0.95)
		top.z_index = -59
		node.add_child(top)


## A window of its own art, laid onto the plane of the wall it hangs in.
func _window(node: Node2D, origin: Vector2, size: Vector2, index: int, drop := 0.40) -> void:
	var share := 0.24 + 0.26 * float(index / 2)
	var along_x := index % 2 == 0
	if not _wall_piece(node, origin, size, index, share, "window2", 0.55, drop):
		return
	var at := origin + (Vector2(size.x * share, 0.0) if along_x
			else Vector2(0.0, size.y * share))
	var light := Sprite2D.new()
	light.texture = _glow_tex
	light.scale = Vector2(2.2, 1.7)
	light.modulate = Color(0.78, 0.82, 1.0, 0.22)
	light.material = CanvasItemMaterial.new()
	(light.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.position = iso(at) + Vector2(0, -30)
	light.z_index = -50
	node.add_child(light)


## A picture, a clock, a poster: anything that hangs flat on a wall. The art is
## painted head-on and the holder shears it into the plane of the wall, exactly
## like the windows.
func _wall_piece(node: Node2D, origin: Vector2, size: Vector2, index: int, share: float,
		name: String, kw: float, drop_share := 0.40) -> bool:
	var tex: Texture2D = load(PIECES % name)
	if tex == null:
		return false
	var along_x := index % 2 == 0
	var length: float = size.x if along_x else size.y
	var at := origin + (Vector2(length * share, 0.0) if along_x
			else Vector2(0.0, length * share))
	# the plane of a wall: its own direction on the screen (26.57 degrees, the
	# isometric slope) and straight down for the height. Anything hung on a wall
	# is painted head-on and sheared into that plane here — with the old
	# (1, -1) / (0, -1) pair the windows were drawn upside down above the wall,
	# out in the dark, which is why every room had bare walls.
	var dir := Vector2(0.894, 0.447) if along_x else Vector2(-0.894, 0.447)
	var holder := Node2D.new()
	# the origin has to go into the same transform: assigning it afterwards threw
	# the piece away from the wall, to the node's own (0, 0)
	var sprite := Sprite2D.new()
	sprite.texture = tex
	# in a low room the piece is smaller too: the same window would poke out of
	# the wall of the attic
	var k := kw * piece_scale(name) * minf(1.0, _h / WALL_H)
	var drop := minf(_h * float(drop_share),
			maxf(4.0, _h - tex.get_height() * k * 0.5 - 2.0))
	holder.transform = Transform2D(dir, Vector2(0, 1), iso(at) - Vector2(0, drop))
	sprite.scale = Vector2(k, k)
	sprite.flip_h = not along_x
	sprite.z_index = -57
	holder.add_child(sprite)
	node.add_child(holder)
	return true


## Where Valerka stands to walk through an inner door: a step inside the room.
func _door_at(origin: Vector2, size: Vector2, wall: int, share: float) -> Vector2:
	var along_x := wall % 2 == 0
	var length: float = size.x if along_x else size.y
	var at := origin + (Vector2(length * share, 0.0) if along_x else Vector2(0.0, length * share))
	return at + (Vector2(0, 1.15) if along_x else Vector2(1.15, 0))


## Проём в стене: дверь видно, к ней можно подойти. Рисуется в той же плоскости,
## что и окна с постерами, — иначе она висела бы в воздухе.
func _doorway(node: Node2D, origin: Vector2, size: Vector2, wall: int, share: float) -> void:
	var along_x := wall % 2 == 0
	var length: float = size.x if along_x else size.y
	var at := origin + (Vector2(length * share, 0.0) if along_x else Vector2(0.0, length * share))
	var dir := Vector2(0.894, 0.447) if along_x else Vector2(-0.894, 0.447)
	var holder := Node2D.new()
	holder.transform = Transform2D(dir, Vector2(0, 1), iso(at))
	var half := 20.0
	var top := -_h * 0.84
	var dark := Polygon2D.new()
	dark.polygon = PackedVector2Array([Vector2(-half, 0), Vector2(half, 0),
			Vector2(half, top), Vector2(-half, top)])
	dark.color = Color(0.05, 0.04, 0.07, 0.96)
	dark.z_index = -56
	holder.add_child(dark)
	var frame := Line2D.new()
	frame.points = PackedVector2Array([Vector2(-half, top), Vector2(-half, 0), Vector2(half, 0),
			Vector2(half, top)])
	frame.width = 6.0
	frame.default_color = Color(0.20, 0.16, 0.20)
	frame.z_index = -55
	holder.add_child(frame)
	node.add_child(holder)


## What lies flat on the floor and is walked over: rugs, runners.
func _decor(node: Node2D, origin: Vector2, spec: Dictionary) -> void:
	for item: Array in (spec.get("decor", []) as Array):
		var name := String(item[0])
		var tex: Texture2D = load(PIECES % name)
		if tex == null:
			continue
		var at := origin + Vector2(float(item[1]), float(item[2]))
		var sprite := Sprite2D.new()
		sprite.texture = tex
		var k := piece_scale(name)
		sprite.scale = Vector2(k, k)
		sprite.position = iso(at)
		sprite.z_index = -55
		node.add_child(sprite)


## A soft shadow under every piece: without it the furniture hovers over the
## floor instead of standing on it.
func _shadows(node: Node2D, origin: Vector2, pieces: Array) -> void:
	var holder := Node2D.new()
	holder.z_index = -54
	for piece: Dictionary in pieces:
		var painted: Rect2 = piece["painted"]
		var at: Vector2 = origin + (piece["at"] as Vector2)
		var sprite := Sprite2D.new()
		sprite.texture = _glow_tex
		var w := clampf(painted.size.x * 0.95, 24.0, 220.0)
		var h := clampf(painted.size.x * 0.30, 10.0, 46.0)
		sprite.scale = Vector2(w / 128.0, h / 128.0)
		sprite.position = iso(at) + Vector2(painted.position.x + painted.size.x * 0.5, -2.0)
		sprite.modulate = Color(0.02, 0.02, 0.05, 0.8)
		holder.add_child(sprite)
	node.add_child(holder)


## The lamp: its own art on a cord, and the pool of light it throws.
func _lamp(node: Node2D, centre: Vector2, power := 1.0) -> void:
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
	glow.modulate = Color(1.0, 0.88, 0.62, 0.85 * power)
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.position = at + Vector2(0, 70)
	glow.z_index = 5
	node.add_child(glow)
	var light := PointLight2D.new()
	light.texture = _glow_tex
	light.texture_scale = 3.2
	light.color = Color(1.0, 0.80, 0.55)
	light.energy = 0.72 * power
	light.shadow_enabled = false
	light.position = iso(centre) + Vector2(0, -20)
	node.add_child(light)
	var halo := Sprite2D.new()
	halo.texture = _glow_tex
	halo.scale = Vector2(2.2, 2.2)
	halo.modulate = Color(1.0, 0.84, 0.58, 0.11 * power)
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

func _add_prop(node: Node2D, piece: Dictionary, origin: Vector2) -> void:
	var name := String(piece["name"])
	var at: Vector2 = origin + (piece["at"] as Vector2)
	var sprite := Sprite2D.new()
	sprite.centered = false
	if name in WORLD_PROPS and _world.has(name):
		var meta: Dictionary = _world[name]
		var scale := float(meta["scale"])
		var anchor: Array = meta["anchor"]
		sprite.texture = load("res://assets/sprites/world/%s.png" % name)
		sprite.scale = Vector2(scale, scale)
		# the offset lives in the texture's own pixels and is scaled by the sprite
		# transform: multiplying it by the scale here sank every prop into the floor
		sprite.offset = Vector2(-float(anchor[0]), -float(anchor[1]))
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
	sprite.position = iso(at)
	node.add_child(sprite)


# ------------------------------------------------------------------- geometry

func iso(at: Vector2) -> Vector2:
	return Vector2((at.x - at.y) * 32.0, (at.x + at.y) * 16.0)


func _quad(origin: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([iso(origin), iso(origin + Vector2(size.x, 0)),
			iso(origin + size), iso(origin + Vector2(0, size.y))])


func _wall(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := iso(from)
	var b := iso(to)
	return PackedVector2Array([a, b, b - Vector2(0, _h), a - Vector2(0, _h)])


func _bounds(origin: Vector2, size: Vector2) -> Rect2:
	var points := _quad(origin, size)
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box.grow_individual(40.0, _h + 60.0, 40.0, 40.0)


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
