class_name Audience
extends Node
## Directs the people of the street: the riders in the queue and everybody on the pavement. Tells them what there is to
## see and hear, finds them places to stand, and spends the time that a picture allows on those who can be seen best.
## What they make of it is up to Onlooker, Errand and Citizen.

## Metres. Nearer ones move in every picture and put their feet down exactly, by quality.
const NEAR_METRES: Array[float] = [9.0, 15.0, 20.0]
const MIDDLE_METRES := 42.0
## Who sits moves less, so half the pictures will do from this share of the distance on.
const SEATED := 0.65
## Pictures between two moves of the others: walking and standing in the middle, far away, and out of sight.
const EVERY := {Citizen.Reach.NEAR: 1, Citizen.Reach.MIDDLE: 2, Citizen.Reach.FAR: 4, Citizen.Reach.UNSEEN: 10}
## Share of the people on the pavement who are there, and microseconds of a picture for all of them, by quality.
const SHARES: Array[float] = [0.45, 0.75, 1.0]
const BUDGETS: Array[int] = [1800, 2550, 4000]
## No step in the lives of people is longer than this, whatever the pictures do.
const LONGEST := 0.1
const SEES_OTHERS := 2.3
const MOST_OTHERS := 6
## People who stand this near with a friend belong together.
const TOGETHER := 1.7
## Neighbours in the queue who can talk from one motorbike to the other.
const SIDE_BY_SIDE := 2.1
## Seconds between two impatient twists of the throttle, for the most and the least patient, and how loud they are.
const REVS := Vector2(90.0, 16.0)
const REV_VOLUME := 0.11
## Deeper than this behind the kerb the houses and trees give shade.
const SHADE := 4.2
const GATE := 54.0
## Seconds that somebody who went away stays away.
const GONE := Vector2(6.0, 30.0)
## Bodies nearer than this touch, and a shoe nearer than this does.
const TOUCH := 0.44
## People stand at least this far from each other when a street opens.
const APART := 0.62
const SHOE_TOUCH := 0.34
## Seconds ahead that people see a shoe coming, and metres by which it still frightens them.
const SHOE_AHEAD := 0.7
const SHOE_MISS := 1.3
const CONTAGION_SECONDS := 0.5
const CONTAGION_METRES := 2.6
const STEP_VOLUME := 0.10
const CLOTH_VOLUME := 0.05
const CLAP_VOLUME := 0.16
const HANDS_MEET := 0.13

## Models are few and people are many: how bright the shirt of a model is, and the height of its hem.
const SHIRTS: Dictionary[String, Vector2] = {"Walker_A": Vector2(0.062, 0.72), "Walker_B": Vector2(0.184, 0.71), "Walker_C": Vector2(0.172, 0.72), "Walker_D": Vector2(0.047, 0.82)}
## Colours of worn cotton, and the share of people who wear the shirt of the model.
const DYES: Array[Color] = [Color(0.10, 0.018, 0.02), Color(0.055, 0.065, 0.025), Color(0.21, 0.11, 0.02), Color(0.10, 0.10, 0.105),
		Color(0.02, 0.07, 0.08), Color(0.24, 0.23, 0.20), Color(0.09, 0.045, 0.025), Color(0.045, 0.058, 0.09)]
const AS_MADE := 0.3

## Index into Quality.NAMES, and what the phone cannot keep up with: 0 is everything.
var quality := 1:
	set(value):
		quality = value
		_settle_numbers()
var spared := 0:
	set(value):
		spared = value
		_settle_numbers()
var traffic := Traffic.new()
## Of the reactor. Without them people are silent and the air stands still.
var voices: Voices
var weather: Weather
## The people who sell to the queue. They hear and see what everybody does.
var hawkers: Hawkers
## Share of the people on the pavement who are there now.
var share := 1.0

var _people: Array[Citizen] = []
var _walkers: Array[Citizen] = []
var _spots: Array[Citizen.Spot] = []
var _grid := CrowdGrid.new()
## Those who cannot get out of the way, in a grid of their own.
var _sitting := CrowdGrid.new()
var _map: WalkMap
var _sight := Onlooker.Sight.new()
var _turn := 0
var _dice := RandomNumberGenerator.new()
## Of the queue, so that what riders do does not change the day of everybody else.
var _queue_dice := RandomNumberGenerator.new()
var _contagion := 0.0
var _gusty := false
var _shoes := {}
var _braked := {}
var _convoy_known := false
var _deferred := 0
var _bumped := {}


## id: of the junction, for the map of its ways. Without a map everybody stays where they are.
func gather(street: Node3D) -> void:
	_part()
	_people.clear()
	_walkers.clear()
	_spots.clear()
	_grid.clear()
	_sitting.clear()
	_shoes.clear()
	_dice.seed = hash(street.scene_file_path)
	_queue_dice.seed = _dice.seed + 1
	_map = WalkMap.open(street.scene_file_path.get_file().get_basename())
	for group: Node in street.get_children():
		var walker := String(group.name).begins_with("Walker")
		if not walker and not String(group.name).begins_with("Rider"):
			continue
		for body: Node3D in group.get_children():
			var on_map := walker and _map != null and _map.inside(Vector2(body.global_position.x, body.global_position.z), 0.25)
			var one := Citizen.new(body, _people.size(), on_map, _map)
			if walker:
				_dress(body, String(group.name))
			one.owed = (_people.size() % 10) / 60.0
			_people.append(one)
			if not one.on_foot:
				_sitting.put(one.number, one.place())
			if one.on_foot:
				_walkers.append(one)
				_grid.put(one.number, one.place())
				_spots.append(_spot(one.place(), one.gait.heading, one))
				one.spot = _spots[-1]
	if _map != null:
		_make_room()
		_find_shade()
		_find_friends()
	_find_neighbours()
	for one in _people:
		if one.seat != null:
			_plan_seated(one)
			one.plan.left *= _queue_dice.randf()
	_settle_numbers()


## Friends and places point at each other, so they have to let go or they would stay in memory for ever.
func _part() -> void:
	for one in _people:
		one.friend = null
		one.spot = null
	for spot in _spots:
		spot.taken = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_part()


func size() -> int:
	return _people.size()


func people() -> Array[Citizen]:
	return _people


func walkers() -> Array[Citizen]:
	return _walkers


func struck() -> void:
	_sight.since_hit = 0.0
	happen(Happening.Kind.SHOUT, Vector3(0.0, 1.6, 9.0))


func escaped() -> void:
	_sight.since_escape = 0.0


## A new attempt: whatever they were excited about is over.
func settle() -> void:
	_sight = Onlooker.Sight.new()
	_shoes.clear()
	_braked.clear()
	_convoy_known = false
	traffic.restart()


## Something that people can see or hear.
func happen(kind: Happening.Kind, place: Vector3, velocity := Vector3.ZERO) -> void:
	var it := Happening.make(kind, place, velocity)
	for one in _people:
		if not one.away:
			one.mind.notice(it, one.body.global_position, one.body.global_basis.z)
	if hawkers != null:
		hawkers.notice(it)


func sight() -> Onlooker.Sight:
	return _sight


func _spot(place: Vector2, facing: float, taken: Citizen = null) -> Citizen.Spot:
	var spot := Citizen.Spot.new()
	spot.place = place
	spot.facing = facing
	spot.far_side = place.y < -10.0
	spot.shady = place.y < _map.kerb - SHADE or place.y > 12.5
	spot.taken = taken
	return spot


func _dress(body: Node3D, model: String) -> void:
	if not SHIRTS.has(model) or _dice.randf() < AS_MADE:
		return
	var color := DYES[_dice.randi() % DYES.size()] * _dice.randf_range(0.8, 1.2)
	var person: GeometryInstance3D = body.find_child("Person", true, false)
	person.set_instance_shader_parameter(&"dye", Vector4(color.r, color.g, color.b, 0.0) / SHIRTS[model].x + Vector4(0.0, 0.0, 0.0, 0.9))
	person.set_instance_shader_parameter(&"hem", SHIRTS[model].y)


## Before anybody looks: nobody starts inside somebody else.
func _make_room() -> void:
	for turn in 12:
		var tight := false
		for one in _walkers:
			for number in _grid.around(one.gait.place, APART):
				var two := _people[number]
				var way := two.gait.place - one.gait.place
				if two == one or way.length() >= APART:
					continue
				tight = true
				way = way.normalized() if way.length() > 0.01 else Vector2.RIGHT
				var by := way * (APART - one.gait.place.distance_to(two.gait.place) + 0.02) / 2.0
				for pair: Array in [[one, -by], [two, by]]:
					pair[0].gait.place = _map.nearest(pair[0].gait.place + pair[1])
					pair[0].spot.place = pair[0].gait.place
					_grid.put(pair[0].number, pair[0].gait.place)
		if not tight:
			return


## More places to stand than people, also behind the first row.
func _find_shade() -> void:
	for x in range(-46, 47, 3):
		for deep: float in [2.2, 5.4]:
			var at := Vector2(x + 0.7 * sin(x * 1.7), _map.kerb - deep - 0.5 * absf(sin(x * 0.9)))
			_add_spot(at, 0.0)
	for x in range(-46, -8, 4):
		_add_spot(Vector2(x + 0.6 * sin(x * 2.3), 10.6 + 1.1 * sin(x * 1.1)), PI)


func _add_spot(at: Vector2, facing: float) -> void:
	if not _map.inside(at, 0.05) or _map.crossing_at(at, 0.4) != null or _map.height(at) < 0.1:
		return
	for other in _spots:
		if other.place.distance_to(at) < 1.0:
			return
	_spots.append(_spot(at, facing + _dice.randf_range(-0.6, 0.6)))


func _find_friends() -> void:
	for one in _walkers:
		if one.friend != null or one.mind.persona.sociable < 0.3:
			continue
		for other in _walkers:
			if other != one and other.friend == null and other.mind.persona.sociable > 0.2 and other.place().distance_to(one.place()) < TOGETHER:
				one.friend = other
				other.friend = one
				other.follows = true
				break


func _find_neighbours() -> void:
	for one in _people:
		if one.seat == null or one.friend != null:
			continue
		for other in _people:
			if other != one and other.seat != null and other.friend == null and other.place().distance_to(one.place()) < SIDE_BY_SIDE:
				one.friend = other
				other.friend = one
				other.follows = true
				break


## How many people the phone can afford. The others leave when nobody looks.
func _settle_numbers() -> void:
	share = SHARES[quality] * [1.0, 0.85, 0.65, 0.45][clampi(spared, 0, 3)]
	for i in _walkers.size():
		var one := _walkers[i]
		if not _wanted(one) and not one.away and one.reach == Citizen.Reach.FAR and one.here_for == 0.0:
			_send_away(one)


## Spread over the whole street, whatever the share is.
func _wanted(one: Citizen) -> bool:
	return fmod(one.number * 0.618034, 1.0) < share


func _send_away(one: Citizen) -> void:
	one.hide_away(_dice.randf_range(GONE.x, GONE.y))
	_grid.take(one.number)


## car and shoe: where they are in the street, or Vector3.INF.
func follow(dt: float, camera: Camera3D, car: Vector3, shoe: Vector3, anger: float, calm: bool) -> void:
	var began := Time.get_ticks_usec()  # Include weather, hearing and group reactions in the budget.
	_sight.car = car
	_sight.shoe = shoe
	_sight.anger = anger
	_sight.since_hit += dt
	_sight.since_escape += dt
	_turn += 1
	_feel_the_air(dt)
	_spread_feelings(dt)
	if car != Vector3.INF and not _convoy_known:
		happen(Happening.Kind.SIREN, car)
	_convoy_known = car != Vector3.INF
	_hear_hawkers()
	var budget := BUDGETS[quality]
	var count := _people.size()
	var eye := camera.global_position
	var forward := -camera.global_basis.z
	# Who waited longest because time was up comes first now.
	var first := _deferred
	_deferred = 0
	for k in count:
		var one := _people[(first + k) % count]
		one.owed += dt
		if one.away:
			_wait_outside(one, camera)
			continue
		_measure(one, camera, eye, forward)
		if (one.number + _turn) % EVERY[one.reach] != 0 and one.owed < 0.25:
			continue
		if one.reach != Citizen.Reach.NEAR and Time.get_ticks_usec() - began > budget and one.owed < 0.3:
			if _deferred == 0:
				_deferred = one.number
			continue
		_live(one, calm)


func _measure(one: Citizen, camera: Camera3D, eye: Vector3, forward: Vector3) -> void:
	var chest := one.body.global_position + Vector3.UP
	var way := chest - eye
	var far := way.length()
	var behind := way.dot(forward) < -1.5
	if behind or far > 4.0 and not camera.is_position_in_frustum(chest):
		# Somebody at the edge of the picture still throws a shadow into it.
		one.reach = Citizen.Reach.UNSEEN if behind or far > 25.0 else Citizen.Reach.MIDDLE
	elif far < NEAR_METRES[quality] * (1.0 if one.seat == null else SEATED) and spared < 3:
		one.reach = Citizen.Reach.NEAR
	else:
		one.reach = Citizen.Reach.MIDDLE if far < MIDDLE_METRES else Citizen.Reach.FAR


func _live(one: Citizen, calm: bool) -> void:
	var passed := one.owed
	one.owed = 0.0
	if one.on_foot:
		_decide(one)
		var steps := maxi(1, ceili(passed / LONGEST))
		var others := _others(one)
		for i in steps:
			one.move(passed / steps, others, traffic, _interest(one))
		_grid.put(one.number, one.gait.place)
		_bump(one)
		if traffic.threat(one.gait.place, one.gait.velocity).x < 1.6 and not one.crossing:
			var threat := Happening.make(Happening.Kind.RUSH, Vector3(one.gait.place.x, 0.5, 0.0))
			one.mind.notice(threat, one.body.global_position, one.body.global_basis.z)
	elif one.seat != null:
		_sit(one, passed)
	if one.reach == Citizen.Reach.UNSEEN:
		if one.on_foot:
			one.body.global_position = Vector3(one.gait.place.x, one.body.global_position.y, one.gait.place.y)
		# Feelings go on behind the back of the player, bones do not.
		one.mind.tick(passed, one.body.global_position, one.body.global_basis.z, _sight, calm)
		return
	var before := one.mind.wants
	one.show(passed, calm, _sight)
	if one.reach == Citizen.Reach.NEAR and voices != null:
		_sound(one, before)


## What riders do while the road is closed: they look around, rest, read their phone, talk to the one beside them, buy
## something, and lose their patience.
func _sit(one: Citizen, dt: float) -> void:
	one.here_for += dt
	one.mind.company = Vector3.INF
	var walk := _seller_of(one)
	one.seat.deal = 0.0
	if walk != null and one.mind.mood.fear < 0.5:
		one.plan.kind = Errand.Kind.SHOP
		one.plan.left = 0.5
		one.mind.company = Vector3(walk.place.x, 0.0, walk.place.y)
		one.seat.deal = walk.deal()
		if walk.serving():
			one.seat.counter = walk.counter()
			if not one.seat.buying():
				one.seat.buys_with = "L" if (one.seat.counter - one.body.global_position).dot(one.body.global_basis.x) > 0.0 else "R"
	else:
		one.plan.left -= dt
		if one.plan.left <= 0.0 and not one.follows:
			_plan_seated(one)
			if one.friend != null and one.plan.kind == Errand.Kind.CHAT and one.friend.plan.kind != Errand.Kind.SHOP:
				one.friend.plan.kind = Errand.Kind.CHAT
				one.friend.plan.left = one.plan.left
		elif one.plan.left <= 0.0:
			_plan_seated(one)
		if one.friend != null and one.plan.kind == Errand.Kind.CHAT and one.friend.plan.kind == Errand.Kind.CHAT:
			one.mind.company = one.friend.body.global_position
	one.mind.errand = one.plan.kind
	var hurry := (1.0 - one.mind.persona.patience) * 0.6 + 0.4 * one.mind.mood.anger
	if one.seat.revs <= 0.0 and one.plan.kind == Errand.Kind.WATCH and _queue_dice.randf() < dt / lerpf(REVS.x, REVS.y, hurry):
		one.seat.revs = Seat.REV_SECONDS


func _plan_seated(one: Citizen) -> void:
	var around := Errand.Around.new()
	around.sits = true
	around.here = one.here_for
	around.heat = weather.heat if weather != null else 0.5
	around.convoy = 0.0 if _sight.car == Vector3.INF else 1.0
	# It takes two to talk.
	around.has_friend = one.friend != null and one.friend.plan.kind != Errand.Kind.SHOP and not one.follows
	one.mind.heat = around.heat
	one.plan.next(one.mind.mood, around)


## The hawker who comes to this rider or serves them.
func _seller_of(one: Citizen) -> HawkerWalk:
	if hawkers == null:
		return null
	for walk in hawkers.walks():
		if walk.customer >= 0 and HawkerWalk.QUEUE[walk.customer].distance_to(one.place()) < 0.3:
			return walk
	return null


## What somebody who stands turns to, or Vector3.INF.
func _interest(one: Citizen) -> Vector3:
	if one.mind.minds_for > 0.0 and one.mind.mood.fear < 0.6:
		return one.mind.minds
	if _sight.car != Vector3.INF and one.mind.company == Vector3.INF and one.plan.kind != Errand.Kind.PHONE:
		return _sight.car if one.place().distance_to(Vector2(_sight.car.x, _sight.car.z)) < Onlooker.NOTICES else Vector3.INF
	return Vector3.INF


func _others(one: Citizen) -> Array[Steering.Other]:
	var out: Array[Steering.Other] = []
	var away := PackedFloat32Array()
	one.near_by = 0
	var at := one.gait.place
	for number in _grid.around(at, SEES_OTHERS):
		var two := _people[number]
		if two == one:
			continue
		var far := two.gait.place.distance_to(at)
		if far > SEES_OTHERS:
			continue
		one.near_by += 1
		# Count the crowd, but avoid allocating neighbours outside the nearest set.
		if away.size() == MOST_OTHERS and far > away[MOST_OTHERS - 1]:
			continue
		var other := Steering.Other.new()
		other.place = two.gait.place
		other.velocity = two.gait.velocity
		# Room to breathe where there is room. Friends walk closer.
		var close := one.friend == two or two.friend == one
		other.radius = Citizen.RADIUS + (0.0 if close else one.mind.persona.space * 0.5)
		if two.gait.speed() < 0.08:
			other.ours = 1.0
		var where := away.bsearch(far)
		away.insert(where, far)
		out.insert(where, other)
		if out.size() > MOST_OTHERS:
			out.pop_back()
			away.resize(MOST_OTHERS)
	if one.blocked() > Citizen.SQUEEZES:
		_ask_for_room(one)
		for other in out:
			other.radius = minf(other.radius, 0.22)
	# In a dense crowd people accept less room.
	if one.near_by > 3:
		for other in out:
			other.radius = lerpf(other.radius, Citizen.RADIUS - 0.03, clampf((one.near_by - 3) / 5.0, 0.0, 1.0))
	return out


## Whoever stands in the way of somebody who wants through takes a step aside.
func _ask_for_room(one: Citizen) -> void:
	var ahead := one.gait.place.direction_to(one.heads_for())
	for number in _grid.around(one.gait.place, 1.0):
		var two := _people[number]
		var way := two.gait.place - one.gait.place
		if two == one or way.length() > 1.0 or way.dot(ahead) < 0.0 or two.gait.speed() > 0.1:
			continue
		var side := ahead.orthogonal() * (1.0 if ahead.orthogonal().dot(way) >= 0.0 else -1.0)
		if _map.inside(two.gait.place + side * 0.4):
			two.gait.shove(side * 0.12)
			two.mind.minds = one.body.global_position + Vector3.UP * 1.5
			two.mind.minds_for = maxf(two.mind.minds_for, 0.8)


## People who walk into each other both feel it, the way the blow comes from.
func _bump(one: Citizen) -> void:
	for number in _grid.around(one.gait.place, TOUCH):
		var two := _people[number]
		if two == one:
			continue
		var way := two.gait.place - one.gait.place
		if way.length() > TOUCH:
			continue
		var key := one.number * 1000 + number if one.number < number else number * 1000 + one.number
		var closing := (one.gait.velocity - two.gait.velocity).dot(way.normalized())
		if closing < 0.35 or _turn - int(_bumped.get(key, -1000)) < 60:
			continue
		_bumped[key] = _turn
		var blow := Vector3(way.x, 0.0, way.y).normalized() * closing * 0.5
		two.push(blow)
		one.push(-blow)
		for pair: Array in [[one, two], [two, one]]:
			var it := Happening.make(Happening.Kind.BUMP, pair[1].body.global_position + Vector3.UP)
			pair[0].mind.notice(it, pair[0].body.global_position, pair[0].body.global_basis.z)


func _decide(one: Citizen) -> void:
	var stuck := one.stuck()
	if stuck == 1:
		one.go(one.goal)
	if one.follows and one.friend != null and not one.friend.away:
		_keep_company(one)
		return
	if one.mind.walks and one.mind.mood.joy > 0.7 and not one.crossing and Traffic.LANE.y < absf(one.gait.place.y) and _map.height(one.gait.place) > 0.1 and not one.arrived:
		# Too good to walk on: they stop and cheer.
		one.halt()
		one.plan.left = 3.0
		return
	_keep_company(one)
	if stuck < 2 and not (one.arrived and one.plan.left <= 0.0):
		return
	if one.arrived and one.plan.kind == Errand.Kind.LEAVE and one.reach == Citizen.Reach.UNSEEN and absf(one.gait.place.x) > GATE - 4.0:
		_send_away(one)
		if one.friend != null and one.friend.follows and not one.friend.away and one.friend.reach == Citizen.Reach.UNSEEN:
			_send_away(one.friend)
		return
	_plan(one)


## Friends who stand together talk.
func _keep_company(one: Citizen) -> void:
	one.mind.company = Vector3.INF
	var friend := one.friend
	if friend == null or friend.away or not one.arrived or not friend.arrived:
		return
	var leader := friend if one.follows else one
	if leader.plan.kind in [Errand.Kind.CHAT, Errand.Kind.SHADE] and one.place().distance_to(friend.place()) < 2.0:
		one.mind.company = friend.body.global_position
	one.mind.errand = leader.plan.kind


func _plan(one: Citizen) -> void:
	var around := Errand.Around.new()
	around.here = one.here_for
	around.heat = weather.heat if weather != null else 0.5
	around.convoy = 0.0 if _sight.car == Vector3.INF else clampf(1.5 - one.place().distance_to(Vector2(_sight.car.x, _sight.car.z)) / Onlooker.NOTICES, 0.0, 1.0)
	around.near_by = one.near_by
	around.has_friend = one.friend != null and not one.friend.away
	around.can_cross = true
	around.can_leave = _walkers.size() > 4
	one.mind.heat = around.heat
	if not _wanted(one):
		one.plan.kind = Errand.Kind.LEAVE
		one.plan.left = 1.0
	else:
		one.plan.next(one.mind.mood, around)
	one.mind.errand = one.plan.kind
	match one.plan.kind:
		Errand.Kind.STROLL: _send(one, func(spot: Citizen.Spot) -> bool: return spot.place.distance_to(one.place()) > 5.0 and spot.far_side == (one.place().y < -10.0), 9.0)
		Errand.Kind.SHADE: _send(one, func(spot: Citizen.Spot) -> bool: return spot.shady and spot.far_side == (one.place().y < -10.0), 3.0)
		Errand.Kind.CROSS: _send(one, func(spot: Citizen.Spot) -> bool: return spot.far_side != (one.place().y < -10.0), 10.0)
		Errand.Kind.WATCH:
			if one.mind.recall.dread(one.body.global_position, INF) > 0.4 or one.spot == null or one.spot.shady:
				_send(one, func(spot: Citizen.Spot) -> bool: return not spot.shady and spot.far_side == (one.place().y < -10.0), 3.0)
		Errand.Kind.LEAVE:
			_free(one)
			var side := signf(one.gait.place.x + _dice.randf_range(-20.0, 20.0))
			if not one.go(_gate(side if one.place().y < -10.0 else -1.0, one.place().y < -10.0)):
				one.plan.kind = Errand.Kind.WATCH
				one.plan.left = 10.0


func _gate(side: float, far_side: bool) -> Vector2:
	return _map.nearest(Vector2(side * GATE, _map.kerb - 3.5 if far_side else 10.8))


func _free(one: Citizen) -> void:
	if one.spot != null:
		one.spot.taken = null
		one.spot = null


## To one of the free places that will do, sooner a near one. likes: metres that they do not mind.
func _send(one: Citizen, fits: Callable, likes: float) -> void:
	var best := INF
	var found: Citizen.Spot
	for spot in _spots:
		if spot.taken != null or not fits.call(spot):
			continue
		var cost := absf(spot.place.distance_to(one.place()) - likes) + _dice.randf() * 14.0
		# Nobody goes back at once to where a shoe came down.
		cost += 20.0 * one.mind.recall.dread(Vector3(spot.place.x, 0.0, spot.place.y), one.here_for)
		if cost < best:
			best = cost
			found = spot
	if found == null or not one.go(found.place):
		one.halt()
		return
	_free(one)
	one.spot = found
	found.taken = one


## Whoever went home comes back as somebody who arrives, at a place that nobody sees.
func _wait_outside(one: Citizen, camera: Camera3D) -> void:
	one.away_for -= one.owed
	one.owed = 0.0
	if one.away_for > 0.0 or not _wanted(one):
		return
	one.away_for = _dice.randf_range(1.0, 4.0)
	if one.follows and one.friend != null and one.friend.away:
		return
	var far_side := _dice.randf() < 0.75
	var side := (1.0 if _dice.randf() < 0.5 else -1.0) if far_side else -1.0
	var gate := _gate(side, far_side)
	if camera.is_position_in_frustum(Vector3(gate.x, 1.0, gate.y)) or not _empty(gate):
		return
	one.come_back(gate, -side * PI / 2.0)
	_grid.put(one.number, gate)
	one.plan.kind = Errand.Kind.STROLL
	one.plan.left = 0.0


func _empty(at: Vector2) -> bool:
	for number in _grid.around(at, 1.0):
		if _people[number].place().distance_to(at) < 1.0:
			return false
	return true


## Gusts make people lean and hold on, each a moment later than the next.
func _feel_the_air(dt: float) -> void:
	if weather == null:
		return
	var gust := weather.gust()
	if gust > 1.15 and not _gusty:
		happen(Happening.Kind.GUST, Vector3(0.0, 1.0, 0.0), weather.wind)
	_gusty = gust > (0.8 if _gusty else 1.15)
	if _turn % 6 == 0:
		for one in _people:
			one.feel_wind(weather.wind * (1.0 + maxf(0.0, gust)))


## Joy, anger and fear go round among those who stand together.
func _spread_feelings(dt: float) -> void:
	_contagion += dt
	if _contagion < CONTAGION_SECONDS:
		return
	for one in _people:
		if one.away:
			continue
		var sum := Vector3.ZERO
		var count := 0
		for number in (_grid if one.on_foot else _sitting).around(one.place(), CONTAGION_METRES):
			if number != one.number:
				sum += _people[number].mind.mood.strongest()
				count += 1
		if count > 0:
			one.mind.mood.catch_from(sum / count, _contagion)
	_contagion = 0.0


## The vehicles of the convoy, for those who hear them brake.
func hear_brakes(vehicles: Array[Vehicle]) -> void:
	for vehicle in vehicles:
		var hard := vehicle.skid > 0.25
		if hard and not _braked.get(vehicle.number, false):
			happen(Happening.Kind.BRAKE, vehicle.position + Vector3.UP * 0.4, Vector3(vehicle.speed, 0.0, 0.0))
		_braked[vehicle.number] = hard


## Shoes in the air and on the road, for those who are in their way.
func dodge(bodies: Array[ShoeTumble]) -> void:
	for body in bodies:
		var fast := body.velocity.length()
		if fast < 1.5:
			continue
		var at := Vector2(body.place.x, body.place.z)
		var way := Vector2(body.velocity.x, body.velocity.z)
		var far := clampf(way.length() * SHOE_AHEAD, 2.0, 7.0)
		for number in _grid.around(at, far) + _sitting.around(at, far):
			var one := _people[number]
			var off := at - one.place()
			var key := number * 4096 + body.get_instance_id() % 4096
			if off.length() < SHOE_TOUCH and body.place.y < 1.8 and not _shoes.get(key, 0) == 2:
				_shoes[key] = 2
				# A shoe of a pound against a person of sixty kilos, but it surprises them.
				one.push(Vector3(way.x, 0.0, way.y) * 0.06)
				one.mind.notice(Happening.make(Happening.Kind.BUMP, body.place), one.body.global_position, one.body.global_basis.z)
				body.velocity = Vector3(-way.x * 0.25, body.velocity.y * 0.5, -way.y * 0.25)
			elif not _shoes.has(key) and Senses.time_to_collision(off, way - (one.gait.velocity if one.on_foot else Vector2.ZERO), SHOE_MISS) < SHOE_AHEAD:
				_shoes[key] = 1
				one.mind.notice(Happening.make(Happening.Kind.NEAR_MISS, body.place, body.velocity), one.body.global_position, one.body.global_basis.z)


## The steps, clothes and frights of the two who sell.
func _hear_hawkers() -> void:
	if hawkers == null or voices == null:
		return
	for hawker: Hawker in hawkers.get_children():
		for foot in hawker.legs.feet:
			if foot.landed:
				voices.shot(&"step", Vector3(foot.place.x, 0.0, foot.place.z), STEP_VOLUME, 0.75 + 0.35 * hawker.mind.persona.reaction, 0.02)
		if hawker.offered():
			voices.shot(&"cloth", hawker.hand(), CLOTH_VOLUME, 1.0, 0.01)
		if hawker.mind.reacted != null:
			if hawker.mind.mood.fear > 0.4:
				voices.shot(&"gasp", hawker.global_position + Vector3.UP * 1.55, 0.12 * hawker.mind.mood.fear, 0.95, 0.08)
			hawker.mind.reacted = null


## Every sound of a person comes from what the picture shows: a foot that lands, hands that meet, an arm that goes up.
func _sound(one: Citizen, before: StringName) -> void:
	if one.on_foot:
		for foot in one.legs.feet:
			if foot.landed:
				var hard := clampf(0.45 + 0.5 * one.gait.speed(), 0.4, 1.4)
				voices.shot(&"step", foot.place, STEP_VOLUME * hard, 0.85 + 0.35 * one.mind.persona.reaction, 0.02)
	if one.seat != null and one.seat.revs > 0.0:
		var hard := sin(PI * one.seat.revs / Seat.REV_SECONDS)
		voices.hold(StringName("rider%d" % one.number), &"engine_scooter", one.body.global_position, REV_VOLUME * hard, 0.6 + 0.7 * hard, 0.0)
	if one.mind.wants != before:
		voices.shot(&"cloth", one.body.global_position + Vector3.UP * 1.2, CLOTH_VOLUME, 0.8 + 0.5 * one.mind.persona.temper, 0.01)
	if one.mind.mix.get(&"Clap", 0.0) > 0.7:
		var apart := one.puppet.place(&"HandL").distance_to(one.puppet.place(&"HandR"))
		if apart < HANDS_MEET and not one.claps:
			voices.shot(&"clap", one.body.global_position + Vector3.UP * 1.3, CLAP_VOLUME, 0.85 + 0.4 * one.mind.persona.speed / 1.6, 0.05)
		one.claps = apart < HANDS_MEET + 0.03
	if one.mind.reacted != null:
		if one.mind.mood.fear > 0.4:
			voices.shot(&"gasp", one.body.global_position + Vector3.UP * 1.55, 0.12 * one.mind.mood.fear, 0.8 + 0.5 * one.mind.persona.hearing * 0.6, 0.08)
		one.mind.reacted = null
	var out := one.mind.breath() > 0.6
	if out and not one.breathed_out and one.mind.mood.tired + 0.3 * one.mind.effort > 0.7:
		voices.shot(&"breath", one.body.global_position + Vector3.UP * 1.55, 0.05, 1.0, 0.0)
	one.breathed_out = out
