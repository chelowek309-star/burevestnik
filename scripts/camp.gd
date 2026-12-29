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
const CAST := ["igor", "veronika", "lyovka", "nastya", "nosatov", "serp"]   # named on the map

const FlagPole := preload("res://scripts/flag.gd")
const MapView := preload("res://scripts/map_view.gd")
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
const Act2 := preload("res://scripts/act2.gd")
const Act2Scenes := preload("res://scripts/act2_scenes.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Selftest := preload("res://scripts/selftest.gd")
const Menu := preload("res://scripts/menu.gd")
const Settings := preload("res://scripts/settings.gd")
const Saves := preload("res://scripts/saves.gd")
const Weather := preload("res://scripts/weather.gd")
const Rooms := preload("res://scripts/rooms.gd")
const CastTalks := preload("res://scripts/cast_talks.gd")
const CastNight := preload("res://scripts/cast_night.gd")
const Quiet := preload("res://scripts/quiet.gd")
const GroundShader := preload("res://shaders/ground.gdshader")
const RainShader := preload("res://shaders/rain.gdshader")
const SwayShader := preload("res://shaders/sway.gdshader")
const FogShader := preload("res://shaders/fog.gdshader")

const SEARCH_RANGE := 1.7    # tiles
## How close Valerka has to stand to the very piece he searches: he must be at
## it, not a couple of steps away in the middle of the floor.
const SPOT_REACH := 0.62     # tiles from the furniture itself
## Дом за рекой: в этих комнатах живёт Тихий (в лагерных корпусах его нет).
const HOUSE_ROOMS := ["seni", "candle", "nursery", "cellar", "attic"]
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
		[["igor", "Игорь", "Лагунов. Ты не первый, кто в эту смену ходит и всё записывает.", "base"],
		["valerka", "Валерка", "И что с теми, кто записывал?", "worry"],
		["igor", "Игорь", "Один уехал досрочно. Другой... тоже уехал. Иди на обед.", "base"]],
	],
	"veronika": [
		[["veronika", "Вероника", "Валера, ты хоть ешь? Что-то ты бледный.", "base"],
		["valerka", "Валерка", "Ем. Котлеты же дают.", "smile"]],
		[["veronika", "Вероника", "В субботу танцы. Приходи, нечего сидеть одному.", "base"],
		["valerka", "Валерка", "Я не умею.", "worry"],
		["veronika", "Вероника", "Никто не умеет. Все просто стоят у эстрады.", "base"]],
		[["veronika", "Вероника", "Разболится голова — зайди к Носатову. Он только с виду строгий.", "base"],
		["valerka", "Валерка", "Ладно.", "base"]],
		[["veronika", "Вероника", "Не водись с троими из третьей палаты. Они скучные.", "base"],
		["valerka", "Валерка", "Они не скучные. Они никакие.", "worry"],
		["veronika", "Вероника", "Вот и я говорю: скучные. Иди, а то компот кончится.", "base"]],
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
		[["lyovka", "Лёвка", "Я ночью опять не спал. Считал, сколько раз скрипнула дверь.", "base"],
		["valerka", "Валерка", "И сколько?", "worry"],
		["lyovka", "Лёвка", "Одиннадцать. А дверей в корпусе четыре.", "base"]],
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
		[["nastya", "Настя", "У нас есть Таня. Она теперь всегда первая на зарядку.", "base"],
		["valerka", "Валерка", "И что тут такого?", "base"],
		["nastya", "Настя", "Она не устаёт. Никогда. Даже когда все падают.", "base"]],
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
		[["nosatov", "Носатов", "Видел когда-нибудь, чтобы человек говорил во сне чужим голосом?", "base"],
		["valerka", "Валерка", "Нет.", "worry"],
		["nosatov", "Носатов", "И я до этой смены не видел. Иди. И не болей.", "base"]],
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
		[["serp", "Серп", "Я эту речку переплывал под обстрелом. А теперь боюсь.", "base"],
		["valerka", "Валерка", "Чего?", "worry"],
		["serp", "Серп", "Того, что там теперь. Иди, парень, у меня обход.", "base"]],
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
var _warm_views: Array = []      # atlases still to be fetched, one per frame
var _wander := 0.0               # dev: seconds left of a random walk about the camp
var _scenes_off := false         # dev: no cutscenes, for walking the camp about
var settings: RefCounted         # user://settings.json — how it looks and sounds
var _saves: RefCounted           # the shifts kept on disk
var _map_sheet := {}          # MapView.prepare(): roofs, woods, river, ground
var _menu: CanvasLayer           # main menu, pause, saves, settings
var _shot_image: Image = null    # the last look at the camp, for the cards
var _shot_in := 6.0
var _menu_was := false
var _auto_writes := 0
var _weather: RefCounted            # дождь и гроза второго дня
var _ground_mat: ShaderMaterial     # чтобы дождю было чем блестеть
var _rain_mat: ShaderMaterial
var _rain_rect: ColorRect
var _flash: ColorRect
var _boot_prof := false
var _boot_acc: Array = []
var _boot_t0 := 0
var _people_sig := -1.0e20     # where everybody stood in the previous frame
var _people_sorted := false

var _player: Node2D
var _player_fast := false
var _flag := {}
var _npcs: Array[Dictionary] = []
var _quiet: Node2D = null        # Тихий: живёт только в доме за рекой
var _dev_quiet := false          # dev: печатать, что он делает (--quietdebug)
var _dev_house := false          # dev: печатать, что слышно в доме (--housedebug)
var _dev_music := false          # dev: печатать музыку по зонам (--musicdebug)
var _house_tick := 1.0
var _music_tick := 1.0
var _quiet_log := 0.0
var _shadow_soft: Texture2D      # мягкая тень под фигурой
var _partner := {}
var _path: Array = []          # tile positions still to visit
var _goal := {}               # what a click asked to talk to or search
var _click_run := false
var _marker := Node2D.new()
var _marker_life := 0.0
var _area := ""
var _visited := {}

var _day: RefCounted          # clock and routine
var _story: RefCounted        # investigation and saving
var _act1: RefCounted         # the first act: thoughts, scenes, the clock of the shift
var _act2: RefCounted         # the second act: one night across the river
var _ending_spots := {}       # поступок -> тайл, на котором стоит вещь
var _ending := ""             # какой поступок уже сделан, пока играет эпилог
var _house_door := Vector2.ZERO   # порог дома за рекой, пока ночь не доиграна
var _scene_next := ""         # сцена комнаты, которую пора играть
var _scene_wait := 0.0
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
var _tense_smooth := 0.0      # nervousness of the line, eased so it never jitters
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
var _spot_at := {}            # clue id -> where the thing itself stands, world pixels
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


func _boot_mark(name: String) -> void:
	if _boot_prof:
		var now := Time.get_ticks_usec()
		_boot_acc.append([name, now - _boot_t0])
		_boot_t0 = now


func _ready() -> void:
	world_meta = _load_json("res://assets/sprites/world/world.json")
	figure_meta = _load_json("res://assets/sprites/figures/figures.json")
	layout = _load_json("res://data/layout.json")
	_map_sheet = MapView.prepare(layout)      # the drawn plan of the camp, built once
	grid = Grid.new(layout["walk"])
	_dev_quiet = OS.get_cmdline_user_args().has("--quietdebug")
	_dev_house = OS.get_cmdline_user_args().has("--housedebug")
	_dev_music = OS.get_cmdline_user_args().has("--musicdebug")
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
	_act2 = Act2.new()
	_alife = Alife.new()
	_rooms = Rooms.new()
	_weather = Weather.new()
	settings = Settings.new()
	settings.load_file()
	_saves = Saves.new()
	_saves.migrate_legacy()          # a shift saved by 0.0.8 must not be lost

	_boot_prof = OS.get_cmdline_user_args().has("--bootprof")
	_boot_t0 = Time.get_ticks_usec()
	_make_wear()
	_boot_mark("_make_wear")
	_add_ground()
	_boot_mark("_add_ground")
	_add_decals()
	_boot_mark("_add_decals")
	_add_tufts()
	_boot_mark("_add_tufts")
	add_child(_scenery)
	_boot_mark("_scenery")
	_add_objects()
	_boot_mark("_add_objects")
	_add_people()
	_boot_mark("_add_people")
	_add_ambience()
	_boot_mark("_add_ambience")
	_add_atmosphere()
	_boot_mark("_add_atmosphere")
	_add_weather()
	_boot_mark("_add_weather")
	_add_torches()
	_boot_mark("_add_torches")
	_add_dust()
	_boot_mark("_add_dust")
	_add_occluders()
	_boot_mark("_add_occluders")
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
	_hud.acts = [_act1, _act2]
	_hud.setup(_load_json("res://assets/sprites/portraits/portraits.json"))
	_hud.act_requested.connect(_act)
	_hud.map_requested.connect(_toggle_map)
	_hud.journal_requested.connect(_toggle_journal)
	_hud.torch_requested.connect(_toggle_torch)

	_cut = Cutscene.new()
	add_child(_cut)
	_cut.finished.connect(_on_scene_done)

	_menu = Menu.new()
	_menu.host = self
	add_child(_menu)
	_menu.play_new.connect(func() -> void: _start(true))
	_menu.play_continue.connect(func() -> void: _start(false))
	_menu.quit_game.connect(_quit)
	_menu.to_main_menu.connect(_to_main_menu)
	_menu.resumed.connect(func() -> void: _grace = 0.4)
	apply_settings()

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
	_scenes_off = args.has("--noscenes")
	if args.has("--perf"):
		var i := args.find("--perf")
		_perf_left = float(args[i + 1]) if i + 1 < args.size() and args[i + 1].is_valid_float() else 10.0
		print("perf: measuring for %.0f s" % _perf_left)
	if args.has("--selftest"):                 # dev: the whole battery, no window needed
		_run_selftest()
		return
	if args.has("--scene"):                      # dev: play one scene of the act and quit
		var i := args.find("--scene")
		var id := String(args[i + 1]) if i + 1 < args.size() else "intro"
		_cut.finished.connect(func() -> void:
			print("scene: done %s" % id)
			get_tree().quit())
		_play_scene(id)
		await get_tree().create_timer(90.0).timeout     # a scene that hangs must not hang the test
		print("scene: stuck %s" % id)
		get_tree().quit(1)
		return
	if args.has("--check"):
		_check_reachability()
	elif args.has("--shot"):
		_scripted_shot(args)
	else:
		_persist = true
		_saved_game = _has_shift()
		_menu.open_main()
		_camera.zoom = Vector2(TITLE_ZOOM, TITLE_ZOOM)
		_camera.position = iso(Vector2(14.0, 14.0))
	_prof_t0 = Time.get_ticks_usec() if _prof else 0
	_apply_light()
	_mark("_apply_light")
	_boot_mark("_place_spots")
	if _boot_prof:
		var line := ""
		var total := 0
		for pair: Array in _boot_acc:
			line += "%s %d ms  " % [pair[0], int(pair[1]) / 1000]
			total += int(pair[1])
		print("boot          ", line)
		print("boot total    ", total / 1000, " ms")


# --------------------------------------------------------------------- build

func _add_ground() -> void:
	var bounds: Array = layout["bounds"]
	var spec: Dictionary = layout["ground"]
	var paint := ShaderMaterial.new()
	paint.shader = GroundShader
	_ground_mat = paint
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
		# the atlases are fetched one per frame after the camp is up: the order
		# follows how often a view is seen
		for view: String in ["s", "e", "se", "ne", "n"]:
			_warm_views.append([actor, view])
		_npcs.append({"node": actor, "id": data["id"], "route": route, "night": night,
				"speed": float(data["speed"]), "leg": 0, "wait": float(route[0][2]), "path": [], "hidden": false})

	_add_keeper(shadow)

	var pole: Node2D = FlagPole.new()
	var at := _vec(layout["flag"])
	pole.position = iso(at)
	_scenery.add_child(pole)
	_flag = {"node": pole, "foot": Rect2(at - Vector2(0.2, 0.2), Vector2(0.4, 0.4)),
			"rect": Rect2(pole.position + Vector2(-12, -164), Vector2(58, 170))}


## Смотрительница башни. Она не ходит по распорядку: стоит у своей башни и
## днём, и ночью, и разговаривает только тогда, когда Валерка сам подойдёт.
func _add_keeper(shadow: Texture2D) -> void:
	var actor: Node2D = Actor.new()
	actor.visibility_layer = 2
	_scenery.add_child(actor)
	actor.setup("smotr", figure_meta["smotr"], shadow)
	_self_shadow(actor)
	actor.title = "Смотрительница"
	var spot: Vector2 = _spots.get("tower", untile(Vector2(896, -772))) + Vector2(0.9, 1.3)
	var cell: Vector2i = grid.nearest_free(grid.cell_of(spot))
	var at: Vector2 = grid.center(cell) if cell.x >= 0 else spot
	_place_actor(actor, at)
	actor.face(iso(at + Vector2(-1, -1)) - iso(at))
	_warm_views.append([actor, "s"])
	# у неё в руке керосиновая лампа: в темноте её видно по ней, а не по фигуре
	_light(iso(at) + Vector2(0, -34), Color(1.0, 0.62, 0.30), 1.15, 0.85, "fire")
	_halo(actor, Vector2(6, -40), Color(1.0, 0.58, 0.26), 0.34, 74.0, "fire")
	if OS.get_cmdline_user_args().has("--quietdebug"):
		print("keeper: tile %s world %s" % [str(at), str(iso(at))])
	_npcs.append({"node": actor, "id": "smotr", "route": [[at.x, at.y, 0.0]], "night": [[at.x, at.y, 0.0]],
			"speed": 0.0, "leg": 0, "wait": 0.0, "path": [], "hidden": false, "keeper": true})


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
## Дождь: слой полос поверх мира и вспышка на гром. Строится один раз, а
## показывается только тогда, когда погода испортилась.
func _add_weather() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = RainShader
	_rain_rect = ColorRect.new()
	_rain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_rect.material = _rain_mat
	_rain_rect.color = Color(1, 1, 1, 0)
	layer.add_child(_rain_rect)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(0.92, 0.94, 1.0, 0.0)
	layer.add_child(_flash)


## Один шаг сцены может попросить звук — гроза приходит по сценарию.
func cutscene_step(step: Dictionary) -> void:
	if step.has("sound"):
		match String(step["sound"]):
			"thunder":
				_sound.thunder()
				if _flash != null:
					_flash.color.a = 0.5


func _update_weather(delta: float) -> void:
	if _weather == null:
		return
	_weather.call("update", delta, _day.day, _day.minutes, _night)
	var wet: float = _weather.wet
	var storm: float = _weather.storm
	if _rain_mat != null:
		_rain_mat.set_shader_parameter("wet", wet)
		_rain_mat.set_shader_parameter("storm", storm)
	var indoors := _inside != ""          # под крышей дождь не идёт, он стучит по ней
	if _rain_rect != null:
		_rain_rect.visible = wet > 0.02 and not indoors
	if _flash != null and _flash.color.a > 0.0:
		_flash.color.a = maxf(0.0, _flash.color.a - delta * 1.7)
	if _ground_mat != null:
		_ground_mat.set_shader_parameter("wet", wet)
		_ground_mat.set_shader_parameter("wet_offset", fmod(_time * 0.02, 100.0))
	_sound.rain(wet * (0.35 if indoors else 1.0))
	if _weather.thunder_now:
		_weather.thunder_now = false
		_sound.thunder()
		if _flash != null:
			_flash.color.a = 0.45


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
	for id: String in Story.all_clues():
		var data: Dictionary = Story.clue(id)
		if not data.has("at"):
			continue                  # улики дома лежат в комнатах, а не на земле
		# where the thing itself stands: the walk goes to the free tile beside it,
		# but the label and the click stay on the thing
		_spot_at[id] = _vec(data["at"])
		_spots[id] = snap.call(_spot_at[id])
	_bed = snap.call(BED)
	_place_doors()
	_place_endings()


## Три вещи во дворе на рассвете: дверь, окно с именем и канистра.
## Появляются только тогда, когда ночь доиграна, и только по одной на поступок.
func _place_endings() -> void:
	_ending_spots.clear()
	_place_house_door()
	if _story == null or not _story.flags.has("morning_done") or _story.flags.has("ending"):
		return
	for id: String in Act2.ACTIONS:
		var at: Vector2 = untile(_vec(Act2.ACTIONS[id]["at"]))
		_ending_spots[id] = grid.center(grid.nearest_free(grid.cell_of(at)))
	# и четвёртый путь: не поступок, а уехать, ничего не тронув
	var boat: Vector2 = untile(_vec(Act2.NOBODY["at"]))
	_ending_spots["none"] = grid.center(grid.nearest_free(grid.cell_of(boat)))
	_house_door = Vector2.ZERO


## Пока ночь не доиграна, у дома во дворе не поступок, а дверь, в которую входят.
func _place_house_door() -> void:
	_house_door = Vector2.ZERO
	if _story == null or not _in_act2() or _story.flags.has("morning_done"):
		return
	_house_door = grid.center(grid.nearest_free(grid.cell_of(untile(Vector2(-2500.0, 2478.0)))))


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
	var step_in := _step_into.bind(room)
	var done := func() -> void:
		_hud.banner(String(room["name"]), "внутри")
	_hud.fade(step_in, done)


## Ставит Валерку внутрь комнаты: комната показывает себя, ходить по ней можно.
func _step_into(room: Dictionary) -> void:
	_inside = String(room["kind"])
	_room = room
	_people_sorted = false           # the player left the scenery: the order is stale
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
	_room_scene(String(room["kind"]))
	_quiet_enter(room)


## Дверь внутри комнаты: из сеней в горницу, из горницы в детскую.
func _walk_room(to: String) -> void:
	if _hud.in_dialogue() or not Rooms.LAYOUTS.has(to):
		return
	var next: Dictionary = _rooms.room(to, 0)
	_hud.hide_prompt()
	_path.clear()
	_goal = {}
	var step_in := _step_into.bind(next)
	var done := func() -> void:
		_hud.banner(String(next["name"]), "внутри")
	_hud.fade(step_in, done)


## Первый вход в комнату дома — это сцена второй главы.
func _room_scene(kind: String) -> void:
	if _story == null or not _story.flags.has("act2") or _scenes_off or _cut == null:
		return
	if not _story.flags.has("act2") or _story.flags.has("ending"):
		return
	var id := "room_" + kind
	if _story.flags.has(id + "_seen") or not Act2Scenes.SCENES.has(id):
		return
	_story.flags[id + "_seen"] = true
	_scene_next = id
	_scene_wait = 0.7


func _leave_room() -> void:
	if _inside == "" or _hud.in_dialogue():
		return
	var inside_to := String(_room.get("exit_to", ""))
	if inside_to != "":
		_walk_room(inside_to)
		return
	_hud.hide_prompt()
	_path.clear()
	_goal = {}
	var step_out := func() -> void:
		_inside = ""
		_room = {}
		_quiet_leave()
		_people_sorted = false       # he came back in, at the end of the children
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
	var cid := String(spot.get("clue", ""))
	if cid != "" and not cid in _story.found and Story.CLUES_HOUSE.has(cid):
		_take_room_clue(spot, cid)
		return
	spot["taken"] = true
	_player.face(iso(spot["at"]) - _player.position + Vector2(0, -1))
	_goal = {}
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


## Улика, которая лежит в вещи: подошёл, осмотрел — записал. Документ ещё и
## открывается страницей в дневнике.
func _take_room_clue(spot: Dictionary, id: String) -> void:
	spot["taken"] = true
	_player.face(iso(spot["at"]) - _player.position + Vector2(0, -1))
	_goal = {}
	_hud.open_dialogue(_story.clue_lines(id, true))
	_story.found.append(id)
	var data: Dictionary = Story.clue(id)
	_story.note(_day.day, _day.clock_text(), String(data["note"]))
	var doc := String(data.get("doc", ""))
	_after_dialogue = func() -> void:
		var tally := _act_clues()
		_hud.banner("Улика %d из %d" % [int(tally[0]), int(tally[1])], String(data["title"]))
		_save()
		if doc != "":
			_read_doc(doc)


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
## Ночь за рекой: с этого места первый акт кончился, а второй ещё не доигран.
## Улика первого акта, которая во второй главе уже не улика, а само место.
func _clue_here(id: String) -> bool:
	if _story == null:
		return false
	if Story.CLUES_HOUSE.has(id):
		return _in_act2() and not _story.flags.has("morning_done")
	if id == "house":
		return not _story.flags.has("act2")
	return true


func _in_act2() -> bool:
	return _story != null and _story.flags.has("act2") and not _story.flags.has("ending")


func _tick_act() -> void:
	if _scenes_off or _menu_open() or _act1 == null or _cut == null or _cut.active or _asleep \
			or _hud.title_open():
		return
	if _hud.in_dialogue() or _hud.journal_open() or _hud.map_open() or _inside != "":
		return
	var minutes := int(_day.minutes)
	var act: RefCounted = _act2 if _story.flags.has("act2") else _act1
	var next: String = act.tick(_story, _day.day, minutes, _night)
	if next == "":
		return
	_play_scene(next)


func _play_scene(id: String) -> void:
	var scenes: Dictionary = Act1Scenes.SCENES
	if Act2Scenes.SCENES.has(id):
		scenes = Act2Scenes.SCENES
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
		"canteen":
			_story.note(_day.day, _day.clock_text(), "В столовой трое «отличников» едят в один такт и не смотрят в окно.")
		"lineup":
			_story.note(_day.day, _day.clock_text(), "На линейке трое «отличников» стоят слишком ровно. Все — из одной палаты.")
		"river":
			_story.note(_day.day, _day.clock_text(), "Ночью на пристани вёсла стали мокрыми у меня на глазах. Кто-то был рядом.")
		"fire":
			_story.note(_day.day, _day.clock_text(), "У костра Игорь запретил ходить за речку и звать кого-то ночью. Он боится воды.")
		"night1":
			_story.note(_day.day, _day.clock_text(), "Ночью горела свеча в башне, а кровать Лёвки была пуста. Мокрый след на подоконнике.")
			_story.note(_day.day, _day.clock_text(), "Кто-то говорил со мной из темноты. Он спросил, вижу ли я его.")
			_alife.rate(-6.0, "Ночь без сна", _day.day, _day.clock_text())
			_day.sleep()
			_reset_npcs()
			_save()
		"noon2":
			_story.note(_day.day, _day.clock_text(), "Носатов сказал: четвёртого из той палаты нет в списке. Был — и нет.")
		"storm":
			_story.note(_day.day, _day.clock_text(), "Гроза. Костёр отменили, всех погнали в корпус. Игорь смотрел за речку.")
		"dawn":
			_story.flags["lyovka_changed"] = true
			_story.note(_day.day, _day.clock_text(), "Лёвка вернулся утром. Обувь вычищена, одеяло сложено, улыбка ровная.")
		"finale":
			_story.flags["act1_done"] = true
			_story.note(_day.day, _day.clock_text(), "Я не позвал его. Он сказал, что умеет ждать. Свет зажёгся в Лёвкиной палате.")
			_start_act2()
		"crossing":
			_after_act2("crossing_done", "Лодка, три правила и весло, которым зацепило что-то мягкое. Я на том берегу.")
			_place_actor(_player, grid.center(grid.nearest_free(grid.cell_of(untile(Vector2(-2520.0, 2620.0))))))
		"yard":
			_after_act2("yard_done", "Двор: свет в одном окне, детские следы без пыли, канистра керосина у сарая.")
		"room_seni":
			_only_note("Сени: поленница сложена заново, дверь в горницу настежь. Топить здесь давно нечем.")
		"room_candle":
			_only_note("Горница: на столе тетрадь. Два списка в две даты, один почерк — сорок третий год и этот июнь.")
		"room_nursery":
			_only_note("Детская: четыре заправленные койки и письмо воспитательницы. «Кто позовёт по имени — того и впустит».")
		"room_cellar":
			_only_note("Подвал: фотография сорок третьего, детский ботинок и дверь, забитая с той стороны.")
		"room_attic":
			_only_note("Чердак: мальчик спиной к окну повторял мои движения. Дом — это стекло, а я — с одной стороны.")
			_dawn_if_walked()
		"morning":
			_after_act2("morning_done", "Три вещи во дворе на рассвете: дверь, окно и канистра. Одно из трёх — сейчас.")
			_place_endings()
		"ep_leave", "ep_name", "ep_burn":
			_finish_act2()
		"ep_none":
			_finish_none()
	_beat = ""


## Первый акт кончился — начинается вторая глава: та же ночь, другой берег.
func _start_act2() -> void:
	_story.flags["act2"] = _day.day
	_day.minutes = float(22 * 60 + 45)
	if _inside != "":
		_leave_room()
	var pier := Vector2(610.0, 1640.0)
	var tile: Vector2 = grid.center(grid.nearest_free(grid.cell_of(untile(pier))))
	_place_actor(_player, tile)
	_hud.banner("Глава вторая", "Дом за рекой")
	_story.note(_day.day, _day.clock_text(), "Смена кончилась, а я всё равно пошёл к пристани. Лодка была на месте.")
	_place_endings()
	_save()


## Поступок на рассвете: не меню, а вещь, к которой подошёл.
func _do_ending(id: String) -> void:
	if _hud.in_dialogue() or _cut.active:
		return
	if id == "none":
		_end_without_choice()
		return
	if not Act2.ENDINGS.has(id):
		return
	_player.face(iso(_ending_spots[id]) - _player.position + Vector2(0, -1))
	if not _act2.ending_open(_story, id):
		_hud.open_dialogue([["valerka", "Валерка", String(_act2.ending_blocked(_story, id)), "worry"]])
		return
	_story.flags["ending"] = id
	_ending = id
	var lines: Array = (Act2.ENDINGS[id] as Dictionary)["lines"]
	_hud.open_dialogue(lines)
	_after_dialogue = func() -> void:
		_play_scene(String(Act2Scenes.EPILOGUES[id]))


## Уехать, ничего не тронув. Не концовка: в дневник идёт запись о том, что
## поступка не было, а флага "ending" так и не появляется.
func _end_without_choice() -> void:
	if _story.flags.has("act2_done"):
		return
	if _ending_spots.has("none"):
		_player.face(iso(_ending_spots["none"]) - _player.position + Vector2(0, -1))
	_hud.open_dialogue([
		["valerka", "Валерка", "Я не буду ничего трогать. Меня сюда не звали — и я не позову.", "worry"],
		["valerka", "Валерка", "Лодка на месте. Обратно тем же путём, что и пришёл.", "base"]])
	_after_dialogue = func() -> void:
		_play_scene("ep_none")


## Сцена «уехал, не выбрав» доиграна: запись, титул, сохранение.
func _finish_none() -> void:
	if _story.flags.has("act2_done"):
		return
	_story.flags["act2_done"] = true
	_story.flags["ending_none"] = true
	_story.note(_day.day, _day.clock_text(), String(Act2.NOBODY["note"]))
	_hud.banner("Конец", String(Act2.NOBODY["title"]))
	_save()


## Эпилог доигран: запись, титул главы, сохранение.
func _finish_act2() -> void:
	var ending: String = _ending
	if not Act2.ENDINGS.has(ending):
		return
	var data: Dictionary = Act2.ENDINGS[ending]
	_story.flags["act2_done"] = true
	_story.note(_day.day, _day.clock_text(), String(data["note"]))
	_hud.banner("Конец", String(data["title"]))
	_ending = ""
	_save()


## Запись в дневник и сохранение — без флага: флаг уже поставил конец сцены.
func _only_note(text: String) -> void:
	_story.note(_day.day, _day.clock_text(), text)
	_save()


## Дом обойдён весь — значит, ночь кончилась: за окнами сереет.
func _dawn_if_walked() -> void:
	for kind: String in Act2.ROOM_SCENES:
		if not _story.flags.has("room_" + kind + "_seen"):
			return
	_day.day += 1
	_day.minutes = float(7 * 60 + 10)
	_story.note(_day.day, _day.clock_text(), "Светает. Ночь кончилась так, как кончается всё в этом доме: без объявления.")
	_save()


## Сцена второго акта закончилась: запись в дневник, флаг, сохранение.
func _after_act2(flag: String, note: String) -> void:
	_pass(flag)
	_story.note(_day.day, _day.clock_text(), note)
	_save()


## Просто отметить, что шаг пройден, — без записи в дневник.
func _pass(flag: String) -> void:
	_story.flags[flag] = true


func _is_busy() -> bool:
	return _hud.in_dialogue() or _hud.map_open() or _hud.journal_open() or _hud.title_open() or _asleep \
			or _menu_open() or (_cut != null and _cut.active)


func _menu_open() -> bool:
	return _menu != null and _menu.is_open()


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


## Музыка (0.1.3): зона по месту и часу. Эпилоги и утро — своя тема рассвета;
## титул — ночная вполголоса; дом за рекой — шкатулка и во дворе, но тише.
func _music_kind() -> String:
	if _hud.title_open():
		return "menu"
	if _cut.active and _beat in ["morning", "ep_leave", "ep_name", "ep_burn", "ep_none"]:
		return "dawn"
	if _inside != "":
		if _in_act2():
			return "house"
		return "fire" if _day.minutes >= 18.0 * 60.0 else "day"
	if _in_act2():
		return "house"
	var m: float = _day.minutes
	if m >= 6.5 * 60.0 and m < 18.0 * 60.0:
		return "day"
	if m < 22.6 * 60.0:
		return "fire"
	return "night"


## Под диалогом, кат-сценой и в меню музыка приседает, а не обрывается.
func _music_duck() -> float:
	var d := 0.0
	if _hud.in_dialogue():
		d -= 7.0
	if _cut.active:
		d -= 4.0 if _music_kind() == "dawn" else 8.0
	if _menu_open():
		d -= 12.0
	return maxf(d, -18.0)


## Внутри лагерных помещений и во дворе чужого дома тема звучит тише.
func _music_soft() -> float:
	if _inside != "":
		return -4.0 if not _in_act2() else 0.0
	if _in_act2():
		return -6.0
	return 0.0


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
	# в ночь за рекой часы стоят: у этой ночи своё время, и его двигают сцены
	if not _is_busy() and not _in_act2():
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
	_update_weather(delta)
	if _scene_next != "":
		if not _is_busy() and _cut != null and not _cut.active:
			_scene_wait -= delta
			if _scene_wait <= 0.0:
				var room_scene := _scene_next
				_scene_next = ""
				_play_scene(room_scene)
	_tick_act()

	if _wander > 0.0:                           # dev: an aimless walk, to shake the camp out
		_wander -= delta
		if _path.is_empty() and not _hud.in_dialogue() and _inside == "":
			for attempt in 30:
				var cell := Vector2i(randi_range(4, int(grid.size.x) - 5), randi_range(4, int(grid.size.y) - 5))
				if not grid.is_free_cell(cell):
					continue
				var spot: Vector2 = iso(grid.center(cell))
				if spot.distance_to(_player.position) < 200.0:
					continue
				_walk_to(spot, false)
				break

	if not _warm_views.is_empty():              # one atlas per frame, in the background
		var job: Array = _warm_views.pop_front()
		(job[0] as Node2D).call("warm", String(job[1]))

	if _menu_open() != _menu_was:
		_menu_was = _menu_open()
		_hud.set_chrome(not _menu_was)
	if _shot_in > 0.0 and not _menu_open() and not _is_busy() and DisplayServer.get_name() != "headless":
		_shot_in -= delta
		if _shot_in <= 0.0:
			_shot_in = 8.0
			_grab_frame()            # a picture for the cards of the shifts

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
	if _quiet != null:
		_quiet.tick(delta, _player)
		if _dev_quiet:
			_quiet_log += delta
			if _quiet_log >= 1.0:
				_quiet_log = 0.0
				print("quiet: %s at %s, %.2f tiles from the player, alpha %.2f"
						% [_quiet.state(), str(_quiet.actor.tile.round()),
							_quiet.actor.tile.distance_to(_player.tile), _quiet.modulate.a])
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
	_sound.house(_inside, _day.darkness())
	_sound.music(_music_kind(), _day.darkness(), _music_duck(), _music_soft())
	_sound.mood(_day.darkness(), _player.is_walking())
	if _dev_house:
		_house_tick -= delta
		if _house_tick <= 0.0:
			_house_tick = 1.0
			print("%s  camp inside='%s'" % [_sound.debug_house(), _inside])
	if _dev_music:
		_music_tick -= delta
		if _music_tick <= 0.0:
			_music_tick = 1.0
			print("%s  camp inside='%s' minutes=%.0f" % [_sound.debug_music(), _inside, _day.minutes])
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
				"улики %d из %d" % [int(_act_clues()[0]), int(_act_clues()[1])])
	_hud.set_torch(_day.darkness() > 0.2 or _torch_on(), _torch_on())
	if _persist and not _is_busy():
		_save_in -= delta
		if _save_in <= 0.0:
			_save()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	if _menu_open():
		_menu.key(event)          # the menu keeps its own keys, the camp hears none of them
		return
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
				if _hud.map_open() or _hud.journal_open():
					_hud.close_map()
					_hud.close_journal()
				else:
					_open_pause()
			KEY_F5:
				if _persist and not _is_busy():
					save_to_slot(Saves.AUTO)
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
	var title: bool = _hud.title_open() or (_menu_open() and _menu.mode == "main")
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
		var amp := 0.45 if _player.running_now else 0.22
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
	# A nervous line used to rattle the whole shot: 0.6 × 2.4 px at 6 Hz read as a
	# earthquake, not as nerves. Now it is a slow breath — under a pixel, mostly.
	if _cinema > 0.05:
		var tense: float = _hud.tension() * _cinema
		_tense_smooth = lerpf(_tense_smooth, tense, 1.0 - exp(-delta * 3.0))
		if _tense_smooth > 0.01:
			_camera.position += Vector2(sin(_time * 2.3), cos(_time * 1.7)) * _tense_smooth * 0.55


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
	if settings != null and not settings.sparkles:
		_sparkles.points = PackedVector2Array()
		return
	var near := PackedVector2Array()
	for id: String in _spots:
		if _clue_here(id) and not id in _story.found and _story.ready_for(id, _night) \
				and _player.tile.distance_to(_spots[id]) < 9.0:
			near.append(_spot_at.get(id, iso(_spots[id])) + Vector2(0, -18))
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
func _rounds_cached(npc: Dictionary) -> Array:
	# the hour and the infection decide where a person goes, nothing else, so the
	# answer only has to be worked out when one of the two changes
	var key: int = _mode * 2 + (1 if (_alife != null and _alife.is_infected(npc["id"])) else 0)
	if int(npc.get("rounds_key", -999)) == key and not (npc.get("rounds", []) as Array).is_empty():
		return npc["rounds"]
	npc["rounds"] = _rounds(npc)
	npc["rounds_key"] = key
	return npc["rounds"]


func _rounds(npc: Dictionary) -> Array:
	if npc.get("keeper", false):
		return npc["route"]                 # она никуда не ходит: её место — башня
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
	_people_sorted = false
	_set_mode(_mode_now())
	for npc in _npcs:
		var route := _rounds(npc)
		var start := Vector2(route[0][0], route[0][1])
		_place_actor(npc["node"], grid.center(grid.nearest_free(grid.cell_of(start))))
		npc["hidden"] = _night and route.size() == 1 and not npc.get("keeper", false)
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
	if not _night or _hud.in_dialogue() or _inside != "" or _in_act2():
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
			_saves.erase(Saves.AUTO)         # смена окончена: продолжать её нечего
			_saved_game = _has_shift(),
		func() -> void:
			_menu.open_main())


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

# ------------------------------------------------------- the shifts on disk

## Is there a shift the player may continue?
func _has_shift() -> bool:
	for card: Dictionary in _saves.list():
		if _saves.usable(int(card["slot"])):
			return true
	return false


func save_list() -> Array:
	return _saves.list()


func slot_shot(slot: int) -> Texture2D:
	return _saves.thumbnail(slot)


func save_to_slot(slot: int) -> void:
	if not _persist:
		return
	_save_to(slot)
	_hud.banner("Смена сохранена", "Смена %d" % slot if slot != Saves.AUTO else "Автосохранение")


func load_slot(slot: int) -> void:
	var data: Dictionary = _saves.read(slot)
	if data.is_empty() or _saves.too_new(data):
		return
	_persist = true
	_apply_save(data)
	if _menu_open():
		_menu.close()
	_hud.banner("Смена продолжается", Saves.describe(data.get("meta", {})))


func erase_slot(slot: int) -> void:
	_saves.erase(slot)


func _to_main_menu() -> void:
	if _persist:
		_save_to(Saves.AUTO)
	_menu.open_main(true)


func _quit() -> void:
	if _persist:
		_save_to(Saves.AUTO)
	get_tree().quit()


func _open_pause() -> void:
	if _cut != null and _cut.active:      # a scene is playing: it is not pauseable
		return
	_menu.open_pause(_persist)


## Everything the interface asks of the picture and the sound.
func apply_settings() -> void:
	if settings == null:
		return
	if _sound != null:
		_sound.call("apply", settings.master, settings.camp, settings.voices)
	if _tuft_front != null:
		_tuft_front.visible = true
	for i in _tuft_chunks.size():
		var node := _tuft_chunks[i] as CanvasItem
		if node != null:
			node.visible = settings.grass >= 2 or (settings.grass == 1 and i % 2 == 0)
	for light: PointLight2D in _lights:
		light.shadow_enabled = settings.shadows
	if _fog != null:
		_fog.visible = settings.fog
	if _hud != null:
		_hud.set_ui_scale(settings.ui)
	if _menu != null:
		_menu.ui = settings.ui
	settings.store()


## The picture on the card of a shift: the camp as the player last saw it.
func _grab_frame() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	# a driver that hands back an empty frame must not paint the cards black
	var lit: bool = false
	for at: Vector2i in [Vector2i(320, 180), Vector2i(960, 180), Vector2i(640, 420), Vector2i(200, 600)]:
		if maxf(img.get_pixel(at.x, at.y).r, maxf(img.get_pixel(at.x, at.y).g, img.get_pixel(at.x, at.y).b)) > 0.02:
			lit = true
			break
	if lit:
		_shot_image = img


func _place_now() -> String:
	if _inside != "":
		return "в помещении"
	return _area if _area != "" else "в лагере"


func _save_payload() -> Dictionary:
	var data: Dictionary = _story.payload()
	data.merge({
		"minutes": _day.minutes, "day": _day.day, "visited": _visited, "torch": _torch_mode,
		"tile": [_door_back.x, _door_back.y] if _inside != "" else [_player.tile.x, _player.tile.y],
		"wear": _wear_save(), "alife": _alife.save(),
		"disturbed": _disturbed, "expelled": _expelled,
	})
	data["meta"] = {"day": _day.day, "time": _day.clock_text(), "place": _place_now(),
		"rating": int(round(_alife.rating)), "clues": _story.clue_count(),
		"when": Time.get_datetime_string_from_system(false, true).replace("T", " ").substr(0, 16)}
	return data


func _save_to(slot: int) -> bool:
	var ok: bool = _saves.write(slot, _save_payload())
	_auto_writes += 1
	if _shot_image != null and (slot != Saves.AUTO or _auto_writes % 5 == 1):
		_saves.store_shot(slot, _shot_image)     # the autosave gets a new picture once a minute
	_save_in = 12.0
	return ok


func _start(fresh: bool) -> void:
	if fresh:
		_saves.erase(Saves.AUTO)
		_reset_shift()
	elif _saves.usable(Saves.AUTO):
		_restore()
	if _menu_open():
		_menu.close()
	_hud.close_title()
	if _story.journal.is_empty():
		_story.note(_day.day, _day.clock_text(), "После ужина вышел пройтись по лагерю.")
	_place_endings()                        # act 2 may already be on from a dev flag
	_save()


## «Новая смена»: everything the shift had made is put back the way it was.
func _reset_shift() -> void:
	if _inside != "":
		_leave_room()
	_hud.close_map()
	_hud.close_journal()
	_hud.close_title()
	if _menu_open():
		_menu.close()
	_story = Story.new()
	_alife = Alife.new()
	_act1 = Act1.new()
	_act2 = Act2.new()
	_day = Daytime.new()
	_hud.act = _act1
	_hud.acts = [_act1, _act2]
	_hud.alife = _alife
	_visited = {}
	_torch_mode = -1
	_disturbed = false
	_expelled = false
	_mode = ROUNDS
	_wear_image.fill(Color(0, 0, 0))
	_wear_texture.update(_wear_image)
	_place_actor(_player, _vec(layout["spawn"]))
	_reset_npcs()
	_hud_stamp = ""
	_after_dialogue = Callable()
	_grace = 0.5
	_camera.position = _player.position + CAMERA_LIFT


func _restore() -> void:
	_apply_save(_saves.read(Saves.AUTO))


## Puts the camp back the way a shift left it: the investigation, the hour, the
## life of the people and the grass under their boots.
func _apply_save(data: Dictionary) -> void:
	if data.is_empty():
		return
	if _inside != "":
		_leave_room()
	_hud.close_map()
	_hud.close_journal()
	_story.load_data(data)
	_alife.load_save(data.get("alife", {}))
	_day.minutes = float(data.get("minutes", _day.minutes))
	_day.day = int(data.get("day", 1))
	_last_day = _day.day
	_visited = data.get("visited", {})
	_torch_mode = int(data.get("torch", -1))
	_disturbed = bool(data.get("disturbed", false))
	_expelled = bool(data.get("expelled", false))
	_wear_load(String(data.get("wear", "")))
	var t: Array = data.get("tile", [])
	if t.size() == 2:
		_place_actor(_player, grid.center(grid.nearest_free(grid.cell_of(Vector2(t[0], t[1])))))
	_path.clear()
	_goal = {}
	_reset_npcs()
	_mode = _mode_now()
	_grace = 6.0
	_camera.position = _player.position + CAMERA_LIFT
	_hud_stamp = ""


func _save() -> void:
	_save_in = 12.0
	if _persist and not _is_busy():
		_save_to(Saves.AUTO)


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
		if not _clue_here(id):
			continue
		var where: Vector2 = _spot_at.get(id, iso(_spots[id]))
		if not id in _story.found and world.distance_to(where + Vector2(0, -12)) < 30.0:
			_goal = {"kind": "clue", "ref": id}
			break
	if _can_sleep() and world.distance_to(iso(_bed) + Vector2(0, -30)) < 48.0:
		_goal = {"kind": "bed"}
	_path = _route(_player.tile, _goal_tile(_goal) if not _goal.is_empty() else untile(world))
	if not _path.is_empty():
		_marker.position = iso(_path[_path.size() - 1])
		_marker_life = 1.6


## Тихий заходит в комнату вместе с Валеркой: дом даёт ему сетку ходьбы.
func _quiet_enter(room: Dictionary) -> void:
	var kind := String(room.get("kind", ""))
	var want: bool = _story != null and _story.flags.has("act2") \
			and not _story.flags.has("ending") and kind in HOUSE_ROOMS
	if not want:
		return
	if _quiet == null:
		_quiet = Quiet.new()
		_quiet.name = "quiet"
		_quiet.camp = self
		_quiet.setup(figure_meta["tihiy"], _soft_shadow())
	if _quiet.get_parent() != null:
		(_quiet.get_parent() as Node).remove_child(_quiet)
	(room["node"] as Node2D).add_child(_quiet)
	_quiet.enter(room, _player.tile)


func _quiet_leave() -> void:
	if _quiet != null:
		_quiet.leave()


func _soft_shadow() -> Texture2D:
	if _shadow_soft == null:
		_shadow_soft = _radial([0.0, 0.6, 1.0],
				[Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)], 1.0)
	return _shadow_soft


func _move_npcs(delta: float) -> void:
	if _inside != "":
		return
	for npc in _npcs:
		if npc["hidden"]:
			continue
		var actor: Node2D = npc["node"]
		var route := _rounds_cached(npc)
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
			if _night and route.size() == 1 and int(npc["leg"]) == 0 and not npc.get("keeper", false):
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
		# кто стоит без дела — оборачивается на шаги
		if moved == 0.0 and not talking and not _night and (npc["path"] as Array).is_empty() \
				and _player.tile.distance_to(actor.tile) < 3.2:
			actor.face(_player.position - actor.position)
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


## How far a person stands from a piece of furniture, in tiles: zero when he is
## already at its edge. Measured against the box the piece takes on the floor,
## so the empty floor next to a room is never mistaken for the thing itself.
func _spot_gap(spot: Dictionary, tile: Vector2) -> float:
	var box: Rect2 = spot.get("box", Rect2(spot["at"], Vector2.ZERO))
	var dx: float = maxf(box.position.x - tile.x, tile.x - box.end.x)
	var dy: float = maxf(box.position.y - tile.y, tile.y - box.end.y)
	return Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()


## What E would do right now: {} or {kind, ref}.
func _target() -> Dictionary:
	var npc := _nearest_npc()
	var best := {} if npc.is_empty() else {"kind": "npc", "ref": npc}
	var best_d: float = INF if npc.is_empty() else _player.tile.distance_to(npc["node"].tile)
	if _house_door != Vector2.ZERO:
		var hd: float = _player.tile.distance_to(_house_door)
		if hd < SEARCH_RANGE and hd < best_d:
			best = {"kind": "house_door"}
			best_d = hd
	for id: String in _ending_spots:
		var d: float = _player.tile.distance_to(_ending_spots[id])
		if d < SEARCH_RANGE and d < best_d:
			best = {"kind": "ending", "ref": id}
			best_d = d
	for id: String in _spots:
		if not _clue_here(id):
			continue
		var d: float = _player.tile.distance_to(_spots[id])
		if not id in _story.found and d < SEARCH_RANGE and d < best_d:
			best = {"kind": "clue", "ref": id}
			best_d = d
	if _inside != "":
		for spot: Dictionary in _room["spots"]:
			if spot["taken"]:
				continue
			# distance to the piece, not to the middle of the room: Valerka has to
			# stand at it, so there is nothing to search in the empty air
			var d := _spot_gap(spot, _player.tile)
			if d < SPOT_REACH and d < best_d:
				best = {"kind": "spot", "ref": spot}
				best_d = d
		for door: Dictionary in (_room.get("doors", []) as Array):
			var dd: float = _player.tile.distance_to(door["at"] as Vector2)
			if dd < 1.6 and dd < best_d:
				best = {"kind": "room_door", "ref": door}
				best_d = dd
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
		"room_door":
			_walk_room(String(target["ref"]["to"]))
		"house_door":
			_enter("seni", _player.tile)
		"spot":
			_use_spot(target["ref"])
		"bed":
			_go_to_sleep("Лёг спать.")
		"ending":
			_do_ending(String(target["ref"]))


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
	if id == "smotr":
		_hud.open_dialogue(_story.keeper_talk(_day.day))
		_save()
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


## Сколько улик найдено в текущей главе и сколько их в ней всего.
func _act_clues() -> Array:
	var act := 2 if _story.flags.has("act2") else 1
	return [_story.clue_found(act), Story.clue_total(act)]


## Документ читают страницами в дневнике, а не строкой в диалоге.
func _read_doc(id: String) -> void:
	_hud.close_map()
	_hud.open_journal(_story, _day)
	_hud.journal_doc(id)


func _search(id: String) -> void:
	var night := _night
	var counts: bool = _story.ready_for(id, night)
	_player.face(_spot_at.get(id, iso(_spots[id])) - _player.position + Vector2(0, -1))
	_hud.open_dialogue(_story.clue_lines(id, night))
	if not counts:
		return
	_story.found.append(id)
	if night:
		_disturbed = true
	var spot: Dictionary = Story.clue(id)
	_story.note(_day.day, _day.clock_text(), String(spot["note"]))
	_after_dialogue = func() -> void:
		var tally := _act_clues()
		_hud.banner("Улика %d из %d" % [int(tally[0]), int(tally[1])], String(spot["title"]))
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
	elif target["kind"] == "room_door":
		at = iso(target["ref"]["at"] as Vector2) + Vector2(0, -46)
		text = "E — " + String(target["ref"]["label"])
	elif target["kind"] == "house_door":
		at = iso(_house_door) + Vector2(0, -30)
		text = "E — войти в дом"
	elif target["kind"] == "spot":
		# the label hangs over the piece itself, just above its drawn height
		var piece: Dictionary = target["ref"]
		at = iso(piece["at"]) + Vector2(0, -clampf(float(piece.get("h", 60.0)) * 0.72 + 24.0,
				58.0, 128.0))
		text = "E — " + ("заглянуть" if String(target["ref"]["kind"]) == "drawer" else "осмотреть")
	elif target["kind"] == "drawer":
		at = iso(target["ref"]["at"]) + Vector2(0, -26)
		text = "E — заглянуть в палату"
	elif target["kind"] == "ending":
		var where: Vector2 = iso(_ending_spots[target["ref"]])
		at = where + Vector2(0, -34)
		var label: String = String(Act2.NOBODY["label"]) if target["ref"] == "none" \
				else String(Act2.ACTIONS[target["ref"]]["label"])
		text = "E — " + label
	elif target["kind"] == "clue":
		var where: Vector2 = _spot_at.get(target["ref"], iso(_spots[target["ref"]]))
		at = where + Vector2(0, -34)
		if _player.position.distance_to(where) < 26.0:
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
func _toggle_map() -> void:
	if _hud.map_open():
		_hud.close_map()
		return
	if _hud.in_dialogue() or _hud.title_open() or _asleep or _inside != "":
		return
	_hud.close_journal()
	# only the six the shift is about — the other thirty are scenery with legs
	var marks := [{"pos": _player.position, "color": Color("#b6103e"), "label": _player.title}]
	for npc in _npcs:
		if not npc["hidden"] and String(npc["id"]) in CAST:
			marks.append({"pos": npc["node"].position, "color": Color("#a8712f"), "label": npc["node"].title})
	var places := []
	var found := 0
	for area: Dictionary in layout["areas"]:
		var known: bool = _visited.has(area["name"]) or area["known"]
		if known:                                  # the count matches the names on the map
			found += 1
		places.append({"pos": _vec(area["at"]) + Vector2(0, -40), "label": area["name"] if known else "?",
				"known": known})
	var sheet: Dictionary = _map_sheet.duplicate()
	sheet["marks"] = marks
	sheet["places"] = places
	sheet["counter"] = "Мест на карте: %d из %d" % [found, (layout["areas"] as Array).size()]
	_hud.open_map(sheet)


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
## Cheap fingerprint of where everybody stands: the sort below is the dearest
## thing in a frame, and most frames in a camp change nothing at all.
func _people_moved() -> bool:
	var sig := 0.0
	sig += _player.position.x * 3.0 + _player.position.y * 7.0
	for npc in _npcs:
		var p: Vector2 = npc["node"].position
		sig += p.x * 3.0 + p.y * 7.0
	if sig == _people_sig:        # exact: a slow step is still a step
		return false
	_people_sig = sig
	return true


func _sort_people() -> void:
	if _inside != "":
		return
	if _player.get_parent() != _scenery:     # just came back from a room
		_people_sorted = false
	if not _people_moved() and _people_sorted:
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
	_people_sorted = true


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
func _run_selftest() -> void:
	await get_tree().process_frame
	var battery: RefCounted = Selftest.new()
	battery.run(self)
	get_tree().quit(1 if not battery.fails.is_empty() else 0)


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
	if _prof and not _prof_acc.is_empty():
		var rows: Array = []
		var total := 0
		for key: String in _prof_acc:
			rows.append([int(_prof_acc[key]), key])
			total += int(_prof_acc[key])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var shares := ""
		for r: Array in rows.slice(0, 8):
			shares += "%s %.0f%%  " % [r[1], 100.0 * float(r[0]) / maxf(1.0, float(total))]
		print("per frame     ", shares)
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


## Баланс поиска: сколько идти от входа в комнату до каждой вещи в ней и от
## крыльца до каждой вещи во дворе. Печатается по `--balance` в любом прогоне.
func balance_report() -> String:
	var out := "balance:"
	var total := 0.0
	var worst := 0.0
	var worst_name := ""
	for kind: String in Rooms.HOUSE:
		var room: Dictionary = _rooms.room(kind, 0)
		var spawn: Vector2 = room["spawn"]
		var grid_room = room["grid"]
		var walked := 0.0
		var lines: Array = []
		for spot: Dictionary in room["spots"]:
			var cid := String(spot.get("clue", ""))
			if cid == "":
				continue
			var near: Vector2 = spot["near"]
			var steps: PackedVector2Array = grid_room.path(spawn, near)
			var walk := spawn.distance_to(near)
			if steps.size() >= 1:
				walk = spawn.distance_to(steps[0]) + near.distance_to(steps[steps.size() - 1])
				for i in range(1, steps.size()):
					walk += steps[i - 1].distance_to(steps[i])
			walked += walk
			lines.append("  %-8s %-14s %-22s %5.1f tiles" % [kind, cid, String(spot["label"]), walk])
			if walk > worst:
				worst = walk
				worst_name = "%s / %s" % [kind, cid]
		out += "\n" + "\n".join(lines)
		out += "\n  %-8s — %d things, %.1f tiles of walking" % [kind, lines.size(), walked]
		total += walked
	# двор: от крыльца до каждой уличной улики
	for id: String in Story.CLUES_HOUSE:
		var data: Dictionary = Story.CLUES_HOUSE[id]
		if not data.has("at") or not _spots.has(id):
			continue
		var at: Vector2 = _spots[id]
		var d: float = at.distance_to(_house_door) if _house_door != Vector2.ZERO else 0.0
		out += "\n  %-8s %-14s %-22s %5.1f tiles" % ["yard", id, "от крыльца", d]
		if d > worst:
			worst = d
			worst_name = "yard / " + id
	out += "\n  all rooms: %.1f tiles of walking; the farthest thing is %s, %.1f tiles" \
			% [total, worst_name, worst]
	return out


## `-- --shot file.png [--at x,y] [--goto x,y] [--keys W,D] [--wait s] [--talk id]
## [--map] [--savemap map.png] [--title] [--zoom z] [--time h:mm] [--day n]
## [--spot clue] [--found a,b] [--act] [--next n] [--journal tab] [--npc id,x,y]
## [--seen] [--saved] [--bench frames] [--click x,y] [--load] [--save]`
## (x,y are world pixels)
func _key_event(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func _scripted_shot(args: PackedStringArray) -> void:
	var value := func(flag: String) -> String:
		var i := args.find(flag)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var place := func(text: String) -> Vector2:
		var parts := text.split(",")
		return untile(Vector2(parts[0].to_float(), parts[1].to_float()))
	if args.has("--act2"):                     # dev: straight into the night across the river
		_story.flags["act1_done"] = true
		_story.flags["act2"] = 2
		_day.day = 2
		_day.minutes = float(22 * 60 + 45)
		_place_actor(_player, place.call("-2450,2560"))
		_place_endings()                       # во дворе — дверь в дом, а не поступок
		_reset_npcs()
	if args.has("--yard"):                    # dev: across the river, the house is waiting
		_story.flags["intro_done"] = true
		_story.flags["act1_done"] = true
		_story.flags["act2"] = 2
		_story.flags["crossing_done"] = true
		_story.flags["yard_done"] = true
		_day.day = 2
		_day.minutes = float(22 * 60 + 45)
		_place_actor(_player, place.call("-2450,2560"))
		_place_endings()                       # во дворе — дверь в дом, а не поступок
		_reset_npcs()
	if args.has("--coldone"):                  # dev: the night is over, the yard is on the player
		_story.flags["intro_done"] = true
		_story.flags["act1_done"] = true
		_story.flags["act2"] = 2
		_story.flags["crossing_done"] = true
		_story.flags["yard_done"] = true
		_story.flags["hall_done"] = true
		_story.flags["candle_done"] = true
		_story.flags["nursery_done"] = true
		_story.flags["cellar_done"] = true
		_story.flags["attic_done"] = true
		_story.flags["morning_done"] = true
		_day.day = 3
		_day.minutes = float(7 * 60 + 20)
		_place_endings()
	if value.call("--time"):                    # после пресетов: --yard/--coldone иначе затирают час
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
		if not Story.all_clues().has(id):  # a typo on the command line is not a crash
			push_warning("--found: no such clue '%s'" % id)
			continue
		_story.found.append(id)
		_story.note(_day.day, _day.clock_text(), String(Story.clue(id)["note"]))
	for flag: String in String(value.call("--flags")).split(",", false):
		_story.flags[flag] = true          # dev: открыть разговор, который ещё не открыт
	if value.call("--spot") and _spots.has(value.call("--spot")):
		_place_actor(_player, _spots[value.call("--spot")] + Vector2(0.7, 0.5))
	if value.call("--npc"):
		var spec: PackedStringArray = String(value.call("--npc")).split(",")
		var who: Dictionary = _npc(spec[0])
		if not who.is_empty() and spec.size() >= 3:
			_place_actor(who["node"], untile(Vector2(spec[1].to_float(), spec[2].to_float())))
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
		_door_back = _house_door if _house_door != Vector2.ZERO else _player.tile   # dev-вход: сейв из комнаты помнит порог
		_room_layer.add_child(room["node"])
		_inside = kind
		_room = room
		_people_sorted = false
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
		_quiet_enter(room)
	if args.has("--balance"):
		print(balance_report())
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
		_saved_game = true
		_start(false)
	if value.call("--click"):
		var p: PackedStringArray = String(value.call("--click")).split(",")
		_walk_to(Vector2(p[0].to_float(), p[1].to_float()), false)
	if value.call("--keys") and _hud.in_dialogue():
		_hud.advance()                         # dev: a place line is not what the key was for
		await get_tree().process_frame
	for letter in String(value.call("--keys")).split(",", false):
		var press := InputEventKey.new()
		press.physical_keycode = OS.find_keycode_from_string(letter)
		press.pressed = true
		Input.parse_input_event(press)
	if value.call("--talk"):
		var partner: Dictionary = _npc(value.call("--talk"))
		if partner.is_empty():
			push_warning("--talk: nobody is called '%s'" % value.call("--talk"))
		else:
			_talk(partner)
	if args.has("--act"):
		_act()
	for i in String(value.call("--next")).to_int():
		_hud.advance()
		_hud.advance()
		for k in 3:
			await get_tree().process_frame
	if value.call("--journal"):
		if _hud.in_dialogue():                 # dev: the yard greets you with a line
			_hud.advance()
		_toggle_journal()
		_hud.journal_turn(String(value.call("--journal")).to_int())
		if value.call("--card"):
			_hud.journal_card(String(value.call("--card")))
	if value.call("--doc"):                    # the notebook open on a document page
		if _hud.in_dialogue():                 # dev: the yard greets you with a line
			_hud.advance()
		_toggle_journal()
		_hud.journal_doc(String(value.call("--doc")))
	if value.call("--plan"):                   # the notebook open on a plan of a house
		_toggle_journal()
		_hud.journal_room(String(value.call("--plan")))
	if args.has("--map") or value.call("--savemap"):
		if _hud.in_dialogue():
			_hud._dialogue.visible = false
		_toggle_map()
	if value.call("--wander"):
		_wander = String(value.call("--wander")).to_float()
	if value.call("--save-to"):
		_persist = true
		save_to_slot(String(value.call("--save-to")).to_int())
		for card: Dictionary in save_list():
			print("slot %d: exists %s %s" % [card["slot"], card["exists"], card["meta"]])
	if value.call("--load-from"):
		load_slot(String(value.call("--load-from")).to_int())
		print("loaded: day %d, clues %d, queue %s" % [_day.day, _story.clue_count(), _player.position])
	if args.has("--storm"):
		_weather.wet = 1.0
		_weather.storm = 1.0
	if args.has("--start-new"):                # как кнопка «Новая смена» в меню
		_start(true)
		print("new shift: day %d, clues %d, menu %s" % [_day.day, _story.clue_count(), _menu.is_open()])
	if args.has("--start-continue"):           # как кнопка «Продолжить смену»
		_start(false)
		print("continue: day %d, clues %d, menu %s" % [_day.day, _story.clue_count(), _menu.is_open()])
	if args.has("--menu"):
		_menu.open_main()
	if args.has("--saves"):
		_menu.open_main()
		_menu.open_saves(args.has("--writing"))
	if args.has("--settings"):
		_menu.open_settings()
	if args.has("--pause"):
		_open_pause()
	if args.has("--quit-menu"):
		_menu.open_main()
		_menu.key(_key_event(KEY_ESCAPE))
		print("menu after esc: ", _menu.mode, " open ", _menu.is_open())
	if value.call("--play"):                  # dev: start a scene and keep the window for the shot
		_play_scene(value.call("--play"))
	_place_endings()        # the flags above may have moved the night on; the yard follows
	var wait: String = value.call("--wait")
	await get_tree().create_timer(wait.to_float() if wait else 1.5).timeout
	# the headless server never draws a frame, so frame_post_draw would never come:
	# the scripted shots are also how the logic is tested, without a picture
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(value.call("--shot"))
		if value.call("--savemap"):        # the map fills the screen, so the screen is the map
			get_viewport().get_texture().get_image().save_png(value.call("--savemap"))
	print("camera ", _camera.position, " zoom ", _camera.zoom, " limits ", _camera.limit_left, ",", _camera.limit_top,
			",", _camera.limit_right, ",", _camera.limit_bottom, " cut ", _cut.active, " held ", _cut.cam_held, " target ", _cut.cam_target, " beat ", _beat)
	print("player at ", _player.position, " moved ", _player.position - from, " fps ", Engine.get_frames_per_second(),
			" wear peak ", snappedf(_wear_peak, 0.01))
	if args.has("--save"):
		_persist = true
		_save_to(Saves.AUTO)         # сцена в этот момент может идти — пишем всё равно
		var auto := String(_saves.path(Saves.AUTO))
		print("saved: ", auto, " exists ", FileAccess.file_exists(auto), " ",
				FileAccess.get_file_as_string(auto).length(), " bytes, clues ", _story.clue_count(),
				" busy ", _is_busy(), " persist ", _persist)
	var frames := String(value.call("--bench")).to_int()
	if frames > 0:
		var started := Time.get_ticks_usec()
		for i in frames:
			await get_tree().process_frame
		print("bench: %.1f ms per frame, %d draw calls, %d nodes, %d objects, %.0f MB" % [
				(Time.get_ticks_usec() - started) / 1000.0 / frames,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	get_tree().quit()
