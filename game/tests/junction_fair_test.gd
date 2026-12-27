extends TestSuite
## How hard the other junctions are for simulated players. Thamrin is in level_test.


## Early, middle and last levels of the four other junctions, for the same simulated players as in level_test.
func test_every_junction_is_fair() -> void:
	var catalog := LevelCatalog.load_file()
	var cases := []
	for junction in Junction.all.slice(1):
		for id: int in [5, 14, 20]:
			cases.append(junction.adapt(catalog.get_level(id)))
	var wins := PackedInt32Array()
	wins.resize(cases.size() * 80)
	var play := func(n: int) -> void:
		var level: LevelDefinition = cases[n / 80]
		var round := ThrowRound.new(level)
		var skilled := n % 80 < 40
		var bot := Bot.new(level, 0.12 if skilled else 0.30, 0.035 if skilled else 0.08, n % 40)
		bot.uses_horn = true
		while not round.finished and not round.goal_reached():
			bot.act(round, 1.0 / 60.0)
			round.tick(1.0 / 60.0)
		wins[n] = int(round.hits >= level.required_hits)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, wins.size()))
	for i in cases.size():
		var rates: Array[float] = []
		for start: int in [i * 80, i * 80 + 40]:
			rates.append(Array(wins.slice(start, start + 40)).count(1) / 40.0)
		print("      %-11s level %2d: beginner %3d %%, skilled %3d %%" % [Junction.all[1 + i / 3].id, cases[i].id, rates[1] * 100, rates[0] * 100])
		check(rates[0] >= 0.7, "unfair even for a skilled player")
		check(rates[1] >= (0.85 if cases[i].id <= 5 else 0.2), "a wall for a beginner")
