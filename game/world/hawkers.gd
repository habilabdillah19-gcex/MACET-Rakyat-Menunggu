class_name Hawkers
extends Node3D
## Two hawkers in the queue, one with snacks and one with drinks. Scenery only: the rules never see
## them, and their routes stay clear of the middle, where the shoe flies.

const MODELS: Array[PackedScene] = [preload("res://models/Hawker_A.glb"), preload("res://models/Hawker_B.glb")]
## x and metres from the lane: between the rows of scooters and along the front of the queue.
const ROUTES: Array[PackedVector2Array] = [
	[Vector2(-1.1, 5.1), Vector2(-2.55, 5.5), Vector2(-2.55, 10.5), Vector2(-2.6, 16.0)],
	[Vector2(1.1, 5.1), Vector2(2.75, 5.5), Vector2(2.8, 10.8), Vector2(2.8, 16.5)],
]
## They keep this far ahead of the player, where they can be seen, but never further than the front of
## the queue. They are not drawn when they would fill the picture.
const AHEAD := 9.3
const FRONT := 5.8
const TOO_CLOSE := 2.2


func _init() -> void:
	name = "Hawkers"
	for i in MODELS.size():
		add_child(Hawker.new(MODELS[i], ROUTES[i], i + 1))


func tick(dt: float, distance: float, calm: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	for hawker: Hawker in get_children():
		var last := maxf(FRONT, distance - AHEAD)
		hawker.position.z = minf(hawker.position.z, last)
		hawker.tick(dt, last, calm)
		hawker.visible = camera == null or Vector2(camera.global_position.x - hawker.global_position.x, camera.global_position.z - hawker.global_position.z).length() > TOO_CLOSE
