class_name ShoeTumble
extends RefCounted
## A thrown shoe after its flight: a stiff box with real mass that knocks against bodywork and road, spins, slides
## and comes to rest. Contacts are found with the model's own triangles and answered with an impulse at the spot that
## touches, so a toe that lands first turns the shoe over. Positions are those of the street: y up, metres, seconds.

## What it hit and how: closing speed, place, direction the surface faces, and the body (null for the road).
signal struck(speed: float, place: Vector3, normal: Vector3, solid: Solid)


## Something it can hit. The shoe is far too light to move it, see Vehicle.Springs for how that is shown.
class Solid:
	var mesh: TriangleMesh
	var pose := Transform3D.IDENTITY
	var velocity := Vector3.ZERO
	## Whoever shows it.
	var owner: Object

	func _init(shape: TriangleMesh) -> void:
		mesh = shape


const STEP := 1.0 / 240.0
const GRAVITY := Vector3(0.0, -9.81, 0.0)
## Half the size of the box that stands in for a shoe without a shape, before the scale at which it is drawn.
const HALF := Vector3(0.055, 0.05, 0.14)
## Kilograms, share of the speed that comes back, and friction, in the order of ShoeType.all.
const STUFF: Array[Vector3] = [
	Vector3(0.35, 0.40, 0.75), Vector3(0.15, 0.30, 0.80), Vector3(0.75, 0.34, 0.70),
	Vector3(0.50, 0.52, 0.45), Vector3(0.40, 0.28, 0.50), Vector3(0.30, 0.38, 0.50)]
## Slower knocks do not spring back, or it would tremble for ever.
const DEAD_SPEED := 0.7
const REST_SPEED := 0.16
const REST_SECONDS := 0.25
## It lies down when its middle is lower than this share of its longest side.
const LOW := 0.5
## How many directions outline() looks in for the furthest point of a shoe: for the road, and for bodywork.
const FINE := 150
const COARSE := 14

var place: Vector3
var velocity: Vector3
var turn: Quaternion
## Turning speed in the axes of the street, radians per second.
var spin: Vector3
var resting := false
## Metres per second at which it slides over the road just now.
var scrape := 0.0
## Of the last knock: newton seconds, and metres per second along the surface.
var impulse := 0.0
var slip := 0.0
var mass: float

var _bounce: float
var _grip: float
var _half: Vector3
var _reach := 0.0
## Resistance against turning about the shoe's own axes.
var _inertia: Vector3
## What touches bodywork, and what touches the road. The road needs more, or the shoe would sink in or hover.
var _corners := PackedVector3Array()
var _feet := PackedVector3Array()
var _left := 0.0
var _still := 0.0


func _init(type: ShoeType, from: Vector3, speed: Vector3, facing: Quaternion, turning: Vector3, size := 1.0, shape := PackedVector3Array()) -> void:
	place = from
	velocity = speed
	turn = facing.normalized()
	spin = turning
	mass = STUFF[type.kind].x
	_bounce = STUFF[type.kind].y
	_grip = STUFF[type.kind].z
	_half = HALF
	if shape.is_empty():
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				for z: float in [-1.0, 0.0, 1.0]:
					# Toe and heel are rounded.
					_corners.append(Vector3(x, y, z) * HALF * Vector3(1.0 - 0.25 * absf(z), 1.0 - 0.2 * absf(z), 1.0) * size)
		_feet = _corners
	else:
		var box := AABB(shape[0], Vector3.ZERO)
		for point in shape:
			box = box.expand(point)
			_feet.append(point * size)
		_half = box.size / 2.0
		_corners = outline(_feet, COARSE)
	_half *= size
	_inertia = Vector3(_half.y ** 2 + _half.z ** 2, _half.x ** 2 + _half.z ** 2, _half.x ** 2 + _half.y ** 2) * mass / 3.0
	for corner in _feet:
		_reach = maxf(_reach, corner.length())


## The points of a shape that stick out furthest, seen from evenly spread directions.
static func outline(points: PackedVector3Array, directions := FINE) -> PackedVector3Array:
	var picked := PackedVector3Array()
	for i in directions:
		var height := 1.0 - (2.0 * i + 1.0) / directions
		var angle := i * PI * (3.0 - sqrt(5.0))
		var way := Vector3(cos(angle) * sqrt(1.0 - height * height), height, sin(angle) * sqrt(1.0 - height * height))
		var best := points[0]
		for point in points:
			if point.dot(way) > best.dot(way):
				best = point
		if best not in picked:
			picked.append(best)
	return picked


## Movement and height, in joules.
func energy() -> float:
	var own := turn.inverse() * spin
	return 0.5 * mass * velocity.length_squared() + 0.5 * (own * own).dot(_inertia) - mass * GRAVITY.y * place.y


## Height of its lowest corner.
func lowest() -> float:
	var least := INF
	for corner in _feet:
		least = minf(least, (place + turn * corner).y)
	return least


## A knock against something soft that has no model of its own, such as an umbrella.
func bump(normal: Vector3, bounce: float) -> void:
	var closing := velocity.dot(normal)
	if closing < 0.0:
		velocity -= normal * closing * (1.0 + bounce)
		velocity -= (velocity - normal * velocity.dot(normal)) * 0.5
		spin *= 0.5


## The poses of the solids are those at the end of dt.
func tick(dt: float, solids: Array) -> void:
	_left += dt
	while _left >= STEP * 0.999:
		_left -= STEP
		if not resting:
			_advance(solids, maxf(_left, 0.0))


## Between two steps it moves on, so slow motion is smooth.
func drawn_place() -> Vector3:
	return place if resting else place + velocity * _left


func drawn_turn() -> Quaternion:
	var angle := spin.length() * _left
	return turn if resting or angle < 0.00001 else (Quaternion(spin.normalized(), angle) * turn).normalized()


## One step, this many seconds before the end of the frame.
func _advance(solids: Array, early: float) -> void:
	scrape = 0.0
	velocity += GRAVITY * STEP
	var before := place
	place += velocity * STEP
	var angle := spin.length() * STEP
	if angle > 0.00001:
		turn = (Quaternion(spin.normalized(), angle) * turn).normalized()
	var touching := false
	for solid: Solid in solids:
		touching = _meet(solid, before, early) or touching
	var arms: Array[Vector3] = []
	var deepest := 0.0
	for corner in _feet if place.y < _reach else PackedVector3Array():
		var arm := turn * corner
		if place.y + arm.y < 0.0:
			arms.append(arm)
			deepest = maxf(deepest, -(place.y + arm.y))
	if not arms.is_empty():
		_push(_middle(arms), Vector3.UP, deepest, null)
		touching = true
	# Upright on toe or heel it has to fall over first.
	var low := place.y < LOW * _reach
	if low and touching and velocity.length() < REST_SPEED * 2.0 and spin.length() < 2.0:
		# Rubber on asphalt: what is left of the movement dies quickly.
		velocity *= 0.9
		spin *= 0.9
	_still = _still + STEP if low and velocity.length() < REST_SPEED and spin.length() < 1.2 else 0.0
	resting = _still > REST_SECONDS
	if resting:
		scrape = 0.0


func _meet(solid: Solid, before: Vector3, early: float) -> bool:
	var pose := solid.pose.translated(-solid.velocity * early)
	if place.distance_to(pose.origin) > 3.6 + _reach:
		return false
	var inverse := pose.affine_inverse()
	# Where its middle came from, seen from the moving body: a fast shoe must not pass through a door in one step.
	var from := inverse * (before + solid.velocity * STEP)
	var way := inverse * place - from
	if way.length() > 0.0001:
		var wall := solid.mesh.intersect_ray(from, way.normalized())
		if not wall.is_empty() and from.distance_to(wall.position) < way.length() + 0.02:
			place = pose * (wall.position - way.normalized() * 0.02)
	# All corners that touch answer together. One after the other would turn the whole knock into spin.
	var arms: Array[Vector3] = []
	var normals := Vector3.ZERO
	var deepest := 0.0
	var middle := inverse * place
	for corner in _corners:
		var arm := turn * corner
		var tip := inverse * (place + arm)
		var hit := solid.mesh.intersect_segment(middle, tip)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit.normal
		if normal.dot(tip - middle) > 0.0:
			normal = -normal
		arms.append(arm)
		normals += normal
		deepest = maxf(deepest, (hit.position as Vector3 - tip).dot(normal))
	if arms.is_empty() or normals.length() < 0.1:
		return false
	_push(_middle(arms), pose.basis * normals.normalized(), deepest, solid)
	return true


static func _middle(arms: Array[Vector3]) -> Vector3:
	var sum := Vector3.ZERO
	for arm in arms:
		sum += arm
	return sum / arms.size()


## Answers one contact: out of the surface, and an impulse with friction at the spot that touches.
func _push(arm: Vector3, normal: Vector3, depth: float, solid: Solid) -> void:
	place += normal * depth * 0.6
	var other := Vector3.ZERO if solid == null else solid.velocity
	var speed := velocity + spin.cross(arm) - other
	var closing := -speed.dot(normal)
	if closing <= 0.0:
		return
	var back := _bounce if closing > DEAD_SPEED else 0.0
	var push := (1.0 + back) * closing / _lightness(arm, normal)
	_strike(arm, normal * push)
	var slide := velocity + spin.cross(arm) - other
	slide -= normal * slide.dot(normal)
	if solid == null:
		scrape = slide.length()
	if slide.length() > 0.0001:
		var along := slide.normalized()
		_strike(arm, -along * minf(_grip * push, slide.length() / _lightness(arm, along)))
	if closing > DEAD_SPEED:
		impulse = push
		slip = slide.length()
		struck.emit(closing, place + arm, normal, solid)


## How easily a push at this spot in this direction changes the speed there, one per kilogram.
func _lightness(arm: Vector3, way: Vector3) -> float:
	return 1.0 / mass + way.dot(_turned(arm.cross(way)).cross(arm))


func _strike(arm: Vector3, impulse: Vector3) -> void:
	velocity += impulse / mass
	spin += _turned(arm.cross(impulse))


## Turning speed that a twist gives.
func _turned(twist: Vector3) -> Vector3:
	return turn * ((turn.inverse() * twist) / _inertia)
