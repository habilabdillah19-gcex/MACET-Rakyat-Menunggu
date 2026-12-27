class_name Audience
extends Node
## Moves the people of the street: the riders in the queue and everybody on the pavement. What they do is decided
## by Onlooker, this class tells them what there is to see and puts it on their bones.

## People nearer than this move in every picture, the others take turns.
const NEAR_METRES := 22.0
const TURNS := 6
## Who faces along the pavement walks it, this many metres to and fro.
const STROLL := 11.0
const STROLL_SPEED := 1.05
const STEP_METRES := 1.03
const PHASES := 8
const TURN_RATE := 2.6


class Member:
	var body: Node3D
	var puppet: Puppet
	var mind: Onlooker
	var home: Transform3D
	var strolls := false
	var walked := 0.0
	var owed := 0.0
	var heading := 0.0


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
			member.puppet = Puppet.new(body)
			member.mind = Onlooker.new(member.puppet.gestures(), hash(body.name) + _members.size())
			member.home = body.transform
			member.heading = body.rotation.y
			member.strolls = String(group.name).begins_with("Walker") and absf(body.global_basis.z.x) > 0.9
			member.walked = fposmod(_members.size() * 3.7, STROLL * 2.0)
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
		if not near_by and i % TURNS != _turn:
			continue
		# Nobody sees what is behind the camera.
		if way.dot(-camera.global_basis.z) < -2.0:
			continue
		_move(member, member.owed, calm)
		member.owed = 0.0


func _move(member: Member, dt: float, calm: bool) -> void:
	member.mind.tick(dt, member.body.global_position, member.body.global_basis.z, _sight, calm)
	var mix := member.mind.mix
	if member.strolls:
		mix = _stroll(member, dt)
	member.puppet.pose(mix, member.mind.look, member.mind.sway, member.mind.hop)


## To the end of the stretch and back again.
func _stroll(member: Member, dt: float) -> Dictionary[StringName, float]:
	member.walked += STROLL_SPEED * dt
	var on := fposmod(member.walked, STROLL * 2.0)
	var back := on > STROLL
	var along := member.home.basis.z.normalized()
	member.body.position = member.home.origin + along * ((STROLL * 2.0 - on if back else on) - STROLL / 2.0)
	member.heading = lerp_angle(member.heading, atan2(along.x, along.z) + (PI if back else 0.0), 1.0 - exp(-TURN_RATE * dt))
	member.body.rotation.y = member.heading
	return steps(member.walked)


## The gestures of someone who has walked this far. weight: 0 while standing still.
static func steps(metres: float, weight := 1.0) -> Dictionary[StringName, float]:
	var moment := metres / STEP_METRES * PHASES
	var now := posmod(floori(moment), PHASES)
	var mix: Dictionary[StringName, float] = {}
	mix[StringName("Walk_%d" % now)] = 1.0
	mix[StringName("Walk_%d" % ((now + 1) % PHASES))] = fposmod(moment, 1.0)
	mix[&""] = 1.0 - weight
	return mix
