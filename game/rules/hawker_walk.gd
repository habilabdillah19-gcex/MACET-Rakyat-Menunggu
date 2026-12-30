class_name HawkerWalk
extends RefCounted
## Where one hawker (asongan) is and what they do: they wander between the scooters, stop to offer
## something, and now and then cross in front of the queue, where a shoe can hit them.
## They have a character, feelings and a memory like everybody on the street. Whatever changes their way is worked out
## here, step by step and without chance from outside, because the green line plays copies of them ahead. What the
## player does while a shoe flies may therefore frighten somebody in front, see Hawker, but not send them elsewhere.

const SPEED := 0.85
## Radians per second and how fast that changes. Metres per second gained and lost in a second.
const TURNS := 3.4
const TURN_EASE := 16.0
const SPEEDS_UP := 2.2
const SLOWS_DOWN := 2.6
## Seconds from walking to standing still.
const SETTLE := 0.25
## Shows the goods to one side and the other while waiting.
const SHOW := deg_to_rad(16.0)
## Metres from the lane where they cross: clear of the outriders.
const CROSSING := 2.9
const FRONT_REACH := 1.9
## How often they go to the front when they could.
const FRONT_CHANCE := 0.45
## What changes from calm hawkers (x) to the boldest (y): that chance, the most places they visit there, how long
## they stand at the side and in front, how far from the middle, how fast they walk, and how soon they are back.
const CHANCE := Vector2(FRONT_CHANCE, 1.0)
## The chance rises fast at first, because customers and rests keep them busy as well.
const SOONER := 0.6
const VISITS := Vector2(2.0, 7.0)
const SIDE_WAIT := Vector2(1.0, 0.3)
const FRONT_WAIT := Vector2(0.5, 0.9)
const FRONT_SPREAD := Vector2(1.0, 0.4)
const PACE := Vector2(1.0, 1.35)
const AWAY := Vector2(13.0, 6.0)
## From this nerve on they carry goods on a pole, up to POLE_TOP.
const POLE_NERVE := 0.4
const POLE_TOP := Vector2(2.15, 2.6)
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
## The numbers of the two people, see Persona. They are the same two in every street.
const PEOPLE: Array[int] = [905, 912]
## Riders in the queue who may buy something, x and metres from the lane, and where the aisle runs beside them.
const QUEUE: Array[Vector2] = [Vector2(-1.75, 7.2), Vector2(-3.3, 8.2), Vector2(-1.7, 13.3), Vector2(-3.4, 14.3), Vector2(-1.8, 17.9),
		Vector2(2.0, 7.9), Vector2(3.6, 7.0), Vector2(1.9, 14.6), Vector2(3.7, 14.9)]
const AISLE := 2.65
## The seller stands this far ahead of the rider, next to the handlebar.
const BESIDE := 0.32
## And this far to the side, so that the tray does not touch the handlebar.
const ARM_LENGTH := 0.93
## Walks no further than this for a customer.
const CALLED := 3.4
const DEAL_SECONDS := Vector2(4.2, 6.5)
## Chance that somebody wants something, for the shyest seller and for the one who talks to everybody.
const SELLS := Vector2(0.15, 0.42)
## Who has sold something looks for new faces sooner, and those are in front: this much less chance to turn back.
const NEWS := 0.16
## From this tiredness on they rest in the back of the queue, for so many seconds.
const WORN := 0.45
const REST_SECONDS := Vector2(5.0, 9.0)
const RESTS := 6.0
## How long a fright keeps them out of the front, and how often a horn is news.
const CAREFUL_SECONDS := 14.0
const HORN_NEWS := 8.0

enum Then { GO_ON, SERVE, REST }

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

var persona: Persona
var mood: Mood
## Metres per second, and radians per second.
var speed := 0.0
var turning := 0.0
## Metres per second gained in the last second, for the lean of the body.
var pull := 0.0
## Index into QUEUE of the rider they serve or walk to, or -1, and how many they have served.
var customer := -1
var sales := 0
var resting := false
## Seconds since a shoe came by close.
var since_scare := 1e6

## Top of what a shoe can hit.
var height := HEIGHT
var has_pole := false

var _nerve := 0.0
var _side: float
var _crosses: bool
## Number of stops that the player can see, and the stop they are at.
var _stops := 1
var _stop := 0
var _goal: Vector2
var _wait := 0.0
var _clock := 0.0
var _front_stops := 0
var _deal_seconds := 1.0
## What they do once they get where they go.
var _then := Then.GO_ON
var _last_customer := -1
var _since_horn := 1e6
var _random := RandomNumberGenerator.new()


## side: -1 for the aisle on the left, 1 on the right. crosses: walks through the line of the throw.
func _init(side: float, crosses: bool, distance: float, number: int, nerve := 0.0) -> void:
	_nerve = nerve
	has_pole = nerve >= POLE_NERVE
	if has_pole:
		height = lerpf(POLE_TOP.x, POLE_TOP.y, inverse_lerp(POLE_NERVE, 1.0, nerve))
	persona = Persona.new(PEOPLE[0 if side < 0.0 else 1])
	mood = Mood.new(persona)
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
	other.mood = mood.copy()
	return other


func waiting() -> bool:
	return _wait > 0.0


## Between standing and walking.
func changing() -> bool:
	return stride > 0.0 and stride < 1.0


## A shoe hit them a moment ago.
func upset() -> bool:
	return since_hit < UPSET_SECONDS


## 1 while they hold their goods out to somebody, 0 while they only stand there.
func offering() -> float:
	if not waiting() or upset() or resting:
		return 0.0
	return 1.0 if serving() or sin(_clock * 1.6) > 0.2 else 0.0


## They stand next to their customer.
func serving() -> bool:
	return customer >= 0 and waiting() and _then == Then.GO_ON


## How far they are with their customer: 0 before and 1 when it is done. In the middle the goods change hands.
func deal() -> float:
	return clampf(1.0 - _wait / _deal_seconds, 0.0, 1.0) if serving() else 0.0


## Where their hand and that of the customer meet, in the street.
func counter() -> Vector3:
	var middle := (place + QUEUE[customer] + Vector2(0.0, -0.22)) / 2.0
	return Vector3(middle.x, 1.16, middle.y)


## The head turns a little ahead of the body, in radians.
func glance() -> float:
	return 0.35 * sin(_clock * 1.6 + 0.7) if waiting() else 0.12 * sin(_clock * 0.9)


func clock() -> float:
	return _clock


func linger(seconds: float) -> void:
	_goal = place
	_wait = seconds


func touched_by(y: float, z: float, radius: float) -> bool:
	return absf(place.x) < HALF_WIDTH + radius and absf(z) < HALF_DEPTH + radius and y < height + radius


## The goods jump, then they go back to the side and stay there for a while.
func be_hit() -> void:
	since_hit = 0.0
	_wait = AMAZED_SECONDS
	_stop = 0
	_goal = _spot(0)
	_front_stops = 0
	_drop_plans()
	mood.feel(Mood.Feeling.ANGER, 0.7)


## A shoe came by close, 0 to 1. Only between two throws. Who is in front goes back, and thinks twice for a while.
func scare(strength: float) -> void:
	since_scare = 0.0
	mood.feel(Mood.Feeling.FEAR, strength)
	if not in_front or upset() or mood.fear < 0.3:
		return
	_front_stops = 0
	_wait = minf(_wait, persona.reaction)
	if waiting():
		_goal = _spot(0)
	_stop = 0


## They look up before they walk on. In front they have made up their mind.
func hear_horn() -> void:
	if in_front or _since_horn < HORN_NEWS:
		return
	_since_horn = 0.0
	mood.feel(Mood.Feeling.FEAR, 0.12)
	if waiting():
		_wait += persona.reaction * (1.2 - persona.boldness)


## front_free: nobody else is at the front of the queue.
func tick(dt: float, front_free: bool) -> void:
	_clock += dt
	since_hit += dt
	since_scare += dt
	_since_horn += dt
	# A tray weighs something even while they stand. Sitting down in the back helps soon.
	mood.tick(dt * (RESTS if resting else 1.0), 0.0 if resting else lerpf(0.3, 1.25, minf(speed / SPEED, 1.2)))
	var look := heading
	var before := speed
	if _wait > 0.0:
		_wait -= dt
		speed = move_toward(speed, 0.0, SLOWS_DOWN * dt)
		look = _facing() + (0.0 if serving() or resting else SHOW * sin(_clock * 1.6))
		if _wait <= 0.0:
			_end_stop()
	else:
		var way := _goal - place
		var left := way.length()
		look = atan2(way.x, way.y) if left > 0.05 else heading
		# First they turn to where they go. The last steps get shorter.
		var turned := smoothstep(2.2, 0.7, absf(wrapf(look - heading, -PI, PI)))
		var most := minf(_pace() * turned, sqrt(2.0 * SLOWS_DOWN * left) + 0.02)
		speed = move_toward(speed, most, (SPEEDS_UP if most > speed else SLOWS_DOWN * 1.5) * dt)
		var step := speed * dt
		if left <= maxf(step, 0.001):
			place = _goal
			_choose(front_free)
		else:
			place += way / left * step
			walked += step / length()
	pull = lerpf(pull, (speed - before) / maxf(dt, 1e-4), 1.0 - exp(-8.0 * dt))
	var off := wrapf(look - heading, -PI, PI)
	turning = move_toward(turning, clampf(off * 5.0, -TURNS, TURNS), TURN_EASE * dt)
	heading = wrapf(heading + turning * dt, -PI, PI)
	stride = move_toward(stride, 0.0 if waiting() else 1.0, dt / SETTLE)


## How long their steps are now, 1 as recorded.
func length() -> float:
	return clampf(sqrt(speed / Gait.USUAL), Gait.STEPS.x, Gait.STEPS.y)


func _pace() -> float:
	var own := lerpf(0.94, 1.06, inverse_lerp(0.95, 1.65, persona.speed)) * (1.0 - 0.15 * mood.tired) * (1.0 + 0.25 * mood.fear)
	return SPEED * _by_nerve(PACE) * own * (HURRY if upset() else 1.0)


## What a stop was good for.
func _end_stop() -> void:
	resting = false
	if customer < 0 or _then == Then.SERVE:
		return
	sales += 1
	_last_customer = customer
	customer = -1
	mood.feel(Mood.Feeling.JOY, 0.5)


func _drop_plans() -> void:
	_then = Then.GO_ON
	customer = -1
	resting = false


func _choose(front_free: bool) -> void:
	if _then != Then.GO_ON:
		resting = _then == Then.REST
		_then = Then.GO_ON
		_deal_seconds = _random.randf_range(DEAL_SECONDS.x, DEAL_SECONDS.y)
		_wait = _random.randf_range(REST_SECONDS.x, REST_SECONDS.y) if resting else _deal_seconds
		return
	var pause := _random.randf_range(0.7, 3.2)
	_wait = pause * _by_nerve(SIDE_WAIT)
	if _front_stops > 0:
		_front_stops -= 1
		_goal = _front_spot()
		_wait = pause * _by_nerve(FRONT_WAIT)  # nobody dawdles in front of a convoy
		return
	if place.y < STOPS[0].y - 0.1:
		_stop = 0
	else:
		in_front = false
		if _stop == 0 and since_hit > _by_nerve(AWAY) and since_scare > _careful() and front_free and _random.randf() < lerpf(CHANCE.x, CHANCE.y, pow(_nerve, SOONER)):
			in_front = true
			_front_stops = _random.randi_range(0, roundi(_by_nerve(VISITS)))
			_goal = _front_spot()
			return
		if _stop > 0 and _find_work():
			return
		_stop = clampi(_stop + (1 if _random.randf() < 0.5 - 0.3 * _nerve - (NEWS if _last_customer >= 0 else 0.0) else -1), 0, _stops - 1)
		if _stop == 0 and place.y > STOPS[1].y + 0.05:
			_stop = 1  # round the front wheel of the first scooter
	_goal = _spot(_stop)


## Seconds that a fright keeps them away from the front, and the boldest hardly at all.
func _careful() -> float:
	return CAREFUL_SECONDS * lerpf(1.3, 0.6, persona.boldness) * _by_nerve(Vector2(1.0, 0.4))


## A rest when they are worn out, or somebody nearby who wants something.
func _find_work() -> bool:
	if mood.tired > WORN and _random.randf() < 0.7 * (1.0 - 0.5 * _nerve):
		_then = Then.REST
		_stop = _stops - 1
		_goal = _spot(_stop)
		return true
	if _random.randf() > lerpf(SELLS.x, SELLS.y, persona.sociable) * (1.0 - 0.8 * _nerve):
		return false
	var best := CALLED
	var found := -1
	for i in QUEUE.size():
		if signf(QUEUE[i].x) != _side or i == _last_customer:
			continue
		var at := _goal_of(i)
		if at.y < STOPS[1].y or at.y > STOPS[_stops - 1].y + 1.4:
			continue
		# Whom they like better is a matter of the day.
		var far := absf(at.y - place.y) * _random.randf_range(0.7, 1.2)
		if far < best:
			best = far
			found = i
	if found < 0:
		return false
	customer = found
	_then = Then.SERVE
	_goal = _goal_of(found)
	for i in range(1, _stops):
		if absf(STOPS[i].y - _goal.y) < absf(STOPS[_stop].y - _goal.y):
			_stop = i
	return true


func _goal_of(rider: int) -> Vector2:
	var at := absf(QUEUE[rider].x)
	return Vector2(_side * (at + (ARM_LENGTH if at < AISLE else -ARM_LENGTH)), QUEUE[rider].y - BESIDE)


func _spot(stop: int) -> Vector2:
	return Vector2(_side * STOPS[stop].x, STOPS[stop].y)


func _front_spot() -> Vector2:
	if not _crosses:
		return Vector2(_side * _random.randf_range(1.3, FRONT_REACH), CROSSING + 0.6)
	# Mostly to the side where they are not.
	return Vector2(-signf(place.x) * _random.randf_range(-0.3, FRONT_REACH) * _by_nerve(FRONT_SPREAD), CROSSING)


func _by_nerve(range: Vector2) -> float:
	return lerpf(range.x, range.y, _nerve)


## To the riders and a little to the back of the queue.
func _facing() -> float:
	if serving():
		var way := QUEUE[customer] - place
		return atan2(way.x, way.y)
	return atan2(-signf(place.x), 0.9)
