extends RefCounted
## Camp clock: the daily routine and how the light changes with the hour.

const MORNING := 7 * 60          # reveille: a new day of the shift begins
const LIGHTS_OUT := 22 * 60
const START := 19 * 60 + 20      # the game opens on the first evening

## minutes since midnight, name, announced over the loudspeaker
const SCHEDULE := [
	[7 * 60, "Подъём", true],
	[7 * 60 + 30, "Зарядка", true],
	[8 * 60, "Завтрак", false],
	[9 * 60 + 30, "Отрядные дела", false],
	[13 * 60, "Обед", true],
	[14 * 60, "Тихий час", true],
	[16 * 60, "Полдник", false],
	[16 * 60 + 30, "Спорт и кружки", false],
	[19 * 60, "Ужин", true],
	[20 * 60, "Пионерский костёр", true],
	[21 * 60 + 30, "Вечерняя линейка", true],
	[22 * 60, "Отбой", true],
]

# light of the whole picture through the day
const TINTS := [
	[0, Color(0.27, 0.31, 0.51)],
	[270, Color(0.27, 0.31, 0.51)],
	[345, Color(0.48, 0.45, 0.60)],
	[400, Color(0.84, 0.71, 0.73)],
	[480, Color(0.90, 0.88, 0.87)],
	[990, Color(0.90, 0.87, 0.83)],
	[1100, Color(0.87, 0.76, 0.73)],
	[1160, Color(0.70, 0.69, 0.81)],
	[1260, Color(0.45, 0.46, 0.69)],
	[1350, Color(0.31, 0.35, 0.57)],
	[1440, Color(0.27, 0.31, 0.51)],
]

var minutes := float(START)
var day := 1


## Moves the clock on by real seconds; returns the schedule entries passed.
func advance(seconds: float) -> Array:
	var speed := 2.0 if is_night() else 1.0      # nights are long and quiet
	var before := minutes
	minutes += seconds * speed
	var passed := []
	for entry: Array in SCHEDULE:
		if before < entry[0] and minutes >= entry[0]:
			if entry[0] == MORNING:
				day += 1
			passed.append(entry)
	if minutes >= 1440.0:
		minutes -= 1440.0
	return passed


## Sleeps through to the next reveille.
func sleep() -> void:
	day += 1
	minutes = MORNING


func is_night() -> bool:
	return minutes >= LIGHTS_OUT or minutes < MORNING - 40


func activity() -> String:
	var name_ := "Отбой"
	for entry: Array in SCHEDULE:
		if minutes >= entry[0]:
			name_ = entry[1]
	return name_


func clock_text() -> String:
	var m := int(minutes)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [m / 60, m % 60]


func tint() -> Color:
	for i in range(TINTS.size() - 1):
		var a: Array = TINTS[i]
		var b: Array = TINTS[i + 1]
		if minutes >= a[0] and minutes <= b[0]:
			return (a[1] as Color).lerp(b[1], inverse_lerp(a[0], b[0], minutes))
	return TINTS[0][1]


## 0 in daylight ... 1 in the dead of night.
func darkness() -> float:
	return _ramp([[0, 1.0], [300, 1.0], [390, 0.0], [1080, 0.0], [1160, 0.45], [1260, 0.7], [1350, 1.0], [1440, 1.0]])


## Electric light: lamps, lit windows.
func lamps() -> float:
	return _ramp([[0, 1.0], [320, 1.0], [380, 0.0], [1090, 0.0], [1150, 1.0], [1440, 1.0]])


## Most windows go dark an hour after lights out.
func windows() -> float:
	return lamps() * _ramp([[0, 0.25], [320, 0.25], [330, 1.0], [1380, 1.0], [1400, 0.25], [1440, 0.25]])


func fire() -> float:
	return _ramp([[0, 0.0], [1130, 0.0], [1160, 1.0], [1400, 1.0], [1425, 0.0], [1440, 0.0]])


func _ramp(keys: Array) -> float:
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if minutes >= a[0] and minutes <= b[0]:
			return lerpf(a[1], b[1], inverse_lerp(a[0], b[0], minutes))
	return keys[0][1]
