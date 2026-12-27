class_name Puppet
extends RefCounted
## Moves the bones of one person. The model brings its gestures along, see blender/realistic/rig.py. Every bone looks
## along the axes of the model, so a turn about Y is a turn to the side for each of them.

## How a look to the side is shared by the body, the neck and the head.
const LOOK_SHARES: Dictionary[StringName, float] = {&"Chest": 0.18, &"Neck": 0.32, &"Head": 0.5}

## Fifty people share nine models, so every list of gestures is read once.
static var _read_before: Dictionary[String, Dictionary] = {}

var _skeleton: Skeleton3D
var _rest: Dictionary[StringName, Vector3] = {}
var _bones: Dictionary[StringName, int] = {}
var _gestures: Dictionary[StringName, Dictionary] = {}
var _still: Dictionary


func _init(model: Node3D) -> void:
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skeleton.get_bone_count():
		var bone := StringName(_skeleton.get_bone_name(i))
		_bones[bone] = i
		_rest[bone] = _skeleton.get_bone_rest(i).origin
	_gestures = _read(model)
	var still: Dictionary[StringName, Quaternion] = {}
	for bone in _bones:
		still[bone] = Quaternion.IDENTITY
	_still = {"turns": still, "move": Vector3.ZERO}


static func _read(model: Node3D) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	var text := ""
	for node: Node in [model] + model.get_children():
		if node.has_meta(&"extras"):
			text = node.get_meta(&"extras").poses
	if text in _read_before:
		return _read_before[text]
	var given: Dictionary = JSON.parse_string(text)
	for gesture: String in given:
		var turns: Dictionary[StringName, Quaternion] = {}
		for bone: String in given[gesture]:
			var q: Array = given[gesture][bone]
			if bone != "move":
				turns[StringName(bone)] = Quaternion(q[0], q[1], q[2], q[3])
		var move: Array = given[gesture].move
		out[StringName(gesture)] = {"turns": turns, "move": Vector3(move[0], move[1], move[2])}
	_read_before[text] = out
	return out


func gestures() -> Array[StringName]:
	return _gestures.keys()


## mix: how much of each gesture, on top of each other in this order. &"" is the pose in which the model was made.
## look: radians to the side and up. sway: extra turn of bones in radians about X, Y and Z.
func pose(mix: Dictionary[StringName, float], look := Vector2.ZERO, sway: Dictionary[StringName, Vector3] = {}, lift := 0.0) -> void:
	var move := Vector3.ZERO
	var shown: Array[StringName] = []
	for gesture in mix:
		if mix[gesture] > 0.002:
			shown.append(gesture)
	for gesture in shown:
		move = move.lerp(_of(gesture).move, mix[gesture])
	for bone in _bones:
		var turn := Quaternion.IDENTITY
		for gesture in shown:
			turn = turn.slerp(_of(gesture).turns[bone], mix[gesture])
		if sway.has(bone):
			turn = Quaternion.from_euler(sway[bone]) * turn
		if LOOK_SHARES.has(bone):
			turn = Quaternion.from_euler(Vector3(-look.y, look.x, 0.0) * LOOK_SHARES[bone]) * turn
		_skeleton.set_bone_pose_rotation(_bones[bone], turn)
	_skeleton.set_bone_pose_position(_bones[&"Hips"], _rest[&"Hips"] + move + Vector3.UP * lift)


func _of(gesture: StringName) -> Dictionary:
	return _still if gesture == &"" else _gestures[gesture]


## Where a bone is now, in the model's own space.
func place(bone: StringName) -> Vector3:
	return _skeleton.get_bone_global_pose(_bones[bone]).origin
