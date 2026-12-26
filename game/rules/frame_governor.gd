class_name FrameGovernor
extends RefCounted
## Watches how long frames take. Gives up detail step by step while the phone cannot keep up, and tries to give it back
## after a calm while. Every try that fails makes it wait longer, so the picture does not keep changing.

signal changed

const STEPS := 4
## Share of the 3D resolution and of the effects at each step.
const PIXELS: Array[float] = [1.0, 0.86, 0.73, 0.6]
const EFFECTS: Array[float] = [1.0, 0.75, 0.5, 0.3]
const WINDOW_SECONDS := 1.0
const SLOW := 1.18
const CALM := 1.06
const SLOW_WINDOWS := 2
const FIRST_PATIENCE := 12
const MOST_PATIENCE := 96

## Seconds that a frame may take.
var target := 1.0 / 30.0
var enabled := true:
	set(value):
		enabled = value
		if not value:
			reset()
## 0 is everything.
var step := 0

var _sum := 0.0
var _count := 0
var _slow := 0
var _calm := 0
var _patience := FIRST_PATIENCE
var _tried := false


func pixels() -> float:
	return PIXELS[step]


func effects() -> float:
	return EFFECTS[step]


func reset() -> void:
	_sum = 0.0
	_count = 0
	_slow = 0
	_calm = 0
	_patience = FIRST_PATIENCE
	_tried = false
	_go(0)


## One frame. A single long one, such as while a street loads, says nothing about the phone.
func tick(seconds: float) -> void:
	if not enabled or seconds > 0.25:
		return
	_sum += seconds
	_count += 1
	if _sum < WINDOW_SECONDS:
		return
	var mean := _sum / _count
	_sum = 0.0
	_count = 0
	if mean > target * SLOW:
		_calm = 0
		_slow += 1
		if _slow >= SLOW_WINDOWS and step < STEPS - 1:
			_slow = 0
			if _tried:
				_patience = mini(_patience * 2, MOST_PATIENCE)
				_tried = false
			_go(step + 1)
	elif mean < target * CALM:
		_slow = 0
		_calm += 1
		if step > 0 and _calm >= _patience:
			_calm = 0
			_tried = true
			_go(step - 1)


func _go(to: int) -> void:
	if step == to:
		return
	step = to
	changed.emit()
