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


## The same person hears the same horn, once while they wait and once while they look at a phone.
func test_who_is_busy_takes_in_less() -> void:
	var missed := 0
	for number in 40:
		var strengths: Array[int] = []
		for what: Errand.Kind in [Errand.Kind.WATCH, Errand.Kind.PHONE]:
			var person := Onlooker.new(RIDER, number)
			person.errand = what
			person.notice(Happening.make(Happening.Kind.HORN, Vector3(0.0, 1.0, -34.0)), Vector3.ZERO, AHEAD)
			strengths.append(person._notices.size())
		check(strengths[1] <= strengths[0], "person %d" % number)
		missed += strengths[0] - strengths[1]
	check(missed > 0, "somebody misses it")


func test_the_fifth_horn_startles_nobody() -> void:
	var first := 0.0
	var fifth := 0.0
	for number in 20:
		var person := Onlooker.new(RIDER, number)
		for i in 5:
			person.startle = Vector3.ZERO
			person.notice(Happening.make(Happening.Kind.HORN, Vector3(0.0, 1.0, -3.0)), Vector3.ZERO, AHEAD)
			_watch(person, Onlooker.Sight.new(), 1.5)
			if i == 0:
				first += person.startle.length()
			elif i == 4:
				fifth += person.startle.length()
	check(first > 1.0 and fifth < first * 0.2, "%.2f and then %.2f" % [first, fifth])


func test_a_shoe_that_comes_close_makes_them_step_out_of_its_way() -> void:
	var frightened := 0
	for number in 12:
		var person := Onlooker.new(RIDER, number)
		person.notice(Happening.make(Happening.Kind.NEAR_MISS, Vector3(0.6, 1.2, -2.0), Vector3(0.0, 0.0, 9.0)), Vector3.ZERO, AHEAD)
		_watch(person, Onlooker.Sight.new(), 1.0)
		if person.startle != Vector3.ZERO:
			check(person.startle.x < 0.0 and absf(person.startle.z) < 0.01, "to the side, not along with it: %s" % person.startle)
			frightened += int(person.mood.fear > 0.1)
	check(frightened >= 4, "and it frightens the most of them: %d" % frightened)


## Whoever has just cheered does not hang their head in the next moment.
func test_nobody_is_glad_and_annoyed_at_once() -> void:
	for number in 40:
		var person := Onlooker.new(RIDER + ([&"Upset"] as Array[StringName]), number)
		var sight := Onlooker.Sight.new()
		sight.since_hit = 0.0
		sight.since_escape = 0.6
		for i in 60:
			person.tick(DT, Vector3.ZERO, AHEAD, sight)
			sight.since_hit += DT
			sight.since_escape += DT
			if person.mood.joy > 0.6:
				check(person.wants not in [&"Upset", &"Slump"], "person %d: %s with joy %.2f" % [number, person.wants, person.mood.joy])


func test_tired_people_breathe_faster() -> void:
	var breaths: Array[int] = []
	for tired: float in [0.0, 1.0]:
		var person := Onlooker.new(RIDER, 3)
		var count := 0
		var before := 0.5
		for i in 900:
			person.mood.tired = tired
			person.tick(DT, Vector3.ZERO, AHEAD, Onlooker.Sight.new())
			count += int(before < 0.5 and person.breath() >= 0.5)
			before = person.breath()
		breaths.append(count)
	check(breaths[1] > breaths[0] * 1.3, str(breaths))
