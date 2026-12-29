extends Control
## Valerka's notebook: the diary, the people, the clues and the daily routine.

signal closed

const TITLE_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const TEXT_FONT := preload("res://assets/fonts/PTSans-Regular.ttf")
const BOLD_FONT := preload("res://assets/fonts/PTSans-Bold.ttf")
const HAND_FONT := preload("res://assets/fonts/Caveat.ttf")

const PAPER := Color("#eee2f2")
const INK := Color("#120e18")
const FADED := Color("#665f94")
const RED := Color("#b6103e")
const TABS := ["Дневник", "Имена", "Улики", "Выводы", "Распорядок", "Планы", "Рейтинг", "Документы"]
const Plans := preload("res://scripts/plans.gd")
const Documents := preload("res://scripts/documents.gd")
const PlanView := preload("res://scripts/plan_view.gd")

## Words the parser underlines: stem -> what the card would be about.
const LINKS := [
	["лёвк", "person", "lyovka"], ["левк", "person", "lyovka"], ["игор", "person", "igor"],
	["вероник", "person", "veronika"], ["настас", "person", "nastya"],
	["серп", "person", "serp"], ["носатов", "person", "nosatov"],
	["валерк", "person", "valerka"], ["лагун", "person", "valerka"],
	["кладбищ", "place", "grave"], ["пристан", "place", "pier"], ["лодк", "place", "pier"],
	["болот", "place", "swamp"], ["башн", "place", "tower"], ["медпункт", "place", "medpoint"],
	["клуб", "place", "club"], ["столов", "place", "canteen"], ["колод", "place", "well"],
	["заброшен", "place", "house"], ["дом", "place", "house"], ["речк", "place", "river"],
	["линейк", "place", "square"], ["костров", "place", "fire"], ["пристан", "place", "pier"],
]

const WHO := {"igor": "Игорь", "veronika": "Вероника", "nastya": "Анастасийка",
		"lyovka": "Лёвка", "serp": "Серп Иванович", "nosatov": "Доктор Носатов",
		"valerka": "Валерка Лагунов"}

const PLACES := {
	"grave": {"name": "Старое кладбище", "clue": "grave",
			"text": "За рощей, за забором. Кресты стоят криво, на фотографиях — чужие лица, а на одном холмике земля совсем свежая."},
	"pier": {"name": "Пристань", "clue": "boat",
			"text": "Лодки, мокрые доски, запах тины. Вёсла кто-то оставил так, будто уходил в спешке."},
	"swamp": {"name": "Болото", "clue": "cap",
			"text": "Здесь не квакают лягушки. Совсем. Даже комары не звенят."},
	"tower": {"name": "Водонапорная башня", "clue": "tower",
			"text": "Кирпичная, высокая, с ржавой лестницей. Ночью наверху кто-то курит — или греется."},
	"medpoint": {"name": "Медпункт", "clue": "doctor",
			"text": "Белый домик с красным крестом. Доктор Носатов ведёт журнал, где отмечено больше, чем должно быть."},
	"club": {"name": "Клуб", "clue": "board",
			"text": "Сцена, доска с фотографиями отряда, запах пыли и краски. На доске кто-то подрисовывал крестики."},
	"canteen": {"name": "Столовая", "clue": "",
			"text": "Компот, каша, гул голосов. Здесь всегда людно — и всегда кто-то не доедает."},
	"well": {"name": "Старый колодец", "clue": "well",
			"text": "Сруб в лесу, вода чёрная. На досках — надпись, которую не мог оставить ребёнок."},
	"house": {"name": "Заброшенный дом", "clue": "house",
			"text": "За речкой, окна заколочены. Оттуда по ночам слышно голос, который зовёт по имени."},
	"river": {"name": "Речка", "clue": "",
			"text": "Тёплая, тёмная, с медленным течением. После купания почему-то хочется спать."},
	"square": {"name": "Линейка", "clue": "",
			"text": "Флаг, трибуна, отряды по росту. Здесь объявляют распорядок и наказывают провинившихся."},
	"fire": {"name": "Костровая поляна", "clue": "",
			"text": "Камни кругом, зола, гитара. Место, где можно сидеть до отбоя и не смотреть в темноту."},
}

var story: RefCounted
const CHAPTERS := ["Смена", "Дом за рекой"]

var act: RefCounted = null        # scripts/act1.gd: выводы, которые пишет Валерка
var acts: Array = []              # главы по порядку; пусто — читаем только act
var day_clock: RefCounted
var tab := 0
var alife: RefCounted = null      # scripts/alife.gd, for the rating and the pockets
var _card: Control = null         # the dossier opened from a word
var _doc := "notebook"            # какой документ открыт на вкладке
var _doc_page := 0

var _buttons: Array[Button] = []
var _body := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			closed.emit())

	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.08, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var page := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = RED.darkened(0.25)
	style.set_border_width_all(3)
	style.border_width_left = 16
	style.set_corner_radius_all(8)
	style.content_margin_left = 30
	style.content_margin_right = 26
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	page.add_theme_stylebox_override("panel", style)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.anchor_left = 0.5
	page.anchor_right = 0.5
	page.anchor_top = 0.5
	page.anchor_bottom = 0.5
	page.offset_left = -400
	page.offset_right = 400
	page.offset_top = -290
	page.offset_bottom = 290
	add_child(page)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	page.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	column.add_child(head)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", BOLD_FONT)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(show_tab.bind(i))
		head.add_child(b)
		_buttons.append(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var close := Button.new()
	close.text = "Закрыть · J"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_override("font", TEXT_FONT)
	close.add_theme_font_size_override("font_size", 16)
	_style(close, false)
	close.pressed.connect(func() -> void: closed.emit())
	head.add_child(close)

	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	_scroll.add_child(_body)
	show_tab(tab)


func _style(button: Button, active: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = INK if active else (Color(INK, 0.14) if state != "normal" else Color(INK, 0.06))
		box.set_corner_radius_all(5)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		button.add_theme_stylebox_override(state, box)
	var color := PAPER if active else INK
	for key in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(key, color)


func _line(text: String, font: Font, size: int, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(l)
	return l


func show_tab(i: int) -> void:
	tab = posmod(i, TABS.size())
	for k in _buttons.size():
		_style(_buttons[k], k == tab)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	match tab:
		0:
			_diary()
		1:
			_people()
		2:
			_clues()
		3:
			_thoughts()
		4:
			_routine()
		5:
			_plans()
		6:
			_rating()
		7:
			_documents()
	_scroll.set_deferred("scroll_vertical", 100000 if tab == 0 else 0)


func _diary() -> void:
	_line("Дневник Валерия Лагунова, 3-й отряд. Лето 1980 года.", HAND_FONT, 30, RED)
	var day := 0
	for entry: Array in story.journal:
		if int(entry[0]) != day:
			day = int(entry[0])
			_line("День %d" % day, HAND_FONT, 28)
		_rich("%s — %s" % [entry[1], entry[2]], 19)
	var mine: Array = story.flags.get("notes", [])
	if not mine.is_empty():
		_line("Моей рукой", HAND_FONT, 28, RED)
		for row: Array in mine:
			_rich("День %d, %s" % [int(row[0]), String(row[1])], 19, FADED)
			_rich(String(row[2]), 21)
	_line("", TEXT_FONT, 8)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	body_row(box)
	var edit := TextEdit.new()
	edit.custom_minimum_size = Vector2(0, 76)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.add_theme_font_override("font", HAND_FONT)
	edit.add_theme_font_size_override("font_size", 24)
	edit.add_theme_color_override("font_color", INK)
	edit.add_theme_color_override("font_placeholder_color", FADED)   # иначе подсказку не видно на белом
	edit.placeholder_text = "Написать своё... Имена и места можно нажимать."
	var pad := StyleBoxFlat.new()
	pad.bg_color = Color(1, 1, 1, 0.55)
	pad.border_color = Color(INK, 0.45)
	pad.set_border_width_all(1)
	pad.set_corner_radius_all(4)
	pad.content_margin_left = 10
	pad.content_margin_right = 10
	pad.content_margin_top = 6
	pad.content_margin_bottom = 6
	edit.add_theme_stylebox_override("normal", pad)
	edit.add_theme_stylebox_override("focus", pad)
	box.add_child(edit)
	var add := Button.new()
	add.text = "Записать"
	add.focus_mode = Control.FOCUS_NONE
	add.add_theme_font_override("font", BOLD_FONT)
	add.add_theme_font_size_override("font_size", 17)
	_style(add, false)
	add.pressed.connect(func() -> void: _write(edit))
	box.add_child(add)
	if not story.flags.has("notes"):
		story.flags["notes"] = []


## A row inside the scrolling page (the page itself is a VBox).
func body_row(row: Control) -> void:
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(row)


func _write(edit: TextEdit) -> void:
	var text := edit.text.strip_edges()
	if text == "":
		return
	var mine: Array = story.flags.get("notes", [])
	var day := 0
	var clock := ""
	if day_clock != null:
		day = int(day_clock.day)
		clock = String(day_clock.clock_text())
	mine.append([day, clock, text])
	story.flags["notes"] = mine
	show_tab(tab)


## A line where every known name and place is a link to its card.
func _rich(text: String, size: int, color := INK) -> void:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.text = _marked(text)
	label.add_theme_font_override("normal_font", TEXT_FONT)
	label.add_theme_font_override("bold_font", BOLD_FONT)
	label.add_theme_font_size_override("normal_font_size", size)
	label.add_theme_font_size_override("bold_font_size", size)
	label.add_theme_color_override("default_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.meta_clicked.connect(func(meta: Variant) -> void: _open_card(String(meta)))
	_body.add_child(label)


func _marked(text: String) -> String:
	var out := ""
	var word := ""
	for i in text.length():
		var c := text[i]
		if " .,!?:;—«»()\n\t-".contains(c):
			out += _link(word) + c
			word = ""
		else:
			word += c
	return out + _link(word)


func _link(word: String) -> String:
	if word.length() < 3:
		return word
	var low := word.to_lower()
	for pair: Array in LINKS:
		if low.begins_with(String(pair[0])):
			return "[url=%s:%s][color=#b6103e][u]%s[/u][/color][/url]" % [pair[1], pair[2], word]
	return word


func _people() -> void:
	_line("Кого я знаю", HAND_FONT, 30, RED)
	var people: Array = story.people()
	if people.is_empty():
		_line("Пока никого не расспрашивал.", TEXT_FONT, 19, FADED)
	for person: Array in people:
		_line(person[0], TITLE_FONT, 21)
		_line(person[1], TEXT_FONT, 19)


func _clues() -> void:
	var act := 2 if story.flags.has("act2") else 1
	var total: int = story.clue_total(act)
	var all: Dictionary = story.all_clues()
	_line("Найдено улик: %d из %d" % [story.clue_found(act), total], HAND_FONT, 30, RED)
	for id: String in story.found:
		if story.clue_act(id) != act:
			continue
		var spot: Dictionary = all[id]
		_line(String(spot["title"]), TITLE_FONT, 20)
		_line(String(spot["note"]), TEXT_FONT, 19)
		if spot.has("doc"):
			var b := _button("Прочитать: " + String(spot["title"]), func() -> void:
				show_doc(String(spot["doc"])))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if story.clue_found(act) < total:
		_line("Где ещё поискать", HAND_FONT, 28)
		for id: String in all:
			if story.clue_act(id) != act or id in story.found:
				continue
			_line("•  " + str(all[id]["hint"]), TEXT_FONT, 18, FADED)
	var docs: Array = []
	for id: String in story.found:
		var spot: Dictionary = all[id]
		if spot.has("doc") and not docs.has(String(spot["doc"])):
			docs.append(String(spot["doc"]))
	if not docs.is_empty():
		_line("Документы: " + ", ".join(docs.map(func(d: String) -> String:
			return Documents.title(d))), TEXT_FONT, 18, FADED)


## Документы дома: страница целиком, как лист из тетради, а не строкой в дневнике.
func _documents() -> void:
	var found_docs: Array = []
	for id: String in story.found:
		var spot: Dictionary = story.clue(id)
		if spot.has("doc") and not found_docs.has(String(spot["doc"])):
			found_docs.append(String(spot["doc"]))
	_line("Документы", HAND_FONT, 30, RED)
	if found_docs.is_empty():
		_line("В дневнике пока ни одного чужого листа.", TEXT_FONT, 19, FADED)
		return
	if not found_docs.has(_doc):
		_doc = String(found_docs[0])
		_doc_page = 0
	var pages: Array = Documents.pages(_doc)
	_doc_page = clampi(_doc_page, 0, maxi(0, pages.size() - 1))
	# список документов
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	body_row(row)
	for id: String in found_docs:
		var b := Button.new()
		b.text = Documents.title(id)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", TEXT_FONT)
		b.add_theme_font_size_override("font_size", 16)
		_style(b, id == _doc)
		b.pressed.connect(func() -> void: show_doc(id))
		row.add_child(b)
	_line(Documents.where(_doc), TEXT_FONT, 17, FADED)
	# сам лист
	var paper := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#f3ead9")
	box.set_corner_radius_all(3)
	box.content_margin_left = 26
	box.content_margin_right = 26
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	box.border_color = Color("#d8c9ac")
	box.set_border_width_all(1)
	paper.add_theme_stylebox_override("panel", box)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.rotation_degrees = -0.5                 # лист лежит криво, как его положили
	body_row(paper)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	paper.add_child(column)
	for line in (pages[_doc_page] as Array):
		var l := Label.new()
		l.text = str(line) if str(line) != "" else " "
		l.add_theme_font_override("font", HAND_FONT)
		l.add_theme_font_size_override("font_size", 20 if str(line) != "" else 8)
		l.add_theme_color_override("font_color", Color("#2a1f16"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(l)
	# страницы
	var pager := HBoxContainer.new()
	pager.add_theme_constant_override("separation", 4)
	body_row(pager)
	for i in pages.size():
		var b := Button.new()
		b.text = "лист %d" % (i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", TEXT_FONT)
		b.add_theme_font_size_override("font_size", 15)
		_style(b, i == _doc_page)
		b.pressed.connect(func() -> void:
			_doc_page = i
			show_tab(7))
		pager.add_child(b)


## Открыть документ страницей — из подсказки, из дневника или из теста.
func show_doc(id: String) -> void:
	if not Documents.has(id):
		return
	_doc = id
	_doc_page = 0
	show_tab(7)


## Выводы: то, что Валерка понял сам. Пока улик не хватает — карточка серая,
## а записать вывод можно только когда всё сошлось.
func _thoughts() -> void:
	_line("Выводы", TITLE_FONT, 30, RED)
	var chapters: Array = acts if not acts.is_empty() else ([act] if act != null else [])
	if chapters.is_empty():
		_line("Пока не о чем думать.", HAND_FONT, 26, FADED)
		return
	var open_cards: int = 0
	var written_total: int = 0
	for i in chapters.size():
		var a: RefCounted = chapters[i]
		if a == null:
			continue
		if chapters.size() > 1:            # глава — это заголовок, а не вывод
			if i > 0:
				_line("", TEXT_FONT, 10)
			var name := String(CHAPTERS[i]) if i < CHAPTERS.size() else "Дальше"
			_line(name.to_upper(), TEXT_FONT, 16, FADED)
		var cards: Array = a.all_thoughts(story)
		for card: Dictionary in cards:
			if card["written"]:
				written_total += 1
				continue
			open_cards += 1
			var ready: bool = card["ready"]
			_line(String(card["title"]), BOLD_FONT, 22, INK if ready else FADED)
			if ready:
				_line(String(card["text"]), HAND_FONT, 26, INK)
				var chapter: RefCounted = a
				_button("Записать вывод", func() -> void:
					var day := 1
					var time := ""
					if day_clock != null:
						day = int(day_clock.day)
						time = String(day_clock.clock_text())
					var t: Dictionary = chapter.commit(story, String(card["id"]), day, time)
					if not t.is_empty():
						show_tab(tab))
			else:
				_line("Нужно ещё: %d из %d" % [int(card["count"]), int(card["total"])], TEXT_FONT, 17, FADED)
		for card: Dictionary in cards:
			if not card["written"]:
				continue
			_line("• " + String(card["title"]).trim_suffix("?"), BOLD_FONT, 20, RED)
			_line(String(card["text"]), HAND_FONT, 26, INK)
	if open_cards == 0 and written_total > 0:
		_line("Всё, что можно было понять, записано.", HAND_FONT, 24, FADED)
	_line("", TEXT_FONT, 8)
	var last: RefCounted = null
	for a: RefCounted in chapters:
		if a != null:
			last = a
	if last != null:
		_line("На полях: " + String(last.hint(story)), HAND_FONT, 24, FADED)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", BOLD_FONT)
	b.add_theme_font_size_override("font_size", 17)
	_style(b, false)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(action)
	_body.add_child(b)
	return b


func _routine() -> void:
	_line("Распорядок дня", HAND_FONT, 30, RED)
	var now: String = day_clock.activity()
	for entry: Array in day_clock.SCHEDULE:
		@warning_ignore("integer_division")
		var time := "%02d:%02d" % [entry[0] / 60, entry[0] % 60]
		var current: bool = entry[1] == now
		_line("%s   %s%s" % [time, entry[1], "   — сейчас" if current else ""], BOLD_FONT if current else TEXT_FONT, 19,
				RED if current else INK)
	_line("После отбоя по лагерю ходит вожатый с фонарём. Увидит — отправит спать. За деревьями и домами не видно, а горящий фонарик заметен издалека.",
			TEXT_FONT, 17, FADED)


## The plans of the houses, sketched by hand and kept between the routine and
## the rating: one list of buildings, one sheet at a time. The sheet is built
## from the very plan the room itself is built from (scripts/plans.gd).
func _plans() -> void:
	var kind: String = Plans.last_kind
	var index: int = Plans.last_index
	var sheet: Dictionary = Plans.sheet(kind, index)
	_line("Планы лагеря", HAND_FONT, 30, RED)
	_line("Сняты по памяти и по тому, что видно с крыльца. Где искать — отмечено вопросом.",
			TEXT_FONT, 16, FADED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body_row(row)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	row.add_child(list)
	for id: String in Plans.kinds():
		var b := Button.new()
		b.text = String(Plans.rooms_of(id)[0])
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(178, 0)
		b.add_theme_font_override("font", TEXT_FONT)
		b.add_theme_font_size_override("font_size", 16)
		_style(b, id == kind)
		b.pressed.connect(func() -> void:
			Plans.last_kind = id
			Plans.last_index = 0
			show_tab(5))
		list.add_child(b)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var view := PlanView.new()
	view.plan = sheet
	view.custom_minimum_size = Vector2(496, 300)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(view)
	# the same house may hold several plans; the room behind the other door is
	# the same house with other furniture, and the book shows them all
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 4)
	column.add_child(pages)
	for i in Plans.count(kind):
		var b := Button.new()
		b.text = str(i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(34, 0)
		b.add_theme_font_override("font", TEXT_FONT)
		b.add_theme_font_size_override("font_size", 15)
		_style(b, i == index)
		b.pressed.connect(func() -> void:
			Plans.last_index = i
			show_tab(5))
		pages.add_child(b)
	var note := _line(String(sheet.get("note", "")), TEXT_FONT, 18)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var marks := "   ".join(_marks_line(Plans.legend_of(sheet["grid"])))
	_line("Обозначения: " + marks, TEXT_FONT, 16, FADED)


## Opens the plans on a given house: "dorm" or "dorm:2". For the shots and tests.
func select_room(id: String) -> void:
	var parts := id.split(":")
	var kind := String(parts[0])
	if not Plans.kinds().has(kind):
		return
	Plans.last_kind = kind
	Plans.last_index = clampi(int(parts[1]) if parts.size() > 1 else 0, 0, Plans.count(kind) - 1)
	show_tab(5)


func _marks_line(legend: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for pair: Array in legend:
		out.append("%s — %s" % [String(pair[0]), String(pair[1])])
	return out


func _rating() -> void:
	if alife == null:
		_line("Рейтинг пока не заведён.", TEXT_FONT, 19, FADED)
		return
	_line("Мой пионерский рейтинг", HAND_FONT, 30, RED)
	_line("%d из 100 — %s" % [int(alife.rating), String(alife.tier())], TITLE_FONT, 24,
			RED if float(alife.rating) < 34.0 else INK)
	_line("Рейтинг падает за ночные отлучки, кражи и дерзость вожатым. Если он упадёт совсем — исключат из лагеря.",
			TEXT_FONT, 17, FADED)
	_line(String(alife.pocket_line()), TEXT_FONT, 19)
	if int(alife.stolen) > 0:
		_line("Взято чужого: %d" % int(alife.stolen), TEXT_FONT, 19, FADED)
	if not (alife.log as Array).is_empty():
		_line("Что было", HAND_FONT, 28)
		var rows: Array = alife.log
		for i in range(maxi(0, rows.size() - 10), rows.size()):
			var row: Array = rows[i]
			_line("День %d, %s   %+d   %s" % [int(row[0]), String(row[1]), int(row[2]), String(row[3])],
					TEXT_FONT, 18, INK if int(row[2]) > 0 else RED)
	if not (alife.order as Array).is_empty():
		_line("Кто изменился", HAND_FONT, 28)
		for id: String in alife.order:
			_line("%s — с ночи на день %d ходит сам не свой." % [String(alife.NAMES.get(id, id)),
					int(alife.infected.get(id, 0))], TEXT_FONT, 18, FADED)
		_line("Об этом лучше написать. И вмешаться, пока не поздно.", TEXT_FONT, 17, FADED)


# ------------------------------------------------------------------- dossiers

func _open_card(meta: String) -> void:
	var parts := meta.split(":")
	if parts.size() != 2:
		return
	_close_card()
	_card = Control.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(shade)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = INK
	style.set_border_width_all(2)
	style.border_width_left = 12
	style.set_corner_radius_all(6)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -210
	panel.offset_bottom = 210
	_card.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var head := _card_lines(parts[0], parts[1])
	_line_to(column, head[0], TITLE_FONT, 24, RED)
	for i in range(1, head.size()):
		_line_to(column, String(head[i]), TEXT_FONT, 19)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	var close := Button.new()
	close.text = "Закрыть карточку"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_override("font", BOLD_FONT)
	close.add_theme_font_size_override("font_size", 17)
	_style(close, true)
	close.pressed.connect(_close_card)
	column.add_child(close)


func _close_card() -> void:
	if _card:
		_card.queue_free()
		_card = null


func _line_to(parent: VBoxContainer, text: String, font: Font, size: int, color := INK) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)


## Everything Valerka knows about one person or one place, as a card.
func _card_lines(kind: String, id: String) -> Array:
	if kind == "place":
		var place: Dictionary = PLACES.get(id, {})
		var out: Array = [String(place.get("name", id))]
		out.append(String(place.get("text", "")))
		var clue: String = String(place.get("clue", ""))
		if clue != "":
			if clue in story.found:
				out.append("Нашёл здесь: «%s» — %s" % [String(story.CLUES[clue]["title"]),
						String(story.CLUES[clue]["note"])])
			else:
				out.append("Здесь ещё что-то есть. Надо осмотреться.")
		var mentions := 0
		for entry: Array in story.journal:
			if String(entry[2]).to_lower().contains(String(place.get("name", "")).to_lower()):
				mentions += 1
		if mentions > 0:
			out.append("В дневнике об этом месте — %d записей." % mentions)
		return out
	var name := String(WHO.get(id, id))
	var out: Array = [name]
	for person: Array in story.people():
		if String(person[0]) == name:
			out.append(String(person[1]))
	if alife != null and alife.NAMES.has(id):
		var talks := int(alife.talks.get(id, 0))
		out.append("Разговаривали: %d раз." % talks if talks > 0 else "Толком не разговаривали.")
		var w := float(alife.fond.get(id, 40.0))
		var word := "ровно"
		if w >= 72.0:
			word = "тепло"
		elif w >= 55.0:
			word = "по-доброму"
		elif w < 34.0:
			word = "с неприязнью"
		out.append("Относится ко мне: %s." % word)
		if bool(alife.friend.get(id, false)):
			out.append("Дружба: да. На него можно положиться.")
		if int(alife.romance.get(id, 0)) > 0:
			out.append("Кажется, это уже больше, чем дружба.")
		if alife.is_infected(id):
			out.append("Последние дни он странный: отвечает невпопад и всё время смотрит в сторону реки.")
		var want := String(alife.wants.get(id, ""))
		if want != "":
			out.append("Обрадуется, если принести: %s." % want)
	for entry: Array in story.journal:
		if String(entry[2]).to_lower().contains(name.to_lower()):
			out.append("В дневнике: %s" % String(entry[2]))
			break
	return out
