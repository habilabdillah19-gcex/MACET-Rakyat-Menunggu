class_name Onlooker
extends RefCounted
## What one person on the street looks at and does. Everything has a reason in the round: the convoy, a flying shoe,
## a hit, the anger of the people. In between they wait, each in their own way.

## What there is to see. Vector3.INF where there is nothing.
class Sight:
	var car := Vector3.INF
	var shoe := Vector3.INF
	## Seconds since the official's car was hit, and since it got away.
	var since_hit := INF
	var since_escape := INF
	## 0 calm, 1 furious.
	var anger := 0.0


const EYES := 1.55
## They turn their head this far, in radians to the side and up.
const REACH := Vector2(1.25, 0.45)
## The car is worth a look from this many metres.
const NOTICES := 45.0
const FILMS := 26.0
## How fast head and limbs follow what the person wants, per second.
const HEAD_RATE := 5.5
const LIMB_SECONDS := 0.22
const CHEER_SECONDS := Vector2(1.8, 3.2)
const SULK_SECONDS := 2.4
## From this anger on some of them shake a fist now and then. Furious people do not stop.
const ANGRY := 0.45
const PUMPS_PER_SECOND := 1.7
## Waves of the raised arms per second, and how far the upper arm, the forearm and the hand swing, in radians.
const WAVES := Vector2(0.95, 1.45)
const SWINGS: Dictionary[StringName, float] = {&"UpperArm": 0.10, &"LowerArm": 0.20, &"Hand": 0.26}
## Each part swings a moment after the one before it.
const LAG := 0.7
const IDLE_SECONDS := Vector2(2.2, 4.5)
const IDLE_GAP := Vector2(4.0, 13.0)
const GLANCE_SECONDS := Vector2(1.6, 6.0)
const BREATH_SECONDS := 3.7

const IDLES: Array[StringName] = [&"Wipe", &"Rest", &"Slump", &"Stretch", &"Shift", &"Phone"]

## How much of each gesture the body shows, and where the head points.
var mix: Dictionary[StringName, float] = {}
var look := Vector2.ZERO
## Small turns that never stop: breathing and shifting weight.
var sway: Dictionary[StringName, Vector3] = {}
## Swinging arms while they cheer, about the axes of the person.
var wave: Dictionary[StringName, Vector3] = {}
## Metres above the ground while they jump for joy.
var hop := 0.0

## The gesture they want now, or none.
var wants: StringName
var _knows: Array[StringName]
var _random := RandomNumberGenerator.new()
var _clock := 0.0
## Everybody is a little slower or faster than the others.
var _delay := 0.0
var _temper := 0.0
var _cheers := 0.0
var _beat := 0.0
## How fast each gesture is coming or going.
var _haste: Dictionary[StringName, float] = {}
var _idle: StringName
var _idle_left := 0.0
var _gap := 0.0
var _glance := Vector2.ZERO
var _glance_left := 0.0


func _init(gestures: Array[StringName], number: int) -> void:
	_knows = gestures
	_random.seed = number
	_clock = _random.randf_range(0.0, 60.0)
	_delay = _random.randf_range(0.08, 0.55)
	_temper = _random.randf()
	_cheers = _random.randf_range(CHEER_SECONDS.x, CHEER_SECONDS.y)
	_beat = _random.randf_range(WAVES.x, WAVES.y)
	_gap = _random.randf_range(0.0, IDLE_GAP.y)
	for gesture in _knows:
		mix[gesture] = 0.0


## place and facing: where the person is and the way they look when they look ahead. calm: less movement, for
## players who asked for it.
func tick(dt: float, place: Vector3, facing: Vector3, sight: Sight, calm := false) -> void:
	_clock += dt
	wants = _choose(dt, place, sight)
	var pump := 0.5 + 0.5 * sin(_clock * TAU * PUMPS_PER_SECOND)
	for gesture in mix:
		var goal := 1.0 if gesture == wants else 0.0
		if gesture == &"FistDown" and wants == &"Fist" and not calm:
			goal = pump
		_ease(gesture, goal, LIMB_SECONDS * (0.35 if gesture == &"FistDown" else 1.0), dt)
	look = look.lerp(_gaze(dt, place, facing, sight), 1.0 - exp(-HEAD_RATE * dt))
	var glee: float = mix.get(&"Cheer", 0.0) if not calm else 0.0
	var phase := _clock * TAU * _beat
	# They bounce on their toes, softly at the top and at the bottom.
	hop = glee * 0.035 * (0.5 - 0.5 * cos(phase * 2.0))
	wave.clear()
	if glee > 0.01:
		var late := 0.0
		for part in SWINGS:
			# The two arms are never quite together.
			wave[StringName(part + "L")] = Vector3(0.35 * sin(phase * 2.0 - late), 0.0, sin(phase - late)) * SWINGS[part] * glee
			wave[StringName(part + "R")] = Vector3(0.35 * sin(phase * 2.0 - late - 0.5), 0.0, sin(phase - late - 0.9)) * SWINGS[part] * glee
			late += LAG
	var breath := 0.0 if calm else sin(_clock * TAU / BREATH_SECONDS)
	var lean := 0.0 if calm else sin(_clock * 0.53) + 0.6 * sin(_clock * 0.31 + 2.0)
	sway[&"Chest"] = Vector3(-0.014 * breath, 0.0, 0.012 * lean + 0.05 * glee * sin(phase + 0.6))
	sway[&"Waist"] = Vector3(0.006 * breath, 0.010 * lean, 0.014 * lean)


## Starts slowly and arrives slowly, whatever the length of the picture.
func _ease(gesture: StringName, goal: float, seconds: float, dt: float) -> void:
	var rate := 2.0 / seconds
	var x := rate * dt
	var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := mix[gesture] - goal
	var push: float = (_haste.get(gesture, 0.0) + rate * off) * dt
	_haste[gesture] = (_haste.get(gesture, 0.0) - rate * push) * fade
	mix[gesture] = clampf(goal + (off + push) * fade, 0.0, 1.0)


func _choose(dt: float, place: Vector3, sight: Sight) -> StringName:
	if sight.since_hit > _delay and sight.since_hit < _delay + _cheers:
		return _first(&"Fist", &"Cheer") if _temper > 0.8 else _first(&"Cheer", &"Fist")
	if sight.since_escape > _delay and sight.since_escape < _delay + SULK_SECONDS and _temper < 0.6:
		return _first(&"Slump")
	if sight.anger >= 1.0 and _temper > 0.15:
		return _first(&"Fist")
	var away := place.distance_to(sight.car)
	if sight.anger > ANGRY and away < NOTICES and _temper > 1.0 - 0.6 * sight.anger:
		return _first(&"Fist", &"Point")
	if away < FILMS and _temper < 0.6 and &"Film" in _knows:
		return &"Film"
	if away < FILMS * 0.6 and _temper > 0.35 and _temper < 0.6 and &"Point" in _knows:
		return &"Point"
	return _pass_time(dt, away < NOTICES)


## Nobody looks at a phone or stretches while the convoy is there.
func _pass_time(dt: float, busy: bool) -> StringName:
	_idle_left -= dt
	if _idle_left > 0.0 and (not busy or _idle == &"Shift"):
		return _idle
	_idle_left = 0.0
	_gap -= dt
	if _gap > 0.0 or busy:
		return &""
	_gap = _random.randf_range(IDLE_GAP.x, IDLE_GAP.y)
	var known := IDLES.filter(func(gesture: StringName) -> bool: return gesture in _knows)
	if known.is_empty():
		return &""
	_idle = known[_random.randi() % known.size()]
	_idle_left = _random.randf_range(IDLE_SECONDS.x, IDLE_SECONDS.y) * (2.5 if _idle in [&"Phone", &"Shift", &"Rest"] else 1.0)
	return _idle


func _first(gesture: StringName, otherwise := &"") -> StringName:
	return gesture if gesture in _knows else otherwise if otherwise in _knows else &""


## The angles from straight ahead to what they look at.
func _gaze(dt: float, place: Vector3, facing: Vector3, sight: Sight) -> Vector2:
	var target := sight.shoe
	if target == Vector3.INF and place.distance_to(sight.car) < NOTICES:
		target = sight.car
	if target != Vector3.INF:
		var way := target - place - Vector3.UP * EYES
		var side := Vector2(facing.x, facing.z).angle_to(Vector2(way.x, way.z))
		# Straight behind them there is nothing to see without turning round.
		return Vector2(clampf(-side, -REACH.x, REACH.x), clampf(atan2(way.y, Vector2(way.x, way.z).length()), -REACH.y, REACH.y))
	if wants in [&"Phone", &"Wipe"]:
		return Vector2.ZERO
	_glance_left -= dt
	if _glance_left <= 0.0:
		_glance_left = _random.randf_range(GLANCE_SECONDS.x, GLANCE_SECONDS.y)
		_glance = Vector2(_random.randfn(0.0, 0.45), _random.randf_range(-0.22, 0.08)).clamp(-REACH, REACH)
	return _glance
