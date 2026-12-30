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
const CHEER_SECONDS := Vector2(2.4, 4.2)
const SULK_SECONDS := 4.0
## From this anger on some of them shake a fist now and then. Furious people do not stop.
const ANGRY := 0.45
const PUMPS_PER_SECOND := 1.7
## Shares of the people who shake a fist, clap and laugh after a hit. The others throw up their arms.
const FISTS := 0.15
const CLAPS := 0.25
const LAUGHS := 0.2
const IDLE_SECONDS := Vector2(2.2, 4.5)
const IDLE_GAP := Vector2(4.0, 13.0)
## As long as the recording.
const STRETCH_SECONDS := 6.2
const GLANCE_SECONDS := Vector2(1.6, 6.0)
const BREATH_SECONDS := 3.7

## Slower than this noticed things do not matter, 0 to 1.
const MINDS := 0.12
## From this strength on something startles, and from the second on it frightens.
const STARTLES := 0.3
const FRIGHTENS := 0.45
const HEARS_ABOUT := 343.0
## While they walk the legs are busy, so only what the arms do alone.
const ON_THE_WAY: Array[StringName] = [&"Phone", &"Film", &"Point"]
const TALKS: Array[StringName] = [&"Laugh", &"Clap", &"Fist"]
## Gestures that show anger. Who is glad does not make them.
const CROSS: Array[StringName] = [&"Upset", &"Slump"]

const IDLES: Array[StringName] = [&"Wipe", &"Rest", &"Slump", &"Stretch", &"Phone"]

## How much of each gesture the body shows, and where the head points.
var mix: Dictionary[StringName, float] = {}
var look := Vector2.ZERO
## Small turns that never stop: breathing and shifting weight.
var sway: Dictionary[StringName, Vector3] = {}

## The gesture they want now, or none.
var wants: StringName
## Who they are, how they feel, and what they remember.
var persona: Persona
var mood: Mood
var recall := Recall.new()
## What they are up to: decides how they pass the time.
var errand := Errand.Kind.WATCH
var walks := false
## 0 at rest, 1 walking briskly.
var effort := 0.0
var heat := 0.5
## The one they talk with, or Vector3.INF.
var company := Vector3.INF
## Where people look who hold a phone, in radians. On foot the pose of the model bends the head already.
var phone_look := Vector2.ZERO
## A push that they give themselves in fright, metres per second in the street. Whoever moves the body takes it.
var startle := Vector3.ZERO
## What holds their attention, and for how many seconds more.
var minds := Vector3.INF
var minds_for := 0.0
## The last thing they reacted to, for whoever makes the sounds.
var reacted: Happening
var _notices: Array = []
var _breath := 0.0
var _shared_hit := false
var _shared_escape := false
var _knows: Array[StringName]
var _random := RandomNumberGenerator.new()
var _clock := 0.0
## Everybody is a little slower or faster than the others.
var _delay := 0.0
var _temper := 0.0
var _cheers := 0.0
var _joy: StringName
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
	persona = Persona.new(number)
	mood = Mood.new(persona)
	_delay = persona.reaction
	_temper = persona.temper
	_breath = _random.randf_range(0.0, TAU)
	_cheers = _random.randf_range(CHEER_SECONDS.x, CHEER_SECONDS.y)
	var share := _random.randf()
	_joy = &"Fist" if share < FISTS else &"Clap" if share < FISTS + CLAPS else &"Laugh" if share < FISTS + CLAPS + LAUGHS else &"Cheer"
	_gap = _random.randf_range(0.0, IDLE_GAP.y)
	for gesture in _knows:
		mix[gesture] = 0.0


## place and facing: where the person is and the way they look when they look ahead. calm: less movement, for
## players who asked for it.
func tick(dt: float, place: Vector3, facing: Vector3, sight: Sight, calm := false) -> void:
	_clock += dt
	_notice_in_time(place)
	_share(sight)
	mood.tick(dt, effort, heat)
	minds_for = maxf(0.0, minds_for - dt)
	wants = _choose(dt, place, sight, calm)
	if walks and wants not in ON_THE_WAY:
		wants = &""
	var pump := 0.5 + 0.5 * sin(_clock * TAU * PUMPS_PER_SECOND)
	for gesture in mix:
		var goal := 1.0 if gesture == wants else 0.0
		if gesture == &"FistDown" and wants == &"Fist" and not calm:
			goal = pump
		_ease(gesture, goal, LIMB_SECONDS * (0.35 if gesture == &"FistDown" else 1.0), dt)
	look = look.lerp(_gaze(dt, place, facing, sight), 1.0 - exp(-HEAD_RATE * dt))
	# Who is out of breath breathes faster and deeper.
	var puffed := clampf(0.6 * mood.tired + 0.35 * effort + 0.4 * mood.fear, 0.0, 1.0)
	_breath = fmod(_breath + dt * TAU / lerpf(BREATH_SECONDS, 1.4, puffed), TAU * 1000.0)
	var breath := 0.0 if calm else sin(_breath) * lerpf(1.0, 2.2, puffed)
	var lean := 0.0 if calm else sin(_clock * 0.53) + 0.6 * sin(_clock * 0.31 + 2.0)
	var stoop := persona.stoop + 0.07 * mood.tired
	sway[&"Chest"] = Vector3(-0.014 * breath + 0.6 * stoop, 0.0, 0.012 * lean + persona.tilt)
	sway[&"Waist"] = Vector3(0.006 * breath + 0.4 * stoop, 0.010 * lean, 0.014 * lean - 0.5 * persona.tilt)


## 0 to 1 and back: in and out.
func breath() -> float:
	return 0.5 + 0.5 * sin(_breath)


## Something happens. They need a moment before they do anything about it, or they miss it altogether.
## place and facing: of the person, as for tick().
func notice(it: Happening, place: Vector3, facing: Vector3) -> void:
	var kind := it.kind
	var reach := Happening.CARRIES[kind]
	var eyes := place + Vector3.UP * EYES
	var away := eyes.distance_to(it.place)
	if away > reach * persona.hearing:
		return
	var head := facing.rotated(Vector3.UP, look.x)
	var seen := Senses.sees(eyes, head, it.place, it.velocity.length()) * clampf(1.5 - away / reach, 0.0, 1.0)
	var heard := 0.0 if kind in Happening.SILENT else Senses.hears(eyes, it.place, reach, persona.hearing)
	# Who is busy with a phone or a friend takes in less, unless it touches them.
	var busy := 1.0 if errand not in [Errand.Kind.PHONE, Errand.Kind.CHAT] else lerpf(0.45, 1.0, persona.awareness)
	var noticed := 1.0 if kind in [Happening.Kind.BUMP, Happening.Kind.RUSH, Happening.Kind.GUST] else maxf(seen, heard) * persona.awareness * busy
	var strength := noticed * Happening.ALARMS[kind] * recall.news(kind, _clock)
	recall.keep(it, _clock)
	if strength < MINDS * lerpf(1.3, 0.5, persona.curious):
		return
	var after := persona.reaction * lerpf(1.25, 0.7, strength) * (1.0 if busy == 1.0 else 1.4) + _random.randf_range(0.0, 0.12)
	if heard > seen:
		after += away / HEARS_ABOUT
	_notices.append([_clock + after, strength, it])


func _notice_in_time(place: Vector3) -> void:
	for i in range(_notices.size() - 1, -1, -1):
		if _notices[i][0] <= _clock:
			_react(_notices[i][2], _notices[i][1], place)
			_notices.remove_at(i)


func _react(it: Happening, strength: float, place: Vector3) -> void:
	reacted = it
	if it.kind != Happening.Kind.GUST and strength > MINDS:
		minds = it.place
		minds_for = lerpf(0.7, 3.2, clampf(strength + 0.4 * persona.curious, 0.0, 1.0))
	var away := place - it.place
	away.y = 0.0
	if it.velocity.length() > 1.0:
		# Out of the way of something, not along with it.
		var way := Vector3(it.velocity.x, 0.0, it.velocity.z).normalized()
		away -= way * away.dot(way)
	away = away.normalized() if away.length() > 0.05 else Vector3.ZERO
	if it.kind not in [Happening.Kind.GUST, Happening.Kind.AIM, Happening.Kind.SHOUT, Happening.Kind.SIREN] and strength > STARTLES:
		startle += away * strength * lerpf(1.5, 0.7, persona.boldness)
	match it.kind:
		Happening.Kind.BUMP: mood.feel(Mood.Feeling.ANGER, 0.5 * strength)
		Happening.Kind.HORN: mood.feel(Mood.Feeling.ANGER, 0.2 * strength)
		Happening.Kind.NEAR_MISS, Happening.Kind.RUSH, Happening.Kind.BRAKE, Happening.Kind.THUD:
			if strength > FRIGHTENS:
				mood.feel(Mood.Feeling.FEAR, strength)
		Happening.Kind.SHOUT:
			if mood.anger < 0.4:
				mood.feel(Mood.Feeling.JOY, 0.3 * strength)


## A hit or an escape is felt once, when they have understood it.
func _share(sight: Sight) -> void:
	var hit := sight.since_hit > _delay and sight.since_hit < _delay + CHEER_SECONDS.y
	if hit and not _shared_hit:
		mood.feel(Mood.Feeling.JOY, 0.9)
	_shared_hit = hit
	var escaped := sight.since_escape > _delay and sight.since_escape < _delay + SULK_SECONDS
	if escaped and not _shared_escape:
		mood.feel(Mood.Feeling.ANGER, 0.5)
	_shared_escape = escaped


## Starts slowly and arrives slowly, whatever the length of the picture.
func _ease(gesture: StringName, goal: float, seconds: float, dt: float) -> void:
	var rate := 2.0 / seconds
	var x := rate * dt
	var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := mix[gesture] - goal
	var push: float = (_haste.get(gesture, 0.0) + rate * off) * dt
	_haste[gesture] = (_haste.get(gesture, 0.0) - rate * push) * fade
	mix[gesture] = clampf(goal + (off + push) * fade, 0.0, 1.0)


func _choose(dt: float, place: Vector3, sight: Sight, calm: bool) -> StringName:
	if errand == Errand.Kind.SHOP:
		return &""  # the hands are busy
	if sight.since_hit > _delay and sight.since_hit < _delay + _cheers:
		return _first(&"Cheer" if calm else _joy, _first(&"Cheer", &"Fist"))
	if sight.since_escape > _delay and sight.since_escape < _delay + SULK_SECONDS and _temper < 0.6 and mood.joy < 0.5:
		return _first(&"Upset", &"Slump") if _temper < 0.3 else _first(&"Slump")
	if sight.anger >= 1.0 and _temper > 0.15:
		return _first(&"Fist")
	var away := place.distance_to(sight.car)
	if mood.fear > 0.5:
		return &""
	if sight.anger > ANGRY and mood.joy < 0.5 and away < NOTICES and _temper > 1.0 - 0.6 * sight.anger:
		return _first(&"Fist", &"Point")
	if away < FILMS and _temper < 0.6 and &"Film" in _knows:
		return &"Film"
	if away < FILMS * 0.6 and _temper > 0.35 and _temper < 0.6 and &"Point" in _knows:
		return &"Point"
	var busy := away < NOTICES
	if not busy and minds_for <= 0.0:
		if errand == Errand.Kind.PHONE and &"Phone" in _knows:
			return &"Phone"
		if company != Vector3.INF:
			return _talk(dt)
	return _pass_time(dt, busy or minds_for > 0.0 or walks)


## Now and then a story needs the hands.
func _talk(dt: float) -> StringName:
	_idle_left -= dt
	if _idle_left > 0.0:
		return _idle
	_gap -= dt
	if _gap > 0.0:
		return &""
	_gap = _random.randf_range(4.0, 14.0)
	var known := TALKS.filter(func(gesture: StringName) -> bool: return gesture in _knows and (gesture != &"Fist" or mood.anger > 0.3) and (gesture != &"Laugh" or mood.anger < 0.3))
	if known.is_empty():
		return &""
	_idle = known[_random.randi() % known.size()]
	_idle_left = _random.randf_range(1.6, 3.4)
	return _idle


## Nobody looks at a phone or stretches while the convoy is there.
func _pass_time(dt: float, busy: bool) -> StringName:
	_idle_left -= dt
	if _idle_left > 0.0 and not busy:
		return _idle
	_idle_left = 0.0
	_gap -= dt
	if _gap > 0.0 or busy:
		return &""
	_gap = _random.randf_range(IDLE_GAP.x, IDLE_GAP.y) * (0.4 if errand == Errand.Kind.REST else 1.0)
	var known := IDLES.filter(func(gesture: StringName) -> bool: return gesture in _knows)
	if known.is_empty():
		return &""
	_idle = known[_random.randi() % known.size()]
	_idle_left = _random.randf_range(IDLE_SECONDS.x, IDLE_SECONDS.y) * (2.5 if _idle in [&"Phone", &"Rest"] else 1.0)
	if _idle == &"Stretch":
		_idle_left = STRETCH_SECONDS
	return _idle


func _first(gesture: StringName, otherwise := &"") -> StringName:
	return gesture if gesture in _knows else otherwise if otherwise in _knows else &""


## The angles from straight ahead to what they look at.
func _gaze(dt: float, place: Vector3, facing: Vector3, sight: Sight) -> Vector2:
	var target := sight.shoe
	if target == Vector3.INF and place.distance_to(sight.car) < NOTICES:
		target = sight.car
	if minds_for > 0.0 and (sight.shoe == Vector3.INF):
		target = minds
	elif target == Vector3.INF and company != Vector3.INF:
		# Eyes rest on a friend, and wander off now and then.
		if fmod(_clock * 0.21 + persona.reaction * 9.0, 1.0) < 0.75:
			target = company + Vector3.UP * EYES + Vector3(0.0, 0.10 * sin(_clock * 5.0) * float(fmod(_clock, 5.0) < 1.2), 0.0)
	if target != Vector3.INF:
		var way := target - place - Vector3.UP * EYES
		var side := Vector2(facing.x, facing.z).angle_to(Vector2(way.x, way.z))
		# Straight behind them there is nothing to see without turning round.
		return Vector2(clampf(-side, -REACH.x, REACH.x), clampf(atan2(way.y, Vector2(way.x, way.z).length()), -REACH.y, REACH.y))
	if wants == &"Phone":
		return phone_look
	if wants == &"Wipe":
		return Vector2.ZERO
	_glance_left -= dt
	if _glance_left <= 0.0:
		_glance_left = _random.randf_range(GLANCE_SECONDS.x, GLANCE_SECONDS.y)
		_glance = Vector2(_random.randfn(0.0, 0.45), _random.randf_range(-0.22, 0.08)).clamp(-REACH, REACH)
	return _glance
