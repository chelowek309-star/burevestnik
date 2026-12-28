extends RefCounted
## Общая механика главы: выводы в дневнике, сцены по условиям, «что уже записано».
##
## Глава объявляет свои THOUGHTS и BEATS и отдаёт их через thoughts() и beats();
## всё остальное — здесь, поэтому вторая глава не копирует первую, а наследует.
## scripts/act1.gd — «Смена», scripts/act2.gd — «Дом за рекой».

var fired := {}          # id сцены -> день, в который она уже прошла


## Свои выводы и свои сцены: их объявляет глава.
func thoughts() -> Array:
	return []


func beats() -> Array:
	return []


## Выводы, готовые к записи: всё нужное уже в дневнике, но сам вывод не записан.
func ready(story: RefCounted) -> Array:
	var out := []
	for t: Dictionary in thoughts():
		if story.flags.has(t["id"]):
			continue
		if _has_all(story, t):
			out.append(t)
	return out


func _has_all(story: RefCounted, t: Dictionary) -> bool:
	for cid: String in t["needs"].get("clues", []):
		if not cid in story.found:
			return false
	for npc: String in t["needs"].get("talks", []):
		if not story.talks.has(npc) or int(story.talks[npc]) <= 0:
			return false
	for other: String in t["needs"].get("thoughts", []):
		if not story.flags.has(other):
			return false
	return true


func _progress(story: RefCounted, t: Dictionary) -> Array:
	var count := 0
	var total := 0
	for cid: String in t["needs"].get("clues", []):
		total += 1
		if cid in story.found:
			count += 1
	for npc: String in t["needs"].get("talks", []):
		total += 1
		if story.talks.has(npc) and int(story.talks[npc]) > 0:
			count += 1
	for other: String in t["needs"].get("thoughts", []):
		total += 1
		if story.flags.has(other):
			count += 1
	return [count, total]


## Все выводы с пометкой, записан ли он — для страницы дневника.
func all_thoughts(story: RefCounted) -> Array:
	var out := []
	for t: Dictionary in thoughts():
		var have := int(story.flags.get(t["id"], 0)) > 0
		var p := _progress(story, t)
		out.append({"id": t["id"], "title": t["title"], "text": t["text"], "note": t["note"],
				"lines": t["lines"], "written": have, "ready": p[0] == p[1],
				"count": p[0], "total": p[1]})
	return out


func written(story: RefCounted) -> int:
	var n := 0
	for t: Dictionary in thoughts():
		if story.flags.has(t["id"]):
			n += 1
	return n


## Записывает вывод: с этого дня он живёт в дневнике и в разговорах.
func commit(story: RefCounted, id: String, day: int, time: String) -> Dictionary:
	for t: Dictionary in thoughts():
		if t["id"] != id:
			continue
		story.flags[id] = day
		story.note(day, time, String(t["note"]))
		return t
	return {}


## Какую сцену пора играть. Пустая строка — никакую.
func tick(story: RefCounted, day: int, minutes: int, night: bool) -> String:
	for beat: Dictionary in beats():
		if fired.has(beat["id"]):
			continue
		if story.flags.has(String(beat["id"]) + "_done"):   # уже видели в этой сохранёнке
			continue
		if story.flags.has("skip_" + String(beat["id"])):
			continue
		if day < int(beat["day"]):      # день — это «не раньше», а не «ровно»
			continue
		if minutes < int(beat["from"]) or minutes > int(beat["to"]):
			continue
		if bool(beat.get("night", false)) != night:
			continue
		var blocked := false
		for need: String in beat.get("flags", []):
			if not story.flags.has(need):
				blocked = true
		if blocked:
			continue
		if story.clue_count() < int(beat.get("clues", 0)):
			continue
		if written(story) < int(beat.get("thoughts", 0)):
			continue
		fired[beat["id"]] = day
		return String(beat["scene"])
	return ""


## Куда ещё не ходил и что ещё не записал — одной строкой для дневника.
func hint(story: RefCounted) -> String:
	return ""
