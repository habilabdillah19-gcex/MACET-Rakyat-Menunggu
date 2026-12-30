class_name Citizen
extends RefCounted
## One person of the street: a body with bones, a mind, and for those on the pavement legs that carry them where they
## want to go. Audience gives them time and tells them what happens.

## Radius of a person for those who walk round them.
const RADIUS := 0.29
## People slow down over the last metres.
const EASES := 1.3
const ARRIVES := 0.22
const HURRY := 1.45
## Seconds without getting on after which they look for another way, and after which they give up.
const SQUEEZES := 0.8
const STUCK := 2.5
const GIVES_UP := 9.0
## How much longer than they need the lane has to stay free, for the bold and for the careful, and some seconds more.
const SAFE := Vector2(1.15, 1.8)
const SPARE := 0.7
const LOOKS_AHEAD := 0.3
## As near as this to a friend who stands is near enough.
const STANDS_BY := 1.3
const BESIDE := 0.72
## Metres from the shoulders to the ground over which a push on the chest turns into a lean.
const PUSH := 2.6
const HOLDS_ON := 0.4
const SHOULDERS_STAY := 0.8

const PHONE := Vector3(0.010, 0.150, 0.074)
## From the wrist to the middle of a phone, with the arm hanging down.
const IN_HAND := Vector3(-0.026, -0.108, 0.022)

enum Reach { NEAR, MIDDLE, FAR, UNSEEN }


## Somewhere to stand.
class Spot:
	var place := Vector2.ZERO
	## NAN when it does not matter.
	var facing := NAN
	var shady := false
	var far_side := false
	var taken: Citizen


var number: int
var body: Node3D
var puppet: Puppet
var mind: Onlooker
var balance := Balance.new()
## Only of people on the pavement.
var gait: Gait
var plan: Errand
var legs: Legs
## Only of people on a motorbike in the queue.
var seat: Seat
var on_foot := false
## In the pool: gone home, or not needed now.
var away := false
var away_for := 0.0
## Seconds since the last move, and how near it was.
var owed := 0.0
var reach := Reach.FAR
var spot: Spot
var path := PackedVector2Array()
var goal := Vector2.ZERO
var arrived := true
## The one they came with, and whether the other one leads.
var friend: Citizen
var follows := false
var here_for := 0.0
## Waits at the lane, for so many seconds now.
var waits := 0.0
var hurry := false
## Went into the lane: no turning back.
var crossing := false
var near_by := 0
var claps := false
var hands_apart := 1.0
var breathed_out := false
var rest_turn: Basis

## What the models without a phone take out of their pocket.
var _phone: MeshInstance3D
var _at := 0
var _stuck := 0.0
var _high := 0.0
var _was_standing := true
var _map: WalkMap
## The lane is free for long enough.
var _may_cross := false


func _init(node: Node3D, index: int, walker: bool, map: WalkMap) -> void:
	number = index
	body = node
	puppet = Puppet.new(body, index)
	var rides := body.find_child("Scooter", true, false) != null
	var knows := puppet.gestures()
	if rides:
		knows.append(&"Phone")
	mind = Onlooker.new(knows, hash(body.name) + index)
	puppet.swing = mind.persona.swing
	rest_turn = body.transform.basis
	_map = map
	if &"Film" in puppet.gestures() and body.find_child("Phone", true, false) == null:
		_give_phone()
	if rides:
		seat = Seat.new(body, puppet, index)
		plan = Errand.new(mind.persona, index)
		mind.phone_look = Vector2(0.12, -0.42)
	if not walker or map == null:
		return
	on_foot = true
	gait = Gait.new()
	gait.place = Vector2(body.global_position.x, body.global_position.z)
	gait.heading = atan2(body.global_basis.z.x, body.global_basis.z.z)
	goal = gait.place
	plan = Errand.new(mind.persona, index)
	legs = Legs.new(puppet)
	_high = body.global_position.y


func _give_phone() -> void:
	var hand := BoneAttachment3D.new()
	hand.bone_name = "HandL"
	puppet.skeleton().add_child(hand)
	_phone = MeshInstance3D.new()
	_phone.mesh = BoxMesh.new()
	_phone.mesh.size = PHONE
	_phone.mesh.material = preload("res://materials/Black plastic.tres")
	_phone.position = IN_HAND
	_phone.visible = false
	_phone.layers = World.STREET_LAYER
	hand.add_child(_phone)


func place() -> Vector2:
	return gait.place if on_foot else Vector2(body.global_position.x, body.global_position.z)


## Heads for a place. False when there is no way.
func go(to: Vector2) -> bool:
	var way := _map.path(gait.place, to)
	if way.is_empty() and gait.place.distance_to(to) > ARRIVES:
		return false
	path = way
	goal = to
	_at = 0
	_stuck = 0.0
	arrived = false
	waits = 0.0
	return true


## The next corner.
func heads_for() -> Vector2:
	return path[_at] if _at < path.size() else goal


func halt() -> void:
	path.clear()
	goal = gait.place
	arrived = true
	crossing = false


func pace() -> float:
	var it := mind.persona.speed * (1.0 - 0.22 * mind.mood.tired) * lerpf(1.0, 1.15, mind.mood.fear)
	return minf(it * HURRY, 2.1) if hurry else it


## One step of life. others: whoever is near. traffic: the convoy. Returns how hard they were pushed by somebody else.
func move(dt: float, others: Array[Steering.Other], traffic: Traffic, look_at: Vector3) -> void:
	here_for += dt
	var wanted := _way(dt)
	wanted = _mind_the_lane(dt, wanted, traffic)
	var urgent := hurry or crossing
	if _stuck > SQUEEZES and wanted != Vector2.ZERO:
		# Round the others on one side, and then on the other.
		wanted = wanted.rotated(0.9 if fmod(_stuck, 3.0) < 1.5 else -0.9)
	var free := wanted
	if wanted.length() > 0.05 or not others.is_empty() and near_by > 0:
		wanted = Steering.clear(gait.place, gait.velocity, wanted.rotated(0.04), RADIUS, maxf(pace(), wanted.length()), others, dt)
		if free.length() < 0.05 and wanted.length() < 0.25:
			wanted = Vector2.ZERO
	_notice_no_progress(dt, free)
	var face := NAN
	if arrived:
		var towards := look_at if look_at != Vector3.INF else mind.company
		if towards != Vector3.INF:
			face = atan2(towards.x - gait.place.x, towards.z - gait.place.y)
		elif spot != null and not is_nan(spot.facing):
			face = spot.facing
	elif waits > 0.0:
		face = 0.0 if gait.place.y < 0.0 else PI
	if wanted != Vector2.ZERO:
		wanted = _round_corners(wanted)
	_lean(dt)
	var before := gait.place
	gait.tired = mind.mood.tired
	gait.tick(dt, wanted, face, urgent)
	if not _map.inside(gait.place, 0.03):
		# Along the edge, never through a wall or into a hedge.
		var kept := _map.nearest(gait.place)
		if kept.distance_to(before) < 0.4:
			gait.stop_at(kept, before, dt)
	if Traffic.in_lane(gait.place.y) and not Traffic.in_lane(before.y) and not _may_cross:
		# However hard the others push: nobody is shoved in front of the convoy.
		gait.stop_at(Vector2(gait.place.x, before.y), before, dt)
	mind.effort = clampf(gait.speed() / Gait.USUAL, 0.0, 1.6)
	mind.walks = gait.speed() > 0.15
	if arrived:
		plan.left -= dt


## The velocity that brings them along the path, or beside the friend who leads.
func _way(dt: float) -> Vector2:
	if follows and friend != null and not friend.away and not away:
		var leader := friend.gait
		var side := Vector2(cos(leader.heading), -sin(leader.heading)) * BESIDE * (1.0 if number % 2 == 0 else -1.0)
		var to := leader.place + side + leader.velocity * 0.3
		var off := to - gait.place
		if friend.arrived and leader.speed() < 0.1 and leader.place.distance_to(gait.place) < STANDS_BY:
			arrived = true
			path.clear()
			return Vector2.ZERO
		if off.length() < 4.0 and _map.inside(to, 0.05):
			arrived = false
			path.clear()
			goal = to
			return (leader.velocity + off * 1.1).limit_length(pace() * 1.25)
		if path.is_empty() and not friend.arrived:
			go(friend.goal)
	while _at < path.size() and gait.place.distance_to(path[_at]) < (0.35 if _at < path.size() - 1 else ARRIVES):
		_at += 1
	if _at >= path.size():
		if not arrived:
			arrived = true
			crossing = false
			path.clear()
		return Vector2.ZERO
	# Past a corner without cutting it: the next one counts as soon as it is nearer.
	var left := gait.place.distance_to(path[_at])
	for i in range(_at + 1, path.size()):
		left += path[i - 1].distance_to(path[i])
	return gait.place.direction_to(path[_at]) * minf(pace(), sqrt(2.0 * EASES * maxf(0.0, left - 0.1)) + 0.12)


## Stops in front of the lane of the convoy until it stays free for long enough.
func _mind_the_lane(dt: float, wanted: Vector2, traffic: Traffic) -> Vector2:
	var z := gait.place.y
	var inside := Traffic.in_lane(z)
	hurry = false
	if inside:
		var way := signf(wanted.y) if absf(wanted.y) > 0.05 else signf(gait.velocity.y)
		var left := (Traffic.LANE.y - z) if way > 0.0 else (z - Traffic.LANE.x)
		crossing = true
		hurry = traffic.clear_for(gait.place.x) < left / maxf(pace(), 0.5) * SAFE.y + 1.0
		return wanted.normalized() * pace() if wanted.length() > 0.05 else Vector2(0.0, way * pace())
	crossing = false
	_may_cross = false
	# Only who walks towards it.
	if absf(wanted.y) < 0.05 or signf(wanted.y) == signf(z) or absf(z) > 9.0:
		waits = maxf(0.0, waits - dt)
		return wanted
	var line := Traffic.LANE.y + Traffic.HOLD if z > 0.0 else Traffic.LANE.x - Traffic.HOLD
	var gap := absf(z - line) if absf(z) > absf(line) else 0.0
	var needed := (gap + Traffic.HOLD + Traffic.LANE.y - Traffic.LANE.x) / pace()
	# Whoever stands has to set off first.
	needed = needed * lerpf(SAFE.y, SAFE.x, mind.persona.boldness) + SPARE + (0.8 if gait.speed() < 0.5 else 0.0)
	_may_cross = traffic.walks(gait.place.x, needed)
	if _may_cross:
		waits = 0.0
		return wanted
	if gap < 0.15:
		waits += dt
		return Vector2.ZERO
	return wanted.limit_length(sqrt(2.0 * EASES * maxf(0.0, gap - 0.1)))


## People see a wall coming and go along it.
func _round_corners(wanted: Vector2) -> Vector2:
	var next := gait.place + wanted * LOOKS_AHEAD
	var free := _map.nearest(next)
	if free.distance_to(next) < 0.02:
		return wanted
	return ((free - gait.place) / LOOKS_AHEAD).limit_length(wanted.length())


func _notice_no_progress(dt: float, free: Vector2) -> void:
	if arrived or waits > 0.0 or free.length() < 0.3:
		_stuck = maxf(0.0, _stuck - dt)
		return
	_stuck = _stuck + dt if gait.speed() < 0.25 * free.length() else maxf(0.0, _stuck - 2.0 * dt)


## Seconds that somebody has been in the way.
func blocked() -> float:
	return _stuck


## 0 gets on well, 1 needs another way, 2 should forget about it.
func stuck() -> int:
	if waits > lerpf(14.0, 45.0, mind.persona.patience) or _stuck > GIVES_UP:
		return 2
	return 1 if _stuck > STUCK and fmod(_stuck, STUCK) < 0.1 else 0


func _lean(dt: float) -> void:
	if mind.startle != Vector3.ZERO:
		push(mind.startle)
		mind.startle = Vector3.ZERO
	balance.tick(dt, _wind_lean)
	if on_foot:
		var step := balance.step()
		if step != Vector2.ZERO and not crossing:
			var ahead := gait.forward()
			gait.shove((Vector2(ahead.y, -ahead.x) * step.x + ahead * step.y) * 1.5)


var _wind_lean := Vector2.ZERO


## The wind they lean against, metres per second in the street.
func feel_wind(wind: Vector3) -> void:
	var local := _into(Vector2(wind.x, wind.z))
	_wind_lean = (-local * 0.03).limit_length(0.08)


## Something gives them a shove, metres per second in the street.
func push(by: Vector3) -> void:
	balance.push(_into(Vector2(by.x, by.z)) * PUSH)


## From the street to this body: x is the side of a growing heading, y is ahead.
func _into(way: Vector2) -> Vector2:
	var ahead := gait.forward() if on_foot else Vector2(body.global_basis.z.x, body.global_basis.z.z).normalized()
	return Vector2(way.dot(Vector2(ahead.y, -ahead.x)), way.dot(ahead))


## Puts everything on the bones. dt: seconds since the last time.
func show(dt: float, calm: bool, sight: Onlooker.Sight) -> void:
	puppet.calm = calm
	puppet.simple = reach > Reach.NEAR
	puppet.steady = dt if reach == Reach.NEAR and not calm else 0.0
	puppet.wait(dt)
	var facing := body.global_basis.z
	if on_foot:
		facing = Vector3(sin(gait.heading), 0.0, cos(gait.heading))
	mind.tick(dt, body.global_position, facing, sight, calm)
	if not on_foot:
		_lean(dt)
	var lean := balance.lean
	if seat != null:
		# Hands on the grips and a scooter between the knees hold them.
		lean *= HOLDS_ON
		seat.settle(dt, mind, balance.lean)
	var walking := 0.0
	if on_foot:
		lean += gait.lean
		walking = gait.walking()
		if walking > 0.0 and _was_standing:
			puppet.match_start(gait.steps)
		_was_standing = walking <= 0.0
		var close := reach == Reach.NEAR
		puppet.walk(gait.steps, walking if close else walking * minf(1.0, gait.stride()))
		var ground := _map.ground(gait.place).y
		_high = ground if absf(ground - _high) > 0.5 else lerpf(_high, ground, 1.0 - exp(-14.0 * dt))
		body.global_transform = Transform3D(Basis(Vector3.UP, gait.heading) * Basis.from_scale(rest_turn.get_scale()), Vector3(gait.place.x, _high, gait.place.y))
	var sway := mind.sway
	# The body bends in the waist and the chest, and the head stays level.
	sway[&"Waist"] += Vector3(lean.y * 0.6, 0.0, -lean.x * 0.6)
	sway[&"Chest"] += Vector3(lean.y * 0.4, 0.0, -lean.x * 0.4)
	if seat != null:
		# With the hands on the handlebar the shoulders stay and the neck does the turning.
		sway[&"Waist"].x += seat.bend * 0.7
		sway[&"Chest"].x += seat.bend * 0.3
		sway[&"Chest"].y -= mind.look.x * Puppet.LOOK_SHARES[&"Chest"] * SHOULDERS_STAY
	sway[&"Neck"] = Vector3(-lean.y * 0.5 - (seat.bend * 0.8 if seat != null else 0.0), 0.0, lean.x * 0.5)
	puppet.pose(mind.mix, mind.look, sway, dt)
	if seat != null:
		seat.hold(dt, mind)
	if _phone != null:
		_phone.visible = maxf(mind.mix.get(&"Phone", 0.0), mind.mix.get(&"Film", 0.0)) > 0.12
	if on_foot and reach == Reach.NEAR:
		legs.plant(dt, gait.stride(), gait.drift(), walking, gait.heading, _map.height)
	elif on_foot:
		legs.forget()


## Takes them off the street, or brings them back at a place.
func hide_away(seconds: float) -> void:
	away = true
	away_for = seconds
	body.visible = false
	arrived = true
	path.clear()
	if spot != null:
		spot.taken = null
		spot = null


func come_back(at: Vector2, heading: float) -> void:
	away = false
	here_for = 0.0
	gait.place = at
	gait.velocity = Vector2.ZERO
	gait.heading = heading
	goal = at
	arrived = true
	mind.mood.tired = 0.0
	legs.forget()
	body.visible = true
	_high = _map.ground(at).y
	body.global_position = Vector3(at.x, _high, at.y)
