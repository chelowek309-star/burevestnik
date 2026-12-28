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
## Улики дома за рекой. Они лежат не «где-то на карте», а в комнате, у вещи:
## `room` — комната (rooms.gd), `spot` — подпись вещи в её плане. `doc` — то,
## что читается страницами (documents.gd), а не строкой в дневнике.
const CLUES_HOUSE := {
	"candle_stub": {
		"room": "seni", "spot": "Лавка у входа",
		"title": "Свечной огарок", "hint": "В сенях, на лавке у входа.",
		"lines": [["На лавке свечной огарок. Воска много, фитиль чёрный: горел до самого конца.",
				"base"], ["Свечу поставили ровно и дали догореть. Так не ждут — так караулят.", "worry"]],
		"note": "В сенях на лавке огарок свечи: горел до конца, поставлен ровно.",
	},
	"notebook": {
		"room": "candle", "spot": "Стол с керосинкой", "doc": "notebook",
		"title": "Тетрадь со списком", "hint": "В горнице, на столе.",
		"lines": [["На столе раскрытая тетрадь. Клеёнка, штамп: «Дом ребёнка № 4, 1943».",
				"base"], ["Два списка в две даты: сорок третий год и этот июнь. Почерк один и тот же.",
				"worry"]],
		"note": "В горнице тетрадь со списком: сорок третий и этот июнь, один почерк.",
	},
	"wax": {
		"room": "candle", "spot": "Полка с посудой",
		"title": "Воск с отпечатком", "hint": "В горнице, среди посуды.",
		"lines": [["На полке, между тарелками, застывший воск. В нём отпечаток пальца — детский, маленький.",
				"base"], ["Воск мягкий. Слепок сняли недавно, и сняли не чтобы сохранить, а чтобы примерить.",
				"worry"]],
		"note": "На полке в горнице воск с детским отпечатком пальца, свежий.",
	},
	"letter": {
		"room": "nursery", "spot": "Стол, где складывают бельё", "doc": "letter",
		"title": "Письмо воспитательницы", "hint": "В детской, под бельём на столе.",
		"lines": [["Под стопкой белья половина листа, карандаш. Бумага мягкая, как тряпка.",
				"base"], ["«Кто назовёт по имени — того и впустит». Это писала женщина, которая видела.",
				"worry"]],
		"note": "В детской письмо воспитательницы: назвать по имени — значит впустить.",
	},
	"photo": {
		"room": "cellar", "spot": "Полка с банками",
		"title": "Фотография с датой", "hint": "В подвале, за банками.",
		"lines": [["За банками фотография. Снято у этого самого крыльца, сорок третий год.",
				"base"], ["На обороте двенадцать фамилий. Одиннадцать зачёркнуты карандашом, двенадцатая обведена.",
				"worry"]],
		"note": "В подвале фотография сорок третьего: двенадцать детей, одиннадцать зачёркнуты.",
	},
	"boot": {
		"room": "cellar", "spot": "Бочка в углу",
		"title": "Детский ботинок", "hint": "В подвале, за бочкой.",
		"lines": [["За бочкой детский ботинок. Один. Правый, тридцать второй размер.", "base"],
				["Второй такой же я видел утром на Лёвке. Босиком он ходить не может — а ходит.",
				"worry"]],
		"note": "В подвале один детский ботинок. Второй — на Лёвке.",
	},
	"door_inside": {
		"room": "cellar", "spot": "Ящик под лестницей",
		"title": "Дверь, забитая изнутри", "hint": "В подвале, в углу под лестницей.",
		"lines": [["Отодвинул ящик: за ним дверь, забитая досками. Гвозди загнаны с этой стороны, изнутри наружу.",
				"base"], ["И прибиты доски снизу, у самого пола. Так забивают не дверь — так забивают щель.",
				"worry"]],
		"note": "Дверь в подвале забита изнутри, досками у самого пола.",
	},
	"mirror": {
		"room": "attic", "spot": "Ящики под крышей",
		"title": "Надпись на зеркале", "hint": "На чердаке, за ящиками.",
		"lines": [["За ящиками стоит зеркало. Стекло целое, а рама изнутри исцарапана.", "base"],
				["На стекле, с той стороны, пальцем по пыли: «ПУСТИ». Буквы читаются наоборот — их писали не нам.",
				"worry"]],
		"note": "На чердаке на зеркале написано «ПУСТИ» — с той стороны стекла.",
	},
	"canister": {
		"at": [-2600, 2560], "act2": true,
		"title": "Канистра с керосином", "hint": "Во дворе, у развалин сарая.",
		"lines": [["У сарая канистра. Двадцать литров, полная, пробка замотана тряпкой.", "base"],
				["Керосин. Никто не держит полную канистру у сарая сорок лет.", "worry"]],
		"note": "У сарая полная канистра керосина.",
	},
	"window_tracks": {
		"at": [-2262, 2482], "act2": true,
		"title": "Следы у окна", "hint": "Во дворе, под светящимся окном.",
		"lines": [["Под светящимся окном следы. Босые, детские, мелкие.", "base"],
				["Дождь идёт всю ночь, а следы чистые. И начинаются они у стены, и кончаются у стены.",
				"worry"]],
		"note": "Под окном босые детские следы — чистые под дождём.",
	},
}

## Все улики разом: первый акт и дом за рекой.
static func all_clues() -> Dictionary:
	var out := CLUES.duplicate()
	out.merge(CLUES_HOUSE)
	return out


static func clue(id: String) -> Dictionary:
	if CLUES_HOUSE.has(id):
		return CLUES_HOUSE[id]
	return CLUES.get(id, {})


## Какому акту принадлежит улика: 1 — смена, 2 — дом за рекой.
static func clue_act(id: String) -> int:
	return 2 if CLUES_HOUSE.has(id) else 1


## Сколько улик в акте — для счётчика «улики N из M».
static func clue_total(act: int) -> int:
	return CLUES_HOUSE.size() if act == 2 else CLUES.size()


func clue_found(act: int) -> int:
	var n := 0
	for id in found:
		if clue_act(String(id)) == act:
			n += 1
	return n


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
	var spot: Dictionary = clue(id)
	if spot.is_empty():
		return false
	if spot.get("at_night", false) and not night:
		return false
	return found.size() >= int(spot.get("need", 0))


## Lines of the search, as [figure id, name, text, mood] for the dialogue box.
func clue_lines(id: String, night: bool) -> Array:
	var raw: Array = clue(id).get("lines", [])
	if not ready_for(id, night):
		raw = HOUSE_EARLY["day" if not night else "clues"]
	return raw.map(func(line: Array) -> Array:
		if line.size() == 3:          # someone else speaks
			return ["", "Голос", line[1], "base"]
		return ["valerka", "Валерка", line[0], line[1]])


## Смотрительница башни: три разговора за ночь, каждый открывается предыдущим.
## Она одна во всём лагере говорит правду, поэтому и говорит мало.
const KEEPER := [
	{
		"needs": [], "sets": "smotr_rules",
		"lines": [
			["smotr", "Смотрительница", "Ты оттуда. По глазам видно: ты уже стоял у того дома.", "base"],
			["valerka", "Валерка", "Стоял. И что там?", "worry"],
			["smotr", "Смотрительница", "Дом стоит на своём месте. Это всё, что про него можно сказать твёрдо.", "base"],
			["smotr", "Смотрительница", "Правила простые, я их тут двадцать лет говорю. Позовут по имени — не отзывайся. У тебя ещё есть имя, его и береги.", "base"],
			["smotr", "Смотрительница", "Что взял в доме — положи у порога, когда пойдёшь обратно. Он ищет не вещи. Он ищет, кому их отдать.", "base"],
			["smotr", "Смотрительница", "И до свету выйди. Не потому что нельзя. Потому что потом уже не захочешь.", "base"],
		],
	},
	{
		"needs": ["smotr_rules"], "sets": "smotr_boy",
		"lines": [
			["valerka", "Валерка", "Там в доме мальчик. Ходит за мной и повторяет шаги.", "worry"],
			["smotr", "Смотрительница", "Это Тихий. Он там с сорок третьего и за всё время не сказал ни слова.", "base"],
			["smotr", "Смотрительница", "Он повторяет, потому что своего ходу у него не осталось. Пока за кем-то идёт — он есть.", "base"],
			["valerka", "Валерка", "А если я на него посмотрю?", "worry"],
			["smotr", "Смотрительница", "Тогда его нет. Ты не смотри, ты слушай. Он ступает на полшага позже тебя, всегда.", "base"],
			["smotr", "Смотрительница", "Кто так ступает за спиной — тому нужно имя. Одно-единственное, и оно у тебя записано.", "base"],
		],
	},
	{
		"needs": ["smotr_boy", "yard_done"], "sets": "smotr_price",
		"lines": [
			["valerka", "Валерка", "Скажите, чем это кончится.", "worry"],
			["smotr", "Смотрительница", "Кончится утром, как всё в этом лагере. Вопрос — с чем ты выйдешь.", "base"],
			["smotr", "Смотрительница", "Дом даром ничего не отдаёт. Либо ты уйдёшь и не обернёшься, либо назовёшь имя, либо сожжёшь его.", "base"],
			["valerka", "Валерка", "А если назову?", "worry"],
			["smotr", "Смотрительница", "Отпустит мальчика и возьмёт тебя на его место. Я бы не советовала. Я бы вообще не советовала туда ходить.", "base"],
			["smotr", "Смотрительница", "А ты всё равно пойдёшь. Все ходят.", "base"],
		],
	},
]

## Что она скажет, когда всё уже сказано.
const KEEPER_REPEAT := [
	["smotr", "Смотрительница", "Всё, что знала, сказала. Дальше — твоя ночь и твои ноги.", "base"],
]


## Разговор со Смотрительницей: правила, мальчик, цена. По одному за раз.
func keeper_talk(day: int) -> Array:
	for entry: Dictionary in KEEPER:
		if not _knows(entry["needs"]):
			continue
		var sets := String(entry["sets"])
		if sets == "" or flags.has(sets):
			continue
		flags[sets] = true
		return (entry["lines"] as Array).duplicate(true)
	return (KEEPER_REPEAT as Array).duplicate(true)


func _knows(wanted: Array) -> bool:
	for flag: String in wanted:
		if not flags.has(flag):
			return false
	return true


## A one-off or changed conversation, [] when the person has nothing special.
func special_talk(npc: String, day: int) -> Array:
	match npc:
		"smotr":
			return keeper_talk(day)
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
	if flags.has("smotr_rules"):
		var keeper := "Смотрительница башни. Одна во всём лагере говорит правду, поэтому говорит мало."
		if flags.has("smotr_boy"):
			keeper += " Про мальчика: он не отзывается, ему нужно имя."
		if flags.has("smotr_price"):
			keeper += " Дом даром ничего не отдаёт: имя, огонь или ты."
		out.append(["Смотрительница", keeper])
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
