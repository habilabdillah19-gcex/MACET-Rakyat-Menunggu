extends TestSuite
## Screens, saving, texts and layout.

const Phase := GameSession.Phase


func test_pause_freezes_traffic_and_drops_the_charge() -> void:
	var s := Make.playing()
	s.tick(2.0)
	check(s.press())
	check(s.pause())
	var x := s.round.movers[0].x
	s.tick(1.0)
	check(not s.press())
	check(not s.release(), "lifting the finger while paused must not throw")
	equal(s.round.movers[0].x, x)
	check(s.resume())
	equal([s.round.charging, s.round.shoes_left], [false, 4])


func test_pausing_a_flying_shoe_still_scores_once() -> void:
	var s := Make.playing()
	var results: Array = []
	s.throw_resolved.connect(results.append)
	s.press()
	s.tick(0.3)
	s.release()
	s.tick(0.1)
	s.pause()
	s.tick(5.0)
	equal(results.size(), 0)
	s.resume()
	s.tick(3.0)
	equal(results.size(), 1)


func test_story_cannot_score_and_can_be_skipped_or_paused() -> void:
	var s := Make.session()
	s.start_level(1)
	equal(s.phase, Phase.STORY)
	s.tick(10.0)
	equal(s.round.passes_started, 0, "the arcade clock must not run during the story")
	check(not s.press() and not s.begin())
	s.pause()
	check(s.in_story() and not s.retry())
	s.resume()
	equal(s.phase, Phase.STORY)
	check(s.finish_story())
	equal(s.phase, Phase.READY)


func test_passing_unlocks_the_next_level_and_saves_the_best() -> void:
	var s := Make.playing()
	var saves := [0]
	s.progress_changed.connect(func() -> void: saves[0] += 1)
	Make.finish(s, true)
	equal(s.phase, Phase.RESULT)
	check(s.result.passed and s.result.new_best and s.result.score > 0)
	equal([s.progress.max_unlocked, saves[0]], [3, 2], "saved at the goal and at the end")
	check(s.next_level())
	equal([s.level.id, s.round.score], [3, 0])


func test_missing_with_every_shoe_fails_the_level() -> void:
	var s := Make.playing()
	Make.finish(s, false)
	equal([s.phase, s.round.shoes_left], [Phase.RESULT, 0])
	check(not s.result.passed and not s.next_level())
	equal(s.progress.max_unlocked, 2)
	check(s.retry())
	equal(s.round.shoes_left, 4)


## A level can take ten minutes now. Whoever has reached the goal must not lose it by leaving.
func test_the_goal_is_kept_when_the_player_leaves_early() -> void:
	var s := Make.playing()
	var reached := [0]
	s.goal_reached.connect(func() -> void: reached[0] += 1)
	var player := Bot.new(s.level, 0.0, 0.0, 1)
	while s.round.hits < 3:
		player.act(s.round, 1.0 / 60.0)
		s.tick(1.0 / 60.0)
	equal([reached[0], s.phase, s.progress.max_unlocked], [1, Phase.PLAYING, 3])
	var score := s.round.score
	s.pause()
	equal(s.progress.best_score(2), score, "the phone may end a paused game, so the score is safe already")
	check(s.open_menu())


func test_leaving_before_the_goal_records_nothing() -> void:
	var s := Make.playing()
	var player := Bot.new(s.level, 0.0, 0.0, 1)
	while s.round.hits < 1:
		player.act(s.round, 1.0 / 60.0)
		s.tick(1.0 / 60.0)
	check(s.pause() and s.open_menu())
	equal([s.progress.max_unlocked, s.progress.best_score(2)], [2, 0])


func test_shoe_is_chosen_before_the_level_and_remembered() -> void:
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 2})
	check(not s.choose_shoe(ShoeType.Kind.SANDAL), "only on the start card")
	s.start_level(2)
	check(s.choose_shoe(ShoeType.Kind.SANDAL))
	equal(s.round.shoe.kind, ShoeType.Kind.SANDAL)
	check(not s.horn())
	s.begin()
	check(s.horn() and not s.choose_shoe(ShoeType.Kind.BOOT))
	equal(LevelProgress.new(s.progress.to_save(), 3).shoe, ShoeType.Kind.SANDAL)


func test_retry_does_not_replay_the_story() -> void:
	var s := Make.session()
	s.start_level(1)
	s.finish_story()
	s.begin()
	s.pause()
	check(s.retry())
	equal(s.phase, Phase.READY)


func test_locked_levels_do_not_start_and_the_last_has_no_next() -> void:
	check(not Make.session().start_level(2))
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 3})
	s.start_level(3)
	s.begin()
	Make.finish(s, true)
	check(s.result.passed and not s.result.has_next)


func test_damaged_save_is_repaired() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "maxUnlockedLevel": 99, "bestScoreByLevel": [-5, 300, "x"], "settings": 7}, 20)
	equal([p.max_unlocked, p.best_score(1), p.best_score(2), p.best_score(3), p.best_score(20), p.quality], [20, 0, 300, 0, 0, 1])
	for bad: Variant in [null, [], "text", {}, {"schemaVersion": 9, "maxUnlockedLevel": 7}]:
		equal(LevelProgress.new(bad, 20).max_unlocked, 1, str(bad))


func test_save_survives_the_trip_through_a_file() -> void:
	var path := "user://test-save.json"
	var p := LevelProgress.new(null, 20)
	p.record(1, 450, true)
	p.quality = 2
	SaveStore.new(path).save(p.to_save())
	var q := LevelProgress.new(SaveStore.new(path).load_data(), 20)
	equal([q.max_unlocked, q.best_score(1), q.quality], [2, 450, 2])
	FileAccess.open(path, FileAccess.WRITE).store_string("{ half a sa")
	equal(LevelProgress.new(SaveStore.new(path).load_data(), 20).max_unlocked, 1)
	DirAccess.remove_absolute(path)


func test_replaying_an_old_level_does_not_skip_ahead() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "maxUnlockedLevel": 5}, 20)
	check(p.record(2, 500, true))
	equal(p.max_unlocked, 5)
	check(not p.record(2, 400, true))
	equal(p.best_score(2), 500)


func test_official_always_has_an_answer_that_fits() -> void:
	for line in PressConference.AFTER_HIT:
		check(line.length() <= 44, line)
	for line in PressConference.AFTER_PASS + PressConference.AFTER_FAIL:
		check(line.length() <= 90, line)
	check(PressConference.hit(1, 1) != PressConference.hit(1, 2))


func test_new_settings_start_switched_on_and_are_saved() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "settings": {"quality": 2}}, 3)
	equal([p.street_sound, p.horn_sound, p.strobe], [true, true, true], "an older save")
	p.street_sound = false
	p.strobe = false
	p = LevelProgress.new(JSON.parse_string(JSON.stringify(p.to_save())), 3)
	equal([p.street_sound, p.horn_sound, p.strobe], [false, true, false])


func test_effects_switch_is_saved() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "settings": {"quality": 2}}, 3)
	check(p.effects_sound, "an older save")
	p.effects_sound = false
	p = LevelProgress.new(JSON.parse_string(JSON.stringify(p.to_save())), 3)
	check(not p.effects_sound)
