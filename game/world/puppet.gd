class_name Puppet
extends RefCounted
## Moves the bones of one person. How they walk, wait and cheer comes from recordings of real people, see Moves. What
## no recording has, like filming the convoy, is a pose that the model brings along, see blender/realistic/rig.py.
## Every bone looks along the axes of the model, so a turn about Y is a turn to the side for each of them.

## How a look to the side is shared by the body, the neck and the head.
const LOOK_SHARES: Dictionary[StringName, float] = {&"Chest": 0.18, &"Neck": 0.32, &"Head": 0.5}
const WALKS: Array[StringName] = [&"Walk_A", &"Walk_B", &"Walk_C", &"Walk_D"]
const WAITS: Array[StringName] = [&"Wait_A", &"Wait_B", &"Wait_C", &"Wait_D"]
## Recorded gestures. Who sits on a motorbike cannot bend double or stamp about.
const RECORDED: Array[StringName] = [&"Cheer", &"Clap", &"Stretch", &"Laugh", &"Upset"]
const STANDING: Array[StringName] = [&"Laugh", &"Upset"]
const TWO_HANDS: Array[StringName] = [&"Clap", &"Laugh"]
## Nobody filmed the fingers. They come from the pose of the same name, or from this one.
const FINGERS: Dictionary[StringName, StringName] = {&"Clap": &"Cheer"}
## Who carries a tray holds the body steadier than who swings the arms.
const STEADY := 0.6
## From the ankle to the heel and to the ball of the foot, in metres.
const HEEL := -0.05
const BALL := 0.13
## Over so many pictures of a recording to both sides the height of the hips is evened out.
const SOFT := 3
## How fast each part of a raised arm follows, per second: the hand comes last, like a whip.
const FOLLOWS: Dictionary[StringName, float] = {&"Shoulder": 22.0, &"UpperArm": 16.0, &"LowerArm": 12.0, &"Twist": 11.0, &"Hand": 9.0,
		&"Thumb": 9.0, &"Fingers": 9.0, &"Tips": 9.0}
## What nobody sees from afar.
const SMALL: Array[StringName] = [&"Thumb", &"Fingers", &"Tips", &"Twist", &"Hand"]
const ARMS: Array[StringName] = [&"UpperArm", &"LowerArm"]
const TRUNK: Array[StringName] = [&"Hips", &"Waist", &"Chest", &"Neck"]
## The head keeps this share of the bobbing of the body away from the eyes, and follows real turns so fast, per second.
const STEADIES := 0.55
const STEADY_RATE := 5.0
## Radians that a head is tilted without need, and by which the neck makes up for the rest.
const LEVEL := 0.12
const NECK := 0.3
## A foot is on the ground while its ankle is no higher than this above the lowest place, in metres, and goes backwards
## as fast as the body goes forwards, give or take this share.
const DOWN := 0.05
const ALONG := 0.35
## A turn smaller than this, in radians, is not what a pose is about.
const MEANT := 0.03


## A recording on the body of one model.
class Fit:
	var clip: Moves.Clip
	## Bone by bone, every picture of the recording.
	var turns: Dictionary[StringName, Array] = {}
	var moves := PackedVector3Array()
	## Where the ankles are in each picture, left and right, and whether that foot carries.
	var feet: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var down: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
	## The arms in the middle of their swing.
	var middles: Dictionary[StringName, Quaternion] = {}


## Fifty people share nine models, so every list of poses is read once, and every recording fitted once.
static var _read_before: Dictionary[String, Dictionary] = {}
static var _fitted: Dictionary[String, Fit] = {}

## Metres that one step with each foot covers.
var step_metres := 1.0
## Holds the pose of a gesture, for players who asked for less movement.
var calm := false
## Share of the recorded swing of the arms.
var swing := 1.0
## From afar only the large bones move.
var simple := false
## Seconds since the last pose for a head that keeps itself steady, 0 for one that does not.
var steady := 0.0

var _skeleton: Skeleton3D
var _model: String
var _rest: Dictionary[StringName, Vector3] = {}
var _bones: Dictionary[StringName, int] = {}
var _gestures: Dictionary[StringName, Dictionary] = {}
var _still: Dictionary
var _parents: Dictionary[StringName, StringName] = {}
var _stands := false
var _carries := false
var _walk: Fit
var _wait: Fit
var _films: Dictionary[StringName, Fit] = {}
## Seconds they have lived through, and when each recorded gesture began.
var _clock := 0.0
var _since: Dictionary[StringName, float] = {}
var _step := 0.0
var _stride := 0.0
## Added to the metres walked, so that a start fits the feet.
var _ahead := 0.0
var _parts: Dictionary[StringName, StringName] = {}
var _all: Array[StringName] = []
var _large: Array[StringName] = []
var _head := Quaternion.IDENTITY
## What the arms show now, while they follow the pose.
var _shown: Dictionary[StringName, Quaternion] = {}
var _rates: Dictionary[StringName, float] = {}
## The bones of the fingers.
var _free: Dictionary[StringName, bool] = {}


## number: everybody waits and walks in their own way.
func _init(model: Node3D, number := 0) -> void:
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skeleton.get_bone_count():
		var bone := StringName(_skeleton.get_bone_name(i))
		_bones[bone] = i
		_rest[bone] = _skeleton.get_bone_rest(i).origin
		var parent := _skeleton.get_bone_parent(i)
		_parents[bone] = &"" if parent < 0 else StringName(_skeleton.get_bone_name(parent))
		var part := StringName(String(bone).left(-1))
		_parts[bone] = part
		_all.append(bone)
		if part not in SMALL:
			_large.append(bone)
		if FOLLOWS.has(part):
			_rates[bone] = FOLLOWS[part]
		if part in [&"Thumb", &"Fingers", &"Tips"]:
			_free[bone] = true
	_model = _poses_of(model)
	_gestures = _read(_model)
	var still: Dictionary[StringName, Quaternion] = {}
	for bone in _bones:
		still[bone] = Quaternion.IDENTITY
	_still = {"turns": still, "move": Vector3.ZERO}
	_carries = _gestures.has(&"Offer")
	_stands = _carries or _gestures.has(&"Film")
	if _stands:
		_walk = _fit(WALKS[posmod(number, WALKS.size())])
		_wait = _fit(WAITS[posmod(number / WALKS.size() + number, WAITS.size())])
		step_metres = _walk.clip.step * _leg()
		_clock = fposmod(number * 3.71, _wait.clip.seconds())
	for gesture in gestures():
		if gesture in RECORDED:
			_films[gesture] = _fit(gesture)


static func _poses_of(model: Node3D) -> String:
	for node: Node in [model] + model.get_children():
		if node.has_meta(&"extras"):
			return node.get_meta(&"extras").poses
	return ""


static func _read(text: String) -> Dictionary[StringName, Dictionary]:
	if text in _read_before:
		return _read_before[text]
	var out: Dictionary[StringName, Dictionary] = {}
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


func _leg() -> float:
	return _rest[&"ShinL"].length() + _rest[&"FootL"].length()


## Puts a recording on this body: every bone turned as in the recording, seen from the pose the model was built in.
func _fit(name: StringName) -> Fit:
	var key := "%s %d" % [name, _model.hash()]
	if key in _fitted:
		return _fitted[key]
	var fit := Fit.new()
	fit.clip = Moves.clip(name)
	var bind: Dictionary[StringName, Quaternion] = _gestures[&"Bind"].turns
	var recorded := Moves.bones()
	var waist := (_rest[&"ThighL"] + _rest[&"ThighR"]) / 2.0
	var ankle := _skeleton.get_bone_global_rest(_bones[&"FootL"]).origin.y
	for bone in recorded:
		if _stands and not (_carries and _rates.has(bone)) or not _stands and not (bone == &"Hips" or String(bone).left(-1) in ["Thigh", "Shin", "Foot"]):
			fit.turns[bone] = []
	# How much higher than in the recording these legs carry the hips, picture by picture.
	var more := PackedFloat32Array()
	var ankles: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i in fit.clip.count:
		var whole: Dictionary[StringName, Quaternion] = {&"": Quaternion.IDENTITY}
		var lowest := INF
		var at: Dictionary[StringName, Vector3] = {}
		for k in recorded.size():
			var bone := recorded[k]
			var parent := _parents[bone]
			whole[bone] = fit.clip.turns[i * recorded.size() + k] * bind[bone].inverse()
			if fit.turns.has(bone):
				var turn := (whole[parent].inverse() * whole[bone]).normalized()
				if _carries and bone in [&"Waist", &"Chest"]:
					turn = Quaternion.IDENTITY.slerp(turn, STEADY)
				fit.turns[bone].append(turn)
			if bone == &"Hips":
				at[bone] = Vector3.ZERO
			elif at.has(parent):
				at[bone] = at[parent] + whole[parent] * _rest[bone]
			if String(bone).begins_with("Foot"):
				for along: float in [HEEL, BALL]:
					lowest = minf(lowest, (at[bone] + whole[bone] * Vector3(0.0, -ankle, along)).y)
		ankles[0].append(at.get(&"FootL", Vector3.ZERO))
		ankles[1].append(at.get(&"FootR", Vector3.ZERO))
		if _stands:
			# One foot is always on the ground.
			var middle := fit.clip.places[i] * _leg() - whole[&"Hips"] * waist
			fit.moves.append(middle - _rest[&"Hips"])
			more.append(-lowest - middle.y)
		else:
			fit.moves.append(Vector3.ZERO)
	for i in more.size():
		# The foot that carries changes at once, the hips do not.
		var sum := 0.0
		for k in range(-SOFT, SOFT + 1):
			sum += more[posmod(i + k, more.size()) if fit.clip.repeats else clampi(i + k, 0, more.size() - 1)]
		fit.moves[i].y += sum / (2 * SOFT + 1)
	if _stands:
		_find_steps(fit, ankles)
	_fitted[key] = fit
	return fit


func _find_steps(fit: Fit, ankles: Array[PackedVector3Array]) -> void:
	var lowest := INF
	for side in 2:
		for i in fit.clip.count:
			fit.feet[side].append(_rest[&"Hips"] + fit.moves[i] + ankles[side][i])
			lowest = minf(lowest, fit.feet[side][i].y)
	for side in 2:
		for i in fit.clip.count:
			var n := fit.clip.count
			var back := (fit.feet[side][posmod(i - 1, n)].z - fit.feet[side][(i + 1) % n].z) / 2.0
			var even := fit.clip.step * _leg() / n
			fit.down[side].append(int(fit.feet[side][i].y < lowest + DOWN and (even == 0.0 or absf(back - even) < ALONG * even)))
	for bone in fit.turns:
		if _parts[bone] in ARMS:
			var middle := Quaternion.IDENTITY
			for i in fit.clip.count:
				middle = middle.slerp(fit.turns[bone][i], 1.0 / (i + 1))
			fit.middles[bone] = middle


func gestures() -> Array[StringName]:
	var out: Array[StringName] = _gestures.keys()
	out.erase(&"Bind")
	if _carries:
		return out
	for gesture in RECORDED:
		if gesture in out or (gesture in STANDING and not _stands) or (gesture in TWO_HANDS and _skeleton.find_child("Phone", true, false)):
			continue
		out.append(gesture)
	return out


## Metres that a gesture takes the left (x) and the right hand (y) away from where they rest.
func hands_off(gesture: StringName) -> Vector2:
	if _films.has(gesture):
		return Vector2.ONE
	var turns: Dictionary = _of(gesture).turns
	var at: Dictionary[StringName, Vector3] = {}
	var whole: Dictionary[StringName, Quaternion] = {&"": Quaternion.IDENTITY}
	# Every bone comes after the one it hangs on.
	for bone in _all:
		var parent := _parents[bone]
		at[bone] = at.get(parent, Vector3.ZERO) + whole[parent] * _rest[bone]
		whole[bone] = whole[parent] * turns[bone]
	var off := Vector2.ZERO
	for side in 2:
		var hand: StringName = [&"HandL", &"HandR"][side]
		off[side] = at[hand].distance_to(_skeleton.get_bone_global_rest(_bones[hand]).origin)
	return off


## From the next pose on this person has walked so far. stride: 0 while standing still, 1 in full stride.
func walk(metres: float, stride := 1.0) -> void:
	if not _stands:
		return
	_step = fposmod((metres + _ahead) / step_metres, 1.0) * _walk.clip.count
	_stride = stride


## Before they set off: goes on with the moment of the recording in which the feet are most like now, and in which the
## foot that lags behind is about to swing. metres: as for walk().
func match_start(metres: float) -> void:
	if not _stands:
		return
	var left := place(&"FootL")
	var right := place(&"FootR")
	var best := INF
	var found := 0
	for i in _walk.clip.count:
		var apart := (_walk.feet[0][i] - _walk.feet[1][i]) - (left - right)
		var after := posmod(i + 2, _walk.clip.count)
		var lifts := (_walk.feet[0][after].y + _walk.feet[1][after].y) - (_walk.feet[0][i].y + _walk.feet[1][i].y)
		var cost := apart.length_squared() - 0.2 * lifts
		if cost < best:
			best = cost
			found = i
	_ahead = float(found) / _walk.clip.count * step_metres - metres


## Whether this foot, 0 left and 1 right, is on the ground at this moment of the walk.
func carries(side: int) -> bool:
	return _stands and _walk.down[side][posmod(roundi(_step), _walk.clip.count)] == 1


func skeleton() -> Skeleton3D:
	return _skeleton


func bone_index(name: StringName) -> int:
	return _bones[name]


func bone_rest(name: StringName) -> Vector3:
	return _rest[name]


## Time passes.
func wait(seconds: float) -> void:
	_clock += seconds


## mix: how much of each gesture, on top of the steps and of each other in this order.
## look: radians to the side and up. sway: extra turn of bones in radians about X, Y and Z.
## dt: seconds since the last pose, for arms that follow it softly; 0 takes the pose at once.
func pose(mix: Dictionary[StringName, float], look := Vector2.ZERO, sway: Dictionary[StringName, Vector3] = {}, dt := 0.0) -> void:
	var move := Vector3.ZERO
	var steps := _stands and _stride > 0.002
	var stands := _stands and _stride < 0.998
	var a := 0
	var b := 0
	var part := 0.0
	if stands:
		var at := _picture(_wait.clip, _clock)
		a = at.x
		b = at.y
		part = at.z
		move = _wait.moves[a].lerp(_wait.moves[b], part)
	var now := floori(_step)
	var gone := _step - now
	if steps:
		var m := _walk.moves
		var n := m.size()
		var step := m[now % n].cubic_interpolate(m[(now + 1) % n], m[posmod(now - 1, n)], m[(now + 2) % n], gone)
		move = move.lerp(step, _stride) if stands else step
	var shown: Array[StringName] = []
	var films: Dictionary[StringName, Vector3] = {}
	for gesture in mix:
		if mix[gesture] <= 0.002:
			_since.erase(gesture)
			continue
		shown.append(gesture)
		if _films.has(gesture) and not (calm and _gestures.has(gesture)):
			var since: float = _since.get_or_add(gesture, _clock)
			var fit := _films[gesture]
			films[gesture] = _picture(fit.clip, _clock - since)
			move = move.lerp(fit.moves[films[gesture].x].lerp(fit.moves[films[gesture].y], films[gesture].z), mix[gesture])
		elif not _stands or (_of(gesture).move as Vector3).length() > 0.03:
			move = move.lerp(_of(gesture).move, mix[gesture])
	var trunk := Quaternion.IDENTITY
	for bone in _large if simple else _all:
		var turn := Quaternion.IDENTITY
		if stands and _wait.turns.has(bone):
			var q := _wait.turns[bone]
			turn = (q[a] as Quaternion).slerp(q[b], part)
		if steps and _walk.turns.has(bone):
			# Straight lines from moment to moment would jerk at each of them.
			var q := _walk.turns[bone]
			var n := q.size()
			var step := (q[now % n] as Quaternion).spherical_cubic_interpolate(q[(now + 1) % n], q[posmod(now - 1, n)], q[(now + 2) % n], gone)
			if swing != 1.0 and _walk.middles.has(bone):
				step = _walk.middles[bone].slerp(step, swing)
			turn = turn.slerp(step, _stride) if stands else step
		for gesture in shown:
			var goal: Quaternion
			if films.has(gesture):
				var fit := _films[gesture]
				if fit.turns.has(bone):
					goal = (fit.turns[bone][films[gesture].x] as Quaternion).slerp(fit.turns[bone][films[gesture].y], films[gesture].z)
				elif not _free.has(bone):
					continue
				else:
					goal = _of(FINGERS.get(gesture, gesture)).turns[bone]
			else:
				goal = _of(gesture).turns[bone]
				if _stands and not _rates.has(bone) and goal.get_angle() < MEANT:
					continue
			turn = turn.slerp(goal, mix[gesture])
		if sway.has(bone):
			turn = Quaternion.from_euler(sway[bone]) * turn
		if LOOK_SHARES.has(bone):
			turn = Quaternion.from_euler(Vector3(-look.y, look.x, 0.0) * LOOK_SHARES[bone]) * turn
		if _rates.has(bone):
			if dt > 0.0:
				turn = (_shown.get(bone, turn) as Quaternion).slerp(turn, 1.0 - exp(-_rates[bone] * dt))
			_shown[bone] = turn
		if steady > 0.0:
			if bone in TRUNK:
				trunk = trunk * turn
			elif bone == &"Head":
				var whole := _level(trunk * turn, absf(look.y))
				_head = whole if _head == Quaternion.IDENTITY else _head.slerp(whole, 1.0 - exp(-STEADY_RATE * steady))
				turn = (trunk.inverse() * whole.slerp(_head, STEADIES * _stride)).normalized()
		_skeleton.set_bone_pose_rotation(_bones[bone], turn)
	_skeleton.set_bone_pose_position(_bones[&"Hips"], _rest[&"Hips"] + move)


## People keep their eyes level whatever the body does, as far as the neck allows.
func _level(head: Quaternion, more: float) -> Quaternion:
	var up := head * Vector3.UP
	var tilt := up.angle_to(Vector3.UP)
	var over := minf(tilt - LEVEL - more, NECK)
	return head if over <= 0.0 else Quaternion(up.cross(Vector3.UP).normalized(), over) * head


## The pictures before and after this moment, and how far it is from one to the other.
func _picture(clip: Moves.Clip, seconds: float) -> Vector3:
	var at := seconds * clip.rate
	at = fposmod(at, clip.count) if clip.repeats else clampf(at, 0.0, clip.count - 1.0)
	var before := mini(floori(at), clip.count - 1)
	var after := (before + 1) % clip.count if clip.repeats else mini(before + 1, clip.count - 1)
	return Vector3(before, after, at - before)


func _of(gesture: StringName) -> Dictionary:
	return _gestures.get(gesture, _still)


## Where a bone is now, in the model's own space.
func place(bone: StringName) -> Vector3:
	return _skeleton.get_bone_global_pose(_bones[bone]).origin
