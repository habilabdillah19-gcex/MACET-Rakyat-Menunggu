class_name Hawker
extends Node3D
## Someone who sells to the queue, drawn where HawkerWalk has them.

## The start they get when a shoe lands on their goods.
const HOP := 0.16
const HOP_SECONDS := 0.5
## Height of the pole in the model. It slides down to where the round has its top.
const POLE_HEIGHT := 2.6
const LEAN := deg_to_rad(-6.0)
const OFFER_RATE := 2.2
const GOODS := [Color(0.75, 0.08, 0.05), Color(0.9, 0.6, 0.05), Color(0.1, 0.4, 0.75), Color(0.85, 0.85, 0.8), Color(0.1, 0.5, 0.2)]

var _puppet: Puppet
var _legs: Legs
var _model: Node3D
var _pole: Node3D
var _goods: Node3D
var _goods_rest: Vector3
var _hand_rest: Vector3
var _spill := CPUParticles3D.new()
var _hits := 0.0
var _offer := 0.0
var _clock := 0.0


func _init(model: PackedScene) -> void:
	_model = model.instantiate()
	add_child(_model)
	_puppet = Puppet.new(_model)
	_legs = Legs.new(_puppet)
	_goods = find_child("Goods", true, false)
	_goods_rest = _goods.position
	_hand_rest = _puppet.place(&"HandL")
	_pole = find_child("Pole", true, false)
	_make_spill()


## pace is the speed of time in the picture.
func follow(walk: HawkerWalk, calm: bool, pace: float) -> void:
	_spill.speed_scale = pace
	position = Vector3(walk.place.x, 0.0, walk.place.y)
	rotation.y = walk.heading
	_pole.visible = walk.has_pole
	_pole.position.y = walk.height - POLE_HEIGHT
	_puppet.walk(walk.walked, walk.stride)
	var mix: Dictionary[StringName, float] = {}
	var seconds := _seconds(walk)
	# While they stand they hold their goods out, first to one side and then to the other.
	_offer = move_toward(_offer, walk.offering() * (1.0 - walk.stride), OFFER_RATE * seconds)
	_puppet.wait(seconds)
	var fright := 0.0 if calm else clampf(1.0 - walk.since_hit / HawkerWalk.AMAZED_SECONDS, 0.0, 1.0)
	mix[&"Offer"] = smoothstep(0.0, 1.0, _offer)
	mix[&"Duck"] = smoothstep(0.0, 0.5, fright)
	var phase := walk.walked / _puppet.step_metres * TAU
	var swing := walk.stride * (0.4 if calm else 1.0)
	_puppet.pose(mix, Vector2(walk.glance(), 0.0), {&"Chest": Vector3(0.0, 0.0, 0.02 * swing * sin(phase))})
	_legs.plant(seconds, 1.0, 0.0, walk.stride, walk.heading, func(_at: Vector2) -> float: return _model.global_position.y)
	# The tray lies on the left hand and goes where it goes, and tips a little on it at every step.
	var held := _puppet.place(&"HandL")
	var tip := Basis.from_euler(Vector3(0.010 * cos(phase * 2.0 - 0.9), 0.0, 0.012 * sin(phase - 0.6)) * swing)
	_goods.transform = Transform3D(tip, held + tip * (_goods_rest - _hand_rest))
	if walk.since_hit < _hits:
		_spill.restart()
	_hits = walk.since_hit
	var start := 0.0 if calm else maxf(0.0, 1.0 - walk.since_hit / HOP_SECONDS)
	_model.position.y = HOP * sin(PI * (1.0 - start)) if start > 0.0 else 0.0
	_model.rotation.x = LEAN * sin(PI * minf(1.0, walk.since_hit / HawkerWalk.AMAZED_SECONDS)) if not calm else 0.0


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
