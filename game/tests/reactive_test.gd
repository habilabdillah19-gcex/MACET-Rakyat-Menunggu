extends TestSuite
## Effects come from what happens in the game: harder, faster, heavier and nearer must be seen and heard.

const DT := 1.0 / 60.0


func _knock(stuff: Knock.Stuff, impulse: float, slip := 0.0, mass := 0.4) -> Knock:
	return Knock.new(stuff, Vector3.ZERO, Vector3.UP, impulse, slip, mass)


func test_a_harder_knock_is_louder_and_raises_more_dust() -> void:
	var last := _knock(Knock.Stuff.ROAD, 0.2)
	for impulse: float in [1.0, 3.0, 6.0]:
		var next := _knock(Knock.Stuff.ROAD, impulse)
		check(next.loudness() > last.loudness() and next.dust(1.0) > last.dust(1.0) and next.pitch() > last.pitch(), "%.1f Ns" % impulse)
		last = next
	near(_knock(Knock.Stuff.ROAD, 50.0).loudness(), 1.0, 0.001, "never louder than full")


func test_mass_slip_material_and_weather_change_a_knock() -> void:
	check(_knock(Knock.Stuff.PAINT, 3.0, 0.0, 0.75).pitch() < _knock(Knock.Stuff.PAINT, 3.0, 0.0, 0.15).pitch(), "a boot sounds lower than a sandal")
	check(_knock(Knock.Stuff.ROAD, 3.0, 5.0).dust(1.0) > _knock(Knock.Stuff.ROAD, 3.0).dust(1.0), "sliding raises more")
	check(_knock(Knock.Stuff.ROAD, 3.0).dust(1.0) > _knock(Knock.Stuff.GLASS, 3.0).dust(1.0), "asphalt is dustier than glass")
	check(_knock(Knock.Stuff.ROAD, 3.0).dust(0.0) == 0.0, "no dust on a wet road")


func test_the_engine_follows_the_wheels() -> void:
	var motor := Motor.car()
	for i in 120:
		motor.tick(DT, 0.0, 0.0)
	near(motor.rpm, motor.idle, 60.0, "idles")
	var speed := 0.0
	var most := 0.0
	var gears := [0]
	for i in 60 * 6:
		speed += 2.0 * DT
		motor.tick(DT, speed, 2.0)
		most = maxf(most, motor.rpm)
		if motor.gear() != gears[-1]:
			gears.append(motor.gear())
	check(motor.load > 0.4, "works hard")
	check(most < motor.shift * 1.1, "%.0f rpm" % most)
	check(gears.size() >= 4, "shifts up")
	equal(gears[-1], gears.max(), "only upwards")
	var pulling := motor.smoke()
	for i in 60:
		speed = maxf(0.0, speed - 8.0 * DT)
		motor.tick(DT, speed, -8.0)
	check(motor.load < 0.1, "no fuel while braking")
	check(motor.smoke() < pulling, "less smoke")


func test_a_twist_of_the_grip_revs_a_standing_bike() -> void:
	var motor := Motor.scooter()
	for i in 40:
		motor.tick(DT, 0.0, 0.0, 1.0)
	check(motor.rpm > motor.idle * 2.0, "%.0f rpm" % motor.rpm)


func test_gusts_do_not_repeat_and_stay_a_breeze() -> void:
	var weather := Weather.new(2)
	var seen: Array[float] = []
	for i in 600:
		weather.tick(0.1)
		check(weather.wind.length() < 2.0, "%.1f m/s" % weather.wind.length())
		seen.append(weather.wind.x)
	var alike := 0
	for i in 300:
		alike += int(absf(seen[i] - seen[i + 300]) < 0.01)
	check(alike < 30, "%d of 300 moments come back" % alike)


func test_far_weak_and_unseen_effects_are_left_out() -> void:
	var detail := EffectDetail.new()
	detail.quality = 2
	near(detail.share(5.0), 1.0, 0.001)
	check(detail.share(20.0) < detail.share(12.0) and detail.share(40.0) < detail.share(26.0), "less with distance")
	equal(detail.share(60.0), 0.0, "nothing that far away")
	equal(detail.share(5.0, false), 0.0, "nothing outside the picture")
	detail.intensity = 0.5
	near(detail.share(5.0), 0.5, 0.001)
	detail.quality = 0
	detail.allowed = 0.3
	check(detail.share(5.0) < 0.06, "a slow phone draws little")


func test_the_governor_gives_up_detail_and_gets_it_back() -> void:
	var governor := FrameGovernor.new()
	governor.target = 1.0 / 60.0
	for i in 60 * 3:
		governor.tick(1.0 / 60.0)
	equal(governor.step, 0, "a phone that keeps up loses nothing")
	governor.tick(0.2)
	equal(governor.step, 0, "one long frame is nothing")
	for i in 40 * 10:
		governor.tick(1.0 / 35.0)
	equal(governor.step, 3, "all steps")
	check(governor.pixels() < 0.7 and governor.effects() < 0.5)
	for i in 60 * 13:
		governor.tick(1.0 / 60.0)
	equal(governor.step, 2, "tries again")
	for i in 40 * 3:
		governor.tick(1.0 / 35.0)
	equal(governor.step, 3, "and learns that it was too early")
	for i in 60 * 15:
		governor.tick(1.0 / 60.0)
	equal(governor.step, 3, "so it waits longer")
	governor.enabled = false
	equal(governor.step, 0, "switched off")


func test_a_shoe_that_slides_scrapes() -> void:
	var shoe := ShoeTumble.new(ShoeType.all[0], Vector3(0.0, 0.06, 5.0), Vector3(0.0, 0.0, -5.0), Quaternion.IDENTITY, Vector3.ZERO)
	var most := 0.0
	for i in 20:
		shoe.tick(DT, [])
		most = maxf(most, shoe.scrape)
	check(most > 1.5, "%.1f m/s" % most)
	for i in 240:
		shoe.tick(DT, [])
	near(shoe.scrape, 0.0, 0.01, "silent when it lies")


func _voices() -> Voices:
	var voices := Voices.new()
	tree.root.add_child(voices)
	return voices


func test_the_most_important_sounds_win() -> void:
	var voices := _voices()
	voices.quality = 0
	for i in 12:
		voices.shot(&"asphalt", Vector3.ZERO, 0.3, 1.0, 0.4)
	equal(voices.heard().size(), Voices.SHOTS[0], "no more than there are players")
	check(voices.shot(&"paint", Vector3.ZERO, 0.8, 1.0, 1.0), "the hit on the car takes one over")
	check(not voices.shot(&"asphalt", Vector3.ZERO, 0.1, 1.0, 0.1), "a soft knock does not")
	voices.free()


func test_the_same_take_never_plays_twice_in_a_row() -> void:
	var voices := _voices()
	var last: StringName = &""
	for i in 40:
		var take := voices._take(&"paint")
		check(take != last, "%s again" % take)
		last = take
	voices.free()


func test_only_the_nearest_engines_run() -> void:
	var voices := _voices()
	voices.quality = 1
	for n in 10:
		for i in 9:
			voices.hold(StringName("motor%d" % i), &"engine", Vector3(0.0, 0.0, -4.0 * i), 0.3, 1.0, 0.3)
		voices.settle(DT)
	equal(voices.holding().size(), Voices.HOLDS[1])
	voices.enabled = false
	equal(voices.holding().size(), 0)
	voices.free()


func _still_seconds(stop: HitStop) -> float:
	var lost := 0.0
	for i in 120:
		lost += DT * (1.0 - stop.tick(DT))
	return lost


func test_time_stands_still_for_a_moment_at_a_hard_hit() -> void:
	var stop := HitStop.new()
	near(_still_seconds(stop), 0.0, 0.0001, "nothing happened")
	stop.strike(_knock(Knock.Stuff.PAINT, 9.0), 1.0)
	near(stop.tick(DT), HitStop.STILL, 0.0001, "at once")
	near(_still_seconds(stop) + DT, 5.0 / 60.0, 0.003, "the hardest hit stops five frames")
	stop.strike(_knock(Knock.Stuff.GLASS, 9.0 * HitStop.HARD), 1.0)
	near(_still_seconds(stop), 3.0 / 60.0, 0.003, "the softest one three")


func test_soft_knocks_and_the_road_do_not_stop_the_time() -> void:
	for knock: Knock in [_knock(Knock.Stuff.PAINT, 1.0), _knock(Knock.Stuff.ROAD, 9.0)]:
		var stop := HitStop.new()
		stop.strike(knock, 1.0)
		near(_still_seconds(stop), 0.0, 0.0001)
	var off := HitStop.new()
	off.strike(_knock(Knock.Stuff.PAINT, 9.0), 0.0)
	near(_still_seconds(off), 0.0, 0.0001, "effects are turned off")


func test_a_shoe_that_rattles_along_the_car_stops_the_time_only_once() -> void:
	var stop := HitStop.new()
	var lost := 0.0
	for i in 20:
		stop.strike(_knock(Knock.Stuff.PAINT, 9.0), 1.0)
		lost += DT * (1.0 - stop.tick(DT))
	check(lost < 0.1, "%.3f s" % lost)


func test_a_slow_phone_does_not_stop_longer() -> void:
	var stop := HitStop.new()
	stop.strike(_knock(Knock.Stuff.PAINT, 9.0), 1.0)
	var lost := 0.0
	for i in 5:
		lost += 0.1 * (1.0 - stop.tick(0.1))
	near(lost, 5.0 / 60.0, 0.004)
