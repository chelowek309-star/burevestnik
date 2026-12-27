extends RefCounted
## The investigation: what can be searched, what Valerka writes down, how
## people change, and saving the progress of the shift.

const SAVE := "user://burevestnik.json"

## Places to search. `at` is a world point next to the thing; `at_night` spots
## give their clue only after lights out (and once enough is known).
const CLUES := {
	"grave": {
		"at": [1525, 2420], "title": "Свежая земля", "hint": "Где-то, где на крестах нет фотографий.",
		"lines": [["Земля на холмике рыхлая, как на грядке. Копали совсем недавно.", "worry"],
				["И цветы положены сверху. Будто кто-то прощался... или ждал.", "worry"]],
		"note": "На старом кладбище свежая земля под цветами.",
	},
	"boat": {
		"at": [478, 1652], "title": "Мокрые вёсла", "hint": "У воды, там, где привязывают лодки.",
		"lines": [["Лодка привязана кое-как, а вёсла ещё мокрые.", "base"],
				["Кто-то плавал за речку. После отбоя, наверное.", "worry"]],
		"note": "Ночью кто-то брал лодку и плавал за речку.",
	},
	"cap": {
		"at": [250, 2560], "title": "Пилотка в болоте", "hint": "Там, где молчат лягушки.",
		"lines": [["В камышах пилотка. Чистая, будто выглаженная.", "base"],
				["Изнутри вышито: «Л. Х.»... Лёвка? Он же болота боится.", "worry"]],
		"note": "В болоте пилотка с инициалами «Л. Х.».",
	},
	"tower": {
		"at": [896, -772], "title": "Тёплый огарок", "hint": "Кому-то не спится в кирпичной башне.",
		"lines": [["Дверь заперта изнутри. А на пороге — огарок свечи.", "base"],
				["Воск ещё мягкий. Кто-то сидит там в темноте и не хочет, чтобы знали.", "worry"]],
		"note": "В водонапорной башне кто-то прячется при свече.",
	},
	"doctor": {
		"at": [986, 595], "title": "Журнал Носатова", "hint": "Белый домик с красным крестом.",
		"lines": [["В окно видно стол, а на нём раскрытый журнал.", "base"],
				["«Бледность, вялость, две точки на шее. Комары?» Три фамилии из одной палаты.", "worry"]],
		"note": "У Носатова записано: следы на шее у троих из одной палаты.",
	},
	"board": {
		"at": [407, 539], "title": "Крестики на доске", "hint": "Доска с фотографиями у клуба.",
		"lines": [["«Наши отличники». Под тремя фотографиями — карандашные крестики.", "base"],
				["Это те самые трое. Их хвалят: стали тихие, послушные, режим не нарушают.", "worry"]],
		"note": "«Отличники» — те же, у кого следы на шее. Слишком послушные.",
	},
	"well": {
		"at": [-2950, 1682], "title": "Надпись на срубе", "hint": "Далеко на западе, в лесу — старый колодец.",
		"lines": [["На срубе что-то выцарапано гвоздём.", "base"],
				["«НЕ ЗОВИ В ДОМ». И три креста рядом.", "worry"]],
		"note": "На колодце нацарапано: «Не зови в дом».",
	},
	"house": {
		"at": [-2605, 2470], "title": "Голос за досками", "hint": "Ночью, за речкой. Сначала разберись с остальным.",
		"at_night": true, "need": 4,
		"lines": [["За досками свет. Кто-то тихо читает клятву пионера... хором.", "worry"],
				["?", "Кто здесь? Лагунов?.. Не бойся. Пионер ничего не боится.", ""],
				["?", "Мы же из одного лагеря. Пригласи меня к себе.", ""],
				["Нет. Не зову. Уходи.", "worry"],
				["?", "...Позовёшь. Ещё вся смена впереди.", ""],
				["Окно погасло. Это не страшилки у костра. Они настоящие.", "worry"]],
		"note": "В заброшенном доме — они. Войти можно только по приглашению. Не звать.",
	},
}
## Said when the old house is searched too early.
const HOUSE_EARLY := {
	"day": [["Днём тут просто гнилые доски. Лёвка говорил: свет горит по ночам.", "base"]],
	"clues": [["Окно горит, а внутри тихо. Сначала надо понять, что вообще происходит.", "worry"]],
}

var found: Array = []             # clue ids, in the order they were found
var flags := {}
var journal: Array = []           # [day, time, text]
var talks := {}                   # npc id -> how many chats


func note(day: int, time: String, text: String) -> void:
	journal.append([day, time, text])


func clue_count() -> int:
	return found.size()


## Can this spot be searched for its clue right now?
func ready_for(id: String, night: bool) -> bool:
	var spot: Dictionary = CLUES[id]
	if spot.get("at_night", false) and not night:
		return false
	return found.size() >= int(spot.get("need", 0))


## Lines of the search, as [figure id, name, text, mood] for the dialogue box.
func clue_lines(id: String, night: bool) -> Array:
	var raw: Array = CLUES[id]["lines"]
	if not ready_for(id, night):
		raw = HOUSE_EARLY["day" if not night else "clues"]
	return raw.map(func(line: Array) -> Array:
		if line.size() == 3:          # someone else speaks
			return ["", "Голос", line[1], "base"]
		return ["valerka", "Валерка", line[0], line[1]])


## A one-off or changed conversation, [] when the person has nothing special.
func special_talk(npc: String, day: int) -> Array:
	match npc:
		"lyovka":
			if flags.has("think_quiet") and not flags.has("lyovka_after_quiet"):
				flags["lyovka_after_quiet"] = day
				return [["lyovka", "Лёвка", "Лагунов. Ты почему не спишь?", "base"],
						["valerka", "Валерка", "А ты?", "worry"],
						["lyovka", "Лёвка", "Мне не надо спать. Мне надо, чтобы ты не видел, как я выхожу.", "base"],
						["valerka", "Валерка", "Лёвка...", "worry"],
						["lyovka", "Лёвка", "Спи. И дверь держи закрытой, я всё равно войти не смогу.", "base"]]
			if "cap" in found and not flags.has("lyovka_asked"):
				flags["lyovka_asked"] = day
				return [["valerka", "Валерка", "Лёвка, это не твоя пилотка? Из болота.", "worry"],
						["lyovka", "Лёвка", "Моя... Только я туда не ходил. Честное пионерское.", "base"],
						["lyovka", "Лёвка", "Мне кто-то в окно стучал. Просил впустить. Я подумал — приснилось.", "base"],
						["valerka", "Валерка", "И ты впустил?", "worry"],
						["lyovka", "Лёвка", "...Не помню.", "base"]]
			if flags.has("lyovka_asked") and day > int(flags["lyovka_asked"]):
				flags["lyovka_changed"] = true
				return [["lyovka", "Лёвка", "Доброе утро, Лагунов. Ты почистил обувь? Пионер должен быть опрятным.", "base"],
						["valerka", "Валерка", "Ты чего? А твои записи — кто ночью выходит?", "worry"],
						["lyovka", "Лёвка", "Никто не выходит. Ночью пионеры спят. И ты спи, Лагунов. Крепко.", "base"]]
		"igor":
			if flags.has("storm_done") and not flags.has("igor_after_storm"):
				flags["igor_after_storm"] = day
				return [["igor", "Игорь", "Ты видел то же, что и я. И про лодку, и про свечу.", "base"],
						["valerka", "Валерка", "И вы видели. И молчите.", "worry"],
						["igor", "Игорь", "Я здесь четвёртый год. На пятую смену не остаюсь.", "base"],
						["igor", "Игорь", "Сегодня ночью из корпуса — ни шагу. Совсем.", "base"]]
			if found.size() >= 4 and not flags.has("igor_warned"):
				flags["igor_warned"] = true
				return [["igor", "Игорь", "Я вижу, как ты везде суёшь нос, Лагунов.", "base"],
						["igor", "Игорь", "Заметишь что-то странное — сначала ко мне. И ночью никого к себе не зови. Никого.", "base"],
						["valerka", "Валерка", "Вы тоже знаете?..", "worry"],
						["igor", "Игорь", "Марш отсюда.", "base"]]
		"nastya":
			if flags.has("think_dont_call") and not flags.has("nastya_after_well"):
				flags["nastya_after_well"] = day
				return [["nastya", "Настя", "На вот. Нитку. Бабушка говорила: обвяжи руку и не развязывай до утра.", "base"],
						["valerka", "Валерка", "Это работает?", "worry"],
						["nastya", "Настя", "Не знаю. Но бабушка дожила до восьмидесяти в деревне, где все умирали молодыми.", "base"]]
			if "board" in found and not flags.has("nastya_asked"):
				flags["nastya_asked"] = day
				return [["valerka", "Валерка", "Настя, ты видела доску у клуба? Там под фотографиями крестики.", "worry"],
						["nastya", "Настя", "Видела. Только это не крестики. Это «не отвечать». Так вожатые между собой говорят.", "base"],
						["valerka", "Валерка", "Кому не отвечать?", "worry"],
						["nastya", "Настя", "Тем, кто зовёт ночью по имени. Мне бабушка то же самое говорила.", "base"]]
		"nosatov":
			if flags.has("noon2_done") and not flags.has("nosatov_after_noon"):
				flags["nosatov_after_noon"] = day
				return [["valerka", "Валерка", "Вы написали «комары», чтобы журнал никто не читал.", "worry"],
						["nosatov", "Носатов", "Написал. И буду писать, пока сам не пойму, что это.", "base"],
						["nosatov", "Носатов", "Мне пятьдесят два. Я не хочу умереть от того, чему не знаю названия.", "base"]]
			if "doctor" in found and not flags.has("nosatov_asked"):
				flags["nosatov_asked"] = day
				return [["nosatov", "Носатов", "Ты читал мой журнал. Не отпирайся, у тебя лицо виноватое.", "base"],
						["valerka", "Валерка", "Что это за точки на шее?", "worry"],
						["nosatov", "Носатов", "Укусы. Утром были. Я таких не видел ни на фронте, ни после.", "base"],
						["nosatov", "Носатов", "И ещё: трое из одной палаты стали... тихие. Слишком тихие.", "base"]]
		"serp":
			if "boat" in found and not flags.has("serp_asked"):
				flags["serp_asked"] = day
				return [["serp", "Серп", "Лодку кто-то отвязывал. Вёсла мокрые, а я на них смотрел вчера — сухие были.", "base"],
						["valerka", "Валерка", "Кто мог?", "worry"],
						["serp", "Серп", "Кто угодно, у кого нет лица. Я по ночам за речку гляжу: не ходи туда, парень.", "base"]]
		"veronika":
			if "doctor" in found and not flags.has("veronika_asked"):
				flags["veronika_asked"] = true
				return [["veronika", "Вероника", "Валера, что это ты крутишься у медпункта?", "base"],
						["valerka", "Валерка", "У Носатова записаны укусы на шее.", "worry"],
						["veronika", "Вероника", "Это комары, Валера. Просто комары...", "base"],
						["veronika", "Вероника", "Хотя в этом году они какие-то странные.", "base"]]
	return []


## «Имена»: what Valerka knows about people, [name, notes].
func people() -> Array:
	var out := []
	if talks.has("igor") or flags.has("igor_warned"):
		var text := "Вожатый нашего отряда. Строгий, но вроде свой."
		if flags.has("igor_warned"):
			text += " Знает больше, чем говорит."
		out.append(["Игорь", text])
	if talks.has("veronika"):
		var text := "Вожатая. Зовёт на танцы в субботу."
		if flags.has("veronika_asked"):
			text += " Говорит, что это комары. Сама не верит."
		out.append(["Вероника", text])
	if talks.has("lyovka") or "cap" in found:
		var text := "Сосед по палате. Записывает, кто выходит по ночам."
		if "cap" in found:
			text += " Его пилотка — в болоте."
		if flags.has("lyovka_changed"):
			text += " Стал правильным. Слишком правильным."
		out.append(["Лёвка", text])
	if talks.has("nastya") or flags.has("nastya_asked"):
		var text := "Пионерка из второго отряда. Шесть белых бантов, язвительная."
		if flags.has("nastya_asked"):
			text += " Говорит: крестики на доске — это «не отвечать»."
		out.append(["Настя", text])
	if talks.has("nosatov") or "doctor" in found:
		var text := "Доктор в белом халате. Записывает укусы на шее и называет их комариными."
		if flags.has("nosatov_asked"):
			text += " Сам в это не верит."
		out.append(["Носатов", text])
	if talks.has("serp") or flags.has("serp_asked"):
		var text := "Сторож. Седые усы, две медали. За речку ходить запрещает."
		if flags.has("serp_asked"):
			text += " Видел, как ночью кто-то отвязывал лодку."
		out.append(["Серп", text])
	if "house" in found:
		out.append(["???", "Голос из заколоченного дома. Просил пригласить его к себе."])
	return out


# -------------------------------------------------------------------- saving

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE)


## The investigation as a part of a shift's file.
func payload() -> Dictionary:
	return {"found": found, "flags": flags, "journal": journal, "talks": talks}


## The reverse of payload(): puts a shift's investigation back.
func load_data(data: Dictionary) -> void:
	found = data.get("found", [])
	flags = data.get("flags", {})
	journal = data.get("journal", [])
	talks = data.get("talks", {})


func save(extra: Dictionary, path := SAVE) -> void:
	var data := payload()
	data.merge(extra)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))


## Restores the investigation; returns the rest of the saved game.
func load_save(path := SAVE) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return {}
	var shift: Dictionary = data
	load_data(shift)
	return shift
