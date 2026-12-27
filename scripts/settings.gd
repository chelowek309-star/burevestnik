extends RefCounted
## The player's own preferences: how loud the camp is, how much grass grows on
## it, whether the lamps cast shadows and where the interface sits.
##
## Kept in user://settings.json, so a new build remembers them. Nothing here
## touches the game's own rules — only what is drawn and heard.

const PATH := "user://settings.json"

## Grass has three steps: everything, the near layer only, and the few blades
## the player actually walks through.
const GRASS_STEPS := ["только у ног", "половина", "вся"]
const UI_STEPS := [0.9, 1.0, 1.15]

var master := 0.85                      # 0..1, the whole mix
var camp := 0.85                        # wind, fire, water, the loudspeaker
var voices := 0.9                       # steps, creaks, the talk of portraits
var grass := 2                          # index into GRASS_STEPS
var shadows := true                     # lamp and torch shadows
var fog := true
var sparkles := true                    # the little sparks over things to search
var ui := 1.0                           # scale of the interface


func load_file() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary:
		from_dict(data)


func from_dict(data: Dictionary) -> void:
	master = clampf(float(data.get("master", master)), 0.0, 1.0)
	camp = clampf(float(data.get("camp", camp)), 0.0, 1.0)
	voices = clampf(float(data.get("voices", voices)), 0.0, 1.0)
	grass = clampi(int(data.get("grass", grass)), 0, GRASS_STEPS.size() - 1)
	shadows = bool(data.get("shadows", shadows))
	fog = bool(data.get("fog", fog))
	sparkles = bool(data.get("sparkles", sparkles))
	ui = clampf(float(data.get("ui", ui)), UI_STEPS[0], UI_STEPS[UI_STEPS.size() - 1])


func as_dict() -> Dictionary:
	return {"master": master, "camp": camp, "voices": voices, "grass": grass,
		"shadows": shadows, "fog": fog, "sparkles": sparkles, "ui": ui}


func store() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(as_dict(), "\t"))


## A slider's 0..1 as decibels — silence at the very bottom, as it should be.
static func to_db(value: float) -> float:
	return -80.0 if value <= 0.01 else linear_to_db(value)


func grass_next() -> void:
	grass = (grass + 1) % GRASS_STEPS.size()


func ui_next() -> void:
	var i := 0
	for k in UI_STEPS.size():
		if is_equal_approx(UI_STEPS[k], ui):
			i = k
	ui = UI_STEPS[(i + 1) % UI_STEPS.size()]


func grass_label() -> String:
	return GRASS_STEPS[grass]


func ui_label() -> String:
	return "%d%%" % int(round(ui * 100.0))
