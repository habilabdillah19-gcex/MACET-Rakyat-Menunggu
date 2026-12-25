extends TestSuite
## Reasons to come back: stars open shoes, and every day has one challenge.


func _session(save := {}) -> GameSession:
	save.merge({"schemaVersion": 1, "maxUnlockedLevel": 5, "bestStarsByLevel": []})
	return Make.session(save, 5)


func _win_daily(s: GameSession, day: int) -> void:
	check(s.start_daily(day), "day %d" % day)
	s.begin()
	s.round.hits = s.level.required_hits
	while s.phase == GameSession.Phase.PLAYING:
		s.tick(0.1)
	s.open_menu()


func test_two_shoes_are_free_and_stars_open_the_rest_one_by_one() -> void:
	var p := LevelProgress.new(null, 20)
	equal(ShoeType.all.filter(p.owns).size(), 2)
	var last := 0
	for type in ShoeType.all.slice(2):
		check(type.stars_needed > last and type.stars_needed <= 40, "%s needs %d" % [type.name, type.stars_needed])
		last = type.stars_needed
	for i in 2:
		p.record(i + 1, 100, true, 3)
	equal(p.total_stars(), 6)
	check(p.owns(ShoeType.of(ShoeType.Kind.BOOT)))
	equal(p.next_shoe().kind, ShoeType.Kind.CLOG)


func test_a_locked_shoe_cannot_be_chosen() -> void:
	var s := _session()
	s.start_level(2)
	check(not s.choose_shoe(ShoeType.Kind.HEEL))
	equal(s.shoe().kind, ShoeType.Kind.SNEAKER)
	check(s.choose_shoe(ShoeType.Kind.SANDAL))


func test_a_save_with_a_locked_shoe_falls_back_to_sneakers() -> void:
	equal(_session({"settings": {"shoe": ShoeType.Kind.HEEL}}).shoe().kind, ShoeType.Kind.SNEAKER)


func test_levels_passed_before_stars_existed_count_for_one() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "maxUnlockedLevel": 4, "bestScoreByLevel": [300, 200, 100, 50]}, 20)
	equal(p.best_stars.slice(0, 5), [1, 1, 1, 0, 0])


func test_result_says_which_shoe_was_just_opened() -> void:
	var s := _session({"bestStarsByLevel": [3, 0, 2, 0, 0]})
	s.start_level(2)
	s.begin()
	Make.finish(s, true)
	equal(s.result.new_shoe.kind, ShoeType.Kind.BOOT)


func test_daily_is_the_same_all_day_and_changes_the_next() -> void:
	var levels := LevelCatalog.load_file()
	var seen := {}
	for day in range(20000, 20030):
		var a := DailyChallenge.new(day, levels)
		var b := DailyChallenge.new(day, levels)
		equal([a.level.distance, a.shoe], [b.level.distance, b.shoe])
		equal(a.level.problem(), "")
		seen[[a.level.distance, a.shoe]] = true
	check(seen.size() > 20, "%d different ones in a month" % seen.size())


func test_daily_lends_a_shoe_that_may_still_be_locked() -> void:
	var s := _session()
	var lent := 0
	for day in range(1, 15):
		s.start_daily(day)
		equal(s.shoe().kind, s.daily.shoe)
		check(not s.choose_shoe(ShoeType.Kind.SNEAKER), "it is part of the challenge")
		lent += int(not s.progress.owns(s.shoe()))
		s.open_level_select()
		s.open_menu()
	check(lent > 3)
	equal(s.shoe().kind, ShoeType.Kind.SNEAKER, "the own shoe is back")


func test_daily_gives_a_star_and_counts_days_in_a_row() -> void:
	var s := _session()
	_win_daily(s, 100)
	_win_daily(s, 101)
	equal([s.progress.daily_streak, s.progress.daily_stars, s.progress.total_stars()], [2, 2, 2])
	check(not s.start_daily(101), "once a day")
	check(not s.start_daily(99), "turning the clock back does not help")
	equal(s.progress.streak_on(102), 2, "still alive the next day")
	equal(s.progress.streak_on(103), 0, "broken after a day without")
	_win_daily(s, 105)
	equal([s.progress.daily_streak, s.progress.best_streak], [1, 2])
	var p := LevelProgress.new(JSON.parse_string(JSON.stringify(s.progress.to_save())), 5)
	equal([p.daily_last, p.daily_streak, p.best_streak, p.daily_stars], [105, 1, 2, 3])


func test_failed_daily_can_be_tried_again() -> void:
	var s := _session()
	s.start_daily(100)
	s.begin()
	while s.phase == GameSession.Phase.PLAYING:
		s.tick(0.1)
	check(not s.result.passed)
	equal(s.progress.total_stars(), 0)
	check(s.retry())
	equal(s.mode, GameSession.Mode.DAILY)


func test_the_other_modes_leave_the_levels_alone() -> void:
	var s := _session()
	_win_daily(s, 100)
	equal([s.progress.max_unlocked, s.progress.best_scores.max()], [5, 0])
	check(s.start_level(3))
	equal([s.mode, s.level.id], [GameSession.Mode.LEVEL, 3])
