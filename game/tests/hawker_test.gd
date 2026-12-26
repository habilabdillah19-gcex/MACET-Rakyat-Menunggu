extends TestSuite
## The two hawkers who sell snacks and drinks to the queue. They are company, never in the way.


func _walk(distance: float, seconds: float, calm: bool, look: Callable) -> void:
	var hawkers := Hawkers.new()
	tree.root.add_child(hawkers)
	equal(hawkers.get_child_count(), 2, "two hawkers")
	for i in int(seconds * 30.0):
		hawkers.tick(1.0 / 30.0, distance, calm)
		look.call(hawkers)
	hawkers.free()


func test_they_walk_to_and_fro() -> void:
	var turns := [0, 0]
	var reach := [Vector2(99, -99), Vector2(99, -99)]
	var last := [0.0, 0.0]
	var way := [0.0, 0.0]
	_walk(20.0, 120.0, false, func(hawkers: Hawkers) -> void:
		for i in 2:
			var z: float = hawkers.get_child(i).position.z
			var step: float = signf(z - last[i])
			if step != 0.0 and way[i] != 0.0 and step != way[i]:
				turns[i] += 1
			if step != 0.0:
				way[i] = step
			last[i] = z
			reach[i] = Vector2(minf(reach[i].x, z), maxf(reach[i].y, z)))
	for i in 2:
		check(turns[i] >= 2, "hawker %d comes back" % i)
		check(reach[i].y - reach[i].x > 5.0, "hawker %d walks along the queue, %s" % [i, reach[i]])


## The shoe, the aim line and the official's car are in the middle.
func test_they_stay_out_of_the_way() -> void:
	for metres: float in [12.0, 20.0, 30.0]:
		_walk(metres, 90.0, false, func(hawkers: Hawkers) -> void:
			for hawker: Node3D in hawkers.get_children():
				if absf(hawker.position.x) < 1.0 or hawker.position.z < 4.3 or hawker.position.z > metres:
					failures.append("%s in the way at %s" % [hawker.name, hawker.position])
					return)


## The view is about as wide as 0.56 times what the lens shows upwards.
func test_the_player_sees_them_from_every_row() -> void:
	for metres: float in [12.0, 18.0, 24.0, 30.0]:
		var lens := lerpf(RoundView.NEAR_LENS, RoundView.FAR_LENS, inverse_lerp(RoundView.NEAR_DISTANCE, RoundView.FAR_DISTANCE, metres))
		var half := tan(deg_to_rad(lens) / 2.0) * StreetCamera.SHAPE
		var seen := [0, 0]
		_walk(metres, 60.0, false, func(hawkers: Hawkers) -> void:
			for i in 2:
				var place: Vector3 = hawkers.get_child(i).position
				seen[i] += int(absf(place.x) < half * (metres - place.z)))
		for i in 2:
			check(seen[i] > 1800 * 0.35, "hawker %d is in view %d %% of the time at %d m" % [i, seen[i] / 18, metres])


func test_they_do_not_walk_through_the_riders() -> void:
	for junction in Junction.all:
		var street: Node3D = load(junction.street()).instantiate()
		tree.root.add_child(street)
		var riders := street.find_children("Rider_*", "", true, false).filter(func(n: Node) -> bool: return n is Node3D and n.scene_file_path != "")
		check(riders.size() > 8, junction.id + ": a queue")
		var nearest := [99.0]
		_walk(30.0, 90.0, false, func(hawkers: Hawkers) -> void:
			for hawker: Node3D in hawkers.get_children():
				for rider: Node3D in riders:
					var gap := hawker.global_position - rider.global_position
					# A scooter is two metres long and as wide as its handlebar.
					nearest[0] = minf(nearest[0], Vector2(maxf(0.0, absf(gap.x) - 0.36), maxf(0.0, absf(gap.z) - 0.95)).length()))
		check(nearest[0] > 0.2, "%s: %.2f m between a hawker and a scooter" % [junction.id, nearest[0]])
		street.free()


func test_their_legs_move_only_while_they_walk() -> void:
	_walk(20.0, 40.0, false, func(hawkers: Hawkers) -> void:
		for hawker: Hawker in hawkers.get_children():
			near(hawker.stride(), 0.0 if hawker.waiting() else 1.0, 1.0 if hawker.changing() else 0.01, "steps"))
	_walk(20.0, 10.0, true, func(hawkers: Hawkers) -> void:
		for hawker: Hawker in hawkers.get_children():
			near(hawker.stride(), 0.0, 0.01, "with less motion they stand"))


func test_the_queue_in_the_game_has_them() -> void:
	var world: World = load("res://world/world.tscn").instantiate()
	tree.root.add_child(world)
	var hawkers: Hawkers = world.round_view.get_node("Hawkers")
	var before := hawkers.get_child(0).position as Vector3
	for i in 60:
		world.round_view.tick(1.0 / 30.0, false)
	check(before.distance_to(hawkers.get_child(0).position) > 0.3, "they walk with the round")
	world.free()
