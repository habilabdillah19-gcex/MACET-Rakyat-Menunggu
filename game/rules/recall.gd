class_name Recall
extends RefCounted
## What somebody remembers of the last minute. What they have just heard several times startles them less and less.

const SPAN := 25.0
const MOST := 8
## How much each fresh memory of the same kind takes away from the next one.
const WEARS := 0.45

var _kinds: Array[Happening.Kind] = []
var _places: PackedVector3Array = []
var _times: PackedFloat64Array = []


func keep(it: Happening, now: float) -> void:
	if _kinds.size() == MOST:
		_kinds.pop_front()
		_places.remove_at(0)
		_times.remove_at(0)
	_kinds.append(it.kind)
	_places.append(it.place)
	_times.append(now)


## 1 for something new, near 0 for what has gone on all the time.
func news(kind: Happening.Kind, now: float) -> float:
	var left := 1.0
	for i in _kinds.size():
		if _kinds[i] == kind:
			left *= 1.0 - WEARS * clampf(1.0 - (now - _times[i]) / SPAN, 0.0, 1.0)
	return left


## How bad this place was lately, 0 to 1: people do not go back at once to where a shoe came down.
func dread(place: Vector3, now: float) -> float:
	var worst := 0.0
	for i in _kinds.size():
		if _kinds[i] in [Happening.Kind.NEAR_MISS, Happening.Kind.RUSH, Happening.Kind.BUMP]:
			worst = maxf(worst, clampf(1.0 - (now - _times[i]) / SPAN, 0.0, 1.0) * clampf(1.0 - _places[i].distance_to(place) / 4.0, 0.0, 1.0))
	return worst


func size() -> int:
	return _kinds.size()
