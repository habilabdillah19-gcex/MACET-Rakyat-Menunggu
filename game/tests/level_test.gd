extends TestSuite
## The shipped levels, including how hard they are for simulated players.

const GAMES := 40


func test_twenty_levels_move_from_front_to_back_while_the_convoy_grows() -> void:
	var catalog := LevelCatalog.load_file()
	equal(catalog.count(), 20)
	equal(catalog.get_level(1).convoy + catalog.get_level(1).escorts, 0)
	for id in range(2, 21):
		var now := catalog.get_level(id)
		var before := catalog.get_level(id - 1)
		check(now.distance > before.distance and now.convoy >= before.convoy and now.escorts >= before.escorts, "level %d" % id)


## Plays every case on all processor cores. A case is [level, timing error, power error, shoe].
func _win_rates(cases: Array) -> Array[float]:
	var wins := PackedInt32Array()
	wins.resize(cases.size() * GAMES)
	var play := func(n: int) -> void:
		var c: Array = cases[n / GAMES]
		var level: LevelDefinition = c[0]
		var round := ThrowRound.new(level, c[3])
		var bot := Bot.new(level, c[1], c[2], n % GAMES)
		bot.uses_horn = true
		while not round.finished:
			bot.act(round, 1.0 / 60.0)
			round.tick(1.0 / 60.0)
		wins[n] = int(round.hits >= level.required_hits)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, wins.size()))
	var rates: Array[float] = []
	for i in cases.size():
		rates.append(Array(wins.slice(i * GAMES, (i + 1) * GAMES)).reduce(func(a: int, b: int) -> int: return a + b) / float(GAMES))
	return rates


func test_difficulty_rises_and_stays_fair() -> void:
	var catalog := LevelCatalog.load_file()
	var ids: Array[int] = [1, 3, 5, 8, 11, 14, 16, 18, 20]
	var cases := []
	for id in ids:
		cases.append([catalog.get_level(id), 0.30, 0.08, ShoeType.all[0]])
		cases.append([catalog.get_level(id), 0.12, 0.035, ShoeType.all[0]])
	var rates := _win_rates(cases)
	var early: Array[float] = []
	var late: Array[float] = []
	for i in ids.size():
		print("      level %2d: beginner %3d %%, skilled %3d %%" % [ids[i], rates[i * 2] * 100, rates[i * 2 + 1] * 100])
		check(rates[i * 2 + 1] >= 0.75, "level %d is unfair even for a skilled player" % ids[i])
		if ids[i] <= 5:
			early.append(rates[i * 2])
		elif ids[i] > 15:
			late.append(rates[i * 2])
	check(early.min() > 0.85, "the first levels must welcome a beginner: %s" % [early])
	check(late.min() > 0.2 and late.max() < 0.9, "the last levels are a challenge for a beginner, not a wall: %s" % [late])


func test_every_shoe_is_worth_taking() -> void:
	var catalog := LevelCatalog.load_file()
	var cases := []
	for id: int in [5, 11, 17]:
		for shoe in ShoeType.all:
			cases.append([catalog.get_level(id), 0.12, 0.035, shoe])
	var rates := _win_rates(cases)
	for i in cases.size():
		check(rates[i] >= 0.65, "%s on level %d: %.2f" % [cases[i][3].name, cases[i][0].id, rates[i]])


func test_every_level_has_its_own_mission_and_neighbours_differ() -> void:
	var catalog := LevelCatalog.load_file()
	var kinds := {}
	for id in range(1, 21):
		var level := catalog.get_level(id)
		check(level.mission.text().length() <= 44, level.mission.text())
		kinds[level.mission.kind] = true
		if id > 1:
			check(level.mission.kind != catalog.get_level(id - 1).mission.kind, "level %d repeats the mission" % id)
		if level.mission.kind == Mission.Kind.UMBRELLA:
			check(level.umbrella_share > 0.0, "level %d has no umbrella" % id)
	equal(kinds.size(), Mission.Kind.size(), "every kind is used")


## A player who never errs must be able to do the missions that depend on aim alone.
func test_missions_are_possible() -> void:
	var catalog := LevelCatalog.load_file()
	for id in range(1, 21):
		var level := catalog.get_level(id)
		var kind := level.mission.kind
		if kind in [Mission.Kind.UMBRELLA, Mission.Kind.DOUBLE]:
			continue
		var done := false
		for game in 6:
			var round := ThrowRound.new(level)
			var bot := Bot.new(level, 0.0, 0.0, game, 2.1 if kind == Mission.Kind.BULLSEYE else 1.05)
			bot.hammers_horn = kind == Mission.Kind.CROWD
			while not round.finished:
				bot.act(round, 1.0 / 60.0)
				round.tick(1.0 / 60.0)
			done = done or (round.hits >= level.required_hits and level.mission.done(round))
		check(done, "level %d: %s" % [id, level.mission.text()])
