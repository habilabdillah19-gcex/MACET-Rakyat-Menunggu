extends TestSuite
## How the two hawkers walk through the street. What a shoe does to them is in hawker_throw_test.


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
