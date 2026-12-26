class_name Hawker
extends Node3D
## Someone who sells from a tray and walks along a route between the scooters, stopping to offer
## something. The model holds four moments of a step, which are mixed while they walk.

const SPEED := 0.85
const STEPS := 4
## Metres for a left and a right step.
const STRIDE := 1.08
const TURN_RATE := 5.0
const WAIT_SECONDS := 2.6
## Seconds from walking to standing still.
const SETTLE := 0.25
## Shows the goods to one side and the other while waiting.
const SHOW := deg_to_rad(16.0)

## x and z in the street, from the front of the queue to the back. They walk it to and fro.
var route: PackedVector2Array

var _next: int
var _way := -1
var _wait := 0.0
var _walked := 0.0
var _stride := 0.0
var _clock := 0.0
var _body: MeshInstance3D


func _init(model: PackedScene, stops: PackedVector2Array, start: int) -> void:
	add_child(model.instantiate())
	_body = find_child("Person", true, false)
	route = stops
	_next = start - 1
	position = Vector3(route[start].x, 0.0, route[start].y)
	rotation.y = _heading()


func waiting() -> bool:
	return _wait > 0.0


## Between standing and walking.
func changing() -> bool:
	return _stride > 0.0 and _stride < 1.0


## 0 when the legs stand still, 1 when they walk.
func stride() -> float:
	return _stride


## last: how far from the lane they may go now, in metres.
func tick(dt: float, last: float, calm: bool) -> void:
	_clock += dt
	if calm:
		_stride = 0.0
		_pose()
		return
	var goal := route[_next]
	goal.y = minf(goal.y, last)
	var way := goal - Vector2(position.x, position.z)
	if _wait > 0.0:
		_wait -= dt
		rotation.y = lerp_angle(rotation.y, _facing() + SHOW * sin(_clock * 1.6), 1.0 - exp(-TURN_RATE * dt))
	else:
		var step := minf(SPEED * dt, way.length())
		var move := way.normalized() * step
		position += Vector3(move.x, 0.0, move.y)
		_walked += step
		rotation.y = lerp_angle(rotation.y, _heading(), 1.0 - exp(-TURN_RATE * dt))
		if way.length() <= SPEED * dt:
			_arrive(route[_next].y > last)
	_stride = move_toward(_stride, 0.0 if waiting() else 1.0, dt / SETTLE)
	_pose()


## cut_short: the back of the queue is out of the player's sight, so they turn round at once.
func _arrive(cut_short: bool) -> void:
	if cut_short:
		_way = -1
	elif _next == 0 or _next == route.size() - 1:
		_way = -1 if _next > 0 else 1
	_next += _way
	if not cut_short:
		_wait = WAIT_SECONDS


## The models look along +Z.
func _heading() -> float:
	var way := route[_next] - Vector2(position.x, position.z)
	return atan2(way.x, way.y)


## To the riders, who are on the inside of the route, and a little to the back of the queue.
func _facing() -> float:
	return atan2(-signf(position.x), 0.9)


func _pose() -> void:
	var moment := _walked / STRIDE * STEPS
	var part := fposmod(moment, 1.0)
	var now := posmod(floori(moment), STEPS)
	for i in STEPS:
		var share := 1.0 - part if i == now else part if i == (now + 1) % STEPS else 0.0
		_body.set_blend_shape_value(i, share * _stride)
