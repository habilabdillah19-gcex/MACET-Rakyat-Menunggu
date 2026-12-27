class_name Puppet
extends RefCounted
## Moves the bones of one person. The model brings its gestures along, see blender/realistic/rig.py. Every bone looks
## along the axes of the model, so a turn about Y is a turn to the side for each of them.

## How a look to the side is shared by the body, the neck and the head.
const LOOK_SHARES: Dictionary[StringName, float] = {&"Chest": 0.18, &"Neck": 0.32, &"Head": 0.5}

## Metres that one step with each foot covers, and the moments of it that the model brings along.
const STEP_METRES := 1.03
const PHASES := 16
## How fast each part of a raised arm follows, per second: the hand comes last, like a whip.
const FOLLOWS: Dictionary[StringName, float] = {&"Shoulder": 22.0, &"UpperArm": 16.0, &"LowerArm": 12.0, &"Twist": 11.0, &"Hand": 9.0,
		&"Thumb": 9.0, &"Fingers": 9.0, &"Tips": 9.0}

## Fifty people share nine models, so every list of gestures is read once.
static var _read_before: Dictionary[String, Dictionary] = {}

var _skeleton: Skeleton3D
var _rest: Dictionary[StringName, Vector3] = {}
var _bones: Dictionary[StringName, int] = {}
var _gestures: Dictionary[StringName, Dictionary] = {}
var _still: Dictionary
var _parents: Dictionary[StringName, StringName] = {}
## The sixteen moments of a step in order, empty for people who only sit.
var _steps: Array[Dictionary] = []
var _step := 0.0
var _stride := 0.0
## What the arms show now, while they follow the pose.
var _shown: Dictionary[StringName, Quaternion] = {}
var _rates: Dictionary[StringName, float] = {}


func _init(model: Node3D) -> void:
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skeleton.get_bone_count():
		var bone := StringName(_skeleton.get_bone_name(i))
		_bones[bone] = i
		_rest[bone] = _skeleton.get_bone_rest(i).origin
		var parent := _skeleton.get_bone_parent(i)
		_parents[bone] = &"" if parent < 0 else StringName(_skeleton.get_bone_name(parent))
		var part := StringName(String(bone).left(-1))
		if FOLLOWS.has(part):
			_rates[bone] = FOLLOWS[part]
	_gestures = _read(model)
	var still: Dictionary[StringName, Quaternion] = {}
	for bone in _bones:
		still[bone] = Quaternion.IDENTITY
	_still = {"turns": still, "move": Vector3.ZERO}
	if _gestures.has(&"Walk_0"):
		for i in PHASES:
			_steps.append(_gestures[StringName("Walk_%d" % i)])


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


## From the next pose on this person has walked so far. stride: 0 while standing still, 1 in full stride.
func walk(metres: float, stride := 1.0) -> void:
	_step = fposmod(metres / STEP_METRES, 1.0) * PHASES
	_stride = stride if not _steps.is_empty() else 0.0


## mix: how much of each gesture, on top of the steps and of each other in this order.
## look: radians to the side and up. sway: extra turn of bones in radians about X, Y and Z.
## wave: the same for raised arms, but about the axes of the whole person. dt: seconds since the last pose, for arms
## that follow it softly; 0 takes the pose at once.
func pose(mix: Dictionary[StringName, float], look := Vector2.ZERO, sway: Dictionary[StringName, Vector3] = {}, lift := 0.0,
		wave: Dictionary[StringName, Vector3] = {}, dt := 0.0) -> void:
	var now := floori(_step)
	var part := _step - now
	var move := Vector3.ZERO
	if _stride > 0.002:
		move = (_at(now).move as Vector3).cubic_interpolate(_at(now + 1).move, _at(now - 1).move, _at(now + 2).move, part) * _stride
	# Where the parents of a waving bone have turned.
	var whole: Dictionary[StringName, Quaternion] = {}
	var shown: Array[StringName] = []
	for gesture in mix:
		if mix[gesture] > 0.002:
			shown.append(gesture)
	for gesture in shown:
		move = move.lerp(_of(gesture).move, mix[gesture])
	for bone in _bones:
		var turn := Quaternion.IDENTITY
		if _stride > 0.002:
			# Straight lines from moment to moment would jerk at each of them.
			var from: Quaternion = _at(now).turns[bone]
			turn = Quaternion.IDENTITY.slerp(from.spherical_cubic_interpolate(_at(now + 1).turns[bone], _at(now - 1).turns[bone], _at(now + 2).turns[bone], part), _stride)
		for gesture in shown:
			turn = turn.slerp(_of(gesture).turns[bone], mix[gesture])
		if sway.has(bone):
			turn = Quaternion.from_euler(sway[bone]) * turn
		if LOOK_SHARES.has(bone):
			turn = Quaternion.from_euler(Vector3(-look.y, look.x, 0.0) * LOOK_SHARES[bone]) * turn
		if not wave.is_empty():
			var above: Quaternion = whole.get(_parents[bone], Quaternion.IDENTITY)
			if wave.has(bone):
				turn = above.inverse() * Quaternion.from_euler(wave[bone]) * above * turn
			whole[bone] = above * turn
		if dt > 0.0 and _rates.has(bone):
			turn = (_shown.get(bone, turn) as Quaternion).slerp(turn, 1.0 - exp(-_rates[bone] * dt))
		if _rates.has(bone):
			_shown[bone] = turn
		_skeleton.set_bone_pose_rotation(_bones[bone], turn)
	_skeleton.set_bone_pose_position(_bones[&"Hips"], _rest[&"Hips"] + move + Vector3.UP * lift)


func _at(moment: int) -> Dictionary:
	return _steps[posmod(moment, PHASES)]


func _of(gesture: StringName) -> Dictionary:
	return _gestures.get(gesture, _still)


## Where a bone is now, in the model's own space.
func place(bone: StringName) -> Vector3:
	return _skeleton.get_bone_global_pose(_bones[bone]).origin
