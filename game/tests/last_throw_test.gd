extends TestSuite
## What the green line promises, and the last throw that is shown in slow motion.

const DT := 1.0 / 120.0


func _level() -> LevelDefinition:
	var level := Make.level(2)
	level.convoy = 1
	level.escorts = 1
	level.umbrella_share = 0.25
	level.both_directions = true
	level.speed_change = 0.1
	level.shoes = 40
	level.required_hits = 40
	return level


## Green means: let go now and it is a hit.
func test_the_line_is_green_exactly_when_letting_go_hits() -> void:
	var round := ThrowRound.new(_level())
	var outcome := [null]
	round.resolved.connect(func(r: ThrowRound.Result) -> void: outcome[0] = r)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var greens := 0
	for n in 38:
		while not round.can_charge():
			round.tick(DT)
		round.begin_charge()
		var wait := random.randf_range(0.3, 6.0)
		var held := 0.0
		# Every other throw waits for green.
		while held < wait or (n % 2 == 0 and not round.will_hit() and held < 60.0):
			round.tick(DT)
			held += DT
		if round.finished:
			break
		var promised := round.will_hit()
		greens += int(promised)
		outcome[0] = null
		round.release()
		while outcome[0] == null:
			round.tick(DT)
		equal((outcome[0] as ThrowRound.Result).success(), promised, "throw %d" % n)
	check(greens >= 15, "%d times green" % greens)


func test_nothing_is_promised_without_a_throw_or_a_car() -> void:
	var round := ThrowRound.new(_level())
	check(not round.will_hit())
	round.begin_charge()
	round.tick(0.3)
	check(not round.will_hit(), "no car yet")


func _throw(round: ThrowRound, hit: bool) -> void:
	while not round.can_charge():
		round.tick(DT)
	round.begin_charge()
	while round.will_hit() != hit:
		round.tick(DT)
	round.release()


func test_only_the_last_shoe_is_the_last_throw() -> void:
	for hit: bool in [true, false]:
		var round := ThrowRound.new(Make.level(2))  # four shoes, two hits to win
		for i in 4:
			_throw(round, hit)
			equal(round.last_throw, i == 3, "shoe %d" % i)


func test_the_level_goes_on_after_the_goal_until_the_shoes_are_gone() -> void:
	var round := ThrowRound.new(Make.level(2))
	for i in 3:
		_throw(round, true)
	for i in 120 * 60:
		round.tick(DT)
	check(round.goal_reached(), "two hits were enough")
	check(not round.finished and round.can_charge(), "but there is a shoe left")
	round.anger = 0.0  # or the horn would still be a chance
	_throw(round, true)
	for i in 120 * 10:
		round.tick(DT)
	check(round.finished and round.shoes_left == 0)


func test_the_official_keeps_coming_while_there_are_shoes() -> void:
	var round := ThrowRound.new(Make.level(2))
	for i in 120 * 300:
		round.tick(DT)
	check(not round.finished and round.passes_started > 20, "%d passes" % round.passes_started)


## Otherwise the result covers the hit that everybody waited for.
func test_the_round_ends_a_moment_after_the_last_throw() -> void:
	var round := ThrowRound.new(Make.level(2))
	var landed := [0.0]
	var clock := 0.0
	round.resolved.connect(func(_r: ThrowRound.Result) -> void: landed[0] = clock)
	round.shoes_left = 1
	_throw(round, true)
	while not round.finished and clock < 20.0:
		clock += DT
		round.tick(DT)
		if landed[0] > 0.0:
			check(not round.begin_charge(), "it is over")
	check(round.finished and round.last_throw)
	equal(round.hits, 1)
