extends TestSuite
## Reasons to come back: wins open shoes.


func _session(save := {}) -> GameSession:
	save.merge({"schemaVersion": 1, "maxUnlockedLevel": 5})
	return Make.session(save, 6)


func test_two_shoes_are_free_and_wins_open_the_rest_one_by_one() -> void:
	var p := LevelProgress.new(null, 20)
	equal(ShoeType.all.filter(p.owns).size(), 2)
	var last := 0
	for type in ShoeType.all.slice(2):
		check(type.wins_needed > last and type.wins_needed <= 20, "%s needs %d" % [type.name, type.wins_needed])
		last = type.wins_needed
	p.record(1, 100, true)
	p.record(2, 100, true)
	p.record(2, 200, true)
	equal(p.wins(), 2, "the same level counts once")
	check(p.owns(ShoeType.of(ShoeType.Kind.BOOT)))
	equal(p.next_shoe().kind, ShoeType.Kind.CLOG)


func test_the_last_level_is_a_win_too() -> void:
	var p := LevelProgress.new({"schemaVersion": 1, "maxUnlockedLevel": 20}, 20)
	equal(p.wins(), 19)
	p.record(20, 100, false)
	equal(p.wins(), 19)
	p.record(20, 100, true)
	equal(LevelProgress.new(JSON.parse_string(JSON.stringify(p.to_save())), 20).wins(), 20)


func test_a_locked_shoe_cannot_be_chosen() -> void:
	var s := _session({"maxUnlockedLevel": 2})
	s.start_level(2)
	check(not s.choose_shoe(ShoeType.Kind.HEEL))
	equal(s.shoe().kind, ShoeType.Kind.SNEAKER)
	check(s.choose_shoe(ShoeType.Kind.SANDAL))


func test_a_save_with_a_locked_shoe_falls_back_to_sneakers() -> void:
	equal(_session({"maxUnlockedLevel": 2, "settings": {"shoe": ShoeType.Kind.HEEL}}).shoe().kind, ShoeType.Kind.SNEAKER)


func test_result_says_which_shoe_was_just_opened() -> void:
	var s := _session({"maxUnlockedLevel": 2})
	s.start_level(2)
	s.begin()
	Make.finish(s, true)
	equal(s.result.new_shoe.kind, ShoeType.Kind.BOOT)


## The daily challenge is gone since 0.16, but whoever opened a shoe with it keeps the shoe.
func test_old_wins_in_the_daily_challenge_keep_shoes_open() -> void:
	var s := _session({"maxUnlockedLevel": 3, "endlessBest": 9, "daily": {"last": 100, "streak": 3, "bestStreak": 3, "wins": 3}})
	equal(s.progress.wins(), 5)
	var again := LevelProgress.new(JSON.parse_string(JSON.stringify(s.progress.to_save())), 6)
	check(again.owns(ShoeType.of(ShoeType.Kind.CLOG)), "still open after saving")


func test_a_level_gives_four_times_the_throws() -> void:
	var before := {1: 6, 20: 11}
	var levels := LevelCatalog.load_file()
	for id: int in before:
		equal(levels.get_level(id).shoes, before[id] * 4)
	for level: LevelDefinition in range(1, 21).map(levels.get_level):
		check(level.passes >= level.required_hits * 4, "level %d has cars enough" % level.id)
	equal(ThrowRound.new(levels.get_level(1), ShoeType.of(ShoeType.Kind.SANDAL)).shoes_left, 36)
