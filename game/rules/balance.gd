class_name Balance
extends RefCounted
## The upper body on its legs, as a spring that is always a little too soft: a push tips it over, muscles bring it back,
## and when that is not enough the person takes a step to that side.

const STIFF := 95.0
const DAMP := 11.0
## Radians. Nobody bends further, and from the second on they need a step.
const MOST := 0.42
const STEP_FROM := 0.12
const STEP_SECONDS := 0.45

## Lean in radians: to the side (x) and forwards (y), in the frame of the person.
var lean := Vector2.ZERO

var _rate := Vector2.ZERO
var _rested := STEP_SECONDS


## Radians per second that a push adds.
func push(by: Vector2) -> void:
	_rate += by.limit_length(5.0)


## towards: where the muscles hold the body, for leaning into the wind or a bend.
func tick(dt: float, towards := Vector2.ZERO) -> void:
	_rested += dt
	# Small steps, or a slow picture would blow the spring up.
	var parts := maxi(1, ceili(dt / 0.02))
	var h := dt / parts
	for i in parts:
		_rate += (-STIFF * (lean - towards) - DAMP * _rate) * h
		lean += _rate * h
	if lean.length() > MOST:
		lean = lean.limit_length(MOST)
		_rate = _rate.slide(lean.normalized())


## The step that keeps them on their feet, as a direction of up to one in the frame of the person, or nothing.
func step() -> Vector2:
	if lean.length() < STEP_FROM or _rested < STEP_SECONDS:
		return Vector2.ZERO
	_rested = 0.0
	return lean / MOST


func quiet() -> bool:
	return lean.length() < 0.01 and _rate.length() < 0.05
