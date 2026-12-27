extends TestSuite
## The shipped levels, including how hard they are for simulated players.

const GAMES := 24


func test_twenty_levels_move_from_front_to_back_while_the_convoy_grows() -> void:
	var catalog := LevelCatalog.load_file()
	equal(catalog.count(), 20)
	equal(catalog.get_level(1).convoy + catalog.get_level(1).escorts, 0)
	for id in range(2, 21):
		var now := catalog.get_level(id)
		var before := catalog.get_level(id - 1)
		check(now.distance > before.distance and now.convoy >= before.convoy and now.escorts >= before.escorts, "level %d" % id)


func test_every_level_makes_the_throw_harder() -> void:
	var catalog := LevelCatalog.load_file()
	for id in range(2, 21):
		var now := catalog.get_level(id)
		var before := catalog.get_level(id - 1)
		check(now.charge_seconds < before.charge_seconds and now.speed > before.speed and now.hawker_nerve >= before.hawker_nerve, "level %d" % id)


## Throws per hit in the last call of _win_rates, one number for every case.
var _effort: Array[float] = []


## Plays every case on all processor cores. A case is [level, timing error, power error, shoe].
func _win_rates(cases: Array) -> Array[float]:
	var wins := PackedInt32Array()
	wins.resize(cases.size() * GAMES)
	var thrown := PackedFloat32Array()
	thrown.resize(wins.size())
	var play := func(n: int) -> void:
		var c: Array = cases[n / GAMES]
		var level: LevelDefinition = c[0]
		var round := ThrowRound.new(level, c[3])
		var bot := Bot.new(level, c[1], c[2], n % GAMES)
		bot.uses_horn = true
		while not round.finished and not round.goal_reached():
			bot.act(round, 1.0 / 60.0)
			round.tick(1.0 / 60.0)
		wins[n] = int(round.hits >= level.required_hits)
		thrown[n] = float(level.shoes + c[3].extra_throws - round.shoes_left) / maxi(round.hits, 1)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(play, wins.size()))
	var rates: Array[float] = []
	_effort.clear()
	for i in cases.size():
		_effort.append(Array(thrown.slice(i * GAMES, (i + 1) * GAMES)).reduce(func(a: float, b: float) -> float: return a + b) / GAMES)
		rates.append(Array(wins.slice(i * GAMES, (i + 1) * GAMES)).reduce(func(a: int, b: int) -> int: return a + b) / float(GAMES))
	return rates


## With four times the throws nearly everybody gets there in the end. What grows is the work for one hit.
func test_difficulty_rises_and_stays_fair() -> void:
	var catalog := LevelCatalog.load_file()
	var ids: Array[int] = [1, 3, 5, 8, 11, 14, 16, 18, 20]
	var cases := []
	for id in ids:
		cases.append([catalog.get_level(id), 0.30, 0.08, ShoeType.all[0]])
		cases.append([catalog.get_level(id), 0.12, 0.035, ShoeType.all[0]])
	var rates := _win_rates(cases)
	for i in ids.size():
		print("      level %2d: beginner %3d %% with %.1f throws a hit, skilled %3d %% with %.1f" % [ids[i], rates[i * 2] * 100, _effort[i * 2], rates[i * 2 + 1] * 100, _effort[i * 2 + 1]])
		check(rates[i * 2] >= 0.85 and rates[i * 2 + 1] >= 0.95, "level %d is unfair" % ids[i])
		check(_effort[i * 2] > _effort[i * 2 + 1] - 0.05, "level %d does not reward skill" % ids[i])
	check(_effort[-2] > _effort[0] * 1.3, "the last level asks more of a beginner than the first: %s" % [_effort])


func test_every_shoe_is_worth_taking() -> void:
	var catalog := LevelCatalog.load_file()
	var cases := []
	for id: int in [5, 11, 17]:
		for shoe in ShoeType.all:
			cases.append([catalog.get_level(id), 0.12, 0.035, shoe])
	var rates := _win_rates(cases)
	for i in cases.size():
		check(rates[i] >= 0.65, "%s on level %d: %.2f" % [cases[i][3].name, cases[i][0].id, rates[i]])


func test_start_grid_goes_from_the_front_row_to_the_last() -> void:
	var catalog := LevelCatalog.load_file()
	equal(catalog.get_level(1).grid_row(), 1)
	equal(catalog.get_level(20).grid_row(), LevelDefinition.GRID_ROWS)
	for i in range(2, 21):
		check(catalog.get_level(i).grid_row() >= catalog.get_level(i - 1).grid_row(), "level %d" % i)
