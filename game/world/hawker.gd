class_name Hawker
extends Node3D
## Someone who sells to the queue, drawn where HawkerWalk has them. The model holds four moments of
## a step, which are mixed while they walk.

const STEPS := 4
## Metres for a left and a right step.
const STRIDE := 1.08
## The start they get when a shoe lands on their goods.
const HOP := 0.16
const HOP_SECONDS := 0.5
## Height of the pole in the model. It slides down to where the round has its top.
const POLE_HEIGHT := 2.6
const LEAN := deg_to_rad(-13.0)
const GOODS := [Color(0.75, 0.08, 0.05), Color(0.9, 0.6, 0.05), Color(0.1, 0.4, 0.75), Color(0.85, 0.85, 0.8), Color(0.1, 0.5, 0.2)]

var _body: MeshInstance3D
var _model: Node3D
var _pole: Node3D
var _spill := CPUParticles3D.new()
var _hits := 0.0


func _init(model: PackedScene) -> void:
	_model = model.instantiate()
	add_child(_model)
	_body = find_child("Person", true, false)
	_pole = find_child("Pole", true, false)
	_make_spill()


## pace is the speed of time in the picture.
func follow(walk: HawkerWalk, calm: bool, pace: float) -> void:
	_spill.speed_scale = pace
	position = Vector3(walk.place.x, 0.0, walk.place.y)
	rotation.y = walk.heading
	_pole.visible = walk.has_pole
	_pole.position.y = walk.height - POLE_HEIGHT
	var moment := walk.walked / STRIDE * STEPS
	var part := fposmod(moment, 1.0)
	var now := posmod(floori(moment), STEPS)
	for i in STEPS:
		var share := 1.0 - part if i == now else part if i == (now + 1) % STEPS else 0.0
		_body.set_blend_shape_value(i, share * walk.stride)
	if walk.since_hit < _hits:
		_spill.restart()
	_hits = walk.since_hit
	var start := 0.0 if calm else maxf(0.0, 1.0 - walk.since_hit / HOP_SECONDS)
	_model.position.y = HOP * sin(PI * (1.0 - start)) if start > 0.0 else 0.0
	_model.rotation.x = LEAN * sin(PI * minf(1.0, walk.since_hit / HawkerWalk.AMAZED_SECONDS)) if not calm else 0.0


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
