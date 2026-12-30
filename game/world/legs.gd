class_name Legs
extends RefCounted
## Puts the feet of one person where they belong: steps as long and in the direction that the body really goes, a foot
## that carries stays where it is, both follow the kerb, and who stands and turns or is pushed takes little steps.
## Works on top of a pose of Puppet, with two bones per leg.

## Metres and radians that a standing foot may be off before it takes a step.
const OFF := 0.12
const TWISTED := 0.42
const STEP_SECONDS := 0.3
const LIFT := 0.055
## A foot further than this from where the walk wants it lets go.
const BREAKS := 0.3
const LETS_GO := 11.0
## Share of the leg that is never exceeded, so no knee is pushed through, and the ankle turns this far, in radians.
const LONGEST := 0.995
## Over this share of its length a leg gives in more and more, or the knee would snap straight.
const SOFT := 0.03
const ANKLE := 0.85
const LOWEST := 0.12


class Foot:
	var held := false
	## Where it stands in the street, and which way.
	var spot := Vector2.ZERO
	var yaw := 0.0
	## Metres from where the pose has it to where it is drawn.
	var off := Vector2.ZERO
	var twist := 0.0
	var up := 0.0
	## Seconds of a little step, or -1.
	var steps := -1.0
	var from := Vector2.ZERO
	var from_twist := 0.0
	## It came down in this picture.
	var landed := false
	var place := Vector3.ZERO


var feet: Array[Foot] = [Foot.new(), Foot.new()]

var _puppet: Puppet
var _skeleton: Skeleton3D
var _long: float


func _init(puppet: Puppet) -> void:
	_puppet = puppet
	_skeleton = puppet.skeleton()
	_long = puppet.bone_rest(&"ShinL").length() + puppet.bone_rest(&"FootL").length()


## After a while without: the feet are wherever the pose has them.
func forget() -> void:
	feet = [Foot.new(), Foot.new()]


## stride, drift and walking: see Gait. heading: of the body in the street. floor_at: height of the ground at a place.
func plant(dt: float, stride: float, drift: float, walking: float, heading: float, floor_at: Callable) -> void:
	var hips := _skeleton.get_bone_global_pose(_puppet.bone_index(&"Hips"))
	var body := _skeleton.global_transform
	var back := body.affine_inverse()
	var ground := body.origin.y
	var goals: Array[Vector3] = []
	var lower := 0.0
	var scale := lerpf(1.0, stride, walking)
	var aside := Quaternion(Vector3.UP, drift * walking)
	for side in 2:
		var tail := "L" if side == 0 else "R"
		var foot := feet[side]
		var ankle := _puppet.place(StringName("Foot" + tail))
		var middle := (_puppet.bone_rest(&"Hips") + _puppet.bone_rest(&"ThighL")).z
		var reach := Vector3(ankle.x, 0.0, (ankle.z - middle) * scale)
		reach = Vector3(reach.x, 0.0, 0.0) + aside * Vector3(0.0, 0.0, reach.z)
		var there := body * Vector3(reach.x, ankle.y, middle + reach.z)
		_step(dt, foot, feet[1 - side], Vector2(there.x, there.z), heading, _puppet.carries(side) if walking > 0.5 else true, walking > 0.5)
		var at := Vector2(there.x, there.z) + foot.off
		var up := LIFT * pow(sin(PI * clampf(foot.steps / STEP_SECONDS, 0.0, 1.0)), 2.0) if foot.steps >= 0.0 else 0.0
		foot.up = move_toward(foot.up, up, 0.45 * dt)
		var high: float = floor_at.call(at)
		there = Vector3(at.x, there.y + high - ground + foot.up, at.y)
		foot.place = Vector3(at.x, high, at.y)
		goals.append(back * there)
		var long := (goals[side] - hips * _puppet.bone_rest(StringName("Thigh" + tail))).length()
		lower = maxf(lower, long - _soft(long))
	if lower > 0.0:
		hips.origin.y -= minf(lower * 1.05, LOWEST)
		_skeleton.set_bone_pose_position(_puppet.bone_index(&"Hips"), hips.origin)
	for side in 2:
		_bend("L" if side == 0 else "R", hips, goals[side], feet[side].twist)


func _soft(long: float) -> float:
	var most := _long * LONGEST
	var from := most - _long * SOFT
	return long if long < from else most - _long * SOFT * exp((from - long) / (_long * SOFT))


## Decides whether a foot stays, goes on with the walk, or takes a little step of its own.
func _step(dt: float, foot: Foot, other: Foot, there: Vector2, heading: float, carries: bool, walks: bool) -> void:
	foot.landed = false
	if foot.steps >= 0.0:
		foot.steps += dt
		var share := smoothstep(0.0, 1.0, foot.steps / STEP_SECONDS)
		foot.off = (foot.from - there) * (1.0 - share) if not walks else foot.off * exp(-LETS_GO * dt)
		foot.twist = foot.from_twist * (1.0 - share)
		if foot.steps >= STEP_SECONDS or walks:
			foot.steps = -1.0
			foot.held = not walks
			foot.landed = not walks
			foot.spot = there + foot.off
			foot.yaw = heading + foot.twist
		return
	if not carries:
		foot.held = false
		var fade := exp(-LETS_GO * dt)
		foot.off *= fade
		foot.twist *= fade
		return
	if not foot.held:
		foot.held = true
		foot.landed = walks
		foot.spot = there + foot.off
		foot.yaw = heading + foot.twist
	foot.off = foot.spot - there
	foot.twist = wrapf(foot.yaw - heading, -PI, PI)
	if walks:
		if foot.off.length() > BREAKS:
			foot.spot = there + foot.off.limit_length(BREAKS)
			foot.off = foot.spot - there
		foot.twist = clampf(foot.twist, -ANKLE, ANKLE)
	elif (foot.off.length() > OFF or absf(foot.twist) > TWISTED) and other.steps < 0.0 and foot.off.length() + 0.2 * absf(foot.twist) >= other.off.length() + 0.2 * absf(other.twist):
		foot.steps = 0.0
		foot.held = false
		foot.from = foot.spot
		foot.from_twist = foot.twist


func _bend(tail: String, hips: Transform3D, goal: Vector3, twist: float) -> void:
	var thigh := _puppet.bone_index(StringName("Thigh" + tail))
	var shin := _puppet.bone_index(StringName("Shin" + tail))
	var foot := _puppet.bone_index(StringName("Foot" + tail))
	var pelvis := hips.basis.get_rotation_quaternion()
	var upper := pelvis * _skeleton.get_bone_pose_rotation(thigh)
	var under := upper * _skeleton.get_bone_pose_rotation(shin)
	var sole := under * _skeleton.get_bone_pose_rotation(foot)
	var hip := hips * _puppet.bone_rest(StringName("Thigh" + tail))
	var to_knee := upper * _puppet.bone_rest(StringName("Shin" + tail))
	var to_ankle := under * _puppet.bone_rest(StringName("Foot" + tail))
	var a := to_knee.length()
	var b := to_ankle.length()
	var way := goal - hip
	var far := clampf(way.length(), absf(a - b) + 0.05, (a + b) * LONGEST)
	way = way.normalized()
	# The knee bends to the side that the pose bends it to, and always a little forwards, or a straight leg would not know.
	var side := to_knee + pelvis * Vector3.BACK * 0.12
	side -= way * side.dot(way)
	var along := (a * a + far * far - b * b) / (2.0 * far)
	var knee := way * along + side.normalized() * sqrt(maxf(0.0, a * a - along * along))
	var new_upper := Quaternion(to_knee.normalized(), knee.normalized()) * upper
	var new_under := Quaternion(to_ankle.normalized(), (way * far - knee).normalized()) * under
	_skeleton.set_bone_pose_rotation(thigh, (pelvis.inverse() * new_upper).normalized())
	_skeleton.set_bone_pose_rotation(shin, (new_upper.inverse() * new_under).normalized())
	var ankle := (new_under.inverse() * Quaternion(Vector3.UP, twist) * sole).normalized()
	var bends := ankle.get_angle()
	bends = minf(bends, TAU - bends)
	if bends > ANKLE:
		ankle = Quaternion.IDENTITY.slerp(ankle, ANKLE / bends)
	_skeleton.set_bone_pose_rotation(foot, ankle)
