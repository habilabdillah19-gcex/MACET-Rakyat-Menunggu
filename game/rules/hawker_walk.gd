class_name HawkerWalk
extends RefCounted
## Where one hawker (asongan) is and what they do: they wander between the scooters, stop to offer
## something, and now and then cross in front of the queue, where a shoe can hit them.

const SPEED := 0.85
const TURN_RATE := 5.0
## Seconds from walking to standing still.
const SETTLE := 0.25
## Shows the goods to one side and the other while waiting.
const SHOW := deg_to_rad(16.0)
## Metres from the lane where they cross: clear of the outriders.
const CROSSING := 2.9
const FRONT_REACH := 1.9
## How often they go to the front when they could.
const FRONT_CHANCE := 0.45
## Their own corner of the front, where the aisle between the scooters begins, and the stops in it.
## x to the side, and metres from the lane.
const STOPS: Array[Vector2] = [Vector2(1.5, 4.7), Vector2(2.65, 5.6), Vector2(2.65, 8.2), Vector2(2.65, 10.6), Vector2(2.65, 13.4), Vector2(2.65, 16.2)]
## They stay this far ahead of the player, where they can be seen.
const AHEAD := 9.3
## What a shoe can hit, with the goods they hold up.
const HALF_WIDTH := 0.25
const HALF_DEPTH := 0.25
const HEIGHT := 1.85
## After a hit: seconds of standing there amazed, how much faster they leave, and how long they stay away.
const AMAZED_SECONDS := 0.9
const UPSET_SECONDS := 3.2
const HURRY := 1.9
const AWAY_SECONDS := 13.0

## x and metres from the lane.
var place: Vector2
## Angle around the vertical. 0 looks away from the lane.
var heading := 0.0
## 0 when the legs stand still, 1 when they walk.
var stride := 0.0
## Metres walked, for the legs.
var walked := 0.0
## Whether they are at the front of the queue or on their way there.
var in_front := false
## Seconds since a shoe hit them.
var since_hit := 1e6

var _side: float
var _crosses: bool
## Number of stops that the player can see, and the stop they are at.
var _stops := 1
var _stop := 0
var _goal: Vector2
var _wait := 0.0
var _clock := 0.0
var _front_stops := 0
var _random := RandomNumberGenerator.new()


## side: -1 for the aisle on the left, 1 on the right. crosses: walks through the line of the throw.
func _init(side: float, crosses: bool, distance: float, number: int) -> void:
	_side = side
	_crosses = crosses
	# In the nearest rows the aisle is out of sight.
	if distance - AHEAD > STOPS[1].y:
		_stops = STOPS.filter(func(stop: Vector2) -> bool: return stop.y < distance - AHEAD).size()
	_random.seed = number
	_stop = _random.randi_range(0, mini(2, _stops - 1))
	place = _spot(_stop)
	_goal = place
	_wait = _random.randf_range(0.0, 1.5)
	heading = _facing()


func copy() -> HawkerWalk:
	var other := HawkerWalk.new(_side, _crosses, 0.0, 0)
	for property in get_script().get_script_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.name != "_random":
			other.set(property.name, get(property.name))
	other._random.state = _random.state
	return other


func waiting() -> bool:
	return _wait > 0.0


## Between standing and walking.
func changing() -> bool:
	return stride > 0.0 and stride < 1.0


## A shoe hit them a moment ago.
func upset() -> bool:
	return since_hit < UPSET_SECONDS


func linger(seconds: float) -> void:
	_goal = place
	_wait = seconds


func touched_by(y: float, z: float, radius: float) -> bool:
	return absf(place.x) < HALF_WIDTH + radius and absf(z) < HALF_DEPTH + radius and y < HEIGHT + radius


## The goods jump, then they go back to the side and stay there for a while.
func be_hit() -> void:
	since_hit = 0.0
	_wait = AMAZED_SECONDS
	_stop = 0
	_goal = _spot(0)
	_front_stops = 0


## front_free: nobody else is at the front of the queue.
func tick(dt: float, front_free: bool) -> void:
	_clock += dt
	since_hit += dt
	var look := heading
	if _wait > 0.0:
		_wait -= dt
		look = _facing() + SHOW * sin(_clock * 1.6)
	else:
		var way := _goal - place
		var step := SPEED * (HURRY if upset() else 1.0) * dt
		if way.length() <= step:
			place = _goal
			_choose(front_free)
		else:
			place += way.normalized() * step
			walked += step
			look = atan2(way.x, way.y)
	heading = lerp_angle(heading, look, 1.0 - exp(-TURN_RATE * dt))
	stride = move_toward(stride, 0.0 if waiting() else 1.0, dt / SETTLE)


func _choose(front_free: bool) -> void:
	_wait = _random.randf_range(0.7, 3.2)
	if _front_stops > 0:
		_front_stops -= 1
		_goal = _front_spot()
		_wait *= 0.5  # nobody dawdles in front of a convoy
		return
	if place.y < STOPS[0].y - 0.1:
		_stop = 0
	else:
		in_front = false
		if _stop == 0 and since_hit > AWAY_SECONDS and front_free and _random.randf() < FRONT_CHANCE:
			in_front = true
			_front_stops = _random.randi_range(0, 2)
			_goal = _front_spot()
			return
		_stop = clampi(_stop + (1 if _random.randf() < 0.5 else -1), 0, _stops - 1)
	_goal = _spot(_stop)


func _spot(stop: int) -> Vector2:
	return Vector2(_side * STOPS[stop].x, STOPS[stop].y)


func _front_spot() -> Vector2:
	if not _crosses:
		return Vector2(_side * _random.randf_range(1.3, FRONT_REACH), CROSSING + 0.6)
	# Mostly to the side where they are not.
	return Vector2(-signf(place.x) * _random.randf_range(-0.3, FRONT_REACH), CROSSING)


## To the riders and a little to the back of the queue.
func _facing() -> float:
	return atan2(-signf(place.x), 0.9)
