extends RefCounted
## Погода лагеря. Первый день сухой; ко второму вечеру собирается гроза — та
## самая, что срывает костёр и загоняет всех в корпус. Дождь идёт не по
## случайности, а по часам, поэтому после загрузки смены он на том же месте.
##
## `wet` — сила дождя (0..1), `storm` — насколько это уже гроза. Гром считает
## здесь же: `thunder_now` поднимается на один кадр, лагерь его снимает.

const STORM_DAY := 2
const STORM_FROM := 17 * 60 + 20      # минуты суток, когда собирается
const DRY_SPEED := 0.06               # как быстро сохнет
const WET_SPEED := 0.12               # как быстро натекает

var wet := 0.0
var storm := 0.0
var thunder_now := false
var _thunder_in := 12.0


func update(delta: float, day: int, minutes: float, night: bool) -> void:
	var want := 0.0
	if day > STORM_DAY or (day == STORM_DAY and minutes >= float(STORM_FROM)):
		want = 1.0 if not night else 0.65        # к ночи дождь стихает
	elif day == STORM_DAY and night:
		want = 0.35
	wet = move_toward(wet, want, delta * (WET_SPEED if want > wet else DRY_SPEED))
	storm = clampf((wet - 0.5) / 0.5, 0.0, 1.0)
	thunder_now = false
	if wet > 0.25:
		_thunder_in -= delta * (0.5 + storm)
		if _thunder_in <= 0.0:
			_thunder_in = randf_range(16.0, 40.0)
			thunder_now = true


func raining() -> bool:
	return wet > 0.05


func stormy() -> bool:
	return storm > 0.35
