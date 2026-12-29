extends RefCounted
## A battery of checks that runs in the real game, headless, in a few seconds:
##
##     godot --headless --path burevestnik -- --selftest
##
## It walks the camp the way a player would — every conversation, every clue,
## every room, every tab of the diary, two days of the first act, a save and a
## load — and prints one line per check. Nothing here changes the game: the
## checks only look. Exit code is 1 if anything failed.

const Act1 := preload("res://scripts/act1.gd")
const Act1Scenes := preload("res://scripts/act1_scenes.gd")
const Act2 := preload("res://scripts/act2.gd")
const Act2Scenes := preload("res://scripts/act2_scenes.gd")
const CastTalks := preload("res://scripts/cast_talks.gd")
const Story := preload("res://scripts/story.gd")
const Settings := preload("res://scripts/settings.gd")
const Saves := preload("res://scripts/saves.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Quiet := preload("res://scripts/quiet.gd")
const Plans := preload("res://scripts/plans.gd")
const Documents := preload("res://scripts/documents.gd")
const MapView := preload("res://scripts/map_view.gd")
const Sound := preload("res://scripts/sound.gd")

const MOODS := ["base", "smile", "worry", "blink", "talk"]

var world: Node
var fails: Array = []
var checks := 0


func run(camp: Node) -> void:
	world = camp
	print("selftest: begin")
	print("selftest: cast")
	_check_cast()
	print("selftest: portraits")
	_check_portraits()
	print("selftest: talks")
	_check_talks()
	print("selftest: clues")
	_check_clues()
	print("selftest: journal")
	_check_journal()
	print("selftest: rooms")
	_check_rooms()
	_check_doors()
	print("selftest: plans")
	_check_plans()
	print("selftest: map")
	_check_map()
	print("selftest: scenes")
	_check_scenes()
	print("selftest: act")
	_check_act()
	_check_act2()
	print("selftest: house clues")
	_check_house_clues()
	print("selftest: balance")
	_check_balance()
	print("selftest: house sound")
	_check_house_sound()
	print("selftest: music")
	_check_music()
	print("selftest: voices")
	_check_voices()
	print("selftest: endings")
	_check_endings()
	print("selftest: quiet and the keeper")
	_check_quiet_keeper()
	print("selftest: save")
	_check_save()
	print("selftest: shifts")
	_check_shifts()
	print("selftest: menu")
	_check_menu()
	print("selftest: text")
	_check_text()
	print("selftest: %d checks, %d failed" % [checks, fails.size()])
	for f: String in fails:
		print("  FAIL ", f)
	if fails.is_empty():
		print("selftest: OK")


func ok(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		fails.append(what)


# --------------------------------------------------------------- the cast ----

func _check_cast() -> void:
	var npcs: Array = world._npcs
	ok(npcs.size() >= 30, "cast: only %d people in the camp" % npcs.size())
	var seen := {}
	for npc: Dictionary in npcs:
		var id: String = String(npc["id"])
		ok(not seen.has(id), "cast: %s appears twice" % id)
		seen[id] = true
		ok(String(npc["node"].title) != "", "cast: %s has no name" % id)
		ok(npc.get("node", null) != null, "cast: %s has no node" % id)
		ok((npc.get("route", []) as Array).size() > 0, "cast: %s has no route" % id)
		var node: Node2D = npc["node"]
		ok(float(node.height) > 40.0 and float(node.height) < 100.0,
				"cast: %s stands %.0f px tall" % [id, node.height])
	for area: Dictionary in world.layout["areas"]:
		ok(String(area.get("name", "")) != "", "map: an area without a name")


func _check_portraits() -> void:
	var book: Dictionary = world._hud._portraits
	ok(book.size() >= 30, "portraits: only %d busts" % book.size())
	for id: String in book:
		var entry: Dictionary = book[id]
		var layers: Array = entry.get("layers", [])
		ok(layers.has("base"), "portraits: %s has no base layer" % id)
		for layer: String in layers:
			var path := "res://assets/sprites/portraits/%s/%s.png" % [id, layer]
			ok(ResourceLoader.exists(path), "portraits: %s is missing" % path)


func _check_talks() -> void:
	var names := {}
	var have: Dictionary = world._hud._portraits
	for npc: Dictionary in world._npcs:
		var id: String = String(npc["id"])
		names[id] = String(npc["node"].title)
		var lines: Array = _talk_lines(id)
		ok(lines.size() > 0, "talks: %s says nothing" % id)
		for line: Array in lines:
			_ok_line(line, "talks: " + id)
			ok(have.has(String(line[0])), "talks: %s speaks for %s, who has no bust" % [id, line[0]])
			ok(String(line[1]) != "", "talks: %s has an empty name" % id)
	# every speaker in the generated table must exist in the camp
	for id: String in CastTalks.TALKS:
		ok(names.has(id), "talks: %s is in the table but not in the camp" % id)
	# a second conversation is different from the first
	for id: String in CastTalks.TALKS:
		var sets: Array = CastTalks.TALKS[id]
		if sets.size() > 1:
			ok(str(sets[0]) != str(sets[1]), "talks: %s repeats himself" % id)


func _talk_lines(id: String) -> Array:
	var lines: Array = world._story.special_talk(id, int(world._day.day))
	if not lines.is_empty():
		return lines
	var sets: Array = world.TALKS.get(id, CastTalks.TALKS.get(id, []))
	if sets.is_empty():
		return []
	@warning_ignore("integer_division")
	return sets[0]


func _ok_line(line: Array, where: String) -> void:
	ok(line.size() == 4, "%s: a line of %d fields" % [where, line.size()])
	if line.size() < 4:
		return
	for i in 4:
		ok(line[i] != null, "%s: field %d is null" % [where, i])
	ok(String(line[2]).strip_edges() != "", "%s: an empty line" % where)
	ok(MOODS.has(String(line[3])), "%s: unknown mood '%s'" % [where, line[3]])
	# голос говорящего: у Смотрительницы свой тембр, у прочих id обязан быть в банке
	# (пустой id — только Голос/письмо, «voice» — Голос до того, как у него появилось имя)
	if String(line[1]) == "Смотрительница":
		ok(String(line[0]) == "smotr", "%s: the Keeper speaks as '%s'" % [where, String(line[0])])
	elif String(line[0]) != "" and String(line[0]) != "voice":
		ok(Sound.VOICE_IDS.has(String(line[0])), "%s: speaker '%s' has no voice" % [where, String(line[0])])


# ---------------------------------------------------------------- clues ------

func _check_clues() -> void:
	var story: RefCounted = world._story
	for id: String in Story.CLUES:
		ok(world._spots.has(id), "clues: %s has no spot on the map" % id)
		for night: bool in [false, true]:
			var lines: Array = story.clue_lines(id, night)
			ok(lines.size() > 0, "clues: %s says nothing (night %s)" % [id, night])
			for line: Array in lines:
				_ok_line(line, "clues: " + id)


# ------------------------------------------------- улики дома за рекой -------

## Каждая улика дома лежит в вещи, которая в комнате действительно стоит, и
## каждый вывод из неё достижим. Плюс два документа — страницами.
func _check_house_clues() -> void:
	var rooms: RefCounted = world._rooms
	var act: RefCounted = world._act2
	var all: Dictionary = Story.all_clues()
	ok(Story.CLUES_HOUSE.size() == 10, "act2 clues: %d of them, not ten" % Story.CLUES_HOUSE.size())
	ok(Story.clue_total(2) == 10, "act2 clues: the counter says %d" % Story.clue_total(2))
	for id: String in Story.CLUES_HOUSE:
		var data: Dictionary = Story.CLUES_HOUSE[id]
		ok(not Story.CLUES.has(id), "act2 clues: %s is an act-1 clue too" % id)
		ok(String(data.get("title", "")) != "", "act2 clues: %s has no title" % id)
		ok(String(data.get("note", "")) != "", "act2 clues: %s has no note" % id)
		ok(String(data.get("hint", "")) != "", "act2 clues: %s has no hint" % id)
		var lines: Array = world._story.clue_lines(id, true)
		ok(lines.size() > 0, "act2 clues: %s says nothing" % id)
		for line: Array in lines:
			_ok_line(line, "act2 clues: " + id)
		if data.has("doc"):
			var doc := String(data["doc"])
			ok(Documents.has(doc), "act2 clues: %s wants an unknown document %s" % [id, doc])
			ok(Documents.page_count(doc) >= 2, "act2 documents: %s has %d pages" % [doc,
					Documents.page_count(doc)])
			for page in Documents.pages(doc):
				ok((page as Array).size() >= 2, "act2 documents: a page of %s is empty" % doc)
				for line in (page as Array):
					ok(str(line).strip_edges() != "" or str(line) == "",
						"act2 documents: %s has a broken line" % doc)
		if data.has("at"):
			# уличная улика: у неё есть точка на карте и свободная плитка рядом
			ok(world._spots.has(id), "act2 clues: %s has no spot in the yard" % id)
			ok(world._spot_at.has(id), "act2 clues: %s has no place in the world" % id)
			continue
		var kind := String(data.get("room", ""))
		ok(Rooms.LAYOUTS.has(kind), "act2 clues: %s lives in an unknown room '%s'" % [id, kind])
		var lying := 0
		for spot: Dictionary in rooms.spots_of(kind, 0):
			if String(spot.get("clue", "")) != id:
				continue
			lying += 1
			ok(String(spot["label"]) == String(data["spot"]),
					"act2 clues: %s is on '%s', the list says '%s'" % [id, spot["label"],
							String(data["spot"])])
			ok(not (spot["box"] as Rect2).size.is_zero_approx(),
					"act2 clues: %s lies on a piece with no box" % id)
		ok(lying == 1, "act2 clues: %s lies in %d pieces of %s" % [id, lying, kind])
	# ни одна вещь не держит две улики
	for kind: String in Rooms.HOUSE:
		var used := {}
		for spot: Dictionary in rooms.spots_of(kind, 0):
			var cid := String(spot.get("clue", ""))
			if cid == "":
				continue
			ok(not used.has(cid), "act2 clues: %s keeps %s twice" % [kind, cid])
			used[cid] = true
	# цепочка выводов: все ссылки на месте
	var ids := {}
	for t: Dictionary in Act2.THOUGHTS:
		ok(not ids.has(String(t["id"])), "act2 thoughts: %s twice" % String(t["id"]))
		ids[String(t["id"])] = true
	for t: Dictionary in Act2.THOUGHTS:
		for cid: String in (t["needs"] as Dictionary).get("clues", []):
			ok(all.has(cid), "act2 thoughts: %s needs an unknown clue %s" % [String(t["id"]), cid])
		for other: String in (t["needs"] as Dictionary).get("thoughts", []):
			ok(ids.has(other), "act2 thoughts: %s needs an unknown thought %s" % [String(t["id"]), other])
			ok(other != String(t["id"]), "act2 thoughts: %s needs itself" % other)
	# всё собрано — все четыре вывода и все три конца должны открыться
	var story: RefCounted = Story.new()
	story.found = all.keys()
	story.flags = {}
	var wrote := 0
	for round in 4:
		for card: Dictionary in act.all_thoughts(story):
			if card["ready"] and not story.flags.has(String(card["id"])):
				story.flags[String(card["id"])] = 3
				wrote += 1
	ok(wrote == Act2.THOUGHTS.size(), "act2 thoughts: only %d of %d can be written with everything found"
			% [wrote, Act2.THOUGHTS.size()])
	for id: String in Act2.ENDINGS:
		ok(act.ending_open(story, id), "act2 endings: %s stays shut with everything found" % id)
		ok(act.ending_blocked(story, id) == "", "act2 endings: %s still says it is blocked" % id)


# --------------------------------------------------------------- diary -------

func _check_journal() -> void:
	var hud: Node = world._hud
	hud.act = world._act1
	for tab in 8:
		world._toggle_journal()
		ok(hud.journal_open(), "journal: will not open")
		hud.journal_turn(tab - hud._journal.tab)
		ok(hud._journal.tab == tab, "journal: tab %d did not open" % tab)
		ok(hud._journal._body.get_child_count() > 0, "journal: tab %d is empty" % tab)
		world._toggle_journal()
		ok(not hud.journal_open(), "journal: will not close")


# ---------------------------------------------------------------- rooms ------

func _check_rooms() -> void:
	var rooms: RefCounted = world._rooms
	for kind: String in rooms.kinds():
		for index in rooms.plans(kind):
			var room: Dictionary = rooms.room(kind, index)
			if OS.get_cmdline_user_args().has("--roomdebug"):
				var want: Array = (Rooms.LAYOUTS[kind]["props"] as Array).map(func(p): return String(p[0]))
				var have: Array = (room["props"] as Array).map(func(p): return String(p["name"]))
				var lost: Array = []
				for i in want.size():
					if not String(want[i]) in have:
						lost.append("%s@%.2f,%.2f" % [want[i],
								float((Rooms.LAYOUTS[kind]["props"][i] as Array)[1]),
								float((Rooms.LAYOUTS[kind]["props"][i] as Array)[2])])
				print("roomdebug %s#%d size %s placed %d/%d lost %s" % [kind, index,
						str(Rooms.LAYOUTS[kind]["size"]), have.size(), want.size(), str(lost)])
				var ats: Array = (room["props"] as Array).map(func(p): return "%s@%.1f,%.1f" % [
						String(p["name"]), (p["at"] as Vector2).x, (p["at"] as Vector2).y])
				print("   standing ", str(ats))
			ok(room.get("node", null) != null, "rooms: %s#%d has no node" % [kind, index])
			ok(room.get("grid", null) != null, "rooms: %s#%d has no grid" % [kind, index])
			var spawn: Vector2 = room["spawn"]
			ok(room["grid"].is_free(spawn), "rooms: %s#%d spawns into a wall" % [kind, index])
			ok((room["bounds"] as Rect2).size.x > 100.0, "rooms: %s#%d is tiny" % [kind, index])
			# Valerka can reach into a piece only when he stands at it: at the
			# nearest free tile there is something to search, two tiles away there
			# is nothing — that is the bug where empty air could be searched
			for spot: Dictionary in room["spots"]:
				var near: Vector2 = spot["near"]
				ok(world._spot_gap(spot, near) < world.SPOT_REACH,
						"rooms: %s#%d cannot reach %s from the side" % [kind, index,
								spot["label"]])
				var away: Vector2 = near + Vector2(2.0, 2.0)
				ok(world._spot_gap(spot, away) >= world.SPOT_REACH,
						"rooms: %s#%d searches %s from two tiles off" % [kind, index,
								spot["label"]])
				ok((spot["at"] as Vector2).distance_to(spot["box"].get_center() as Vector2) < 1.0,
						"rooms: %s#%d puts the label of %s away from it" % [kind, index,
								spot["label"]])


## The sheets in the notebook and the rooms built from them.
func _check_plans() -> void:
	for kind: String in Plans.kinds():
		var spec: Dictionary = Rooms.LAYOUTS[kind]
		ok(Rooms.TITLES.has(kind), "plans: %s has no name for the book" % kind)
		ok(String(Plans.NOTES.get(kind, "")) != "", "plans: %s has no note" % kind)
		ok((Rooms.TITLES[kind] as Array).size() >= 1,
				"plans: %s has no names for the book" % kind)
		ok(Plans.count(kind) == 1 + (Rooms.EXTRAS.get(kind, []) as Array).size(),
				"plans: %s counts its plans differently than the rooms do" % kind)
		ok(world._rooms.plans(kind) == Plans.count(kind),
				"plans: %s is built %d times but drawn %d times" % [kind,
						world._rooms.plans(kind), Plans.count(kind)])
		for index in Plans.count(kind):
			var sheet: Dictionary = Plans.sheet(kind, index)
			var grid: Array = sheet["grid"]
			ok(Plans.is_rect(grid), "plans: %s#%d is not a rectangle" % [kind, index])
			ok(String(sheet["name"]) != "", "plans: %s#%d has no name" % [kind, index])
			ok(grid.size() >= 5 and String(grid[0]).length() >= 5,
					"plans: %s#%d is the size of a stamp" % [kind, index])
			var text := ""
			for row: String in grid:
				text += row
			ok(text.count("+") >= 1, "plans: %s#%d has no door" % [kind, index])
			ok(text.count("=") >= 1, "plans: %s#%d has no window" % [kind, index])
			ok(text.count("?") >= 1, "plans: %s#%d has nothing to search" % [kind, index])
			ok(text.count("?") <= (sheet["spots"] as Array).size(),
					"plans: %s#%d marks %d places but names %d" % [kind, index, text.count("?"),
							(sheet["spots"] as Array).size()])
			for pair: Array in Plans.legend_of(grid):
				ok(String(pair[1]) != "", "plans: %s#%d has a letter with no meaning" % [kind, index])
			# the furniture: inside the walls, out of the doorway, out of each other
			var room_size: Vector2 = spec["size"]
			var door_at := Vector2(room_size.x * 0.5, room_size.y - 1.4)
			var pieces: Array = Plans.builder().placed(kind, index)
			ok(pieces.size() >= 5, "rooms: %s#%d has almost no furniture" % [kind, index])
			# the plan says what stands in the room — and all of it stands
			var promised: int = (spec["props"] as Array).size()
			var extra: Array = Rooms.EXTRAS.get(kind, [])
			if not extra.is_empty():
				promised += (extra[index % extra.size()] as Array).size()
			ok(pieces.size() == promised, "rooms: %s#%d stands %d pieces of %d" % [kind, index,
					pieces.size(), promised])
			for i in pieces.size():
				var one: Dictionary = pieces[i]
				var box: Rect2 = one["box"]
				ok(box.position.x >= 0.1 and box.position.y >= 0.1
						and box.end.x <= room_size.x - 0.1 and box.end.y <= room_size.y - 0.1,
						"rooms: %s#%d puts %s into a wall" % [kind, index, one["name"]])
				ok((one["at"] as Vector2).distance_to(door_at) >= 2.0,
						"rooms: %s#%d blocks the door with %s" % [kind, index, one["name"]])
				# the stage is painted, not stood on: nothing may be placed inside
				# its footprint, or the piece hangs behind the curtain in mid-air
				for area: Vector4 in (spec.get("reserved", []) as Array):
					if (spec.get("reserved_except", []) as Array).has(String(one["name"])):
						continue
					var spot := Rect2(area.x, area.y, area.z - area.x, area.w - area.y)
					ok(not spot.intersects(box), "rooms: %s#%d puts %s into the stage"
							% [kind, index, one["name"]])
				for j in pieces.size():
					if j > i:
						ok(not (pieces[j]["box"] as Rect2).intersects(box),
								"rooms: %s#%d draws %s into %s" % [kind, index, one["name"],
										pieces[j]["name"]])
						# what is painted must not climb onto its neighbour: the box of
						# the painting, with the empty margins cut away
						var mine: Rect2 = one["painted"]
						var theirs: Rect2 = pieces[j]["painted"]
						var cut: Rect2 = mine.intersection(theirs)
						var area: float = maxf(0.0, cut.size.x) * maxf(0.0, cut.size.y)
						var small: float = minf(mine.size.x * mine.size.y, theirs.size.x * theirs.size.y)
						ok(area <= 0.015 * small,
								"rooms: %s#%d paints %s onto %s (%.0f px)" % [kind, index,
										one["name"], pieces[j]["name"], area])
			# every place to search belongs to a piece that really stands there
			var spots: Array = Plans.builder().spots_of(kind, index)
			ok(spots.size() >= 2, "rooms: %s#%d has almost nothing to search" % [kind, index])
			for spot: Dictionary in spots:
				var stands := false
				for one: Dictionary in pieces:
					if String(one["name"]) == String(spot["prop"]) \
							and (one["at"] as Vector2) == (spot["at"] as Vector2):
						stands = true
				ok(stands, "rooms: %s#%d searches %s, which stands nowhere" % [kind, index,
						spot["label"]])
				ok((spot["box"] as Rect2).size.x > 0.0,
						"rooms: %s#%d has %s without a box" % [kind, index, spot["label"]])
			# what stands in the room must be on the sheet, and reachable
			var room: Dictionary = world._rooms.room(kind, index)
			ok((room["props"] as Array).size() == pieces.size(),
					"plans: %s#%d draws %d pieces but builds %d" % [kind, index, pieces.size(),
							(room["props"] as Array).size()])
			ok((room["spots"] as Array).size() == spots.size(),
					"plans: %s#%d draws %d places but builds %d" % [kind, index, spots.size(),
							(room["spots"] as Array).size()])
			for spot: Dictionary in room["spots"]:
				var cell := Vector2i(int(floor((spot["at"] as Vector2).x - room["origin"].x)),
						int(floor((spot["at"] as Vector2).y - room["origin"].y)))
				ok(cell.x >= 0 and cell.y >= 0 and cell.x < int(room_size.x) and cell.y < int(room_size.y),
						"plans: %s#%d puts a place to search outside the walls" % [kind, index])
				ok((room["grid"] as RefCounted).path(room["spawn"], spot["near"]).size() > 0,
						"rooms: %s#%d cannot walk up to %s" % [kind, index, spot["label"]])
				ok((spot["near"] as Vector2).distance_to(spot["at"] as Vector2) < 1.7,
						"rooms: %s#%d must walk far to reach %s" % [kind, index, spot["label"]])
	for prop: String in Plans.LETTERS:
		ok(String(Plans.LETTERS[prop]) != "", "plans: %s has no letter" % prop)
		ok(Plans.LEGEND.has(String(Plans.LETTERS[prop])), "plans: %s has a letter that is not in the legend" % prop)


## The drawn map: the sheet has roofs, woods, water and ground to draw.
func _check_map() -> void:
	var sheet: Dictionary = world._map_sheet
	ok(not sheet.is_empty(), "map: the sheet was never prepared")
	var bounds: Rect2 = sheet.get("bounds", Rect2())
	ok(bounds.size.x > 1000.0 and bounds.size.y > 1000.0, "map: the sheet is the size of a stamp")
	ok((sheet.get("roofs", []) as Array).size() >= 10, "map: no roofs to draw")
	ok((sheet.get("woods", []) as Array).size() > 500, "map: no woods to draw")
	ok((sheet.get("river", PackedVector2Array()) as PackedVector2Array).size() >= 2, "map: no river")
	ok(float(sheet.get("river_half", 0.0)) > 0.0, "map: the river has no width")
	for key: String in ["square", "court", "field"]:
		ok((sheet.get("ground", {}) as Dictionary).has(key), "map: no %s on the ground" % key)
	for roof: Dictionary in sheet.get("roofs", []):
		ok((roof["q"] as PackedVector2Array).size() == 4, "map: a roof has %d corners" % (roof["q"] as PackedVector2Array).size())
		ok(String(roof["kind"]) != "", "map: a roof has no kind")
		break
	var flat := MapView.prepare(world.layout)
	ok((flat.get("roofs", []) as Array).size() == (sheet.get("roofs", []) as Array).size(),
			"map: preparing the sheet twice gives two different camps")


# --------------------------------------------------------------- doors ------

func _check_doors() -> void:
	var doors: Array = world._door_spots
	ok(doors.size() > 0, "doors: the camp has no doors at all")
	var grid: RefCounted = world._camp_grid
	var kinds := {}
	for door: Dictionary in doors:
		var room: String = String(door["room"])
		kinds[room] = true
		var tile: Vector2 = door["at"]
		ok(grid.is_free(tile, 0.16), "doors: the %s doorstep is in a wall" % room)
		ok(String(door["name"]) != "", "doors: the %s door has no name" % room)
	for kind: String in world._rooms.kinds():
		if kind == "shed" or kind in Rooms.HOUSE:
			continue                      # the shed stands open; the house is entered in act two
		ok(kinds.has(kind), "doors: %s has no door to walk into" % kind)
	ok(grid.is_free(world._bed, 0.16), "bed: the bed stands in a wall")
	for pair: Array in [["fires", world._fire_spots()], ["rivers", world._river_spots()],
			["horns", world._horn_spots()]]:
		ok((pair[1] as Array).size() > 0, "sound: no %s to stand at" % pair[0])


# --------------------------------------------------------------- balance -----

## Баланс поиска: каждая улика дома — в двух-семи шагах от входа в комнату, за
## ней не надо обшаривать комнату целиком. Числа — из `--balance`.
func _check_balance() -> void:
	var rooms: RefCounted = world._rooms
	var total := 0.0
	for kind: String in Rooms.HOUSE:
		var room: Dictionary = rooms.room(kind, 0)
		var spawn: Vector2 = room["spawn"]
		var grid = room["grid"]
		var n := 0
		for spot: Dictionary in room["spots"]:
			var cid := String(spot.get("clue", ""))
			if cid == "":
				continue
			n += 1
			var near: Vector2 = spot["near"]
			var steps: PackedVector2Array = grid.path(spawn, near)
			ok(steps.size() > 0, "balance: %s cannot be reached from the door of %s" % [cid, kind])
			var walk := spawn.distance_to(near)
			if steps.size() >= 1:
				walk = spawn.distance_to(steps[0]) + near.distance_to(steps[steps.size() - 1])
				for i in range(1, steps.size()):
					walk += steps[i - 1].distance_to(steps[i])
			ok(walk < 12.0, "balance: %s is %.1f tiles from the door of %s" % [cid, walk, kind])
			total += walk
		ok(n > 0, "balance: nothing to find in %s" % kind)
	ok(total < 60.0, "balance: %.1f tiles of walking for five rooms" % total)
	# уличные улики — рядом с крыльцом, а не на другом конце двора
	var story: RefCounted = world._story
	var saved: Dictionary = story.flags.duplicate()
	story.flags["act2"] = 2
	story.flags.erase("morning_done")
	world._place_endings()
	var door: Vector2 = world._house_door
	ok(door != Vector2.ZERO, "balance: there is no door into the house")
	for id: String in Story.CLUES_HOUSE:
		if not Story.CLUES_HOUSE[id].has("at"):
			continue
		ok(world._spots.has(id), "balance: %s has no place in the yard" % id)
		if not world._spots.has(id) or door == Vector2.ZERO:
			continue
		var at: Vector2 = world._spots[id]
		var d: float = at.distance_to(door)
		ok(d < 24.0, "balance: %s is %.1f tiles from the porch" % [id, d])
	story.flags = saved
	world._place_endings()


# ----------------------------------------------------------------- sound -----

## У дома за рекой свой голос: пустая комната, чердак под ветром, свеча.
func _check_music() -> void:
	for name: String in ["music_day", "music_fire", "music_night", "music_house", "music_dawn"]:
		ok(ResourceLoader.exists("res://assets/sound/%s.wav" % name), "music: %s.wav is missing" % name)
	var snd: Node = world._sound
	ok(snd != null, "music: the camp has no sound at all")
	if snd == null:
		return
	var players: Dictionary = snd.get("_music")
	for zone: String in ["day", "fire", "night", "house", "dawn", "menu"]:
		var p = players.get(zone)
		ok(p != null, "music: no %s player" % zone)
		ok(p != null and p.stream != null, "music: %s is silent" % zone)
	# без зоны молчит всё
	snd.music("")
	var want: Dictionary = snd.get("_music_want")
	for zone: String in ["day", "fire", "night", "house", "dawn", "menu"]:
		ok(float(want[zone]) <= -79.0, "music: %s sounds with no zone" % zone)
	# каждая зона включает только свою тему
	for zone: String in ["day", "fire", "night", "house", "dawn", "menu"]:
		snd.music(zone)
		want = snd.get("_music_want")
		ok(float(want[zone]) > -79.0, "music: %s never plays" % zone)
		var ranges := {"day": [-42.0, -34.0], "fire": [-40.0, -31.0], "night": [-38.0, -30.0],
				"house": [-35.0, -27.0], "dawn": [-36.0, -27.0], "menu": [-39.0, -31.0]}
		var bounds: Array = ranges[zone]
		ok(float(want[zone]) >= float(bounds[0]) and float(want[zone]) <= float(bounds[1]),
				"music: %s level %.1f is out of its range" % [zone, float(want[zone])])
		var others := 0
		for other: String in ["day", "fire", "night", "house", "dawn", "menu"]:
			if other != zone and float(want[other]) > -79.0:
				others += 1
		ok(others == 0, "music: %s drags %d other zones along" % [zone, others])
	# duck под разговором заметно тише той же зоны без него
	snd.music("night")
	var plain: float = float((snd.get("_music_want") as Dictionary)["night"])
	snd.music("night", 0.0, -12.0)
	var ducked: float = float((snd.get("_music_want") as Dictionary)["night"])
	ok(ducked < plain - 11.0 and ducked > plain - 13.0,
		"music: duck does not duck (%.1f -> %.1f)" % [plain, ducked])
	snd.music("")


func _check_voices() -> void:
	var snd: Node = world._sound
	ok(snd != null, "voices: the camp has no sound at all")
	if snd == null:
		return
	var voices: Dictionary = snd.get("_voices")
	var voices_long: Dictionary = snd.get("_voices_long")
	ok(voices.size() >= 38, "voices: only %d speakers loaded" % voices.size())
	for id: String in ["valerka", "igor", "veronika", "lyovka", "nastya", "nosatov", "serp",
			"smotr", "golos", "other"]:
		ok(voices.has(id) and voices_long.has(id), "voices: %s has no sample" % id)
	ok(not voices.has("tihiy") and not voices_long.has("tihiy"), "voices: Tihiy found his voice")
	for id: String in voices:
		ok(voices_long.has(String(id)), "voices: %s has no long variant" % id)
	for id: String in ["voice_golos", "voice_smotr", "voice_valerka_long"]:
		ok(ResourceLoader.exists("res://assets/sound/%s.wav" % id), "voices: %s.wav is missing" % id)


func _check_house_sound() -> void:
	for name: String in ["room", "rafters", "candle", "wind", "rain", "creak", "thunder"]:
		ok(ResourceLoader.exists("res://assets/sound/%s.wav" % name), "sound: %s.wav is missing" % name)
	var snd: Node = world._sound
	ok(snd != null, "sound: the camp has no sound at all")
	if snd == null:
		return
	for part: String in ["_room", "_rafters", "_candle"]:
		var player = snd.get(part)
		ok(player != null, "sound: no %s player" % part)
		ok(player != null and player.stream != null, "sound: %s is silent" % part)
	# на улице дом молчит
	snd.house("")
	var want: Dictionary = snd.get("_house_want")
	ok(float(want["room"]) <= -79.0, "sound: the house sounds outdoors")
	# сени, комната со свечой и детская: комната и свеча, но не чердак
	for kind: String in ["seni", "candle", "nursery"]:
		snd.house(kind)
		want = snd.get("_house_want")
		ok(float(want["room"]) > -79.0, "sound: %s is silent" % kind)
		ok(float(want["candle"]) > -79.0, "sound: no candle in %s" % kind)
		ok(float(want["rafters"]) <= -79.0, "sound: the rafters howl in %s" % kind)
	var loud_room: float = 0.0
	snd.house("candle")
	loud_room = float((snd.get("_house_want") as Dictionary)["room"])
	# чердак: ветер в стропилах и никакой свечи
	snd.house("attic")
	want = snd.get("_house_want")
	ok(float(want["rafters"]) > -79.0, "sound: silence in the attic")
	ok(float(want["candle"]) <= -79.0, "sound: a candle burns on the attic")
	ok(float(want["room"]) > -79.0, "sound: the attic is outside the house")
	# подвал глуше комнаты
	snd.house("cellar")
	ok(float((snd.get("_house_want") as Dictionary)["room"]) < loud_room,
			"sound: the cellar is not duller than the room")
	snd.house("")
	# и голос самого дома — из одного места: tools/sound.py
	ok(Sound.VOL_ROOM > Sound.VOL_CANDLE, "sound: the candle is louder than the room")
	ok(Sound.VOL_RAFTERS > Sound.VOL_CANDLE, "sound: the candle is louder than the rafters")


# --------------------------------------------------------------- scenes ------

func _check_scenes() -> void:
	var known := ["card", "caption", "line", "wait", "fade", "cam", "shake", "bars", "sound",
			"hold", "fade_in", "fade_out", "keep"]
	var all: Dictionary = Act1Scenes.SCENES.duplicate()
	for id: String in Act2Scenes.SCENES:
		all[id] = Act2Scenes.SCENES[id]
	var scene_ids: Array = all.keys()
	ok(scene_ids.size() >= 6, "scenes: only %d of them" % scene_ids.size())
	for id: String in scene_ids:
		var steps: Array = all[id]
		ok(steps.size() >= 3, "scenes: %s is empty" % id)
		var has_picture := false
		var has_camera := false
		for step: Dictionary in steps:
			for key: String in step:
				ok(known.has(key), "scenes: %s has an unknown step '%s'" % [id, key])
			if step.has("cam"):
				has_camera = true
			if step.has("card"):
				var path := "res://assets/sprites/%s" % String(step["card"])
				ok(ResourceLoader.exists(path), "scenes: %s wants %s" % [id, step["card"]])
				has_picture = true
			if step.has("line"):
				_ok_line(step["line"], "scenes: " + id)
				var said: String = String((step["line"] as Array)[2])
				var need := said.length() / 38.0 + 1.2
				ok(float(step.get("hold", 2.8)) >= need, "scenes: %s cuts a line at %.1f s" % [id, need])
			if step.has("caption"):
				var said: String = String(step["caption"])
				var need := said.length() / 34.0 + 1.2
				ok(float(step.get("hold", 2.6)) >= need, "scenes: %s cuts a caption at %.1f s" % [id, need])
			if step.has("shake"):
				var s: Array = step["shake"]
				ok(float(s[0]) <= 4.0, "scenes: %s shakes by %.1f" % [id, s[0]])
		# либо кадр-иллюстрация, либо камера по живому месту, либо сцена играет
		# прямо в комнате, которую игрок видит вокруг себя: пустых сцен нет
		var in_room: bool = (Act2.ROOM_SCENES.values() as Array).has(id)
		ok(has_picture or has_camera or in_room, "scenes: %s shows nothing" % id)


# ----------------------------------------------------------------- act -------

func _check_act() -> void:
	var act: RefCounted = Act1.new()
	var story: RefCounted = world._story
	var saved_found: Array = story.found.duplicate()
	var saved_flags: Dictionary = story.flags.duplicate()
	story.found.clear()
	story.flags.clear()

	# nothing plays on an empty diary, except the arrival
	ok(act.tick(story, 1, 13 * 60, false) == "intro", "act: no arrival scene")
	ok(act.tick(story, 1, 13 * 60, false) == "", "act: the arrival plays twice")
	story.flags["intro_done"] = true
	ok(act.tick(story, 1, 13 * 60, false) == "", "act: a scene without clues")

	# a beat waits for its evidence: with one clue the campfire does not happen
	story.found.append(Story.CLUES.keys()[0])
	ok(act.tick(story, 1, 20 * 60, false) == "", "act: the campfire without clues")

	# with every clue and four written deductions the scenes come in order
	for id: String in Story.CLUES:
		if not id in story.found:
			story.found.append(id)
	ok(act.tick(story, 1, 14 * 60, false) == "canteen", "act: no canteen")
	ok(act.tick(story, 1, 14 * 60, false) == "lineup", "act: no lineup")
	ok(act.tick(story, 1, 14 * 60, false) == "", "act: the lineup plays twice")
	story.flags["think_comments"] = 1
	story.flags["think_cap"] = 1
	story.flags["think_night"] = 1
	story.flags["think_dont_call"] = 1
	ok(act.tick(story, 1, 20 * 60, false) == "fire", "act: no campfire with two deductions")
	ok(act.tick(story, 1, 23 * 60, false) == "", "act: the first night at the wrong hour")
	ok(act.tick(story, 1, 23 * 60, true) == "river", "act: no pier at night")
	ok(act.tick(story, 1, 23 * 60, true) == "night1", "act: no first night")
	ok(act.tick(story, 2, 7 * 60, false) == "dawn", "act: no morning after")
	ok(act.tick(story, 2, 12 * 60, false) == "noon2", "act: no noon at the doctor")
	ok(act.tick(story, 2, 18 * 60, false) == "storm", "act: no storm")
	ok(act.tick(story, 2, 22 * 60, true) == "finale", "act: no finale")
	ok(act.tick(story, 3, 22 * 60, true) == "", "act: the finale plays twice")
	for id: String in ["canteen", "lineup", "fire", "river", "night1", "dawn", "noon2", "storm", "finale"]:
		ok(act.fired.has(id), "act: %s never played" % id)

	# the one-off talks of the second half of the act must all exist
	var turns := [
		[{"storm_done": true}, "igor"],
		[{"noon2_done": true}, "nosatov"],
		[{"think_dont_call": 1}, "nastya"],
		[{"think_quiet": 1}, "lyovka"],
	]
	var reader: RefCounted = Story.new()
	for turn: Array in turns:
		reader.flags = (turn[0] as Dictionary).duplicate()
		var lines: Array = reader.special_talk(String(turn[1]), 2)
		ok(not lines.is_empty(), "act: %s has nothing to say after the act turns" % turn[1])
		for line: Array in lines:
			_ok_line(line, "act: late talk of " + String(turn[1]))

	# the deductions: none is writable without its evidence
	var notes_before: int = story.journal.size()
	for card: Dictionary in act.all_thoughts(story):
		if card["ready"]:
			var t: Dictionary = act.commit(story, String(card["id"]), 2, "07:00")
			ok(not t.is_empty(), "act: %s will not be written" % card["id"])
			ok(not t.get("lines", []).is_empty(), "act: %s has no reply" % card["id"])
			ok(story.flags.has(String(card["id"])), "act: %s was not written to the diary" % card["id"])
			ok(story.journal.size() > notes_before, "act: %s left no note" % card["id"])
			notes_before = story.journal.size()
			for line: Array in t["lines"]:
				_ok_line(line, "act: " + String(card["id"]))
	ok(act.written(story) > 0, "act: nothing could be written at all")
	ok(String(act.hint(story)) != "", "act: the diary has no hint")

	story.found = saved_found
	story.flags = saved_flags


# ------------------------------------------------------------- second act ----

func _check_act2() -> void:
	var act: RefCounted = Act2.new()
	var story: RefCounted = world._story
	var saved_found: Array = story.found.duplicate()
	var saved_flags: Dictionary = story.flags.duplicate()
	story.found.clear()
	story.flags.clear()

	ok(act.thoughts().size() == 4, "act2: not four deductions")
	ok(act.beats().size() == 3, "act2: not three beats")
	ok(Act2.ENDINGS.size() == 3, "act2: not three endings")
	ok(Act2.ROOM_SCENES.size() == 5, "act2: the house is not five rooms")

	# the night does not start until the first chapter is over
	ok(act.tick(story, 2, 23 * 60, true) == "", "act2: the night starts without act one")
	story.flags["act1_done"] = true
	ok(act.tick(story, 2, 20 * 60, true) == "", "act2: the crossing before the hour")
	ok(act.tick(story, 2, 23 * 60, false) == "", "act2: the crossing by day")
	ok(act.tick(story, 2, 23 * 60, true) == "crossing", "act2: no crossing")
	ok(act.tick(story, 2, 23 * 60, true) == "", "act2: the crossing plays twice")

	# the yard comes after the crossing, and the morning only after the whole house
	ok(act.tick(story, 2, 23 * 60, true) == "", "act2: the yard without the crossing")
	story.flags["crossing_done"] = true
	ok(act.tick(story, 2, 23 * 60, true) == "yard", "act2: no yard")
	ok(act.tick(story, 3, 6 * 60, false) == "", "act2: the morning before the house")
	for kind: String in Act2.ROOM_SCENES:
		story.flags["room_" + kind + "_seen"] = true
		if kind != "attic":
			ok(act.tick(story, 3, 6 * 60, false) == "",
					"act2: the morning before the %s" % kind)
	ok(act.tick(story, 3, 6 * 60, true) == "", "act2: the morning while it is still night")
	ok(act.tick(story, 3, 6 * 60, false) == "morning", "act2: no morning")
	ok(act.tick(story, 3, 6 * 60, false) == "", "act2: the morning plays twice")

	# every room of the house has its own scene, and every scene has its room
	for kind: String in Act2.ROOM_SCENES:
		ok(Rooms.LAYOUTS.has(kind), "act2: %s is not a room" % kind)
		var id := String(Act2.ROOM_SCENES[kind])
		ok(Act2Scenes.SCENES.has(id), "act2: %s has no scene" % kind)
		ok(String(Act2.ROOM_NAMES.get(kind, "")) != "", "act2: %s has no name in the diary" % kind)
	for kind: String in Rooms.HOUSE:
		ok(Act2.ROOM_SCENES.has(kind), "act2: the room %s is never entered" % kind)

	# the house is one house: from the hall you can walk into every room
	var seen := {"seni": true}
	var queue: Array = ["seni"]
	while not queue.is_empty():
		var kind: String = queue.pop_front()
		var room: Dictionary = world._rooms.room(kind, 0)
		for door: Dictionary in (room.get("doors", []) as Array):
			var to := String(door["to"])
			ok(Rooms.LAYOUTS.has(to), "act2: the %s leads nowhere" % to)
			if not seen.has(to):
				seen[to] = true
				queue.append(to)
	for kind: String in Rooms.HOUSE:
		ok(seen.has(kind), "act2: %s cannot be reached from the hall" % kind)

	# the way out of a room ends either in the camp or in another room, never in a loop
	for kind: String in Rooms.HOUSE:
		var room: Dictionary = world._rooms.room(kind, 0)
		var to := String(room.get("exit_to", ""))
		ok(to == "" or Rooms.LAYOUTS.has(to), "act2: %s leads out to nowhere" % kind)
		var back := to
		var steps := 0
		while back != "" and steps < 6:
			ok(back != kind, "act2: %s leads out to itself" % kind)
			back = String(world._rooms.room(back, 0).get("exit_to", ""))
			steps += 1
		ok(steps < 6, "act2: the way out of %s loops" % kind)
	ok(String(world._rooms.room("seni", 0).get("exit_to", "")) == "",
			"act2: the hall does not lead outside")

	# every ending has its epilogue and its card
	for id: String in Act2.ENDINGS:
		ok(Act2Scenes.EPILOGUES.has(id), "act2: %s has no epilogue" % id)
		ok(Act2Scenes.SCENES.has(String(Act2Scenes.EPILOGUES[id])), "act2: %s names no scene" % id)
		ok(String(Act2.ENDINGS[id]["title"]) != "", "act2: %s has no title" % id)
		ok(String(Act2.ENDINGS[id]["note"]) != "", "act2: %s leaves no note" % id)
		ok(ResourceLoader.exists("res://assets/sprites/%s" % String(Act2.ENDINGS[id]["card"])),
				"act2: %s wants %s" % [id, Act2.ENDINGS[id]["card"]])

	# the door is always open, the other two need the diary behind them
	ok(act.ending_open(story, "leave"), "act2: the door is locked")
	ok(not act.ending_open(story, "name"), "act2: the window opens without evidence")
	ok(not act.ending_open(story, "burn"), "act2: the canister opens without evidence")
	ok(String(act.ending_blocked(story, "name")) != "", "act2: a locked choice says nothing")
	ok(not act.ending_open(story, "nonsense"), "act2: an ending that does not exist")
	story.found.append("notebook")
	story.found.append("canister")
	story.flags["think_price"] = 3
	ok(act.ending_open(story, "name"), "act2: the window stays shut with the notebook and the price")
	ok(not act.ending_open(story, "burn"), "act2: the canister opens with one deduction")
	story.flags["think_who"] = 3
	story.flags["think_door"] = 3
	ok(act.ending_open(story, "burn"), "act2: the canister stays shut with both deductions")

	# the three things stand in the yard, close to the house across the river
	ok(Act2.ACTIONS.size() == 3, "act2: not three things in the yard")
	for id: String in Act2.ACTIONS:
		var at: Array = Act2.ACTIONS[id]["at"]
		var d: float = Vector2(at[0], at[1]).distance_to(Vector2(-2450.0, 2560.0))
		ok(d < 260.0, "act2: %s is %.0f px from the house" % [id, d])
		ok(String(Act2.ACTIONS[id]["label"]) != "", "act2: %s has no prompt" % id)

	# deductions: four of them, each writable only with its evidence
	story.found.clear()
	story.flags.clear()
	story.flags["act2"] = 2
	var notes_before: int = story.journal.size()
	for card: Dictionary in act.all_thoughts(story):
		if card["ready"]:
			var t: Dictionary = act.commit(story, String(card["id"]), 3, "02:00")
			ok(not t.is_empty(), "act2: %s will not be written" % card["id"])
			ok(not t.get("lines", []).is_empty(), "act2: %s has no reply" % card["id"])
			ok(story.journal.size() > notes_before, "act2: %s left no note" % card["id"])
			notes_before = story.journal.size()
			for line: Array in t["lines"]:
				_ok_line(line, "act2: " + String(card["id"]))
	ok(act.written(story) == 0, "act2: a deduction came for free")
	ok(String(act.hint(story)) != "", "act2: the diary has no hint")

	story.found = saved_found
	story.flags = saved_flags


func written(act: RefCounted, story: RefCounted) -> int:
	return int(act.written(story))


# ------------------------------------------------------------ концовки -------

## Три поступка, три эпилога и четвёртый путь — уехать, ничего не тронув.
func _check_endings() -> void:
	var act: RefCounted = Act2.new()
	# --- каждый эпилог виден: сцена не начинается с чёрного экрана и не кончается им
	for id: String in Act2Scenes.EPILOGUES:
		var scene := String(Act2Scenes.EPILOGUES[id])
		ok(Act2Scenes.SCENES.has(scene), "endings: %s names a scene that does not exist" % id)
		if not Act2Scenes.SCENES.has(scene):
			continue
		var steps: Array = Act2Scenes.SCENES[scene]
		ok(not steps.is_empty(), "endings: %s is empty" % scene)
		var first: Dictionary = steps[0]
		var opens_from_black := false
		if first.has("fade"):
			var f: Array = first["fade"]
			opens_from_black = float(f[0]) >= 0.99 and float(f[1]) <= 0.01
		ok(opens_from_black, "endings: %s starts black and shows nothing" % scene)
		var cards := 0
		for step: Dictionary in steps:
			if step.has("card"):
				cards += 1
				ok(ResourceLoader.exists("res://assets/sprites/%s" % String(step["card"])),
						"endings: %s wants %s" % [scene, step["card"]])
		ok(cards >= 1, "endings: %s shows no picture" % scene)
		# последний шаг не оставляет кадр висеть
		var last: Dictionary = steps[steps.size() - 1]
		ok(last.has("fade"), "endings: %s never closes" % scene)
	# --- с 0.1.3 у второго акта свои карточки (не заимствованные из первого)
	var own := {"leave": "cut/dorm_dawn.jpg", "name": "cut/bed_hand.jpg", "burn": "cut/house_fire.jpg"}
	for id: String in own:
		ok(String(Act2.ENDINGS[id]["card"]) == String(own[id]),
			"endings: %s shows %s, not its own card" % [id, String(Act2.ENDINGS[id]["card"])])
	var borrowed := ["cut/dawn.jpg", "cut/empty_bed.jpg", "cut/house_night.jpg", "cut/camp_gate.jpg"]
	for scene_id: String in Act2Scenes.SCENES:
		for step: Dictionary in Act2Scenes.SCENES[scene_id]:
			if step.has("card"):
				ok(not borrowed.has(String(step["card"])),
					"endings: %s still shows an act-1 card %s" % [scene_id, String(step["card"])])
	var morning_cards := []
	for step: Dictionary in Act2Scenes.SCENES["morning"]:
		if step.has("card"):
			morning_cards.append(String(step["card"]))
	ok(morning_cards.has("cut/yard_dawn.jpg"), "endings: morning has no yard_dawn card")
	var none_cards := []
	for step: Dictionary in Act2Scenes.SCENES["ep_none"]:
		if step.has("card"):
			none_cards.append(String(step["card"]))
	ok(none_cards == ["cut/boat_dawn.jpg", "cut/camp_dawn.jpg"],
		"endings: ep_none cards are %s" % str(none_cards))
	# --- три концовки остаются тремя: четвёртого поступка нет
	ok(Act2.ENDINGS.size() == 3, "endings: %d endings" % Act2.ENDINGS.size())
	ok(not Act2.ENDINGS.has("none"), "endings: walking away became a fourth ending")
	ok(Act2Scenes.EPILOGUES.has("none"), "endings: walking away has no scene")
	# --- четвёртый путь: лодка у мостков
	for key: String in ["at", "label", "title", "note"]:
		ok(Act2.NOBODY.has(key), "endings: the boat has no %s" % key)
	ok(String(Act2.NOBODY["label"]).contains("лодк"), "endings: the boat is not called a boat")
	var boat: Array = Act2.NOBODY["at"]
	var landing := Vector2(-2520.0, 2620.0)          # куда выносит переправа
	ok(Vector2(boat[0], boat[1]).distance_to(landing) < 120.0,
			"endings: the boat is %.0f px from the landing" % Vector2(boat[0], boat[1]).distance_to(landing))
	# --- на рассвете во дворе четыре места: три поступка и лодка
	var story: RefCounted = world._story
	var saved: Dictionary = story.flags.duplicate()
	story.flags.clear()
	story.flags["act2"] = 2
	story.flags["morning_done"] = true
	world._place_endings()
	var spots: Dictionary = world._ending_spots
	ok(spots.size() == 4, "endings: %d things in the yard at dawn" % spots.size())
	for id: String in ["leave", "name", "burn", "none"]:
		ok(spots.has(id), "endings: %s is not in the yard at dawn" % id)
		if not spots.has(id):
			continue
		ok(world.grid.is_free(spots[id], 0.16), "endings: %s stands in a wall" % id)
		# и стоит там, где лежит сама вещь: до неё можно дойти и нажать E
		var at: Array = Act2.NOBODY["at"] if id == "none" else Act2.ACTIONS[id]["at"]
		var want: Vector2 = world.untile(Vector2(at[0], at[1]))
		ok((spots[id] as Vector2).distance_to(want) < 1.7,
				"endings: %s is %.1f tiles from the thing itself" % [id, (spots[id] as Vector2).distance_to(want)])
	# --- и подсказка в дневнике называет четвёртый путь
	for kind: String in Act2.ROOM_SCENES:
		story.flags["room_" + kind + "_seen"] = true
	story.flags["crossing_done"] = true
	story.flags["yard_done"] = true
	story.flags["think_who"] = 3
	story.flags["think_door"] = 3
	ok(String(act.hint(story)).contains("лодк"), "endings: the diary never mentions the boat")
	story.flags = saved
	world._place_endings()


# ------------------------------------------------- Тихий и Смотрительница ----

## Заглушка вместо Валерки: проверкам нужны только его тайл и шаг.
class Walker extends Node2D:
	var tile := Vector2.ZERO
	var walking := false
	var facing := 0

	func is_walking() -> bool:
		return walking


func _check_quiet_keeper() -> void:
	var meta: Dictionary = world.figure_meta
	# --- фигуры: атласы есть, в пяти ракурсах, и в них есть кадры ходьбы
	for cid: String in ["tihiy", "smotr"]:
		ok(meta.has(cid), "quiet: no figure called %s" % cid)
		if not meta.has(cid):
			continue
		var views: Dictionary = meta[cid]["views"]
		for view: String in ["s", "se", "e", "ne", "n"]:
			ok(views.has(view), "quiet: %s has no %s view" % [cid, view])
			if not views.has(view):
				continue
			var atlas := String(views[view]["atlas"])
			ok(ResourceLoader.exists("res://assets/sprites/figures/%s.png" % atlas),
					"quiet: %s has no picture for %s" % [cid, view])
			ok((views[view].get("walk", []) as Array).size() >= 8,
					"quiet: %s walks in %d frames" % [cid, (views[view].get("walk", []) as Array).size()])
		ok(float(meta[cid]["height"]) > 40.0, "quiet: %s is %s px tall" % [cid, meta[cid]["height"]])
	# --- Смотрительница: три разговора, один за другим
	var story: RefCounted = Story.new()
	ok(Story.KEEPER.size() == 3, "keeper: %d talks, not three" % Story.KEEPER.size())
	var heard: Array = []
	for i in 3:
		heard.append(story.keeper_talk(1))
	ok(heard[0] != heard[1] and heard[1] != heard[2], "keeper: the talks repeat themselves")
	ok(story.keeper_talk(1) == Story.KEEPER_REPEAT, "keeper: no line left for a fourth talk")
	for entry: Dictionary in Story.KEEPER:
		ok(not (entry["lines"] as Array).is_empty(), "keeper: an empty talk")
	var fly: RefCounted = Story.new()
	fly.flags["yard_done"] = true
	for i in 4:
		ok(not (fly.keeper_talk(1) as Array).is_empty(), "keeper: a talk with no lines")
	ok(fly.flags.has("smotr_price"), "keeper: the talks never got to the price")
	# второй разговор не должен открыться, пока не слышали первого
	var deaf: RefCounted = Story.new()
	deaf.flags["smotr_boy"] = true
	ok(deaf.keeper_talk(1) == Story.KEEPER[0]["lines"], "keeper: the boy's talk came before the rules")
	# --- она стоит у башни и никуда не уходит
	var keeper: Dictionary = world._npc("smotr")
	ok(not keeper.is_empty(), "keeper: she is not in the camp")
	if not keeper.is_empty():
		ok(bool(keeper.get("keeper", false)), "keeper: she is not marked as standing her post")
		var node: Node2D = keeper["node"]
		ok(String(node.title) == "Смотрительница", "keeper: she is called %s" % node.title)
		ok(world.grid.is_free(node.tile, 0.3), "keeper: she stands in a wall")
		var tower: Vector2 = world._spots.get("tower", Vector2.INF)
		if tower != Vector2.INF:
			ok(node.tile.distance_to(tower) < 4.0, "keeper: she is %.1f tiles from her tower"
					% node.tile.distance_to(tower))
		ok((world._rounds(keeper) as Array).size() == 1, "keeper: she is sent walking round the camp")
	# --- Тихий: приходит в комнату, повторяет шаги, исчезает от взгляда и спиной на чердаке
	var quiet: Node2D = Quiet.new()
	world.add_child(quiet)
	quiet.setup(meta["tihiy"], world._soft_shadow())
	var room: Dictionary = world._rooms.room("candle", 0)
	var was_grid: RefCounted = world.grid
	world.grid = room["grid"]
	quiet.camp = world
	var walker := Walker.new()
	world.add_child(walker)
	walker.tile = room["spawn"]
	var box: Rect2 = room["bounds"]
	ok(quiet.state() == "нет", "quiet: he is somewhere before the room is entered")
	quiet.enter(room, walker.tile)
	ok(quiet.state() == "повторяет шаги", "quiet: in the front room he is '%s'" % quiet.state())
	ok(room["grid"].is_free_cell(room["grid"].cell_of(quiet.actor.tile)), "quiet: he stands outside the room")
	ok(world.grid.is_free(quiet.actor.tile, 0.05), "quiet: he stands in a wall at %s" % str(quiet.actor.tile))
	ok(quiet.actor.tile.distance_to(walker.tile) > 2.0, "quiet: he appeared under Valerka's feet")
	# Валерка идёт — мальчик идёт за ним с задержкой
	var start: Vector2 = quiet.actor.tile
	walker.facing = 5                                   # смотрит в другую сторону
	for i in 40:
		walker.tile += Vector2(0.05, 0.03)
		walker.walking = true
		quiet.tick(0.1, walker)
	ok(quiet.actor.tile.distance_to(start) > 0.3, "quiet: he does not follow the steps")
	ok(quiet.vanishings == 0, "quiet: he vanished while being watched from afar")
	# смотрят вблизи — его нет
	walker.tile = quiet.actor.tile - Vector2(0.9, 0.5)
	walker.facing = 1                                   # и вот теперь смотрит на него
	for i in 12:
		quiet.tick(0.1, walker)
	ok(quiet.vanishings == 1, "quiet: he did not vanish when looked at (%d)" % quiet.vanishings)
	ok(quiet.state() == "исчез", "quiet: after vanishing he is '%s'" % quiet.state())
	ok(quiet.modulate.a < 0.6, "quiet: he vanished but is still drawn")
	# и через полминуты он опять где-то в комнате
	quiet.tick(30.0, walker)
	ok(quiet.state() != "исчез", "quiet: he never comes back")
	ok(quiet.actor.tile.distance_to(walker.tile) > 2.0, "quiet: he came back right into her arms")
	# чердак: он стоит спиной и не повторяет шаги
	var attic: Dictionary = world._rooms.room("attic", 0)
	world.grid = attic["grid"]
	walker.tile = attic["spawn"]
	quiet.enter(attic, walker.tile)
	ok(quiet.state() == "стоит спиной", "quiet: on the attic he is '%s'" % quiet.state())
	# он есть только в доме за рекой
	for kind: String in world.HOUSE_ROOMS:
		ok(kind in Rooms.LAYOUTS, "quiet: the house has no room called %s" % kind)
	ok(not ("dorm" in world.HOUSE_ROOMS), "quiet: he is put into the camp dormitories")
	# прибираем за собой
	quiet.leave()
	walker.queue_free()
	quiet.queue_free()
	world.grid = was_grid


## Флаги после сохранения возвращаются в другом порядке ключей: сравниваем по ключам.
func _sorted(what: Dictionary) -> Dictionary:
	var keys: Array = what.keys()
	keys.sort()
	var out := {}
	for key: Variant in keys:
		out[key] = what[key]
	return out


# ----------------------------------------------------------------- save ------

func _check_save() -> void:
	var story: RefCounted = world._story
	var before: Dictionary = {"found": story.found.duplicate(), "flags": story.flags.duplicate(),
			"rating": float(world._alife.rating), "day": int(world._day.day)}
	world._persist = false
	var scratch := "user://selftest-save.json"      # never the player's own save
	story.save({"rating": world._alife.rating, "day": world._day.day, "talked": story.talks}, scratch)
	var reader: RefCounted = Story.new()
	var loaded: Dictionary = reader.load_save(scratch)
	ok(not loaded.is_empty(), "save: nothing was written")
	ok(str(loaded.get("found", [])) == str(before["found"]), "save: the clues did not survive")
	ok(str(_sorted(loaded.get("flags", {}))) == str(_sorted(before["flags"])),
			"save: the flags did not survive")
	ok(is_equal_approx(float(loaded.get("rating", -1.0)), float(before["rating"])),
			"save: the rating did not survive")
	ok(int(loaded.get("day", -1)) == int(before["day"]), "save: the day did not survive")
	DirAccess.remove_absolute(scratch)


# --------------------------------------------------------------- shifts ------

func _check_shifts() -> void:
	var saves: RefCounted = Saves.new()
	ok(saves.all_slots().size() == Saves.MANUAL + 1, "shifts: the wrong number of slots")
	ok(String(saves.path(Saves.AUTO)).ends_with("auto.json"), "shifts: the autosave has no path")
	ok(String(saves.path(2)) != String(saves.path(3)), "shifts: two slots share a path")
	# a shift written by hand must come back whole
	var slot := Saves.MANUAL                     # the last one, nobody's own
	var keep: Array = world._story.found.duplicate()
	world._story.found.append("well")
	var was: bool = world._persist
	world._persist = true
	var clues: int = world._story.clue_count()
	world.save_to_slot(slot)
	var card: Dictionary = saves.entry(slot)
	ok(bool(card["exists"]), "shifts: the slot stayed empty")
	ok(int(card["meta"].get("clues", -1)) == clues, "shifts: the card miscounts the clues")
	ok(int(card["meta"].get("day", -1)) == int(world._day.day), "shifts: the card has the wrong day")
	ok(not String(card["meta"].get("place", "")).is_empty(), "shifts: the card has no place")
	ok(String(card["meta"].get("when", "")).length() >= 10, "shifts: the card has no date")
	ok(saves.usable(slot), "shifts: a shift just written cannot be loaded")
	ok(not saves.too_new(saves.read(slot)), "shifts: a shift from this build reads as too new")
	var data: Dictionary = saves.read(slot)
	ok(int(data.get("version", 0)) == Saves.VERSION, "shifts: the file carries no version")
	# and it must load back into a clean story
	var reader: RefCounted = Story.new()
	reader.load_data(data)
	ok(reader.clue_count() == clues, "shifts: the clues did not come back")
	ok(reader.flags.size() == world._story.flags.size(), "shifts: the flags did not come back")
	ok(world._has_shift(), "shifts: the game does not see a shift it just wrote")
	# the card reads like a sentence
	var line := Saves.describe(card["meta"])
	ok(line.begins_with("День "), "shifts: the card does not start with the day")
	ok(not Saves.summary(card["meta"]).is_empty(), "shifts: the card has no summary")
	saves.erase(slot)
	ok(not bool(saves.entry(slot)["exists"]), "shifts: erase left the slot full")
	world._persist = was
	world._story.found = keep


func _check_menu() -> void:
	var menu: CanvasLayer = world._menu
	ok(menu != null, "menu: the camp has no menu")
	# every screen of the menu must build and close again, headless
	menu.open_main()
	ok(menu.is_open() and menu.mode == "main", "menu: the main menu did not open")
	menu.open_saves()
	ok(menu.mode == "saves", "menu: the cards of the shifts did not open")
	menu.open_settings()
	ok(menu.mode == "settings", "menu: the settings did not open")
	menu.open_pause()
	ok(menu.mode == "pause" and menu.is_open(), "menu: the pause did not open")
	ok(world._is_busy(), "menu: the camp goes on while the menu is open")
	menu.close()
	ok(not menu.is_open(), "menu: the menu did not close")
	# the settings survive a roundtrip through the file
	var a: RefCounted = Settings.new()
	a.master = 0.45
	a.camp = 0.3
	a.voices = 0.6
	a.grass = 0
	a.shadows = false
	a.fog = false
	a.sparkles = false
	a.ui = 1.15
	a.store()
	var b: RefCounted = Settings.new()
	b.load_file()
	ok(is_equal_approx(b.master, 0.45), "settings: the master volume was lost")
	ok(is_equal_approx(b.camp, 0.3), "settings: the camp volume was lost")
	ok(int(b.grass) == 0 and b.grass_label() == Settings.GRASS_STEPS[0], "settings: the grass step was lost")
	ok(not b.shadows and not b.fog and not b.sparkles, "settings: a switch was lost")
	ok(is_equal_approx(b.ui, 1.15), "settings: the interface size was lost")
	# and applying them must not leave the camp in a strange state
	world.settings = b
	world.apply_settings()
	ok(world.settings.grass == 0, "settings: applying them changed the settings")
	world.settings = world.settings          # the camp keeps its own object
	b.grass = 2
	b.shadows = true
	b.fog = true
	b.sparkles = true
	b.ui = 1.0
	b.master = 0.85
	b.camp = 0.85
	b.voices = 0.9
	world.settings = b
	world.apply_settings()


# ----------------------------------------------------------------- text ------

func _check_text() -> void:
	for npc: Dictionary in world._npcs:
		var id: String = String(npc["id"])
		for line: Array in _talk_lines(id):
			var text := String(line[2])
			ok(not text.contains("null"), "text: %s says 'null'" % id)
			ok(not text.contains("%s"), "text: %s has a broken format" % id)
			ok(not text.contains("  "), "text: %s has a double space" % id)
			ok(text.length() < 240, "text: %s says too much at once" % id)
	for chapter: RefCounted in [world._act1, world._act2]:
		if chapter == null:
			continue
		for card: Dictionary in chapter.all_thoughts(world._story):
			ok(String(card["title"]).strip_edges() != "", "text: a deduction without a title")
			ok(not String(card["text"]).contains("%s"), "text: a deduction has a broken format")
	for card: Dictionary in (world._act1 as RefCounted).all_thoughts(world._story):
		ok(String(card["title"]).strip_edges() != "", "text: a deduction without a title")
		ok(not String(card["text"]).contains("%s"), "text: a deduction has a broken format")
