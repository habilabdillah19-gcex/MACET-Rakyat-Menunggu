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
## How much a strobe lights the road and its surroundings. More would look like neon under the car.
const STROBE_SPILL := 1.1
## Blue belongs to the police in Indonesia (UU 22/2009, article 59). Red is for others.
const STROBE_COLOR := Color(0.08, 0.27, 1.0)
## A burst of short pulses on one side, then on the other, as LED strobes do.
const STROBE_PULSES := 3
const PULSE_SECONDS := 0.05
const PULSE_EVERY := 0.095
## A lamp between two pulses.
const STROBE_REST := 0.12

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
	## Radians for every metre per second squared.
	const DIVE := 0.0024

	## How much of the movement is shown, 0 to 1.
	var strength := 1.0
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

	## The wheels pull or brake, in metres per second squared. The body squats or dives.
	func lean(acceleration: float, dt: float) -> void:
		_pitch_speed -= acceleration * DIVE * RATE * RATE * dt

	func tick(dt: float) -> void:
		while dt > 0.0:
			var step := minf(dt, 1.0 / 120.0)
			dt -= step
			_roll_speed -= (RATE * RATE * roll + 2.0 * FADING * RATE * _roll_speed) * step
			_pitch_speed -= (RATE * RATE * pitch + 2.0 * FADING * RATE * _pitch_speed) * step
			roll += _roll_speed * step
			pitch += _pitch_speed * step


## Rubber holds about this much of the weight.
const GRIP := 0.7 * 9.81
const FULL_SKID := 6.0
const LAMP_SURFACES: Array[String] = ["Tail lamp", "Tail glow"]
## How much brighter the lamps are on the brake.
const BRAKE_LIGHT := 2.6

var springs := Springs.new()
var number: int
var motor: Motor
## Metres per second to the right, and forwards per second squared.
var speed := 0.0
var acceleration := 0.0
## How far the tyres are beyond their grip, 0 to 1.
var skid := 0.0
var kind: ThrowRound.MoverKind
## +1 drives to the right, -1 to the left.
var direction: int
## What a shoe bounces off, or nothing for a rider.
var solid: ShoeTumble.Solid

var _model: Node3D
var _wheels: Array[Node]
## Middle of the back wheels, in its own axes.
var _back_hubs: Array[Vector3] = []
var _last_x: float
var _prints: Array[Decal] = []
var _dust_speed: float
var _lamps: Array[StandardMaterial3D] = []
var _lamp_power: Array[float] = []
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
	number = mover.id
	motor = Motor.bike() if kind == ThrowRound.MoverKind.ESCORT else Motor.car()
	speed = mover.speed
	_dust_speed = _dust.initial_velocity_max
	_find_lamps()
	direction = mover.direction
	_last_x = mover.x
	if HARD_PARTS.has(kind):
		solid = ShoeTumble.Solid.new(shape(kind))
		solid.owner = self
	_wheels = find_children("Wheel_*", "", true, false)
	for wheel: Node3D in find_children("Wheel_R*", "", true, false):
		_back_hubs.append(wheel.position)
	if mover.kind == ThrowRound.MoverKind.CONVOY:
		_add_strobes(self, 0.55, 1.52, 0.1)
		_flicker = OmniLight3D.new()
		_flicker.position = Vector3(0.0, 1.9, 0.1)
		_flicker.omni_range = 7.0
		_flicker.light_specular = 1.5
		_flicker.light_color = STROBE_COLOR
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


## What it is made of at a spot in its own axes.
func stuff_at(spot: Vector3) -> Knock.Stuff:
	for wheel: Node3D in _wheels:
		var hub := wheel.position + Vector3.ZERO
		if wheel.get_parent() == _model and absf(spot.x) > 0.6 and Vector2(spot.y - hub.y, spot.z - hub.z).length() < WHEEL_RADIUS + 0.02:
			return Knock.Stuff.RUBBER
	# The windows go all round, between the belt line and the roof.
	var window := Vector2(1.16, 1.78) if kind == ThrowRound.MoverKind.TARGET else Vector2(0.98, 1.36)
	return Knock.Stuff.GLASS if spot.y > window.x and spot.y < window.y else Knock.Stuff.PAINT


## Where the back tyres touch the road: two of a car, one of a motorbike.
func tyres() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for hub in _back_hubs:
		spots.append(position + basis * Vector3(hub.x, 0.05, hub.z))
	return spots


## Dust behind the wheels: with the speed, the dryness of the road and how near it is. pace is the speed of time.
func raise_dust(share: float, wind: Vector3, pace := 1.0) -> void:
	_dust.speed_scale = pace
	var rush := clampf(absf(speed) / 9.0, 0.0, 1.5)
	_dust.emitting = share * rush > 0.06
	_dust.initial_velocity_max = _dust_speed * (0.4 + 1.2 * rush)
	_dust.color.a = clampf(share * rush, 0.0, 1.0)
	_dust.gravity = basis.inverse() * wind + Vector3(0.0, 0.2, 0.0)


## Speed and acceleration, and what they do to engine, springs, tyres and lamps.
func _feel(now: float, dt: float) -> void:
	if dt <= 0.0:
		return
	var forwards := (now - speed) * direction / dt
	speed = now
	acceleration = lerpf(acceleration, clampf(forwards, -25.0, 25.0), 1.0 - exp(-14.0 * dt))
	motor.tick(dt, absf(speed), acceleration)
	springs.lean(acceleration, dt)
	skid = clampf((-acceleration - GRIP) / FULL_SKID, 0.0, 1.0) if absf(speed) > 0.8 else 0.0
	var brake := smoothstep(0.8, 3.0, -acceleration)
	for i in _lamps.size():
		_lamps[i].emission_energy_multiplier = _lamp_power[i] * lerpf(1.0, BRAKE_LIGHT, brake)


## Every vehicle brakes on its own, so it needs its own lamps.
func _find_lamps() -> void:
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(i) as StandardMaterial3D
			if material == null or material.resource_path.get_file().get_basename() not in LAMP_SURFACES:
				continue
			var own: StandardMaterial3D = material.duplicate()
			part.set_surface_override_material(i, own)
			_lamps.append(own)
			_lamp_power.append(own.emission_energy_multiplier)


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
	var into := fposmod(clock + side * STROBE_SECONDS / 2.0, STROBE_SECONDS)
	return 1.0 if into < STROBE_PULSES * PULSE_EVERY and fmod(into, PULSE_EVERY) < PULSE_SECONDS else STROBE_REST


## How strongly the strobes light the street, 0 to 1. It swells slowly instead of flashing: such a large part
## of the picture must not flash more than three times a second.
static func strobe_spill(clock: float, flashing: bool) -> float:
	return 0.6 + 0.4 * sin(TAU * clock / STROBE_SECONDS) if flashing else 0.5


func _add_strobes(to: Node3D, aside: float, up: float, ahead: float) -> void:
	for side in 2:
		var light := MeshInstance3D.new()
		light.mesh = QuadMesh.new()
		light.material_override = _glow(STROBE_COLOR)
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
	_feel(mover.speed, dt)
	springs.tick(dt)
	_model.rotation = Vector3(springs.pitch, 0.0, springs.roll) * springs.strength
	flashing = flashing and not reduced_motion
	for i in _strobes.size():
		_strobes[i].scale = Vector3.ONE * 0.85 * strobe_level(clock, i % 2, flashing)
	if _flicker != null:
		_flicker.light_energy = STROBE_SPILL * strobe_spill(clock, flashing)
	for wheel: Node3D in _wheels:
		wheel.rotation.x += absf(place.x - _last_x) / wheel.position.y  # its middle is one radius above the road
	_last_x = place.x
	if mover.kind != ThrowRound.MoverKind.TARGET:
		return
	var height := _seat_height - (DUCK_DEPTH if mover.ducking > 0.0 else 0.0)
	_passenger.position.y = lerpf(_passenger.position.y, height, 1.0 - exp(-14.0 * dt))
	_open = move_toward(_open, 1.0 if mover.umbrella_open else UMBRELLA_CLOSED, dt * 6.0)
	_official.pose(clock + mover.id, reduced_motion, inverse_lerp(UMBRELLA_CLOSED, 1.0, _open))
	# Leans towards the player, where the rules let it stop the shoe.
	_umbrella.global_basis = (Basis(Vector3.RIGHT, UMBRELLA_LEAN) * global_basis).scaled_local(Vector3.ONE * _open)
