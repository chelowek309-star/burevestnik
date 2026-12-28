extends Node2D
## Тихий — мальчик из дома за рекой. Не говорит, не отзывается на имя и ни на
## что не жалуется. Ходит по комнате, где стоит Валерка, и ступает туда, где
## Валерка был секунду назад: шаг в шаг, только с задержкой. Если на него
## посмотреть вблизи и постоять — его нет, а через полминуты он опять где-то
## стоит и складывает вещи.
##
## Комната даёт сетку ходьбы, лагерь — движение (camp._follow), так что походка
## у него та же, что у живых. На чердаке он не повторяет шаги: стоит спиной к
## окну и не поворачивается.

const Actor := preload("res://scripts/actor.gd")

const SAMPLE := 0.22          # как часто запоминается шаг Валерки
const LAG := 1.15             # на сколько он отстаёт
const PACE := 0.94            # и идёт чуть тише
const STARE := 1.8            # tiles: ближе этого взгляд уже не выдержать
const STARE_HOLD := 0.35      # сколько на него надо смотреть
const GONE_MIN := 9.0
const GONE_MAX := 16.0
const CHORE_AFTER := 4.5      # столько Валерка стоит — и мальчик берётся за дело
const FADE := 0.35

## mirror — повторяет шаги, back — стоит спиной (чердак), chore — занят делом,
## gone — его нет.
var mode := "mirror"
var camp: Node = null
var actor: Node2D = null
var room: Dictionary = {}
var vanishings := 0          # сколько раз исчезал: для дневника и проверок

var _steps: Array = []       # [[возраст, tile], ...] — свежие в конце
var _last_player := Vector2.ZERO   # где Валерка стоял в прошлом кадре
var _t := 0.0                # время с последнего запоминания
var _still := 0.0            # сколько Валерка не двигается
var _gone := 0.0
var _stare := 0.0
var _chore := 0.0
var _chore_at := Vector2.ZERO
var _path: Array = []
var _alpha := 1.0
var _want_alpha := 1.0
var _seed := 0


func setup(meta: Dictionary, shadow: Texture2D) -> void:
	actor = Actor.new()
	actor.visibility_layer = 2
	add_child(actor)
	actor.setup("tihiy", meta, shadow)
	actor.title = ""
	visible = false


## Вошёл в комнату: мальчик уже там — подальше от двери, лицом к Валерке.
func enter(where: Dictionary, player_tile: Vector2) -> void:
	room = where
	_seed += 1
	mode = "back" if String(where.get("kind", "")) == "attic" else "mirror"
	_path = []
	_steps = []
	_t = 0.0
	_still = 0.0
	_gone = 0.0
	_stare = 0.0
	_alpha = 1.0
	_want_alpha = 1.0
	modulate.a = 1.0
	rotation = 0.0
	visible = true
	actor.visible = true
	_chore_at = _chore_spot(where)
	if mode == "back":
		_place(_back_spot(where), player_tile)
	else:
		_place(_far_spot(where, player_tile, 2.6), player_tile)


## Вышел из комнаты: в следующей он появится сам.
func leave() -> void:
	visible = false
	room = {}
	_path = []
	_steps = []


func tick(delta: float, player: Node2D) -> void:
	if actor == null or room.is_empty():
		return
	_alpha = move_toward(_alpha, _want_alpha, delta / FADE)
	modulate.a = _alpha

	if mode == "gone":
		_gone -= delta
		if _gone <= 0.0:
			_appear(player)
		return

	var moved: float = player.tile.distance_to(_last_player) if _last_player != Vector2.ZERO else 0.0
	_last_player = player.tile
	# его тень и он сам ступают по тем же местам, где стоял Валерка
	_t += delta
	if _t >= SAMPLE:
		_t = 0.0
		_steps.append([0.0, player.tile])
		if _steps.size() > 40:
			_steps.pop_front()
	for step: Array in _steps:
		step[0] = float(step[0]) + delta
	while not _steps.is_empty() and float(_steps[0][0]) > LAG + 1.6:
		_steps.pop_front()

	# взгляд: он исчезает не от близости, а от того, что на него смотрят
	var near: float = player.tile.distance_to(actor.tile)
	var limit: float = 1.15 if mode == "back" else STARE
	if near < limit and _alpha > 0.6 and _looking(player):
		_stare += delta
		if _stare >= STARE_HOLD:
			_vanish()
			return
	else:
		_stare = 0.0

	# стоит — значит пора за дело
	if moved > 0.02:
		_still = 0.0
		if mode == "chore":
			mode = "mirror"
			_chore = 0.0
			rotation = 0.0
	else:
		_still += delta

	match mode:
		"back":
			# спиной к окну, лицом в комнату; вблизи не повернётся, он и так уйдёт
			actor.animate(delta, 0.0)
			rotation = 0.0
		"mirror":
			if _still > CHORE_AFTER:
				mode = "chore"
				_chore = 0.0
				_path = _route_to(_chore_at)
			_imitate(delta, player)
		"chore":
			_chore += delta
			if _path.is_empty() and actor.tile.distance_to(_chore_at) > 0.5:
				_path = _route_to(_chore_at)
			if not _path.is_empty():
				var covered := _walk(delta, PACE)
				actor.animate(delta, covered)
				rotation = 0.0
			else:
				# качает пустую кровать: медленно вперёд и обратно
				actor.animate(delta, 0.0)
				rotation = 0.085 * sin(_chore * 1.5)


func _imitate(delta: float, player: Node2D) -> void:
	var goal := Vector2.INF
	for step: Array in _steps:
		if float(step[0]) >= LAG:
			goal = step[1]
			break
	if goal == Vector2.INF:
		actor.animate(delta, 0.0)
		return
	if actor.tile.distance_to(player.tile) < 1.9:       # ближе двух шагов не подходит
		actor.animate(delta, 0.0)
		_path = []
		return
	if _path.is_empty() or (Vector2(_path[_path.size() - 1]) as Vector2).distance_to(goal) > 0.7:
		_path = _route_to(goal)
	if _path.is_empty():
		actor.animate(delta, 0.0)
		return
	var covered := _walk(delta, PACE * 82.0)
	actor.animate(delta, covered)


## Один шаг по намеченному пути: остаток пути и сколько земли пройдено.
func _walk(delta: float, pace: float) -> float:
	if camp == null:
		return 0.0
	var covered: float = camp._follow(actor, _path, pace, delta)
	return covered


## Валерка смотрит в его сторону: угол между его лицом и мальчиком меньше прямого.
func _looking(player: Node2D) -> bool:
	var dir := _screen_between(player.tile, actor.tile)
	if dir.length_squared() < 0.0001:
		return true
	var facing := float(player.facing) * PI / 4.0 if "facing" in player else 0.0
	return absf(angle_difference(facing, dir.angle())) < PI / 2.2


## Куда смотреть: направление на экране, а не на карте.
func _screen_between(from_tile: Vector2, to_tile: Vector2) -> Vector2:
	if camp != null:
		return camp.iso(to_tile) - camp.iso(from_tile)
	return to_tile - from_tile


func _route_to(goal: Vector2) -> Array:
	if camp == null or room.is_empty():
		return []
	return camp._route(actor.tile, goal)


func _vanish() -> void:
	mode = "gone"
	vanishings += 1
	_want_alpha = 0.0
	_gone = GONE_MIN + float((_seed * 7 + vanishings * 5) % 7)
	_path = []
	_steps = []
	_stare = 0.0
	actor.animate(0.0, 0.0)


func _appear(player: Node2D) -> void:
	if String(room.get("kind", "")) == "attic":
		_place(_back_spot(room), player.tile)
	else:
		_place(_far_spot(room, player.tile, 2.8), player.tile)
	mode = "back" if String(room.get("kind", "")) == "attic" else "mirror"
	_alpha = 0.0
	_want_alpha = 1.0
	modulate.a = 0.0
	_still = 0.0
	_gone = 0.0


func _place(t: Vector2, look_at_tile: Vector2) -> void:
	if camp != null:
		camp._place_actor(actor, t)
	else:
		actor.tile = t
		actor.position = t
	if mode == "back":
		actor.face(-Vector2(0.6, 1.0))          # спиной к окну, лицом в комнату
	else:
		actor.face(_screen_between(look_at_tile, t))


## Свободное место в комнате подальше от Валерки: ровное, а не в углу за ящиками.
## Считаем по сетке самой комнаты: bounds комнаты — это экранная рамка камеры,
## а не тайлы, по ней место не выбрать.
func _far_spot(where: Dictionary, from: Vector2, least: float) -> Vector2:
	var grid: RefCounted = where.get("grid", null)
	if grid == null:
		return from + Vector2(2, 0)
	var middle := Vector2.ZERO
	var free := 0
	for y: int in int(grid.size.y):
		for x: int in int(grid.size.x):
			if grid.is_free_cell(Vector2i(x, y)):
				middle += grid.center(Vector2i(x, y))
				free += 1
	if free == 0:
		return from
	middle /= float(free)
	var best := from
	var best_score := -1.0
	var far := from
	var far_d := -1.0
	for y: int in int(grid.size.y):
		for x: int in int(grid.size.x):
			var cell := Vector2i(x, y)
			if not grid.is_free_cell(cell):
				continue
			var t: Vector2 = grid.center(cell)
			var d: float = t.distance_to(from)
			if d > far_d:
				far_d = d
				far = t
			# не в самый дальний угол: там он за краем экрана, а не в комнате
			var score: float = -absf(d - (least + 0.7)) + t.distance_to(middle) * 0.45
			if d >= least and score > best_score:
				best_score = score
				best = t
	if best_score < 0.0:                 # в комнате тесно: хоть куда-нибудь, но не под ноги
		return far
	return best


## Чердак: он стоит спиной к окну, лицом в комнату, и его видно всего — не
## из-за бочки и не из-за ящиков.
func _back_spot(where: Dictionary) -> Vector2:
	var origin: Vector2 = where.get("origin", Vector2.ZERO)
	var size: Vector2 = where.get("size", Vector2(4, 4))
	return _clear_spot(where, origin + Vector2(size.x * 0.46, size.y * 0.30))


## Свободное место, из-за которого его не заслоняет мебель: считаем, сколько
## места занимает его фигура на экране, и сверяем с тем, что нарисовано вокруг.
func _clear_spot(where: Dictionary, want: Vector2) -> Vector2:
	var grid: RefCounted = where.get("grid", null)
	if grid == null:
		return want
	var props: Array = where.get("props", [])
	var best := want
	var best_score := INF
	for y: int in int(grid.size.y):
		for x: int in int(grid.size.x):
			var cell := Vector2i(x, y)
			if not grid.is_free_cell(cell):
				continue
			var t: Vector2 = grid.center(cell)
			var me := _body_rect(t)
			var hidden := false
			for prop: Dictionary in props:
				var painted: Rect2 = prop.get("painted", Rect2())
				if painted.size.x > 0.0 and painted.intersects(me):
					hidden = true
					break
			if hidden:
				continue
			var score: float = t.distance_to(want)
			if score < best_score:
				best_score = score
				best = t
	return best


func _body_rect(t: Vector2) -> Rect2:
	var h: float = actor.height if actor != null else 62.0
	var at: Vector2 = camp.iso(t) if camp != null else t
	return Rect2(at + Vector2(-h * 0.26, -h), Vector2(h * 0.52, h + 4))


## Где он возится, когда Валерка стоит: у кровати, стола или у окна.
func _chore_spot(where: Dictionary) -> Vector2:
	var spots: Array = where.get("spots", [])
	var named := ["bed", "table", "window", "shelf"]
	for want: String in named:
		for spot: Dictionary in spots:
			if String(spot.get("prop", "")).contains(want) or String(spot.get("label", "")).contains(want):
				return spot.get("near", spot.get("at", Vector2.ZERO))
	if not spots.is_empty():
		return spots[0].get("near", spots[0].get("at", Vector2.ZERO))
	return Vector2(where.get("spawn", Vector2.ZERO))


## Что видно в дневнике: он в комнате или его нет.
func state() -> String:
	if actor == null or room.is_empty():
		return "нет"
	match mode:
		"gone":
			return "исчез"
		"back":
			return "стоит спиной"
		"chore":
			return "занят делом"
	return "повторяет шаги"
