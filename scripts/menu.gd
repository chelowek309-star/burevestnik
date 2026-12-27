extends CanvasLayer
## The screens around the game: the main menu over the living camp, the pause
## menu, the cards of the shifts kept on disk and the settings.
##
## The camp owns the truth — it hands over the list of shifts and does the
## writing — this script only draws what it is given and tells the camp what
## the player asked for.

signal play_new
signal play_continue
signal quit_game
signal resumed                     # the pause closed, back into the camp
signal to_main_menu
signal settings_changed

const Saves := preload("res://scripts/saves.gd")

const TITLE_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const TEXT_FONT := preload("res://assets/fonts/PTSans-Regular.ttf")
const BOLD_FONT := preload("res://assets/fonts/PTSans-Bold.ttf")
const HAND_FONT := preload("res://assets/fonts/Caveat.ttf")

const PAPER := Color("#eee2f2")
const MUTED := Color("#9a92ce")
const OCHRE := Color("#b08672")
const PANEL := Color(0.071, 0.055, 0.094, 0.96)
const CARD := Color(0.10, 0.078, 0.13, 0.94)
const BORDER := Color("#b6103e")

var host: Node = null              # scripts/camp.gd
var mode := ""                     # "main" | "pause" | "saves" | "settings"
var _was_pause := false            # where "назад" goes from the saves and settings
var _focus: Array[Control] = []
var _focus_at := 0
var _root: Control
var _body: Control
var ui := 1.0                      # the interface scale from the settings


func _ready() -> void:
	layer = 40                        # above the scenes: a menu over a cutscene stays a menu
	visible = false


func is_open() -> bool:
	return visible and not mode.is_empty()


# ------------------------------------------------------------------- drawing

func _label(font: Font, size: int, color: Color, outline := 0) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.09, 0.92))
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
	s.content_margin_top = pad * 0.4
	s.content_margin_bottom = pad * 0.4
	return s


func _button(text: String, size := 19, wide := 320.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(wide, 0)
	b.add_theme_font_override("font", BOLD_FONT)
	b.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, PAPER)
	b.add_theme_stylebox_override("normal", _box(Color(PANEL, 0.9), Color(BORDER, 0.55), 2, 6, 16))
	b.add_theme_stylebox_override("hover", _box(Color(0.16, 0.1, 0.2, 0.96), OCHRE, 2, 6, 16))
	b.add_theme_stylebox_override("pressed", _box(Color(0.22, 0.12, 0.2, 0.98), OCHRE, 2, 6, 16))
	b.add_theme_stylebox_override("focus", _box(Color(0.16, 0.1, 0.2, 0.5), Color(OCHRE, 0.9), 2, 6, 16))
	b.focus_mode = Control.FOCUS_ALL
	return b


## Starts a screen from nothing: shade, a column, a title line.
func _begin(title := "", hand := "") -> VBoxContainer:
	if _root:
		_root.queue_free()
	_focus.clear()
	_focus_at = 0
	visible = true
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	if not is_equal_approx(ui, 1.0):
		_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_root.scale = Vector2(ui, ui)
		_root.size = (get_viewport().get_visible_rect().size / ui).round()
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.025, 0.07, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	if title.is_empty():
		_body = _root
		return null
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	var big := _label(TITLE_FONT, 74, PAPER, 10)
	big.text = title
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(big)
	if not hand.is_empty():
		var sub := _label(HAND_FONT, 34, OCHRE, 6)
		sub.text = hand
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(sub)
	_body = column
	return column


func _add(control: Control, parent: Control = null) -> Control:
	(parent if parent else _body).add_child(control)
	if control is Button:
		_focus.append(control)
	return control


# --------------------------------------------------------------------- main

## The title screen. `from_game` is true when the player came back from a
## shift that is still going on behind the menu.
func open_main(from_game := false) -> void:
	mode = "main"
	_was_pause = from_game
	_begin("БУРЕВЕСТНИК", "пионерский лагерь · лето 1980")
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	_body.add_child(spacer)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size = Vector2(340, 0)
	row.add_child(column)
	var has_any := false
	for card: Dictionary in _cards():
		if bool(card["exists"]) and int(card["version"]) <= Saves.VERSION:
			has_any = true
	if from_game:
		_add(_act_button("Вернуться в лагерь", func() -> void: close()), column)
	elif has_any:
		_add(_act_button("Продолжить смену", func() -> void: play_continue.emit()), column)
	_add(_act_button("Новая смена", func() -> void:
		play_new.emit()), column)
	if has_any:
		_add(_act_button("Сохранения", func() -> void: open_saves()), column)
	_add(_act_button("Настройки", func() -> void: open_settings()), column)
	_add(_act_button("Выйти", func() -> void: quit_game.emit()), column)

	var foot := _label(TEXT_FONT, 15, MUTED)
	foot.text = "Бесплатный некоммерческий фанатский проект по мотивам «Пищеблока».\nПрава на произведение и его персонажей принадлежат правообладателям."
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 22)
	_body.add_child(pad)
	_body.add_child(foot)
	visible = true
	_grab_first()


func _act_button(text: String, action: Callable, wide := 320.0) -> Button:
	var b := _button(text, 20, wide)
	b.pressed.connect(action)
	return b


# -------------------------------------------------------------------- pause

func open_pause(can_save := true) -> void:
	mode = "pause"
	_was_pause = true
	_begin("", "")
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	var title := _label(TITLE_FONT, 34, PAPER, 8)
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_body = column
	_add(_act_button("Вернуться в лагерь", func() -> void: close()), column)
	if can_save:
		_add(_act_button("Сохранить смену", func() -> void: open_saves(true)), column)
	_add(_act_button("Сохранения", func() -> void: open_saves()), column)
	_add(_act_button("Настройки", func() -> void: open_settings()), column)
	_add(_act_button("В главное меню", func() -> void: to_main_menu.emit()), column)
	_add(_act_button("Выйти", func() -> void: quit_game.emit()), column)
	visible = true
	_grab_first()


# -------------------------------------------------------------------- saves

## `writing` is true when the player came here to write a shift down; the
## cards then offer «сохранить» next to «загрузить».
func open_saves(writing := false) -> void:
	mode = "saves"
	_begin("", "")
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	var head := _label(TITLE_FONT, 36, PAPER, 8)
	head.text = "СОХРАНЕНИЯ"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	var hint := _label(HAND_FONT, 26, OCHRE, 4)
	hint.text = "кликни по карточке, чтобы сохранить смену сюда" if writing \
		else "эти смены можно продолжить"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_body = column
	for card: Dictionary in _cards():
		row.add_child(_card(card, writing))

	var back := HBoxContainer.new()
	back.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(back)
	_add(_act_button("Назад", func() -> void: back_out(), 220), back)
	visible = true
	_grab_first()


func _cards() -> Array:
	return host.call("save_list") if host else []


func _card(card: Dictionary, writing: bool) -> Control:
	var slot: int = card["slot"]
	var exists := bool(card["exists"])
	var meta: Dictionary = card["meta"]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(268, 322)
	panel.add_theme_stylebox_override("panel", _box(CARD, Color(BORDER, 0.45), 2, 8, 10))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(248, 140)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shot: Texture2D = host.call("slot_shot", slot) if host and exists else null
	if shot:
		picture.texture = shot
	else:
		# an empty slot says so; a shift without a picture still shows a dark card
		var empty := ColorRect.new()
		empty.color = Color(0.06, 0.05, 0.10)
		empty.set_anchors_preset(Control.PRESET_FULL_RECT)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.add_child(empty)
		var mark := _label(HAND_FONT, 28, Color(MUTED, 0.35 if exists else 0.5))
		mark.text = "кадр" if exists else "пусто"
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.anchor_left = 0.0
		mark.anchor_right = 1.0
		mark.offset_top = 52
		picture.add_child(mark)
	box.add_child(picture)

	var title := _label(BOLD_FONT, 19, PAPER)
	title.text = "Автосохранение" if slot == Saves.AUTO else "Смена %d" % slot
	box.add_child(title)
	var line := _label(TEXT_FONT, 14, Color(PAPER, 0.9))
	line.text = Saves.describe(meta) if exists else "свободна"
	box.add_child(line)
	var second := _label(TEXT_FONT, 13, MUTED)
	second.text = Saves.summary(meta) if exists else "—"
	box.add_child(second)
	var third := _label(TEXT_FONT, 12, Color(MUTED, 0.7))
	third.text = Saves.stamp(meta)
	box.add_child(third)
	if exists and int(card["version"]) > Saves.VERSION:
		var warn := _label(TEXT_FONT, 13, Color("#e24a72"))
		warn.text = "смена из новой версии"
		box.add_child(warn)
	var tail := Control.new()
	tail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tail)

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	box.add_child(buttons)
	if writing and slot != Saves.AUTO:
		var write := _button("Сохранить сюда", 15, 248)
		write.pressed.connect(func() -> void:
			host.call("save_to_slot", slot)
			open_saves.call_deferred(true))
		_add(write, buttons)
	if exists and int(card["version"]) <= Saves.VERSION:
		var load := _button("Продолжить", 15, 248)
		load.pressed.connect(func() -> void: host.call("load_slot", slot))
		_add(load, buttons)
	if exists:
		var erase := _button("Удалить", 15, 248)
		erase.add_theme_color_override("font_color", Color(MUTED, 0.9))
		erase.pressed.connect(func() -> void:
			host.call("erase_slot", slot)
			open_saves.call_deferred(writing))
		_add(erase, buttons)
	return panel


# ----------------------------------------------------------------- settings

func open_settings() -> void:
	mode = "settings"
	_begin("", "")
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	var head := _label(TITLE_FONT, 36, PAPER, 8)
	head.text = "НАСТРОЙКИ"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	var settings: RefCounted = host.get("settings") if host else null
	if settings == null:
		return
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(center)
	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	grid.custom_minimum_size = Vector2(560, 0)
	center.add_child(grid)

	_slider(grid, "Общая громкость", settings.master, func(v: float) -> void:
		settings.master = v
		_push_settings())
	_slider(grid, "Лагерь: ветер, костёр, вода", settings.camp, func(v: float) -> void:
		settings.camp = v
		_push_settings())
	_slider(grid, "Голоса и шаги", settings.voices, func(v: float) -> void:
		settings.voices = v
		_push_settings())
	_choice(grid, "Трава", settings.grass_label(), func() -> void: settings.grass_next())
	_toggle(grid, "Тени от фонарей и костра", settings.shadows, func(v: bool) -> void:
		settings.shadows = v)
	_toggle(grid, "Туман", settings.fog, func(v: bool) -> void:
		settings.fog = v)
	_toggle(grid, "Искорки над тем, что можно осмотреть", settings.sparkles, func(v: bool) -> void:
		settings.sparkles = v)
	_choice(grid, "Размер интерфейса", settings.ui_label(), func() -> void: settings.ui_next())

	var back := HBoxContainer.new()
	back.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(back)
	_add(_act_button("Назад", func() -> void: back_out(), 220), back)
	visible = true
	_grab_first()


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(560, 0)
	parent.add_child(row)
	return row


func _slider(parent: Control, text: String, value: float, changed: Callable) -> void:
	var row := _row(parent)
	var l := _label(TEXT_FONT, 17, PAPER)
	l.text = text
	l.custom_minimum_size = Vector2(360, 0)
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(170, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_ALL
	slider.value_changed.connect(func(v: float) -> void:
		changed.call(v)
		_push_settings())
	row.add_child(slider)
	_focus.append(slider)


func _choice(parent: Control, text: String, value: String, next: Callable) -> void:
	var row := _row(parent)
	var l := _label(TEXT_FONT, 17, PAPER)
	l.text = text
	l.custom_minimum_size = Vector2(360, 0)
	row.add_child(l)
	var b := _button(value, 16, 170)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(func() -> void:
		next.call()
		open_settings.call_deferred())
	_add(b, row)


func _toggle(parent: Control, text: String, value: bool, changed: Callable) -> void:
	_choice(parent, text, "да" if value else "нет", func() -> void: changed.call(not value))


func _push_settings() -> void:
	if host:
		host.call("apply_settings")
	settings_changed.emit()


# ------------------------------------------------------------------- control

func back_out() -> void:
	if _was_pause:
		open_pause()
	else:
		open_main()


func close() -> void:
	mode = ""
	visible = false
	if _root:
		_root.queue_free()
		_root = null
	resumed.emit()


## Esc: step back a screen, or close the pause; on the main menu it does nothing.
func key(event: InputEvent) -> bool:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return false
	match k.physical_keycode:
		KEY_ESCAPE:
			match mode:
				"settings", "saves":
					back_out()
				"pause":
					close()
				_:
					pass
			return true
		KEY_DOWN, KEY_TAB:
			_move_focus(1)
			return true
		KEY_UP:
			_move_focus(-1)
			return true
	return false


func _grab_first() -> void:
	if _focus.is_empty():
		return
	_focus_at = 0
	_focus[0].grab_focus()


func _move_focus(step: int) -> void:
	if _focus.is_empty():
		return
	_focus_at = wrapi(_focus_at + step, 0, _focus.size())
	_focus[_focus_at].grab_focus()
