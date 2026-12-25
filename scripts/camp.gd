extends Node2D
## «Буревестник»: the walkable camp. The plan (objects in painter's order,
## walk grid, places, people, terrain) is baked by tools/make_world.py.

const TILE := Vector2(64, 32)
const DUSK := Color(0.76, 0.75, 0.86)
const WARM := Color(1.0, 0.70, 0.40)
const COLD := Color(0.55, 0.82, 1.0)
const WALK_SPEED := 82.0
const RUN_SPEED := 172.0
const ISO_Y := 0.66          # vertical screen movement is foreshortened
const TALK_RANGE := 1.8      # tiles
const BUCKET := 256.0
const ZOOM := 2.4            # the player is between a quarter and a fifth of the screen tall
const ZOOM_RANGE := Vector2(1.7, 3.2)   # what the keys may ask for
const MIN_SHARE := 1.0 / 6.0  # the player never gets smaller than this part of the screen
const INK := 0.93            # share of a figure's frame that the drawing actually fills
const TITLE_ZOOM := 1.4
const CAMERA_LIFT := Vector2(0, -30)

const FlagPole := preload("res://scripts/flag.gd")
const Actor := preload("res://scripts/actor.gd")
const Grid := preload("res://scripts/grid.gd")
const Ambience := preload("res://scripts/ambience.gd")
const Hud := preload("res://scripts/hud.gd")
const DecalChunk := preload("res://scripts/decal_chunk.gd")
const TuftChunk := preload("res://scripts/tuft_chunk.gd")
const TuftFront := preload("res://scripts/tuft_front.gd")
const TuftShader := preload("res://shaders/tufts.gdshader")
const Sound := preload("res://scripts/sound.gd")
const Daytime := preload("res://scripts/daytime.gd")
const Story := preload("res://scripts/story.gd")
const Alife := preload("res://scripts/alife.gd")
const Act1 := preload("res://scripts/act1.gd")
const Act1Scenes := preload("res://scripts/act1_scenes.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Rooms := preload("res://scripts/rooms.gd")
const CastTalks := preload("res://scripts/cast_talks.gd")
const CastNight := preload("res://scripts/cast_night.gd")
const GroundShader := preload("res://shaders/ground.gdshader")
const SwayShader := preload("res://shaders/sway.gdshader")
const FogShader := preload("res://shaders/fog.gdshader")

const SEARCH_RANGE := 1.7    # tiles
const BED := Vector2(-914, 899)      # the door of Valerka's dorm, world pixels
const GROUND_ISO := 0.58     # how flat a circle on the ground looks
## Where people go after lights out: world x, y, seconds to stay there. A route
## of a single point ends indoors.
const NIGHT_ROUTES := {
	"igor": [[-402, 786, 3], [-900, 1100, 4], [-560, 1330, 3], [-134, 652, 3], [590, 598, 4]],
	"veronika": [[630, 1080, 0]],
	"lyovka": [[-914, 899, 0]],
	"nastya": [[-914, 899, 0]],
	"nosatov": [[986, 690, 0]],
	"serp": [[130, 1330, 6], [256, 1436, 5], [-152, 1462, 4]],
}
const NIGHT_SPEED := 46.0
## When the loudspeaker calls, people come: minutes from and to, the thing they
## turn to, and where each of them stands (world pixels).
const GATHERINGS := [
	[20 * 60, 21 * 60 + 25, Vector2(87, 1452),
			{"igor": Vector2(202, 1434), "veronika": Vector2(94, 1462), "lyovka": Vector2(-26, 1456),
				"nastya": Vector2(20, 1520), "nosatov": Vector2(300, 1470), "serp": Vector2(268, 1396)}],
	[21 * 60 + 30, 22 * 60, Vector2(-184, 398),
			{"igor": Vector2(-88, 428), "veronika": Vector2(-134, 452), "lyovka": Vector2(-181, 475),
				"nastya": Vector2(-236, 452), "nosatov": Vector2(-52, 480), "serp": Vector2(-292, 470)}],
]
## What people are doing, besides the number of a gathering.
const ROUNDS := -1
const NIGHT := -2

## Small talk. Line: [portrait id, speaker, text, expression]
const TALKS := {
	"igor": [
		[["igor", "Игорь", "Лагунов, опять слоняешься один?", "base"],
		["valerka", "Валерка", "Я на минутку. Воздухом подышать.", "smile"],
		["igor", "Игорь", "Дыши у корпуса. Чтоб я тебя видел.", "base"]],
		[["igor", "Игорь", "Увидишь ночью свет за речкой — один туда не суйся. Понял?", "base"],
		["valerka", "Валерка", "А что там?", "worry"],
		["igor", "Игорь", "Старый дом. Гнилые полы. Больше тебе знать незачем.", "base"]],
		[["igor", "Игорь", "С площадки пропал мяч. Не видел?", "base"],
		["valerka", "Валерка", "Не-а. Спросите у старшего отряда.", "base"]],
	],
	"veronika": [
		[["veronika", "Вероника", "Валера, ты хоть ешь? Что-то ты бледный.", "base"],
		["valerka", "Валерка", "Ем. Котлеты же дают.", "smile"]],
		[["veronika", "Вероника", "В субботу танцы. Приходи, нечего сидеть одному.", "base"],
		["valerka", "Валерка", "Я не умею.", "worry"],
		["veronika", "Вероника", "Никто не умеет. Все просто стоят у эстрады.", "base"]],
		[["veronika", "Вероника", "Разболится голова — зайди к Носатову. Он только с виду строгий.", "base"],
		["valerka", "Валерка", "Ладно.", "base"]],
	],
	"lyovka": [
		[["lyovka", "Лёвка", "Я записываю, кто по ночам выходит из корпуса. Не смейся.", "base"],
		["valerka", "Валерка", "И я там есть?", "smile"],
		["lyovka", "Лёвка", "Есть. Три раза после отбоя.", "base"]],
		[["lyovka", "Лёвка", "Вчера в доме за речкой горело окно. А он же заколочен!", "base"],
		["valerka", "Валерка", "Пойдём посмотрим?", "base"],
		["lyovka", "Лёвка", "Днём. Только днём.", "base"]],
		[["lyovka", "Лёвка", "Если что — стучи в стенку три раза. Я услышу.", "base"],
		["valerka", "Валерка", "Договорились.", "smile"]],
	],
	"nastya": [
		[["nastya", "Настя", "Лагунов! Ты чего за медпунктом прячешься?", "base"],
		["valerka", "Валерка", "Не прячусь. Хожу.", "base"],
		["nastya", "Настя", "Ага. Носатов сказал, у тебя опять синяки под глазами.", "base"]],
		[["nastya", "Настя", "Девчонки из второй палаты ночью пели. Хором. А утром не помнят ничего.", "base"],
		["valerka", "Валерка", "Может, радио?", "worry"],
		["nastya", "Настя", "Радио в отбое выключают. Я проверяла.", "base"]],
		[["nastya", "Настя", "Хочешь белый бант? У меня их шесть. На, завяжи — и тебя никто не узнает.", "base"],
		["valerka", "Валерка", "Спасибо, я как-нибудь без банта.", "smile"]],
	],
	"nosatov": [
		[["nosatov", "Носатов", "Лагунов? Садись. Язык. Дыши. Не дыши. Свободен.", "base"],
		["valerka", "Валерка", "А что со мной?", "worry"],
		["nosatov", "Носатов", "Растёшь. Растёшь, я сказал. Следующий.", "base"]],
		[["nosatov", "Носатов", "Комары нынче злые. Мажь шею, а не подставляй.", "base"],
		["valerka", "Валерка", "А у вас в журнале... точки на шее?", "worry"],
		["nosatov", "Носатов", "Журнал — для врача. Не для пионеров.", "base"]],
		[["nosatov", "Носатов", "Если ночью позовут тебя по имени — не отвечай. Спи.", "base"],
		["valerka", "Валерка", "Почему?", "worry"],
		["nosatov", "Носатов", "Потому что я так сказал. Всё, у меня обход.", "base"]],
	],
	"serp": [
		[["serp", "Серп", "Стой, пионер. Кто таков? ... Лагунов? Ну стой, стой.", "base"],
		["valerka", "Валерка", "Я просто гуляю.", "base"],
		["serp", "Серп", "Гуляй. Только за речку — ни шагу. Я там в сорок третьем... да что ты поймёшь.", "base"]],
		[["serp", "Серп", "Слышишь, как тихо? В сорок первом тоже так было. Перед бедой всегда тихо.", "base"],
		["valerka", "Валерка", "А что было потом?", "worry"],
		["serp", "Серп", "Потом — гром. Иди, парень. И дверь за собой держи закрытой.", "base"]],
		[["serp", "Серп", "Медаль не любит, когда её трогают. Отойди... Хотя тебе можно посмотреть.", "base"],
		["valerka", "Валерка", "За что она?", "base"],
		["serp", "Серп", "За то, что вернулся. Больше ни за что.", "base"]],
	],
}
const HIDDEN_PLACE := "Заброшенный дом"
## The same places seen by daylight, when no window is lit.
const DAY_PLACE_LINES := {
	"Заброшенный дом": [
		["valerka", "Валерка", "Гнилой пустой дом. А Лёвка уверяет, что по ночам тут горит свет.", "base"]],
	"Водонапорная башня": [
		["valerka", "Валерка", "Окошко высоко, дверь заперта. Кто туда вообще лазит?", "base"]],
}
## Valerka's thoughts when he finds a place for the first time.
const PLACE_LINES := {
	"Заброшенный дом": [
		["valerka", "Валерка", "Окно светится... А говорили, что дом давно заколочен.", "worry"]],
	"Старое кладбище": [
		["valerka", "Валерка", "Ни одной фотографии на крестах... А на этом холмике — свежие цветы.", "worry"]],
	"Водонапорная башня": [
		["valerka", "Валерка", "В башне горит окошко. Кому там не спится?", "worry"]],
	"Болото": [
		["valerka", "Валерка", "Тихо как. Даже лягушки молчат.", "worry"]],
	"Аллея пионеров-героев": [
		["valerka", "Валерка", "Марат Казей, Зина Портнова, Лёня Голиков... Вожатые говорят — равняться.", "base"]],
}

var world_meta: Dictionary
var figure_meta: Dictionary
var layout: Dictionary
var grid: RefCounted

var _hud: CanvasLayer
var _camera: Camera2D
var _zoom_level := ZOOM
var _glow: GradientTexture2D
var _additive: CanvasItemMaterial
var _lights: Array[PointLight2D] = []
var _decal_chunks: Array = []         # the grass bends away from the boots
var _tuft_chunks: Array = []          # standing grass, one node per square of the camp
var _tuft_material: ShaderMaterial    # shared by every square
var _tuft_front: Node2D               # the blades the player wades through
var _wear_image: Image                # how trodden the ground is, 0..1 per texel
var _wear_texture: ImageTexture
var _wear_rect := Vector4()           # world origin and 1/size, for the shaders
var _wear_step := 48.0                # world pixels per texel
var _wear_peak := 0.0                 # the deepest tread reached, for the tests
var _walk_debug: Node2D = null        # --walkdebug overlay
var _wear_dirty := false
var _wear_next := 0.0
var _creak_in := 30.0
var _sound: Node                      # every sound of the camp
var _time := 0.0
var _last_day := 1

# static scenery, in painter's order (the people are slipped in between)
var _scenery := Node2D.new()
var _nodes: Array[Sprite2D] = []
var _foots: Array[Rect2] = []
var _rects: Array[Rect2] = []
var _buckets := {}
var _images := {}
var _faded := {}

var _player: Node2D
var _player_fast := false
var _flag := {}
var _npcs: Array[Dictionary] = []
var _partner := {}
var _path: Array = []          # tile positions still to visit
var _goal := {}               # what a click asked to talk to or search
var _click_run := false
var _marker := Node2D.new()
var _marker_life := 0.0
var _area := ""
var _visited := {}
var _map_view: SubViewport

var _day: RefCounted          # clock and routine
var _story: RefCounted        # investigation and saving
var _act1: RefCounted         # the first act: thoughts, scenes, the clock of the shift
var _cut: CanvasLayer         # the director of the scenes
var _beat := ""               # which scene is playing right now
var _alife: RefCounted        # the camp living its own life
var _disturbed := false       # did Valerka spoil the night for them
var _expelled := false        # the scene at the gate has already played
var _rooms: RefCounted        # interiors of the buildings
var _inside := ""             # which room Valerka is in right now, "" outside
var _room := {}               # the room being visited
var _room_layer := Node2D.new()
var _camp_grid: RefCounted    # the walk grid of the open camp
var _camp_limits := Rect2()   # where the camera may go outside
var _door_spots: Array = []   # doors into the buildings
var _door_back := Vector2.ZERO
var _cinema := 0.0            # how far the camera has pushed in for a talk
var _tint := CanvasModulate.new()
var _vignette := TextureRect.new()
var _fog := Polygon2D.new()
var _fog_paint := ShaderMaterial.new()
var _sway := ShaderMaterial.new()
var _halos: Array[Sprite2D] = []
var _flames: Array[Node2D] = []
var _fireflies: Node2D
var _sparkles: Node2D
var _torch: PointLight2D      # Valerka's pocket lamp: a beam and a soft spill
var _aura: PointLight2D
var _beam: PointLight2D       # the lamp of the counsellor on night watch
var _lantern: PointLight2D
var _torch_mode := -1         # -1: on by itself at night, 0: off, 1: on
var _dim := ColorRect.new()   # the darker it is around Valerka, the darker the picture
var _kinds: Array[String] = []
var _dust: Array[Sprite2D] = []
var _dust_life: Array[float] = []
var _dust_at: Array[Vector2] = []
var _leaves: Array[Sprite2D] = []
var _last_step := -1
var _sway_smooth := Vector2.ZERO          # the slow sway of the camera while walking
var _puff: Texture2D
var _aim := 0.0
var _spots := {}              # clue id -> tile
var _bed := Vector2.ZERO
var _night := false
var _mode := ROUNDS
var _grace := 0.0             # seconds before the watch notices anything
var _after_dialogue := Callable()
var _asleep := false          # the screen is dark
var _persist := false         # only real play is saved
var _saved_game := false
var _save_in := 12.0


## Tile coordinates -> world pixels (2:1 isometry).
func iso(t: Vector2) -> Vector2:
	return Vector2((t.x - t.y) * TILE.x * 0.5, (t.x + t.y) * TILE.y * 0.5)


## World pixels -> tile coordinates.
func untile(p: Vector2) -> Vector2:
	return Vector2(p.x / TILE.x + p.y / TILE.y, p.y / TILE.y - p.x / TILE.x)


func _ready() -> void:
	world_meta = _load_json("res://assets/sprites/world/world.json")
	figure_meta = _load_json("res://assets/sprites/figures/figures.json")
	layout = _load_json("res://data/layout.json")
	grid = Grid.new(layout["walk"])
	if OS.get_cmdline_user_args().has("--walkdebug"):   # dev: paint the hitboxes over the camp
		_walk_debug = preload("res://scripts/walk_debug.gd").new()
		_walk_debug.grid = grid
		_walk_debug.z_index = 60
		add_child(_walk_debug)
	_glow = _radial([0.0, 0.45, 1.0], [Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)], 1.0)
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_sway.shader = SwayShader
	_day = Daytime.new()
	_story = Story.new()
	_act1 = Act1.new()
	_alife = Alife.new()
	_rooms = Rooms.new()

	_make_wear()
	_add_ground()
	_add_decals()
	_add_tufts()
	add_child(_scenery)
	_add_objects()
	_add_people()
	_add_ambience()
	_add_atmosphere()
	_add_torches()
	_add_dust()
	_add_occluders()
	_place_spots()

	_sound = Sound.new()
	add_child(_sound)
	_sound.begin(_fire_spots(), _river_spots(), _horn_spots())

	_hud = Hud.new()
	add_child(_hud)
	_fps_label = Label.new()                 # F3: what the frame costs right now
	_fps_label.visible = false
	_fps_label.position = Vector2(16, 96)
	_fps_label.add_theme_font_size_override("font_size", 13)
	_fps_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.98, 0.75))
	_hud.add_child(_fps_label)
	_hud.sound = _sound
	_hud.alife = _alife
	_hud.act = _act1
	_hud.setup(_load_json("res://assets/sprites/portraits/portraits.json"))
	_hud.act_requested.connect(_act)
	_hud.map_requested.connect(_toggle_map)
	_hud.journal_requested.connect(_toggle_journal)
	_hud.torch_requested.connect(_toggle_torch)

	_cut = Cutscene.new()
	add_child(_cut)
	_cut.finished.connect(_on_scene_done)

	var bounds: Array = layout["bounds"]
	_camera = Camera2D.new()
	_camera.limit_left = int(bounds[0])
	_camera.limit_top = int(bounds[1])
	_camera.limit_right = int(bounds[0] + bounds[2])
	_camera.limit_bottom = int(bounds[1] + bounds[3])
	_camera.zoom = Vector2(ZOOM, ZOOM)
	_camera.position = _player.position + CAMERA_LIFT
	add_child(_camera)
	_camera.make_current()

	_room_layer.name = "interiors"
	_room_layer.y_sort_enabled = true
	add_child(_room_layer)
	_camp_grid = grid
	_camp_limits = Rect2(bounds[0], bounds[1], bounds[2], bounds[3])

	var args := OS.get_cmdline_user_args()
	_prof = args.has("--prof")
	_light_cull = not args.has("--nolightcull")
	if args.has("--noshadow"):
		for l: PointLight2D in _lights:
			l.shadow_enabled = false
	if args.has("--nolights"):
		for l: PointLight2D in _lights:
			l.enabled = false
	if args.has("--noadd"):
		for c: Node in find_children("*", "Sprite2D", true, false):
			var sp := c as Sprite2D
			if sp.material is CanvasItemMaterial and (sp.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
				sp.visible = false
	if args.has("--perf"):
		var i := args.find("--perf")
		_perf_left = float(args[i + 1]) if i + 1 < args.size() and args[i + 1].is_valid_float() else 10.0
		print("perf: measuring for %.0f s" % _perf_left)
	if args.has("--scene"):                      # dev: play one scene of the act and quit
		var i := args.find("--scene")
		var id := String(args[i + 1]) if i + 1 < args.size() else "intro"
		_play_scene(id)
		await get_tree().create_timer(40.0).timeout
		print("scene: done %s" % id)
		get_tree().quit()
		return
	if args.has("--check"):
		_check_reachability()
	elif args.has("--shot"):
		_scripted_shot(args)
	else:
		_persist = true
		_saved_game = Story.has_save()
		_hud.show_title(_saved_game)
		_camera.zoom = Vector2(TITLE_ZOOM, TITLE_ZOOM)
		_camera.position = iso(Vector2(14.0, 14.0))
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_apply_light()
	_mark("_apply_light")
	_map_texture()      # photograph the camp now, in the evening light


# --------------------------------------------------------------------- build

func _add_ground() -> void:
	var bounds: Array = layout["bounds"]
	var spec: Dictionary = layout["ground"]
	var paint := ShaderMaterial.new()
	paint.shader = GroundShader
	for key: String in ["ctl_a", "ctl_c", "noise"]:
		paint.set_shader_parameter(key, load("res://assets/world/%s.png" % key))
	paint.set_shader_parameter("grass_tex", load("res://assets/ground/grass.png"))
	paint.set_shader_parameter("path_tex", load("res://assets/ground/path.png"))
	paint.set_shader_parameter("bounds", _vec4(bounds))
	paint.set_shader_parameter("square_rect", _vec4(spec["square"]))
	paint.set_shader_parameter("court_rect", _vec4(spec["court"]))
	paint.set_shader_parameter("field_rect", _vec4(spec["field"]))
	paint.set_shader_parameter("statue", _vec(spec["statue"]))
	paint.set_shader_parameter("swamp", _vec4(spec["swamp"]))
	var fires := PackedVector2Array()
	for f: Array in spec["fires"]:
		fires.append(_vec(f))
	paint.set_shader_parameter("fires", fires)
	paint.set_shader_parameter("fire_count", fires.size())
	var decks := PackedVector4Array()
	var along := PackedFloat32Array()
	for d: Array in spec["decks"]:
		decks.append(_vec4(d))
		along.append(d[4])
	paint.set_shader_parameter("decks", decks)
	paint.set_shader_parameter("deck_along", along)
	paint.set_shader_parameter("deck_count", decks.size())
	paint.set_shader_parameter("wear_tex", _wear_texture)
	paint.set_shader_parameter("wear_rect", _wear_rect)

	var side := int(layout["chunk"])
	var end := Vector2(bounds[0] + bounds[2], bounds[1] + bounds[3])
	for y in range(int(bounds[1]), int(end.y), side):
		for x in range(int(bounds[0]), int(end.x), side):
			var w := minf(side, end.x - x)
			var h := minf(side, end.y - y)
			var piece := Polygon2D.new()
			piece.polygon = PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
			piece.position = Vector2(x, y)
			piece.material = paint
			piece.z_index = -10
			add_child(piece)


func _add_decals() -> void:
	var spec: Dictionary = layout["decals"]
	var atlas: Texture2D = load("res://assets/world/decals.png")
	var image := atlas.get_image()
	if image.is_compressed():
		image.decompress()
	var parts := DecalChunk.painted_parts(image, int(spec["cell"]))
	var raw := Marshalls.base64_to_raw(spec["data"])
	var bounds: Array = layout["bounds"]
	var side := float(layout["chunk"])
	var items := PackedInt32Array()
	var current := Vector2i(-1, -1)
	for i in range(0, raw.size() + 1, 5):
		var key := Vector2i(-1, -1)
		var x := 0
		var y := 0
		if i < raw.size():
			x = raw.decode_s16(i)
			y = raw.decode_s16(i + 2)
			key = Vector2i(floori((x - bounds[0]) / side), floori((y - bounds[1]) / side))
		if key != current and not items.is_empty():
			var chunk := DecalChunk.new()
			chunk.atlas = atlas
			chunk.items = items
			chunk.parts = parts
			chunk.cell = spec["cell"]
			chunk.cols = int(spec["cols"])
			chunk.anchor = _vec(spec["anchor"])
			chunk.pixel = spec["scale"]
			chunk.z_index = -8
			chunk.visibility_layer = 2      # too small to matter on the map
			chunk.mark_swaying(spec.get("sway", []))
			chunk.centre = Vector2(x, y)
			_decal_chunks.append(chunk)
			add_child(chunk)
			items = PackedInt32Array()
		current = key
		if i < raw.size():
			items.append(x)
			items.append(y)
			items.append(raw.decode_u8(i + 4))


# ------------------------------------------------------------------- sound ---

## Where the fires burn: the same points the ground shader draws ash around.
func _fire_spots() -> Array:
	var out := []
	for f: Array in layout["ground"]["fires"]:
		out.append(iso(_vec(f)))
	return out


## The river, from its list of tile points.
func _river_spots() -> Array:
	var out := []
	for p: Array in layout.get("river", []):
		out.append(iso(_vec(p)))
	return out


## The loudspeakers on their poles.
func _horn_spots() -> Array:
	var out := []
	for o: Dictionary in layout["objects"]:
		if str(o["sprite"]).begins_with("loud"):
			out.append(iso(_vec(o["at"])))
	return out


## What the boots are standing on: planks, packed earth or grass.
func _ground_kind(at: Vector2) -> String:
	if _inside != "":
		return "boards"
	var t := untile(at)
	for d: Array in layout["ground"]["decks"]:
		if t.x > d[0] - 0.2 and t.x < d[2] + 0.2 and t.y > d[1] - 0.2 and t.y < d[3] + 0.2:
			return "wood"
	for key: String in ["square", "court"]:
		var r: Array = layout["ground"][key]
		if t.x > r[0] and t.x < r[2] and t.y > r[1] and t.y < r[3]:
			return "dirt"
	if _wear_image != null:
		var size := _wear_size()
		var i := int((at.x - _wear_rect.x) / _wear_step)
		var j := int((at.y - _wear_rect.y) / _wear_step)
		if i >= 0 and j >= 0 and i < size.x and j < size.y and _wear_image.get_pixel(i, j).r > 0.35:
			return "dirt"                  # a track worn into the grass
	return "grass"


## Now and then, after dark, something creaks in the empty camp.
func _maybe_creak(delta: float) -> void:
	if _day.darkness() < 0.4 or _creak_in > 0.0:
		if _creak_in > 0.0:
			_creak_in -= delta
		return
	_creak_in = randf_range(22.0, 55.0)
	_sound.creak(_player.position + Vector2(randf_range(-420, 420), randf_range(-260, 260)))


# ------------------------------------------------------- standing grass ----

## The map of trodden ground: one texel per 48 world pixels, black at first.
func _make_wear() -> void:
	var bounds: Array = layout["bounds"]
	var w := int(float(bounds[2]) / _wear_step)
	var h := int(float(bounds[3]) / _wear_step)
	_wear_image = Image.create_empty(w, h, false, Image.FORMAT_R8)
	_wear_image.fill(Color(0, 0, 0))
	_wear_texture = ImageTexture.create_from_image(_wear_image)
	_wear_rect = Vector4(bounds[0], bounds[1], 1.0 / (w * _wear_step), 1.0 / (h * _wear_step))


func _wear_size() -> Vector2i:
	return _wear_image.get_size()


## Grass, flowers, ferns and bushes that stand up off the ground, in squares
## that the video card can skip when they are off screen.
func _add_tufts() -> void:
	var spec: Dictionary = layout.get("tufts", {})
	if spec.is_empty():
		return
	var atlas: Texture2D = load("res://assets/world/tufts.png")
	var parts: Array = []
	for p: Array in spec.get("parts", []):
		parts.append(Vector4(p[0], p[1], p[2], p[3]))
	var raw := Marshalls.base64_to_raw(spec["data"])
	var bounds: Array = layout["bounds"]
	var side := float(layout["chunk"])
	var stride := 7                          # x i16, y i16, id u8, scale u8, phase u8
	var items := PackedInt32Array()
	var current := Vector2i(-1, -1)
	var centre := Vector2.ZERO
	var back := Node2D.new()
	back.z_index = -7                        # above the ground details, under everything else
	add_child(back)

	_tuft_material = ShaderMaterial.new()
	_tuft_material.shader = TuftShader
	_tuft_material.set_shader_parameter("wear_tex", _wear_texture)
	_tuft_material.set_shader_parameter("wear_rect", _wear_rect)

	for i in range(0, raw.size() - stride + 1, stride):
		var x := raw.decode_s16(i)
		var y := raw.decode_s16(i + 2)
		var key := Vector2i(floori((x - float(bounds[0])) / side), floori((y - float(bounds[1])) / side))
		if key != current or items.is_empty():
			if items.size() > 0:
				_tuft_chunks.append(_tuft_node(atlas, parts, spec, items, centre, back))
				items = PackedInt32Array()
			current = key
			centre = Vector2(bounds[0] + (key.x + 0.5) * side, bounds[1] + (key.y + 0.5) * side)
		items.append_array([x, y, raw.decode_u8(i + 4), raw.decode_u8(i + 5), raw.decode_u8(i + 6)])
	if items.size() > 0:
		_tuft_chunks.append(_tuft_node(atlas, parts, spec, items, centre, back))

	_tuft_front = TuftFront.new()
	_tuft_front.chunks = _tuft_chunks
	_tuft_front.z_index = 6
	# the front blades are the same grass, so they take the same shader: without
	# it the node draws the vertex data (blade height, phase, root) as colours —
	# that was the blue grass on the first frames
	_tuft_front.material = _tuft_material
	add_child(_tuft_front)


func _tuft_node(atlas: Texture2D, parts: Array, spec: Dictionary, items: PackedInt32Array,
		centre: Vector2, parent: Node) -> Node2D:
	var chunk := TuftChunk.new()
	chunk.atlas = atlas
	chunk.items = items
	chunk.parts = parts
	chunk.cols = int(spec["cols"])
	chunk.anchor = _vec(spec["anchor"])
	chunk.pixel = float(spec["scale"])
	chunk.cell = Vector2(float(spec["cell"]), float(spec.get("height", spec["cell"])))
	chunk.centre = centre
	chunk.position = centre
	chunk.material = _tuft_material
	parent.add_child(chunk)
	return chunk


## Where the boots are: the blades near them lean away, and the ground under
## them wears bare little by little.
func _tuft_uniforms(delta: float) -> void:
	if _tuft_material == null or _player == null:
		return
	if _tuft_front != null and _tuft_front.player == null:
		_tuft_front.player = _player        # the people are made after the grass
	var foot: Vector2 = _player.position
	_tuft_material.set_shader_parameter("foot", foot)
	var nearest := Vector2(-99999, -99999)
	var best := 520.0 * 520.0
	for npc in _npcs:
		var node: Node2D = npc["node"]
		if npc["hidden"]:
			continue
		var d: float = node.position.distance_squared_to(foot)
		if d < best:
			best = d
			nearest = node.position
	_tuft_material.set_shader_parameter("foot2", nearest)
	# the worn patches
	_wear_next -= delta
	if _wear_dirty and _wear_next <= 0.0:
		_wear_texture.update(_wear_image)
		_wear_dirty = false
		_wear_next = 0.25


## Adds a little wear under somebody's boots.
func _wear_paint(at: Vector2, amount: float) -> void:
	var size := _wear_size()
	var i := int((at.x - _wear_rect.x) / _wear_step)
	var j := int((at.y - _wear_rect.y) / _wear_step)
	if i < 0 or j < 0 or i >= size.x or j >= size.y:
		return
	var was := _wear_image.get_pixel(i, j).r
	_wear_peak = maxf(_wear_peak, minf(1.0, was + amount))
	if was >= 1.0:
		return
	_wear_image.set_pixel(i, j, Color(minf(1.0, was + amount), 0, 0, 1))
	_wear_dirty = true


## People walking wear the grass down; it grows back slowly, day by day.
func _trample(delta: float) -> void:
	var walking: bool = _player.is_walking() and not _is_busy()
	var rate := (0.34 if _player.running_now else 0.19) if walking else 0.0
	if rate > 0.0:
		_wear_paint(_player.position, rate * delta)
		# the shoulders of the track, so the path is wider than one boot
		_wear_paint(_player.position + Vector2(14, 0), rate * delta * 0.45)
		_wear_paint(_player.position + Vector2(-14, 0), rate * delta * 0.45)
	for npc in _npcs:
		if npc["hidden"]:
			continue
		var node: Node2D = npc["node"]
		if not node.is_walking():
			continue
		if node.position.distance_squared_to(_player.position) > 900.0 * 900.0:
			continue
		_wear_paint(node.position, 0.05 * delta)


## A new day: the grass comes back a little.
func _wear_regrow() -> void:
	var size := _wear_size()
	for j in size.y:
		for i in size.x:
			var v := _wear_image.get_pixel(i, j).r
			if v > 0.02:
				_wear_image.set_pixel(i, j, Color(v * 0.88, 0, 0, 1))
	_wear_dirty = true


func _wear_save() -> String:
	return Marshalls.raw_to_base64(_wear_image.get_data())


func _wear_load(text: String) -> void:
	if text.is_empty():
		return
	var raw := Marshalls.base64_to_raw(text)
	if raw.size() != _wear_image.get_data().size():
		return
	_wear_image.set_data(_wear_image.get_width(), _wear_image.get_height(), false, Image.FORMAT_R8, raw)
	_wear_texture.update(_wear_image)


func _add_objects() -> void:
	var textures := {}
	for o: Dictionary in layout["objects"]:
		var kind: String = o["sprite"]
		var meta: Dictionary = world_meta[kind]
		if not textures.has(kind):
			textures[kind] = load("res://assets/sprites/world/%s.png" % kind)
		var tex: Texture2D = textures[kind]
		var s: float = float(meta["scale"]) * float(o.get("scale", 1.0))
		var anchor := _vec(meta["anchor"])
		var flip: bool = o.get("flip", false)

		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.flip_h = flip
		sprite.offset = Vector2(anchor.x - tex.get_width() if flip else -anchor.x, -anchor.y)
		sprite.scale = Vector2(s, s)
		sprite.position = iso(_vec(o["at"]))
		if kind in ["pine", "birch", "bush"]:
			sprite.material = _sway
		_scenery.add_child(sprite)

		var f: Array = o["foot"]
		var index := _nodes.size()
		_kinds.append(kind)
		_nodes.append(sprite)
		_foots.append(Rect2(f[0], f[1], f[2] - f[0], f[3] - f[1]))
		_rects.append(Rect2(sprite.position + sprite.offset * s, tex.get_size() * s))
		for cell in _cells(_rects[index]):
			if not _buckets.has(cell):
				_buckets[cell] = []
			_buckets[cell].append(index)

		if o.has("lit"):
			_add_lights(kind, meta, sprite, s, flip, o["lit"])
		if kind == "campfire" and o.get("burn", false):
			_add_fire(sprite, s)


## A light of the scenery; `group` says at what hours it burns.
func _light(at: Vector2, color: Color, size: float, energy: float, group: String) -> PointLight2D:
	var light := _make_light(at, color, size, energy)
	light.set_meta("group", group)
	_lights.append(light)
	return light


func _make_light(at: Vector2, color: Color, size: float, energy: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = _glow
	light.color = color
	light.position = at
	light.texture_scale = size
	light.energy = energy
	light.range_z_min = -4096
	light.range_z_max = 4096
	light.set_meta("energy", energy)
	light.set_meta("reach", 264.0 * size)     # how far this lamp is felt, world px
	light.shadow_enabled = true               # real shadows: walls and trunks block it
	light.shadow_filter = PointLight2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 2.0
	light.shadow_color = Color(0.06, 0.04, 0.12, 0.82)
	add_child(light)
	return light


func _halo(parent: Node2D, at: Vector2, color: Color, alpha: float, size: float, group: String) -> void:
	var halo := Sprite2D.new()
	halo.texture = _glow
	halo.material = _additive
	halo.position = at
	halo.modulate = Color(color, alpha)
	halo.scale = Vector2.ONE * (size / 256.0)
	halo.set_meta("group", group)
	halo.set_meta("reach", size * 0.75)      # how far its edge can spill
	_halos.append(halo)
	parent.add_child(halo)


func _add_lights(kind: String, meta: Dictionary, sprite: Sprite2D, s: float, flip: bool, lit: Array) -> void:
	var is_lamp := kind == "lamp"
	var color := COLD if kind == "oldhouse" else WARM
	var group := "window"
	if is_lamp or kind == "stage":
		group = "lamp"
	elif kind == "oldhouse":
		group = "house"
	elif kind == "watertower":
		group = "eerie"
	for index in lit:
		var local := _vec(meta["glows"][int(index)]) - _vec(meta["anchor"])
		if flip:
			local.x = -local.x
		if kind == "stage":
			_halo(sprite, local, color, 0.5, 24.0 / s, group)
			continue
		var at := Vector2(sprite.position.x + local.x * s, sprite.position.y - 12.0) if is_lamp \
				else sprite.position + local * s + Vector2(6, 16)
		_light(at, color, 1.25 if is_lamp else 0.66, 1.2 if is_lamp else 0.85, group)
		_halo(sprite, local, color, 0.55 if is_lamp else 0.22, (60.0 if is_lamp else 46.0) / s, group)
	if kind == "stage":
		_light(sprite.position + Vector2(0, -48), WARM, 1.7, 0.75, group)


func _add_fire(sprite: Sprite2D, s: float) -> void:
	var fire := Ambience.new()
	fire.kind = "fire"
	fire.scale = Vector2.ONE * 1.2 / s
	fire.position = Vector2(0, -6) / s
	sprite.add_child(fire)
	_flames.append(fire)
	_light(sprite.position + Vector2(0, -14), Color(1.0, 0.58, 0.28), 1.9, 1.35, "fire")
	_halo(sprite, Vector2(0, -24) / s, Color(1.0, 0.55, 0.25), 0.4, 140.0 / s, "fire")


func _add_people() -> void:
	var shadow := _radial([0.0, 0.6, 1.0], [Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)], 1.0)

	_player = Actor.new()
	_player.visibility_layer = 2           # on the map people are shown as marks
	_scenery.add_child(_player)
	_player.setup("valerka", figure_meta["valerka"], shadow)
	_self_shadow(_player)
	_player.title = "Валерка"
	_place_actor(_player, _vec(layout["spawn"]))
	_player.face(Vector2(1, 1))

	for data: Dictionary in layout["npcs"]:
		var actor: Node2D = Actor.new()
		actor.visibility_layer = 2
		_scenery.add_child(actor)
		actor.setup(data["id"], figure_meta[data["id"]], shadow)
		_self_shadow(actor)
		actor.title = data["name"]
		var route: Array = data["route"]
		var start := Vector2(route[0][0], route[0][1])
		_place_actor(actor, grid.center(grid.nearest_free(grid.cell_of(start))))
		actor.face(Vector2(-1, 1) if data["id"] == "lyovka" else Vector2(1, 1))
		var night_stops: Array = NIGHT_ROUTES.get(data["id"], CastNight.NIGHT.get(data["id"], []))
		var night: Array = night_stops.map(func(p: Array) -> Array:
				var t := untile(Vector2(p[0], p[1]))
				return [t.x, t.y, p[2]])
		_npcs.append({"node": actor, "id": data["id"], "route": route, "night": night,
				"speed": float(data["speed"]), "leg": 0, "wait": float(route[0][2]), "path": [], "hidden": false})

	var pole: Node2D = FlagPole.new()
	var at := _vec(layout["flag"])
	pole.position = iso(at)
	_scenery.add_child(pole)
	_flag = {"node": pole, "foot": Rect2(at - Vector2(0.2, 0.2), Vector2(0.4, 0.4)),
			"rect": Rect2(pole.position + Vector2(-12, -164), Vector2(58, 170))}


func _add_ambience() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var river: Array = layout["river"]
	var half: float = layout["river_half"]

	var glints := PackedVector2Array()
	var flies := PackedVector2Array()
	for i in river.size() - 1:
		var a := Vector2(river[i][0], river[i][1])
		var b := Vector2(river[i + 1][0], river[i + 1][1])
		for k in int(a.distance_to(b) / 9.0):
			var p := a.lerp(b, rng.randf()) + Vector2(0, rng.randf_range(-half, half) * 0.4)
			if not grid.is_free_cell(grid.cell_of(untile(p))):
				glints.append(p)
		for k in int(a.distance_to(b) / 90.0):
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			flies.append(a.lerp(b, rng.randf()) + Vector2(0, side * half * rng.randf_range(0.45, 0.75) - 16.0))
	for swarm: Array in layout["fireflies"]:
		for i in int(swarm[4]):
			flies.append(Vector2(swarm[0], swarm[1])
					+ Vector2(rng.randf_range(-swarm[2], swarm[2]), rng.randf_range(-swarm[3], swarm[3])))

	for spec: Array in [["water", glints, -9], ["fireflies", flies, 10]]:
		var node := Ambience.new()
		node.kind = spec[0]
		node.points = spec[1]
		var phases := PackedFloat32Array()
		for i in node.points.size():
			phases.append(rng.randf() * TAU)
		node.phases = phases
		node.z_index = spec[2]
		add_child(node)
		if spec[0] == "fireflies":
			_fireflies = node

	_sparkles = Ambience.new()
	_sparkles.kind = "sparkle"
	_sparkles.z_index = 9
	_sparkles.visibility_layer = 2
	add_child(_sparkles)

	_marker.z_index = -7
	_marker.draw.connect(func() -> void:
		var a := clampf(_marker_life, 0.0, 1.0)
		_marker.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		_marker.draw_arc(Vector2.ZERO, 9.0 + 5.0 * maxf(0.0, _marker_life - 1.0), 0.0, TAU, 28,
				Color(0.95, 0.85, 0.62, 0.8 * a), 2.0, true))
	add_child(_marker)


func _add_atmosphere() -> void:
	_tint.color = DUSK
	add_child(_tint)

	for key: String in ["ctl_a", "noise"]:
		_fog_paint.set_shader_parameter(key, load("res://assets/world/%s.png" % key))
	_fog_paint.shader = FogShader
	_fog_paint.set_shader_parameter("bounds", _vec4(layout["bounds"]))
	_fog_paint.set_shader_parameter("swamp", _vec4(layout["ground"]["swamp"]))
	_fog.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	_fog.material = _fog_paint
	_fog.z_index = 8
	_fog.visibility_layer = 2
	add_child(_fog)

	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var dark := Color(0.05, 0.03, 0.12)
	_vignette.texture = _radial([0.0, 0.5, 1.0], [Color(dark, 0.0), Color(dark, 0.03), Color(dark, 0.6)], 1.25)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_vignette)

	var gloom := CanvasLayer.new()          # the world away from the lamps goes darker
	gloom.layer = 4
	add_child(gloom)
	var multiply := CanvasItemMaterial.new()
	multiply.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_dim.material = multiply
	_dim.color = Color.WHITE
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gloom.add_child(_dim)


## A person standing in the lamplight has a shadow of his own.
func _self_shadow(actor: Node2D) -> void:
	var poly := OccluderPolygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(-6, -3), Vector2(5, -3), Vector2(6, 2), Vector2(-5, 2)])
	var node := LightOccluder2D.new()
	node.occluder = poly
	actor.add_child(node)


## Walls, trunks and people stop the lamplight: that is what makes a shadow.
func _occluder(points: PackedVector2Array, at: Vector2) -> void:
	var poly := OccluderPolygon2D.new()
	poly.polygon = points
	var node := LightOccluder2D.new()
	node.occluder = poly
	node.position = at
	add_child(node)


## A box in tile space, turned into a shadow-casting quad on the ground.
func _occlude_rect(foot: Rect2) -> void:
	var corners := [foot.position, Vector2(foot.end.x, foot.position.y), foot.end,
			Vector2(foot.position.x, foot.end.y)]
	var quad := PackedVector2Array()
	for c: Vector2 in corners:
		quad.append(iso(c))
	_occluder(quad, Vector2.ZERO)


func _occlude_blob(at: Vector2, radius: float) -> void:
	var ring := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		ring.append(Vector2(cos(a), sin(a) * 0.55) * radius)
	_occluder(ring, at)


## Everything solid near a lamp gets an occluder; trees only where a lamp can
## reach them, or the shadow map would cost more than the picture is worth.
func _add_occluders() -> void:
	var lamps: Array[Vector2] = []
	for light in _lights:
		lamps.append(light.position)
	for light: PointLight2D in [_torch, _aura]:
		lamps.append(light.position)
	var spots: Array[Vector2] = lamps.duplicate()
	for area: Dictionary in layout["areas"]:                    # the camp itself, where people walk
		spots.append(_vec(area["at"]))
	var near_spot := func(at: Vector2) -> bool:
		for p in spots:
			if p.distance_to(at) < 420.0:
				return true
		return false
	for i in _nodes.size():
		var kind: String = _kinds[i]
		var meta: Dictionary = world_meta[kind]
		var at: Vector2 = _nodes[i].position
		var foot: Rect2 = _foots[i]
		if meta.get("box", false) and foot.get_area() > 2.0:
			_occlude_rect(foot)
			continue
		if kind in ["pine", "birch", "bush"] and near_spot.call(at):
			_occlude_blob(at, 7.0)


## How much light falls on Valerka right now: 0 in the dark, 1 under a lamp.
func _lit_here() -> float:
	var at: Vector2 = _player.position + Vector2(0, -20)
	var best := 0.0
	for light in _lights:
		if not light.enabled:
			continue
		var reach: float = float(light.get_meta("reach", 240.0))
		var d: float = light.position.distance_to(at)
		best = maxf(best, light.energy * (1.0 - smoothstep(reach * 0.2, reach, d)))
	for light: PointLight2D in [_torch, _aura]:
		if light.enabled:
			best = maxf(best, light.energy * (1.0 if light == _aura else 0.9))
	return clampf(best, 0.0, 1.0)


## Little puffs of dust (or bits of grass) under the boots.
func _add_dust() -> void:
	for i in 14:
		var puff := Sprite2D.new()
		puff.texture = _glow
		puff.modulate = Color(0, 0, 0, 0)
		puff.z_index = -6
		puff.visible = false
		add_child(puff)
		_dust.append(puff)
		_dust_life.append(0.0)
		_dust_at.append(Vector2.ZERO)


func _kick_dust(running: bool) -> void:
	for i in _dust.size():
		if _dust_life[i] > 0.0:
			continue
		var foot: Vector2 = _player.position + Vector2(randf_range(-3.0, 3.0), randf_range(-1.0, 2.0))
		_dust_life[i] = 0.55 if running else 0.42
		_dust_at[i] = foot
		_dust[i].position = foot
		_dust[i].visible = true
		_dust[i].scale = Vector2.ONE * (0.09 if running else 0.07)
		var sandy := Color(0.72, 0.62, 0.52, 0.5) if randf() < 0.6 else Color(0.52, 0.58, 0.48, 0.45)
		_dust[i].modulate = Color(sandy, 0.0)
		return


func _update_dust(delta: float) -> void:
	for i in _dust.size():
		if _dust_life[i] <= 0.0:
			continue
		_dust_life[i] -= delta
		var age: float = 1.0 - clampf(_dust_life[i] / 0.5, 0.0, 1.0)
		_dust[i].position = _dust_at[i] + Vector2(0, -age * 5.0)
		_dust[i].scale = Vector2.ONE * (0.07 + age * 0.10)
		_dust[i].modulate.a = (1.0 - age) * 0.45
		if _dust_life[i] <= 0.0:
			_dust[i].visible = false


## A beam with a little glow around the hand, pointing along +x.
func _cone_texture() -> ImageTexture:
	var side := 256
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var half := side * 0.5
	for y in side:
		for x in side:
			var d := Vector2(x + 0.5 - half, y + 0.5 - half) / half
			var r := d.length()
			if r >= 1.0:
				continue
			var spread := 1.0 - smoothstep(0.26, 0.58, absf(d.angle()))
			var reach := (1.0 - smoothstep(0.3, 1.0, r)) * smoothstep(0.0, 0.12, r)
			var glow := 0.55 * (1.0 - smoothstep(0.02, 0.2, r))
			image.set_pixel(x, y, Color(1, 1, 1, maxf(spread * reach, glow)))
	return ImageTexture.create_from_image(image)


func _add_torches() -> void:
	var cone := _cone_texture()
	_torch = _make_light(Vector2.ZERO, Color(1.0, 0.93, 0.78), 1.0, 1.0)
	_torch.texture = cone
	_aura = _make_light(Vector2.ZERO, Color(0.80, 0.78, 1.0), 0.8, 0.3)
	_beam = _make_light(Vector2.ZERO, Color(1.0, 0.76, 0.45), 1.0, 0.9)
	_beam.texture = cone
	_lantern = _make_light(Vector2.ZERO, Color(1.0, 0.72, 0.42), 0.55, 0.6)
	for light in [_torch, _aura, _beam, _lantern]:
		light.enabled = false


func _place_spots() -> void:
	var snap := func(world: Vector2) -> Vector2:
		return grid.center(grid.nearest_free(grid.cell_of(untile(world))))
	for id: String in Story.CLUES:
		_spots[id] = snap.call(_vec(Story.CLUES[id]["at"]))
	_bed = snap.call(BED)
	_place_doors()


## Every building that has an interior gets a door to walk through.
func _place_doors() -> void:
	_door_spots.clear()
	var seen := {}
	for o: Dictionary in layout["objects"]:
		var sprite: String = String(o["sprite"])
		var kind := ""
		if sprite.begins_with("dorm"):
			kind = "dorm"
		elif Rooms.LAYOUTS.has(sprite):
			kind = sprite
		if kind == "":
			continue
		var index := int(seen.get(kind, 0))
		seen[kind] = index + 1
		var at: Array = o["at"]
		var tile := Vector2.ZERO
		var found := false
		for step in [1.2, 1.7, 2.2, 2.7, 3.2, 3.8, 4.4]:
			var probe: Vector2 = untile(iso(Vector2(float(at[0]) + float(step) * 0.55,
					float(at[1]) + float(step) * 0.55)))
			var cell: Vector2i = grid.nearest_free(grid.cell_of(probe))
			if cell.x < 0:
				continue
			var spot: Vector2 = grid.center(cell)
			if spot.distance_to(probe) < 0.9 and grid.is_free(spot, 0.3):
				tile = spot
				found = true
				break
		if not found:
			continue
		_door_spots.append({"kind": "door", "room": kind, "index": index, "at": tile,
				"name": String(Rooms.LAYOUTS[kind]["name"])})


## Steps through the door: the camp fades and the room stands around Valerka.
func _enter(kind: String, from_tile: Vector2, index := 0) -> void:
	if _hud.in_dialogue() or _asleep or _inside != "":
		return
	var room: Dictionary = _rooms.room(kind, index)
	_door_back = from_tile
	_hud.hide_prompt()
	_path.clear()
	_goal = {}
	var step_in := func() -> void:
		_inside = kind
		_room = room
		if (room["node"] as Node2D).get_parent() == null:
			_room_layer.add_child(room["node"])
		if _player.get_parent() != null:
			_player.get_parent().remove_child(_player)
			(room["node"] as Node2D).add_child(_player)
		grid = room["grid"]
		_place_actor(_player, room["spawn"])
		_player.face(Vector2(1, 1))
		var box: Rect2 = room["bounds"]
		_camera.limit_left = int(box.position.x)
		_camera.limit_top = int(box.position.y)
		_camera.limit_right = int(box.position.x + box.size.x)
		_camera.limit_bottom = int(box.position.y + box.size.y)
		_camera.position = _player.position + CAMERA_LIFT
		_camera.zoom = Vector2(ZOOM, ZOOM)
	var done := func() -> void:
		_hud.banner(String(room["name"]), "внутри")
	_hud.fade(step_in, done)


func _leave_room() -> void:
	if _inside == "" or _hud.in_dialogue():
		return
	_hud.hide_prompt()
	_path.clear()
	_goal = {}
	var step_out := func() -> void:
		_inside = ""
		_room = {}
		if _player.get_parent() != null:
			_player.get_parent().remove_child(_player)
			_scenery.add_child(_player)
		grid = _camp_grid
		_place_actor(_player, _door_back + Vector2(0.2, 0.4))
		var back := _camp_limits
		_camera.limit_left = int(back.position.x)
		_camera.limit_top = int(back.position.y)
		_camera.limit_right = int(back.position.x + back.size.x)
		_camera.limit_bottom = int(back.position.y + back.size.y)
		_camera.position = _player.position + CAMERA_LIFT
	var done := func() -> void:
		_hud.banner("Лагерь", "«Буревестник»")
	_hud.fade(step_out, done)


## A drawer or a note inside the room.
func _use_spot(spot: Dictionary) -> void:
	spot["taken"] = true
	_player.face(iso(spot["at"]) - _player.position + Vector2(0, -1))
	var label := String(spot["label"])
	if String(spot["kind"]) == "drawer":
		if randf() < 0.28:
			_hud.open_dialogue([["valerka", "Валерка", "%s: пусто. Только пыль и чужие письма." % label, "base"]])
			return
		var what: String = _alife.loot(_alife.stolen)
		_alife.stolen += 1
		_alife.rate(-2.5, "Порылся в чужом ящике", _day.day, _day.clock_text())
		_story.note(_day.day, _day.clock_text(), "%s: забрал %s." % [label, what])
		_hud.open_dialogue([["valerka", "Валерка", "%s. Внутри — %s." % [label, what], "base"]])
	else:
		_story.note(_day.day, _day.clock_text(), "%s: %s." % [label, _spot_text(String(_room.get("kind", "")))])
		_hud.open_dialogue([["valerka", "Валерка", _spot_text(String(_room.get("kind", ""))), "worry"]])
	_after_dialogue = func() -> void: _save()


func _spot_text(kind: String) -> String:
	match kind:
		"canteen":
			return "Плита ещё тёплая, а на полу — мокрые следы. Кто-то ходил тут босиком, и не один раз."
		"club":
			return "За кулисами пахнет пылью и гарью. На доске с фотографиями свежие крестики, нарисованные углём."
		"medpoint":
			return "Журнал открыт на середине. Половина страниц вырвана, а на обороте — мокрое пятно, похожее на ладонь."
		"staffhouse":
			return "В папке — списки отряда. Три фамилии обведены карандашом и перечёркнуты."
		"shed":
			return "Ящики с гвоздями, старые сети, канистры. В углу — мокрый след, будто кто-то вылез из воды и обсох."
		_:
			return "В палате пахнет мастикой и чужими подушками. На стене — расписание, где кто-то стёр два имени."


# ----------------------------------------------------------------- game loop

# ------------------------------------------------------------------ scenes

## Раз в кадр: не пора ли играть сцену первого акта. Сцены ждут, пока игрок
## свободен, — они не выдёргивают его из разговора или из комнаты.
func _tick_act() -> void:
	if _act1 == null or _cut == null or _cut.active or _asleep or _hud.title_open():
		return
	if _hud.in_dialogue() or _hud.journal_open() or _hud.map_open() or _inside != "":
		return
	var minutes := int(_day.minutes)
	var next: String = _act1.tick(_story, _day.day, minutes, _night)
	if next == "":
		return
	_play_scene(next)


func _play_scene(id: String) -> void:
	var scenes: Dictionary = Act1Scenes.SCENES
	if not scenes.has(id):
		return
	_beat = id
	if _player.has_method("stop"):
		_player.call("stop")
	_cut.play(scenes[id], self)


## Сцена закончилась: смотрим, что она изменила в лагере.
func _on_scene_done() -> void:
	if _beat != "":
		_story.flags[_beat + "_done"] = true
	match _beat:
		"intro":
			_story.note(_day.day, _day.clock_text(), "Смена началась. За речку — ни шагу. Так сказали в первый же день.")
			_hud.banner("Глава первая", "Смена")
		"lineup":
			_story.note(_day.day, _day.clock_text(), "На линейке трое «отличников» стоят слишком ровно. Все — из одной палаты.")
		"fire":
			_story.note(_day.day, _day.clock_text(), "У костра Игорь запретил ходить за речку и звать кого-то ночью. Он боится воды.")
		"night1":
			_story.note(_day.day, _day.clock_text(), "Ночью горела свеча в башне, а кровать Лёвки была пуста. Мокрый след на подоконнике.")
			_story.note(_day.day, _day.clock_text(), "Кто-то говорил со мной из темноты. Он спросил, вижу ли я его.")
			_alife.rate(-6.0, "Ночь без сна", _day.day, _day.clock_text())
			_day.sleep()
			_reset_npcs()
			_save()
		"dawn":
			_story.flags["lyovka_changed"] = true
			_story.note(_day.day, _day.clock_text(), "Лёвка вернулся утром. Обувь вычищена, одеяло сложено, улыбка ровная.")
		"finale":
			_story.flags["act1_done"] = true
			_story.note(_day.day, _day.clock_text(), "Я не позвал его. Он сказал, что умеет ждать. Свет зажёгся в Лёвкиной палате.")
			_hud.banner("Конец первой главы", "Дальше — вторая смена")
			_save()
	_beat = ""


func _is_busy() -> bool:
	return _hud.in_dialogue() or _hud.map_open() or _hud.journal_open() or _hud.title_open() or _asleep \
			or (_cut != null and _cut.active)


## Shadows are the dear part of 2D lighting: only the few lamps around the
## player keep them, the rest light the scene without casting.
var _light_cull := true
const SHADOW_RANGE := 640.0

var _hud_stamp := ""
var _fps_label: Label
var _fps_tick := 0.0

var _perf_left := 0.0
var _perf_frames := 0
var _perf_time := 0.0
var _perf_worst := 0.0
var _prof := false
var _prof_acc := {}
var _prof_t0 := 0


func _mark(name: String) -> void:
	if _prof:
		var now := Time.get_ticks_usec()
		_prof_acc[name] = int(_prof_acc.get(name, 0)) + (now - _prof_t0)
		_prof_t0 = now


func _process(delta: float) -> void:
	if _perf_left > 0.0:
		_perf_left -= delta
		_perf_frames += 1
		_perf_time += delta
		_perf_worst = maxf(_perf_worst, delta)
		if _perf_left <= 0.0:
			_report_perf()
			get_tree().quit()
	delta = minf(delta, 0.05)
	_time += delta
	if not _is_busy():       # the clock stands still while something is being read
		for entry: Array in _day.advance(delta):
			_announce(entry)
	if _alife.expelled and not _expelled:
		_expel()
	if _after_dialogue.is_valid() and not _hud.in_dialogue():
		var next := _after_dialogue
		_after_dialogue = Callable()
		next.call()
	if _day.day != _last_day:
		_last_day = _day.day
		_wear_regrow()                      # the grass comes back overnight
	if _mode != _mode_now():
		_set_mode(_mode_now())
	_apply_light()
	_tick_act()

	if _marker_life > 0.0:
		_marker_life -= delta * 1.4
		_marker.queue_redraw()

	var busy := _is_busy()
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	var moved := 0.0 if busy else _move_player(delta)
	_player.animate(delta, moved, _player_fast)
	_mark("_player")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_move_npcs(delta)
	_mark("_move_npcs")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_sort_people()
	_mark("_sort_people")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_fade_occluders(delta)
	_mark("_fade_occluders")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_follow_camera(delta)
	_mark("_follow_camera")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_bend_grass()
	_mark("_bend_grass")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_tuft_uniforms(delta)
	_mark("_tuft_uniforms")
	if not busy and _inside == "":
		_trample(delta)
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_update_dust(delta)
	_mark("_update_dust")
	var step := int(_player.step_phase() * 2.0)
	if step != _last_step:
		if _player.is_walking():
			_kick_dust(_player.running_now)
			_sound.step(_ground_kind(_player.position), _player.position,
					3.0 if _player.running_now else -3.0, 1.08 if _player.running_now else 1.0)
		_last_step = step
	_sound.mood(_day.darkness(), _player.is_walking())
	if _walk_debug:
		_walk_debug.focus = _player.position
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_maybe_creak(delta)
	_mark("_maybe_creak")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_update_torches(delta)
	_mark("_update_torches")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_update_mist()
	_mark("_update_mist")
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_update_sparkles()
	_mark("_update_sparkles")
	if not busy:
		_prof_t0 = Time.get_ticks_usec() if _prof else 0
		_update_prompt()
		_update_area()
		_night_watch(delta)
		_mark("_prompts")
	else:
		_hud.hide_prompt()
	var clock := "%d|%s|%s|%d" % [_day.day, _day.clock_text(), _day.activity(), _story.clue_count()]
	if clock != _hud_stamp:
		_hud_stamp = clock
		_hud.set_clock(_day.day, _day.clock_text(), _day.activity(),
				"улики %d из %d" % [_story.clue_count(), Story.CLUES.size()])
	_hud.set_torch(_day.darkness() > 0.2 or _torch_on(), _torch_on())
	if _persist and not _is_busy():
		_save_in -= delta
		if _save_in <= 0.0:
			_save()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	if _hud.title_open():
		if (key and key.pressed and not key.echo) or (click and click.pressed):
			_start(key != null and key.physical_keycode == KEY_N)
		return
	if _asleep:
		return
	if key and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if _hud.in_dialogue():
					_hud.advance()
				elif not _is_busy():
					_act()
			KEY_M, KEY_TAB:
				_toggle_map()
			KEY_J:
				_toggle_journal()
			KEY_F3:
				_fps_label.visible = not _fps_label.visible
			KEY_F:
				_toggle_torch()
			KEY_LEFT:
				_hud.journal_turn(-1)
			KEY_RIGHT:
				_hud.journal_turn(1)
			KEY_ESCAPE:
				_hud.close_map()
				_hud.close_journal()
			KEY_EQUAL, KEY_KP_ADD:
				_zoom(1.15)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom(1.0 / 1.15)
	elif click and click.pressed:
		if click.button_index == MOUSE_BUTTON_LEFT:
			if _hud.in_dialogue():
				_hud.advance()
			elif not _is_busy():
				_walk_to(get_global_mouse_position(), click.double_click)


## The grass leans away from the boots, but only the squares around them need
## to know where the boots are.
func _bend_grass() -> void:
	if _inside != "":
		return
	var foot: Vector2 = _player.position
	var reach := 320.0
	for chunk: Node2D in _decal_chunks:
		if chunk.material == null:
			continue
		if chunk.centre.distance_squared_to(foot) > reach * reach:
			continue
		(chunk.material as ShaderMaterial).set_shader_parameter("foot", foot)



func _zoom(factor: float) -> void:
	_zoom_level = clampf(_zoom_level * factor, ZOOM_RANGE.x, ZOOM_RANGE.y)


## The closer the view, the bigger the player: in a tall or a narrow window the
## canvas grows and a fixed zoom would shrink him, so the zoom leans in instead.
func _min_zoom() -> float:
	var who := 66.0
	if _player != null and _player.height > 0.0:
		who = _player.height * INK     # the drawing sits a little inside its frame
	return get_viewport_rect().size.y * MIN_SHARE / who


func _follow_camera(delta: float) -> void:
	var title: bool = _hud.title_open()
	var talk: bool = _hud.in_dialogue() and not _partner.is_empty()
	_cinema = lerpf(_cinema, 1.0 if talk else 0.0, 1.0 - exp(-delta * 2.4))
	var target := _player.position + CAMERA_LIFT
	if talk:                                     # the shot moves onto the pair
		var other: Node2D = _partner["node"]
		target = _player.position.lerp(other.position, 0.42) + CAMERA_LIFT * 0.55
	if title:
		target = iso(Vector2(14.0, 14.0)) + Vector2(sin(_time * 0.09) * 520.0, cos(_time * 0.07) * 200.0)
	var k := 1.0 - exp(-delta * (1.2 if title else 7.0))
	_camera.position = _camera.position.lerp(target, k)
	if not title and _player.is_walking():      # a quiet sway in time with the boots, no shaking
		var p: float = _player.step_phase() * TAU
		var amp := 0.75 if _player.running_now else 0.35
		_sway_smooth = _sway_smooth.lerp(Vector2(sin(p) * amp * 0.6, -absf(sin(p)) * amp), 1.0 - exp(-delta * 6.0))
		_camera.position += _sway_smooth
	if _cut != null and _cut.active and _cut.cam_held:      # a scene is driving the camera
		var shot: Vector2 = _cut.cam_target
		var kk := 1.0 - exp(-delta * 1.1)
		_camera.position = _camera.position.lerp(shot, kk)
		_camera.zoom = _camera.zoom.lerp(Vector2(_cut.cam_zoom, _cut.cam_zoom), 1.0 - exp(-delta * 1.2))
		return
	var zoom := TITLE_ZOOM if title else maxf(_zoom_level, _min_zoom()) + _cinema * 0.5
	_camera.zoom = _camera.zoom.lerp(Vector2(zoom, zoom), 1.0 - exp(-delta * 3.5))
	if _cinema > 0.05:                           # a nervous line shakes the shot a little
		var tense: float = _hud.tension() * _cinema
		if tense > 0.01:
			_camera.position += Vector2(sin(_time * 37.0), cos(_time * 29.0)) * tense * 2.4


## Colour of the hour, and every light at its proper strength.
## How far the picture reaches from the middle of the screen, in world pixels.
func view_rect(grow := 120.0) -> Rect2:
	var half := get_viewport_rect().size / _camera.zoom * 0.5
	return Rect2(_camera.get_screen_center_position() - half, half * 2.0).grow(grow)


func _apply_light() -> void:
	var view := view_rect(200.0)
	var centre := _camera.get_screen_center_position()
	var dark: float = _day.darkness()
	var lamps: float = _day.lamps()
	var levels := {"lamp": lamps, "window": _day.windows(), "eerie": lamps, "fire": _day.fire(),
			"house": 0.0 if _story.flags.has("finale") else lamps}
	_tint.color = _day.tint()
	for i in _lights.size():
		var light := _lights[i]
		var group: String = light.get_meta("group")
		var wobble := 1.0 + 0.05 * sin(_time * 7.0 + i * 2.1) + 0.03 * sin(_time * 23.0 + i)
		if group == "fire":
			wobble = 1.0 + 0.16 * sin(_time * 11.0) * sin(_time * 6.3) + 0.08 * sin(_time * 27.0)
		elif group == "house" or group == "eerie":
			var out := fmod(_time, 7.3) > 6.9 or fmod(_time, 11.9) > 11.75
			wobble = 0.15 if out else 1.0 + 0.18 * sin(_time * 3.0)
		var energy := float(light.get_meta("energy")) * wobble * float(levels[group])
		if not is_equal_approx(light.energy, energy):
			light.energy = energy
		# a lamp whose pool of light cannot reach the picture costs nothing:
		# no light pass, no shadow map, no fragments
		var reach := float(light.get_meta("reach"))
		# the pool of a lamp is twice its nominal reach; anything further cannot
		# touch a pixel of the picture
		var seen := true if not _light_cull else view.grow(reach).has_point(light.global_position)
		var on: bool = float(levels[group]) > 0.02 and seen
		if light.enabled != on:
			light.enabled = on
		# only the lamps around the player cast shadows: a shadow map per lamp
		# is the dearest thing in a night frame, and a lamp at the far edge of
		# the screen barely shows its own
		var shadow: bool = light.enabled and seen and light.global_position.distance_to(centre) < SHADOW_RANGE
		if light.shadow_enabled != shadow:
			light.shadow_enabled = shadow
	for halo: Sprite2D in _halos:
		var level: float = levels[halo.get_meta("group")]
		var halo_reach := float(halo.get_meta("reach", 400.0))
		halo.visible = level > 0.02 and (not _light_cull
				or view.grow(halo_reach).has_point(halo.global_position))
		halo.self_modulate.a = level
	for flame in _flames:
		flame.visible = levels["fire"] > 0.02
		flame.modulate.a = levels["fire"]
	_fireflies.modulate.a = smoothstep(0.25, 0.7, dark)
	_fireflies.visible = _fireflies.modulate.a > 0.01
	# where no lamp reaches and the pocket lamp is off, the picture itself dims
	var gloom := clampf(dark * (1.0 - _lit_here()), 0.0, 1.0)
	_dim.color = Color(1.0 - 0.42 * gloom, 1.0 - 0.38 * gloom, 1.0 - 0.20 * gloom)
	_vignette.modulate.a = lerpf(0.7, 1.5, maxf(dark * 0.6, gloom))


func _torch_on() -> bool:
	return _torch_mode == 1 or (_torch_mode == -1 and _night)


func _toggle_torch() -> void:
	if not _hud.title_open():
		_torch_mode = 0 if _torch_on() else 1


## A beam lying on the ground, seen at the angle of the camera.
func _ground_beam(at: Vector2, angle: float, size: float) -> Transform2D:
	var a := atan2(sin(angle) / GROUND_ISO, cos(angle))
	return Transform2D(Vector2(cos(a), sin(a) * GROUND_ISO) * size,
			Vector2(-sin(a), cos(a) * GROUND_ISO) * size, at)


func _update_torches(delta: float) -> void:
	var dark: float = _day.darkness()
	var title: bool = _hud.title_open()
	_aim = lerp_angle(_aim, _player.facing * PI / 4.0, 1.0 - exp(-delta * 10.0))
	_torch.enabled = _torch_on() and not title
	_torch.energy = lerpf(0.6, 1.5, dark)
	_torch.transform = _ground_beam(_player.position + Vector2(0, -6), _aim, 2.1)
	_aura.enabled = dark > 0.15 and not title
	_aura.energy = 0.46 * dark
	_aura.position = _player.position + Vector2(0, -22)

	var igor := _npc("igor")
	var on_watch: bool = _night and not igor["hidden"]
	_beam.enabled = on_watch
	_lantern.enabled = on_watch
	if on_watch:
		var node: Node2D = igor["node"]
		_beam.transform = _ground_beam(node.position + Vector2(0, -6), node.facing * PI / 4.0, 1.9)
		_lantern.position = node.position + Vector2(0, -30)


func _update_mist() -> void:
	var strength: float = _day.darkness()
	_fog.visible = strength > 0.02
	if not _fog.visible:
		return
	var view := get_viewport_rect().size / _camera.zoom + Vector2(48, 48)
	_fog.position = _camera.get_screen_center_position() - view * 0.5
	_fog.scale = view
	_fog_paint.set_shader_parameter("strength", strength)


func _update_sparkles() -> void:
	var near := PackedVector2Array()
	for id: String in _spots:
		if not id in _story.found and _story.ready_for(id, _night) and _player.tile.distance_to(_spots[id]) < 9.0:
			near.append(iso(_spots[id]) + Vector2(0, -18))
	_sparkles.points = near


# ------------------------------------------------------------------ the day

func _announce(entry: Array) -> void:
	_sound.horn()
	if entry[0] == Daytime.MORNING:
		_torch_mode = -1
		_hud.banner("День %d" % _day.day, "Подъём!")
	elif entry[0] == Daytime.LIGHTS_OUT:
		_hud.banner("Отбой", "фонарик виден издалека · F — погасить")
	elif entry[2]:
		_hud.banner(entry[1], "объявляют по громкоговорителю")


func _mode_now() -> int:
	if _day.is_night():
		return NIGHT
	for i in GATHERINGS.size():
		if _day.minutes >= GATHERINGS[i][0] and _day.minutes < GATHERINGS[i][1]:
			return i
	return ROUNDS


## People change what they do at lights out, at reveille and at a gathering.
func _set_mode(mode: int) -> void:
	_mode = mode
	_night = mode == NIGHT
	_grace = 5.0
	for npc in _npcs:
		npc["hidden"] = false
		npc["node"].visible = true
		npc["path"] = []
		npc["leg"] = -1
		npc["wait"] = 0.0


## The points a person walks between just now: [tile x, tile y, wait].
func _rounds(npc: Dictionary) -> Array:
	var id: String = npc["id"]
	var changed: bool = _alife != null and _alife.is_infected(id)
	if changed and _mode == NIGHT:            # they go down to the water instead of bed
		var river: Array = layout["river"]
		var a: Vector2 = untile(_vec(river[mini(3, river.size() - 1)]))
		var b: Vector2 = untile(_vec(river[mini(7, river.size() - 1)]))
		return [[a.x, a.y, 14.0], [b.x, b.y, 12.0]]
	if _mode == NIGHT:
		return npc["night"]
	if changed and _mode >= 0:               # and keep apart from the others by day
		var aside: Vector2 = _gathering_spot(id) + Vector2(2.6, 2.2)
		return [[aside.x, aside.y, 20.0]]
	if _mode == ROUNDS:
		return npc["route"]
	var at: Vector2 = grid.center(grid.nearest_free(grid.cell_of(_gathering_spot(id))))
	return [[at.x, at.y, 20.0]]


## Where one person stands at the gathering: listed for the old six, and on a
## ring around the middle for the rest of the camp.
func _gathering_spot(id: String) -> Vector2:
	var spots: Dictionary = GATHERINGS[_mode][3]
	if spots.has(id):
		return untile(spots[id])
	var h: int = absi(hash(id))
	var ang: float = TAU * float(h % 997) / 997.0
	var rad: float = 2.4 + float(h / 997 % 8) * 0.75
	return untile(GATHERINGS[_mode][2]) + Vector2(cos(ang), sin(ang) * 0.66) * rad


## Puts everyone where the hour wants them (after sleeping or loading).
func _reset_npcs() -> void:
	_set_mode(_mode_now())
	for npc in _npcs:
		var route := _rounds(npc)
		var start := Vector2(route[0][0], route[0][1])
		_place_actor(npc["node"], grid.center(grid.nearest_free(grid.cell_of(start))))
		npc["hidden"] = _night and route.size() == 1
		npc["node"].visible = not npc["hidden"]
		npc["leg"] = 0
		npc["wait"] = float(route[0][2])
		if _mode >= 0:
			npc["node"].face(GATHERINGS[_mode][2] - npc["node"].position)


func _npc(id: String) -> Dictionary:
	for npc in _npcs:
		if npc["id"] == id:
			return npc
	return {}


## Is there a clear line between two points of the ground (no house, no tree)?
func _in_sight(a: Vector2, b: Vector2) -> bool:
	var length := a.distance_to(b)
	var steps := int(length / 0.35)
	for k in range(1, steps):
		var along := length * k / steps
		if along > 0.6 and along < length - 0.6 and not grid.is_free_cell(grid.cell_of(a.lerp(b, float(k) / steps))):
			return false
	return true


## After lights out the counsellor sends home whoever he notices.
func _night_watch(delta: float) -> void:
	if not _night or _hud.in_dialogue() or _inside != "":
		return
	_grace -= delta
	var igor := _npc("igor")
	if _grace > 0.0 or igor["hidden"]:
		return
	var node: Node2D = igor["node"]
	var distance: float = _player.tile.distance_to(node.tile)
	if distance > 8.5:
		return
	var seen := distance < 3.0
	if not seen:
		var to: Vector2 = _player.position - node.position
		var ahead := absf(angle_difference(node.facing * PI / 4.0, to.angle())) < 0.6
		seen = (ahead and distance < 6.5) or _torch_on()     # a lit lamp gives you away
	if seen and _in_sight(node.tile, _player.tile):
		_caught(igor)


func _caught(igor: Dictionary) -> void:
	_alife.rate(-6.0, "Гулял после отбоя", _day.day, _day.clock_text())
	_grace = 8.0
	_path.clear()
	_goal = {}
	_partner = igor
	var node: Node2D = igor["node"]
	node.face(_player.position - node.position)
	_player.face(node.position - _player.position)
	_hud.open_dialogue([["igor", "Игорь", "Лагунов! Отбой был. Ты чего тут бродишь?", "base"],
			["valerka", "Валерка", "Воздухом подышать...", "worry"],
			["igor", "Игорь", "Марш в палату. Ещё раз увижу — напишу родителям.", "base"]])
	_after_dialogue = _go_to_sleep.bind("Игорь поймал меня после отбоя и отправил спать.")


## The rating hit the bottom: the counsellor and the head of the camp send him home.
func _expel() -> void:
	if _hud.in_dialogue() or _asleep:
		return
	_expelled = true
	_path.clear()
	_goal = {}
	_partner = _npc("serp")
	_player.face(iso(Vector2(14.0, 14.0)) - _player.position)
	_hud.open_dialogue([
		["serp", "Серп Иванович", "Лагунов. За смену — воровство, ночные отлучки, разговоры. Хватит.", "base"],
		["valerka", "Валерка", "Я не воровал... то есть, я верну. Честное пионерское.", "worry"],
		["serp", "Серп Иванович", "Собирай вещи. Автобус в четыре. Лагерь — не для тебя.", "base"],
		["igor", "Игорь", "Я провожу до ворот. Не задерживайся.", "base"]])
	_after_dialogue = func() -> void:
		DirAccess.remove_absolute(Story.SAVE)
		_hud.banner("Исключён из лагеря", "Пионерский рейтинг: %d. Смена окончена." % int(_alife.rating))
		_hud.fade(func() -> void:
			_saved_game = false,
		func() -> void:
			_hud.show_title(false))


## The night passes behind a dark screen; Valerka wakes at the dorm door.
func _go_to_sleep(note: String) -> void:
	_asleep = true
	_path.clear()
	_goal = {}
	_hud.hide_prompt()
	_story.note(_day.day, _day.clock_text(), note)
	var victim: String = _alife.nightly(_day.day, _disturbed)
	_disturbed = false
	if victim != "":
		_story.note(_day.day + 1, "07:10", "Утром в палате не нашли: %s. Кровать заправлена, а человека нет."
				% String(_alife.NAMES.get(victim, victim)))
	_hud.fade(func() -> void:
			_day.sleep()
			_torch_mode = -1
			_place_actor(_player, _bed)
			_player.face(Vector2(1, 1))
			_camera.position = _player.position + CAMERA_LIFT
			_reset_npcs(),
		func() -> void:
			_asleep = false
			_area = ""
			_hud.banner("День %d" % _day.day, ("Подъём!" if victim == "" else
					"Подъём! В отряде недостача: %s." % String(_alife.NAMES.get(victim, victim))))
			_save())


func _can_sleep() -> bool:
	return _day.minutes >= 21 * 60 or _day.minutes < Daytime.MORNING - 60


# -------------------------------------------------------------- new and saved

func _start(fresh: bool) -> void:
	if _saved_game:
		if fresh:
			DirAccess.remove_absolute(Story.SAVE)
		else:
			_restore()
	_hud.close_title()
	if _story.journal.is_empty():
		_story.note(_day.day, _day.clock_text(), "После ужина вышел пройтись по лагерю.")
	_save()


func _restore() -> void:
	var data: Dictionary = _story.load_save()
	if data.is_empty():
		return
	_alife.load_save(data.get("alife", {}))
	_day.minutes = float(data.get("minutes", _day.minutes))
	_day.day = int(data.get("day", 1))
	_visited = data.get("visited", {})
	_torch_mode = int(data.get("torch", -1))
	_wear_load(String(data.get("wear", "")))
	var t: Array = data.get("tile", [])
	if t.size() == 2:
		_place_actor(_player, grid.center(grid.nearest_free(grid.cell_of(Vector2(t[0], t[1])))))
	_reset_npcs()
	_grace = 6.0
	_camera.position = _player.position + CAMERA_LIFT


func _save() -> void:
	_save_in = 12.0
	if _persist and not _hud.title_open():
		_story.save({"minutes": _day.minutes, "day": _day.day, "visited": _visited, "torch": _torch_mode,
				"tile": [_door_back.x, _door_back.y] if _inside != "" else [_player.tile.x, _player.tile.y],
				"wear": _wear_save(), "alife": _alife.save()})


# ------------------------------------------------------------------ movement

func _input_vector() -> Vector2:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	return v.limit_length(1.0)


## Length of a screen displacement measured on the ground.
func _ground_length(d: Vector2) -> float:
	return Vector2(d.x, d.y / ISO_Y).length()


## Moves the player; returns the distance covered on the ground.
func _move_player(delta: float) -> float:
	var v := _input_vector()
	var shift := Input.is_physical_key_pressed(KEY_SHIFT)
	_player_fast = shift
	if v != Vector2.ZERO:
		_path.clear()
		_goal = {}
		var moved := _step(Vector2(v.x, v.y * ISO_Y) * (RUN_SPEED if shift else WALK_SPEED) * delta)
		_player.face(v)
		return moved
	if not _goal.is_empty() and _player.tile.distance_to(_goal_tile(_goal)) < _goal_reach(_goal):
		var goal := _goal
		_path.clear()
		_goal = {}
		_do(goal)
		return 0.0
	if _path.is_empty():
		if not _goal.is_empty():
			# the person walked on: follow, but not for ever
			_goal["tries"] = int(_goal.get("tries", 0)) + 1
			if _goal["kind"] == "npc" and int(_goal["tries"]) < 4 and not _goal["ref"]["hidden"]:
				_path = _route(_player.tile, _goal_tile(_goal))
			else:
				_goal = {}
		return 0.0
	_player_fast = shift or _click_run
	return _follow(_player, _path, RUN_SPEED if _player_fast else WALK_SPEED, delta)


## Keyboard step of the player with sliding along obstacles.
func _step(screen: Vector2) -> float:
	var step := untile(screen)
	var from: Vector2 = _player.tile
	var stuck: bool = not grid.is_free(from)
	for option: Vector2 in [step, Vector2(step.x, 0), Vector2(0, step.y), step.rotated(0.7), step.rotated(-0.7),
			step.rotated(1.25), step.rotated(-1.25)]:
		if option.length() < step.length() * 0.25:
			continue
		var to := from + option
		if grid.is_free(to) or (stuck and grid.is_free_cell(grid.cell_of(to))):
			_place_actor(_player, to)
			return _ground_length(iso(to) - iso(from))
	return 0.0


## Moves an actor along a path of tile positions; returns ground distance.
func _follow(actor: Node2D, path: Array, speed: float, delta: float) -> float:
	var budget := speed * delta
	var covered := 0.0
	while budget > 0.001 and not path.is_empty():
		var target: Vector2 = path[0]
		var to := iso(target) - iso(actor.tile)
		var length := to.length()
		if length < 0.5:
			path.remove_at(0)
			continue
		actor.face(to)
		var ground := _ground_length(to / length)
		var reach := budget / ground
		if reach >= length:
			_place_actor(actor, target)
			path.remove_at(0)
			budget *= 1.0 - length / reach
			covered += length * ground
		else:
			_place_actor(actor, actor.tile.lerp(target, reach / length))
			budget = 0.0
			covered += reach * ground
	return covered


func _place_actor(actor: Node2D, t: Vector2) -> void:
	actor.tile = t
	actor.position = iso(t)


func _route(from: Vector2, to: Vector2) -> Array:
	return Array(grid.path(from, to))


func _goal_tile(goal: Dictionary) -> Vector2:
	match goal["kind"]:
		"npc":
			return goal["ref"]["node"].tile
		"clue":
			return _spots[goal["ref"]]
	return _bed


func _goal_reach(goal: Dictionary) -> float:
	return TALK_RANGE * 0.9 if goal["kind"] == "npc" else SEARCH_RANGE * 0.8


func _walk_to(world: Vector2, run: bool) -> void:
	_click_run = run
	_goal = {}
	for npc in _npcs:
		var node: Node2D = npc["node"]
		if not npc["hidden"] and node.rect().grow(6).has_point(world):
			_goal = {"kind": "npc", "ref": npc}
			_path = _route(_player.tile, node.tile + Vector2(0.6, 0.6))
			return
	for id: String in _spots:
		if not id in _story.found and world.distance_to(iso(_spots[id]) + Vector2(0, -12)) < 30.0:
			_goal = {"kind": "clue", "ref": id}
	if _can_sleep() and world.distance_to(iso(_bed) + Vector2(0, -30)) < 48.0:
		_goal = {"kind": "bed"}
	_path = _route(_player.tile, _goal_tile(_goal) if not _goal.is_empty() else untile(world))
	if not _path.is_empty():
		_marker.position = iso(_path[_path.size() - 1])
		_marker_life = 1.6


func _move_npcs(delta: float) -> void:
	if _inside != "":
		return
	for npc in _npcs:
		if npc["hidden"]:
			continue
		var actor: Node2D = npc["node"]
		var route := _rounds(npc)
		if route.is_empty():                 # nobody is told to stand nowhere
			push_warning("%s: empty route" % npc["id"])
			continue
		var moved := 0.0
		var talking: bool = _hud.in_dialogue() and npc == _partner
		var stops: bool = not _night and not _hud.title_open() and _player.tile.distance_to(actor.tile) < 1.35
		if talking or stops:
			actor.face(_player.position - actor.position)
		elif npc["wait"] > 0.0:
			npc["wait"] -= delta
		elif (npc["path"] as Array).is_empty():
			if _night and route.size() == 1 and int(npc["leg"]) == 0:
				npc["hidden"] = true          # gone indoors
				actor.visible = false
				continue
			npc["leg"] = (int(npc["leg"]) + 1) % route.size()
			var goal: Array = route[npc["leg"]]
			if actor.tile.distance_to(Vector2(goal[0], goal[1])) < 0.6:
				npc["wait"] = float(goal[2])
				if _mode >= 0:
					actor.face(GATHERINGS[_mode][2] - actor.position)
			else:
				npc["path"] = _route(actor.tile, Vector2(goal[0], goal[1]))
				if (npc["path"] as Array).is_empty():
					npc["wait"] = 2.0
		else:
			var pace: float = NIGHT_SPEED if _night else float(npc["speed"])
			if _alife.is_infected(npc["id"]):
				pace *= 0.72                  # they walk as if they are thinking about it
			moved = _follow(actor, npc["path"], pace, delta)
			if (npc["path"] as Array).is_empty():
				npc["wait"] = float(route[npc["leg"]][2])
				if _mode >= 0:
					actor.face(GATHERINGS[_mode][2] - actor.position)
		actor.animate(delta, moved)


# -------------------------------------------------------------- interactions

func _nearest_npc() -> Dictionary:
	var best := {}
	var best_d := TALK_RANGE
	for npc in _npcs:
		var d: float = _player.tile.distance_to(npc["node"].tile)
		if not npc["hidden"] and d < best_d:
			best = npc
			best_d = d
	return best


## What E would do right now: {} or {kind, ref}.
func _target() -> Dictionary:
	var npc := _nearest_npc()
	var best := {} if npc.is_empty() else {"kind": "npc", "ref": npc}
	var best_d: float = INF if npc.is_empty() else _player.tile.distance_to(npc["node"].tile)
	for id: String in _spots:
		var d: float = _player.tile.distance_to(_spots[id])
		if not id in _story.found and d < SEARCH_RANGE and d < best_d:
			best = {"kind": "clue", "ref": id}
			best_d = d
	if _inside != "":
		for spot: Dictionary in _room["spots"]:
			if spot["taken"]:
				continue
			var d: float = _player.tile.distance_to(spot["at"])
			if d < SEARCH_RANGE and d < best_d:
				best = {"kind": "spot", "ref": spot}
				best_d = d
		var ex: float = _player.tile.distance_to(_room["exit"])
		if ex < 1.5 and ex < best_d:
			best = {"kind": "exit"}
		return best
	for door: Dictionary in _door_spots:
		var dd: float = _player.tile.distance_to(door["at"])
		if dd < 1.9 and dd < best_d:
			best = {"kind": "door", "ref": door}
			best_d = dd
	if _can_sleep() and _player.tile.distance_to(_bed) < minf(2.2, best_d):
		best = {"kind": "bed"}
	return best


func _act() -> void:
	var target := _target()
	if not target.is_empty():
		_do(target)


func _do(target: Dictionary) -> void:
	if _hud.in_dialogue() or _asleep:
		return
	_path.clear()
	_goal = {}
	match target["kind"]:
		"npc":
			_talk(target["ref"])
		"clue":
			_search(target["ref"])
		"door":
			_enter(String(target["ref"]["room"]), _player.tile, int(target["ref"].get("index", 0)))
		"exit":
			_leave_room()
		"spot":
			_use_spot(target["ref"])
		"bed":
			_go_to_sleep("Лёг спать.")


func _talk(npc: Dictionary) -> void:
	if _night and npc["id"] == "igor":
		_caught(npc)
		return
	_partner = npc
	var actor: Node2D = npc["node"]
	actor.face(_player.position - actor.position)
	_player.face(actor.position - _player.position)
	var id: String = npc["id"]
	if _alife.is_infected(id):
		if _night:
			_disturbed = true
		_hud.open_dialogue(_alife.infected_line(id))
		return
	var lines: Array = _story.special_talk(id, _day.day)
	var count := int(_story.talks.get(id, 0))
	if lines.is_empty():
		var sets: Array = TALKS.get(id, CastTalks.TALKS.get(id, [[["igor", "Игорь", "Иди, иди. Нечего тут стоять.", "base"]]]))
		lines = sets[count % sets.size()]
		_story.talks[id] = count + 1
	elif count == 0:
		_story.talks[id] = 1
	lines = (lines as Array).duplicate()
	var present: Dictionary = _alife.gift(id)
	if not present.is_empty():
		lines.append(["valerka", "Валерка", "Держи. Мне кажется, тебе это нужнее.", "smile"])
		lines.append([id, String(_alife.NAMES.get(id, id)), "Ого... Спасибо, Лагунов. Не ждал.",
				"smile"])
		_hud.banner("Подарок", "%s — %s" % [String(present["name"]), String(present["item"])])
		_hud.open_dialogue(lines)
		_save()
		return
	if _alife.may_fight(id, _day.day):
		_alife.rate(-9.0, "Драка с %s" % String(_alife.NAMES.get(id, id)), _day.day, _day.clock_text())
		_hud.open_dialogue([["valerka", "Валерка", "Скажи это ещё раз.", "worry"],
			[id, String(_alife.NAMES.get(id, id)), "А ты, Лагунов, много о себе понял? Ну давай, давай...", "worry"],
			["igor", "Игорь", "Так! Разошлись оба! Лагунов, за тобой уже три замечания.", "base"]])
		_after_dialogue = func() -> void:
			_hud.banner("Пионерский рейтинг", "%d — %s" % [int(_alife.rating), _alife.tier()])
			_save()
		return
	var result: Dictionary = _alife.talk(id, _day.day, _day.clock_text(), _night, _alone())
	for extra: Array in (result["lines"] as Array):
		lines.append(extra)
	_hud.open_dialogue(lines)
	if String(result["note"]) != "":
		_hud.banner("Люди", String(result["note"]))
	_story.talks[id] = maxi(int(_story.talks.get(id, 0)), 1)


## Nobody else is listening within a few steps.
func _alone() -> bool:
	for npc in _npcs:
		if npc["hidden"]:
			continue
		if npc["node"].tile.distance_to(_player.tile) < 4.0:
			return false
	return true


func _search(id: String) -> void:
	var night := _night
	var counts: bool = _story.ready_for(id, night)
	_player.face(iso(_spots[id]) - _player.position + Vector2(0, -1))
	_hud.open_dialogue(_story.clue_lines(id, night))
	if not counts:
		return
	_story.found.append(id)
	if night:
		_disturbed = true
	var spot: Dictionary = Story.CLUES[id]
	_story.note(_day.day, _day.clock_text(), spot["note"])
	var number: int = _story.clue_count()
	_after_dialogue = func() -> void:
		if id == "house":
			_story.flags["finale"] = true
			_hud.banner("Конец первой главы", "продолжение следует...")
		else:
			_hud.banner("Улика %d из %d" % [number, Story.CLUES.size()], spot["title"])
		_save()


func _update_prompt() -> void:
	var target := _target()
	if target.is_empty():
		_hud.hide_prompt()
		return
	var at := _player.position + Vector2(0, -_player.height - 6)
	var text := "E — лечь спать"
	if target["kind"] == "npc":
		var actor: Node2D = target["ref"]["node"]
		at = actor.position + Vector2(0, -actor.height - 6)
		text = "E — поговорить"
	elif target["kind"] == "door":
		at = iso(target["ref"]["at"]) + Vector2(0, -20)
		text = "E — войти"
	elif target["kind"] == "exit":
		at = iso(_room["exit"]) + Vector2(0, -20)
		text = "E — выйти на улицу"
	elif target["kind"] == "spot":
		at = iso(target["ref"]["at"]) + Vector2(0, -24)
		text = "E — " + ("заглянуть" if String(target["ref"]["kind"]) == "drawer" else "осмотреть")
	elif target["kind"] == "drawer":
		at = iso(target["ref"]["at"]) + Vector2(0, -26)
		text = "E — заглянуть в палату"
	elif target["kind"] == "clue":
		at = iso(_spots[target["ref"]]) + Vector2(0, -34)
		if _player.position.distance_to(at + Vector2(0, 34)) < 30.0:
			at = _player.position + Vector2(0, -_player.height - 6)
		text = "E — осмотреть"
	_hud.show_prompt(get_viewport().get_canvas_transform() * at, text)


func _update_area() -> void:
	if _inside != "":
		return
	var found := ""
	var best := 1.0
	for area: Dictionary in layout["areas"]:
		var d: Vector2 = (_player.position - _vec(area["at"])) / Vector2(area["r"], area["r"] * 0.56)
		if d.length() < best:
			best = d.length()
			found = area["name"]
	if found == "" or found == _area:
		return
	_area = found
	var first := not _visited.has(found)
	_visited[found] = true
	_hud.banner(found, (("вы нашли это место" if found == HIDDEN_PLACE else "новое место") if first else ""))
	if not first:
		return
	for area: Dictionary in layout["areas"]:
		if area["name"] == found and not area["known"]:
			_story.note(_day.day, _day.clock_text(), "Разведал: %s." % found.to_lower())
	if PLACE_LINES.has(found):
		_path.clear()
		_goal = {}
		_partner = {}
		var lit: bool = _day.lamps() > 0.5
		_hud.open_dialogue(PLACE_LINES[found] if lit or not DAY_PLACE_LINES.has(found) else DAY_PLACE_LINES[found])


## The map is a picture of the whole camp, rendered once at the start.
func _map_texture() -> Texture2D:
	if _map_view == null:
		var bounds: Array = layout["bounds"]
		_map_view = SubViewport.new()
		_map_view.size = Vector2i(1792, 1152)
		_map_view.world_2d = get_viewport().world_2d
		_map_view.canvas_cull_mask = 1
		_map_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(_map_view)
		var eye := Camera2D.new()
		eye.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
		eye.position = Vector2(bounds[0], bounds[1])
		eye.zoom = Vector2.ONE * (_map_view.size.x / float(bounds[2]))
		_map_view.add_child(eye)
		eye.make_current()
	return _map_view.get_texture()


func _toggle_map() -> void:
	if _hud.map_open():
		_hud.close_map()
		return
	if _hud.in_dialogue() or _hud.title_open() or _asleep or _inside != "":
		return
	_hud.close_journal()
	var marks := [{"pos": _player.position, "color": Color("#ff7a66"), "label": _player.title}]
	for npc in _npcs:
		if not npc["hidden"]:
			marks.append({"pos": npc["node"].position, "color": Color("#ffd27a"), "label": npc["node"].title})
	var places := []
	var found := 0
	for area: Dictionary in layout["areas"]:
		var known: bool = _visited.has(area["name"]) or area["known"]
		if known:                                  # the count matches the names on the map
			found += 1
		places.append({"pos": _vec(area["at"]) + Vector2(0, -40), "label": area["name"] if known else "?",
				"known": known})
	var b: Array = layout["bounds"]
	_hud.open_map(Rect2(b[0], b[1], b[2], b[3]), _map_texture(), marks, places,
			"Мест на карте: %d из %d" % [found, (layout["areas"] as Array).size()])


func _toggle_journal() -> void:
	if _hud.journal_open():
		_hud.close_journal()
		return
	if _hud.in_dialogue() or _hud.title_open() or _asleep:
		return
	_hud.close_map()
	_hud.open_journal(_story, _day)


# ------------------------------------------------------------------- sorting

func _cells(r: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(floori(r.position.y / BUCKET), floori(r.end.y / BUCKET) + 1):
		for x in range(floori(r.position.x / BUCKET), floori(r.end.x / BUCKET) + 1):
			out.append(Vector2i(x, y))
	return out


func _nearby(r: Rect2) -> Array:
	var seen := {}
	for cell in _cells(r):
		for i: int in _buckets.get(cell, []):
			if not seen.has(i) and r.intersects(_rects[i]):
				seen[i] = true
	return seen.keys()


func _is_behind(a: Rect2, b: Rect2) -> bool:
	var a_first := a.end.x <= b.position.x + 0.01 or a.end.y <= b.position.y + 0.01
	var b_first := b.end.x <= a.position.x + 0.01 or b.end.y <= a.position.y + 0.01
	if a_first != b_first:
		return a_first
	var ca := a.get_center()
	var cb := b.get_center()
	return ca.x + ca.y < cb.x + cb.y


## Gives every moving thing a place between the static sprites: its "slot" is
## the number of the sprite it is drawn right after (-1: before everything).
func _sort_people() -> void:
	if _inside != "":
		return
	var items: Array[Dictionary] = [{"node": _player, "foot": _player.footprint(), "rect": _player.rect()}]
	for npc in _npcs:
		var actor: Node2D = npc["node"]
		items.append({"node": actor, "foot": actor.footprint(), "rect": actor.rect()})
	items.append(_flag)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: Vector2 = (a["foot"] as Rect2).get_center()
		var cb: Vector2 = (b["foot"] as Rect2).get_center()
		return ca.x + ca.y < cb.x + cb.y)

	var placed: Array[Dictionary] = []
	for item in items:
		var rect: Rect2 = item["rect"]
		var foot: Rect2 = item["foot"]
		var lo := -1
		var hi := _nodes.size()
		var behind: Array[int] = []
		var front: Array[int] = []
		for i: int in _nearby(rect):
			if _is_behind(_foots[i], foot):
				behind.append(i)
				lo = maxi(lo, i)
			else:
				front.append(i)
				hi = mini(hi, i)
		for other in placed:
			if rect.intersects(other["rect"]):
				lo = maxi(lo, int(other["slot"]))
		var slot := lo
		if lo >= hi:
			# conflicting neighbours: keep the smaller drawing error
			var wrong_behind := 0.0
			for i in behind:
				if i >= hi:
					wrong_behind += rect.intersection(_rects[i]).get_area()
			var wrong_front := 0.0
			for i in front:
				if i <= lo:
					wrong_front += rect.intersection(_rects[i]).get_area()
			slot = hi - 1 if wrong_behind <= wrong_front else lo
		elif lo < 0:
			slot = hi - 1
		item["slot"] = slot
		placed.append(item)
		if item["node"] == _player:
			_player.set_meta("slot", slot)

	# reorder the children: a stable sort keeps the depth order within a slot
	var order := range(placed.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa := int(placed[a]["slot"])
		var sb := int(placed[b]["slot"])
		return sa < sb if sa != sb else a < b)
	var previous: Node = null
	var previous_slot := -2
	for k: int in order:
		var node: Node = placed[k]["node"]
		var slot := int(placed[k]["slot"])
		var after: Node = previous if slot == previous_slot else (_nodes[slot] if slot >= 0 else null)
		var want := 0
		if after:
			want = after.get_index() + (0 if node.get_index() < after.get_index() else 1)
		if node.get_index() != want:
			_scenery.move_child(node, want)
		previous = node
		previous_slot = slot


## Buildings and trees standing in front of the player turn translucent.
func _fade_occluders(delta: float) -> void:
	var rect: Rect2 = _player.rect()
	var slot: int = _player.get_meta("slot", _nodes.size())
	var wanted := {}
	for i: int in _nearby(rect):
		if i > slot and _rects[i].size.y > 80.0 and _covers(i, rect):
			wanted[i] = true
			_faded[i] = true
	for i: int in _faded.keys():
		var node := _nodes[i]
		node.modulate.a = move_toward(node.modulate.a, 0.36 if wanted.has(i) else 1.0, delta * 3.5)
		if not wanted.has(i) and node.modulate.a >= 1.0:
			_faded.erase(i)


func _covers(i: int, rect: Rect2) -> bool:
	var sprite := _nodes[i]
	var tex := sprite.texture
	if not _images.has(tex):
		var image := tex.get_image()
		if image.is_compressed():
			image.decompress()
		_images[tex] = image
	var img: Image = _images[tex]
	var size := Vector2(img.get_size())
	var hits := 0
	for ix in 3:
		for iy in 5:
			var p := rect.position + rect.size * Vector2(0.2 + 0.3 * ix, 0.1 + 0.19 * iy)
			var u := (p - sprite.position) / sprite.scale.x - sprite.offset
			if sprite.flip_h:
				u.x = size.x - u.x
			if u.x >= 0 and u.y >= 0 and u.x < size.x and u.y < size.y and img.get_pixelv(Vector2i(u)).a > 0.6:
				hits += 1
	return hits >= 5


# ------------------------------------------------------------------- helpers

func _radial(offsets: Array, colors: Array, radius: float) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5 + radius * 0.5, 0.5)
	texture.width = 256
	texture.height = 256
	return texture


func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func _vec4(a: Array) -> Vector4:
	return Vector4(a[0], a[1], a[2], a[3])


func _load_json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(data is Dictionary, "Cannot read " + path)
	return data


# --------------------------------------------------------------- test helpers

## `-- --check`: every place and route point must be reachable from the spawn.
func _check_reachability() -> void:
	var targets := []
	for area: Dictionary in layout["areas"]:
		targets.append([area["name"], untile(_vec(area["at"]))])
	for npc in _npcs:
		for i in npc["route"].size():
			targets.append(["%s #%d" % [npc["id"], i], Vector2(npc["route"][i][0], npc["route"][i][1])])
	for npc in _npcs:
		for point: Array in npc["night"]:
			targets.append(["%s night" % npc["id"], Vector2(point[0], point[1])])
		for gathering: Array in GATHERINGS:
			# the whole camp gathers, so a person missing from the list still has a ring spot
			_mode = GATHERINGS.find(gathering)
			targets.append(["%s gathering" % npc["id"], _gathering_spot(npc["id"])])
	_mode = _mode_now()
	for id: String in _spots:
		targets.append([id, _spots[id]])
	targets.append(["bed", _bed])
	var bad := 0
	for target: Array in targets:
		var started := Time.get_ticks_msec()
		var path: PackedVector2Array = grid.path(_player.tile, target[1])
		var end: Vector2 = path[path.size() - 1] if path.size() else _player.tile
		var gap := end.distance_to(target[1])
		if gap > 2.6:
			bad += 1
		print("%s  gap %.2f  waypoints %d  %d ms" % [target[0], gap, path.size(), Time.get_ticks_msec() - started])
	print("spawn free: ", grid.is_free(_player.tile), "  unreachable: ", bad)
	# ten minutes of the NPC routine, to make sure nobody gets stuck
	_place_actor(_player, Vector2(-100, -100))
	var arrivals := {}
	var last := {}
	for step in 12000:
		_move_npcs(0.05)
		for npc in _npcs:
			if int(npc["leg"]) != int(last.get(npc["id"], 0)):
				last[npc["id"]] = npc["leg"]
				arrivals[npc["id"]] = int(arrivals.get(npc["id"], 0)) + 1
	print("route legs walked in 10 min: ", arrivals)
	get_tree().quit()


## `-- --perf seconds` prints what the picture costs and quits.
func _report_perf() -> void:
	var avg := _perf_time / maxf(1.0, float(_perf_frames))
	print("--- perf ---")
	print("frames        %d in %.1f s" % [_perf_frames, _perf_time])
	print("fps           %.1f  (worst frame %.1f ms)" % [1.0 / maxf(avg, 0.0001), _perf_worst * 1000.0])
	for pair: Array in [["frame ms", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0],
			["physics ms", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0],
			["nodes", Performance.get_monitor(Performance.OBJECT_NODE_COUNT)],
			["objects", Performance.get_monitor(Performance.OBJECT_COUNT)],
			["draw calls", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)],
			["primitives", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)],
			["static mem MB", Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0],
			["textures", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)]]:
		print("%-13s %.1f" % [pair[0], pair[1]])
	var kinds := {}
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var k := n.get_class()
		kinds[k] = int(kinds.get(k, 0)) + 1
		for c: Node in n.get_children():
			stack.append(c)
	var sorted := kinds.keys()
	sorted.sort_custom(func(a, b): return kinds[a] > kinds[b])
	var line := ""
	for i: int in mini(10, sorted.size()):
		line += "%s=%d " % [sorted[i], kinds[sorted[i]]]
	print("node kinds   ", line)
	print("room cache    ", _rooms.rooms.size() if _rooms != null else 0)
	var on := 0
	var shadowed := 0
	for l: PointLight2D in _lights:
		if l.enabled:
			on += 1
			if l.shadow_enabled:
				shadowed += 1
	var visible_halos := 0
	for h: Sprite2D in _halos:
		if h.visible:
			visible_halos += 1
	print("lights        %d of %d on, %d casting shadows, %d halos visible"
			% [on, _lights.size(), shadowed, visible_halos])
	if _prof:
		var names := _prof_acc.keys()
		names.sort_custom(func(a, b): return _prof_acc[a] > _prof_acc[b])
		for n: String in names:
			print("  %-14s %6.1f ms/frame" % [n, float(_prof_acc[n]) / 1000.0 / maxf(1.0, float(_perf_frames))])


## `-- --shot file.png [--at x,y] [--goto x,y] [--keys W,D] [--wait s] [--talk id]
## [--map] [--savemap map.png] [--title] [--zoom z] [--time h:mm] [--day n]
## [--spot clue] [--found a,b] [--act] [--next n] [--journal tab] [--npc id,x,y]
## [--seen] [--saved] [--bench frames] [--click x,y] [--load] [--save]`
## (x,y are world pixels)
func _scripted_shot(args: PackedStringArray) -> void:
	var value := func(flag: String) -> String:
		var i := args.find(flag)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var place := func(text: String) -> Vector2:
		var parts := text.split(",")
		return untile(Vector2(parts[0].to_float(), parts[1].to_float()))
	if value.call("--time"):
		var clock: PackedStringArray = String(value.call("--time")).split(":")
		_day.minutes = clock[0].to_float() * 60.0 + clock[1].to_float()
		_reset_npcs()
		_grace = 0.0
	if args.has("--seen"):
		for area: Dictionary in layout["areas"]:
			_visited[area["name"]] = true
	if value.call("--day"):
		_day.day = String(value.call("--day")).to_int()
	if value.call("--at"):
		_place_actor(_player, place.call(value.call("--at")))
	for id: String in String(value.call("--found")).split(",", false):
		_story.found.append(id)
		_story.note(_day.day, _day.clock_text(), Story.CLUES[id]["note"])
	if value.call("--spot"):
		_place_actor(_player, _spots[value.call("--spot")] + Vector2(0.7, 0.5))
	if value.call("--npc"):
		var spec: PackedStringArray = String(value.call("--npc")).split(",")
		_place_actor(_npc(spec[0])["node"], untile(Vector2(spec[1].to_float(), spec[2].to_float())))
	for npc in _npcs:
		if npc["id"] == value.call("--talk"):
			_place_actor(_player, npc["node"].tile + Vector2(0.9, 0.5))
	if args.has("--weartest"):              # a quick look at a trodden track
		for k in 60:
			_wear_paint(_player.position + Vector2(0, 40 + k * 22), 1.0)
			_wear_paint(_player.position + Vector2(30, 40 + k * 22), 0.7)
			_wear_paint(_player.position + Vector2(-30, 40 + k * 22), 0.7)
		_wear_texture.update(_wear_image)
	if args.has("--alife"):
		for item: String in String(value.call("--alife")).split(",", false):
			var kv: PackedStringArray = item.split(":")
			if kv.size() < 2:
				continue
			match kv[0]:
				"infect":
					_alife.infected[kv[1]] = _day.day
					_alife.order.append(kv[1])
					_alife.talks[kv[1]] = 3
					_alife.friend[kv[1]] = true
				"rating":
					_alife.rating = kv[1].to_float()
				"note":
					_story.flags["notes"] = [[_day.day, _day.clock_text(),
							"Обыскал тумбочки в палате у Вероники и Лёвки. Ночью надо на кладбище — и к речке, посмотреть на пристань."]]
				"loot":
					_alife.take("значок")
					_alife.take("фотография")
	_hud.alife = _alife
	if value.call("--inside"):
		var spec := String(value.call("--inside")).split(":")
		var kind := String(spec[0])
		var room: Dictionary = _rooms.room(kind, int(spec[1]) if spec.size() > 1 else 0)
		_room_layer.add_child(room["node"])
		_inside = kind
		_room = room
		_scenery.remove_child(_player)
		(room["node"] as Node2D).add_child(_player)
		grid = room["grid"]
		_place_actor(_player, room["spawn"])
		var box: Rect2 = room["bounds"]
		_camera.limit_left = int(box.position.x)
		_camera.limit_top = int(box.position.y)
		_camera.limit_right = int(box.position.x + box.size.x)
		_camera.limit_bottom = int(box.position.y + box.size.y)
		if value.call("--room-at"):
			var parts: PackedStringArray = String(value.call("--room-at")).split(",")
			_place_actor(_player, (room["origin"] as Vector2)
					+ Vector2(parts[0].to_float(), parts[1].to_float()))
		_camera.position = _player.position + CAMERA_LIFT
	if value.call("--zoom"):
		_zoom_level = String(value.call("--zoom")).to_float()
	_zoom_level = clampf(_zoom_level, ZOOM_RANGE.x, ZOOM_RANGE.y)
	_camera.position = _player.position + CAMERA_LIFT
	var shot_zoom := maxf(_zoom_level, _min_zoom())
	_camera.zoom = Vector2(shot_zoom, shot_zoom)
	if args.has("--title"):
		_hud.show_title(args.has("--saved"))
		_camera.zoom = Vector2(TITLE_ZOOM, TITLE_ZOOM)
		_camera.position = iso(Vector2(14.0, 14.0))
	if value.call("--goto"):
		_path = _route(_player.tile, place.call(value.call("--goto")))
		_click_run = true
	for i in 20:
		await get_tree().process_frame
	var from := _player.position
	if args.has("--load"):
		_persist = true
		_saved_game = Story.has_save()
		_hud.show_title(_saved_game)
		_start(false)
	if value.call("--click"):
		var p: PackedStringArray = String(value.call("--click")).split(",")
		_walk_to(Vector2(p[0].to_float(), p[1].to_float()), false)
	for letter in String(value.call("--keys")).split(",", false):
		var press := InputEventKey.new()
		press.physical_keycode = OS.find_keycode_from_string(letter)
		press.pressed = true
		Input.parse_input_event(press)
	if value.call("--talk"):
		_talk(_npc(value.call("--talk")))
	if args.has("--act"):
		_act()
	for i in String(value.call("--next")).to_int():
		_hud.advance()
		_hud.advance()
		for k in 3:
			await get_tree().process_frame
	if value.call("--journal"):
		_toggle_journal()
		_hud.journal_turn(String(value.call("--journal")).to_int())
		if value.call("--card"):
			_hud.journal_card(String(value.call("--card")))
	if args.has("--map") or value.call("--savemap"):
		if _hud.in_dialogue():
			_hud._dialogue.visible = false
		_toggle_map()
	var wait: String = value.call("--wait")
	await get_tree().create_timer(wait.to_float() if wait else 1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(value.call("--shot"))
	if value.call("--savemap"):
		_map_view.get_texture().get_image().save_png(value.call("--savemap"))
	print("player at ", _player.position, " moved ", _player.position - from, " fps ", Engine.get_frames_per_second(),
			" wear peak ", snappedf(_wear_peak, 0.01))
	if args.has("--save"):
		_persist = true
		_save()
		print("saved: ", FileAccess.get_file_as_string(Story.SAVE))
	var frames := String(value.call("--bench")).to_int()
	if frames > 0:
		var started := Time.get_ticks_usec()
		for i in frames:
			await get_tree().process_frame
		print("bench: %.1f ms per frame, %d draw calls" % [(Time.get_ticks_usec() - started) / 1000.0 / frames,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
