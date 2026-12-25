class_name StoryStage
extends Node3D
## The story scene: the official's car rolls past the queue. No input, score or HUD.

signal finished

const DURATION := 7.0
const SPEED := 1.6
const NEARNESS := 0.7  # how loud the convoy sounds

var clock := 0.0

var _official: WavingOfficial
var _wheels: Array[Node]

@onready var _car: Node3D = $Car
@onready var _camera: StreetCamera = $Camera


func _ready() -> void:
	(_car.find_child("Umbrella") as Node3D).hide()
	_official = WavingOfficial.new(_car)
	_wheels = _car.find_children("Wheel_*")


func start() -> void:
	clock = 0.0
	_camera.make_current()
	_pose()


func tick(dt: float) -> void:
	clock += dt
	for wheel: Node3D in _wheels:
		wheel.rotation.x += SPEED * dt / Vehicle.WHEEL_RADIUS
	_pose()
	if clock >= DURATION:
		finished.emit()


func _pose() -> void:
	var x := SPEED * (clock - DURATION / 2.0)
	_car.position.x = x
	_official.pose(clock, false)
	_camera.look_at_from_position(Vector3(x * 0.45 + 2.2, 2.0, 6.6), Vector3(x, 1.5, 0.0))
