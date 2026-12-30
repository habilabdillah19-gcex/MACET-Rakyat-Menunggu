extends TestSuite
## The parts of a person on the street: character, feelings, memory, senses, balance, gait and plans.

const DT := 1.0 / 60.0


func test_no_two_people_are_alike_but_everybody_stays_who_they_are() -> void:
	var reactions := {}
	var speeds := {}
	for number in 50:
		var one := Persona.new(number)
		var again := Persona.new(number)
		equal(one.reaction, again.reaction, "person %d" % number)
		check(one.reaction > 0.15 and one.reaction < 0.65 and one.speed > 0.9 and one.speed < 1.7, "like a human being")
		reactions[snappedf(one.reaction, 0.001)] = true
		speeds[snappedf(one.speed, 0.001)] = true
	check(reactions.size() > 40 and speeds.size() > 40, "%d and %d different" % [reactions.size(), speeds.size()])


func test_feelings_fade_and_push_each_other_away() -> void:
	var mood := Mood.new(Persona.new(3))
	mood.feel(Mood.Feeling.ANGER, 0.8)
	var angry := mood.anger
	mood.feel(Mood.Feeling.JOY, 0.9)
	check(mood.anger < angry * 0.5, "nobody is glad and furious at once")
	for i in 60 * 30:
		mood.tick(DT, 0.0)
	check(mood.joy < 0.02, "joy ends")


func test_walking_tires_and_rest_helps() -> void:
	var mood := Mood.new(Persona.new(4))
	for i in 60 * 60:
		mood.tick(DT, 1.0, 1.0)
	var worn := mood.tired
	check(worn > 0.1, "%.2f after a minute" % worn)
	for i in 60 * 60:
		mood.tick(DT, 0.0)
	check(mood.tired < worn * 0.5, "rested")


func test_a_feeling_jumps_over_to_the_neighbours() -> void:
	var mood := Mood.new(Persona.new(5))
	for i in 120:
		mood.catch_from(Vector3(0.9, 0.0, 0.0), DT)
	check(mood.joy > 0.05, "%.2f" % mood.joy)


func test_eyes_see_ahead_and_only_movement_at_the_side() -> void:
	var ahead := Vector3(0.0, 0.0, -1.0)
	check(Senses.sees(Vector3.ZERO, ahead, Vector3(0.0, 0.0, -10.0)) > 0.8)
	equal(Senses.sees(Vector3.ZERO, ahead, Vector3(0.0, 0.0, 10.0), 9.0), 0.0, "behind")
	var side := Vector3(9.0, 0.0, -4.0)
	check(Senses.sees(Vector3.ZERO, ahead, side, 5.0) > 2.0 * Senses.sees(Vector3.ZERO, ahead, side), "a movement catches the eye")


func test_time_to_collision() -> void:
	near(Senses.time_to_collision(Vector2(10.0, 0.0), Vector2(-5.0, 0.0), 1.0), 1.8, 0.001)
	equal(Senses.time_to_collision(Vector2(10.0, 3.0), Vector2(-5.0, 0.0), 1.0), INF, "goes by")
	equal(Senses.time_to_collision(Vector2(10.0, 0.0), Vector2(5.0, 0.0), 1.0), INF, "goes away")
	check(Senses.urgency(0.8, 5.0, 6.0, 1.0) > Senses.urgency(2.5, 5.0, 6.0, 1.0))


func test_what_repeats_stops_being_news() -> void:
	var recall := Recall.new()
	var horn := Happening.make(Happening.Kind.HORN, Vector3.ZERO)
	for i in 5:
		recall.keep(horn, float(i))
	check(recall.news(Happening.Kind.HORN, 5.0) < 0.2, "used to it")
	equal(recall.news(Happening.Kind.THUD, 5.0), 1.0)
	equal(recall.news(Happening.Kind.HORN, 5.0 + Recall.SPAN * 2.0), 1.0, "forgotten")
	for i in 50:
		recall.keep(horn, 9.0)
	check(recall.size() <= Recall.MOST)


## At any picture rate a push tips them over a little, a step helps, and they stand straight again.
func test_a_push_is_caught() -> void:
	for rate: float in [20.0, 60.0]:
		var balance := Balance.new()
		balance.push(Vector2(0.0, 3.5))
		var most := 0.0
		var steps := 0
		for i in int(rate * 3.0):
			balance.tick(1.0 / rate)
			most = maxf(most, balance.lean.length())
			steps += int(balance.step() != Vector2.ZERO)
		check(most > Balance.STEP_FROM and most <= Balance.MOST + 0.001, "%.2f at %d" % [most, rate])
		check(steps >= 1 and steps <= 3, "%d steps" % steps)
		check(balance.quiet(), "stands again")
	var little := Balance.new()
	little.push(Vector2(0.6, 0.0))
	for i in 60:
		little.tick(DT)
		equal(little.step(), Vector2.ZERO, "a nudge needs no step")


func test_a_body_has_momentum() -> void:
	var gait := Gait.new()
	var most_pull := 0.0
	var most_turn := 0.0
	for i in 60 * 24:
		var before := gait.velocity
		var facing := gait.heading
		# Off, sharp round, stop, back.
		var wanted: Vector2 = [Vector2(0.0, 1.4), Vector2(-1.4, 0.0), Vector2.ZERO, Vector2(0.3, -1.2)][i / 180 % 4]
		gait.tick(DT, wanted)
		if gait.speed() > 0.3 and before.length() > 0.3:
			most_pull = maxf(most_pull, (gait.velocity - before).length() / DT)
			check(gait.velocity.normalized().dot(gait.forward()) > 0.85, "goes where it looks")
		most_turn = maxf(most_turn, absf(wrapf(gait.heading - facing, -PI, PI)) / DT)
	check(most_pull < 4.2, "%.1f m/s²" % most_pull)
	check(most_turn <= Gait.TURNS + 0.01, "%.1f rad/s" % most_turn)


func test_people_lean_into_a_start_and_a_bend() -> void:
	var gait := Gait.new()
	for i in 30:
		gait.tick(DT, Vector2(0.0, 1.5))
	check(gait.lean.y > 0.03, "forwards %.3f" % gait.lean.y)
	for i in 120:
		gait.tick(DT, Vector2(0.0, 1.5))
	for i in 20:
		gait.tick(DT, Vector2(1.5, 0.0))
	check(absf(gait.lean.x) > 0.02, "to the side %.3f" % gait.lean.x)


## Twelve people on a ring, everybody wants to go straight across.
func test_people_make_way_for_each_other() -> void:
	for count: int in [2, 6, 12]:
		var all: Array[Gait] = []
		var goals: Array[Vector2] = []
		for i in count:
			var gait := Gait.new()
			gait.place = Vector2.from_angle(TAU * i / count + 0.02 * i) * 5.0
			gait.heading = atan2(-gait.place.x, -gait.place.y)
			goals.append(-gait.place)
			all.append(gait)
		var nearest := INF
		for frame in 60 * 25:
			var wishes: Array[Vector2] = []
			for i in count:
				var others: Array[Steering.Other] = []
				for k in count:
					if k != i and all[k].place.distance_to(all[i].place) < 4.0:
						var other := Steering.Other.new()
						other.place = all[k].place
						other.velocity = all[k].velocity
						other.radius = 0.3
						if all[k].speed() < 0.05:
							other.ours = 1.0
						others.append(other)
				var wanted := (goals[i] - all[i].place).limit_length(1.3)
				# A little to the right, or two people would stand in front of each other for ever.
				wishes.append(Steering.clear(all[i].place, all[i].velocity, wanted.rotated(0.05), 0.3, 1.5, others, DT) if wanted.length() > 0.2 else Vector2.ZERO)
			for i in count:
				all[i].tick(DT, wishes[i])
				for k in i:
					nearest = minf(nearest, all[i].place.distance_to(all[k].place))
		var there := 0
		for i in count:
			there += int(all[i].place.distance_to(goals[i]) < 0.6)
		equal(there, count, "%d people get across" % count)
		check(nearest > 0.42, "%d people: %.2f m" % [count, nearest])


func test_everybody_has_plans_of_their_own() -> void:
	var seen := {}
	var firsts := {}
	for number in 40:
		var persona := Persona.new(number)
		var plan := Errand.new(persona, number)
		var mood := Mood.new(persona)
		var around := Errand.Around.new()
		around.can_cross = true
		around.can_leave = true
		around.has_friend = number % 3 == 0
		for i in 8:
			around.here = 40.0 * i
			var kind := plan.next(mood, around)
			seen[kind] = true
			if i == 0:
				firsts[kind] = true
			check(kind != Errand.Kind.CHAT or around.has_friend, "nobody talks to the air")
	equal(seen.size(), Errand.Kind.LEAVE + 1, "everything happens on foot")
	check(firsts.size() >= 4, "not all start with the same")


func test_plans_follow_what_goes_on() -> void:
	var watching := 0
	var resting := 0
	for number in 40:
		var persona := Persona.new(number)
		var mood := Mood.new(persona)
		var around := Errand.Around.new()
		around.convoy = 1.0
		watching += int(Errand.new(persona, number).next(mood, around) == Errand.Kind.WATCH)
		around.convoy = 0.0
		mood.tired = 1.0
		resting += int(Errand.new(persona, number).next(mood, around) == Errand.Kind.SHADE)
	check(watching > 30, "%d of 40 watch the convoy" % watching)
	check(resting > 25, "%d of 40 tired people look for shade" % resting)


## Whatever the traffic does afterwards, the promise must hold.
func test_the_free_time_of_the_lane_is_never_promised_in_vain() -> void:
	var walks := 0
	for number: int in [1, 5, 8, 14, 17, 20]:
		var level := LevelCatalog.load_file().get_level(number)
		var round := ThrowRound.new(level)
		var traffic := Traffic.new()
		traffic.restart()
		var promised := {}
		for x: float in [-25.0, -11.4, 18.0, 21.4]:
			promised[x] = 0.0
		var now := 0.0
		for i in 60 * 60:
			round.tick(DT)
			now += DT
			traffic.follow(round, level, DT)
			for x: float in promised:
				for one in traffic.vehicles:
					if absf(one.x - x) < one.half_length + 0.5:
						check(now >= promised[x], "level %d: a car %.2f s early at %.1f" % [number, promised[x] - now, x])
				promised[x] = maxf(promised[x], now + traffic.clear_for(x))
				walks += int(traffic.walks(x, 4.0))
	check(walks > 500, "people do get to cross: %d" % walks)


func test_the_grid_finds_everybody_near() -> void:
	var grid := CrowdGrid.new()
	var places: Array[Vector2] = []
	for i in 60:
		places.append(Vector2(fmod(i * 7.3, 20.0) - 10.0, fmod(i * 3.1, 14.0) - 7.0))
		grid.put(i, Vector2.ZERO)
		grid.put(i, places[i])
	for i in 60:
		var found := grid.around(places[i], 2.0)
		for k in 60:
			if places[k].distance_to(places[i]) < 2.0:
				check(k in found, "%d misses %d" % [i, k])
	check(grid.around(Vector2(0.0, 0.0), 2.0).size() < 40, "and not all of them")
