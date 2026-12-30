class_name Limb
extends RefCounted
## Brings the hand or the foot of a posed body to a place, by bending the limb in two joints.

const ARM: Array[StringName] = [&"UpperArm", &"LowerArm", &"Twist", &"Hand"]
const LEG: Array[StringName] = [&"Thigh", &"Shin", &"Foot"]
## Share of its length that a limb never exceeds, so no elbow or knee is pushed through.
const LONGEST := 0.985
## Share of a roll of the hand that the forearm takes over, because the wrist cannot.
const TWISTS := 0.5


## goal: where the end goes, and turn: how it is turned, both in the space of the skeleton. amount: 0 leaves the pose as
## it is. pole: the side to which the joint in the middle bends. roll: how much of the turn is one about the forearm. Returns the metres that were missing.
static func reach(puppet: Puppet, limb: Array[StringName], tail: String, goal: Vector3, turn: Quaternion, amount: float, pole: Vector3, roll := 0.0) -> float:
	if amount <= 0.001:
		return 0.0
	var skeleton := puppet.skeleton()
	var bones: Array[int] = []
	for part in limb:
		bones.append(puppet.bone_index(StringName(part + tail)))
	var last := bones.size() - 1
	var base := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bones[0]))
	var trunk := base.basis.get_rotation_quaternion()
	var upper := trunk * skeleton.get_bone_pose_rotation(bones[0])
	var under := upper * skeleton.get_bone_pose_rotation(bones[1])
	var middle := under
	var from := base * skeleton.get_bone_rest(bones[0]).origin
	var to_joint := upper * skeleton.get_bone_rest(bones[1]).origin
	var to_end := under * skeleton.get_bone_rest(bones[2]).origin
	# From afar the pose leaves the small bones alone, and they still have what was here last time.
	var own := Quaternion.IDENTITY if puppet.simple or last != 3 else skeleton.get_bone_pose_rotation(bones[2])
	if last == 3:
		middle = under * own
		to_end += middle * skeleton.get_bone_rest(bones[3]).origin
	var end := middle if puppet.simple and last == 3 else middle * skeleton.get_bone_pose_rotation(bones[last])
	var wanted := (from + to_joint + to_end).lerp(goal, amount)
	var a := to_joint.length()
	var b := to_end.length()
	var way := wanted - from
	var far := clampf(way.length(), absf(a - b) + 0.03, (a + b) * LONGEST)
	way = way.normalized()
	var side := to_joint.normalized() + pole * amount
	side -= way * side.dot(way)
	var along := (a * a + far * far - b * b) / (2.0 * far)
	var joint := way * along + side.normalized() * sqrt(maxf(0.0, a * a - along * along))
	var new_upper := Quaternion(to_joint.normalized(), joint.normalized()) * upper
	var new_under := Quaternion(to_end.normalized(), (way * far - joint).normalized()) * under
	skeleton.set_bone_pose_rotation(bones[0], (trunk.inverse() * new_upper).normalized())
	skeleton.set_bone_pose_rotation(bones[1], (new_upper.inverse() * new_under).normalized())
	var new_end := end.slerp(turn, amount)
	if last == 3:
		var twist := own * Quaternion(skeleton.get_bone_rest(bones[3]).origin.normalized(), roll * TWISTS * amount)
		skeleton.set_bone_pose_rotation(bones[2], twist.normalized())
		new_under = new_under * twist
	skeleton.set_bone_pose_rotation(bones[last], (new_under.inverse() * new_end).normalized())
	return absf(wanted.distance_to(from) - far) * amount
