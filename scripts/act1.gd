extends RefCounted
## Первый акт: «Смена». Пять выводов в дневнике, пять сцен и два дня, за
## которые надо понять, что в лагере происходит. Дневник здесь не украшение:
## без записанных выводов ночь у заброшенного дома не наступит.

const DAY_END := 22 * 60 + 30      # когда смена ложится

## Выводы. В дневнике у каждого свой вопрос; пока нужного нет — карточка серая.
## needs: улики (id из story.CLUES), разговоры (talks) и уже записанные выводы.
const THOUGHTS := [
	{
		"id": "think_comments",
		"title": "Комары ли это?",
		"needs": {"clues": ["doctor", "board"], "talks": ["nosatov"], "thoughts": []},
		"text": "У троих из одной палаты — точки на шее. Они же «отличники» с доски. Комар не выбирает по списку.",
		"note": "Вывод: следы на шее — не комары. Их выбирают по списку.",
		"lines": [["valerka", "Валерка", "Значит, на доске не отличники. Значит, на доске — те, кого уже позвали.", "worry"],
				["valerka", "Валерка", "И выбраны они все из одной палаты. Как будто пробовали, как это работает.", "worry"]],
	},
	{
		"id": "think_night",
		"title": "Кто выходит после отбоя?",
		"needs": {"clues": ["tower", "boat"], "talks": ["serp"], "thoughts": []},
		"text": "Лодку отвязывали ночью, а в башне горит свеча. Кто-то живёт в темноте между лагерем и речкой.",
		"note": "Вывод: ночью кто-то берёт лодку и греется в башне при свече.",
		"lines": [["valerka", "Валерка", "Если он ходит через речку, значит, он там не один. Значит, их сторона — за водой.", "worry"],
				["valerka", "Валерка", "И он не прячется. Он просто не хочет, чтобы его видели днём.", "base"]],
	},
	{
		"id": "think_cap",
		"title": "Чья пилотка в болоте?",
		"needs": {"clues": ["cap"], "talks": ["lyovka"], "thoughts": []},
		"text": "Пилотка Лёвки — в болоте, а сам он говорит, что не ходил. И что ему стучали в окно.",
		"note": "Вывод: Лёвку звали ночью. Пилотка осталась в болоте, а он вернулся не весь.",
		"lines": [["valerka", "Валерка", "Он говорит «не помню». Так говорят не когда врут. Так говорят, когда не хотят вспоминать.", "worry"]],
	},
	{
		"id": "think_dont_call",
		"title": "Что значит «не зови в дом»?",
		"needs": {"clues": ["well"], "talks": ["nastya"], "thoughts": []},
		"text": "На колодце нацарапано «не зови в дом». Настя говорит: это про тех, кто зовёт ночью по имени.",
		"note": "Вывод: их нельзя приглашать. Приглашение — это и есть вход.",
		"lines": [["valerka", "Валерка", "Не «не впускай». Не зови. Значит, впустить можно — если позовёшь сам.", "worry"]],
	},
	{
		"id": "think_quiet",
		"title": "Почему «тихие» такие тихие?",
		"needs": {"clues": ["board"], "talks": [], "thoughts": ["think_comments", "think_cap"]},
		"text": "Тихие — это те, кого позвали. Они не болеют и не шалят: они уже не совсем свои.",
		"note": "Вывод: «тихие» — те, кто вернулся от воды. Их видно по послушанию, а не по следам.",
		"lines": [["valerka", "Валерка", "Лёвка тоже стал правильный. Обувь чистит. Режим соблюдает.", "worry"],
				["valerka", "Валерка", "Если он вернулся оттуда — значит, вернулся не он.", "worry"]],
	},
]

## Сцены первого акта. Условия проверяются в tick(); порядок — как в списке.
const BEATS = [
	{
		"id": "intro", "scene": "intro",
		"day": 1, "from": 0, "to": 24 * 60, "night": false, "clues": 0, "thoughts": 0,
	},
	{
		"id": "canteen", "scene": "canteen",
		"day": 1, "from": 12 * 60 + 20, "to": 15 * 60 + 20, "night": false, "clues": 1, "thoughts": 0,
	},
	{
		"id": "lineup", "scene": "lineup",
		"day": 1, "from": 13 * 60, "to": 18 * 60, "night": false, "clues": 2, "thoughts": 0,
	},
	{
		"id": "fire", "scene": "fire",
		"day": 1, "from": 19 * 60, "to": 24 * 60, "night": false, "clues": 4, "thoughts": 2,
	},
	{
		"id": "river", "scene": "river",
		"day": 1, "from": 21 * 60, "to": 23 * 60 + 30, "night": true, "clues": 3, "thoughts": 1,
	},
	{
		"id": "night1", "scene": "night1",
		"day": 1, "from": 22 * 60, "to": 24 * 60, "night": true, "clues": 4, "thoughts": 2,
	},
	{
		"id": "dawn", "scene": "dawn",
		"day": 2, "from": 0, "to": 9 * 60, "night": false, "clues": 5, "thoughts": 2,
	},
	{
		"id": "noon2", "scene": "noon2",
		"day": 2, "from": 10 * 60 + 30, "to": 17 * 60, "night": false, "clues": 6, "thoughts": 3,
	},
	{
		"id": "storm", "scene": "storm",
		"day": 2, "from": 17 * 60 + 20, "to": 21 * 60, "night": false, "clues": 6, "thoughts": 3,
	},
	{
		"id": "finale", "scene": "finale",
		"day": 2, "from": 21 * 60, "to": 24 * 60, "night": true, "clues": 7, "thoughts": 4,
	},
]

var fired := {}          # id сцены -> день, в который она уже прошла


## Выводы, готовые к записи: всё нужное уже в дневнике, но сам вывод не записан.
func ready(story: RefCounted) -> Array:
	var out := []
	for t: Dictionary in THOUGHTS:
		if story.flags.has(t["id"]):
			continue
		var ok := true
		for cid: String in t["needs"]["clues"]:
			if not cid in story.found:
				ok = false
		for npc: String in t["needs"]["talks"]:
			if not story.talks.has(npc) or int(story.talks[npc]) <= 0:
				ok = false
		for other: String in t["needs"]["thoughts"]:
			if not story.flags.has(other):
				ok = false
		if ok:
			out.append(t)
	return out


## Все выводы с пометкой, записан ли он — для страницы дневника.
func all_thoughts(story: RefCounted) -> Array:
	var out := []
	for t: Dictionary in THOUGHTS:
		var have := int(story.flags.get(t["id"], 0)) > 0
		var count := 0
		var total := 0
		for cid: String in t["needs"]["clues"]:
			total += 1
			if cid in story.found:
				count += 1
		for npc: String in t["needs"]["talks"]:
			total += 1
			if story.talks.has(npc) and int(story.talks[npc]) > 0:
				count += 1
		for other: String in t["needs"]["thoughts"]:
			total += 1
			if story.flags.has(other):
				count += 1
		out.append({"id": t["id"], "title": t["title"], "text": t["text"], "note": t["note"],
				"lines": t["lines"], "written": have, "ready": count == total, "count": count, "total": total})
	return out


func written(story: RefCounted) -> int:
	var n := 0
	for t: Dictionary in THOUGHTS:
		if story.flags.has(t["id"]):
			n += 1
	return n


## Записывает вывод: с этого дня он живёт в дневнике и в разговорах.
func commit(story: RefCounted, id: String, day: int, time: String) -> Dictionary:
	for t: Dictionary in THOUGHTS:
		if t["id"] != id:
			continue
		story.flags[id] = day
		story.note(day, time, String(t["note"]))
		return t
	return {}


## Какую сцену пора играть. Пустая строка — никакую.
func tick(story: RefCounted, day: int, minutes: int, night: bool) -> String:
	for beat: Dictionary in BEATS:
		if fired.has(beat["id"]):
			continue
		if story.flags.has(String(beat["id"]) + "_done"):   # уже видели в этой сохранёнке
			continue
		if day < int(beat["day"]):      # день — это «не раньше», а не «ровно»
			continue
		if minutes < int(beat["from"]) or minutes > int(beat["to"]):
			continue
		if bool(beat["night"]) != night:
			continue
		if story.clue_count() < int(beat["clues"]):
			continue
		if written(story) < int(beat["thoughts"]):
			continue
		fired[beat["id"]] = day
		return String(beat["scene"])
	return ""


## Куда ещё не ходил и что ещё не записал — одной строкой для дневника.
func hint(story: RefCounted) -> String:
	if not story.flags.has("intro_done"):
		return "Смена только началась. Присмотреться к лагерю."
	if written(story) < 2:
		return "Собрать больше и записать первые выводы — иначе ночью нечего будет думать."
	if written(story) < 4:
		return "Искать дальше: без четырёх выводов к заброшенному дому идти не с чем."
	if story.clue_count() < 7:
		return "Улик мало. На кладбище, у колодца и на башне ещё есть на что посмотреть."
	return "Всё сходится. Ночью — к дому за речкой."
