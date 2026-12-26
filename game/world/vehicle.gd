class_name Vehicle
extends Node3D
## The model of one ThrowRound.Mover. The round decides where it is, this only shows it.

const MODELS := {
	ThrowRound.MoverKind.TARGET: preload("res://models/Car_Target.glb"),
	ThrowRound.MoverKind.CONVOY: preload("res://models/Car_Convoy.glb"),
	ThrowRound.MoverKind.ESCORT: preload("res://models/Escort.glb"),
}
const DUST := preload("res://world/dust.tscn")
const GLOW := preload("res://world/glow.tres")
const WHEEL_RADIUS := 0.335
const DUCK_DEPTH := 0.62
const UMBRELLA_LEAN := deg_to_rad(50.0)
const UMBRELLA_CLOSED := 0.02
## Outriders on the lane behind the official's car. Scenery only: the rules never see them.
const OUTRIDERS: Array[float] = [5.0, -4.6]
const OUTRIDER_LANE := 2.3
## Seconds for one flash on the left and one on the right. Three flashes a second is the safe limit.
const STROBE_SECONDS := 0.7
const STROBE_COLORS: Array[Color] = [Color(0.15, 0.4, 1.0), Color(1.0, 0.12, 0.08)]

## The parts that a shoe can knock against.
const HARD_PARTS := {
	ThrowRound.MoverKind.TARGET: ["Body", "Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"],
	ThrowRound.MoverKind.CONVOY: ["Body", "Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"],
}

## The mobile renderer draws eight decals on one mesh at most.
const MOST_PRINTS := 6

static var _shapes: Dictionary[ThrowRound.MoverKind, TriangleMesh] = {}


## The body leans on its springs when a shoe hits it. A shoe of a few hundred grams hardly moves two tonnes,
## so the movement is drawn larger than life; its direction, rhythm and fading are real.
class Springs:
	const EXAGGERATION := 26.0
	const RESISTANCE := 900.0
	## Turns per second, and how much of the swing each second takes away.
	const RATE := TAU * 1.7
	const FADING := 0.28

	## Radians about the length and the width of the car.
	var roll := 0.0
	var pitch := 0.0
	var _roll_speed := 0.0
	var _pitch_speed := 0.0

	## A push at this spot, both in the car's own axes.
	func knock(spot: Vector3, push: Vector3) -> void:
		var twist := (spot - Vector3(0.0, 0.5, 0.0)).cross(push) * EXAGGERATION / RESISTANCE
		_roll_speed += twist.z
		_pitch_speed += twist.x * 0.4

	func tick(dt: float) -> void:
		while dt > 0.0:
			var step := minf(dt, 1.0 / 120.0)
			dt -= step
			_roll_speed -= (RATE * RATE * roll + 2.0 * FADING * RATE * _roll_speed) * step
			_pitch_speed -= (RATE * RATE * pitch + 2.0 * FADING * RATE * _pitch_speed) * step
			roll += _roll_speed * step
			pitch += _pitch_speed * step


var springs := Springs.new()
var kind: ThrowRound.MoverKind
## +1 drives to the right, -1 to the left.
var direction: int
## What a shoe bounces off, or nothing for a rider.
var solid: ShoeTumble.Solid

var _model: Node3D
var _wheels: Array[Node]
var _last_x: float
var _prints: Array[Decal] = []
var _official: WavingOfficial
var _passenger: Node3D
var _seat_height: float
var _umbrella: Node3D
## Left and right lights in turn.
var _strobes: Array[MeshInstance3D] = []
## Throws the colour of the strobes on the road and on whatever is near.
var _flicker: OmniLight3D
var _open := UMBRELLA_CLOSED
var _dust: CPUParticles3D


func _init(mover: ThrowRound.Mover, guarded: bool) -> void:
	_model = MODELS[mover.kind].instantiate()
	add_child(_model)
	_dust = DUST.instantiate()
	add_child(_dust)
	rotation.y = PI / 2.0 * mover.direction
	kind = mover.kind
	direction = mover.direction
	_last_x = mover.x
	if HARD_PARTS.has(kind):
		solid = ShoeTumble.Solid.new(shape(kind))
		solid.owner = self
	_wheels = find_children("Wheel_*", "", true, false)
	if mover.kind == ThrowRound.MoverKind.CONVOY:
		_add_strobes(self, 0.55, 1.52, 0.1)
		_flicker = OmniLight3D.new()
		_flicker.position = Vector3(0.0, 1.9, 0.1)
		_flicker.omni_range = 7.0
		_flicker.light_specular = 1.5
		add_child(_flicker)
	if mover.kind == ThrowRound.MoverKind.ESCORT:
		_add_strobes(self, 0.21, 1.06, 0.85)
	if mover.kind != ThrowRound.MoverKind.TARGET:
		return
	_official = WavingOfficial.new(self)
	_passenger = find_child("Passenger", true, false)
	_seat_height = _passenger.position.y
	_umbrella = find_child("Umbrella", true, false)
	if not guarded:
		return
	for ahead in OUTRIDERS:
		var rider: Node3D = MODELS[ThrowRound.MoverKind.ESCORT].instantiate()
		# Local axes: +Z is the driving direction, and the far side is left or right of it.
		rider.position = Vector3(OUTRIDER_LANE * mover.direction, 0.0, ahead)
		add_child(rider)
		_add_strobes(rider, 0.21, 1.06, 0.85)
		_wheels.append_array(rider.find_children("Wheel_*", "", true, false))


## The triangles of a vehicle that a shoe bounces off, in the vehicle's own axes.
static func shape(kind: ThrowRound.MoverKind) -> TriangleMesh:
	if not _shapes.has(kind):
		var model: Node3D = MODELS[kind].instantiate()
		var faces := PackedVector3Array()
		for title: String in HARD_PARTS[kind]:
			var part := model.find_child(title, true, false) as MeshInstance3D
			var pose := part.transform
			var above := part.get_parent() as Node3D
			while above != null and above != model:
				pose = above.transform * pose
				above = above.get_parent() as Node3D
			faces.append_array(pose * part.mesh.get_faces())
		model.free()
		var made := TriangleMesh.new()
		made.create_from_faces(faces)
		_shapes[kind] = made
	return _shapes[kind]


## The dusty print of a sole on the paint, at a spot and facing a direction in the vehicle's own axes.
func leave_print(picture: Texture2D, spot: Vector3, normal: Vector3, size: float) -> void:
	var made := Decal.new()
	made.texture_albedo = picture
	made.size = Vector3(0.11, 0.3, 0.27) * size
	made.cull_mask = 1
	made.normal_fade = 0.3
	var across := normal.cross(Vector3.UP.rotated(Vector3.RIGHT, 0.4)).normalized()
	made.transform = Transform3D(Basis(across, normal, across.cross(normal)), spot)
	_model.add_child(made)
	_prints.append(made)
	if _prints.size() > MOST_PRINTS:
		_prints.pop_front().queue_free()


## How bright the left (0) or right (1) light is, 0 to 1.
static func strobe_level(clock: float, side: int, flashing: bool) -> float:
	if not flashing:
		return 0.5
	return maxf(0.12, sin(TAU * clock / STROBE_SECONDS + PI * side))


func _add_strobes(to: Node3D, aside: float, up: float, ahead: float) -> void:
	for side in 2:
		var light := MeshInstance3D.new()
		light.mesh = QuadMesh.new()
		light.material_override = _glow(STROBE_COLORS[side])
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.position = Vector3(aside if side == 0 else -aside, up, ahead)
		to.add_child(light)
		_strobes.append(light)


static func _glow(color: Color) -> StandardMaterial3D:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.disable_fog = true
	# Brighter than white, so only these spots bloom.
	glow.albedo_color = color * 2.2
	glow.albedo_texture = GLOW
	return glow


func follow(mover: ThrowRound.Mover, place: Vector3, clock: float, dt: float, reduced_motion: bool, flashing: bool) -> void:
	position = place
	if solid != null:
		solid.pose = Transform3D(basis, place)
		solid.velocity = Vector3(mover.speed, 0.0, 0.0)
	springs.tick(dt)
	_model.rotation = Vector3(springs.pitch, 0.0, springs.roll)
	for i in _strobes.size():
		_strobes[i].scale = Vector3.ONE * 0.75 * strobe_level(clock, i % 2, flashing and not reduced_motion)
	if _flicker != null:
		var left := strobe_level(clock, 0, flashing and not reduced_motion)
		var right := strobe_level(clock, 1, flashing and not reduced_motion)
		_flicker.light_color = STROBE_COLORS[0] if left >= right else STROBE_COLORS[1]
		_flicker.light_energy = 3.0 * maxf(left, right)
	for wheel: Node3D in _wheels:
		wheel.rotation.x += absf(place.x - _last_x) / WHEEL_RADIUS
	_dust.emitting = not reduced_motion and place.x != _last_x
	_last_x = place.x
	if mover.kind != ThrowRound.MoverKind.TARGET:
		return
	_official.pose(clock + mover.id, reduced_motion)
	var height := _seat_height - (DUCK_DEPTH if mover.ducking > 0.0 else 0.0)
	_passenger.position.y = lerpf(_passenger.position.y, height, 1.0 - exp(-14.0 * dt))
	_open = move_toward(_open, 1.0 if mover.umbrella_open else UMBRELLA_CLOSED, dt * 6.0)
	# Leans towards the player, where the rules let it stop the shoe.
	_umbrella.global_basis = (Basis(Vector3.RIGHT, UMBRELLA_LEAN) * global_basis).scaled_local(Vector3.ONE * _open)
