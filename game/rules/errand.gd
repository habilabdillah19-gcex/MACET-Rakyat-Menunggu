class_name Errand
extends RefCounted
## What somebody on the pavement or in the queue is up to, and what they do next. Every plan gets points for what the person is like, how
## they feel and what goes on, and the best one wins. What they have just done gets fewer.

enum Kind { WATCH, STROLL, SHADE, PHONE, CHAT, CROSS, LEAVE, REST, SHOP }

## What people can do who sit on a motorbike in the queue. A hawker who comes to them decides about SHOP.
const SITTING: Array[Kind] = [Kind.WATCH, Kind.PHONE, Kind.CHAT, Kind.REST]

## Seconds that each takes once they are there.
const LASTS: Array[Vector2] = [Vector2(12.0, 40.0), Vector2(1.0, 5.0), Vector2(12.0, 35.0), Vector2(6.0, 18.0), Vector2(10.0, 30.0), Vector2(4.0, 12.0), Vector2(8.0, 25.0), Vector2(8.0, 22.0), Vector2(1.0, 2.0)]
## Points for doing something else than just now, and how much chance decides.
const FRESH := 0.35
const WHIM := 0.35


## What a plan depends on.
class Around:
	## Seconds of the day that this person has been here.
	var here := 0.0
	var heat := 0.5
	## Whether the official can be seen, 0 to 1.
	var convoy := 0.0
	## People within three metres.
	var near_by := 0
	var has_friend := false
	var can_cross := false
	var can_leave := false
	var sits := false


var kind := Kind.WATCH
## Seconds left once they are where they want to be.
var left := 0.0

var _persona: Persona
var _dice := RandomNumberGenerator.new()
var _done := {}


func _init(persona: Persona, number: int) -> void:
	_persona = persona
	_dice.seed = hash(number * 48271 + 5)
	left = _dice.randf_range(0.0, LASTS[Kind.WATCH].y)


func points(what: Kind, mood: Mood, around: Around) -> float:
	var p := _persona
	match what:
		Kind.WATCH: return 0.45 + 0.35 * p.curious + 0.9 * around.convoy + 0.4 * maxf(mood.anger, mood.joy)
		Kind.STROLL: return 0.35 + 0.45 * (1.0 - p.patience) - 0.5 * mood.tired - 0.7 * around.convoy
		Kind.SHADE: return 0.2 + 0.35 * around.heat + 0.9 * mood.tired + 0.3 * (1.0 - p.stamina) - 0.5 * around.convoy
		Kind.PHONE: return 0.3 + 0.4 * (1.0 - p.sociable) - 0.9 * around.convoy - 0.5 * maxf(mood.fear, mood.anger)
		Kind.CHAT: return (0.35 + 0.6 * p.sociable + 0.3 * mood.joy - 0.4 * around.convoy) if around.has_friend else -INF
		Kind.CROSS: return (0.2 + 0.4 * p.boldness + 0.25 * (1.0 - p.patience) - 0.5 * mood.fear) if around.can_cross else -INF
		Kind.LEAVE:
			# The longer they are here the more they want to go home, and a fright helps.
			return (clampf(around.here / 240.0, 0.0, 0.6) + 0.7 * mood.fear + 0.1 - 0.3 * around.convoy + 0.03 * maxi(0, around.near_by - 4)) if around.can_leave else -INF
		Kind.REST: return 0.3 + 0.3 * around.heat + 0.8 * mood.tired + 0.25 * p.patience - 0.7 * around.convoy - 0.5 * maxf(mood.fear, mood.anger)
	return -INF


func next(mood: Mood, around: Around) -> Kind:
	var best := -INF
	var found := Kind.WATCH
	for what: Kind in Kind.values():
		if around.sits and what not in SITTING or not around.sits and what > Kind.LEAVE:
			continue
		var worth: float = points(what, mood, around) - FRESH * _done.get(what, 0.0) + _dice.randf() * WHIM
		if worth > best:
			best = worth
			found = what
	for what: Kind in _done:
		_done[what] *= 0.6
	_done[found] = 1.0
	kind = found
	left = _dice.randf_range(LASTS[kind].x, LASTS[kind].y) * lerpf(0.7, 1.3, _persona.patience)
	return kind
