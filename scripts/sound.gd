extends Node
## Every sound of the camp: wind over the field, the campfire, the river,
## crickets after lights out, boots on grass, earth and planks, the loudspeaker
## and the quiet talk of a portrait. The samples are synthesised by
## tools/sound.py, so the project carries no recordings.
##
## Usage from camp.gd: `begin(fires, river, horns)` once, `mood(dark)` every
## frame, `step(kind, at, loud, pitch)` when a boot lands.

const DIR := "res://assets/sound/"
const BUS_CAMP := "camp"          # wind, fire, water, the loudspeaker, the night
const BUS_VOICES := "voices"      # boots, creaks, the talk of portraits
const POOL := 10                 # voices for footsteps and creaks
const STEP_KINDS := ["grass", "dirt", "wood"]
## Все говорящие (0.1.3). Держится вровень с таблицей голосов в tools/sound.py;
## Тихого здесь нет намеренно — у него голоса нет.
const VOICE_IDS := ["valerka", "igor", "veronika", "lyovka", "nastya", "nosatov", "serp",
	"smotr", "golos", "other", "arkady", "zavhoz",
	"alla", "ira", "katya", "lena", "lyuba", "nadya", "nina", "olya", "polya", "roza",
	"valya", "vera", "zina", "toma",
	"gena", "grishka", "kirill", "kostya", "mishka", "petka", "romka", "senya", "slava",
	"stepan", "syoma", "tolik", "vitya", "vovka"]

# Levels, in decibels, and all of them quiet: the camp should be heard, not
# shout. Two passes down from the first take — around eighteen decibels in
# all — so the sounds sit under the music of the scene instead of on top of it.
# If it is still too loud, take another 6 off each number below.
const VOL_WIND := -31.0          # wind over the field, daytime
const VOL_WIND_DARK := -25.0     # the same wind at night, when nothing else plays
const VOL_NIGHT := -58.0         # crickets and frogs, before dark
const VOL_NIGHT_FULL := -38.0    # ...and after lights out
const VOL_FIRE := -28.0
const VOL_WATER := -27.0
const VOL_HORN := -23.0          # the loudspeaker is still the loudest thing here
const VOL_STEP := -23.0
const VOL_CREAK := -32.0
const VOL_VOICE := -31.0
const VOL_RAIN := -22.0
# Дом за рекой: у него свой голос, и он тише лагеря — в пустой комнате слышно
# собственное дыхание, а не ветер.
const VOL_ROOM := -26.0          # гул пустой комнаты и оседающее дерево
const VOL_RAFTERS := -29.0       # ветер в стропилах чердака
const VOL_CANDLE := -40.0        # свеча и керосинка
# Музыка (0.1.3): темы синтезированы в tools/sound.py. Она тише эффектов и
# голосов и никогда не играет одна на весь лагерь: под разговором и в кат-сцене
# camp.gd добавляет duck, рампы в mood() дотягивают уровни за пару секунд.
const VOL_MUSIC_DAY := -39.0     # лагерь днём: арпеджио на грани слуха
const VOL_MUSIC_FIRE := -36.0    # вечер у костра
const VOL_MUSIC_NIGHT := -34.0   # ночь, башня, сон
const VOL_MUSIC_HOUSE := -31.0   # дом за рекой: музыкальная шкатулка
const VOL_MUSIC_DAWN := -32.0    # рассвет и эпилоги
const VOL_MUSIC_MENU := -35.0    # титул и меню (та же ночная тема, тише)
const MUSIC_ZONES := ["day", "fire", "night", "house", "dawn", "menu"]

var _steps := {}                 # kind -> [AudioStreamWAV]
var _voices := {}                # figure id -> AudioStreamWAV
var _voices_long := {}           # figure id -> длинный вариант для длинных реплик
var _wind: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var _night: AudioStreamPlayer
var _room: AudioStreamPlayer
var _rafters: AudioStreamPlayer
var _candle: AudioStreamPlayer
var _house_want := {"room": -80.0, "rafters": -80.0, "candle": -80.0}
var _house_kind := ""            # в какой комнате он сейчас (для --housedebug)
var _music := {}                 # zone -> AudioStreamPlayer (тема зоны)
var _music_want := {}            # zone -> целевой уровень, dB
var _music_kind := ""            # активная зона (для --musicdebug)
var _fire: Array[AudioStreamPlayer2D] = []
var _water: Array[AudioStreamPlayer2D] = []
var _horn: Array[AudioStreamPlayer2D] = []
var _pool: Array[AudioStreamPlayer2D] = []
var _next := 0
var _wind_wanted := 0.0
var _night_wanted := 0.0
var _creak_in := 14.0
var _night_level := 0.0
var _creak_at := Vector2.ZERO
var _started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for kind: String in STEP_KINDS:
		_steps[kind] = []
		for i in range(1, 5):
			var path := "%sstep_%s_%d.wav" % [DIR, kind, i]
			if ResourceLoader.exists(path):
				_steps[kind].append(load(path) as AudioStreamWAV)
	for id: String in VOICE_IDS:
		var path := "%svoice_%s.wav" % [DIR, id]
		if ResourceLoader.exists(path):
			_voices[id] = load(path) as AudioStreamWAV
		var path_long := "%svoice_%s_long.wav" % [DIR, id]
		if ResourceLoader.exists(path_long):
			_voices_long[id] = load(path_long) as AudioStreamWAV
	_wind = _looper("wind", VOL_WIND)
	_rain = _looper("rain", -80.0)
	_thunder = _looper("thunder", VOL_RAIN)
	_thunder.stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_night = _looper("night", VOL_NIGHT)
	_room = _looper("room", -80.0)
	_rafters = _looper("rafters", -80.0)
	_candle = _looper("candle", -80.0)
	for zone: String in MUSIC_ZONES:
		_music[zone] = _looper("music_night" if zone == "menu" else "music_" + zone, -80.0)
		_music_want[zone] = -80.0
	for i in POOL:
		var p := AudioStreamPlayer2D.new()
		p.bus = BUS_VOICES
		p.max_distance = 900.0
		p.attenuation = 1.4
		add_child(p)
		_pool.append(p)


## Two groups of sound, so the player can turn the camp down without losing
## the boots under his own feet.
func _ensure_buses() -> void:
	for name: String in [BUS_CAMP, BUS_VOICES]:
		if AudioServer.get_bus_index(name) == -1:
			var i := AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, name)
			AudioServer.set_bus_send(i, "Master")


## Applies the three levels from the settings, 0..1 each.
func apply(master: float, camp: float, voices: float) -> void:
	AudioServer.set_bus_volume_db(0, _db(master))
	for pair: Array in [[BUS_CAMP, camp], [BUS_VOICES, voices]]:
		var i := AudioServer.get_bus_index(String(pair[0]))
		if i >= 0:
			AudioServer.set_bus_volume_db(i, _db(float(pair[1])))


static func _db(value: float) -> float:
	return -80.0 if value <= 0.01 else linear_to_db(value)


func _looper(name: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var path := DIR + name + ".wav"
	if ResourceLoader.exists(path):
		var stream := load(path) as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		player.stream = stream
	player.volume_db = volume
	player.bus = BUS_CAMP
	player.autoplay = false
	add_child(player)
	return player


func _placed(name: String, at: Vector2, volume: float, distance := 700.0) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	var path := DIR + name + ".wav"
	if ResourceLoader.exists(path):
		var stream := load(path) as AudioStreamWAV
		if name in ["fire", "water"]:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		p.stream = stream
	p.position = at
	p.bus = BUS_CAMP
	p.volume_db = volume
	p.max_distance = distance
	p.attenuation = 1.2
	add_child(p)
	return p


## Lays the fixed sources of the camp out: fires, the river, the loudspeakers.
func begin(fires: Array, river: Array, horns: Array) -> void:
	if _started:
		return
	_started = true
	for at: Vector2 in fires:
		_fire.append(_placed("fire", at, VOL_FIRE, 620.0))
		_fire[-1].play()
	var step := maxi(1, river.size() / 3)
	for i in range(0, river.size(), step):
		_water.append(_placed("water", river[i], VOL_WATER, 700.0))
		_water[-1].play()
	for at: Vector2 in horns:
		var p := _placed("horn", at, VOL_HORN, 2400.0)
		p.autoplay = false
		_horn.append(p)
	_wind.play()
	_night.play()
	_room.play()
	_rafters.play()
	_candle.play()
	for zone: String in MUSIC_ZONES:
		(_music[zone] as AudioStreamPlayer).play()
	_rain.play()
	_thunder.play()
	_thunder.stop()
	if OS.is_debug_build():
		print("sound: steps ", _steps.size(), " kinds, voices ", _voices.size(),
				", fires ", _fire.size(), ", water ", _water.size(), ", horns ", _horn.size(),
				", wind ", _wind.stream != null, " night ", _night.stream != null,
				", music ", _music.size(), " zones")
	_night.volume_db = VOL_NIGHT


## Дом за рекой. `kind` — комната, в которой сейчас Валерка ("" — он на улице):
## у каждой свой голос. В подвале дом глуше, на чердаке под ветром гудит и скрипит,
## свеча слышна в трёх комнатах, где горит огонь.
func house(kind: String, dark := 0.0) -> void:
	_house_kind = kind
	var inside := kind != ""
	var room := VOL_ROOM
	if kind == "cellar":
		room -= 4.0                  # земля и полки глушат
	elif kind == "attic":
		room -= 2.0
	# к рассвету дом звучит ровнее: ночью он живой, днём просто старый
	room += 2.0 * clampf(1.0 - dark, 0.0, 1.0)
	_house_want["room"] = room if inside else -80.0
	_house_want["rafters"] = VOL_RAFTERS if kind == "attic" else -80.0
	_house_want["candle"] = VOL_CANDLE if kind in ["seni", "candle", "nursery"] else -80.0


## Отладка (--housedebug): что слышно в доме прямо сейчас, в децибелах.
func debug_house() -> String:
	return "house: %-8s room %6.1f  rafters %6.1f  candle %6.1f      (want %5.1f / %5.1f / %5.1f)" % [
		_house_kind if _house_kind != "" else "outside",
		_room.volume_db, _rafters.volume_db, _candle.volume_db,
		float(_house_want["room"]), float(_house_want["rafters"]), float(_house_want["candle"])]


## Музыка по зонам (0.1.3). `kind` — где сейчас Валерка: лагерь днём/вечером/ночью,
## дом за рекой, рассвет и эпилоги, титул. `duck` — сколько снять под разговором
## и кат-сценой, `soft` — тише внутри помещений и во дворе чужого дома.
func music(kind: String, dark := 0.0, duck := 0.0, soft := 0.0) -> void:
	_music_kind = kind
	for zone: String in MUSIC_ZONES:
		_music_want[zone] = -80.0
	match kind:
		"day":
			_music_want["day"] = VOL_MUSIC_DAY + duck + soft
		"fire":
			_music_want["fire"] = VOL_MUSIC_FIRE + duck + soft
		"night":
			_music_want["night"] = VOL_MUSIC_NIGHT + duck + soft
		"house":
			# к рассвету шкатулка звучит ровнее, как и сам дом
			_music_want["house"] = VOL_MUSIC_HOUSE + 2.0 * clampf(1.0 - dark, 0.0, 1.0) + duck + soft
		"dawn":
			_music_want["dawn"] = VOL_MUSIC_DAWN + duck + soft
		"menu":
			_music_want["menu"] = VOL_MUSIC_MENU + duck + soft


## Отладка (--musicdebug): какая тема играет и с какими уровнями.
func debug_music() -> String:
	var line := "music: %-8s" % [_music_kind if _music_kind != "" else "silent"]
	for zone: String in MUSIC_ZONES:
		var p: AudioStreamPlayer = _music[zone]
		line += " %s %6.1f/%5.1f" % [zone, p.volume_db, float(_music_want[zone])]
	return line


## Called every frame: darkness 0..1 decides the volume of the night voices.
func mood(dark: float, walking: bool) -> void:
	var night := clampf((dark - 0.25) / 0.55, 0.0, 1.0)
	_night_wanted = lerpf(VOL_NIGHT, VOL_NIGHT_FULL, night)
	_wind_wanted = lerpf(VOL_WIND, VOL_WIND_DARK, clampf(dark * 0.8 + (0.2 if walking else 0.0), 0.0, 1.0))
	if _wind and _wind.playing:
		_wind.volume_db = lerpf(_wind.volume_db, _wind_wanted, 0.02)
	if _night and _night.playing:
		_night.volume_db = lerpf(_night.volume_db, _night_wanted, 0.01)
	if _room and _room.playing:
		_room.volume_db = lerpf(_room.volume_db, float(_house_want["room"]), 0.03)
	if _rafters and _rafters.playing:
		_rafters.volume_db = lerpf(_rafters.volume_db, float(_house_want["rafters"]), 0.03)
	if _candle and _candle.playing:
		_candle.volume_db = lerpf(_candle.volume_db, float(_house_want["candle"]), 0.03)
	for zone: String in MUSIC_ZONES:
		var mp: AudioStreamPlayer = _music.get(zone)
		if mp != null and mp.playing:
			mp.volume_db = lerpf(mp.volume_db, float(_music_want[zone]), 0.02)
	_night_level = night


## Дождь: 0 — сухо, 1 — льёт. Уровень подкрадывается, а не прыгает.
func rain(level: float) -> void:
	if _rain == null:
		return
	var want := -80.0 if level <= 0.02 else VOL_RAIN + clampf(linear_to_db(level), -30.0, 0.0)
	_rain.volume_db = lerpf(_rain.volume_db, want, 0.06)


## Гром: один раскат, с треском в начале.
func thunder() -> void:
	if _thunder == null:
		return
	_thunder.pitch_scale = randf_range(0.9, 1.06)
	_thunder.volume_db = VOL_RAIN + randf_range(-4.0, 0.0)
	_thunder.play()


## A boot: `kind` is grass, dirt or wood, `at` the place on the ground.
func step(kind: String, at: Vector2, loud := 0.0, pitch := 1.0) -> void:
	var bank: Array = _steps.get(kind, _steps.get("grass", []))
	if bank.is_empty():
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = bank[randi() % bank.size()]
	p.position = at
	p.pitch_scale = clampf(pitch * randf_range(0.92, 1.09), 0.6, 1.6)
	p.volume_db = VOL_STEP + loud
	p.play()


## The loudspeaker: a tinny horn heard across the camp.
func horn() -> void:
	for p: AudioStreamPlayer2D in _horn:
		p.pitch_scale = randf_range(0.97, 1.03)
		p.play()
		return


## A branch or a door hinge somewhere at night.
func creak(at: Vector2) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	var path := DIR + "creak.wav"
	if not ResourceLoader.exists(path):
		return
	p.stream = load(path)
	p.position = at
	p.pitch_scale = randf_range(0.8, 1.15)
	p.volume_db = VOL_CREAK
	p.play()


## The small syllable a portrait makes while it talks. Длинная реплика играет
## длинным сэмплом: ритм слогов держится, а не рвётся на полуслове.
func voice(id: String, long_line := false) -> void:
	if id == "tihiy":
		return                       # Тихий не говорит — у него нет голоса
	var bank: Dictionary = _voices_long if long_line else _voices
	var stream: AudioStreamWAV = bank.get(id, bank.get("other", null))
	if stream == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = stream
	p.position = Vector2.ZERO
	p.pitch_scale = randf_range(0.94, 1.07)
	p.volume_db = VOL_VOICE
	if p is AudioStreamPlayer2D:
		p.max_distance = 4000.0
	p.play()
