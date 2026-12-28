extends RefCounted
## The plans of the camp houses for the notebook — the same data the interiors
## are built from (scripts/rooms.gd), drawn as a sheet in squares.
##
## Nothing here decides anything about the game: it reads LAYOUTS, EXTRAS and
## TITLES and lays them out as letters, so what is written in Valerka's book is
## exactly what stands behind the door.

const Rooms := preload("res://scripts/rooms.gd")

## A piece of furniture, and the letter it is drawn with. The letters are the
## initials of the Russian words: койка, кровать, тумбочка, шкаф, стол…
const LETTERS := {
	"bed": "K", "bunk": "J", "nightstand": "N", "wardrobe": "W", "table": "T",
	"shelf": "S", "cabinet": "C", "piano": "P", "sofa": "O", "samovar": "M",
	"bench": "L", "crate": "R", "barrel": "D", "milkcan": "B", "washstand": "U",
	"woodpile": "Y", "stump": "G",
	"bench2": "L", "wash2": "U", "pantry": "S", "workbench": "V",
}

const LEGEND := {
	"K": "койка", "J": "двухъярусная койка", "N": "тумбочка", "W": "шкаф",
	"T": "стол", "S": "полки", "C": "стеклянный шкаф", "P": "пианино",
	"O": "диван", "M": "самовар", "L": "лавка", "R": "ящик", "D": "бочка",
	"B": "бидон", "U": "рукомойник", "Y": "поленница", "G": "пень", "V": "верстак",
	"#": "стена", ".": "пол", "+": "дверь", "=": "окно", "?": "здесь стоит искать",
}

## What Valerka writes under each sheet.
const NOTES := {
	"dorm": "Койки в ряд, тумбочки под окнами. Под подушкой у Лёвки что-то шуршит, " +
			"но он говорит, что это письма. Ночью дверь открывается тише, чем должна.",
	"canteen": "Пахнет компотом и мокрой тряпкой. Поля держит котёл, ключи и всех, кто " +
			"тянется к хлебу. Между столами ходит один и тот же человек и ничего не ест.",
	"club": "Сцена, пыль, запах краски. На доске фотографии отряда за прошлые годы. " +
			"Кто-то перекалывал снимки: дырки от кнопок не совпадают с углами.",
	"medpoint": "Доктор Носатов ведёт журнал аккуратно и пишет туда больше, чем было на " +
			"самом деле. В изоляторе койка застелена так, будто на ней никто не спал.",
	"staffhouse": "Здесь живут вожатые и начальник лагеря. Запирают то, о чём не говорят " +
			"на линейке, и ключ от кабинета — не тот, что висит на гвозде.",
	"seni": "Сени холодные, дверь в горницу настежь. Поленница сложена заново, хотя топить тут нечем.",
	"candle": "Горница: стол, керосинка, тетрадь. Кровать заправлена так, будто её заправляет кто-то другой.",
	"nursery": "Детская: четыре койки, стол для белья, на стенах выцветшие рисунки. Одеяла без пыли.",
	"cellar": "Подвал: полки, банки, бочка. Дверь в дальний угол забита с той стороны — гвозди загнуты внутрь.",
	"attic": "Чердак: хлам под крышей, слуховое окно в звёздах. У окна кто-то стоит спиной.",
	"shed": "Завхоз помнит, что выдал, и не помнит, что взял. Поленница сложена дважды за " +
			"лето, а в углу за полками что-то накрыто брезентом.",
}

## Where the notebook was left open.
static var last_kind := "dorm"
static var last_index := 0


static func kinds() -> Array:
	return Rooms.LAYOUTS.keys()


static func rooms_of(kind: String) -> Array:
	return Rooms.TITLES.get(kind, [String(Rooms.LAYOUTS.get(kind, {}).get("name", kind))])


## How many rooms of this kind the camp holds: the house itself and every
## extra plan the room builder adds (scripts/rooms.gd, EXTRAS).
static func count(kind: String) -> int:
	return 1 + (Rooms.EXTRAS.get(kind, []) as Array).size()


## A builder is borrowed from the rooms themselves, so the sheet is drawn from the
## very same furniture and the very same places to search that stand behind the
## door — nothing here decides what is in a room.
static var _builder: RefCounted = null


static func builder() -> RefCounted:
	if _builder == null:
		_builder = Rooms.new()
	return _builder


## One sheet: the walls, the door, the windows, the furniture (as the boxes it
## takes on the floor) and the spot where Valerka stands to search each piece.
static func sheet(kind: String, index := 0) -> Dictionary:
	var spec: Dictionary = Rooms.LAYOUTS.get(kind, Rooms.LAYOUTS["dorm"])
	var size: Vector2 = spec["size"]
	var w := int(round(size.x))
	var h := int(round(size.y))
	var cells: Array = []
	var used: Array = []
	for y in h:
		var row := ""
		var line: Array = []
		for x in w:
			row += "#" if x == 0 or y == 0 or x == w - 1 or y == h - 1 else "."
			line.append(x == 0 or y == 0 or x == w - 1 or y == h - 1)
		cells.append(row)
		used.append(line)
	cells[h - 1] = _put(cells[h - 1], int(w * 0.5), "+")        # the door, in the middle
	for i: int in (spec.get("windows", []) as Array):
		var share := 0.24 + 0.26 * float(int(i) / 2)
		if int(i) % 2 == 0:
			cells[0] = _put(cells[0], clampi(int(w * share), 1, w - 2), "=")
		else:
			var row: int = clampi(int(h * share), 1, h - 2)
			cells[row] = _put(cells[row], 0, "=")
	var pieces: Array = builder().placed(kind, index)
	for piece: Dictionary in pieces:
		var box: Rect2 = piece["box"]
		var letter := letter_of(String(piece["name"]))
		for y in range(clampi(int(floor(box.position.y)), 1, h - 2),
				clampi(int(ceil(box.end.y)) - 1, 1, h - 2) + 1):
			for x in range(clampi(int(floor(box.position.x)), 1, w - 2),
					clampi(int(ceil(box.end.x)) - 1, 1, w - 2) + 1):
				cells[y] = _put(cells[y], x, letter)
				used[y][x] = true
	var spots: Array = builder().spots_of(kind, index)
	for spot: Dictionary in spots:
		var cell: Vector2i = _free_beside(used, spot["box"] as Rect2, w, h)
		if cell.x >= 0:
			cells[cell.y] = _put(cells[cell.y], cell.x, "?")
			used[cell.y][cell.x] = true
	var names := rooms_of(kind)
	return {
		"kind": kind, "index": index,
		"name": String(names[index % names.size()]),
		"sub": "%s · план %d из %d" % [_floor_word(String(spec.get("floor", "boards"))),
				index + 1, names.size()],
		"grid": cells,
		"note": String(NOTES.get(kind, "")),
		"spots": _spot_labels(spots),
	}


## The nearest square beside a piece where Valerka could stand to search it.
static func _free_beside(used: Array, box: Rect2, w: int, h: int) -> Vector2i:
	var middle := Vector2i(clampi(int(floor(box.get_center().x)), 1, w - 2),
			clampi(int(floor(box.get_center().y)), 1, h - 2))
	for ring in 4:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var x := middle.x + dx
				var y := middle.y + dy
				if x < 1 or y < 1 or x > w - 2 or y > h - 2:
					continue
				if not bool((used[y] as Array)[x]):
					return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _spot_labels(spots: Array) -> Array:
	var out: Array = []
	for spot: Dictionary in spots:
		out.append(String(spot["label"]))
	return out


static func _floor_word(floor: String) -> String:
	return "плитка" if floor == "tiles" else "доски"


static func letter_of(prop: String) -> String:
	return String(LETTERS.get(prop, "."))


## The letters actually on the sheet, in a reading order.
static func legend_of(grid: Array) -> Array:
	var used := ""
	for row: String in grid:
		for i in row.length():
			var c := row[i]
			if c != " " and not used.contains(c):
				used += c
	var out: Array = []
	for key: String in ["#", "+", "=", "?", "K", "J", "N", "W", "T", "S", "C", "P", "O", "M",
			"L", "R", "D", "B", "U", "Y", "G"]:
		if used.contains(key) and LEGEND.has(key):
			out.append([key, LEGEND[key]])
	return out


static func is_rect(grid: Array) -> bool:
	if grid.is_empty():
		return false
	var w: int = String(grid[0]).length()
	for row: String in grid:
		if row.length() != w:
			return false
	return true


static func _put(row: String, x: int, c: String) -> String:
	if x < 0 or x >= row.length():
		return row
	return row.substr(0, x) + c + row.substr(x + 1)
