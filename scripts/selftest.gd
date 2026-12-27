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
const CastTalks := preload("res://scripts/cast_talks.gd")
const Story := preload("res://scripts/story.gd")
const Settings := preload("res://scripts/settings.gd")
const Saves := preload("res://scripts/saves.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Plans := preload("res://scripts/plans.gd")
const MapView := preload("res://scripts/map_view.gd")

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


# --------------------------------------------------------------- diary -------

func _check_journal() -> void:
	var hud: Node = world._hud
	hud.act = world._act1
	for tab in 6:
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
		if kind == "shed":
			continue                      # the shed stands open, without a door
		ok(kinds.has(kind), "doors: %s has no door to walk into" % kind)
	ok(grid.is_free(world._bed, 0.16), "bed: the bed stands in a wall")
	for pair: Array in [["fires", world._fire_spots()], ["rivers", world._river_spots()],
			["horns", world._horn_spots()]]:
		ok((pair[1] as Array).size() > 0, "sound: no %s to stand at" % pair[0])


# --------------------------------------------------------------- scenes ------

func _check_scenes() -> void:
	var known := ["card", "caption", "line", "wait", "fade", "cam", "shake", "bars", "sound",
			"hold", "fade_in", "fade_out", "keep"]
	var scene_ids: Array = Act1Scenes.SCENES.keys()
	ok(scene_ids.size() >= 6, "scenes: only %d of them" % scene_ids.size())
	for id: String in scene_ids:
		var steps: Array = Act1Scenes.SCENES[id]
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
			if step.has("shake"):
				var s: Array = step["shake"]
				ok(float(s[0]) <= 4.0, "scenes: %s shakes by %.1f" % [id, s[0]])
		# либо кадр-иллюстрация, либо камера по живому лагерю: пустых сцен нет
		ok(has_picture or has_camera, "scenes: %s shows nothing" % id)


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


func written(act: RefCounted, story: RefCounted) -> int:
	return int(act.written(story))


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
	ok(str(loaded.get("flags", {})) == str(before["flags"]), "save: the flags did not survive")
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
	for card: Dictionary in (world._act1 as RefCounted).all_thoughts(world._story):
		ok(String(card["title"]).strip_edges() != "", "text: a deduction without a title")
		ok(not String(card["text"]).contains("%s"), "text: a deduction has a broken format")
