class_name Hawker
extends Node3D
## Someone who sells to the queue, drawn where HawkerWalk has them. Their way belongs to the rules. What they look at,
## how they keep their balance and what frightens them for a moment is their own.

## The start they get when a shoe lands on their goods.
const HOP := 0.16
const HOP_SECONDS := 0.5
## Height of the pole in the model. It slides down to where the round has its top.
const POLE_HEIGHT := 2.6
const LEAN := deg_to_rad(-6.0)
const OFFER_RATE := 2.2
## Radians that they lean into a start, and against a stop, for each metre per second in a second.
const LEANS := 0.035
## Metres per second in the street that a shoe on the tray, and one close by, give the upper body.
const HIT := 0.55
const FLINCH := 0.30
## Metres that a push moves the hips for every radian of the upper body. The feet follow with a step.
const STAGGER := 0.35
const STAGGER_RATE := 9.0
## The hand of the seller waits a little on its side of the goods.
const APART := 0.05
const DUCKS_PER_SECOND := 4.5
const GOODS := [Color(0.75, 0.08, 0.05), Color(0.9, 0.6, 0.05), Color(0.1, 0.4, 0.75), Color(0.85, 0.85, 0.8), Color(0.1, 0.5, 0.2)]

var mind: Onlooker
var balance := Balance.new()
var legs: Legs

var _puppet: Puppet
var _model: Node3D
var _pole: Node3D
var _goods: Node3D
var _goods_rest: Vector3
var _hand_rest: Vector3
var _spill := CPUParticles3D.new()
var _hits := 0.0
var _offer := 0.0
var _clock := 0.0
var _scares := 1e6
var _sales := 0
var _lean := Vector2.ZERO
var _off := Vector2.ZERO
var _reach := 0.0
var _offered := false
var _was_standing := true
var _duck := 0.0
var _sight := Onlooker.Sight.new()


func _init(model: PackedScene, number := 0) -> void:
	_model = model.instantiate()
	add_child(_model)
	_puppet = Puppet.new(_model, number)
	legs = Legs.new(_puppet)
	mind = Onlooker.new(_puppet.gestures(), HawkerWalk.PEOPLE[number])
	_goods = find_child("Goods", true, false)
	_goods_rest = _goods.position
	_hand_rest = _puppet.place(&"HandL")
	_pole = find_child("Pole", true, false)
	_make_spill()


## pace is the speed of time in the picture.
func follow(walk: HawkerWalk, calm: bool, pace: float, sight: Onlooker.Sight = null) -> void:
	_spill.speed_scale = pace
	position = Vector3(walk.place.x, 0.0, walk.place.y)
	rotation.y = walk.heading
	_pole.visible = walk.has_pole
	_pole.position.y = walk.height - POLE_HEIGHT
	var walking := smoothstep(0.06, 0.55, walk.speed)
	if walking > 0.0 and _was_standing:
		_puppet.match_start(walk.walked)
	_was_standing = walking <= 0.0
	_puppet.walk(walk.walked, walking)
	_puppet.calm = calm
	var mix: Dictionary[StringName, float] = {}
	var seconds := _seconds(walk)
	# While they stand they hold their goods out, first to one side and then to the other.
	var before := _offer
	_offer = move_toward(_offer, walk.offering() * (1.0 - walk.stride), OFFER_RATE * seconds)
	_offered = _offer > 0.0 and before <= 0.0
	_puppet.wait(seconds)
	_feel(walk, seconds, calm, sight if sight != null else _sight)
	var fright := 0.0 if calm else clampf(1.0 - walk.since_hit / HawkerWalk.AMAZED_SECONDS, 0.0, 1.0)
	mix[&"Offer"] = smoothstep(0.0, 1.0, _offer)
	_duck = move_toward(_duck, maxf(smoothstep(0.0, 0.5, fright), 0.7 * smoothstep(0.35, 0.8, mind.mood.fear)), DUCKS_PER_SECOND * seconds)
	mix[&"Duck"] = smoothstep(0.0, 1.0, _duck)
	var phase := walk.walked / _puppet.step_metres * TAU
	var swing := walking * (0.4 if calm else 1.0)
	var sway := mind.sway
	sway[&"Waist"] += Vector3(_lean.y * 0.6, 0.0, -_lean.x * 0.6)
	sway[&"Chest"] += Vector3(_lean.y * 0.4, 0.0, -_lean.x * 0.4 + 0.02 * swing * sin(phase))
	sway[&"Neck"] = Vector3(-_lean.y * 0.5, 0.0, _lean.x * 0.5)
	_puppet.steady = 0.0 if calm else seconds
	_puppet.pose(mix, mind.look, sway, seconds)
	var aside := Vector2(cos(walk.heading), -sin(walk.heading)) * _off.x + Vector2(sin(walk.heading), cos(walk.heading)) * _off.y
	_model.global_position = Vector3(walk.place.x + aside.x, _model.global_position.y, walk.place.y + aside.y)
	legs.plant(seconds, walk.length() if walk.speed > 0.05 else 1.0, 0.0, walking, walk.heading, func(_at: Vector2) -> float: return _model.global_position.y)
	_hand_over(walk, seconds)
	# The tray lies on the left hand and goes where it goes, and tips a little on it at every step.
	var held := _puppet.place(&"HandL")
	var tip := Basis.from_euler(Vector3(0.010 * cos(phase * 2.0 - 0.9), 0.0, 0.012 * sin(phase - 0.6)) * swing)
	_goods.transform = Transform3D(tip, held + tip * (_goods_rest - _hand_rest))
	if walk.since_hit < minf(_hits, HawkerWalk.UPSET_SECONDS):
		_spill.restart()
	_hits = walk.since_hit
	var start := 0.0 if calm else maxf(0.0, 1.0 - walk.since_hit / HOP_SECONDS)
	_model.position.y = HOP * sin(PI * (1.0 - start)) if start > 0.0 else 0.0
	_model.rotation.x = LEAN * sin(PI * minf(1.0, walk.since_hit / HawkerWalk.AMAZED_SECONDS)) if not calm else 0.0


## Eyes, ears, fright and balance.
func _feel(walk: HawkerWalk, seconds: float, calm: bool, sight: Onlooker.Sight) -> void:
	var ahead := Vector3(sin(walk.heading), 0.0, cos(walk.heading))
	if walk.since_hit < minf(_hits, HawkerWalk.UPSET_SECONDS):
		balance.push(_into(Vector3(0.0, 0.0, HIT), walk.heading) * Citizen.PUSH)
		mind.mood.feel(Mood.Feeling.ANGER, 0.8)
	if walk.since_scare < minf(_scares, HawkerWalk.UPSET_SECONDS):
		# It came from the player, at the height of the head.
		mind.notice(Happening.make(Happening.Kind.NEAR_MISS, position + Vector3(-signf(walk.place.x) * 0.5, 1.5, 0.3), Vector3(0.0, 0.0, -9.0)), position, ahead)
	_scares = walk.since_scare
	if walk.sales > _sales:
		mind.mood.feel(Mood.Feeling.JOY, 0.6)
	_sales = walk.sales
	mind.mood.tired = walk.mood.tired
	mind.effort = minf(walk.speed / HawkerWalk.SPEED, 1.6)
	mind.walks = walk.speed > 0.3
	mind.errand = Errand.Kind.SHOP if walk.customer >= 0 else Errand.Kind.REST if walk.resting else Errand.Kind.WATCH
	mind.company = Vector3.INF
	if walk.customer >= 0:
		var rider := HawkerWalk.QUEUE[walk.customer]
		mind.company = Vector3(rider.x, -0.1, rider.y)
	mind.tick(seconds, position, ahead, sight, calm)
	if mind.startle != Vector3.ZERO:
		balance.push(_into(mind.startle.limit_length(1.0) * FLINCH, walk.heading) * Citizen.PUSH)
		mind.startle = Vector3.ZERO
	balance.tick(seconds)
	var into := Vector2(-walk.turning * walk.speed * 0.06, clampf(walk.pull * LEANS, -0.09, 0.09))
	_lean = Vector2.ZERO if calm else balance.lean + into
	_off = Vector2.ZERO if calm else _off.lerp(balance.lean * STAGGER, 1.0 - exp(-STAGGER_RATE * seconds))


## From the street to the body: x is the side of a growing heading, y is ahead.
func _into(way: Vector3, heading: float) -> Vector2:
	var flat := Vector2(way.x, way.z)
	return Vector2(flat.dot(Vector2(cos(heading), -sin(heading))), flat.dot(Vector2(sin(heading), cos(heading))))


## The goods go from hand to hand over the handlebar.
func _hand_over(walk: HawkerWalk, seconds: float) -> void:
	var at := walk.deal()
	var wants := at > Seat.DEAL_TIMES[1] and at < Seat.DEAL_TIMES[3] and mind.mood.fear < 0.5
	_reach = move_toward(_reach, 1.0 if wants else 0.0, 2.0 * seconds)
	if _reach <= 0.0 or not walk.serving():
		return
	var back := _puppet.skeleton().global_transform.affine_inverse()
	var goal := back * walk.counter()
	goal -= Vector3(goal.x, 0.0, goal.z).normalized() * APART
	var turn := _puppet.skeleton().get_bone_global_pose(_puppet.bone_index(&"HandR")).basis.get_rotation_quaternion()
	Limb.reach(_puppet, Limb.ARM, "R", goal, turn, smoothstep(0.0, 1.0, _reach), Vector3(-0.35, -0.45, -0.2))


## The arm with the goods went up in this picture.
func offered() -> bool:
	return _offered


## Where the hand with the goods is, and an ankle (0 left, 1 right), in the street.
func hand() -> Vector3:
	return _puppet.skeleton().global_transform * _puppet.place(&"HandR")


func ankle(side: int) -> Vector3:
	return _puppet.skeleton().global_transform * _puppet.place([&"FootL", &"FootR"][side])


## Street seconds since the last picture.
func _seconds(walk: HawkerWalk) -> float:
	var passed := maxf(0.0, walk.clock() - _clock)
	_clock = walk.clock()
	return minf(passed, 0.1)


## Little bags that fly off the tray.
func _make_spill() -> void:
	var bag := BoxMesh.new()
	bag.size = Vector3(0.07, 0.10, 0.025)
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.roughness = 0.35
	bag.material = paper
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = range(GOODS.size()).map(func(i: int) -> float: return i / float(GOODS.size()))
	colors.colors = GOODS
	_spill.mesh = bag
	_spill.color_initial_ramp = colors
	_spill.emitting = false
	_spill.one_shot = true
	_spill.explosiveness = 0.95
	_spill.amount = 16
	_spill.lifetime = 1.1
	_spill.local_coords = false
	_spill.position = Vector3(0.0, 1.1, 0.4)
	_spill.direction = Vector3.UP
	_spill.spread = 38.0
	_spill.initial_velocity_min = 2.0
	_spill.initial_velocity_max = 3.8
	_spill.gravity = Vector3(0.0, -9.8, 0.0)
	_spill.angular_velocity_min = -500.0
	_spill.angular_velocity_max = 500.0
	_spill.particle_flag_rotate_y = true
	add_child(_spill)
