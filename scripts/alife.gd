extends RefCounted
## The camp lives on its own: who Valerka is friends with, who is sweet on whom,
## who quarrels, what the pioneer rating is worth, and — every night, if nobody
## interferes — who the ones from the river take with them.

const NAMES := {
	"igor": "Игорь", "veronika": "Вероника", "nastya": "Анастасийка",
	"lyovka": "Лёвка", "serp": "Серп Иванович", "nosatov": "Доктор Носатов",
}
const PEERS := ["lyovka", "veronika", "nastya"]      # who may become a friend or more
const ADULTS := ["igor", "serp", "nosatov"]

## What each of them would be glad to get from Valerka's pockets.
const WANTS := {
	"lyovka": "пачка печенья", "veronika": "значок", "nastya": "фотография",
	"igor": "компас", "serp": "письмо", "nosatov": "сигареты",
}
const LOOT := ["пачка печенья", "значок", "фотография", "компас", "письмо", "сигареты",
		"перочинный ножик", "моток лески"]

## Who likes whom and who cannot stand whom before the shift even starts.
const PAIRS := [
	["veronika", "lyovka", true, "Вероника с Лёвкой всегда вместе — до первого серьёзного разговора."],
	["lyovka", "igor", false, "Лёвка побаивается Игоря и злится на него за всё сразу."],
	["nastya", "veronika", true, "Анастасийка ходит за Вероникой как за старшей сестрой."],
	["serp", "nosatov", false, "Серп Иванович и доктор спорят о каждом пустяке."],
	["nosatov", "nastya", true, "Доктор жалеет Анастасийку и всегда наливает ей чаю с мятой."],
	["igor", "serp", true, "Игорь для начальника лагеря — незаменимый человек."],
]

var fond := {}                # id -> 0..100, how warmly they treat Valerka
var talks := {}               # id -> how many times they have spoken
var friend := {}              # id -> true once a real friendship begins
var romance := {}             # id -> 0..3 steps along a romantic line
var infected := {}            # id -> day they came back from the river wrong
var order: Array = []         # who was taken, in order, for the diary
var wants := {}               # id -> what they would be glad to get
var rating := 62              # pioneer rating: what the camp thinks of Valerka
var log: Array = []           # [day, time, change, reason]
var items := {}               # item name -> how many in the pockets
var stolen := 0
var drawers := {}             # drawer id -> taken or left
var expelled := false
var spread := 0               # nights the ones from the river were left alone
var last_victim := ""


func _init() -> void:
	var start := {"veronika": 46.0, "nastya": 40.0, "lyovka": 52.0, "igor": 34.0,
			"serp": 30.0, "nosatov": 44.0}
	for id: String in NAMES:
		fond[id] = float(start.get(id, 40.0))
		talks[id] = 0
		friend[id] = false
		romance[id] = 0
		wants[id] = String(WANTS.get(id, ""))


# ------------------------------------------------------------------- relations

func warmth(id: String) -> float:
	return float(fond.get(id, 40.0))


func is_infected(id: String) -> bool:
	return infected.has(id)


func is_friend(id: String) -> bool:
	return bool(friend.get(id, false))


## One conversation. Returns {delta, note, lines, gift} for the camp to use.
func talk(id: String, day: int, time: String, night: bool, alone: bool) -> Dictionary:
	if is_infected(id):
		return {"delta": 0.0, "note": "", "lines": [], "gift": false}
	talks[id] = int(talks.get(id, 0)) + 1
	var delta := 2.6
	if night:
		delta += 1.8            # a talk after lights out means more
	if alone:
		delta += 1.2            # and a talk with nobody listening means most
	var before := warmth(id)
	fond[id] = clampf(before + delta, 0.0, 100.0)
	var note := ""
	var lines: Array = []
	if before < 30.0 and fond[id] >= 30.0:
		note = "%s больше не смотрит волком." % NAMES.get(id, id)
	if fond[id] >= 72.0 and not is_friend(id) and id in PEERS:
		friend[id] = true
		note = "%s теперь друг." % NAMES.get(id, id)
		lines = [[id, NAMES.get(id, id), "Слушай, Лагунов... если что — ты ко мне иди. Не к вожатым.", "smile"]]
	elif fond[id] >= 86.0 and is_friend(id) and id in PEERS and int(romance.get(id, 0)) == 0:
		romance[id] = 1
		note = "%s ждёт меня после отбоя у реки." % NAMES.get(id, id)
		lines = [[id, NAMES.get(id, id), "После отбоя... у реки. Только никому, ладно?", "worry"]]
	return {"delta": fond[id] - before, "note": note, "lines": lines, "gift": false}


## A present for somebody who has been waiting for it.
func gift(id: String) -> Dictionary:
	var want := String(wants.get(id, ""))
	if want == "" or int(items.get(want, 0)) <= 0:
		return {}
	items[want] = int(items[want]) - 1
	if int(items[want]) <= 0:
		items.erase(want)
	fond[id] = clampf(warmth(id) + 9.0, 0.0, 100.0)
	wants.erase(id)
	return {"item": want, "name": NAMES.get(id, id)}


## Who of the pair dislikes whom today, for a bit of camp gossip.
func gossip() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_usec() % 100000) + order.size() * 7
	var pair: Array = PAIRS[rng.randi() % PAIRS.size()]
	return String(pair[3])


## A hostile one may throw the first word — and then it is a scuffle.
func may_fight(id: String, day: int) -> bool:
	if id in ADULTS or is_friend(id) or is_infected(id):
		return false
	if warmth(id) > 24.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 977 + id.hash() + int(talks.get(id, 0)) * 31
	return rng.randf() < 0.45


# --------------------------------------------------------------- pioneer rating

func tier() -> String:
	if expelled:
		return "исключён"
	if rating >= 78.0:
		return "примерный"
	if rating >= 55.0:
		return "как все"
	if rating >= 34.0:
		return "на замечании"
	return "на грани"


func rate(change: float, reason: String, day: int, time: String) -> void:
	rating = clampf(rating + change, 0.0, 100.0)
	log.append([day, time, change, reason])
	while log.size() > 40:
		log.pop_front()
	if rating <= 8.0:
		expelled = true


func last_note() -> String:
	if log.is_empty():
		return ""
	var entry: Array = log[log.size() - 1]
	return "%s (%+d)" % [entry[3], int(entry[2])]


# ------------------------------------------------------------------ the pockets

func take(what: String) -> void:
	items[what] = int(items.get(what, 0)) + 1


func loot(index: int) -> String:
	var what: String = LOOT[index % LOOT.size()]
	take(what)
	return what


func pocket_line() -> String:
	if items.is_empty():
		return "Карманы пусты."
	var parts: Array = []
	for what: String in items:
		parts.append("%s%s" % [what, "" if int(items[what]) == 1 else " ×%d" % int(items[what])])
	parts.sort()
	return "В карманах: " + ", ".join(parts) + "."


func give_away(what: String) -> void:
	items[what] = int(items.get(what, 0)) - 1
	if int(items[what]) <= 0:
		items.erase(what)


# --------------------------------------------------------------------- the night

## Pitavtsy and the stratilat choose somebody new. `interfered` is true when
## Valerka was out after lights out and got in their way.
func nightly(day: int, interfered: bool) -> String:
	last_victim = ""
	for id: String in NAMES:
		fond[id] = clampf(warmth(id) + (0.8 if is_friend(id) else -0.4), 0.0, 100.0)
	if interfered:
		return ""
	spread += 1
	var chance := minf(0.34 + 0.11 * float(day - 1), 0.92)
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + spread * 131
	if rng.randf() > chance:
		return ""
	var pool: Array = []
	for id: String in PEERS + ["serp", "nosatov"]:
		if not is_infected(id):
			pool.append(id)
	if pool.is_empty():
		return ""
	# they take the lonely ones first: the ones Valerka has not been talking to
	pool.sort_custom(func(a: String, b: String) -> bool:
		var ka := warmth(a) - float(talks.get(a, 0)) * 4.0
		var kb := warmth(b) - float(talks.get(b, 0)) * 4.0
		return ka < kb)
	var victim: String = pool[rng.randi() % mini(2, pool.size())]
	infected[victim] = day
	order.append(victim)
	last_victim = victim
	return victim


func infected_line(id: String) -> Array:
	var name := String(NAMES.get(id, id))
	return [[id, name, "Ты слышал, как река зовёт... — он замолкает и смотрит мимо тебя.", "worry"],
		["valerka", "Валерка", "Что с тобой? Ты весь холодный.", "worry"],
		[id, name, "Ничего. Всё хорошо. Ложись спать, Лагунов. Скоро все лягут.", "base"]]


func friend_lines(id: String) -> Array:
	var name := String(NAMES.get(id, id))
	if int(romance.get(id, 0)) > 0:
		return [[id, name, "Я всё думаю про тот вечер у реки. Ты приходи, я буду ждать.", "smile"]]
	return [[id, name, "Ты если что — приходи. Мне с тобой не так страшно.", "smile"]]


# ------------------------------------------------------------------------ saving

func save() -> Dictionary:
	return {"fond": fond, "talks": talks, "friend": friend, "romance": romance,
			"infected": infected, "order": order, "wants": wants, "rating": rating,
			"log": log, "items": items, "stolen": stolen, "drawers": drawers,
			"expelled": expelled, "spread": spread}


func load_save(data: Dictionary) -> void:
	if data.is_empty():
		return
	fond = data.get("fond", fond)
	talks = data.get("talks", talks)
	friend = data.get("friend", friend)
	romance = data.get("romance", romance)
	infected = data.get("infected", infected)
	order = data.get("order", order)
	wants = data.get("wants", wants)
	rating = float(data.get("rating", rating))
	log = data.get("log", log)
	items = data.get("items", items)
	stolen = int(data.get("stolen", stolen))
	drawers = data.get("drawers", drawers)
	expelled = bool(data.get("expelled", expelled))
	spread = int(data.get("spread", spread))
