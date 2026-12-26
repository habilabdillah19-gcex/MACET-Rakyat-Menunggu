extends TestSuite
## Faults found by playing thousands of random rounds, see tests/random_play_test.gd.

const DT := 1.0 / 60.0


func _outcome(round: ThrowRound) -> ThrowRound.Result:
	var got := [null]
	round.resolved.connect(func(r: ThrowRound.Result) -> void: got[0] = r, CONNECT_ONE_SHOT)
	while round.flying:
		round.tick(DT)
	return got[0]


func _throw_with(round: ThrowRound, power: float) -> void:
	round.begin_charge()
	while round.power() < power:
		round.tick(1.0 / 240.0)
	round.release()


func test_the_outside_camera_needs_a_throw() -> void:
	var level := Make.level(2)
	level.shoes = 2
	var round := ThrowRound.new(level)
	round.anger = 1.0
	for i in 2:
		_throw_with(round, 0.05)
		_outcome(round)
		while round.shoes_left > 0 and not round.can_charge():
			round.tick(DT)
	check(not round.finished and round.shoes_left == 0, "the angry crowd keeps the round going")
	while not round.finished:
		round.tick(DT)
		check(not round.showing_last_throw(), "nobody threw, but the camera shows a last throw")
		if round.showing_last_throw():
			return


func test_the_line_keeps_its_word_while_the_crowd_throws() -> void:
	var wrong := 0
	var throws := 0
	for number in 80:
		var level := Make.level(2)
		level.endless = number % 2 == 1
		level.shoes = 40
		level.required_hits = 40
		var round := ThrowRound.new(level, ShoeType.all[number % 6])
		round.anger = 1.0
		while not round.crowd_ready():
			round.tick(DT)
		round.horn()
		for i in number * 2:
			round.tick(DT)
		round.begin_charge()
		var tries := 0
		while round.charging and tries < 100:
			round.tick(DT)
			tries += 1
			if round.will_hit():
				round.release()
				throws += 1
				if not _outcome(round).success():
					wrong += 1
	check(throws > 30, "%d throws" % throws)
	equal(wrong, 0)


func test_a_full_bar_is_full() -> void:
	var round := ThrowRound.new(Make.level(2))
	round._joined = true
	for i in 10:
		round._add_anger(0.1)
	check(round.anger >= 1.0, "anger is %.17f" % round.anger)


func test_a_duck_is_no_bullseye() -> void:
	var round := ThrowRound.new(Make.level(2))
	while round.movers.is_empty():
		round.tick(DT)
	var target := round._target()
	equal(round._touched(target, 0.0, target.height + 0.3, target.z), ThrowRound.Outcome.BULLSEYE)
	target.ducking = 1.0
	equal(round._touched(target, 0.0, target.height + 0.3, target.z), ThrowRound.Outcome.HIT)


func test_choosing_a_shoe_does_not_move_the_hawkers() -> void:
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 2})
	s.start_level(2)
	var start := s.round.hawkers[0].place
	while s.round.hawkers[0].place.distance_to(start) < 1.0:
		s.tick(DT)
	var before := s.round.hawkers[0].place
	s.choose_shoe(ShoeType.Kind.SANDAL)
	equal(s.round.hawkers[0].place, before)


func test_hawkers_walk_differently_every_time_in_endless() -> void:
	var seen := {}
	for i in 6:
		var round := ThrowRound.new(LevelDefinition.endless_run())
		for k in 600:
			round.stroll(DT)
		seen[round.hawkers[0].place] = true
	check(seen.size() > 2, "%d different walks" % seen.size())


func test_a_touch_that_the_phone_takes_away_does_not_throw() -> void:
	var button := HoldButton.new()
	button.size = Vector2(100, 100)
	tree.root.add_child(button)
	var heard: Array[String] = []
	button.pressed.connect(func() -> void: heard.append("pressed"))
	button.released.connect(func() -> void: heard.append("released"))
	button.dropped.connect(func() -> void: heard.append("dropped"))
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.canceled = not down
		button._gui_input(touch)
	equal(heard, ["pressed", "dropped"] as Array[String])
	button.free()


func test_back_from_endless_goes_to_the_menu() -> void:
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 4}, 5)
	s.start_endless()
	s.leave()
	equal(s.phase, GameSession.Phase.MAIN_MENU)
	s.start_level(2)
	s.leave()
	equal(s.phase, GameSession.Phase.LEVEL_SELECT)


func test_the_horn_alone_does_not_win() -> void:
	var levels := LevelCatalog.load_file()
	for id: int in [1, 8, 20]:
		var round := ThrowRound.new(levels.get_level(id))
		while not round.finished:
			round.horn()
			round.tick(DT)
		equal(round.hits, 0, "level %d without a throw" % id)
	var endless := ThrowRound.new(LevelDefinition.endless_run())
	var seconds := 0.0
	while not endless.finished and seconds < 600.0:
		endless.horn()
		endless.tick(DT)
		seconds += DT
	check(endless.finished, "Tanpa Henti ends without a throw")


func test_people_join_in_after_the_player_hits() -> void:
	var round := ThrowRound.new(Make.level(2))
	for i in 20:
		round._add_anger(0.2)
	check(round.anger < 1.0, "not yet full")
	check(round.waits_for_a_hit())
	while round._target() == null:
		round.tick(DT)
	round._resolve(ThrowRound.Outcome.HIT, round._target())
	equal(round.anger, 1.0)
	check(not round.waits_for_a_hit())


func test_the_same_row_has_the_same_words() -> void:
	var levels := LevelCatalog.load_file()
	var words := {}
	for id in range(1, 21):
		var level := levels.get_level(id)
		equal(level.row_label, words.get_or_add(level.grid_row(), level.row_label), "level %d" % id)


func test_the_goal_of_every_level_stays_above_the_shoes() -> void:
	Game.save_file = "user://test_audit.json"
	SaveStore.new(Game.save_file).save({"schemaVersion": 1, "maxUnlockedLevel": 20})
	var game: Game = load("res://game.tscn").instantiate()
	tree.root.size = Vector2i(900, 1600)
	tree.root.add_child(game)
	game.set_process(false)
	var goal: Label = game.screens.get_node("%ReadyGoal")
	for id in range(1, 21):
		game.session.start_level(id)
		if game.session.in_story():
			game.session.finish_story()
		game.step(1.0 / 60.0)
		check("Jatah %d" % game.session.round.shoes_left in goal.text, goal.text)
		check(goal.get_line_count() <= 2, "level %d has %d lines" % [id, goal.get_line_count()])
		game.session.leave()
	game.free()
	DirAccess.remove_absolute(Game.save_file)
