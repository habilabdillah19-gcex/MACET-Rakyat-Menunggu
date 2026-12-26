class_name Hawkers
extends Node3D
## Draws the two hawkers of a round, one with snacks and one with drinks.

const MODELS: Array[PackedScene] = [preload("res://models/Hawker_A.glb"), preload("res://models/Hawker_B.glb")]
## They are not drawn when they would fill the picture.
const TOO_CLOSE := 2.2


func _init() -> void:
	name = "Hawkers"
	for model in MODELS:
		add_child(Hawker.new(model))


func follow(walks: Array[HawkerWalk], calm: bool, pace: float) -> void:
	var camera := get_viewport().get_camera_3d()
	for i in walks.size():
		var hawker: Hawker = get_child(i)
		hawker.follow(walks[i], calm, pace)
		hawker.visible = camera == null or Vector2(camera.global_position.x - hawker.global_position.x, camera.global_position.z - hawker.global_position.z).length() > TOO_CLOSE
