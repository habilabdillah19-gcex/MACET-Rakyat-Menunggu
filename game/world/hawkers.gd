class_name Hawkers
extends Node3D
## Draws the two hawkers of a round, one with snacks and one with drinks.

const MODELS: Array[PackedScene] = [preload("res://models/Hawker_A.glb"), preload("res://models/Hawker_B.glb")]
## They are not drawn when they would fill the picture.
const TOO_CLOSE := 2.2


var _walks: Array[HawkerWalk] = []


func _init() -> void:
	name = "Hawkers"
	for i in MODELS.size():
		add_child(Hawker.new(MODELS[i], i))


func follow(walks: Array[HawkerWalk], calm: bool, pace: float, sight: Onlooker.Sight = null) -> void:
	_walks = walks
	var camera := get_viewport().get_camera_3d()
	for i in walks.size():
		var hawker: Hawker = get_child(i)
		hawker.follow(walks[i], calm, pace, sight)
		hawker.visible = camera == null or Vector2(camera.global_position.x - hawker.global_position.x, camera.global_position.z - hawker.global_position.z).length() > TOO_CLOSE


## Where the rules have them now.
func walks() -> Array[HawkerWalk]:
	return _walks


func minds() -> Array[Onlooker]:
	var out: Array[Onlooker] = []
	for hawker: Hawker in get_children():
		out.append(hawker.mind)
	return out


## Something that they can see or hear. It turns heads and makes them duck, but their way belongs to the rules.
func notice(it: Happening) -> void:
	for hawker: Hawker in get_children():
		hawker.mind.notice(it, hawker.position, hawker.global_basis.z)
