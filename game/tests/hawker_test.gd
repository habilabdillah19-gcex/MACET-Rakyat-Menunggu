extends TestSuite
## How the two hawkers walk through the street. What a shoe does to them is in hawker_throw_test.

const DT := 1.0 / 60.0


func _round(distance: float, crossing := 2, seed := 1) -> ThrowRound:
	var level := Make.level(5)
	level.distance = distance
	level.hawkers = crossing
	var round := ThrowRound.new(level)
	round.wander(seed)
	return round


func _walk(distance: float, seconds: float, look: Callable) -> void:
	var round := _round(distance)
	for i in int(seconds * 30.0):
		round.stroll(1.0 / 30.0)
		look.call(round.hawkers)


func test_they_walk_along_the_queue_and_back() -> void:
	var reach := [Vector2(99, -99), Vector2(99, -99)]
	_walk(24.0, 180.0, func(hawkers: Array[HawkerWalk]) -> void:
		for i in 2:
			reach[i] = Vector2(minf(reach[i].x, hawkers[i].place.y), maxf(reach[i].y, hawkers[i].place.y)))
	for i in 2:
		check(reach[i].y - reach[i].x > 5.0, "hawker %d walks along the queue, %s" % [i, reach[i]])


func test_they_keep_clear_of_the_convoy_and_the_player() -> void:
	for metres: float in [12.0, 20.0, 30.0]:
		_walk(metres, 90.0, func(hawkers: Array[HawkerWalk]) -> void:
			for hawker in hawkers:
				var place := hawker.place
				if place.y - HawkerWalk.HALF_DEPTH < ThrowRound.RIDER_GAP + ThrowRound.RIDER_HALF_WIDTH + 0.1 or (absf(place.x) < 1.0 and place.y > 5.6) or place.y > metres:
					failures.append("in the way at %s" % place)
					return)


## The view is about as wide as 0.56 times what the lens shows upwards.
func test_the_player_sees_them_from_every_row() -> void:
	for metres: float in [12.0, 18.0, 24.0, 30.0]:
		var lens := lerpf(RoundView.NEAR_LENS, RoundView.FAR_LENS, inverse_lerp(RoundView.NEAR_DISTANCE, RoundView.FAR_DISTANCE, metres))
		var half := tan(deg_to_rad(lens) / 2.0) * StreetCamera.SHAPE
		var seen := [0, 0]
		_walk(metres, 60.0, func(hawkers: Array[HawkerWalk]) -> void:
			for i in 2:
				seen[i] += int(absf(hawkers[i].place.x) < half * (metres - hawkers[i].place.y)))
		for i in 2:
			check(seen[i] > 1800 * 0.35, "hawker %d is in view %d %% of the time at %d m" % [i, seen[i] / 18, metres])


func test_they_do_not_walk_through_the_riders() -> void:
	for junction in Junction.all:
		var street: Node3D = load(junction.street()).instantiate()
		tree.root.add_child(street)
		var riders := street.find_children("Rider_*", "", true, false).filter(func(n: Node) -> bool: return n is Node3D and n.scene_file_path != "")
		check(riders.size() > 8, junction.id + ": a queue")
		var nearest := [99.0]
		_walk(30.0, 120.0, func(hawkers: Array[HawkerWalk]) -> void:
			for hawker in hawkers:
				for rider: Node3D in riders:
					var gap := Vector3(hawker.place.x, 0.0, hawker.place.y) - rider.global_position
					# A scooter is two metres long and as wide as its handlebar.
					nearest[0] = minf(nearest[0], Vector2(maxf(0.0, absf(gap.x) - 0.36), maxf(0.0, absf(gap.z) - 0.95)).length()))
		check(nearest[0] > 0.2, "%s: %.2f m between a hawker and a scooter" % [junction.id, nearest[0]])
		street.free()


func test_their_legs_move_only_while_they_walk() -> void:
	_walk(20.0, 40.0, func(hawkers: Array[HawkerWalk]) -> void:
		for hawker in hawkers:
			near(hawker.stride, 0.0 if hawker.waiting() else 1.0, 1.0 if hawker.changing() else 0.01, "steps"))


func test_the_street_shows_them_where_the_round_has_them() -> void:
	var world: World = load("res://world/world.tscn").instantiate()
	tree.root.add_child(world)
	var round := _round(20.0)
	var view := world.round_view
	view.set_distance(20.0, true)
	for i in 300:
		round.stroll(1.0 / 30.0)
		view.tick(1.0 / 30.0, false)
		view.draw(round, Make.level(5), 1.0 / 30.0, false)
	for i in 2:
		var model: Node3D = view.get_node("Hawkers").get_child(i)
		near(model.position.x, round.hawkers[i].place.x, 0.001)
		near(model.position.z, round.hawkers[i].place.y, 0.001)
	world.free()


func test_the_pole_is_as_high_as_the_rules_say() -> void:
	for nerve: float in [0.0, 0.5, 1.0]:
		var walk := HawkerWalk.new(1.0, true, 20.0, 1, nerve)
		for model in Hawkers.MODELS:
			var hawker := Hawker.new(model)
			tree.root.add_child(hawker)
			hawker.follow(walk, false, 1.0)
			var pole: MeshInstance3D = hawker.find_child("Pole", true, false)
			equal(pole.visible, nerve > 0.0, "nerve %.1f" % nerve)
			if pole.visible:
				near((pole.global_transform * pole.get_aabb()).end.y, walk.height, 0.05, "top of the pole")
			hawker.free()


func test_the_queue_of_the_rules_is_the_queue_of_the_street() -> void:
	for junction in Junction.all:
		var street: Node3D = load(junction.street()).instantiate()
		tree.root.add_child(street)
		var riders := street.find_children("Rider_*", "", true, false).filter(func(n: Node) -> bool: return n is Node3D and n.scene_file_path != "")
		for place in HawkerWalk.QUEUE:
			check(riders.any(func(rider: Node3D) -> bool: return Vector2(rider.global_position.x, rider.global_position.z).distance_to(place) < 0.02), "%s: nobody at %s" % [junction.id, place])
		street.free()


## A body has weight: it needs time to set off, to stop and to turn.
func test_they_move_like_somebody_with_weight() -> void:
	var before: Array = [null, null]
	var worst := [0.0, 0.0]
	_walk(20.0, 90.0, func(hawkers: Array[HawkerWalk]) -> void:
		for i in 2:
			if before[i] != null:
				worst[0] = maxf(worst[0], absf(hawkers[i].speed - before[i].x) * 30.0)
				worst[1] = maxf(worst[1], absf(wrapf(hawkers[i].heading - before[i].y, -PI, PI)) * 30.0)
			before[i] = Vector2(hawkers[i].speed, hawkers[i].heading))
	check(worst[0] < 4.0, "%.1f m/s²" % worst[0])
	check(worst[1] < 3.6, "%.1f rad/s" % worst[1])


func test_the_two_are_different_people_and_stay_who_they_are() -> void:
	var hawkers := _round(20.0).hawkers
	check(hawkers[0].persona.speed != hawkers[1].persona.speed)
	equal(hawkers[0].persona.speed, _round(12.0, 1, 9).hawkers[0].persona.speed)


## The green line plays a copy ahead, so a copy must feel and do the same and must not touch the original.
func test_a_copy_lives_the_same_life() -> void:
	var round := _round(20.0)
	for i in 900:
		round.stroll(DT)
	for walk in round.hawkers:
		walk.scare(0.6)
		var other := walk.copy()
		var tired := walk.mood.tired
		var ahead: Array[Vector2] = []
		for i in 1200:
			other.tick(DT, true)
			ahead.append(other.place)
		equal(walk.mood.tired, tired, "untouched")
		for i in 1200:
			walk.tick(DT, true)
			if walk.place != ahead[i]:
				check(false, "apart after %.1f s" % (i * DT))
				break


## What the player does while a shoe flies must not make the green line a lie.
func test_a_horn_does_not_change_the_way_of_somebody_in_front() -> void:
	var round := _round(20.0)
	var walk := round.hawkers[1]
	for i in 60 * 300:
		round.stroll(DT)
		if walk.in_front:
			break
	check(walk.in_front)
	var calm := walk.copy()
	walk.hear_horn()
	for i in 600:
		calm.tick(DT, true)
		walk.tick(DT, true)
	equal(walk.place, calm.place)


func test_a_shoe_close_by_sends_them_back_and_they_remember_it() -> void:
	var round := _round(20.0)
	var walk := round.hawkers[1]
	for i in 60 * 300:
		round.stroll(DT)
		if walk.in_front and walk.place.y < 3.2:
			break
	walk.scare(1.0)
	check(walk.mood.fear > 0.3)
	var back := 0.0
	while walk.in_front and back < 20.0:
		walk.tick(DT, true)
		back += DT
	check(back < 7.0, "%.1f s until they are back at the side" % back)
	var away := 0.0
	while not walk.in_front and away < 60.0:
		walk.tick(DT, true)
		away += DT
	check(back + away > 8.0, "%.1f s" % (back + away))


func test_they_sell_and_get_tired_and_rest() -> void:
	var round := _round(20.0)
	var sold := 0
	var most := 0.0
	var rests := 0
	for i in 60 * 400:
		round.stroll(DT)
		for walk in round.hawkers:
			most = maxf(most, walk.mood.tired)
			rests += int(walk.resting)
	for walk in round.hawkers:
		sold += walk.sales
	print("      %d sales, most tired %.2f, %d s of rest" % [sold, most, rests / 60])
	check(sold >= 8, "%d sales" % sold)
	check(most > 0.3 and most < 0.98, "%.2f" % most)
	check(rests > 0, "nobody rests")


## A paused game asks for steps of no length.
func test_no_time_at_all_changes_nothing() -> void:
	var walk := _round(20.0).hawkers[0]
	for i in 200:
		walk.tick(DT, true)
	var place := walk.place
	walk.tick(0.0, true)
	equal(walk.place, place)
	check(is_finite(walk.pull) and is_finite(walk.heading) and is_finite(walk.speed), "%s" % walk.pull)
