extends CanvasLayer
## Screen-space interface: title card, place names, talk prompt, dialogue
## with animated portraits and the camp map.

signal act_requested
signal map_requested
signal journal_requested
signal torch_requested
signal save_requested
signal menu_requested

const Journal := preload("res://scripts/journal.gd")
const MapView := preload("res://scripts/map_view.gd")

const TITLE_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const TEXT_FONT := preload("res://assets/fonts/PTSans-Regular.ttf")
const BOLD_FONT := preload("res://assets/fonts/PTSans-Bold.ttf")
const HAND_FONT := preload("res://assets/fonts/Caveat.ttf")

# the interface uses the five colours of the art skill
const PAPER := Color("#eee2f2")
const MUTED := Color("#9a92ce")
const OCHRE := Color("#b08672")
const PANEL := Color(0.071, 0.055, 0.094, 0.95)
const BORDER := Color("#b6103e")
const PORTRAIT := Vector2(340, 461)      # a bust in the dialogue
const NAME_COLORS := {"valerka": Color("#c99a86"), "igor": Color("#9a92ce"), "veronika": Color("#e2a6c4"),
		"lyovka": Color("#eee2f2"), "nastya": Color("#cfc0e6"), "nosatov": Color("#a9d4c6"),
		"serp": Color("#c8b49c"), "": Color("#e24a72")}

var _portraits: Dictionary
var act: RefCounted = null      # scripts/act1.gd — the diary reads it
var acts: Array = []            # все главы по порядку: их выводы дневник листает подряд
var _root := Control.new()

var _hint: Label
var _buttons := HBoxContainer.new()
var _torch_button: Button
var _clock: PanelContainer
var _clock_time: Label
var _clock_sub: Label
var _journal: Control
var _journal_tab := 0
var _fade: ColorRect
var _banner: VBoxContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_time := 0.0
var _prompt: Button

var _dialogue: Control
var _portrait_box: Control
var _layers := {}
var _name_label: Label
var _text_label: Label
var _next_label: Label
var _lines: Array = []
var _line := 0
var _chars := 0.0
var _voice_in := 0.0            # a syllable of the portrait every few letters
var _portrait_base := Vector2.ZERO   # where the bust stands before it breathes
var sound: Node = null          # scripts/sound.gd, given by the camp
var alife: RefCounted = null    # scripts/alife.gd, the camp's own life
var _speaker := ""
var _mood := ""
var _blink_in := 2.0
var _talk_clock := 0.0

var _map: Control
var _title: Control
var _title_press: Label
var _time := 0.0


func setup(portraits_meta: Dictionary) -> void:
	_portraits = portraits_meta
	layer = 10
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_hint()
	_build_clock()
	_build_banner()
	_build_prompt()
	_build_dialogue()
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.01, 0.05)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.z_index = 5
	_root.add_child(_fade)


func _label(font: Font, size: int, color: Color, outline := 0) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1, 0.92))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _box(bg: Color, border: Color, width := 2, radius := 6, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.5
	s.content_margin_bottom = pad * 0.5
	return s


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", BOLD_FONT)
	b.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, PAPER)
	b.add_theme_stylebox_override("normal", _box(PANEL, BORDER, 2, 6, 14))
	b.add_theme_stylebox_override("hover", _box(Color(0.16, 0.1, 0.2, 0.96), OCHRE, 2, 6, 14))
	b.add_theme_stylebox_override("pressed", _box(Color(0.22, 0.12, 0.2, 0.98), OCHRE, 2, 6, 14))
	return b


# --------------------------------------------------------------------- pieces

func _build_hint() -> void:
	_hint = _label(TEXT_FONT, 16, Color(PAPER, 0.86), 5)
	_hint.text = "WASD / стрелки — идти · Shift — бегом · клик — идти туда · E — действие · M — карта · J — дневник · F — фонарик"
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 18
	_hint.offset_top = -36
	_root.add_child(_hint)
	_buttons.anchor_left = 1.0
	_buttons.anchor_right = 1.0
	_buttons.offset_left = -18
	_buttons.offset_right = -18
	_buttons.offset_top = 16
	_buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_buttons.add_theme_constant_override("separation", 10)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_buttons)
	var menu := _button("Меню · Esc", 17)
	menu.pressed.connect(func() -> void: menu_requested.emit())
	_buttons.add_child(menu)
	var save := _button("Сохранить · F5", 17)
	save.pressed.connect(func() -> void: save_requested.emit())
	_buttons.add_child(save)
	_torch_button = _button("Фонарик · F", 17)
	_torch_button.pressed.connect(func() -> void: torch_requested.emit())
	_buttons.add_child(_torch_button)
	var diary := _button("Дневник · J", 17)
	diary.pressed.connect(func() -> void: journal_requested.emit())
	_buttons.add_child(diary)
	var map := _button("Карта · M", 17)
	map.pressed.connect(func() -> void: map_requested.emit())
	_buttons.add_child(map)


func _build_clock() -> void:
	_clock = PanelContainer.new()
	_clock.add_theme_stylebox_override("panel", _box(Color(PANEL, 0.86), BORDER, 2, 6, 14))
	_clock.position = Vector2(18, 16)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -2)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.add_child(rows)
	_clock_time = _label(BOLD_FONT, 19, PAPER)
	_clock_sub = _label(TEXT_FONT, 15, OCHRE)
	rows.add_child(_clock_time)
	rows.add_child(_clock_sub)
	_root.add_child(_clock)


func set_clock(day: int, time: String, activity: String, clues: String) -> void:
	_clock_time.text = "День %d · %s" % [day, time]
	_clock_sub.text = "%s · %s" % [activity, clues]


## The corner of the screen: clock, buttons and the hint line. The menu hides
## them, so a pause does not sit on top of a busy interface.
func set_chrome(on: bool) -> void:
	_hint.visible = on and not _dialogue.visible
	_buttons.visible = on
	_clock.visible = on


## How big the interface is drawn, from the settings: 0.9 .. 1.15.
func set_ui_scale(scale: float) -> void:
	var want: float = scale
	if is_equal_approx(want, 1.0):
		_root.scale = Vector2.ONE
		_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_root.offset_right = 0.0
		_root.offset_bottom = 0.0
		return
	var screen := get_viewport().get_visible_rect().size
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.scale = Vector2(want, want)
	_root.size = (screen / want).round()


func set_torch(available: bool, on: bool) -> void:
	_torch_button.visible = available
	_torch_button.text = "Фонарик горит · F" if on else "Фонарик · F"

func _build_banner() -> void:
	_banner = VBoxContainer.new()
	_banner.anchor_right = 1.0
	_banner.offset_top = 22
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_banner_title = _label(TITLE_FONT, 30, PAPER, 9)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub = _label(HAND_FONT, 26, OCHRE, 7)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(_banner_title)
	_banner.add_child(_banner_sub)
	_root.add_child(_banner)


func _build_prompt() -> void:
	_prompt = _button("E — поговорить", 17)
	_prompt.visible = false
	_prompt.pressed.connect(func() -> void: act_requested.emit())
	_root.add_child(_prompt)


func _build_dialogue() -> void:
	_dialogue = Control.new()
	_dialogue.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.visible = false
	_root.add_child(_dialogue)

	_portrait_box = Control.new()
	_portrait_box.size = PORTRAIT
	_portrait_box.anchor_top = 1.0
	_portrait_box.anchor_bottom = 1.0
	_portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.add_child(_portrait_box)
	# the bust stands straight over the camp: no card, only a soft dark rim
	for key: String in ["shadow", "base", "face", "blink", "talk"]:
		var rect := TextureRect.new()
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size = _portrait_box.size
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portrait_box.add_child(rect)
		_layers[key] = rect

	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 2, 8))
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = -190
	panel.offset_bottom = -22
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.add_child(panel)

	_name_label = _label(TITLE_FONT, 25, PAPER)
	_name_label.position = Vector2(28, 14)
	panel.add_child(_name_label)
	_text_label = _label(TEXT_FONT, 25, PAPER)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.anchor_right = 1.0
	_text_label.offset_left = 28
	_text_label.offset_right = -28
	_text_label.offset_top = 56
	panel.add_child(_text_label)
	_next_label = _label(TEXT_FONT, 16, MUTED)
	_next_label.text = "E / клик — дальше »"
	_next_label.anchor_left = 1.0
	_next_label.anchor_right = 1.0
	_next_label.anchor_top = 1.0
	_next_label.anchor_bottom = 1.0
	_next_label.offset_left = -190
	_next_label.offset_top = -30
	panel.add_child(_next_label)


# ------------------------------------------------------------------- dialogue

func in_dialogue() -> bool:
	return _dialogue.visible


## lines: array of [figure_id, speaker name, text, mood]
func open_dialogue(lines: Array) -> void:
	_lines = lines
	_line = 0
	_dialogue.visible = true
	_prompt.visible = false
	_hint.visible = false
	_show_line()


func advance() -> void:
	if not _dialogue.visible:
		return
	if _chars < _text_label.text.length():
		_chars = _text_label.text.length()
		return
	_line += 1
	if _line >= _lines.size():
		_dialogue.visible = false
		_hint.visible = true
		return
	_show_line()


func _show_line() -> void:
	var line: Array = _lines[_line]
	_speaker = line[0]
	_mood = line[3]
	_name_label.text = line[1]
	_name_label.add_theme_color_override("font_color", NAME_COLORS.get(_speaker, PAPER))
	_text_label.text = line[2]
	_text_label.visible_characters = 0
	_chars = 0.0
	var dir := "res://assets/sprites/portraits/%s/" % _speaker
	var available: Array = _portraits[_speaker]["layers"] if _portraits.has(_speaker) else []
	for key: String in _layers:
		var file: String = key if key != "face" else _mood
		var rect: TextureRect = _layers[key]
		rect.texture = load(dir + file + ".png") if file in available else null
		rect.visible = key in ["shadow", "base", "face"]
	var right := _speaker == "valerka"
	_portrait_box.visible = not _speaker.is_empty()
	_portrait_box.anchor_left = 1.0 if right else 0.0
	_portrait_box.anchor_right = _portrait_box.anchor_left
	_portrait_box.offset_left = -PORTRAIT.x - 40.0 if right else 40.0
	_portrait_box.offset_right = _portrait_box.offset_left + PORTRAIT.x
	# the lower edge of the bust goes behind the text panel
	_portrait_base = Vector2(-184.0 - PORTRAIT.y, -184.0)
	_portrait_box.offset_top = _portrait_base.x
	_portrait_box.offset_bottom = _portrait_base.y
	# the ones who came back from the river look colder than the rest
	var changed: bool = alife != null and alife.is_infected(_speaker)
	_portrait_box.modulate = Color(0.86, 0.93, 1.02) if changed else Color.WHITE
	_blink_in = randf_range(0.8, 2.5)


## How nervous the line being spoken is, 0..1 — the camera shakes by this.
func tension() -> float:
	if not _dialogue.visible:
		return 0.0
	if _mood == "worry":
		return 0.6
	return 0.0


func _animate_dialogue(delta: float) -> void:
	var total := _text_label.text.length()
	if _chars < total:
		_chars = minf(total, _chars + delta * 42.0)
		_voice_in -= delta
		if _voice_in <= 0.0 and sound != null:
			_voice_in = randf_range(0.07, 0.12)
			var vid := _speaker
			if vid == "" and _name_label.text == "Голос":
				vid = "golos"      # как в кат-сценах: у Голоса свой низкий голос с эхом
			sound.voice(vid, total > 45)
		_talk_clock += delta
		_layers["talk"].visible = fmod(_talk_clock, 0.22) < 0.11 and _layers["talk"].texture != null
	else:
		_layers["talk"].visible = false
	_text_label.visible_characters = int(_chars)
	_next_label.visible = _chars >= total
	# he breathes: the bust rises a hair and settles, and the head drifts a little
	var breath: float = sin(_time * 1.55)
	_portrait_box.scale = Vector2(1.0 + breath * 0.004, 1.0 + breath * 0.011)
	_portrait_box.pivot_offset = Vector2(PORTRAIT.x * 0.5, PORTRAIT.y)
	# the bust is anchored to the bottom of the screen: breathing moves its own
	# offsets, never its position — position is measured from the anchor and
	# would throw the whole portrait to the top of the screen
	_portrait_box.offset_top = _portrait_base.x + breath * 1.6
	_portrait_box.offset_bottom = _portrait_base.y + breath * 1.6
	_blink_in -= delta
	if _blink_in < 0.0:
		_layers["blink"].visible = _layers["blink"].texture != null
		if _blink_in < -0.13:
			_layers["blink"].visible = false
			_blink_in = randf_range(2.0, 4.8)


# --------------------------------------------------------- banner and prompt

func banner(title: String, sub := "") -> void:
	_banner_title.text = title
	_banner_sub.text = sub
	_banner_time = 3.2


func show_prompt(screen: Vector2, text: String) -> void:
	if _dialogue.visible:
		_prompt.visible = false
		return
	_prompt.visible = true
	_prompt.text = text
	_prompt.reset_size()
	_prompt.position = (screen - Vector2(_prompt.size.x * 0.5, _prompt.size.y)).round()


func hide_prompt() -> void:
	_prompt.visible = false


# -------------------------------------------------------------------- journal

func journal_open() -> bool:
	return _journal != null


func open_journal(story: RefCounted, day_clock: RefCounted) -> void:
	close_journal()
	var book := Journal.new()
	book.story = story
	book.day_clock = day_clock
	book.alife = alife
	book.act = act
	book.acts = acts
	book.tab = _journal_tab
	book.closed.connect(close_journal)
	_journal = book
	_root.add_child(book)


## For the scripted shots: open the book on a given tab, or on a card.
func journal_tab(i: int) -> void:
	if _journal:
		_journal.show_tab(i)


func journal_room(id: String) -> void:
	if _journal:
		_journal.select_room(id)


## Открыть дневник на документе: тетрадь и письмо читаются страницами.
func journal_doc(id: String) -> void:
	if _journal:
		_journal.show_doc(id)


func journal_card(meta: String) -> void:
	if _journal:
		_journal._open_card(meta)


func close_journal() -> void:
	if _journal:
		_journal_tab = _journal.tab
		_journal.queue_free()
		_journal = null


func journal_turn(step: int) -> void:
	if _journal:
		_journal.show_tab(_journal.tab + step)


# ----------------------------------------------------------------------- fade

## Darkens the screen, calls `middle` while nothing is visible, lights up again.
func fade(middle: Callable, done: Callable) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.8)
	tween.tween_callback(middle)
	tween.tween_interval(0.7)
	tween.tween_property(_fade, "modulate:a", 0.0, 1.0)
	tween.tween_callback(done)


# ------------------------------------------------------------------------ map

func map_open() -> bool:
	return _map != null


func close_map() -> void:
	if _map:
		_map.queue_free()
		_map = null


## sheet: bounds, roofs, woods, river, river_half, ground (from MapView.prepare),
## plus marks: {pos, color, label}, places: {pos, label, known} and counter.
func open_map(sheet: Dictionary) -> void:
	close_map()
	_map = Control.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close_map.call_deferred())
	_root.add_child(_map)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.08, 0.94)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(shade)

	var bounds: Rect2 = sheet["bounds"]
	var screen := get_viewport().get_visible_rect().size
	var fit := minf((screen.x - 40.0) / bounds.size.x, (screen.y - 76.0) / bounds.size.y)
	var area := Rect2(((screen - bounds.size * fit) * 0.5 + Vector2(0, 30)).round(), (bounds.size * fit).round())
	var drawn := MapView.new()          # the sheet itself: paper, water, woods, roofs
	drawn.bounds = bounds
	drawn.area = area
	drawn.roofs = sheet.get("roofs", [])
	drawn.woods = sheet.get("woods", [])
	drawn.river = sheet.get("river", PackedVector2Array())
	drawn.river_half = float(sheet.get("river_half", 190.0))
	drawn.ground = sheet.get("ground", {})
	drawn.decks = sheet.get("decks", [])
	drawn.fires = sheet.get("fires", [])
	_map.add_child(drawn)

	var marks: Array = sheet.get("marks", [])
	var places: Array = sheet.get("places", [])
	var to_screen := func(p: Vector2) -> Vector2:
		return area.position + (p - bounds.position) / bounds.size * area.size
	# the header sits on the sheet itself, clear of the clock in the corner
	var title := _label(TITLE_FONT, 22, Color("#2b2333"), 6)
	title.text = "Лагерь «Буревестник»"
	title.position = Vector2(area.position.x + 26, area.position.y + 14)
	_map.add_child(title)
	var count := _label(HAND_FONT, 26, OCHRE, 5)
	count.text = String(sheet.get("counter", ""))
	count.position = Vector2(area.position.x + 300, area.position.y + 13)
	_map.add_child(count)
	var close := _label(TEXT_FONT, 15, Color(0.29, 0.24, 0.33, 0.75), 4)
	close.text = "M / Esc / клик — закрыть"
	_map.add_child(close)
	close.position = Vector2(area.end.x - close.size.x - 26, area.position.y + 20)
	# names must not cover each other or the dots of people
	var taken: Array[Rect2] = []
	for mark: Dictionary in marks:
		taken.append(Rect2(to_screen.call(mark["pos"]) - Vector2(7, 7), Vector2(14, 14)))
	for place: Dictionary in places:
		var known: bool = place["known"]
		var l := _label(BOLD_FONT, 14 if known else 15, PAPER if known else Color(0.42, 0.34, 0.30, 0.8), 6)
		l.text = place["label"]
		_map.add_child(l)
		l.reset_size()
		var at: Vector2 = to_screen.call(place["pos"]) - l.size * 0.5
		var spot := _free_spot(Rect2(at, l.size), taken, [Vector2.ZERO, Vector2(0, -14), Vector2(0, -26),
				Vector2(0, 16), Vector2(-l.size.x * 0.5, -14), Vector2(l.size.x * 0.5, -14)])
		l.position = spot.position.clamp(area.position, area.end - l.size)
	for mark: Dictionary in marks:
		var at: Vector2 = to_screen.call(mark["pos"])
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", _box(mark["color"], Color(0.06, 0.03, 0.1), 2, 8))
		dot.size = Vector2(13, 13)
		dot.position = at - dot.size * 0.5
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map.add_child(dot)
		var l := _label(BOLD_FONT, 14, mark["color"], 6)
		l.text = mark["label"]
		_map.add_child(l)
		l.reset_size()
		var spot := _free_spot(Rect2(at + Vector2(-l.size.x * 0.5, 6), l.size), taken, [Vector2.ZERO,
				Vector2(0, -l.size.y - 12), Vector2(l.size.x * 0.5 + 10, -l.size.y * 0.5 - 6),
				Vector2(-l.size.x * 0.5 - 10, -l.size.y * 0.5 - 6), Vector2(0, 14), Vector2(0, -l.size.y - 26)])
		l.position = spot.position


## The first of the shifted rectangles that does not collide; remembers it.
func _free_spot(rect: Rect2, taken: Array[Rect2], steps: Array) -> Rect2:
	var best := rect
	for step: Vector2 in steps:
		var candidate := Rect2(rect.position + step, rect.size)
		var inner := candidate.grow(-4)
		if taken.all(func(r: Rect2) -> bool: return not r.intersects(inner)):
			best = candidate
			break
	taken.append(best)
	return best


# ---------------------------------------------------------------------- title

func show_title(saved := false) -> void:
	_title = Control.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title)
	var shade := ColorRect.new()
	shade.color = Color(0.045, 0.03, 0.085, 0.70)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(column)
	var rows := [
		[TITLE_FONT, 82, PAPER, "БУРЕВЕСТНИК"],
		[HAND_FONT, 40, OCHRE, "пионерский лагерь · лето 1980"],
		[TEXT_FONT, 19, PAPER, "Ходить — WASD, стрелки или клик. Shift — бегом. E — говорить и осматривать.\nM — карта. J — дневник. F — фонарик."],
		[TEXT_FONT, 16, MUTED, "Бесплатный некоммерческий фанатский проект по мотивам «Пищеблока».\nПрава на произведение и его персонажей принадлежат правообладателям."],
	]
	for row: Array in rows:
		var l := _label(row[0], row[1], row[2])
		l.text = row[3]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(l)
	_title_press = _label(BOLD_FONT, 20, PAPER)
	_title_press.text = "Любая клавиша или клик — продолжить смену · N — начать заново" if saved \
			else "Нажмите любую клавишу или кликните"
	_title_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title_press)
	_hint.visible = false
	_buttons.visible = false
	_clock.visible = false


func title_open() -> bool:
	return _title != null


func close_title() -> void:
	if not _title:
		return
	var old := _title
	_title = null
	var tween := create_tween()
	tween.tween_property(old, "modulate:a", 0.0, 0.6)
	tween.tween_callback(old.queue_free)
	_hint.visible = true
	_buttons.visible = true
	_clock.visible = true


func _process(delta: float) -> void:
	_time += delta
	if _title:
		_title_press.modulate.a = 0.8 + 0.2 * sin(_time * 3.0)
	if _dialogue.visible:
		_animate_dialogue(delta)
	_banner_time -= delta
	_banner.modulate.a = move_toward(_banner.modulate.a, 1.0 if _banner_time > 0.0 and not _title else 0.0, delta * 2.2)
