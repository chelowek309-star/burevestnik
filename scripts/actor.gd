extends Node2D
## A person of the camp. Five views are drawn (front, three-quarter front, side,
## three-quarter back, back); the other three are mirrored. Standing, walking and
## running frames are baked into one atlas per view by tools/rig.py, so here we
## only pick the picture that matches the direction and the distance covered.
## The node origin is the point on the ground between the feet.

const DIR := "res://assets/sprites/figures/"
const VIEWS := ["s", "se", "e", "ne", "n"]

## Screen direction, clockwise from "east" -> [view, mirrored]
const FACINGS := [["e", false], ["se", false], ["s", false], ["se", true],
		["e", true], ["ne", true], ["n", false], ["ne", false]]

const START_PHASE := 0.3     # a cycle starts with the legs passing each other
const STOP_DELAY := 0.09     # seconds without movement before standing still

var id := ""
var title := ""
var tile := Vector2.ZERO
var height := 66.0
var facing := 1             # index into FACINGS

var _sprite := Sprite2D.new()
var _views := {}            # view -> {texture, idle: [...], walk: [...], run: [...]}
var _scale := 0.3125
var _walk_step := 30.0      # world px of ground per step (two steps a cycle)
var _run_step := 50.0
var _anim := "idle"
var _phase := 0.0           # 0..1 through the cycle
var _still := 1.0           # seconds since the last movement
var running_now := false    # a run cycle, not a walk (the camera bobs harder)
var _breath := 0.0


func setup(figure_id: String, meta: Dictionary, shadow: Texture2D) -> void:
	id = figure_id
	_scale = meta["scale"]
	height = meta["height"]
	_walk_step = meta["walk_step"]
	_run_step = meta["run_step"]
	_breath = float(figure_id.hash() % 628) / 100.0

	var shade := Sprite2D.new()
	shade.texture = shadow
	shade.modulate = Color(0.04, 0.02, 0.1, 0.55)
	shade.scale = Vector2(height * 0.55 / shadow.get_width(), height * 0.24 / shadow.get_height())
	shade.position = Vector2(2, 0)
	add_child(shade)

	for view: String in VIEWS:
		var info: Dictionary = meta["views"][view]
		# the pictures are loaded when a view is first shown: a camp of thirty
		# five people owns a hundred and eighty atlases, and nobody ever sees
		# the back of every one of them in the first second
		var entry := {"atlas": DIR + str(info["atlas"]) + ".png", "texture": null}
		for anim: String in ["idle", "walk", "run"]:
			if info.has(anim):
				entry[anim] = (info[anim] as Array).map(func(f: Array) -> Array:
						return [Rect2(f[0], f[1], f[2], f[3]), Vector2(f[4], f[5])])
		_views[view] = entry

	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.region_filter_clip_enabled = true
	add_child(_sprite)
	_apply()


## Loads one view ahead of time, so that turning does not stall the frame.
func warm(view: String) -> void:
	var entry: Dictionary = _views.get(view, {})
	if not entry.is_empty() and entry["texture"] == null:
		entry["texture"] = load(String(entry["atlas"]))


## Turns towards a direction given in screen space.
func face(dir: Vector2) -> void:
	if dir.length_squared() < 0.0001:
		return
	var angle := dir.angle()
	# a little hysteresis, so that a path running between two sectors does not flicker
	if absf(angle_difference(facing * PI / 4.0, angle)) < PI / 8.0 + 0.09:
		return
	facing = posmod(roundi(angle / (PI / 4.0)), 8)
	_apply()


## Advances the cycle by the distance covered this frame (ground world pixels).
func animate(delta: float, moved: float, running := false) -> void:
	_breath += delta
	if moved > 0.01:
		var anim := "run" if running and _views["e"].has("run") else "walk"
		running_now = anim == "run"
		if _anim == "idle":
			_phase = START_PHASE
		_anim = anim
		_still = 0.0
		_phase = fposmod(_phase + moved / (2.0 * (_run_step if running else _walk_step)), 1.0)
	else:
		_still += delta
		if _still > STOP_DELAY:
			_anim = "idle"
	_apply()


## How far through the stride cycle the feet are, 0..1.
func step_phase() -> float:
	return _phase


func is_walking() -> bool:
	return _anim != "idle"


## Index of the current frame (used by tests).
func frame_index() -> int:
	var frames: Array = _views[FACINGS[facing][0]][_anim]
	return int(_phase * frames.size()) % frames.size()


func _apply() -> void:
	var entry: Dictionary = _views[FACINGS[facing][0]]
	if entry["texture"] == null:
		entry["texture"] = load(String(entry["atlas"]))
	var frames: Array = entry[_anim]
	var frame: Array = frames[frame_index() if _anim != "idle" else 0]
	_sprite.texture = entry["texture"]
	_sprite.region_rect = frame[0]
	_sprite.offset = frame[1]
	# standing people breathe; the feet stay where they are
	var breathe := 1.0 + 0.008 * sin(_breath * 2.3) if _anim == "idle" else 1.0
	_sprite.scale = Vector2(-_scale if FACINGS[facing][1] else _scale, _scale * breathe)


## Screen rectangle covered by the figure (world coordinates).
func rect() -> Rect2:
	return Rect2(position + Vector2(-height * 0.24, -height - 2), Vector2(height * 0.48, height + 6))


func footprint() -> Rect2:
	return Rect2(tile - Vector2(0.18, 0.18), Vector2(0.36, 0.36))
