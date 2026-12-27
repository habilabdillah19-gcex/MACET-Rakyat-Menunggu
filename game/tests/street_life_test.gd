extends TestSuite
## Everything in the street has one clock: it stops, slows down and speeds up together, and what is seen fits what is heard.

const SAVE := "user://test_street.json"
const FRAME := 1.0 / 60.0

var _game: Game


func _play(level := 2) -> void:
	Game.save_file = SAVE
	SaveStore.new(SAVE).save({"schemaVersion": 1, "maxUnlockedLevel": level})
	_game = load("res://game.tscn").instantiate()
	tree.root.size = Vector2i(900, 1600)
	tree.root.add_child(_game)
	_game.set_process(false)
	await tree.process_frame
	_game.session.start_level(level)
	_game.session.begin()


func _close() -> void:
	_game.free()
	DirAccess.remove_absolute(SAVE)


func _until(condition: Callable, what: String) -> void:
	for i in 60 * 60:
		if condition.call():
			return
		_game.step(FRAME)
	check(false, "never happened: " + what)


## Lets go of the last shoe at the moment that hits, and waits until the film runs.
func _last_throw() -> void:
	var round := _game.session.round
	round.shoes_left = 1
	_until(func() -> bool:
		if not round.charging:
			_game.session.press()
		return round.will_hit(), "a good moment")
	_game.session.release()
	_game.step(FRAME)
	_game.step(FRAME)
	check(_game.world.round_view.outside, "the film runs")


func test_smoke_and_dust_stand_still_during_a_pause() -> void:
	await _play()
	_until(func() -> bool: return _game.world.round_view.vehicle_count() > 0, "the convoy")
	_game.session.pause()
	var clouds := _game.world.round_view.find_children("*", "CPUParticles3D", true, false)
	check(clouds.size() > 10)
	for cloud: Node in clouds:
		check(not cloud.can_process(), "%s goes on" % cloud.name)
	_game.session.resume()
	for cloud: Node in clouds:
		check(cloud.can_process(), "%s goes on again" % cloud.name)
	_close()


func test_all_clouds_are_as_slow_as_the_film() -> void:
	await _play()
	_last_throw()
	var view := _game.world.round_view
	var pace := view.film.pace()
	_game.step(FRAME)
	check(pace < 0.6)
	for car in view.vehicles():
		near(car._dust.speed_scale, pace, 0.001, "dust behind the wheels")
	for hawker: Hawker in view._hawkers.get_children():
		near(hawker._spill.speed_scale, pace, 0.001, "goods of the hawker")
	near(view.reactor.bursts.get_child(0).speed_scale, pace, 0.001, "clouds of a knock")
	_close()


func test_a_film_that_is_wound_on_takes_its_effects_along() -> void:
	await _play()
	_last_throw()
	_game._hurry = true
	_game.step(FRAME)
	near(_game.world.round_view.reactor.bursts.get_child(0).speed_scale, Game.HURRY_SPEED, 0.001)
	_close()


## The street must not freeze with running engines and dust behind wheels that stand still.
func test_the_convoy_drives_on_behind_the_result() -> void:
	await _play()
	_last_throw()
	_until(func() -> bool: return _game.session.phase == GameSession.Phase.RESULT, "the result")
	var round := _game.session.round
	check(not round.movers.is_empty(), "the car is still there")
	var car := round.movers[0]
	var from := car.x
	var score := round.score
	for i in 30:
		_game.step(FRAME)
	near((car.x - from) * car.direction, absf(car.speed) * 0.5, 0.3, "metres in half a second")
	_until(func() -> bool: return round.movers.is_empty(), "it leaves")
	equal(round.score, score)
	equal(_game.world.round_view.vehicle_count(), 0)
	_close()


func test_skidding_tyres_smoke_where_they_touch_the_road() -> void:
	for kind: ThrowRound.MoverKind in Vehicle.MODELS:
		var mover := ThrowRound.Mover.new()
		mover.kind = kind
		mover.direction = 1
		var vehicle := Vehicle.new(mover, false)
		tree.root.add_child(vehicle)
		var hubs: Array[Vector3] = []
		for wheel: Node3D in vehicle.find_children("Wheel_R*", "", true, false):
			hubs.append(wheel.global_position)
		var tyres := vehicle.tyres()
		equal(tyres.size(), 1 if kind == ThrowRound.MoverKind.ESCORT else 2, "back tyres")
		for tyre in tyres:
			check(hubs.any(func(hub: Vector3) -> bool: return Vector2(hub.x - tyre.x, hub.z - tyre.z).length() < 0.1 and tyre.y < 0.1), "smoke at %s, wheels at %s" % [tyre, hubs])
		vehicle.free()


func test_every_wheel_rolls_without_slipping() -> void:
	for kind: ThrowRound.MoverKind in Vehicle.MODELS:
		var mover := ThrowRound.Mover.new()
		mover.kind = kind
		mover.direction = 1
		var vehicle := Vehicle.new(mover, false)
		tree.root.add_child(vehicle)
		vehicle.follow(mover, Vector3(0.3, 0.0, 0.0), 0.0, FRAME, true, false)
		for wheel: Node3D in vehicle.find_children("Wheel_*", "", true, false):
			near(wheel.rotation.x * wheel.position.y, 0.3, 0.003, "%s of %s" % [wheel.name, ThrowRound.MoverKind.keys()[kind]])
		vehicle.free()


## Two engines that are about as loud must not take the player from each other in every frame.
func test_engines_do_not_take_turns() -> void:
	var voices := Voices.new()
	tree.root.add_child(voices)
	voices.quality = 0
	var changes := 0
	var last: Array[StringName] = []
	for i in 120:
		for n in 3:
			voices.hold(StringName("motor%d" % n), &"engine", Vector3.ZERO, 0.3 + 0.01 * sin(i * 0.5 + n * 2.1), 1.0, 0.3)
		voices.settle(FRAME)
		var now := voices.holding()
		now.sort()
		if i > 20 and now != last:
			changes += 1
		last = now
	equal(changes, 0, "changes in two seconds")
	voices.hold(&"near", &"skid", Vector3.ZERO, 0.4, 1.0, 0.7)
	for i in 20:
		for n in 3:
			voices.hold(StringName("motor%d" % n), &"engine", Vector3.ZERO, 0.3, 1.0, 0.3)
		voices.hold(&"near", &"skid", Vector3.ZERO, 0.4, 1.0, 0.7)
		voices.settle(FRAME)
	check(&"near" in voices.holding(), "what matters more still gets one")
	voices.free()


func test_sounds_come_in_at_once_in_slow_motion() -> void:
	await _play()
	var reactor := _game.world.round_view.reactor
	var shoe := Node3D.new()
	reactor.add_child(shoe)
	reactor.forget()
	reactor.pace = 0.1
	for i in 6:
		reactor.follow(FRAME * 0.1, [], _game.world.round_view.loose, shoe, 25.0, 0.0)
	for voice in reactor.voices._holds:
		if voice.key == &"air":
			check(voice.player.volume_linear > 0.25, "%.2f after a tenth of a second" % voice.player.volume_linear)
	check(&"air" in reactor.voices.holding())
	_close()


func test_nobody_honks_during_a_pause() -> void:
	await _play()
	_game.session.crowd_started.emit()
	_game.step(FRAME)
	check(_game._horn.playing, "the queue leans on the horn")
	_game.session.pause()
	for i in 4:
		await tree.create_timer(0.1).timeout
		_game.step(FRAME)
		check(not _game._horn.playing, "silent after %d tenths" % (i + 1))
	_close()


func test_nothing_is_kept_of_shoes_that_are_gone() -> void:
	await _play()
	var view := _game.world.round_view
	var type := ShoeType.all[0]
	view.loose.add(type, view._shoe_model(type), Vector3(0.0, 0.3, 4.0), Vector3(0.0, 0.3, 4.0), Vector3(0.0, 0.0, -6.0), Vector3.ZERO)
	var slid := false
	for i in 60 * 10:
		_game.step(FRAME)
		slid = slid or view.reactor._trails.keys().any(func(key: Object) -> bool: return key is ShoeTumble)
	check(slid, "it slid")
	check(not view.reactor._trails.keys().any(func(key: Variant) -> bool: return not is_instance_valid(key) or key is ShoeTumble), "forgotten")
	_close()


## OpenGL counts depth from -1 to 1. Without this, smoke is invisible and haze lies on the lens there.
func test_shaders_that_read_depth_know_both_renderers() -> void:
	for name: String in ["world/smoke", "world/rays", "world/smear", "materials/wet"]:
		var code: String = (load("res://%s.gdshader" % name) as Shader).code
		check("depth.gdshaderinc" in code, name)
		check(not RegEx.create_from_string("vec4\\([^;]*2\\.0 - 1\\.0, (raw|textureLod)").search(code), "%s mixes them up" % name)


## Every shoe has its own shape: a boot must not sink into the asphalt and a sneaker must not hover.
func test_every_shoe_comes_to_lie_on_the_road() -> void:
	await _play()
	var view := _game.world.round_view
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for type in ShoeType.all:
		for i in 6:
			var model := view._shoe_model(type)
			model.scale = Vector3.ONE * 1.5
			var turning := Vector3(random.randf_range(-9.0, 9.0), random.randf_range(-3.0, 3.0), random.randf_range(-5.0, 5.0))
			view.loose.add(type, model, Vector3(0.0, 1.0, 4.0), Vector3(0.0, 1.0, 4.0), Vector3(random.randf_range(-1.0, 1.0), 1.0, random.randf_range(1.0, 3.0)), turning)
			for n in 60 * 6:
				view.loose.tick(FRAME, [])
				if view.loose.lying() == 1:
					break
			equal(view.loose.lying(), 1, "%s lies still" % type.model)
			for n in 20:
				view.loose.tick(FRAME, [])
			var least := INF
			for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				for corner in part.mesh.get_faces():
					least = minf(least, (view.global_transform.affine_inverse() * part.global_transform * corner).y)
			check(absf(least) < 0.012, "%s: %.0f mm above the road" % [type.model, least * 1000.0])
			view.loose.clear()
	_close()


## The sky is almost as bright as the letters, and there is no panel behind them.
func test_letters_over_the_street_have_a_dark_edge() -> void:
	await _play()
	var labels := _game.hud.get_node("Top").find_children("*", "Label", true, false)
	labels.append(_game.screens.get_node("Menu/Middle/Note"))
	for label: Label in labels:
		check(label.get_theme_constant(&"outline_size") >= 6 and label.get_theme_color(&"font_outline_color").get_luminance() < 0.15, label.name)
	_close()


## The blur compares two pictures of one shot. The first picture of the film has nothing to compare with.
func test_the_film_starts_without_a_smear() -> void:
	await _play()
	_game.session.progress.quality = 2
	_game._apply_settings()
	var view := _game.world.round_view
	view.lens_effects = true
	view.outside = true
	view.tick(FRAME, false)
	check(not view._smear.visible, "first picture")
	view.tick(FRAME, false)
	check(view._smear.visible, "second picture")
	_close()


## Whichever way the convoy drives, the first shot shows the back of the thrower and the shoe that leaves the hand.
func test_the_film_begins_with_the_whole_thrower_in_the_picture() -> void:
	for side: float in [-1.0, 1.0]:
		var film := ThrowFilm.new(side)
		var start := Vector3(0.0, 0.0, 12.0)
		film.tick(FRAME, 0.0, true, Vector3(RoundView.HAND_OFFSET, 1.8, 12.0), start)
		var pose := Transform3D.IDENTITY.translated(film.place).looking_at(film.look)
		var half := tan(deg_to_rad(film.lens) / 2.0) * StreetCamera.SHAPE
		for x: float in [-0.25, RoundView.HAND_OFFSET + 0.08]:
			var seen := pose.affine_inverse() * (start + Vector3(x, 1.5, 0.0))
			check(absf(seen.x / -seen.z) < half, "%.2f m beside the middle, from side %d: %.0f %% of the way to the edge" % [x, side, 100.0 * absf(seen.x / -seen.z) / half])


## Nothing balances on its toe.
func test_no_shoe_stays_standing_on_its_toe() -> void:
	await _play()
	var view := _game.world.round_view
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var standing: Array[String] = []
	var awake := 0
	for type in ShoeType.all:
		var model := view._shoe_model(type)
		var shape := LooseShoes.shape(type, model)
		for i in 40:
			var facing := Quaternion(Vector3.RIGHT, PI / 2.0 * (1 if i % 2 else -1) + random.randf_range(-0.12, 0.12))
			var body := ShoeTumble.new(type, Vector3(0.0, 0.5, 4.0), Vector3.ZERO, facing, Vector3(random.randf_range(-1.0, 1.0), 0.0, random.randf_range(-1.0, 1.0)), 1.5, shape)
			for n in 60 * 6:
				body.tick(FRAME, [])
				if body.resting:
					break
			awake += int(not body.resting)
			# A boot may lie on toe and shaft, which is not as steep.
			if absf((body.turn * Vector3.FORWARD).y) > 0.88:
				standing.append(type.model)
	equal(standing.size(), 0, "of 240 stand upright: %s" % [standing.slice(0, 5)])
	check(awake < 6, "%d never lie still" % awake)
	_close()


class Phone:
	extends Object
	var backwards := 0
	func getActivity() -> Phone: return self
	func moveTaskToBack(_from_anywhere: bool) -> bool:
		backwards += 1
		return true


## Closing down can hang inside Godot after a street was drawn, so on Android the game steps aside like with the home button.
func test_back_in_the_menu_puts_the_game_aside_on_android() -> void:
	await _play()
	_game.session.pause()
	_game.session.open_menu()
	var phone := Phone.new()
	Engine.register_singleton("AndroidRuntime", phone)
	_game._go_back()
	equal(phone.backwards, 1)
	Engine.unregister_singleton("AndroidRuntime")
	phone.free()
	_close()


func test_a_hit_on_the_car_holds_the_street_but_not_the_sound() -> void:
	await _play()
	var round := _game.session.round
	_until(func() -> bool:
		if not round.charging:
			_game.session.press()
		return round.will_hit(), "a good moment")
	_game.session.release()
	_until(func() -> bool: return round.hits == 1, "a hit")
	_game.step(FRAME)
	var held := 0
	for i in 12:
		var car := _game.world.round_view.vehicles()[0]
		var before := car.position.x
		_game.step(FRAME)
		held += int(_game.world.round_view.reactor.pace < 0.1)
		near(_game.world.round_view.reactor.voices.pace, 1.0, 0.001, "the bang keeps its pitch")
		if _game.world.round_view.reactor.pace < 0.1:
			check(absf(car.position.x - before) < 0.01, "the car stands")
	check(held in range(2, 6), "held for %d frames" % held)
	_close()


func test_every_kind_of_shoe_stops_the_time_when_it_hits() -> void:
	for type in ShoeType.all:
		await _play()
		var stops := []
		_game.world.round_view.reactor.reacted.connect(func(knock: Knock) -> void:
			if knock.stuff != Knock.Stuff.ROAD:
				stops.append(knock.strength()))
		_game.session.phase = GameSession.Phase.READY
		_game.session.progress.daily_wins = 60
		_game.session.choose_shoe(type.kind)
		_game.session.begin()
		var round := _game.session.round
		_until(func() -> bool:
			if not round.charging:
				_game.session.press()
			return round.will_hit(), "a good moment")
		_game.session.release()
		_until(func() -> bool: return not stops.is_empty(), type.name + " reaches the car")
		check(not stops.is_empty() and stops[0] >= HitStop.HARD, "%s: %s" % [type.name, stops])
		_close()


func test_reduced_motion_has_no_hit_stop() -> void:
	await _play()
	_game.session.progress.reduced_motion = true
	_game.world.round_view.reactor.knock(Knock.new(Knock.Stuff.PAINT, Vector3.ZERO, Vector3.UP, 9.0, 0.0, 0.4))
	_game.step(FRAME)
	near(_game.world.round_view.reactor.pace, 1.0, 0.001)
	_close()
