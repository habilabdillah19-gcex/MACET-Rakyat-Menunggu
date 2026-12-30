extends TestSuite
## The riders in the queue and the hawkers between them live by the same rules as the people on the pavement.

const DT := 1.0 / 60.0

var _street: Node3D
var _audience: Audience
var _camera: Camera3D
var _hawkers: Hawkers
var _round: ThrowRound


func _open(junction: Junction = Junction.all[0], metres := 20.0, seed := 1, crossing := 2) -> void:
	_street = (load(junction.street()) as PackedScene).instantiate()
	tree.root.add_child(_street)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 1.7, metres)
	_camera.fov = 58.0
	tree.root.add_child(_camera)
	_camera.make_current()
	_audience = Audience.new()
	_audience.quality = 2
	_audience.weather = Weather.new(2)
	_audience.gather(_street)
	_hawkers = Hawkers.new()
	tree.root.add_child(_hawkers)
	_audience.hawkers = _hawkers
	var level := Make.level(5)
	level.distance = metres
	level.hawkers = crossing
	_round = ThrowRound.new(level)
	_round.wander(seed)


func _close() -> void:
	_street.free()
	_camera.free()
	_audience.free()
	_hawkers.free()


func _tick(car := Vector3.INF) -> void:
	_round.stroll(DT)
	_hawkers.follow(_round.hawkers, false, 1.0, _audience.sight())
	_audience.follow(DT, _camera, car, Vector3.INF, 0.0, false)


func _riders() -> Array[Citizen]:
	return _audience.people().filter(func(one: Citizen) -> bool: return one.seat != null)


func _buyer(walk: HawkerWalk) -> Citizen:
	for one in _riders():
		if HawkerWalk.QUEUE[walk.customer].distance_to(one.place()) < 0.3:
			return one
	return null


func test_riders_have_things_to_do_of_their_own() -> void:
	_open()
	var kinds := {}
	var together := 0
	for i in 60 * 90:
		_tick()
		var now := {}
		for one in _riders():
			kinds[one.plan.kind] = true
			now[one.plan.kind] = now.get(one.plan.kind, 0) + 1
		if now.size() == 1:
			together += 1
	equal(_riders().size(), 12)
	for kind: Errand.Kind in [Errand.Kind.WATCH, Errand.Kind.PHONE, Errand.Kind.CHAT, Errand.Kind.REST]:
		check(kinds.has(kind), "somebody does %s" % Errand.Kind.find_key(kind))
	for kind: Errand.Kind in [Errand.Kind.STROLL, Errand.Kind.CROSS, Errand.Kind.LEAVE]:
		check(not kinds.has(kind), "nobody leaves the queue")
	equal(together, 0, "never all the same")
	_close()


func test_neighbours_in_the_queue_talk_and_look_at_each_other() -> void:
	_open()
	var talked := 0
	for i in 60 * 60:
		_tick()
		for one in _riders():
			if one.mind.company != Vector3.INF and one.plan.kind == Errand.Kind.CHAT:
				talked += 1
	check(talked > 300, "%d" % talked)
	_close()


## Hands stay on the grips and feet on the ground or the footboard while the body leans and the scooter tips.
func test_hands_and_feet_of_riders_stay_where_they_belong() -> void:
	_watch_limbs(Junction.all.slice(0, 2))


func test_hands_and_feet_of_riders_in_the_other_streets() -> void:
	_watch_limbs(Junction.all.slice(2))


func _watch_limbs(junctions: Array[Junction]) -> void:
	for junction in junctions:
		_open(junction)
		var hand := 0.0
		var who := ""
		var foot := 0.0
		var lowest := INF
		var switched := {}
		for i in 60 * 40:
			if i % 400 == 200:
				for one in _riders():
					one.push(Vector3(0.35, 0.0, 0.1))
			_tick()
			for one in _riders():
				if one.reach > Citizen.Reach.MIDDLE or one.owed > 0.0:
					continue
				if one.seat.hand_off > hand:
					hand = one.seat.hand_off
					who = "%s, %s, mix %s, lean %s, tip %.3f" % [one.body.name, Errand.Kind.find_key(one.plan.kind), one.mind.mix, one.balance.lean, one.seat.tip]
				foot = maxf(foot, one.seat.foot_off)
				for tail: String in ["L", "R"]:
					lowest = minf(lowest, (one.puppet.skeleton().global_transform * one.puppet.place(StringName("Foot" + tail))).y)
				if one.seat.right_down > 0.99:
					switched[one] = true
		print("      %s: hands %.1f cm and feet %.1f cm off, lowest ankle %.3f m, %d put the other foot down" % [junction.name, hand * 100.0, foot * 100.0, lowest, switched.size()])
		check(hand < 0.03, "%s: hands %.3f m off: %s" % [junction.name, hand, who])
		check(foot < 0.03, "%s: feet %.3f m off" % [junction.name, foot])
		check(lowest > 0.05, "%s: %.3f" % [junction.name, lowest])
		check(switched.size() >= 4, "%d" % switched.size())
		_close()


func test_a_shoe_reaches_people_in_the_queue() -> void:
	_open()
	for i in 30:
		_tick()
	var one := _riders()[0]
	var shoe := ShoeTumble.new(ShoeType.all[0], one.body.global_position + Vector3(0.9, 1.2, 0.0), Vector3(-6.0, 0.0, 0.3), Quaternion.IDENTITY, Vector3.ZERO)
	_audience.dodge([shoe])
	for i in 60:
		_tick()
	check(one.mind.recall.size() > 0, "noticed it")
	_close()


func test_feelings_go_round_in_the_queue() -> void:
	_open()
	var pair := _riders().filter(func(one: Citizen) -> bool: return one.friend != null)
	check(pair.size() >= 6, "%d have a neighbour" % pair.size())
	var one: Citizen = pair[0]
	for i in 120:
		one.mind.mood.joy = 1.0
		_tick()
	check(one.friend.mind.mood.joy > 0.02, "%.3f" % one.friend.mind.mood.joy)
	_close()


func test_riders_never_react_all_at_once() -> void:
	_open()
	for i in 60:
		_tick()
	_audience.happen(Happening.Kind.HORN, Vector3(0.0, 1.1, 19.0))
	var at := {}
	var pictures := {}
	for i in 90:
		_tick()
		for mind: Onlooker in _riders().map(func(one: Citizen) -> Onlooker: return one.mind) + _hawkers.minds():
			if not at.has(mind) and mind.minds_for > 0.0:
				at[mind] = i
				pictures[i] = true
	check(at.size() >= 4, "%d react" % at.size())
	check(pictures.size() >= at.size() * 0.4, "in %d pictures" % pictures.size())
	_close()


## Buyer and seller look at each other, and their hands meet over the goods.
func test_a_rider_buys_from_a_hawker() -> void:
	_open()
	var sales := {}
	var met := 0
	var closest := INF
	for i in 60 * 150:
		_tick()
		for k in 2:
			var walk := _round.hawkers[k]
			if walk.customer < 0 or walk.deal() <= 0.0:
				continue
			sales[[k, walk.sales]] = true
			var buyer := _buyer(walk)
			if buyer == null or buyer.mind.mood.fear > 0.3:
				continue
			equal(buyer.plan.kind, Errand.Kind.SHOP)
			# A tray reaches half a metre from the body, and half a handlebar is 0.37 metres wide.
			check(absf(walk.place.x - buyer.place().x) > 0.9, "the tray is in the handlebar")
			if absf(walk.deal() - 0.5) < 0.04:
				var hawker: Hawker = _hawkers.get_child(k)
				var apart := hawker.hand().distance_to(buyer.seat.hand(buyer.seat.buys_with))
				closest = minf(closest, apart)
				met += int(apart < 0.22)
	print("      %d sales, hands %.2f m apart at best, %d pictures together" % [sales.size(), closest, met])
	check(sales.size() >= 3, "%d sales" % sales.size())
	check(closest < 0.16 and met > 5, "%.2f m" % closest)
	_close()


func test_poses_in_the_queue_never_pop() -> void:
	_open()
	var before := {}
	var worst := 0.0
	var where := ""
	for i in 60 * 80:
		if i % 900 == 500:
			_audience.struck()
		if i % 700 == 650:
			_audience.happen(Happening.Kind.NEAR_MISS, Vector3(-1.2, 1.2, 13.0), Vector3(0.0, 0.0, 8.0))
		if i % 1100 == 1000:
			_round.hawkers[0].be_hit()
		_tick(Vector3(0.0, 1.5, 0.0) if i % 1500 > 1200 else Vector3.INF)
		var bodies := {}
		for one in _riders():
			if one.reach == Citizen.Reach.NEAR:
				bodies["%s %s %s" % [one.body.name, one.mind.wants, Errand.Kind.find_key(one.plan.kind)]] = one.puppet.skeleton()
		for hawker: Hawker in _hawkers.get_children():
			bodies[String(hawker.name)] = hawker.find_children("*", "Skeleton3D", true, false)[0]
		var now := {}
		for label: String in bodies:
			var skeleton: Skeleton3D = bodies[label]
			var turns: Array[Quaternion] = []
			for bone in skeleton.get_bone_count():
				turns.append(skeleton.get_bone_pose_rotation(bone))
				if before.has(skeleton):
					var angle: float = before[skeleton][bone].angle_to(turns[bone])
					if angle > worst:
						worst = angle
						where = "%s of %s at %.1f s" % [skeleton.get_bone_name(bone), label, i / 60.0]
			now[skeleton] = turns
		before = now
	print("      worst %.1f degrees in a picture: %s" % [rad_to_deg(worst), where])
	check(worst < deg_to_rad(18.0), "%.1f degrees: %s" % [rad_to_deg(worst), where])
	_close()


func test_feet_of_hawkers_do_not_slide() -> void:
	_open()
	var slid := 0.0
	var gone := 0.0
	var before := {}
	var walked := [0.0, 0.0]
	for i in 60 * 60:
		var from := _round.hawkers.map(func(w: HawkerWalk) -> Vector2: return w.place)
		_tick()
		for k in 2:
			gone += _round.hawkers[k].place.distance_to(from[k])
			var hawker: Hawker = _hawkers.get_child(k)
			for side in 2:
				var foot := hawker.legs.feet[side]
				var ankle := hawker.ankle(side)
				if foot.held and before.has([k, side]):
					slid += Vector2(ankle.x - before[[k, side]].x, ankle.z - before[[k, side]].z).length()
				before[[k, side]] = ankle
				if not foot.held:
					before.erase([k, side])
	print("      slid %.2f m over %.1f m" % [slid, gone])
	check(gone > 10.0 and slid < gone * 0.06, "%.2f of %.1f m" % [slid, gone])
	_close()


func test_time_for_the_queue() -> void:
	_open()
	var times := PackedFloat32Array()
	for i in 600:
		_round.stroll(DT)
		var began := Time.get_ticks_usec()
		_hawkers.follow(_round.hawkers, false, 1.0, _audience.sight())
		_audience.follow(DT, _camera, Vector3.INF, Vector3.INF, 0.0, false)
		times.append((Time.get_ticks_usec() - began) / 1000.0)
	times.sort()
	print("      %.2f ms a picture for all people with the queue, 95%% below %.2f ms" % [times[300], times[570]])
	check(times[300] < 6.0, "%.2f ms" % times[300])
	_close()


## Every attempt has new walks. That alone is no reason to drop the goods.
func test_a_new_round_frightens_nobody() -> void:
	_open()
	for i in 60:
		_tick()
	_round.wander(3)
	for i in 3:
		_tick()
	for hawker: Hawker in _hawkers.get_children():
		check(not hawker.find_children("*", "CPUParticles3D", true, false)[0].emitting, "goods fly")
		check(hawker.mind.mood.anger < 0.1 and hawker.balance.quiet(), "as calm as before")
	_round.hawkers[0].be_hit()
	_tick()
	check(_hawkers.get_child(0).mind.mood.anger > 0.3, "and a hit still is one")
	_close()
