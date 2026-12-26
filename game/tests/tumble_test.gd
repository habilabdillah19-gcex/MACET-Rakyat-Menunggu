extends TestSuite
## What a shoe does after it hits something: it must obey mechanics, and touch what the rules say it hit.

const DT := 1.0 / 60.0


func _tumble(from: Vector3, velocity: Vector3, kind := ShoeType.Kind.SNEAKER) -> ShoeTumble:
	return ShoeTumble.new(ShoeType.all[kind], from, velocity, Quaternion.IDENTITY, Vector3(-12.0, 0.0, 0.0))


func _car(speed := 0.0) -> ShoeTumble.Solid:
	var car := ShoeTumble.Solid.new(Vehicle.shape(ThrowRound.MoverKind.TARGET))
	car.pose = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	car.velocity = Vector3(speed, 0.0, 0.0)
	return car


func test_it_falls_bounces_lower_and_comes_to_rest_on_the_road() -> void:
	for type in ShoeType.all:
		var shoe := _tumble(Vector3(0.0, 1.8, 5.0), Vector3(0.5, 0.0, -4.0), type.kind)
		var energy := shoe.energy()
		var seconds := 0.0
		while not shoe.resting and seconds < 10.0:
			shoe.tick(DT, [])
			seconds += DT
			check(shoe.energy() <= energy + 0.02, "%s gains energy" % type.name)
			energy = shoe.energy()
			check(shoe.lowest() > -0.03, "%s sinks into the road" % type.name)
		check(shoe.resting and seconds < 6.0, "%s lies still after %.1f s" % [type.name, seconds])
		check(shoe.place.y < 0.3, "%s lies on the road" % type.name)


func test_it_springs_back_from_the_side_of_the_car() -> void:
	var shoe := _tumble(Vector3(0.0, 1.2, 1.6), Vector3(0.0, -2.0, -16.0))
	var touched := [0]
	shoe.struck.connect(func(speed: float, _place: Vector3, normal: Vector3, solid: ShoeTumble.Solid) -> void:
		if solid != null:
			touched[0] += 1
			if touched[0] == 1:
				check(speed > 10.0, "a hard knock, %.1f m/s" % speed)
				check(normal.z > 0.5, "the side faces the thrower"))
	var car := _car()
	for i in 60:
		shoe.tick(DT, [car])
		check(shoe.place.z > 0.5, "never inside the car")
	check(touched[0] >= 1)
	check(shoe.place.z > 1.5, "back towards the thrower, at %.2f m" % shoe.place.z)


func test_a_driving_car_takes_the_shoe_along() -> void:
	var still := _tumble(Vector3(0.0, 1.0, 1.6), Vector3(0.0, 0.0, -14.0))
	var dragged := _tumble(Vector3(0.0, 1.0, 1.6), Vector3(0.0, 0.0, -14.0))
	var parked := _car()
	var driving := _car(8.0)
	for i in 30:
		still.tick(DT, [parked])
		dragged.tick(DT, [driving])
		driving.pose.origin.x += 8.0 * DT
	check(dragged.place.x > still.place.x + 0.3, "%.2f and %.2f" % [dragged.place.x, still.place.x])


func test_wood_springs_further_than_leather() -> void:
	var far: Array[float] = []
	for kind in [ShoeType.Kind.CLOG, ShoeType.Kind.LOAFER]:
		var shoe := ShoeTumble.new(ShoeType.all[kind], Vector3(0.0, 1.0, 1.6), Vector3(0.0, 0.0, -14.0), Quaternion.IDENTITY, Vector3.ZERO)
		for i in 20:
			shoe.tick(DT, [_car()])
		far.append(shoe.place.z)
	check(far[0] > far[1] + 0.2, "clog %.2f, loafer %.2f" % far)


func test_the_frame_rate_does_not_change_the_flight() -> void:
	var ends: Array[Vector3] = []
	for rate: float in [30.0, 60.0, 120.0]:
		var shoe := _tumble(Vector3(0.0, 1.3, 1.6), Vector3(0.0, -1.0, -15.0))
		for i in int(rate):
			shoe.tick(1.0 / rate, [_car()])
		ends.append(shoe.place)
	near(ends[0].distance_to(ends[2]), 0.0, 0.02)
	near(ends[1].distance_to(ends[2]), 0.0, 0.02)


## The rules use a box, the picture the real bodywork. A hit that flies past the car would be a lie.
func test_every_hit_of_the_rules_touches_the_car() -> void:
	var missed := 0
	var tried := 0
	for type in ShoeType.all:
		for distance: float in [12.0, 18.0, 24.0, 30.0]:
			for step in 60:
				var power := 0.2 + 0.8 * step / 60.0
				var t := 0.0
				var at := Vector2.ZERO
				var waiting: Array[float] = [-1.9, 0.0, 1.9]
				while not waiting.is_empty():
					t += 1.0 / 120.0
					at = ThrowPhysics.position(power, t)
					if at.y <= 0.05 or at.x > distance + 3.0:
						break
					if absf(at.x - distance) >= ThrowRound.CAR_HALF_WIDTH + type.radius:
						continue
					for along: float in waiting.duplicate():
						if at.y < ThrowRound.height_at(ThrowRound.MoverKind.TARGET, along) + type.radius:
							waiting.erase(along)
							tried += 1
							missed += int(not _reaches(type, power, t, distance, along))
	check(tried > 600, "%d hits" % tried)
	check(missed <= tried / 50, "%d of %d fly past" % [missed, tried])


func _reaches(type: ShoeType, power: float, t: float, distance: float, along: float) -> bool:
	var at := ThrowPhysics.position(power, t)
	var before := ThrowPhysics.position(power, t - 0.001)
	var speed := (at - before) / 0.001
	var spot := ThrowRound.contact(ThrowRound.MoverKind.TARGET, along, at.y, at.x - distance)
	var shoe := ShoeTumble.new(type, Vector3(along, spot.x, -spot.y), Vector3(0.0, speed.y, -speed.x), Quaternion.IDENTITY, Vector3(-12.0, 0.0, 0.0))
	var touched := [false]
	shoe.struck.connect(func(_s: float, _p: Vector3, _n: Vector3, solid: ShoeTumble.Solid) -> void: touched[0] = touched[0] or solid != null)
	var car := _car()
	for i in 20:
		shoe.tick(DT, [car])
	return touched[0]


func test_the_car_rocks_on_its_springs_and_settles() -> void:
	var car := Vehicle.Springs.new()
	car.knock(Vector3(0.9, 1.4, 0.0), Vector3(-8.0, 0.0, 0.0))
	var most := 0.0
	for i in 60:
		car.tick(DT)
		most = maxf(most, absf(car.roll))
	check(most > deg_to_rad(0.4) and most < deg_to_rad(4.0), "leans %.2f degrees" % rad_to_deg(most))
	for i in 240:
		car.tick(DT)
	near(car.roll, 0.0, 0.001)
	near(car.pitch, 0.0, 0.001)


## The bonnet is lower than the roof. A shoe that passes a metre above it is no hit.
func test_a_shoe_over_the_bonnet_flies_on() -> void:
	for direction: int in [-1, 1]:
		var round := ThrowRound.new(Make.level())
		var car := ThrowRound.Mover.new()
		car.kind = ThrowRound.MoverKind.TARGET
		car.direction = direction
		car.z = 14.0
		car.half_length = ThrowRound.CAR_HALF_LENGTH
		car.half_width = ThrowRound.CAR_HALF_WIDTH
		car.height = ThrowRound.CAR_HEIGHT
		var bonnet_in_front := -2.0 * direction
		equal(round._touched(car, bonnet_in_front, 1.8, 14.0), -1, "over the bonnet")
		equal(round._touched(car, bonnet_in_front, 1.1, 14.0), ThrowRound.Outcome.HIT, "against the bonnet")
		equal(round._touched(car, -bonnet_in_front, 1.8, 14.0), ThrowRound.Outcome.HIT, "against the back")


func test_the_drawn_shoe_moves_every_frame_in_slow_motion() -> void:
	var shoe := _tumble(Vector3(0.0, 2.0, 5.0), Vector3(0.0, 0.0, -6.0))
	var last := shoe.drawn_place()
	for i in 40:
		shoe.tick(DT * 0.1, [])
		check(shoe.drawn_place().distance_to(last) > 0.004, "stands still at frame %d" % i)
		last = shoe.drawn_place()


func test_the_film_keeps_facing_the_lane_when_the_shoe_flies_past_the_camera() -> void:
	var film := ThrowFilm.new(1.0)
	film.tick(1.0 / 60.0, 1.0, true, Vector3(0.0, 1.3, 1.0), Vector3(0.0, 0.0, 12.0))
	for i in 180:
		film.tick(1.0 / 60.0, 1.0, false, Vector3(0.5, 0.1, minf(1.0 + i * 0.05, 7.0)), Vector3(0.0, 0.0, 12.0))
		check(film.place.z - film.look.z > 1.5, "it turns round at frame %d" % i)
