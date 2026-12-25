extends TestSuite
## Tanpa Henti: no goal, three shoes, and a convoy that keeps getting faster.

const DT := 1.0 / 120.0


func _round() -> ThrowRound:
	return ThrowRound.new(LevelDefinition.endless_run())


func _play(timing_error: float, power_error: float, random_seed: int) -> ThrowRound:
	var level := LevelDefinition.endless_run()
	var draw := RandomNumberGenerator.new()
	draw.seed = random_seed
	var round := ThrowRound.new(level, ShoeType.all[0], draw.randf)
	var bot := Bot.new(level, timing_error, power_error, random_seed)
	bot.uses_horn = true
	for i in 60 * 600:
		if round.finished:
			break
		bot.act(round, 1.0 / 60.0)
		round.tick(1.0 / 60.0)
	return round


func test_a_hit_gives_the_shoe_back_and_a_miss_does_not() -> void:
	var round := _round()
	var bot := Bot.new(LevelDefinition.endless_run(), 0.0, 0.0, 1)
	while round.hits == 0:
		bot.act(round, DT)
		round.tick(DT)
	equal(round.shoes_left, ThrowRound.ENDLESS_SHOES)
	while not round.can_charge():
		round.tick(DT)
	round.begin_charge()
	round.release()
	while round.flying:
		round.tick(DT)
	equal(round.shoes_left, ThrowRound.ENDLESS_SHOES - 1)


func test_an_official_who_gets_away_costs_a_shoe_and_the_third_ends_it() -> void:
	var round := _round()
	var escaped := [0]
	round.target_escaped.connect(func() -> void: escaped[0] += 1)
	while not round.finished:
		round.tick(DT)
	equal([escaped[0], round.shoes_left], [3, 0])


func test_every_shoe_starts_with_three() -> void:
	for type in ShoeType.all:
		equal(ThrowRound.new(LevelDefinition.endless_run(), type).shoes_left, ThrowRound.ENDLESS_SHOES)


func test_the_convoy_gets_faster_and_longer_with_every_hit() -> void:
	var round := _round()
	var slow := round.convoy_speed()
	round.hits = 10
	check(round.convoy_speed() > slow * 1.2, "faster after ten hits")
	round.hits = 1000
	check(round.convoy_speed() < slow * 2.1, "but never impossible")
	round.tick(5.0)
	check(round.movers.size() > 1, "with an escort by then")


func test_an_average_player_gets_a_few_minutes_and_a_good_one_gets_further() -> void:
	var beginner := 0.0
	var skilled := 0.0
	for game in 12:
		beginner += _play(0.30, 0.08, game + 1).hits / 12.0
		skilled += _play(0.12, 0.035, game + 1).hits / 12.0
	print("      average hits: beginner %.1f, skilled %.1f" % [beginner, skilled])
	check(beginner >= 4.0 and beginner <= 25.0, "beginner %.1f" % beginner)
	check(skilled > beginner * 1.5, "skill pays: %.1f" % skilled)
	check(skilled < 150.0, "it does end")


func test_record_is_kept() -> void:
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": GameSession.MODES_FROM_LEVEL}, 5)
	check(s.start_endless())
	equal(s.mode, GameSession.Mode.ENDLESS)
	s.begin()
	s.round.hits = 7
	while s.phase == GameSession.Phase.PLAYING:
		s.tick(0.1)
	check(s.result.new_best and not s.result.has_next)
	equal(s.progress.endless_best, 7)
	equal(LevelProgress.new(JSON.parse_string(JSON.stringify(s.progress.to_save())), 5).endless_best, 7)
	check(s.retry())
	equal(s.mode, GameSession.Mode.ENDLESS, "again the same")
	check(s.level.endless)


func test_new_modes_open_after_a_few_levels() -> void:
	var s := Make.session(null, 5)
	check(not s.start_endless() and not s.start_daily(100))
	equal(s.phase, GameSession.Phase.MAIN_MENU)
