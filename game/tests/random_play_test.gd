extends TestSuite
## Plays rounds at random, with every shoe, level and junction, and checks what must always hold.

const DT := 1.0 / 60.0
const ROUNDS := 24
const LONGEST := 900.0


func test_random_rounds_never_break_a_promise() -> void:
	var levels := LevelCatalog.load_file()
	var random := RandomNumberGenerator.new()
	random.seed = 2026
	var throws := 0
	for number in ROUNDS:
		var id := random.randi_range(0, 20)
		var level := LevelDefinition.endless_run() if id == 0 else Junction.all[number % 5].adapt(levels.get_level(id))
		var round := ThrowRound.new(level, ShoeType.all[number % 6])
		var what := "level %d, junction %d, %s" % [id, number % 5, round.shoe.name]
		throws += _play(round, random, what)
	check(throws > ROUNDS * 3, "%d throws" % throws)


## Returns the number of throws.
func _play(round: ThrowRound, random: RandomNumberGenerator, what: String) -> int:
	var promised := [false]
	var throws := [0]
	# The player's own horn during the flight may still slow the car, so nobody honks then.
	round.resolved.connect(func(result: ThrowRound.Result) -> void:
		throws[0] += 1
		equal(result.success(), promised[0], what + ": the line said something else"))
	var seconds := 0.0
	var hold := 0.0
	while not round.finished and seconds < LONGEST:
		seconds += DT
		if not round.flying and random.randf() < 0.02:
			round.horn()
		if round.can_charge() and random.randf() < 0.05:
			round.begin_charge()
			hold = random.randf_range(0.1, 5.0)
		if round.charging:
			hold -= DT
			var green := round.will_hit()
			if hold <= 0.0 or (green and random.randf() < 0.5):
				promised[0] = green
				round.release()
		var filmed := round.showing_last_throw()
		round.tick(DT)
		if round.score < 0 or round.shoes_left < 0 or round.anger > 1.0:
			check(false, what + ": a number left its range")
		if round.showing_last_throw() and not filmed and not round.flying:
			check(false, what + ": the outside camera without a throw")
	check(round.finished, what + " never ends")
	return throws[0]
