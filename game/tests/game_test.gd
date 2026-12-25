extends TestSuite
## Plays the real game scene with real touches. Time is stepped by hand, so the result is the same
## on a slow computer.

const SAVE := "user://test_save.json"
const FRAME := 1.0 / 60.0

var _game: Game


func _open(unlocked := 1) -> void:
	Game.save_file = SAVE
	SaveStore.new(SAVE).save({"schemaVersion": 1, "maxUnlockedLevel": unlocked})
	await _reopen()


func _reopen() -> void:
	_game = load("res://game.tscn").instantiate()
	tree.root.size = Vector2i(900, 1600)
	tree.root.add_child(_game)
	_game.set_process(false)
	await tree.process_frame


func _close() -> void:
	_game.free()
	DirAccess.remove_absolute(SAVE)


func _touch(control: Control, down: bool, finger := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.pressed = down
	event.position = control.get_global_rect().get_center()
	tree.root.push_input(event)


## Regular buttons react to the mouse, which Godot emulates from the first finger.
func _tap(button: Button) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		tree.root.push_input(event)


func _until(condition: Callable, what: String) -> void:
	for i in 60 * 60:
		if condition.call():
			return
		_game.step(FRAME)
	check(false, "never happened: " + what)


## Holds and releases the real button so that the shoe meets the target.
func _throw_at_target() -> void:
	var level := _game.session.level
	var power := ThrowPhysics.power_for(level.distance, 1.1)
	var lead := level.charge_seconds * power + ThrowPhysics.time_to(level.distance, power)
	_until(func() -> bool:
		for m in _game.session.round.movers:
			if m.kind == ThrowRound.MoverKind.TARGET:
				return m.x * m.direction < 0.0 and -m.x * m.direction < level.speed * lead
		return false, "the target comes")
	_touch(_game.hud.throw_button, true)
	check(_game.session.round.charging, "charging")
	while _game.session.round.charging and _game.session.round.power() < power:
		_game.step(FRAME / 2.0)
	_touch(_game.hud.throw_button, false)
	check(_game.session.round.flying, "flying")


func test_story_comes_first_and_then_a_throw_hits() -> void:
	await _open()
	_tap(_game.screens.get_node("%MenuPlay"))
	equal(_game.session.phase, GameSession.Phase.STORY)
	check(_game.world.story.visible and not _game.world.round_view.visible, "only the story is visible")
	check(not _game.hud.visible, "no game interface during the story")
	_until(func() -> bool: return _game.session.phase == GameSession.Phase.READY, "the story ends")
	check(_game.world.round_view.visible and not _game.world.story.visible, "back to the round")
	_tap(_game.screens.get_node("%ReadyStart"))
	_throw_at_target()
	_until(func() -> bool: return not _game.session.round.flying, "the shoe lands")
	equal(_game.session.round.hits, 1, "hits")
	check(_game.hud.burst.visible, "the party")
	_close()


func test_horn_works_with_a_second_finger_while_charging() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	_until(func() -> bool: return _game.world.round_view.vehicle_count() > 0, "the convoy")
	_touch(_game.hud.throw_button, true, 0)
	_game.step(FRAME)
	_touch(_game.hud.horn_button, true, 1)
	check(_game.session.round.horn_time > 0.0, "the horn sounds")
	_touch(_game.hud.horn_button, false, 1)
	check(_game.session.round.charging, "still charging")
	_touch(_game.hud.throw_button, false, 0)
	check(_game.session.round.flying, "thrown")
	_close()


func test_pause_freezes_the_round_and_cancels_the_throw() -> void:
	await _open(2)
	_game.session.start_level(2)
	check(_game.session.choose_shoe(ShoeType.Kind.SANDAL))
	_game.session.begin()
	_until(func() -> bool: return not _game.session.round.movers.is_empty(), "the convoy")
	_touch(_game.hud.throw_button, true)
	_game.step(FRAME)
	_tap(_game.hud.pause_button)
	equal(_game.session.phase, GameSession.Phase.PAUSED)
	var x := _game.session.round.movers[0].x
	for i in 30:
		_game.step(FRAME)
	equal(_game.session.round.movers[0].x, x, "the car stands still")
	_touch(_game.hud.throw_button, false)
	check(not _game.session.round.flying, "no throw after the pause")
	_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	equal(_game.session.phase, GameSession.Phase.PLAYING, "the back button resumes")
	_close()


func test_camera_rides_back_smoothly() -> void:
	await _open(20)
	var view := _game.world.round_view
	_game.session.start_level(2)
	_until(func() -> bool: return absf(view.distance - view.target_distance) < 0.05, "the front row")
	var front := view.camera.position.z
	_game.session.open_level_select()
	_game.session.start_level(20)
	var last := view.distance
	while view.distance < view.target_distance - 0.1:
		_game.step(FRAME)
		if view.distance <= last:
			check(false, "moved the wrong way")
			break
		last = view.distance
	check(view.camera.position.z > front + 12.0, "far behind")
	_close()


func test_every_level_can_be_shown_with_every_shoe() -> void:
	await _open(20)
	_game.session.progress.daily_stars = 60
	for id in range(1, 21):
		_game.session.start_level(id)
		_game.session.finish_story()
		_game.session.choose_shoe((id % ShoeType.all.size()) as ShoeType.Kind)
		_game.session.begin()
		_throw_at_target()
		_until(func() -> bool: return not _game.session.round.flying, "the shoe lands")
		equal(_game.world.round_view.vehicle_count(), _game.session.round.movers.size(), "vehicles in level %d" % id)
		_game.session.pause()
		_game.session.open_level_select()
	_close()


func test_progress_survives_a_restart() -> void:
	await _open()
	_game.session.start_level(1)
	_game.session.finish_story()
	_game.session.begin()
	while _game.session.phase == GameSession.Phase.PLAYING and failures.is_empty():
		_throw_at_target()
		_until(func() -> bool: return _game.session.phase != GameSession.Phase.PLAYING \
			or _game.session.round.can_charge(), "the next shoe")
	check(_game.session.result != null and _game.session.result.passed, "level 1 passed")
	var best := _game.session.progress.best_score(1)
	_game.free()
	await _reopen()
	equal(_game.session.progress.max_unlocked, 2, "unlocked")
	equal(_game.session.progress.best_score(1), best, "best score")
	_close()


func test_interface_fits_phones_and_tablets() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	_game.step(FRAME)
	var names: Array[String] = ["Top/Title", "Top/ScorePill", "Top/LevelDisc", "Top/Pause", "Top/Traffic", "Top/ObjectivePill",
		"Top/ShoesPill", "Top/Anger", "Top/MissionPill", "Bottom/Minimap", "Bottom/RowPill", "Bottom/Power", "Bottom/Throw", "Bottom/Horn"]
	for screen: Vector2i in [Vector2i(900, 1600), Vector2i(1080, 2400), Vector2i(2136, 3200), Vector2i(1600, 2560)]:
		tree.root.size = screen
		await tree.process_frame
		var area := tree.root.get_visible_rect()
		for i in names.size():
			var rect := (_game.hud.get_node(names[i]) as Control).get_global_rect()
			check(area.encloses(rect), "%s leaves the screen %s" % [names[i], screen])
			for j in i:
				check(not rect.intersects((_game.hud.get_node(names[j]) as Control).get_global_rect()),
					"%s overlaps %s on %s" % [names[i], names[j], screen])
	# 48 dp on a phone that is 360 dp wide is 120 units here. Menu buttons are wide, so 104 is enough.
	for button: Control in [_game.hud.pause_button, _game.hud.horn_button, _game.hud.throw_button]:
		check(minf(button.size.x, button.size.y) >= 120.0, button.name + " is too small to touch")
	_close()


func test_aim_line_ends_on_the_car_on_screen() -> void:
	await _open(2)
	_game.session.start_level(2)
	_until(func() -> bool: return absf(_game.world.round_view.distance - 13.0) < 3.0, "the front row")
	var camera := _game.world.round_view.camera
	var middle := camera.to_screen(Vector3(0.0, RoundView.LOOK_HEIGHT, 0.0))
	near(middle.x, 450.0, 1.0, "the lane is in the middle")
	near(middle.y, 800.0, 1.0, "and at eye level on a 9:16 screen")
	check(camera.to_screen(Vector3(1.0, 1.5, 0.0)).x > middle.x + 20.0, "right is right")
	_close()


func _screen(name: String) -> Control:
	return _game.screens.get_node("%" + name)


func test_settings_open_from_the_menu_and_survive_a_restart() -> void:
	await _open()
	_tap(_screen("MenuSettings"))
	check(_screen("Settings").visible and not _screen("Menu").visible, "settings instead of the menu")
	for name: String in ["StreetSoundSwitch", "HornSwitch", "StrobeSwitch", "MotionSwitch"]:
		_tap(_screen(name))
	_tap(_screen("Quality2"))
	_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(_screen("Menu").visible and not _screen("Settings").visible, "back to the menu")
	_game.free()
	await _reopen()
	var p := _game.session.progress
	equal([p.street_sound, p.horn_sound, p.strobe, p.reduced_motion, p.quality], [false, false, false, true, 2])
	_close()


func test_settings_open_during_a_pause_and_return_to_it() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	_game.step(FRAME)
	_game.session.pause()
	_tap(_screen("PausedSettings"))
	check(_screen("Settings").visible and not _screen("Paused").visible, "settings")
	_tap(_screen("SettingsBack"))
	check(_screen("Paused").visible, "back to the pause")
	equal(_game.session.phase, GameSession.Phase.PAUSED)
	_close()


func test_credits_privacy_and_about_can_be_read_in_the_game() -> void:
	await _open()
	_tap(_screen("MenuSettings"))
	for page: Array in [["OpenCredits", "OpenStreetMap"], ["OpenCredits", "Shopify"], ["OpenCredits", "Godot"],
			["OpenPrivacy", "tidak mengumpulkan"], ["OpenAbout", ProjectSettings.get_setting("application/config/version")]]:
		_tap(_screen(page[0]))
		check(page[1] in (_screen("PageText") as Label).text, "%s mentions %s" % page)
		_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(_screen("Settings").visible, "back to the settings")
	_close()


func test_sounds_can_be_switched_off() -> void:
	await _open(2)
	(_screen("HornSwitch") as SwitchRow).button_pressed = false
	(_screen("StreetSoundSwitch") as SwitchRow).button_pressed = false
	_game.session.start_level(2)
	_game.session.begin()
	for i in 60:
		_game.step(FRAME)
	_game.session.horn()
	check(not (_game.get_node("Horn") as AudioStreamPlayer).playing, "the horn is silent")
	equal((_game.get_node("StreetSound/Street") as AudioStreamPlayer).volume_linear, 0.0, "the street is silent")
	(_screen("HornSwitch") as SwitchRow).button_pressed = true
	_game.session.horn()
	check((_game.get_node("Horn") as AudioStreamPlayer).playing, "and back on")
	_close()


func test_angry_crowd_throws_with_the_horn_button() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var round := _game.session.round
	round.anger = 1.0
	_until(round.crowd_ready, "the official comes")
	_game.step(FRAME)
	equal((_game.hud.get_node("%HornText") as Label).text, "Serbu!")
	_touch(_game.hud.horn_button, true, 0)
	_touch(_game.hud.horn_button, false, 0)
	var most := 0
	while round.crowd_active():
		_game.step(FRAME)
		equal(_game.world.round_view.crowd_count(), round.crowd_shoes.size(), "shoes in the air")
		most = maxi(most, round.crowd_shoes.size())
	check(most >= 5, "a real shower")
	equal(round.hits, 1)
	_close()


func test_stars_are_shown_on_the_level_list_and_the_result() -> void:
	await _open(3)
	_game.session.progress.record(2, 400, true, 2)
	_game.session.open_level_select()
	equal((_screen("LevelGrid").get_child(1).get_node("%Stars") as StarRow).earned, 2)
	_game.session.start_level(2)
	_game.session.begin()
	_game.session.round.hits = _game.session.level.required_hits
	_until(func() -> bool: return _game.session.phase == GameSession.Phase.RESULT, "the end")
	equal((_screen("ResultStars") as StarRow).earned, _game.session.result.stars)
	_close()


## More than three flashes a second can trigger seizures.
func test_strobe_is_slow_enough_to_be_safe_and_can_be_switched_off() -> void:
	for side: int in 2:
		var flashes := 0
		var was := 1.0
		for i in 600:
			var now := Vehicle.strobe_level(i / 60.0, side, true)
			flashes += int(now > 0.6 and was <= 0.6)
			was = now
		check(flashes >= 10 and flashes <= 30, "%d flashes in ten seconds" % flashes)
		equal(Vehicle.strobe_level(0.1, side, false), Vehicle.strobe_level(0.4, side, false), "steady when off")


func test_menu_shows_what_is_waiting() -> void:
	await _open(1)
	check((_screen("MenuDaily") as Button).disabled and (_screen("MenuEndless") as Button).disabled, "closed for a beginner")
	_close()
	await _open(5)
	_game.session.progress.endless_best = 12
	_game.session.start_endless()
	equal(_game.session.mode, GameSession.Mode.ENDLESS)
	_game.session.begin()
	_game.step(FRAME)
	check("12" in (_game.hud.get_node("%Mission") as Label).text, "the record to beat")
	_game.session.round.hits = 13
	_game.session.round.shoes_left = 0
	_until(func() -> bool: return _game.session.phase == GameSession.Phase.RESULT, "the end")
	equal((_screen("ResultTitle") as Label).text, "Rekor baru!")
	check(not _screen("ResultStars").visible, "no stars in this mode")
	_tap(_screen("ResultMenu"))
	check("13" in (_screen("MenuEndless") as Button).text, "the new record in the menu")
	_close()


func test_daily_is_closed_in_the_menu_once_it_is_done() -> void:
	await _open(5)
	_tap(_screen("MenuDaily"))
	equal(_game.session.mode, GameSession.Mode.DAILY)
	_game.session.begin()
	_game.session.round.hits = _game.session.level.required_hits
	_until(func() -> bool: return _game.session.phase == GameSession.Phase.RESULT, "the end")
	check(not _screen("ResultRetry").visible, "nothing left to retry")
	_tap(_screen("ResultMenu"))
	check((_screen("MenuDaily") as Button).disabled, "closed until tomorrow")
	_close()


func test_locked_shoes_say_how_many_stars_they_need() -> void:
	await _open(2)
	_game.session.start_level(2)
	var card: ShoeCard = _screen("ShoeGrid").get_child(ShoeType.Kind.HEEL)
	check(card.disabled and "30" in (card.get_node("%Note") as Label).text)
	check(not (_screen("ShoeGrid").get_child(ShoeType.Kind.SANDAL) as ShoeCard).disabled)
	_close()
