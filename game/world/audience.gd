class_name Audience
extends Node
## Moves the people of the street: the riders in the queue and everybody on the pavement. What they do is decided
## by Onlooker, this class tells them what there is to see and puts it on their bones.

## People nearer than this move in every picture, the others take turns.
const NEAR_METRES := 22.0
const TURNS := 6
## Who faces along the pavement walks it, this many metres to and fro.
const STROLL := 14.0
const STROLL_SPEED := 1.05
## Metres per second that they gain or lose in a second, and radians per second while they turn round.
const STROLL_EASE := 1.5
const TURN_SPEED := 2.4


class Member:
	var body: Node3D
	var puppet: Puppet
	var mind: Onlooker
	var home: Transform3D
	var strolls := false
	var walked := 0.0
	## Metres from the start of the stretch, which way they go, and how fast.
	var on := 0.0
	var back := false
	var pace := 0.0
	var turning := 0.0
	var owed := 0.0


## Share of the people who move at all, for slow phones.
var lively := true

var _members: Array[Member] = []
var _sight := Onlooker.Sight.new()
var _turn := 0


func gather(street: Node3D) -> void:
	_members.clear()
	for group: Node in street.get_children():
		if not String(group.name).begins_with("Rider") and not String(group.name).begins_with("Walker"):
			continue
		for body: Node3D in group.get_children():
			var member := Member.new()
			member.body = body
			member.puppet = Puppet.new(body, _members.size())
			member.mind = Onlooker.new(member.puppet.gestures(), hash(body.name) + _members.size())
			member.home = body.transform
			member.strolls = String(group.name).begins_with("Walker") and absf(body.global_basis.z.x) > 0.9
			member.on = fposmod(_members.size() * 3.7, STROLL)
			member.back = _members.size() % 2 == 1
			member.turning = 1.0 if member.back else 0.0
			if member.strolls:
				_stroll(member, 0.0)
			_members.append(member)


func size() -> int:
	return _members.size()


func struck() -> void:
	_sight.since_hit = 0.0


func escaped() -> void:
	_sight.since_escape = 0.0


## A new attempt: whatever they were excited about is over.
func settle() -> void:
	_sight = Onlooker.Sight.new()


## car and shoe: where they are in the street, or Vector3.INF.
func follow(dt: float, camera: Camera3D, car: Vector3, shoe: Vector3, anger: float, calm: bool) -> void:
	_sight.car = car
	_sight.shoe = shoe
	_sight.anger = anger
	_sight.since_hit += dt
	_sight.since_escape += dt
	_turn = (_turn + 1) % TURNS
	for i in _members.size():
		var member := _members[i]
		member.owed += dt
		var way := member.body.global_position - camera.global_position
		var near_by := way.length_squared() < NEAR_METRES * NEAR_METRES and lively
		# Steps show every skipped picture, so who walks moves in every second one at least.
		if not near_by and i % TURNS != _turn and not (member.strolls and lively and i % 2 == _turn % 2):
			continue
		# Nobody sees what is behind the camera.
		if way.dot(-camera.global_basis.z) < -2.0:
			continue
		_move(member, member.owed, calm)
		member.owed = 0.0


func _move(member: Member, dt: float, calm: bool) -> void:
	member.puppet.calm = calm
	member.puppet.wait(dt)
	member.mind.tick(dt, member.body.global_position, member.body.global_basis.z, _sight, calm)
	if member.strolls:
		_stroll(member, dt)
		member.puppet.pose({}, member.mind.look, member.mind.sway)
		return
	member.puppet.pose(member.mind.mix, member.mind.look, member.mind.sway, dt)


## To the end of the stretch, a halt, a turn on the spot, and back again.
func _stroll(member: Member, dt: float) -> void:
	var ahead := 1.0 if member.back else 0.0
	member.turning = move_toward(member.turning, ahead, TURN_SPEED / PI * dt)
	var still_to_turn := absf(member.turning - ahead)
	var left := member.on if member.back else STROLL - member.on
	var braking := left <= member.pace * member.pace / (2.0 * STROLL_EASE) + 0.02
	member.pace = move_toward(member.pace, 0.0 if braking or still_to_turn > 0.12 else STROLL_SPEED, STROLL_EASE * dt)
	var gone := minf(member.pace * dt, left)
	member.on += -gone if member.back else gone
	# Small steps while they turn, or they would spin like a top.
	member.walked += gone + 0.4 * dt * float(still_to_turn > 0.0 and gone < 0.4 * dt)
	member.puppet.walk(member.walked, clampf(member.pace / STROLL_SPEED + 0.35 * sin(PI * still_to_turn), 0.0, 1.0))
	if braking and member.pace == 0.0:
		member.back = not member.back
	var along := member.home.basis.z.normalized()
	member.body.position = member.home.origin + along * (member.on - STROLL / 2.0)
	member.body.rotation.y = atan2(along.x, along.z) + PI * smoothstep(0.0, 1.0, member.turning)
