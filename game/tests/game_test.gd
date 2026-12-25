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
	check(_game.session.choose_shoe(ShoeType.Kind.BOOT))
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
		"Top/ShoesPill", "Bottom/Minimap", "Bottom/RowPill", "Bottom/Power", "Bottom/Throw", "Bottom/Horn"]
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
