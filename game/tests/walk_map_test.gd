extends TestSuite
## The ways of each junction.

func test_every_junction_has_ways_along_and_across() -> void:
	for junction in Junction.all:
		var map := WalkMap.open(junction.id)
		check(map != null, junction.name)
		var near_side := map.nearest(Vector2(-12.0, 9.8))
		var far_side := map.nearest(Vector2(-10.0 if junction.id != "harmoni" else 14.0, map.kerb - 2.5))
		for pair: Array in [[near_side, map.nearest(near_side + Vector2(-20.0, 0.0))], [near_side, far_side], [far_side, map.nearest(Vector2(40.0, map.kerb - 3.0))]]:
			var way := map.path(pair[0], pair[1])
			check(not way.is_empty(), "%s: %s to %s" % [junction.name, pair[0], pair[1]])
			var last: Vector2 = pair[0]
			for corner in way:
				for i in 9:
					var here := last.lerp(corner, i / 8.0)
					check(map.inside(here, 0.12), "%s: leaves the way at %s" % [junction.name, here])
				last = corner


func test_the_convoy_is_only_crossed_on_a_zebra_and_never_in_front_of_the_player() -> void:
	for junction in Junction.all:
		var map := WalkMap.open(junction.id)
		var convoys := map.crossings.filter(func(crossing: WalkMap.Crossing) -> bool: return crossing.convoy)
		equal(convoys.size(), 2, junction.name)
		for crossing: WalkMap.Crossing in convoys:
			check(absf(crossing.from.x) > 10.5, "%s: %.1f" % [junction.name, crossing.from.x])
		for x in range(-9, 10):
			check(not map.inside(Vector2(x, 0.0), 0.3), "%s: the lane at %d" % [junction.name, x])
