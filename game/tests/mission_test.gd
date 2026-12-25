extends TestSuite
## Every level has its own mission. Stars: one for passing, one for the mission, one for spare shoes.

const DT := 1.0 / 120.0
const Kind := Mission.Kind


func _mission(kind: Mission.Kind, count: int) -> Mission:
	return Mission.new(kind, count)


func test_missions_read_the_right_number_from_the_round() -> void:
	var round := ThrowRound.new(Make.level())
	round.best_combo = 3
	round.bullseyes = 1
	round.umbrellas = 2
	round.crowds_started = 1
	round.best_pass_hits = 2
	check(_mission(Kind.COMBO, 3).done(round) and not _mission(Kind.COMBO, 4).done(round), "combo")
	check(_mission(Kind.BULLSEYE, 1).done(round) and not _mission(Kind.BULLSEYE, 2).done(round), "bullseye")
	check(_mission(Kind.UMBRELLA, 2).done(round) and not _mission(Kind.UMBRELLA, 3).done(round), "umbrella")
	check(_mission(Kind.CROWD, 1).done(round) and not _mission(Kind.CROWD, 2).done(round), "crowd")
	check(_mission(Kind.DOUBLE, 2).done(round) and not _mission(Kind.DOUBLE, 3).done(round), "two in one pass")


func test_limits_are_kept_until_they_are_passed() -> void:
	var round := ThrowRound.new(Make.level())
	round.misses = 1
	round.passes_started = 4
	check(_mission(Kind.CLEAN, 1).done(round) and not _mission(Kind.CLEAN, 0).done(round), "misses")
	check(_mission(Kind.EARLY, 4).done(round) and not _mission(Kind.EARLY, 3).done(round), "passes")


func test_round_counts_misses_and_bullseyes() -> void:
	var level := Make.level()
	var round := ThrowRound.new(level)
	round.begin_charge()
	round.release()
	while round.flying:
		round.tick(DT)
	equal(round.misses, 1)
	var player := Bot.new(level, 0.0, 0.0, 1, 2.1)
	while not round.finished:
		player.act(round, 1.0 / 60.0)
		round.tick(1.0 / 60.0)
	check(round.bullseyes > 0, "the bot aims for the roof")


func test_two_hits_on_the_same_car_are_counted() -> void:
	var level := Make.level()
	level.speed = 2.0
	level.charge_seconds = 0.6
	var round := ThrowRound.new(level)
	var power := ThrowPhysics.power_for(level.distance, 1.0)
	while round.hits < 2 and not round.finished:
		var near_enough := false
		for m in round.movers:
			near_enough = near_enough or absf(m.x + level.speed * 1.2) < 1.0 or absf(m.x) < 1.0
		if near_enough and round.can_charge():
			round.begin_charge()
		if round.charging and round.power() >= power:
			round.release()
		round.tick(DT)
	equal(round.best_pass_hits, 2)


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


func test_stars_need_a_pass() -> void:
	var lost := Make.playing()
	Make.finish(lost, false)
	equal(lost.result.stars, 0)
	var won := Make.playing()
	won.level.mission = _mission(Kind.COMBO, 2)
	Make.finish(won, true)
	equal(won.result.stars, 3, "passed, two in a row, two shoes left")
	check(won.result.mission_done)
	equal(won.progress.stars(2), 3)


func test_missed_mission_costs_its_star() -> void:
	var s := Make.playing()
	s.level.mission = _mission(Kind.CROWD, 1)
	Make.finish(s, true)
	check(s.result.passed and not s.result.mission_done)
	equal(s.result.stars, 2)


func test_best_stars_are_kept_and_saved() -> void:
	var p := LevelProgress.new(null, 3)
	p.record(1, 500, true, 3)
	p.record(1, 600, true, 1)
	equal(p.stars(1), 3)
	equal(LevelProgress.new(JSON.parse_string(JSON.stringify(p.to_save())), 3).stars(1), 3)
	equal(LevelProgress.new({"schemaVersion": 1, "maxUnlockedLevel": 2}, 3).stars(1), 1, "a passed level in an older save")
