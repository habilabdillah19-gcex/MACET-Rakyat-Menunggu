class_name Weather
extends RefCounted
## A dry, hot afternoon with gusts. Carries smoke and dust along, and tells how much dust there is to raise.

## 0 is soaked, 1 is bone dry.
var dryness := 1.0
## 0 is a cool morning, 1 the hottest asphalt.
var heat := 1.0
## Metres per second, to the right (x) and towards the player (z).
var wind := Vector3.ZERO

var _time := 0.0
var _steady: Vector3


func _init(seed_number := 0) -> void:
	# Every junction has its own usual direction.
	var way := 0.6 + seed_number * 1.7
	_steady = Vector3(cos(way), 0.0, 0.5 * sin(way)) * 0.55
	_time = seed_number * 13.0
	tick(0.0)


func tick(dt: float) -> void:
	_time += dt
	wind = _steady * (1.0 + gust())


## Swells and falls without a pattern that can be heard or seen, about -0.6 to 1.6.
func gust() -> float:
	return 0.5 + 0.55 * sin(_time * 0.37) + 0.35 * sin(_time * 0.83 + 2.0) + 0.2 * sin(_time * 2.09 + 0.7)
