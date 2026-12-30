class_name Senses
extends RefCounted
## What somebody at one place can see and hear, and how soon something will be upon them.

## Radians from straight ahead: sharp sight, and the corner of the eye, where only movement is noticed.
const SHARP := deg_to_rad(35.0)
const CORNER := deg_to_rad(100.0)
const SEES := 60.0
## Metres per second. Slower things are not noticed from the corner of the eye.
const MOVES := 1.0
## From this many seconds to a collision on people get nervous.
const SOON := 3.5
const SPEED_OF_SOUND := 343.0


## 0 to 1. facing is where the head points.
static func sees(from: Vector3, facing: Vector3, place: Vector3, speed := 0.0) -> float:
	var way := place - from
	var away := way.length()
	if away > SEES:
		return 0.0
	if away < 0.01:
		return 1.0
	var off := Vector2(facing.x, facing.z).angle_to(Vector2(way.x, way.z))
	var clear := 1.0 - smoothstep(SHARP, CORNER, absf(off))
	if absf(off) > SHARP and speed < MOVES:
		clear *= 0.3
	return clear * (1.0 - 0.6 * away / SEES)


## 0 to 1. carries: metres that the sound can be heard. hearing: 1 is normal.
static func hears(from: Vector3, place: Vector3, carries: float, hearing := 1.0) -> float:
	return clampf(1.0 - from.distance_to(place) / (carries * hearing), 0.0, 1.0)


## Seconds until two round things touch when both go on as they do, or INF. place and velocity of the other one as
## seen from here, on the ground.
static func time_to_collision(place: Vector2, velocity: Vector2, radius: float) -> float:
	var c := place.length_squared() - radius * radius
	if c <= 0.0:
		return 0.0
	var a := velocity.length_squared()
	var b := place.dot(velocity)
	var d := b * b - a * c
	if a < 1e-6 or b >= 0.0 or d < 0.0:
		return INF
	return (-b - sqrt(d)) / a


## How pressing it is, 0 to 1: the sooner and the faster the more. Who sees less of it takes it less seriously.
static func urgency(seconds: float, metres: float, closing_speed: float, noticed: float) -> float:
	var soon := 0.0 if seconds == INF else clampf(1.0 - seconds / SOON, 0.0, 1.0)
	var close := clampf(1.0 - metres / 12.0, 0.0, 1.0) * clampf(closing_speed / 8.0, 0.0, 1.0)
	return clampf(maxf(soon, 0.7 * close) * clampf(noticed, 0.0, 1.0), 0.0, 1.0)
