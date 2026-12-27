extends TestSuite
## The rules of one round.

const Kind := ThrowRound.MoverKind
const Outcome := ThrowRound.Outcome
const DT := 1.0 / 120.0


func _with_target_at(x: float, level: LevelDefinition, shoe := ShoeType.all[0]) -> ThrowRound:
	var round := ThrowRound.new(level, shoe)
	while round.movers.is_empty() or round.movers[0].x < x:
		round.tick(DT)
	return round


func _throw(round: ThrowRound, level: LevelDefinition, power: float) -> ThrowRound.Result:
	var results: Array[ThrowRound.Result] = []
	round.resolved.connect(results.append)
	check(round.begin_charge(), "cannot charge")
	var t := 0.0
	while t < power * level.charge_seconds * round.shoe.charge_factor - 0.004:
		round.tick(DT)
		t += DT
	check(round.release(), "cannot release")
	for i in 600:
		if results.is_empty():
			round.tick(DT)
	equal(results.size(), 1, "one throw gives one result")
	return results[0]


## Metres the car drives between the start of the charge and the hit.
func _lead(level: LevelDefinition, power: float) -> float:
	return level.speed * (power * level.charge_seconds + ThrowPhysics.time_to(level.distance, power))


func _find(round: ThrowRound, kind: Kind) -> ThrowRound.Mover:
	for m in round.movers:
		if m.kind == kind:
			return m
	return null


func test_power_for_hits_the_requested_point() -> void:
	for distance: float in [12.0, 20.0, 30.0]:
		var power := ThrowPhysics.power_for(distance, 1.0)
		check(power > 0.05 and power < 0.95, "%s m needs power %s" % [distance, power])
		var p := ThrowPhysics.position(power, ThrowPhysics.time_to(distance, power))
		near(p.y, 1.0, 0.01)
		near(p.x, distance, 0.01)


func test_right_power_and_timing_hits_the_car() -> void:
	var l := Make.level()
	var power := ThrowPhysics.power_for(l.distance, 1.0)
	var round := _with_target_at(-_lead(l, power), l)
	var r := _throw(round, l, power)
	equal([r.outcome, r.points, round.score, round.shoes_left], [Outcome.HIT, 100, 100, 3])


func test_through_the_roof_is_worth_more() -> void:
	var l := Make.level()
	var power := ThrowPhysics.power_for(l.distance, 2.05)
	var r := _throw(_with_target_at(-_lead(l, power), l), l, power)
	equal([r.outcome, r.points], [Outcome.BULLSEYE, 250])


func test_misses_say_what_went_wrong() -> void:
	var l := Make.level()
	var good := ThrowPhysics.power_for(l.distance, 1.0)
	equal(_throw(_with_target_at(-_lead(l, 0.1), l), l, 0.1).outcome, Outcome.TOO_SHORT)
	equal(_throw(_with_target_at(-_lead(l, 0.8), l), l, 0.8).outcome, Outcome.TOO_FAR)
	equal(_throw(_with_target_at(-_lead(l, good) - 5.0, l), l, good).outcome, Outcome.TOO_EARLY)
	equal(_throw(_with_target_at(-_lead(l, good) + 5.0, l), l, good).outcome, Outcome.TOO_LATE)


func test_rapid_taps_throw_one_shoe_at_a_time() -> void:
	var l := Make.level()
	var round := ThrowRound.new(l)
	var thrown := 0
	for i in 10:
		round.begin_charge()
		if round.release():
			thrown += 1
	equal([thrown, round.shoes_left], [1, l.shoes - 1])


func test_meter_rises_and_falls_back() -> void:
	var l := Make.level()
	var round := ThrowRound.new(l)
	round.begin_charge()
	for expected: float in [0.5, 1.0, 0.5]:
		round.tick(l.charge_seconds / 2.0)
		near(round.power(), expected, 0.02)


func test_open_umbrella_protects_the_roof_except_from_the_boot() -> void:
	for shoe: ShoeType in [ShoeType.all[0], ShoeType.all[ShoeType.Kind.BOOT]]:
		var l := Make.level()
		l.umbrella_share = 1.0
		var power := ThrowPhysics.power_for(l.distance, 2.05)
		var lead := l.speed * (power * l.charge_seconds * shoe.charge_factor + ThrowPhysics.time_to(l.distance, power))
		var r := _throw(_with_target_at(-lead, l, shoe), l, power)
		equal(r.success(), shoe.pierces_umbrella, shoe.name)
		equal(r.outcome == Outcome.BLOCKED, not shoe.pierces_umbrella, shoe.name)


func test_shoes_change_the_number_of_throws() -> void:
	var l := Make.level()
	l.shoes = 24
	var given := ShoeType.all.map(func(s: ShoeType) -> int: return ThrowRound.new(l, s).shoes_left - l.shoes)
	equal(given, [0, 12, -4, -4, 0, 0])


func test_horn_never_runs_out_but_the_convoy_gets_used_to_it() -> void:
	var l := Make.level()
	var quiet := _with_target_at(-9.0, l)
	var loud := _with_target_at(-9.0, l)
	for i in 50:
		check(loud.horn(), "it can always be heard")
	quiet.tick(1.85)
	loud.tick(1.85)
	check(loud.movers[0].x < quiet.movers[0].x - 1.5, "the convoy brakes")
	loud.horn()
	equal(loud.horn_time, 0.0, "no second brake right after the first")
	loud.tick(5.1)
	loud.horn()
	check(loud.horn_time > 0.0, "startled again after a quiet while")


## Throws at the moment the outrider will be, or will not be, in front of the car's centre.
func _throw_past_outrider(height: float, covered: bool) -> Outcome:
	var l := Make.level()
	l.escorts = 1
	l.passes = 40
	var power := ThrowPhysics.power_for(l.distance, height)
	var lead := _lead(l, power)
	var round := ThrowRound.new(l)
	for tries in 40:
		while _find(round, Kind.TARGET) == null or _find(round, Kind.TARGET).x < -lead:
			round.tick(DT)
		# Looks ahead in a second, identical round.
		var future := ThrowRound.new(l)
		while future.passes_started < round.passes_started:
			future.tick(DT)
		# The shoe passes the rider a moment before it reaches the car.
		while _find(future, Kind.TARGET).x < -0.7:
			future.tick(DT)
		var gap := absf(_find(future, Kind.ESCORT).x)
		if gap < 0.5 if covered else gap > 1.8:
			return _throw(round, l, power).outcome
		while _find(round, Kind.TARGET) != null:
			round.tick(DT)
	check(false, "the outrider never got there")
	return Outcome.TOO_LATE


func test_escort_rider_catches_only_low_throws() -> void:
	equal(_throw_past_outrider(0.3, true), Outcome.GUARDED)
	equal(_throw_past_outrider(0.3, false), Outcome.HIT)
	equal(_throw_past_outrider(1.4, true), Outcome.HIT, "over the helmet")


func test_only_the_official_and_his_escort_pass() -> void:
	var l := Make.level()
	l.convoy = 2
	l.escorts = 1
	var round := ThrowRound.new(l)
	while round.movers.is_empty():
		round.tick(DT)
	var kinds := round.movers.map(func(m: ThrowRound.Mover) -> int: return m.kind)
	kinds.sort()
	equal(kinds, [Kind.TARGET, Kind.CONVOY, Kind.CONVOY, Kind.ESCORT])


func test_the_drawn_line_ends_where_the_shoe_ends() -> void:
	var seen := {}
	for shoe in ShoeType.all:
		for step in range(1, 20):
			var l := Make.level()
			var power := step * 0.05
			var lead := l.speed * (power * l.charge_seconds * shoe.charge_factor + ThrowPhysics.time_to(l.distance, power))
			var round := _with_target_at(-lead, l, shoe)
			var results: Array[ThrowRound.Result] = []
			round.resolved.connect(results.append)
			round.begin_charge()
			while round.power() < power - 0.003:
				round.tick(DT)
			round.release()
			var end := round.aim(round.aim_power())
			while results.is_empty():
				round.tick(DT)
			var name := "%s at %.2f" % [shoe.name, power]
			near(results[0].z, end.z, 0.15, name)
			near(results[0].y, end.y, 0.15, name)
			equal(results[0].success(), end.on_target, name)
			equal(results[0].outcome == Outcome.BULLSEYE, end.through_roof, name)
			seen[results[0].outcome] = true
	check(seen.has(Outcome.HIT) and seen.has(Outcome.BULLSEYE) and seen.has(Outcome.TOO_SHORT), "covers hits and misses")


func test_some_shoes_earn_more() -> void:
	for c: Array in [[ShoeType.Kind.CLOG, 1.0, 150], [ShoeType.Kind.HEEL, 2.05, 500], [ShoeType.Kind.LOAFER, 1.0, 100]]:
		var l := Make.level()
		var shoe: ShoeType = ShoeType.all[c[0]]
		var power := ThrowPhysics.power_for(l.distance, c[1])
		var lead := l.speed * (power * l.charge_seconds * shoe.charge_factor + ThrowPhysics.time_to(l.distance, power))
		equal(_throw(_with_target_at(-lead, l, shoe), l, power).points, c[2], shoe.name)


func test_result_does_not_depend_on_frame_rate() -> void:
	var scores: Array = []
	for dt: float in [1.0 / 60.0, 1.0 / 20.0]:
		var l := Make.level()
		var power := ThrowPhysics.power_for(l.distance, 1.0)
		var round := ThrowRound.new(l)
		while round.movers.is_empty() or round.movers[0].x < -_lead(l, power):
			round.tick(DT)
		round.begin_charge()
		for i in roundi(0.4 / dt):
			round.tick(dt)
		round.release()
		for i in roundi(4.0 / dt):
			round.tick(dt)
		scores.append([round.score, round.shoes_left])
	equal(scores[0], scores[1])


func test_a_shoe_knocks_the_umbrella_down_for_the_rest_of_the_pass() -> void:
	var level := Make.level()
	level.umbrella_share = 0.8
	var round := ThrowRound.new(level)
	var player := Bot.new(level, 0.0, 0.0, 1, 2.1)
	while round.umbrellas == 0 and not round.finished:
		player.act(round, 1.0 / 60.0)
		round.tick(1.0 / 60.0)
	equal(round.umbrellas, 1)
	var car := round.movers[0]
	while car in round.movers:
		check(not car.umbrella_open, "stays down")
		round.tick(DT)
