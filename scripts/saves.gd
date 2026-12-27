extends RefCounted
## The shifts kept on disk: one autosave the game writes itself and three the
## player writes by hand.
##
## A shift is a small JSON — the investigation, the day and the hour, where
## Valerka stands, the life of the camp and the trodden grass — plus a PNG of
## the screen at the moment it was taken, so the card in the menu shows where
## the player was.

const DIR := "user://saves/"
const AUTO := 0                      # the slot the game writes every few seconds
const MANUAL := 3                    # how many slots the player has of his own
const VERSION := 2                   # bump when the shape of a shift changes
const LEGACY := "user://burevestnik.json"   # where 0.0.8 and older kept the only save


static func slot_name(slot: int) -> String:
	return "auto" if slot == AUTO else "shift%d" % slot


static func path(slot: int) -> String:
	return DIR + slot_name(slot) + ".json"


static func shot_path(slot: int) -> String:
	return DIR + slot_name(slot) + ".png"


static func all_slots() -> Array:
	var out := [AUTO]
	for i in range(1, MANUAL + 1):
		out.append(i)
	return out


## Makes sure the folder exists; harmless to call every time.
static func ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		DirAccess.make_dir_recursive_absolute(DIR)


## The card of a slot: does it hold a shift, and what does it say about it.
func entry(slot: int) -> Dictionary:
	var out := {"slot": slot, "exists": false, "meta": {}, "version": VERSION}
	var p := path(slot)
	if not FileAccess.file_exists(p):
		return out
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if not data is Dictionary:
		return out
	out["exists"] = true
	out["version"] = int(data.get("version", 1))
	out["meta"] = data.get("meta", {})
	return out


func list() -> Array:
	var out := []
	for slot: int in all_slots():
		out.append(entry(slot))
	return out


## The whole shift, or {} if it cannot be read.
func read(slot: int) -> Dictionary:
	var p := path(slot)
	if not FileAccess.file_exists(p):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return data if data is Dictionary else {}


## True if the shift was made by a build that knows more than this one.
func too_new(data: Dictionary) -> bool:
	return int(data.get("version", 1)) > VERSION


func write(slot: int, data: Dictionary) -> bool:
	ensure_dir()
	data["version"] = VERSION
	var file := FileAccess.open(path(slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	return true


func erase(slot: int) -> void:
	for p: String in [path(slot), shot_path(slot)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## True if this slot holds a shift that this build can actually load.
func usable(slot: int) -> bool:
	var card := entry(slot)
	return bool(card["exists"]) and int(card["version"]) <= VERSION


# ---------------------------------------------------------------- thumbnails

func store_shot(slot: int, image: Image) -> void:
	if image == null:
		return
	ensure_dir()
	var small := image.duplicate() as Image
	small.resize(384, 216, Image.INTERPOLATE_BILINEAR)
	small.save_png(shot_path(slot))


func thumbnail(slot: int) -> Texture2D:
	var p := shot_path(slot)
	if not FileAccess.file_exists(p):
		return null
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(p)) != OK:
		return null
	return ImageTexture.create_from_image(image)


# ------------------------------------------------------------------ legacy

## 0.0.8 kept a single shift in user://burevestnik.json. If the new folder is
## empty and that file is there, it becomes the autosave — nobody loses a shift
## to an update.
func migrate_legacy() -> bool:
	if not FileAccess.file_exists(LEGACY):
		return false
	if FileAccess.file_exists(path(AUTO)):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEGACY))
	if not data is Dictionary:
		return false
	var shift: Dictionary = data
	shift["version"] = VERSION
	shift["meta"] = {"day": int(data.get("day", 1)), "time": "", "place": "старая смена",
		"rating": int((data.get("alife", {}) as Dictionary).get("rating", 60)),
		"clues": (data.get("found", []) as Array).size(), "legacy": true}
	if not write(AUTO, shift):
		return false
	DirAccess.remove_absolute(LEGACY)
	return true


## A card's second line: "День 2 · 23:10 · у клуба".
static func describe(meta: Dictionary) -> String:
	var day := int(meta.get("day", 1))
	var time := String(meta.get("time", ""))
	var place := String(meta.get("place", ""))
	var line := "День %d" % day
	if not time.is_empty():
		line += " · " + time
	if not place.is_empty():
		line += " · " + place
	return line


## The third line: what the player had by then.
static func summary(meta: Dictionary) -> String:
	var bits := []
	if meta.has("clues"):
		bits.append("улики %d из 8" % int(meta["clues"]))
	if meta.has("rating"):
		bits.append("рейтинг %d" % int(meta["rating"]))
	return " · ".join(bits)


## The fourth line: when it was written down.
static func stamp(meta: Dictionary) -> String:
	return String(meta.get("when", ""))
