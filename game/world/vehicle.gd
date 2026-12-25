class_name Vehicle
extends Node3D
## The model of one ThrowRound.Mover. The round decides where it is, this only shows it.

const MODELS := {
	ThrowRound.MoverKind.TARGET: preload("res://models/Car_Target.glb"),
	ThrowRound.MoverKind.CONVOY: preload("res://models/Car_Convoy.glb"),
	ThrowRound.MoverKind.ESCORT: preload("res://models/Escort.glb"),
}
const WHEEL_RADIUS := 0.375
const DUCK_DEPTH := 0.62
const UMBRELLA_LEAN := deg_to_rad(50.0)
const UMBRELLA_CLOSED := 0.02
## Outriders on the lane behind the official's car. Scenery only: the rules never see them.
const OUTRIDERS: Array[float] = [5.0, -4.6]
const OUTRIDER_LANE := 2.3

var _wheels: Array[Node]
var _last_x: float
var _official: WavingOfficial
var _passenger: Node3D
var _seat_height: float
var _umbrella: Node3D
var _open := UMBRELLA_CLOSED


func _init(mover: ThrowRound.Mover, guarded: bool) -> void:
	add_child(MODELS[mover.kind].instantiate())
	rotation.y = PI / 2.0 * mover.direction
	_last_x = mover.x
	_wheels = find_children("Wheel_*", "", true, false)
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


func follow(mover: ThrowRound.Mover, place: Vector3, clock: float, dt: float, reduced_motion: bool) -> void:
	position = place
	for wheel: Node3D in _wheels:
		wheel.rotation.x += absf(mover.x - _last_x) / WHEEL_RADIUS
	_last_x = mover.x
	if mover.kind != ThrowRound.MoverKind.TARGET:
		return
	_official.pose(clock + mover.id, reduced_motion)
	var height := _seat_height - (DUCK_DEPTH if mover.ducking > 0.0 else 0.0)
	_passenger.position.y = lerpf(_passenger.position.y, height, 1.0 - exp(-14.0 * dt))
	_open = move_toward(_open, 1.0 if mover.umbrella_open else UMBRELLA_CLOSED, dt * 6.0)
	# Leans towards the player, where the rules let it stop the shoe.
	_umbrella.global_basis = (Basis(Vector3.RIGHT, UMBRELLA_LEAN) * global_basis).scaled_local(Vector3.ONE * _open)
