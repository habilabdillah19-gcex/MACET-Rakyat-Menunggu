class_name WavingOfficial
extends RefCounted
## The grand parade wave of the passenger in the open roof: big sweeps of the forearm while the
## official turns from one side of the street to the other, as if the traffic jam were a crowd of fans.

const SWEEP := deg_to_rad(34.0)
const SWEEP_RATE := 5.2
const TURN := deg_to_rad(38.0)
const TURN_RATE := 0.9
const CALM_SHARE := 0.35
## The forearm goes back behind an open umbrella, or the hand would stick through the cloth.
const SHELTERED := deg_to_rad(-85.0)

var _car: Node3D
var _body: Node3D
## Turns at the elbow.
var _arm: Node3D


func _init(car: Node3D) -> void:
	_car = car
	_body = car.find_child("Passenger", true, false)
	_arm = _body.find_child("WaveArm", true, false)


## The official looks towards the waiting queue (+Z) most of the time. `shelter` is how far the umbrella is open.
func pose(clock: float, calm: bool, shelter := 0.0) -> void:
	var size := (CALM_SHARE if calm else 1.0) * (1.0 - 0.8 * shelter)
	var queue := _car.global_basis.inverse() * Vector3.BACK
	_body.rotation.y = atan2(queue.x, queue.z) * 0.6 + TURN * size * sin(clock * TURN_RATE)
	# A slow swell on top of the sweep keeps it from looking like a wiper.
	var swell := 0.75 + 0.25 * sin(clock * 0.8)
	_arm.rotation.x = SHELTERED * shelter
	_arm.rotation.z = SWEEP * size * swell * sin(clock * SWEEP_RATE * (0.5 if calm else 1.0))
