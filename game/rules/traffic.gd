class_name Traffic
extends RefCounted
## What people at the zebra know of the convoy: how long the lane stays free where they want to cross, and what is
## coming at them. The convoy drives along x, in a lane around z = 0.

## z of the strip that the convoy and its outriders use, with the width of a person on both sides.
const LANE := Vector2(-1.7, 3.1)
## People wait this far from it.
const HOLD := 1.0
## Seconds from the last vehicle to the next pass, and to the first pass of an attempt.
const PASS_GAP := 1.1
const FIRST_GAP := 0.8
## An outrider weaves ahead of its car: metres, and metres per second.
const WEAVE := 4.8
const WEAVE_SPEED := 2.1


class Coming:
	var x := 0.0
	var speed := 0.0
	var direction := 1
	var half_length := 2.5


var vehicles: Array[Coming] = []
## Vehicles come and go at this distance to both sides.
var edge := 19.0
var top_speed := 4.0
## Metres that the first vehicle can be ahead of the edge when it appears.
var lead := 2.5

var _quiet := 0.0


## An attempt begins.
func restart() -> void:
	vehicles.clear()
	_quiet = PASS_GAP - FIRST_GAP


func follow(round: ThrowRound, level: LevelDefinition, dt: float) -> void:
	vehicles.clear()
	edge = round.edge()
	top_speed = level.speed * (1.0 + level.speed_change) + (WEAVE_SPEED if level.escorts > 0 else 0.0)
	lead = ThrowRound.CAR_HALF_LENGTH + (WEAVE if level.escorts > 0 else 0.0)
	for mover in round.movers:
		var one := Coming.new()
		one.x = mover.x
		one.speed = mover.speed
		one.direction = mover.direction
		one.half_length = mover.half_length
		vehicles.append(one)
	_quiet = 0.0 if not vehicles.is_empty() else _quiet + dt


## Seconds in which surely nothing reaches x, a metre to both sides included.
func clear_for(x: float) -> float:
	var soonest := INF
	var last_leaves := 0.0
	for one in vehicles:
		var ahead := (x - one.x) * one.direction
		if ahead > -one.half_length - 1.0:
			soonest = minf(soonest, maxf(0.0, ahead - one.half_length - 1.0) / top_speed)
		last_leaves = maxf(last_leaves, (edge + one.half_length - one.x * one.direction) / top_speed)
	# After the last one a new pass may start at once, from either side.
	var gap := PASS_GAP if not vehicles.is_empty() else maxf(0.0, PASS_GAP - _quiet)
	return minf(soonest, last_leaves + gap + maxf(0.0, edge - absf(x) - lead - 1.0) / top_speed)


## The light for people on foot: whether somebody who needs so many seconds may go.
func walks(x: float, seconds: float) -> bool:
	return clear_for(x) > seconds


## Whether this place is in the way of the convoy.
static func in_lane(z: float) -> bool:
	return z > LANE.x and z < LANE.y


## Seconds until a vehicle is at a person who goes on like this, INF when none will be, and its way in y: the metres
## between them, and in z the speed at which they close.
func threat(place: Vector2, velocity: Vector2) -> Vector3:
	var worst := Vector3(INF, INF, 0.0)
	for one in vehicles:
		var way := Vector2(one.x - place.x, clampf(place.y, 0.0, 1.4) - place.y)
		var closing := Vector2(one.speed, 0.0) - velocity
		var seconds := Senses.time_to_collision(way, closing, one.half_length + 0.6)
		var towards := -closing.dot(way.normalized())
		if seconds < worst.x or (seconds == worst.x and way.length() < worst.y):
			worst = Vector3(seconds, way.length(), towards)
	return worst
