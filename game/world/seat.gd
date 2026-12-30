class_name Seat
extends RefCounted
## What sitting on a scooter means for a body: hands on the grips, a foot on the ground, the other one on the footboard,
## and a scooter that tips a little with whoever shifts their weight. Works on top of a pose of Puppet.

## Which feet are on the ground.
enum Stands { LEFT, BOTH, RIGHT }

## Radians that the scooter leans to the foot that carries it, follows the body, and never exceeds.
const TIPS := 0.022
const FOLLOWS := 0.10
const TIPS_MOST := 0.05
const TIP_STIFF := 40.0
const TIP_DAMP := 9.0
## Seconds that a foot takes from the footboard to the ground, how high it swings and how far round the side of the scooter.
const FOOT_SECONDS := 0.55
const FOOT_HIGH := 0.05
const FOOT_WIDE := 0.05
## They shift their weight now and then.
const SHIFTS := Vector2(7.0, 26.0)
## A hand further than this from the grip in a gesture has let go of it, in metres.
const LETS_GO := 0.12
## The middle of the left grip on the scooter, and how far the palm is above it.
const GRIP := Vector3(0.335, 1.01, 0.465)
const PALM := 0.045
## Share of the way to the knuckles where a closed hand holds something.
const HOLDS := 0.75
## A hand that lies lower than this in the model rests on the thigh instead.
const ON_THIGH := 0.95
## They slide forward on the seat for every radian that they have to bend forward to reach the grips, both at most.
const SLIDES := 0.3
const BENDS := 0.36
## Share of its length to which an arm is stretched then.
const ARM_SHARE := 0.95
## Where they hold a phone, and how the hand is turned: the palm to the face.
const PHONE := Vector3(0.13, 1.14, 0.24)
const PHONE_PITCH := -0.85
const PHONE_ROLL := 2.0
const PHONE_SIZE := Vector3(0.074, 0.010, 0.150)
const IN_PALM := Vector3(-0.012, -0.035, 0.075)
## Money comes out of this pocket and the goods go into it, and the times of a deal: see HawkerWalk.deal().
const POCKET := Vector3(0.27, 0.90, -0.12)
const DEAL_TIMES: Array[float] = [0.10, 0.26, 0.42, 0.58, 0.76, 0.92]
## Radians per second of any joint of an arm.
const FASTEST := 13.0
const DEAL_ROLL := 1.3
const BAG_SIZE := Vector3(0.07, 0.035, 0.10)
## A twist of the throttle out of impatience.
const REV_SECONDS := 0.9
const REV_TURN := 0.42

var stands := Stands.LEFT
## 0 with the right foot on the footboard, 1 with it on the ground, and the same for the left one.
var right_down := 0.0
var left_down := 1.0
## Metres by which hands and feet miss their place now, for the tests.
var hand_off := 0.0
var foot_off := 0.0
var tip := 0.0
## Radians that they bend forward to hold on.
var bend := 0.0
## "L" or "R": the hand on the side of the seller.
var buys_with := "L"
## Where the hands of buyer and seller meet, in the street, and how far they are. INF when nobody sells them anything.
var counter := Vector3.INF
var deal := 0.0
## Seconds left of a twist of the throttle.
var revs := 0.0

var _puppet: Puppet
var _body: Node3D
var _upright: Transform3D
var _grips: Dictionary[String, Vector3] = {}
var _feet: Dictionary[String, Vector3] = {}
## By gesture: how much the left and the right hand let go for it.
var _uses: Dictionary[StringName, Vector2] = {}
var _buying := 0.0
var _bought := 0.0
var _shown: Dictionary[int, Quaternion] = {}
var _tip_rate := 0.0
var _shift := 0.0
var _dice := RandomNumberGenerator.new()
var _things: Dictionary[StringName, MeshInstance3D] = {}


func _init(body: Node3D, puppet: Puppet, number: int) -> void:
	_body = body
	_puppet = puppet
	_upright = body.transform
	_dice.seed = hash(number * 31337 + 3)
	_shift = _dice.randf_range(0.0, SHIFTS.y)
	var skeleton := puppet.skeleton()
	var hips := skeleton.get_bone_global_rest(puppet.bone_index(&"Hips")).origin
	for tail: String in ["L", "R"]:
		var rest := skeleton.get_bone_global_rest(puppet.bone_index(StringName("Hand" + tail))).origin
		_grips[tail] = rest
		if rest.y < ON_THIGH:
			continue
		var side := 1.0 if tail == "L" else -1.0
		var knuckles := puppet.bone_rest(StringName("Fingers" + tail))
		_grips[tail] = Vector3(GRIP.x * side, GRIP.y + PALM, GRIP.z) - knuckles * HOLDS
		var shoulder := skeleton.get_bone_global_rest(puppet.bone_index(StringName("UpperArm" + tail))).origin - hips
		var long := puppet.bone_rest(StringName("LowerArm" + tail)).length() + (puppet.bone_rest(StringName("Twist" + tail)) + puppet.bone_rest(StringName("Hand" + tail))).length()
		while bend < BENDS and (hips + Vector3(0.0, 0.0, bend * SLIDES) + Basis(Vector3.RIGHT, bend) * shoulder).distance_to(_grips[tail]) > long * ARM_SHARE:
			bend += 0.01
	for tail: String in ["L", "R"]:
		if _grips[tail].y < ON_THIGH:
			_grips[tail].z += bend * SLIDES
	var foot := skeleton.get_bone_global_rest(puppet.bone_index(&"FootL")).origin
	var board := skeleton.get_bone_global_rest(puppet.bone_index(&"FootR")).origin
	_feet = {"L": foot, "R": Vector3(-foot.x, foot.y, foot.z), "LU": Vector3(-board.x, board.y, board.z), "RU": board}
	for gesture in puppet.gestures():
		var off := puppet.hands_off(gesture)
		_uses[gesture] = Vector2(smoothstep(0.0, LETS_GO, off.x), smoothstep(0.0, LETS_GO, off.y))
	_things[&"Phone"] = _thing(PHONE_SIZE, preload("res://materials/Black plastic.tres"))
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.72, 0.10, 0.06)
	paper.roughness = 0.35
	_things[&"Bag"] = _thing(BAG_SIZE, paper)


func _thing(size: Vector3, material: Material) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = BoxMesh.new()
	it.mesh.size = size
	it.mesh.material = material
	it.position = IN_PALM
	it.visible = false
	it.layers = World.STREET_LAYER
	var hand := BoneAttachment3D.new()
	hand.bone_name = "HandL"
	_puppet.skeleton().add_child(hand)
	hand.add_child(it)
	return it


func _put(what: StringName, tail: String, shown: bool) -> void:
	var it := _things[what]
	it.visible = shown
	if not shown:
		return
	var hand: BoneAttachment3D = it.get_parent()
	if hand.bone_name != "Hand" + tail:
		hand.bone_name = "Hand" + tail


## What the feet should do now.
func _decide(dt: float, mind: Onlooker, lean: Vector2) -> void:
	_shift -= dt
	if mind.mood.fear > 0.35 or lean.length() > Balance.STEP_FROM or deal > 0.0:
		stands = Stands.BOTH
		_shift = maxf(_shift, 2.0)
	elif _shift <= 0.0:
		_shift = _dice.randf_range(SHIFTS.x, SHIFTS.y) * lerpf(0.6, 1.4, mind.persona.patience) * (1.0 - 0.4 * mind.mood.tired)
		var next := _dice.randf()
		if mind.errand in [Errand.Kind.REST, Errand.Kind.PHONE]:
			stands = Stands.BOTH if next < 0.7 else Stands.LEFT
		else:
			stands = Stands.LEFT if next < 0.5 else Stands.BOTH if next < 0.8 else Stands.RIGHT


## The scooter tips under them. Call it before the pose. dt: seconds since the last time.
func settle(dt: float, mind: Onlooker, lean: Vector2) -> void:
	_decide(dt, mind, lean)
	# Never both feet up: one waits until the other one is down.
	var right := 1.0 if stands != Stands.LEFT else 0.0
	var left := 1.0 if stands != Stands.RIGHT else 0.0
	if right > 0.0 or left_down >= 1.0:
		right_down = move_toward(right_down, right, dt / FOOT_SECONDS)
	if left > 0.0 or right_down >= 1.0:
		left_down = move_toward(left_down, left, dt / FOOT_SECONDS)
	revs = maxf(0.0, revs - dt)
	# Turning about the line of the wheels: a positive turn tips it to the right hand of the rider.
	var goal := clampf(TIPS * (right_down - left_down) - FOLLOWS * lean.x, -TIPS_MOST, TIPS_MOST)
	var parts := maxi(1, ceili(dt / 0.02))
	for i in parts:
		_tip_rate += (TIP_STIFF * (goal - tip) - TIP_DAMP * _tip_rate) * dt / parts
		tip += _tip_rate * dt / parts
	_body.transform = Transform3D(_upright.basis * Basis(Vector3.BACK, tip), _upright.origin)


## Hands and feet go to their places. Call it after the pose. dt: seconds since the last time.
func hold(dt: float, mind: Onlooker) -> void:
	_buying = move_toward(_buying, 1.0 if deal > 0.0 else 0.0, 3.0 * dt)
	if deal > 0.0:
		_bought = deal
	hand_off = 0.0
	foot_off = 0.0
	var hips := _puppet.bone_index(&"Hips")
	_puppet.skeleton().set_bone_pose_position(hips, _puppet.skeleton().get_bone_pose_position(hips) + Vector3(0.0, 0.0, bend * SLIDES))
	var phone := smoothstep(0.0, 1.0, mind.mix.get(&"Phone", 0.0) as float)
	for tail: String in ["L", "R"]:
		_hand(tail, mind, phone if tail == "L" else 0.0)
		_soften(tail, dt)
		_foot(tail)
	_put(&"Phone", "L", phone > 0.25)


func _hand(tail: String, mind: Onlooker, phone: float) -> void:
	var free := 0.0
	for gesture in mind.mix:
		if _uses.has(gesture):
			free = maxf(free, mind.mix[gesture] * (_uses[gesture].x if tail == "L" else _uses[gesture].y))
	var side := 1.0 if tail == "L" else -1.0
	var goal := _grips[tail]
	var turn := Quaternion.IDENTITY
	if tail == "R" and revs > 0.0:
		turn = Quaternion(Vector3.RIGHT, -REV_TURN * sin(PI * revs / REV_SECONDS))
	var roll := 0.0
	var amount := 1.0 - free
	if phone > 0.0:
		goal = goal.lerp(PHONE, phone)
		roll = PHONE_ROLL * phone
		turn = Quaternion(Vector3.RIGHT, PHONE_PITCH * phone) * Quaternion(Vector3.BACK, roll) * turn
		amount = maxf(amount, phone)
	if _buying > 0.0 and tail == buys_with:
		var at := _bought
		# To the pocket, to the goods, back to the pocket, and to the grip.
		var out := smoothstep(0.0, 1.0, _buying) * smoothstep(0.0, DEAL_TIMES[0], at) * (1.0 - smoothstep(DEAL_TIMES[5], 1.0, at))
		var over := smoothstep(DEAL_TIMES[1], DEAL_TIMES[2], at) * (1.0 - smoothstep(DEAL_TIMES[3], DEAL_TIMES[4], at))
		var pocket := Vector3(POCKET.x * side, POCKET.y, POCKET.z)
		var there := _puppet.skeleton().global_transform.affine_inverse() * counter
		goal = goal.lerp(pocket.lerp(there, over), out)
		roll = lerpf(roll, DEAL_ROLL * side, out)
		turn = turn.slerp(Quaternion(Vector3.UP, 0.9 * side * over) * Quaternion(Vector3.BACK, DEAL_ROLL * side), out)
		amount = maxf(amount, out)
	var missed := Limb.reach(_puppet, Limb.ARM, tail, goal, turn, amount, Vector3(0.35 * side, -0.45, -0.25), roll)
	if free <= 0.0 and _buying <= 0.0:
		hand_off = maxf(hand_off, missed)
	if tail == buys_with:
		_put(&"Bag", tail, _buying > 0.0 and _bought > (DEAL_TIMES[2] + DEAL_TIMES[3]) / 2.0 and _bought < DEAL_TIMES[4] + 0.06)


## Whatever the hands were busy with: no joint of the arm leaps from one thing to the next.
func _soften(tail: String, dt: float) -> void:
	var skeleton := _puppet.skeleton()
	for part in Limb.ARM:
		var bone := _puppet.bone_index(StringName(part + tail))
		var turn := skeleton.get_bone_pose_rotation(bone)
		if _shown.has(bone) and dt > 0.0:
			var angle := _shown[bone].angle_to(turn)
			if angle > FASTEST * dt:
				turn = _shown[bone].slerp(turn, FASTEST * dt / angle)
				skeleton.set_bone_pose_rotation(bone, turn)
		_shown[bone] = turn


func _foot(tail: String) -> void:
	var down := right_down if tail == "R" else left_down
	var skeleton := _puppet.skeleton()
	var side := 1.0 if tail == "L" else -1.0
	var share := smoothstep(0.0, 1.0, down)
	# On the ground it stays where it is while the scooter tips, on the footboard it goes with it.
	var upright := (_body.get_parent() as Node3D).global_transform * _upright
	var ground := _body.global_transform.affine_inverse() * upright * _feet[tail]
	var goal := _feet[tail + "U"].lerp(ground, share) + Vector3(FOOT_WIDE * side, FOOT_HIGH, 0.0) * sin(PI * share)
	var turn := (_body.global_basis.inverse() * upright.basis).get_rotation_quaternion()
	var missed := Limb.reach(_puppet, Limb.LEG, tail, goal, Quaternion.IDENTITY.slerp(turn, share), 1.0, Vector3(0.12 * side, 0.1, 0.35))
	foot_off = maxf(foot_off, missed)


## Where a hand is in the street.
func hand(tail: String) -> Vector3:
	return _puppet.skeleton().global_transform * _puppet.place(StringName("Hand" + tail))


func buying() -> bool:
	return _buying > 0.0
