extends TestSuite
## Emosi Warga: the crowd's anger fills up, and the horn then lets everybody throw at once.

const DT := 1.0 / 120.0


func _until_target_is_near(round: ThrowRound) -> void:
	for i in 120 * 60:
		for m in round.movers:
			if m.kind == ThrowRound.MoverKind.TARGET and absf(m.x) < 1.0:
				return
		round.tick(DT)
	check(false, "the target never came")


func _angry_round(level: LevelDefinition) -> ThrowRound:
	var round := ThrowRound.new(level)
	_until_target_is_near(round)
	round.anger = 1.0
	return round


func _wait(round: ThrowRound, seconds: float) -> void:
	for i in int(seconds / DT):
		round.tick(DT)


func test_honking_makes_people_angry_but_not_faster_than_once_a_second() -> void:
	var round := ThrowRound.new(Make.level())
	round.horn()
	var once := round.anger
	check(once > 0.0, "the horn adds anger")
	for i in 20:
		round.horn()
	equal(round.anger, once, "hammering the horn")
	_wait(round, 1.1)
	round.horn()
	near(round.anger, once * 2.0, 0.001, "a second later")


func test_an_escaped_official_makes_people_angrier() -> void:
	var round := ThrowRound.new(Make.level())
	var escaped := [0]
	round.target_escaped.connect(func() -> void: escaped[0] += 1)
	while escaped[0] == 0:
		round.tick(DT)
	near(round.anger, ThrowRound.ANGER_PER_ESCAPE, 0.001)


func test_a_hit_makes_people_angrier_and_the_meter_stops_at_full() -> void:
	var level := Make.level()
	level.required_hits = 1
	var round := ThrowRound.new(level)
	round.anger = 0.95
	var player := Bot.new(level, 0.0, 0.0, 1)
	while round.hits == 0:
		player.act(round, 1.0 / 60.0)
		round.tick(1.0 / 60.0)
	equal([round.hits, round.anger], [1, 1.0])


func test_horn_at_full_anger_starts_a_shower_of_shoes() -> void:
	var round := _angry_round(Make.level())
	check(round.crowd_ready(), "ready")
	round.horn()
	equal(round.crowds_started, 1)
	equal(round.anger, 0.0, "the anger is spent")
	_wait(round, 1.0)
	check(not round.crowd_shoes.is_empty(), "shoes are in the air")


func test_shower_counts_as_one_hit_and_every_shoe_scores() -> void:
	var round := _angry_round(Make.level())
	round.horn()
	_wait(round, 4.0)
	equal(round.hits, 1, "one hit for the goal")
	equal(round.score, ThrowRound.CROWD_SHOES * ThrowRound.CROWD_SCORE)
	equal(round.shoes_left, 4, "the player's own shoes are untouched")
	check(round.crowd_shoes.is_empty(), "all landed")


func test_shower_waits_until_the_official_is_on_the_street() -> void:
	var round := ThrowRound.new(Make.level())
	round.anger = 1.0
	check(not round.crowd_ready())
	round.horn()
	equal(round.crowds_started, 0)
	equal(round.anger, 1.0, "nothing is wasted")


func test_shower_can_end_the_level_after_the_last_shoe_has_landed() -> void:
	var level := Make.level()
	level.required_hits = 1
	var round := _angry_round(level)
	round.shoes_left = 0
	round.horn()
	while round.hits == 0:
		round.tick(DT)
	check(not round.finished, "the rest of the shoes still fly")
	_wait(round, 4.0)
	check(round.finished, "then the level ends")


func test_an_angry_crowd_is_the_last_chance_when_the_shoes_are_gone() -> void:
	var round := _angry_round(Make.level())
	round.shoes_left = 0
	_wait(round, 0.1)
	check(not round.finished, "the horn can still save the level")
	round.anger = 0.5
	_wait(round, 0.1)
	check(round.finished, "without anger it is over")


func test_the_whole_shower_happens_in_view() -> void:
	for id: int in [2, 9, 15, 20]:
		var level := LevelCatalog.load_file().get_level(id)
		var round := ThrowRound.new(level)
		round.anger = 1.0
		while not round.crowd_ready():
			round.tick(DT)
		round.horn()
		while round.crowd_active():
			round.tick(DT)
			# The lane is about 0.6 times as wide on screen as it is far away.
			for m in round.movers:
				if m.kind == ThrowRound.MoverKind.TARGET and absf(m.x) > level.distance * 0.3 + 1.6:
					check(false, "level %d: out of view at %.1f m" % [id, m.x])
					return
		equal(round.score, ThrowRound.CROWD_SHOES * ThrowRound.CROWD_SCORE, "level %d" % id)
