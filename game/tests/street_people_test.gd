extends TestSuite
## The audit of everybody on the street: whole rounds at three crowd densities in all five junctions, watched picture by
## picture for what gives a puppet away.

const FRAME := 1.0 / 60.0
const DENSITIES: Dictionary[String, float] = {"low": 0.4, "medium": 0.75, "high": 1.0}

var _street: Node3D
var _audience: Audience
var _camera: Camera3D
var _round: ThrowRound
var _level: LevelDefinition


func _open(junction: Junction, level: int, share := 1.0, near := 2) -> void:
	_street = (load(junction.street()) as PackedScene).instantiate()
	tree.root.add_child(_street)
	_level = junction.adapt(LevelCatalog.load_file().get_level(level))
	_round = ThrowRound.new(_level)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 1.7, _level.distance)
	_camera.fov = 58.0
	tree.root.add_child(_camera)
	_audience = Audience.new()
	_audience.weather = Weather.new(2)
	_audience.quality = near
	_audience.gather(_street)
	for one in _audience.walkers():
		if fmod(one.number * 0.618034, 1.0) >= share:
			_audience._send_away(one)
			one.away_for = INF
	_audience.traffic.restart()


func _close() -> void:
	_street.free()
	_camera.free()
	_audience.free()


func _tick() -> void:
	_round.tick(FRAME)
	if _round.finished or _round.shoes_left < 2:
		_round.shoes_left = 9
	_audience.traffic.follow(_round, _level, FRAME)
	var car := Vector3.INF
	for mover in _round.movers:
		if mover.kind == ThrowRound.MoverKind.TARGET and absf(mover.x) < _round.edge():
			car = Vector3(mover.x, 1.5, 0.0)
	_audience.follow(FRAME, _camera, car, Vector3.INF, _round.anger, false)


func _here() -> Array[Citizen]:
	return _audience.walkers().filter(func(one: Citizen) -> bool: return not one.away)


func test_few_people_live_on_the_street_without_a_glitch() -> void:
	_audit("low")


func test_some_people_live_on_the_street_without_a_glitch() -> void:
	_audit("medium")


func test_many_people_live_on_the_street_without_a_glitch() -> void:
	_audit("high")


func _audit(density: String) -> void:
	for junction in Junction.all:
		_open(junction, 9, DENSITIES[density])
		var label := "%s, %s" % [junction.name, density]
		var before := {}
		var speeds := {}
		var moved := {}
		var nearest := INF
		var pull := 0.0
		var spun := 0.0
		var leap := 0.0
		var kinds := {}
		var still := {}
		var worst_still := 0.0
		for i in 60 * 45:
			_tick()
			for one in _here():
				var place := one.gait.place
				kinds[one.plan.kind] = true
				if before.has(one) and one.owed == 0.0:
					var gone: float = place.distance_to(before[one][0])
					var time: float = _time(one, before)
					leap = maxf(leap, gone / time)
					spun = maxf(spun, absf(wrapf(one.gait.heading - before[one][1], -PI, PI)) / time)
					if gone > 0.001:
						moved[one] = true
					if speeds.has(one):
						pull = maxf(pull, (one.gait.velocity - speeds[one]).length() / time)
					# Somebody who has somewhere to go and does not get there.
					still[one] = still.get(one, 0.0) + time if not one.arrived and one.waits <= 0.0 and gone < 0.001 else 0.0
					worst_still = maxf(worst_still, still[one])
				if one.owed == 0.0:
					before[one] = [place, one.gait.heading, i]
					speeds[one] = one.gait.velocity
					check(_audience._map.inside(place, 0.35), "%s: off the way at %s" % [label, place])
			if i % 5 == 0:
				var here := _here()
				for a in here.size():
					for b in a:
						nearest = minf(nearest, here[a].gait.place.distance_to(here[b].gait.place))
		var people := _here().size()
		print("      %-20s %2d people, %2d walked, nearest %.2f m, pull %.1f m/s², turn %.1f rad/s, fastest %.1f m/s, longest halt %.1f s, %d plans" % [label, people, moved.size(), nearest, pull, spun, leap, worst_still, kinds.size()])
		check(moved.size() > people * 0.25, "%s: %d of %d walk" % [label, moved.size(), people])
		check(nearest > 0.33, "%s: %.2f m apart" % [label, nearest])
		check(leap < 3.6, "%s: %.1f m/s" % [label, leap])
		check(spun < 2.7, "%s: turns at %.1f rad/s" % [label, spun])
		check(pull < 8.5, "%s: %.1f m/s²" % [label, pull])
		check(worst_still < 6.0, "%s: stands %.1f s with somewhere to go" % [label, worst_still])
		check(kinds.size() >= 3, label + ": more than one thing to do")
		_close()


func _time(one: Citizen, before: Dictionary) -> float:
	return maxf(FRAME, (_audience._turn - 1 - before[one][2]) * FRAME)


## Nobody is ever in the way of the convoy, whatever the level, and still people do get across.
func test_nobody_is_ever_in_front_of_the_convoy() -> void:
	_watch_the_lane([1, 8], 8)


func test_nobody_is_ever_in_front_of_outriders() -> void:
	_watch_the_lane([14], 2)


func test_nobody_is_ever_in_front_of_the_fastest_convoy() -> void:
	_watch_the_lane([20], 0)


func _watch_the_lane(levels: Array[int], least: int) -> void:
	var across := 0
	for junction in Junction.all:
		for level in levels:
			_open(junction, level)
			var sides := {}
			var nearest := INF
			for one in _here():
				one.plan.kind = Errand.Kind.CROSS
				if one.number % 3 == 0:
					_audience._send(one, func(spot: Citizen.Spot) -> bool: return spot.far_side != (one.place().y < -10.0), 10.0)
				sides[one] = one.gait.place.y > 0.0
			for i in 60 * 40:
				_tick()
				for one in _here():
					if absf(one.gait.place.y) > 5.0:
						continue
					for mover in _round.movers:
						var dx := maxf(0.0, absf(mover.x - one.gait.place.x) - mover.half_length)
						var dz := maxf(0.0, absf(_level.distance - mover.z - one.gait.place.y) - mover.half_width)
						nearest = minf(nearest, Vector2(dx, dz).length())
			for one: Citizen in sides:
				across += int(not one.away and sides[one] != (one.gait.place.y > 0.0))
			check(nearest > 0.7, "%s level %d: a car %.2f m from somebody" % [junction.name, level, nearest])
			_close()
	print("      %d people got across" % across)
	check(across >= least, "%d" % across)


## Feet that carry do not slide, sink or float, whatever way people go, on the real bones.
func test_feet_stay_put_on_the_real_street() -> void:
	for junction: Junction in [Junction.all[0], Junction.all[2]]:
		_open(junction, 3)
		var slid := 0.0
		var stood := 0.0
		var deepest := INF
		var highest := -INF
		var before := {}
		var stretch := 0.0
		var leader: Citizen = _here().filter(func(one: Citizen) -> bool: return one.gait.place.y > 0.0 and not one.follows)[0]
		for i in 60 * 40:
			if i == 60:
				_audience._send(leader, func(spot: Citizen.Spot) -> bool: return not spot.far_side, 12.0)
				leader.plan.kind = Errand.Kind.STROLL
			_camera.position = Vector3(leader.gait.place.x + 4.0, 1.7, leader.gait.place.y + 4.0)
			_camera.look_at(Vector3(leader.gait.place.x, 1.0, leader.gait.place.y))
			_tick()
			for one in _here():
				if one.reach != Citizen.Reach.NEAR or one.gait.place.distance_to(leader.gait.place) > 6.0:
					before.erase(one)
					continue
				var now: Array = []
				var body := one.puppet.skeleton().global_transform
				for side in 2:
					var ankle: Vector3 = body * one.puppet.place([&"FootL", &"FootR"][side])
					var ground := _audience._map.height(Vector2(ankle.x, ankle.z))
					now.append([ankle, one.legs.feet[side].held])
					if one.legs.feet[side].held:
						deepest = minf(deepest, ankle.y - ground)
						highest = maxf(highest, ankle.y - ground)
						if before.has(one) and before[one][side][1]:
							var a: Vector3 = before[one][side][0]
							slid += Vector2(ankle.x - a.x, ankle.z - a.z).length()
							stood += maxf(one.gait.speed(), 0.0) * FRAME
				stretch = maxf(stretch, one.gait.speed())
				before[one] = now
		print("      %s: slid %.2f m of %.1f m walked, ankles %.3f to %.3f m above the ground, fastest %.2f m/s" % [junction.name, slid, stood, deepest, highest, stretch])
		check(stood > 8.0, "somebody walked: %.1f m" % stood)
		check(slid < stood * 0.06, "%s: %.2f of %.1f m" % [junction.name, slid, stood])
		check(deepest > 0.03 and highest < 0.19, "%s: %.3f to %.3f" % [junction.name, deepest, highest])
		_close()


## No bone leaps from one picture to the next.
func test_poses_never_pop() -> void:
	_open(Junction.all[0], 5)
	var one: Citizen = _here().filter(func(person: Citizen) -> bool: return person.gait.place.y > 0.0 and not person.follows)[0]
	_camera.position = Vector3(one.gait.place.x, 1.7, one.gait.place.y + 6.0)
	var skeleton := one.puppet.skeleton()
	var before: Array[Quaternion] = []
	var worst := 0.0
	var where := ""
	for i in 60 * 60:
		if i % 900 == 300:
			_audience._send(one, func(spot: Citizen.Spot) -> bool: return not spot.far_side, 6.0)
		if i % 700 == 500:
			_audience.struck()
		if i % 800 == 650:
			_audience.happen(Happening.Kind.NEAR_MISS, one.body.global_position + Vector3(0.6, 1.0, 0.2), Vector3(0.0, 0.0, 8.0))
		_tick()
		if one.away or one.reach != Citizen.Reach.NEAR:
			before.clear()
			continue
		for bone in skeleton.get_bone_count():
			var turn := skeleton.get_bone_pose_rotation(bone)
			if before.size() > bone:
				var angle := before[bone].angle_to(turn)
				if angle > worst:
					worst = angle
					where = "%s at %.1f s, %s" % [skeleton.get_bone_name(bone), i / 60.0, one.mind.wants]
				before[bone] = turn
			else:
				before.append(turn)
	print("      worst %.1f degrees in a picture: %s" % [rad_to_deg(worst), where])
	check(worst < deg_to_rad(16.0), "%.1f degrees: %s" % [rad_to_deg(worst), where])
	_close()


## The same horn at the same moment, and everybody answers it in their own time, or not at all.
func test_a_horn_never_moves_everybody_at_once() -> void:
	_open(Junction.all[0], 1)
	for i in 30:
		_tick()
	_audience.happen(Happening.Kind.HORN, Vector3(0.0, 1.1, 11.0))
	var at := {}
	var pictures := {}
	for i in 90:
		_tick()
		for one in _audience.people():
			if not at.has(one) and one.mind.reacted != null and one.mind.reacted.kind == Happening.Kind.HORN or not at.has(one) and one.mind.minds_for > 0.0:
				at[one] = i
				pictures[i] = pictures.get(i, 0) + 1
	print("      %d of %d react, in %d different pictures, %d at most in one" % [at.size(), _audience.size(), pictures.size(), pictures.values().max()])
	check(at.size() >= 8 and at.size() < _audience.size(), "%d react" % at.size())
	check(pictures.size() >= at.size() * 0.4, "spread over %d pictures" % pictures.size())
	_close()


func test_whoever_leaves_comes_back_as_somebody_new_out_of_sight() -> void:
	_open(Junction.all[0], 1)
	var one := _here()[20]
	_audience._send_away(one)
	one.away_for = 0.5
	for i in 60 * 12:
		_tick()
		if not one.away:
			break
	check(not one.away, "back")
	check(not _camera.is_position_in_frustum(one.body.global_position + Vector3.UP), "where nobody looks")
	check(one.body.visible)
	_close()


func test_slow_phones_get_fewer_people_and_less_work() -> void:
	var here: Array[int] = []
	for quality in 3:
		_open(Junction.all[0], 1)
		_audience.free()
		_audience = Audience.new()
		_audience.quality = quality
		_audience.gather(_street)
		here.append(_here().size())
		_close()
	check(here[0] < here[1] and here[1] < here[2], str(here))


func test_time_for_all_of_it() -> void:
	for density in DENSITIES:
		_open(Junction.all[0], 9, DENSITIES[density])
		for i in 120:
			_tick()
		var times := PackedFloat32Array()
		for i in 60 * 10:
			var before := Time.get_ticks_usec()
			_audience.follow(FRAME, _camera, Vector3(5.0, 1.5, 0.0), Vector3.INF, 0.3, false)
			times.append((Time.get_ticks_usec() - before) / 1000.0)
		times.sort()
		print("      %s: %d people, %.2f ms a picture, 95%% below %.2f ms" % [density, _here().size(), times[times.size() / 2], times[int(times.size() * 0.95)]])
		check(times[times.size() / 2] < 4.0, density)
		_close()
