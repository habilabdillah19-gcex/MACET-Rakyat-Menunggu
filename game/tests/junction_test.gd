extends TestSuite
## Five junctions to choose from, each with its own twenty levels and its own progress.


func test_there_are_five_junctions_and_each_has_everything_it_needs() -> void:
	equal(Junction.all.size(), 5)
	var names := {}
	for junction in Junction.all:
		names[junction.name] = true
		check(ResourceLoader.exists(junction.street()), junction.street())
		check(ResourceLoader.exists(junction.minimap()), junction.minimap())
		check(ResourceLoader.exists(junction.picture()), junction.picture())
	equal(names.size(), 5, "different names")


func test_every_junction_has_twenty_playable_levels_of_its_own() -> void:
	var catalog := LevelCatalog.load_file()
	var seen := {}
	for junction in Junction.all:
		for id in range(1, 21):
			var level := junction.adapt(catalog.get_level(id))
			equal([level.id, level.problem()], [id, ""], junction.name)
			seen[[level.speed, level.speed_change, level.escorts, level.both_directions, level.umbrella_share, level.traffic]] = true
	equal(seen.size(), 100, "a hundred different levels")


func test_adapting_leaves_the_catalog_alone() -> void:
	var catalog := LevelCatalog.load_file()
	var speed := catalog.get_level(5).speed
	Junction.all[1].adapt(catalog.get_level(5))
	equal(catalog.get_level(5).speed, speed)


func test_all_junctions_are_open_and_keep_their_own_progress() -> void:
	var s := Make.session()
	for i in 5:
		check(s.choose_junction(i), "junction %d" % i)
		equal(s.progress.max_unlocked, 1)
	s.choose_junction(2)
	s.progress.record(1, 300, true)
	equal(s.progress.max_unlocked, 2)
	s.choose_junction(0)
	equal([s.progress.max_unlocked, s.progress.best_score(1), s.progress.junction_wins(0)], [1, 0, 0])
	equal([s.progress.junction_wins(2), s.progress.wins()], [1, 1], "wins of all junctions open shoes")


func test_progress_of_every_junction_is_saved_with_the_choice() -> void:
	var p := LevelProgress.new(null, 20)
	p.junction = 3
	p.record(1, 300, true)
	p = LevelProgress.new(JSON.parse_string(JSON.stringify(p.to_save())), 20)
	equal([p.junction, p.max_unlocked, p.best_score(1), p.wins()], [3, 2, 300, 1])
	p.junction = 0
	equal(p.max_unlocked, 1)


func test_a_save_from_before_the_junctions_belongs_to_thamrin() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "maxUnlockedLevel": 7, "bestScoreByLevel": [500]}, 20)
	equal([p.junction, p.max_unlocked, p.best_score(1), p.wins()], [0, 7, 500, 6])


func test_damaged_junctions_are_repaired() -> void:
	for bad: Variant in [7, "x", [], {"senayan": 3}, {"senayan": {"maxUnlockedLevel": 99, "passedLevels": 99}}]:
		var p := LevelProgress.new({"schemaVersion": 1, "junctions": bad, "settings": {"junction": 44}}, 20)
		equal(p.junction, 4)
		p.junction = 1
		check(p.max_unlocked >= 1 and p.max_unlocked <= 20 and p.wins() <= 20, str(bad))


func test_levels_are_played_at_the_chosen_junction() -> void:
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 3})
	var speed := s.catalog.get_level(1).speed
	check(s.choose_junction(1))
	check(not s.start_level(2), "nothing passed here yet")
	check(s.start_level(1))
	check(s.level.speed > speed, "faster at Senayan")
	equal(s.junction(), Junction.all[1])
	check(not s.choose_junction(0), "not in the middle of a level")


func test_modes_stay_open_at_a_new_junction() -> void:
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 5}, 5)
	s.choose_junction(4)
	check(s.modes_open())


func test_daily_moves_to_another_junction_every_day() -> void:
	var levels := LevelCatalog.load_file()
	var seen := {}
	for day in range(20000, 20005):
		seen[DailyChallenge.new(day, levels).junction] = true
	equal(seen.size(), 5)
	var s := Make.session({"schemaVersion": 1, "maxUnlockedLevel": 5}, 5)
	s.start_daily(20001)
	equal(s.junction(), Junction.all[s.daily.junction])
	s.open_level_select()
	equal(s.junction(), Junction.all[0], "back to the own choice")
