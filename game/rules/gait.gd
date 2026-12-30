class_name Gait
extends RefCounted
## How a body of flesh and blood gets about: it takes time to gain and lose speed, it turns wider the faster it goes,
## and it leans into both. Places are x and z of the street, a heading of 0 looks along +z.

const SPEEDS_UP := 1.3
const SLOWS_DOWN := 1.9
## In an emergency.
const STOPS := 3.6
## Radians per second on the spot, and the pull to the side that people accept in a bend.
const TURNS := 2.6
const TURN_EASE := 11.0
const SIDEWAYS := 2.2
## They step this far to the side of where they look, in radians, before they turn.
const SIDESTEP := 0.42
## Turning on the spot starts from this difference on, and ends at the second.
const BOTHERS := 0.4
const DONE := 0.06
## The speed of the recordings, and how short and long steps get.
const USUAL := 1.3
const STEPS := Vector2(0.45, 1.25)
const GRAVITY := 9.81

var place := Vector2.ZERO
var heading := 0.0
var velocity := Vector2.ZERO
## Radians per second.
var turning := 0.0
## Steps with both feet since the beginning, for a person whose recorded step covers one metre.
var steps := 0.0
## Radians forwards (y) and to the side of a growing heading (x) that the body leans by itself.
var lean := Vector2.ZERO
var tired := 0.0

var _turns_now := false
var _kick := Vector2.ZERO


func speed() -> float:
	return velocity.length()


## How long their steps are now, 1 as recorded.
func stride() -> float:
	return clampf(sqrt(speed() / USUAL), STEPS.x, STEPS.y)


## How much they walk, from 0 standing to 1.
func walking() -> float:
	return smoothstep(0.06, 0.55, speed())


## From where they look to where they go, in radians.
func drift() -> float:
	return 0.0 if speed() < 0.05 else wrapf(atan2(velocity.x, velocity.y) - heading, -PI, PI)


func forward() -> Vector2:
	return Vector2(sin(heading), cos(heading))


## A push that makes them step aside: metres per second.
func shove(by: Vector2) -> void:
	_kick = (_kick + by).limit_length(1.4)


## Something solid was in the way: they only got as far as here, and their feet with them.
func stop_at(kept: Vector2, before: Vector2, dt: float) -> void:
	steps += (kept.distance_to(before) - place.distance_to(before)) / stride()
	velocity = velocity.move_toward((kept - before) / dt, 1.2 * STOPS * dt)
	place = kept


## wanted: the velocity they would like. face: where to look while standing, NAN for as they are.
## urgent: brake and set off as hard as they can.
func tick(dt: float, wanted: Vector2, face := NAN, urgent := false) -> void:
	var goes := wanted.length() > 0.08
	var aim := atan2(wanted.x, wanted.y) if goes else face
	var off := 0.0 if is_nan(aim) else wrapf(aim - heading, -PI, PI)
	if goes:
		_turns_now = true
	elif is_nan(aim) or absf(off) < DONE:
		_turns_now = false
	elif absf(off) > BOTHERS:
		_turns_now = true
	var fastest := minf(TURNS, SIDEWAYS / maxf(speed(), 0.01))
	var rate := clampf(off * 4.0, -fastest, fastest) if _turns_now else 0.0
	turning = move_toward(turning, rate, TURN_EASE * dt)
	heading = wrapf(heading + turning * dt, -PI, PI)
	# Nobody walks backwards or straight to the side: first they turn.
	var target := Vector2.ZERO
	if goes:
		off = wrapf(aim - heading, -PI, PI)
		var way := heading + clampf(off, -SIDESTEP, SIDESTEP)
		target = Vector2(sin(way), cos(way)) * wanted.length() * smoothstep(1.7, 0.5, absf(off))
	var before := velocity
	var faster := target.length() > speed()
	velocity = velocity.move_toward(target, (STOPS if urgent else SPEEDS_UP if faster else SLOWS_DOWN) * dt)
	# Turning carries the momentum round with it.
	if speed() > 0.05 and goes:
		var angle := clampf(drift(), -SIDESTEP, SIDESTEP)
		velocity = Vector2(sin(heading + angle), cos(heading + angle)) * speed()
	var gone := velocity * dt + _kick * dt
	_kick *= exp(-5.0 * dt)
	place += gone
	steps += velocity.length() * dt / stride()
	var push := (velocity - before) / maxf(dt, 1e-4) / GRAVITY
	var ahead := forward()
	var to := Vector2(turning * speed() / GRAVITY * 0.8, clampf(push.dot(ahead), -0.2, 0.2) * 0.6 + 0.02 * speed())
	lean = lean.lerp(to.clampf(-0.16, 0.16), 1.0 - exp(-6.0 * dt))
