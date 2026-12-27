extends TestSuite
## Replays 120 games that were recorded with the Unity version: same input, same results.
## The rules that came later (the angry crowd, umbrellas that fall, hawkers) are kept out of it, and the
## vehicles get the sizes of that time: an SUV, sedans and scooters.

const OLD_SIZES := {
	ThrowRound.MoverKind.TARGET: Vector3(2.42, 0.96, 1.72),
	ThrowRound.MoverKind.CONVOY: Vector3(2.42, 0.96, 1.48),
	ThrowRound.MoverKind.ESCORT: Vector3(0.95, 0.3, 1.65),
}

const THROWS_SINCE := 4
## Per level: metres per second of the convoy and seconds for the power meter, before levels got harder.
const OLD_SPEEDS: Array[float] = [3.6, 3.72, 3.83, 3.95, 4.06, 4.18, 4.29, 4.41, 4.53, 4.64, 4.76, 4.87, 4.99, 5.11, 5.22, 5.34, 5.45, 5.57, 5.68, 5.8]
const OLD_CHARGES: Array[float] = [2.0, 1.97, 1.95, 1.92, 1.89, 1.87, 1.84, 1.82, 1.79, 1.76, 1.74, 1.71, 1.68, 1.66, 1.63, 1.61, 1.58, 1.55, 1.53, 1.5]

## Games that are compared only until the shoe that knocks an umbrella down.
var _shorter := 0


func test_same_input_gives_the_unity_results() -> void:
	var games: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/unity_replays.json"))
	equal(games.size(), 120)
	for game: Dictionary in games:
		_replay(game, LevelCatalog.load_file().get_level(int(game.level)))
	print("      %d of 120 stop early at an umbrella" % _shorter)
	check(_shorter < 30, "too few games are compared to the end")


func _replay(game: Dictionary, level: LevelDefinition) -> void:
	var name := "level %d shoe %d" % [game.level, game.shoe]
	var draws: Array = game.draws
	var next := [0]
	var draw := func() -> float:
		next[0] += 1
		return draws[next[0] - 1]
	level.hawkers = 0
	level.speed = OLD_SPEEDS[level.id - 1]
	level.charge_seconds = OLD_CHARGES[level.id - 1]
	# A quarter of the throws that levels and shoes give since 0.16. The traffic stopped after two passes more.
	level.shoes /= THROWS_SINCE
	var passes := level.shoes + 2
	var shoe := ShoeType.of(int(game.shoe))
	var round := ThrowRound.new(level, shoe, draw)
	round.shoes_left = level.shoes + shoe.extra_throws / THROWS_SINCE
	round.bonnets = {} as Dictionary[ThrowRound.MoverKind, Vector2]  # the whole car was one box
	round.car_height = OLD_SIZES[ThrowRound.MoverKind.TARGET].z
	# The goals of that time. Later levels ask for more hits now.
	level.required_hits = 2 if level.id <= 6 else 3 if level.id <= 14 else 4
	var frame := [0]
	var results: Array = []
	var escaped := [0]
	round.resolved.connect(func(r: ThrowRound.Result) -> void: results.append([frame[0], r.outcome, r.points, r.combo, r.y, r.z]))
	round.target_escaped.connect(func() -> void: escaped[0] += 1)
	var input := {}
	for i: Array in game.input:
		input.get_or_add(int(i[0]), []).append(int(i[1]))
	var movers := {}
	for m: Array in game.movers:
		movers[int(m[0])] = m
	# Both versions round differently in the last digits, so the end may come a frame later.
	# The result waits a moment after the last throw now.
	# A level ended at its goal, and every shoe that was left was worth 50 points. Now it goes on.
	var ended := func() -> bool:
		return not round.flying and (round.goal_reached() or round.shoes_left == 0 or (round.passes_started >= passes and round.movers.is_empty()))
	while not ended.call() and frame[0] < int(game.frames) + 2:
		round.anger = 0.0
		if round.umbrellas > 0:
			_shorter += 1
			break
		for action: int in input.get(frame[0], []):
			match action:
				0: round.release()
				1: round.begin_charge()
				2: round.horn()
		for m in round.movers:
			var size: Vector3 = OLD_SIZES[m.kind]
			m.half_length = size.x
			m.half_width = size.y
			m.height = size.z
		round.tick(1.0 / 60.0)
		if movers.has(frame[0]) and not round.movers.is_empty():
			var m: Array = movers[frame[0]]
			equal(round.movers[-1].kind, int(m[1]), name)
			near(round.movers[-1].x, m[2], 0.1, name)
		frame[0] += 1
	if round.umbrellas == 0:
		equal(results.size(), game.results.size(), name)
	for i in mini(results.size(), game.results.size()):
		var expected: Array = game.results[i]
		for k in [1, 2, 3]:
			equal(results[i][k], int(expected[k]), "%s throw %d value %d" % [name, i, k])
		near(results[i][0], expected[0], 1.0, name)
		near(results[i][4], expected[4], 0.1, name)
		near(results[i][5], expected[5], 0.2, name)
	if round.umbrellas > 0:
		return
	var spare := round.shoes_left * 50 if round.goal_reached() else 0
	equal([round.score + spare, round.hits, round.shoes_left, round.best_combo, escaped[0], ended.call()],
			[int(game.score), int(game.hits), int(game.left), int(game.best), int(game.escaped), true], name)
