class_name HitStop
extends RefCounted
## Time stands still for a few frames when a shoe hits something hard, so the blow is felt.

const FRAME := 1.0 / 60.0
## Frames for the softest and the hardest hit that counts.
const FRAMES := Vector2(3.0, 5.0)
## Knock.strength of the softest and of the hardest throw that counts: a sandal that grazes the car, a rubber boot.
const HARD := 0.05
const HARDEST := 0.5
## Not quite 0, so nothing has to divide by it.
const STILL := 0.02
## Seconds before the next one, or a shoe that rattles along a car would make the picture stutter.
const REST_SECONDS := 0.5

var _left := 0.0
var _rest := 0.0


## intensity: how strong the player wants effects, 0 to 1.
func strike(knock: Knock, intensity: float) -> void:
	# The road stops every shoe. Only what somebody aimed at is worth it.
	if knock.stuff == Knock.Stuff.ROAD or knock.strength() < HARD or _rest > 0.0:
		return
	_left = lerpf(FRAMES.x, FRAMES.y, clampf(inverse_lerp(HARD, HARDEST, knock.strength()), 0.0, 1.0)) * FRAME * intensity
	_rest = REST_SECONDS


## The speed of time during the next dt seconds, up to 1.
func tick(dt: float) -> float:
	_rest = maxf(0.0, _rest - dt)
	if _left <= 0.0 or dt <= 0.0:
		return 1.0
	var share := minf(_left / dt, 1.0)
	_left -= dt
	return lerpf(1.0, STILL, share)


func clear() -> void:
	_left = 0.0
	_rest = 0.0
