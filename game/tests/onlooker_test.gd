extends TestSuite
## What the people in the queue and on the pavement look at and do.

const DT := 1.0 / 30.0
const AHEAD := Vector3(0.0, 0.0, -1.0)
const RIDER: Array[StringName] = [&"Cheer", &"Clap", &"Fist", &"FistDown", &"Point", &"Wipe", &"Rest", &"Slump", &"Stretch"]


func _watch(person: Onlooker, sight: Onlooker.Sight, seconds: float) -> void:
	for i in roundi(seconds / DT):
		person.tick(DT, Vector3.ZERO, AHEAD, sight)


func test_heads_follow_the_official_and_then_the_shoe() -> void:
	var person := Onlooker.new(RIDER, 1)
	var sight := Onlooker.Sight.new()
	sight.car = Vector3(10.0, 1.5, -10.0)
	_watch(person, sight, 2.0)
	near(person.look.x, -PI / 4.0, 0.05, "a car to the right: a turn to the right")
	sight.shoe = Vector3(-5.0, 6.0, -5.0)
	_watch(person, sight, 2.0)
	near(person.look.x, PI / 4.0, 0.05, "the shoe is more interesting")
	check(person.look.y > 0.3, "and it is high up")


func test_nobody_turns_their_head_all_the_way_round() -> void:
	var person := Onlooker.new(RIDER, 1)
	var sight := Onlooker.Sight.new()
	sight.shoe = Vector3(-2.0, 1.5, 9.0)
	_watch(person, sight, 3.0)
	check(absf(person.look.x) <= Onlooker.REACH.x, "%.2f" % person.look.x)


func test_a_hit_makes_the_people_cheer_one_after_the_other() -> void:
	var started := {}
	for number in 12:
		var person := Onlooker.new(RIDER, number)
		var sight := Onlooker.Sight.new()
		sight.since_hit = 0.0
		for i in 60:
			person.tick(DT, Vector3.ZERO, AHEAD, sight)
			sight.since_hit += DT
			if person.wants in [&"Cheer", &"Clap", &"Fist"]:
				started[number] = i
				break
	equal(started.size(), 12, "everybody is glad")
	check(started.values().max() - started.values().min() >= 4, "not in the same moment")


func test_joy_ends() -> void:
	for number in 12:
		var person := Onlooker.new(RIDER, number)
		var sight := Onlooker.Sight.new()
		sight.since_hit = 0.0
		for i in 240:
			person.tick(DT, Vector3.ZERO, AHEAD, sight)
			sight.since_hit += DT
		check(person.mix[&"Cheer"] + person.mix[&"Clap"] < 0.05, "person %d" % number)


## The official got away: some hang their heads, some throw up their hands.
func test_an_escape_annoys_them_each_in_their_own_way() -> void:
	var seen := {}
	for number in 30:
		var person := Onlooker.new(RIDER + ([&"Upset"] as Array[StringName]), number)
		var sight := Onlooker.Sight.new()
		sight.since_escape = 0.0
		for i in 40:
			person.tick(DT, Vector3.ZERO, AHEAD, sight)
			sight.since_escape += DT
		if person.wants:
			seen[person.wants] = seen.get(person.wants, 0) + 1
	check(seen.get(&"Upset", 0) > 4 and seen.get(&"Slump", 0) > 4, str(seen))


func test_furious_people_shake_their_fists() -> void:
	var sight := Onlooker.Sight.new()
	var calm := 0
	var angry := 0
	for number in 20:
		var person := Onlooker.new(RIDER, number)
		_watch(person, sight, 1.0)
		calm += int(person.wants == &"Fist")
		sight.anger = 1.0
		_watch(person, sight, 1.0)
		angry += int(person.wants == &"Fist")
		sight.anger = 0.0
	equal(calm, 0, "without a reason nobody does")
	check(angry >= 14, "%d of 20" % angry)


func test_nobody_plays_with_a_phone_while_the_convoy_passes() -> void:
	var sight := Onlooker.Sight.new()
	sight.car = Vector3(30.0, 1.0, -20.0)
	for number in 20:
		var person := Onlooker.new([&"Phone", &"Laugh"], number)
		_watch(person, Onlooker.Sight.new(), 20.0)
		_watch(person, sight, 6.0)
		check(person.wants != &"Phone", "person %d" % number)


func test_waiting_people_pass_the_time_each_in_their_own_way() -> void:
	var seen := {}
	for number in 8:
		var person := Onlooker.new(RIDER, number)
		for i in 60:
			_watch(person, Onlooker.Sight.new(), 0.5)
			if person.wants:
				seen[person.wants] = true
	check(seen.size() >= 4, str(seen.keys()))


func test_everybody_breathes_but_not_in_step() -> void:
	var chests: Array[float] = []
	for number in 8:
		var person := Onlooker.new(RIDER, number)
		person.tick(DT, Vector3.ZERO, AHEAD, Onlooker.Sight.new())
		chests.append(person.sway[&"Chest"].x)
	check(chests.max() - chests.min() > 0.01, str(chests))
