extends TestSuite
## Hawkers wander through the queue, so a shoe can hit one. That costs points, and never hurts anybody.

const DT := 1.0 / 60.0
## Minutes of wandering that a share of the time is taken from.
const SEEDS := 40


func _level(hawkers := 2, metres := 14.0) -> LevelDefinition:
	var level := Make.level(5)
	level.hawkers = hawkers
	level.distance = metres
	level.shoes = 60
	level.required_hits = 60
	return level


## Waits until a hawker stands in the line of the throw.
func _wait_for_hawker(round: ThrowRound) -> HawkerWalk:
	for i in 60 * 240:
		for hawker in round.hawkers:
			if absf(hawker.place.x) < 0.12:
				return hawker
		round.tick(DT)
	check(false, "no hawker came by")
	return null


## Throws so that the shoe is at this height when it is above the hawker.
func _throw_at(round: ThrowRound, height: float, metres: float) -> ThrowRound.Result:
	var got := [null]
	round.resolved.connect(func(r: ThrowRound.Result) -> void: got[0] = r)
	round.begin_charge()
	var power := ThrowPhysics.power_for(metres - HawkerWalk.CROSSING, height)
	while round.power() < power:
		round.tick(1.0 / 240.0)
	round.release()
	while got[0] == null:
		round.tick(1.0 / 240.0)
	return got[0]


func test_two_hawkers_are_in_every_level() -> void:
	for id: int in [1, 20]:
		equal(ThrowRound.new(LevelCatalog.load_file().get_level(id)).hawkers.size(), 2)


func test_a_shoe_that_hits_a_hawker_costs_points_and_the_combo() -> void:
	var round := ThrowRound.new(_level())
	var hawker := _wait_for_hawker(round)
	hawker.linger(5.0)
	round.score = 200
	round.combo = 3
	round.movers.clear()
	var shoes := round.shoes_left
	var result := _throw_at(round, 1.3, 14.0)
	equal(result.outcome, ThrowRound.Outcome.HAWKER)
	check(not result.success())
	equal([round.score, round.combo, round.hits, round.shoes_left], [150, 0, 0, shoes - 1])
	equal(result.points, -50)
	check(hawker.upset(), "he shows that he is not amused")


func test_the_score_does_not_go_below_zero() -> void:
	var round := ThrowRound.new(_level())
	_wait_for_hawker(round).linger(5.0)
	round.movers.clear()
	equal(_throw_at(round, 1.3, 14.0).points, 0)
	equal(round.score, 0)


func test_a_high_throw_goes_over_him() -> void:
	var round := ThrowRound.new(_level())
	_wait_for_hawker(round).linger(5.0)
	round.movers.clear()
	check(_throw_at(round, 2.5, 14.0).outcome != ThrowRound.Outcome.HAWKER)


## He goes back to the side, so the same shoe does not find him twice.
func test_after_a_hit_he_keeps_away_for_a_while() -> void:
	var round := ThrowRound.new(_level(1))
	var hawker := _wait_for_hawker(round)
	hawker.linger(5.0)
	round.movers.clear()
	_throw_at(round, 1.3, 14.0)
	for i in 180:
		round.tick(DT)
	for i in 60 * 9:
		round.tick(DT)
		if absf(hawker.place.x) < 0.8:
			check(false, "back in the line after %.1f s" % (3.0 + i * DT))
			return


func test_the_line_is_not_green_when_a_hawker_is_in_the_way() -> void:
	var round := ThrowRound.new(_level(2, 18.0))
	var outcome := [null]
	round.resolved.connect(func(r: ThrowRound.Result) -> void: outcome[0] = r)
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var met := 0
	var greens := 0
	for n in 58:
		while not round.can_charge():
			round.tick(DT)
		# Every second throw is made while somebody walks by.
		if n % 2 == 0:
			_wait_for_hawker(round)
		round.begin_charge()
		var until := random.randf_range(0.3, 1.1)
		var held := 0.0
		while held < until or (n % 2 == 1 and not round.will_hit() and held < 60.0):
			round.tick(DT)
			held += DT
		var promised := round.will_hit()
		outcome[0] = null
		round.release()
		while outcome[0] == null:
			round.tick(DT)
		greens += int(promised)
		met += int(outcome[0].outcome == ThrowRound.Outcome.HAWKER)
		equal(outcome[0].success(), promised, "throw %d" % n)
	check(met >= 2 and greens >= 10, "%d hawkers hit, %d times green" % [met, greens])


## Seconds in the line of the throw, as a share of the time.
func _in_the_way(level: LevelDefinition) -> float:
	var count := 0
	for seed in SEEDS:
		var round := ThrowRound.new(level)
		round.wander(seed + 1)
		for i in 60 * 60:
			round.stroll(DT)
			var close := 0
			for hawker in round.hawkers:
				close += int(absf(hawker.place.x) < 1.2)
				count += int(absf(hawker.place.x) < HawkerWalk.HALF_WIDTH + 0.14)
			check(close < 2, "only one at a time in front")
	return count / (SEEDS * 3600.0)


func test_how_often_they_are_in_the_way() -> void:
	equal(_in_the_way(_level(0)), 0.0, "never in the first levels")
	var one := _in_the_way(_level(1))
	var two := _in_the_way(_level(2))
	check(one > 0.03 and one < 0.16, "one hawker: %.3f" % one)
	check(two > one and two < 0.25, "two hawkers: %.3f" % two)


func test_they_come_into_the_game_step_by_step() -> void:
	var catalog := LevelCatalog.load_file()
	for id in range(1, 21):
		equal(catalog.get_level(id).hawkers, 0 if id < 3 else 1 if id < 9 else 2, "level %d" % id)
	check("songan" in catalog.get_level(3).new_threat, "level 3 says so")


func test_they_are_in_the_way_more_with_every_level() -> void:
	var catalog := LevelCatalog.load_file()
	var shares: Array[float] = []
	for id: int in [3, 6, 9, 12, 16, 20]:
		shares.append(_in_the_way(catalog.get_level(id)))
	print("      share of the time in the line: %s" % [shares])
	for i in range(1, shares.size()):
		check(shares[i] > shares[i - 1], "more often than before: %s" % [shares])
	check(shares[-1] > 0.3 and shares[-1] < 0.6, "the last level leaves gaps: %.2f" % shares[-1])


func test_a_pole_with_goods_stops_a_throw_that_would_go_over_a_head() -> void:
	for nerve: float in [0.0, 1.0]:
		var level := _level()
		level.hawker_nerve = nerve
		var round := ThrowRound.new(level)
		_wait_for_hawker(round).linger(5.0)
		round.movers.clear()
		equal(_throw_at(round, 2.4, 14.0).outcome == ThrowRound.Outcome.HAWKER, nerve == 1.0, "nerve %.0f" % nerve)


func test_they_wander_at_random() -> void:
	var places := []
	for seed: int in [1, 1, 2]:
		var round := ThrowRound.new(_level())
		round.wander(seed)
		for i in 60 * 40:
			round.stroll(DT)
		places.append(round.hawkers[0].place)
	equal(places[0], places[1], "the same walk for the same number")
	check(places[0].distance_to(places[2]) > 0.05, "another walk for another one")


## Waiting at the start grid already moves them, so no attempt is like the one before.
func test_they_walk_before_the_round_starts() -> void:
	var session := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 2})
	session.start_level(2)
	var before := session.round.hawkers[0].place
	for i in 60 * 8:
		session.tick(DT)
	check(before.distance_to(session.round.hawkers[0].place) > 0.5)
	session.begin()
	session.pause()
	before = session.round.hawkers[0].place
	session.tick(1.0)
	equal(session.round.hawkers[0].place, before, "not in a pause")
