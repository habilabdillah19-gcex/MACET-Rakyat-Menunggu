class_name ThrowFilm
extends RefCounted
## Films the last throw in three shots: low behind the thrower, then close beside the turning shoe, then from the road
## next to the car. It places the camera and says how fast time runs.

enum Shot { THROW, CHASE, KNOCK }

const LENS: Array[float] = [48.0, 50.0, 46.0]
## Shares of the way at which the next shot begins.
const CHASE_FROM := 0.2
const KNOCK_FROM := 0.74
## Speed of time in each shot, at the knock, and at the end.
const PACE: Array[float] = [0.42, 0.26, 0.24]
const KNOCK_PACE := 0.1
const END_PACE := 0.75
const RAMP_SECONDS := 1.7
## Metres between the camera and the shoe while it follows.
const CHASE_REACH := 1.45
const KNOCK_REACH := 4.3
const SHORT := 2.0
const TURN_LIMIT := 1.8
## How sharply near and far are told apart: where the blur starts, metres until it is full, and how much.
const FOCUS: Array[Vector3] = [Vector3(9.0, 14.0, 0.05), Vector3(2.6, 6.0, 0.11), Vector3(8.0, 10.0, 0.08)]
## How much of its own movement the camera shows as blur.
const SMEAR: Array[float] = [0.6, 1.0, 0.5]

var shot := Shot.THROW
var lens := LENS[0]
var place := Vector3.ZERO
var look := Vector3.FORWARD
var lens_blur := CameraAttributesPractical.new()

var _side := 1.0
var _clock := 0.0
var _landed := -1.0
var _share := 0.0
var _seen := Vector3.ZERO
## Metres in front of the lane where the last shot is taken from.
var _back := KNOCK_REACH


func _init(side: float) -> void:
	_side = side
	lens_blur.dof_blur_far_enabled = true
	_set_shot(Shot.THROW)


func pace() -> float:
	if _landed >= 0.0:
		return lerpf(KNOCK_PACE, END_PACE, smoothstep(0.25, RAMP_SECONDS, _landed))
	if shot == Shot.KNOCK:
		return lerpf(PACE[Shot.KNOCK], KNOCK_PACE, smoothstep(KNOCK_FROM, 0.97, _share))
	return PACE[shot]


func smear() -> float:
	return SMEAR[shot]


## share: how much of the way the shoe has flown. shoe: where it is drawn. start: where the thrower stands.
func tick(dt: float, share: float, flying: bool, shoe: Vector3, start: Vector3) -> void:
	_clock += dt
	_share = maxf(_share, share)
	if not flying and _share > 0.0:
		if _landed < 0.0:
			# A shoe that fell short lies nearer. Afterwards the camera keeps its place, or it would back into the queue.
			_back = maxf(KNOCK_REACH, shoe.z + 2.8 if shoe.z > SHORT else 0.0)
		_landed = maxf(_landed, 0.0) + dt
	var next := Shot.KNOCK if _landed >= 0.0 or _share > KNOCK_FROM else Shot.CHASE if _share > CHASE_FROM else Shot.THROW
	var cut := next != shot or place == Vector3.ZERO
	if cut:
		_set_shot(next)
	match shot:
		Shot.THROW:
			var along := smoothstep(0.0, CHASE_FROM, _share)
			place = start + Vector3(0.95 * _side - 0.25 * along * _side, 1.05 + 0.25 * along, 2.7 - 0.7 * along)
			look = start + Vector3(0.1, 1.75, -6.0)
		Shot.CHASE:
			var along := inverse_lerp(CHASE_FROM, KNOCK_FROM, _share)
			var turn := lerpf(0.1, 0.95, along) * _side
			place = shoe + Vector3(sin(turn), lerpf(0.02, 0.32, along), cos(turn)) * CHASE_REACH
			look = shoe + Vector3(0.0, -0.05, -0.5)
		Shot.KNOCK:
			if cut:
				_seen = Vector3(0.0, 1.35, 1.0)
			# Aims at the spot where it will strike, then goes along with whatever the shoe does.
			var aim := shoe if _landed >= 0.0 else Vector3(0.0, 1.35, 1.0)
			# It lets a shoe go that flies past, or it would turn round to the queue.
			aim.z = minf(aim.z, _back - TURN_LIMIT)
			_seen = _seen.lerp(aim.lerp(Vector3(0.0, 1.0, 0.6), lerpf(0.25, 0.05, smoothstep(0.3, 1.6, _landed))), 1.0 - exp(-4.0 * dt))
			place = Vector3(2.5 * _side, 0.62, _back)
			look = _seen
	# Held in the hand.
	place += Vector3(sin(_clock * 1.9) + 0.4 * sin(_clock * 4.3), sin(_clock * 2.3 + 1.0), 0.0) * 0.012


func _set_shot(next: Shot) -> void:
	shot = next
	lens = LENS[next]
	lens_blur.dof_blur_far_distance = FOCUS[next].x
	lens_blur.dof_blur_far_transition = FOCUS[next].y
	lens_blur.dof_blur_amount = FOCUS[next].z
