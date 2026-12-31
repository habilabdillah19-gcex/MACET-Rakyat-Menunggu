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


## With the last shoe gone nobody should wait for the next convoy: the level is about to end.
func test_a_convoy_that_gets_away_after_the_last_shoe_does_not_ask_to_wait() -> void:
	await _open()
	_game.session.start_level(1)
	_game.session.finish_story()
	_game.session.begin()
	_game.session.target_escaped.emit()
	var note: Label = _game.hud.get_node("%ToastNote")
	equal(note.text, "Tunggu rombongan berikutnya")
	_game.session.round.shoes_left = 0
	_game.session.target_escaped.emit()
	equal(note.text, "Sepatumu habis")
	_close()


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
	_tap(_screen("MenuPlay"))
	equal(_game.session.phase, GameSession.Phase.JUNCTION_SELECT, "a beginner picks a place first")
	await tree.process_frame
	_tap(_screen("JunctionList").get_child(0) as Button)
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
	_game.session.progress.daily_wins = 60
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
	var names: Array[String] = ["Top/Title", "Top/ScoreBox", "Top/LevelBox", "Top/Pause", "Top/Traffic",
		"Top/Shoes", "Top/Anger", "Top/Extra", "Bottom/Minimap", "Bottom/Power", "Bottom/Throw", "Bottom/Horn"]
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
	for page: Array in [["OpenCredits", "OpenStreetMap"], ["OpenCredits", "Shopify"], ["OpenCredits", "Godot"], ["OpenCredits", "CMU"],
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


func test_result_and_level_list_have_no_stars_or_missions() -> void:
	await _open(3)
	for screen: Control in [_screen("Levels"), _screen("Ready"), _screen("Result"), _screen("Menu")]:
		for label: Node in screen.find_children("*", "Label", true, false) + screen.find_children("*", "Button", true, false):
			var words := String(label.get("text")).to_lower()
			check(not "misi" in words and not "bintang" in words, "%s: %s" % [label.name, words])
	_close()


## Indonesian law gives the police blue lamps. Each side fires a burst of short pulses, then the other side.
func test_the_strobes_are_blue_and_fire_in_bursts_from_side_to_side() -> void:
	check(Vehicle.STROBE_COLOR.b > Vehicle.STROBE_COLOR.r * 3.0, "blue: %s" % Vehicle.STROBE_COLOR)
	var pulses := [0, 0]
	var lit := [false, false]
	var turns := 0
	var last := -1
	for i in 2400:
		var bright := 0
		for side in 2:
			var now := Vehicle.strobe_level(i / 600.0, side, true) > 0.5
			bright += int(now)
			if now and not lit[side]:
				pulses[side] += 1
				turns += int(side != last)
				last = side
			lit[side] = now
		check(bright < 2, "never both sides at once")
	check(pulses[0] >= turns / 2 * 2, "%s pulses in %d turns" % [pulses, turns])
	check(turns >= 8 and turns <= 14, "%d turns in four seconds" % turns)


func test_the_strobes_are_steady_when_off() -> void:
	for side in 2:
		equal(Vehicle.strobe_level(0.1, side, false), Vehicle.strobe_level(0.4, side, false), "side %d" % side)


## A lamp without shadows shines through the car and paints the shade under it. In the sun a strobe lights nothing.
func test_no_vehicle_colours_the_road_under_it() -> void:
	for kind: ThrowRound.MoverKind in Vehicle.MODELS:
		var mover := ThrowRound.Mover.new()
		mover.kind = kind
		mover.direction = 1
		var vehicle := Vehicle.new(mover, true)
		equal(vehicle.find_children("*", "Light3D", true, false).size(), 0, "vehicle %d" % kind)
		vehicle.free()


func test_the_note_in_the_menu_is_not_cut_off() -> void:
	await _open()
	var note: Label = _game.screens.get_node("Menu/Middle/Note")
	check(note.get_rect().end.x <= 900.0, "ends at %.0f of 900" % note.get_rect().end.x)
	_close()


func test_no_hits_or_record_are_counted_over_the_street() -> void:
	await _open(5)
	_game.session.start_level(2)
	_game.session.begin()
	_game.step(FRAME)
	for label: Label in _game.hud.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			check(not ("Kena" in label.text or "Rekor" in label.text), label.text)
	_close()


func test_locked_shoes_say_how_many_wins_they_need() -> void:
	await _open(2)
	_game.session.start_level(2)
	var card: ShoeCard = _screen("ShoeGrid").get_child(ShoeType.Kind.HEEL)
	check(card.disabled and str(card.shoe.wins_needed) in (card.get_node("%Note") as Label).text)
	check(not (_screen("ShoeGrid").get_child(ShoeType.Kind.SANDAL) as ShoeCard).disabled)
	_close()


func test_settings_are_an_icon_in_the_corner() -> void:
	await _open(5)
	var gear: Button = _screen("MenuSettings")
	var area := gear.get_global_rect()
	equal(gear.text, "", "an icon without words")
	check(area.end.x > 860.0 and area.position.y < 60.0, "in the corner: %s" % area)
	check(area.size.x >= 120.0 and area.size.y >= 120.0, "large enough to touch")
	_close()


func test_the_menu_offers_the_level_and_the_place_only() -> void:
	await _open(5)
	var offered := _game.screens.get_node("Menu/Middle").find_children("*", "Button", true, false).map(func(b: Node) -> String: return b.name)
	equal(offered, ["MenuPlay", "MenuJunctions"])
	_close()


## Words and numbers stand on the picture itself. Only things to press have a shape around them.
func test_no_text_has_a_panel_behind_it() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	_game.step(FRAME)
	for screen: Control in [_game.hud, _screen("Ready"), _screen("Result"), _screen("Story"), _screen("Page")]:
		var plates: Array[Node] = screen.find_children("*", "Panel", true, false)
		for label: Label in screen.find_children("*", "Label", true, false):
			if _button_above(label):
				continue
			for plate: Panel in plates:
				check(plate is HoldButton or not plate.get_global_rect().intersects(label.get_global_rect()),
					"%s is behind %s" % [plate.name, label.name])
	_close()


func _button_above(node: Node) -> bool:
	while node != null and not (node is HoldButton or node is BaseButton):
		node = node.get_parent()
	return node != null


func test_horn_button_is_an_icon_without_words() -> void:
	await _open()
	var button := _game.hud.horn_button
	equal(button.find_children("*", "Label", true, false).size(), 0, "no words")
	var icons := button.find_children("*", "HornIcon", true, false)
	equal(icons.size(), 1)
	near((icons[0] as Control).get_global_rect().get_center().distance_to(button.get_global_rect().get_center()), 0.0, 8.0, "in the middle")
	_close()


func test_aim_line_changes_colour_when_it_is_time_to_let_go() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var line: AimLine = _game.get_node("%AimLine")
	_until(func() -> bool: return not _game.session.round.movers.is_empty(), "the convoy")
	_touch(_game.hud.throw_button, true)
	_game.step(FRAME)
	var early := line.color()
	equal((_game.hud.get_node("%ThrowText") as Label).text, "Tahan")
	_until(_game.session.round.will_hit, "the moment to let go")
	check(_apart(early, line.color()) > 0.5, "%s is too much like %s" % [early, line.color()])
	check(_game.effects.player(&"ready").playing, "and it can be heard")
	_touch(_game.hud.throw_button, false)
	_until(func() -> bool: return not _game.session.round.flying, "the shoe lands")
	equal(_game.session.round.hits, 1, "the colour keeps its promise")
	_close()


func test_start_grid_shows_the_place_in_the_queue_for_a_moment() -> void:
	await _open(20)
	_game.session.start_level(20)
	_game.session.finish_story()
	_game.session.begin()
	_game.step(FRAME)
	var grid: StartGrid = _game.hud.get_node("%StartGrid")
	check(grid.visible and grid.size.x >= 800.0 and grid.size.y >= 600.0, "large: %s" % grid.size)
	equal(grid.place, "P29")
	equal(grid.note, "Barisan belakang")
	for label: Label in _game.hud.find_children("*", "Label", true, false):
		check(not "posisi" in label.text.to_lower() and not "barisan" in label.text.to_lower(), "%s stays on the screen" % label.name)
	var shown := 0
	while grid.visible and shown < 1000:
		_game.step(FRAME)
		shown += 1
	check(shown > 90 and shown < 180, "%d frames" % shown)
	_game.session.pause()
	_game.session.resume()
	_game.step(FRAME)
	check(not grid.visible, "not again after a pause")
	_game.session.pause()
	_game.session.retry()
	_game.session.begin()
	_game.step(FRAME)
	check(grid.visible, "again in a new attempt")
	_touch(_game.hud.throw_button, true)
	for i in 25:
		_game.step(FRAME)
	check(not grid.visible, "makes way for a throw")
	_close()


func test_the_game_is_called_puk_ketimpuk_everywhere() -> void:
	equal(ProjectSettings.get_setting("application/config/name"), "Puk-Ketimpuk")
	var export := ConfigFile.new()
	export.load("res://export_presets.cfg")
	equal(export.get_value("preset.0.options", "package/name"), "Puk-Ketimpuk")
	equal(export.get_value("preset.0.options", "package/unique_name"), "com.habilabdillah.nimpuk", "updates still install over the old one")
	check("Puk-Ketimpuk" in Pages.about())
	await _open()
	var titles := 0
	for label: Node in _game.find_children("*", "Label", true, false):
		var words := (label as Label).text.to_upper().replace("\n", "")
		check(not "NIMPUK-" in words and not "PUK-PUK" in words, label.name)
		titles += int(words == "PUK-KETIMPUK")
	equal(titles, 2, "in the menu and while playing")
	_close()


func _apart(a: Color, b: Color) -> float:
	return Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b))


## It used to begin in the middle of the sky, far from the shoe.
func test_aim_line_runs_from_the_shoe_in_the_hand_to_the_landing_place() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var line: AimLine = _game.get_node("%AimLine")
	var view := _game.world.round_view
	var round := _game.session.round
	_until(func() -> bool: return not round.movers.is_empty(), "the convoy")
	_touch(_game.hud.throw_button, true)
	_until(round.will_hit, "the moment to let go")
	var points := line.points()
	var hand := view.camera.to_screen(view.hand())
	check(points[0].distance_to(hand) < 60.0, "starts at %s, the shoe is at %s" % [points[0], hand])
	var highest := points[0]
	for p in points:
		highest = p if p.y < highest.y else highest
	check(highest.y < points[0].y - 200.0 and highest.y < points[-1].y - 100.0, "an arch that comes down again")
	check(highest.y > 420.0, "stays below the numbers: %s" % highest)
	check(highest.x > points[-1].x + 60.0, "an open arch, not a hairpin: %s" % highest)
	for i in points.size() - 1:
		check(points[i].x < 790.0, "stays left of the power meter")
		check(points[i].y > highest.y + 60.0 or points[i + 1].x <= points[i].x + 1.0, "crosses the top once, to the left")
	# The shoe flies along the line that was drawn.
	_touch(_game.hud.throw_button, false)
	while round.flying:
		_game.step(FRAME)
		if not round.flying:
			break
		var at := view.camera.to_screen(view.flying_shoe().global_position)
		var off := INF
		for i in line.points().size() - 1:
			off = minf(off, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line.points()[i], line.points()[i + 1])))
		# The line ends on the car's roof. The car may arrive a moment later and be hit lower down.
		check(off < 12.0 or at.y > line.points()[-1].y, "%.0f pixels beside the line at %s" % [off, at])
	_close()


## The sound of a knock and its cloud come in the same frame, and tell what was hit.
func test_every_outcome_has_its_own_knock() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var view := _game.world.round_view
	var knocks: Array[Knock] = []
	view.reactor.reacted.connect(func(it: Knock) -> void: knocks.append(it))
	_until(func() -> bool: return view.vehicle_count() > 0 and absf(view.vehicles()[0].position.x) < 1.0, "the car in front")
	var expected := {
		ThrowRound.Outcome.HIT: [Knock.Stuff.PAINT, &"cheer"], ThrowRound.Outcome.BULLSEYE: [Knock.Stuff.HEAD, &"cheer"],
		ThrowRound.Outcome.GUARDED: [Knock.Stuff.HELMET, &"boo"], ThrowRound.Outcome.ESCORT_CAR: [-1, &"boo"],
		ThrowRound.Outcome.BLOCKED: [Knock.Stuff.CLOTH, &"boo"], ThrowRound.Outcome.TOO_SHORT: [Knock.Stuff.ROAD, &"boo"],
		ThrowRound.Outcome.TOO_FAR: [Knock.Stuff.ROAD, &"boo"], ThrowRound.Outcome.TOO_EARLY: [Knock.Stuff.ROAD, &"boo"],
		ThrowRound.Outcome.TOO_LATE: [Knock.Stuff.ROAD, &"boo"], ThrowRound.Outcome.HAWKER: [Knock.Stuff.GOODS, &"boo"]}
	equal(expected.size(), ThrowRound.Outcome.size())
	for outcome: ThrowRound.Outcome in expected:
		view.loose.clear()
		view.reactor.voices.silence()
		_game.effects.silence()
		knocks.clear()
		var result := ThrowRound.Result.new()
		result.outcome = outcome
		result.z = _game.session.level.distance + (-1.0 if outcome == ThrowRound.Outcome.HIT else -3.0)
		result.y = 1.0 if outcome == ThrowRound.Outcome.HIT else 0.1 if expected[outcome][0] == Knock.Stuff.ROAD else 1.6
		result.velocity = Vector2(14.0, -5.0)
		_game.session.throw_resolved.emit(result)
		var frames := 0
		while knocks.is_empty() and frames < 60 and expected[outcome][0] != -1:
			equal(view.reactor.voices.heard().size(), 0, "no sound before the knock")
			_game.step(FRAME / 4.0)
			frames += 1
		var name: String = ThrowRound.Outcome.find_key(outcome)
		equal(_game.effects.heard(), [expected[outcome][1]], name)
		if expected[outcome][0] == -1:
			continue
		equal(knocks[0].stuff, expected[outcome][0], name)
		equal(view.reactor.voices.heard()[0], Reactor.SOUNDS[knocks[0].stuff], name)
	_close()


## The horn makes the convoy brake: the nose dives, the lamps light up, the tyres let go.
func test_the_horn_makes_the_cars_brake_hard() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var view := _game.world.round_view
	_until(func() -> bool: return view.vehicle_count() > 0 and view.convoy_nearness > 0.7, "the convoy")
	var car := view.vehicles()[0]
	var lamp := car._lamps[0].emission_energy_multiplier
	near(car.skid, 0.0, 0.001, "rolls along")
	_game.session.horn()
	var dive := 0.0
	var skid := 0.0
	var bright := 0.0
	var keys: Array[StringName] = []
	for i in 30:
		_game.step(FRAME)
		dive = maxf(dive, car.springs.pitch)
		skid = maxf(skid, car.skid)
		bright = maxf(bright, car._lamps[0].emission_energy_multiplier)
		keys.append_array(view.reactor.voices.holding())
	check(dive > deg_to_rad(0.5) and dive < deg_to_rad(4.0), "dives %.2f degrees" % rad_to_deg(dive))
	check(skid > 0.05, "tyres slip %.2f" % skid)
	check(bright > lamp * 1.5, "brake lights")
	check(StringName("skid%d" % car.number) in keys, "and squeal")
	_close()


func test_effects_can_be_turned_down_and_nothing_is_made_during_play() -> void:
	await _open(2)
	_game.session.progress.quality = 2
	_game.session.progress.effect_strength = 0
	_game._apply_settings()
	_game.session.start_level(2)
	_game.session.begin()
	var reactor := _game.world.round_view.reactor
	var parts := reactor.find_children("*", "", true, false).size()
	_throw_at_target()
	for i in 60:
		_game.step(FRAME)
		equal(reactor.bursts.busy(), 0, "no clouds at zero")
	_game.session.progress.effect_strength = 100
	_game._apply_settings()
	_until(_game.session.round.can_charge, "the next shoe")
	_throw_at_target()
	var most := 0
	for i in 60:
		_game.step(FRAME)
		most = maxi(most, reactor.bursts.busy())
	check(most > 0, "clouds in full")
	equal(reactor.find_children("*", "", true, false).size(), parts, "all clouds and players were there before")
	_close()


func test_a_throw_is_heard_from_the_pull_to_the_result() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var effects := _game.effects
	var round := _game.session.round
	_until(func() -> bool: return not round.movers.is_empty(), "the convoy")
	_touch(_game.hud.throw_button, true)
	_game.step(FRAME)
	check(effects.player(&"stretch").playing, "the arm pulls back")
	var low := effects.player(&"stretch").pitch_scale
	for i in 20:
		_game.step(FRAME)
	check(effects.player(&"stretch").pitch_scale > low, "higher with more power")
	_game.session.pause()
	check(not effects.player(&"stretch").playing, "silent in a pause")
	_touch(_game.hud.throw_button, false)
	_game.session.resume()
	_throw_at_target()
	_game.step(FRAME)
	check(not effects.player(&"stretch").playing and effects.player(&"throw").playing, "it leaves the hand")
	round.shoes_left = 1
	_until(round.can_charge, "the next shoe")
	effects.silence()
	_throw_at_target()
	_game.step(FRAME)
	check(effects.player(&"slow").playing and not effects.player(&"throw").playing, "the last one in slow motion")
	_until(func() -> bool: return _game.session.phase == GameSession.Phase.RESULT, "the end")
	check(effects.player(&"win" if _game.session.result.passed else &"lose").playing, "the verdict")
	_close()


func test_convoy_that_drives_by_is_heard_once() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	_until(func() -> bool: return _game.world.round_view.convoy_nearness > 0.9, "in front")
	check(_game.effects.player(&"pass").playing)
	_game.effects.silence()
	for i in 20:
		_game.step(FRAME)
	check(not _game.effects.player(&"pass").playing, "not again for the same car")
	_close()


func test_effects_can_be_switched_off() -> void:
	await _open(2)
	(_screen("MenuPlay") as Button).pressed.emit()
	check(_game.effects.player(&"tap").playing, "buttons click")
	_game.effects.silence()
	(_screen("EffectsSwitch") as SwitchRow).button_pressed = false
	_game.effects.silence()
	_game.session.finish_story()
	_game.session.begin()
	_throw_at_target()
	_until(func() -> bool: return not _game.session.round.flying, "the shoe lands")
	equal(_game.effects.heard(), [] as Array[StringName])
	equal(_game.world.round_view.reactor.voices.heard(), [] as Array[StringName])
	_close()


func test_no_effect_is_louder_than_the_horn() -> void:
	await _open()
	var horn := _loudest_moment((_game.get_node("Horn") as AudioStreamPlayer))
	for name in Effects.VOLUMES:
		var own := _loudest_moment(_game.effects.player(name))
		check(own > 0.004 and own < horn * 0.75, "%s %.3f, horn %.3f" % [name, own, horn])
	var player := AudioStreamPlayer.new()
	for name: StringName in _game.world.round_view.reactor.voices._streams:
		player.stream = _game.world.round_view.reactor.voices.stream(name)
		player.volume_linear = Reactor.KNOCK_VOLUME if name not in Voices.LOOPS else 0.45
		var own := _loudest_moment(player)
		check(own > 0.004 and own < horn * 0.75, "%s %.3f, horn %.3f" % [name, own, horn])
	player.free()
	_close()


## Loudness of the loudest tenth of a second, as it leaves the player.
func _loudest_moment(player: AudioStreamPlayer) -> float:
	var wave := player.stream as AudioStreamWAV
	equal(wave.format, AudioStreamWAV.FORMAT_16_BITS, "not compressed")
	var window := wave.mix_rate / 10
	var most := 0.0
	var total := 0.0
	var count := 0
	for i in wave.data.size() / 2:
		total += pow(wave.data.decode_s16(i * 2) / 32768.0, 2.0)
		count += 1
		if count == window:
			most = maxf(most, total / window)
			total = 0.0
			count = 0
	return sqrt(maxf(most, total / window)) * player.volume_linear


func test_horn_is_loud_and_the_street_makes_room_for_it() -> void:
	var wave: AudioStreamWAV = load("res://audio/horn.wav")
	equal(wave.format, AudioStreamWAV.FORMAT_16_BITS, "not compressed")
	var total := 0.0
	var count := wave.data.size() / 2
	for i in count:
		total += pow(wave.data.decode_s16(i * 2) / 32768.0, 2.0)
	check(sqrt(total / count) > 0.4, "loudness %.2f of full scale" % sqrt(total / count))
	var limiter := AudioServer.get_bus_effect(0, 0) as AudioEffectHardLimiter if AudioServer.get_bus_effect_count(0) > 0 else null
	check(limiter != null and limiter.ceiling_db < 0.0, "fast honking stays below the level where speakers crackle")
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	for i in 60:
		_game.step(FRAME)
	var street: AudioStreamPlayer = _game.get_node("StreetSound/Street")
	var before := street.volume_linear
	_game.session.horn()
	for i in 6:
		_game.step(FRAME)
	check(street.volume_linear < before * 0.6, "the street steps back")
	for i in 120:
		_game.step(FRAME)
	near(street.volume_linear, before, 0.01, "and returns")
	_close()


func test_choosing_a_junction_changes_the_street_the_map_and_the_levels() -> void:
	await _open(4)
	_tap(_screen("MenuJunctions"))
	await tree.process_frame
	equal(_screen("JunctionList").get_child_count(), 5)
	_tap(_screen("JunctionList").get_child(3) as Button)
	equal(_game.session.phase, GameSession.Phase.READY, "a new place starts at level 1")
	equal([_game.session.junction().id, _game.session.level.id], ["pancoran", 1])
	_game.world.finish_loading()
	equal(_game.world.street_id(), "pancoran")
	equal((_game.hud.get_node("%Minimap") as TextureRect).texture.resource_path, "res://ui/junctions/pancoran_map.png")
	_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	equal(_game.session.phase, GameSession.Phase.LEVEL_SELECT)
	check("Pancoran" in (_screen("LevelsTitle") as Label).text)
	_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	equal(_game.session.phase, GameSession.Phase.JUNCTION_SELECT)
	_tap(_screen("JunctionList").get_child(0) as Button)
	equal(_game.session.phase, GameSession.Phase.LEVEL_SELECT, "a place with progress shows its levels")
	_close()


func test_last_throw_is_shown_from_outside_in_slow_motion() -> void:
	await _open(2)
	_game.session.start_level(2)
	check(not _game.hud.visible, "the card before a round has no numbers behind it")
	_game.session.begin()
	check(_game.hud.visible)
	var view := _game.world.round_view
	_throw_at_target()
	check(not view.outside, "not while there are shoes")
	_game.session.round.shoes_left = 1
	_until(_game.session.round.can_charge, "the next shoe")
	_throw_at_target()
	check(_game.session.round.last_throw)
	var before := _game.session.round.shoe_z
	_game.step(FRAME)
	check(view.outside and view.thrower.visible, "seen from outside, with the thrower in view")
	check(view.camera.position.z > view.distance, "starts behind the thrower, not where the earlier throw ended")
	check(not (view.get_node("Cockpit") as Node3D).visible, "no hands of our own")
	check(_game.session.round.shoe_z - before < ThrowPhysics.speed(1.0) * FRAME * 0.6, "slower than life")
	check(not _game.hud.throw_button.is_visible_in_tree() and not _game.hud.get_node("%Score").is_visible_in_tree(), "nothing in front of the picture")
	var seen := 0
	while _game.session.phase == GameSession.Phase.PLAYING and seen < 2000:
		_game.step(FRAME)
		seen += 1
	check(seen > 60, "%d frames long" % seen)
	equal(_game.session.phase, GameSession.Phase.RESULT)
	check(_game.session.result.passed and not view.outside, "back behind the handlebar")
	_close()


## After a hit the shoe stays in the picture: it springs back, falls and lies on the road.
func test_a_shoe_that_hits_the_car_bounces_and_lies_on_the_road() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var view := _game.world.round_view
	var car := [false]
	view.loose.knocked.connect(func(it: Knock) -> void: car[0] = car[0] or it.stuff in [Knock.Stuff.PAINT, Knock.Stuff.GLASS, Knock.Stuff.RUBBER])
	_throw_at_target()
	_until(func() -> bool: return not _game.session.round.flying, "the landing")
	equal(view.loose.count(), 1, "the thrown shoe is still there")
	var leaned := 0.0
	for i in 200:
		_game.step(FRAME)
		for vehicle: Vehicle in view.vehicles():
			leaned = maxf(leaned, absf(vehicle.springs.roll))
	check(car[0], "it touched the car")
	check(leaned > 0.002, "the car rocks")
	check(view.loose.lying() == 1, "it lies still")
	for i in 60 * 8:
		_game.step(FRAME)
	equal(view.loose.count(), 0, "cleared away")
	_close()


func test_the_last_throw_is_a_film_of_three_shots() -> void:
	await _open(2)
	_game.session.progress.quality = 2
	_game.session.start_level(2)
	_game.session.begin()
	var view := _game.world.round_view
	_game.session.round.shoes_left = 1
	_throw_at_target()
	var shots: Array[int] = []
	var slowest := 1.0
	var last := Vector3.ZERO
	while _game.session.phase == GameSession.Phase.PLAYING:
		_game.step(FRAME)
		if not view.outside:
			break
		if view.film.shot not in shots:
			shots.append(view.film.shot)
		elif view.film.shot == shots[-1]:
			check(view.camera.position.distance_to(last) < 1.2, "a jump within shot %d" % view.film.shot)
		last = view.camera.position
		check(last.y > 0.25, "the camera is above the road")
		if view.film.shot == ThrowFilm.Shot.KNOCK:
			check(last.z < 4.6, "the camera backs into the queue at %.1f m" % last.z)
		slowest = minf(slowest, view.film.pace())
	equal(shots, [0, 1, 2] as Array[int])
	check(slowest < 0.2, "very slow at the knock")
	check(view.camera.attributes == null, "sharp again behind the handlebar")
	_close()


func test_reduced_motion_keeps_the_own_view_and_speed() -> void:
	await _open(2)
	_game.session.progress.reduced_motion = true
	_game.session.start_level(2)
	_game.session.begin()
	_game.session.round.shoes_left = 1
	_throw_at_target()
	_game.step(FRAME)
	check(_game.session.round.last_throw and not _game.world.round_view.outside)
	_close()


func test_throw_keeps_the_shoe_in_view_until_the_wrist_sweeps_across() -> void:
	await _open(2)
	_game.session.start_level(2)
	_game.session.begin()
	var view := _game.world.round_view
	_throw_at_target()
	var held := view._held[view._holding]
	for i in 3:
		_game.step(FRAME)
	check(held.visible and not view.flying_shoe().visible, "single shoe in grip")
	var grip := Vector3(0.20, -0.25, -0.68)
	var start := view.camera.to_screen(view._arm.to_global(grip))
	for i in 12:
		_game.step(FRAME)
	var end := view.camera.to_screen(view._arm.to_global(grip))
	check(not held.visible and view.flying_shoe().visible, "single released shoe")
	check(end.x < start.x - 100.0 and end.y < start.y, "visible follow-through %s to %s" % [start, end])
	check(Rect2(90, 200, 720, 1100).has_point(end), "clear of HUD %s" % end)
	_close()
