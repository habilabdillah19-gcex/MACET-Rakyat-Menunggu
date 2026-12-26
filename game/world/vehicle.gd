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

var _wheels: Array[Node]
var _last_x: float
var _official: WavingOfficial
var _passenger: Node3D
var _seat_height: float
var _umbrella: Node3D
## Left and right lights in turn.
var _strobes: Array[MeshInstance3D] = []
var _open := UMBRELLA_CLOSED
var _dust: CPUParticles3D


func _init(mover: ThrowRound.Mover, guarded: bool) -> void:
	add_child(MODELS[mover.kind].instantiate())
	_dust = DUST.instantiate()
	add_child(_dust)
	rotation.y = PI / 2.0 * mover.direction
	_last_x = mover.x
	_wheels = find_children("Wheel_*", "", true, false)
	if mover.kind == ThrowRound.MoverKind.CONVOY:
		_add_strobes(self, 0.55, 1.52, 0.1)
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
	glow.albedo_color = color
	glow.albedo_texture = GLOW
	return glow


func follow(mover: ThrowRound.Mover, place: Vector3, clock: float, dt: float, reduced_motion: bool, flashing: bool) -> void:
	position = place
	for i in _strobes.size():
		_strobes[i].scale = Vector3.ONE * 0.75 * strobe_level(clock, i % 2, flashing and not reduced_motion)
	for wheel: Node3D in _wheels:
		wheel.rotation.x += absf(mover.x - _last_x) / WHEEL_RADIUS
	_dust.emitting = not reduced_motion and mover.x != _last_x
	_last_x = mover.x
	if mover.kind != ThrowRound.MoverKind.TARGET:
		return
	_official.pose(clock + mover.id, reduced_motion)
	var height := _seat_height - (DUCK_DEPTH if mover.ducking > 0.0 else 0.0)
	_passenger.position.y = lerpf(_passenger.position.y, height, 1.0 - exp(-14.0 * dt))
	_open = move_toward(_open, 1.0 if mover.umbrella_open else UMBRELLA_CLOSED, dt * 6.0)
	# Leans towards the player, where the rules let it stop the shoe.
	_umbrella.global_basis = (Basis(Vector3.RIGHT, UMBRELLA_LEAN) * global_basis).scaled_local(Vector3.ONE * _open)
