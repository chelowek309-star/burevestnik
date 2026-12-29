extends CanvasLayer
## Сцены первого акта: затемнение, кадр-иллюстрация, титры и подписи поверх
## лагеря. Режиссёр получает список шагов и проигрывает их по очереди, а мир
## в это время стоит: камера слушается только его.
##
## Шаги (словарь на шаг, порядок — как в списке):
##   {"card": "cut/house.png", "hold": 3.5, "drift": 0.06}  картинка во весь экран
##   {"caption": "текст", "hold": 3.0}                       подпись внизу, печатается
##   {"line": ["igor", "Игорь", "текст", "base"], "hold": 2.4}  реплика в рамке
##   {"wait": 1.2}                                            пауза
##   {"fade": [0.0, 1.0, 1.4]}                                из альфы в альфу за время
##   {"cam": [x, y, zoom, time]}                              камера едет в точку
##   {"shake": [амплитуда, время]}                            тряска
##   {"sound": "thunder"}                                     звук, если есть

signal finished

const TITLE_FONT := preload("res://assets/fonts/RussoOne-Regular.ttf")
const TEXT_FONT := preload("res://assets/fonts/PTSans-Regular.ttf")
const HAND_FONT := preload("res://assets/fonts/Caveat.ttf")

const PAPER := Color("#eee2f2")
const INK := Color("#120e18")
const OCHRE := Color("#d8a24a")

var active := false
var _root := Control.new()
var _bar_top := ColorRect.new()
var _bar_bottom := ColorRect.new()
var _card := TextureRect.new()
var _caption := Label.new()
var _quote := Label.new()
var _quote_name := Label.new()
var _fade := ColorRect.new()
var _shake := 0.0
var _shake_time := 0.0
var _time := 0.0

## Что сейчас показывает камера (мир читает это вместо игрока).
var cam_target := Vector2.ZERO
var cam_zoom := 0.0
var cam_held := false


func _ready() -> void:
	layer = 12
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.modulate.a = 0.0
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card)

	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)

	for bar: ColorRect in [_bar_top, _bar_bottom]:
		bar.color = Color(0, 0, 0, 0.92)
		bar.anchor_right = 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(bar)
	_bar_top.offset_bottom = 74
	_bar_bottom.anchor_top = 1.0
	_bar_bottom.anchor_bottom = 1.0
	_bar_bottom.offset_top = -74
	_bar_top.modulate.a = 0.0
	_bar_bottom.modulate.a = 0.0

	_caption.add_theme_font_override("font", HAND_FONT)
	_caption.add_theme_font_size_override("font_size", 34)
	_caption.add_theme_color_override("font_color", PAPER)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.anchor_left = 0.15
	_caption.anchor_right = 0.85
	_caption.anchor_top = 1.0
	_caption.anchor_bottom = 1.0
	_caption.offset_top = -168
	_caption.offset_bottom = -96
	_caption.modulate.a = 0.0
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_caption)

	_quote_name.add_theme_font_override("font", TITLE_FONT)
	_quote_name.add_theme_font_size_override("font_size", 22)
	_quote_name.add_theme_color_override("font_color", OCHRE)
	_quote_name.anchor_left = 0.2
	_quote_name.anchor_right = 0.8
	_quote_name.anchor_top = 1.0
	_quote_name.anchor_bottom = 1.0
	_quote_name.offset_top = -238
	_quote_name.offset_bottom = -208
	_quote_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote_name.modulate.a = 0.0
	_quote_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_quote_name)

	_quote.add_theme_font_override("font", TEXT_FONT)
	_quote.add_theme_font_size_override("font_size", 26)
	_quote.add_theme_color_override("font_color", PAPER)
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote.anchor_left = 0.18
	_quote.anchor_right = 0.82
	_quote.anchor_top = 1.0
	_quote.anchor_bottom = 1.0
	_quote.offset_top = -204
	_quote.offset_bottom = -110
	_quote.modulate.a = 0.0
	_quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_quote)


func _process(delta: float) -> void:
	_time += delta
	if _shake_time > 0.0:
		_shake_time -= delta
		var amp := _shake * maxf(0.0, _shake_time) * 0.5
		_root.position = Vector2(sin(_time * 34.0) * amp, cos(_time * 27.0) * amp)
		if _shake_time <= 0.0:
			_root.position = Vector2.ZERO
	if _card.modulate.a > 0.01 and _card.texture != null:
		# медленный наезд: кадр не стоит, как фотография на стене
		var k := 1.0 + 0.04 * sin(_time * 0.24)
		_card.pivot_offset = _card.size * 0.5
		_card.scale = Vector2(k, k)


## Проигрывает сцену целиком; ждать её конца нужно через сигнал finished.
func play(steps: Array, world: Node = null) -> void:
	if active:
		return
	active = true
	cam_held = false
	_root.visible = true
	_fade.color.a = 0.0
	_bar_top.modulate.a = 0.0
	_bar_bottom.modulate.a = 0.0
	_card.modulate.a = 0.0
	for step: Dictionary in steps:
		await _step(step, world)
		await get_tree().process_frame
	await _clear()
	if not cam_held:
		cam_zoom = 0.0
	active = false
	_root.visible = false
	finished.emit()


func _step(step: Dictionary, world: Node) -> void:
	if world != null and world.has_method("cutscene_step"):
		world.cutscene_step(step)
	if step.has("bars"):
		await _tween_alpha(_bar_top, 1.0 if step["bars"] else 0.0, 0.5)
		await _tween_alpha(_bar_bottom, 1.0 if step["bars"] else 0.0, 0.5)
	if step.has("card"):
		_card.texture = load("res://assets/sprites/%s" % String(step["card"]))
		_card.modulate.a = 0.0
		await _tween_alpha(_card, 1.0, float(step.get("fade_in", 0.9)))
		await _wait(float(step.get("hold", 2.5)))
		if step.get("keep", false):
			return
		await _tween_alpha(_card, 0.0, float(step.get("fade_out", 0.8)))
		_card.texture = null
	if step.has("caption"):
		_caption.text = String(step["caption"])
		_caption.visible_characters = 0
		await _tween_alpha(_caption, 1.0, 0.4)
		var total := _caption.text.length()
		var hold := float(step.get("hold", 2.6))
		var t := 0.0
		while t < hold:
			t += get_process_delta_time()
			_caption.visible_characters = int(minf(total, t * 34.0))
			await get_tree().process_frame
		await _tween_alpha(_caption, 0.0, 0.4)
	if step.has("line"):
		var line: Array = step["line"]
		_quote_name.text = String(line[1])
		_quote_name.add_theme_color_override("font_color", _name_color(String(line[0])))
		_quote.text = String(line[2])
		_quote.visible_characters = 0
		await _tween_alpha(_quote_name, 1.0, 0.35)
		await _tween_alpha(_quote, 1.0, 0.35)
		var total := _quote.text.length()
		var hold := float(step.get("hold", 2.8))
		var sid := String(line[0])
		if (sid == "" and String(line[1]) == "Голос") or sid == "voice":
			sid = "golos"                    # у Голоса дома свой низкий голос с эхом; «voice»/«?» в акте 1 — он же, ещё без имени
		var blip := 0.0
		var t := 0.0
		while t < hold:
			t += get_process_delta_time()
			_quote.visible_characters = int(minf(total, t * 38.0))
			blip -= get_process_delta_time()
			if blip <= 0.0 and world != null:
				blip = 0.11
				var snd: Node = world.get("_sound") as Node
				if snd != null:
					snd.call("voice", sid if sid != "" else "valerka", total > 45)
			await get_tree().process_frame
		await _tween_alpha(_quote, 0.0, 0.3)
		await _tween_alpha(_quote_name, 0.0, 0.3)
	if step.has("wait"):
		await _wait(float(step["wait"]))
	if step.has("fade"):
		var f: Array = step["fade"]
		var target := float(f[1]) if f.size() > 1 else 1.0
		var dur := float(f[2]) if f.size() > 2 else 1.0
		_fade.color = Color(0, 0, 0, float(f[0]))
		await _tween_fade(target, dur)
	if step.has("cam"):
		var c: Array = step["cam"]
		cam_target = Vector2(float(c[0]), float(c[1]))
		cam_zoom = float(c[2])
		cam_held = true
		await _wait(float(c[3]) if c.size() > 3 else 1.2)
	if step.has("shake"):
		var s: Array = step["shake"]
		_shake = float(s[0])
		_shake_time = float(s[1])
		await _wait(_shake_time)


func _name_color(id: String) -> Color:
	match id:
		"valerka": return Color("#d8a24a")
		"voice": return Color("#b6103e")
	return PAPER


func _clear() -> void:
	_card.modulate.a = 0.0
	_card.texture = null
	_caption.modulate.a = 0.0
	_quote.modulate.a = 0.0
	_quote_name.modulate.a = 0.0
	_bar_top.modulate.a = 0.0
	_bar_bottom.modulate.a = 0.0
	_fade.color = Color(0, 0, 0, 0)


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		t += get_process_delta_time()
		await get_tree().process_frame


func _tween_alpha(node: CanvasItem, to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(node, "modulate:a", to, seconds)
	await tween.finished


func _tween_fade(to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", to, seconds)
	await tween.finished
