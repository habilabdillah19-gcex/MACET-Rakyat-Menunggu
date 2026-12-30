class_name Game
extends Node
## Entry point. Connects the rules (GameSession) to the street, the interface, sound and the save.

## Speed of time in the film of the last throw after a tap.
const HURRY_SPEED := 2.0
## The horns of the queue, one after the other.
const CROWD_HORNS: Array[float] = [0.8, 1.12, 0.92, 1.25, 0.86]
const CROWD_HORN_SECONDS := 0.16

## Tests point this at another file, so they never touch a real save.
static var save_file := SaveStore.FILE

var session: GameSession
## Watches the speed of the phone.
var governor := FrameGovernor.new()

var _store: SaveStore
var _hurry := false
var hit_stop := HitStop.new()
var _honks: Array[float] = []
var _next_honk := 0.0
var _frames := PackedFloat32Array()

@onready var world: World = $World
@onready var hud: Hud = %Hud
@onready var screens: Screens = %Screens
@onready var _aim: AimLine = %AimLine
@onready var _sound: StreetSound = $StreetSound
@onready var effects: Effects = $Effects
@onready var _horn: AudioStreamPlayer = $Horn


func _ready() -> void:
	var catalog := LevelCatalog.load_file()
	_store = SaveStore.new(save_file)
	session = GameSession.new(catalog, LevelProgress.new(_store.load_data(), catalog.count()))
	hud.setup(session)
	screens.setup(session)
	screens.settings_changed.connect(_apply_settings)
	world.story.finished.connect(session.finish_story)
	governor.changed.connect(func() -> void: world.thin_out(governor.pixels(), governor.effects(), governor.step))
	_apply_settings()
	_show_place(true)
	world.round_view.set_distance(session.level.distance, true)
	session.phase_changed.connect(_on_phase)
	session.progress_changed.connect(_save)
	session.horn_sounded.connect(_honk)
	session.crowd_started.connect(_honk_together)
	session.crowd_started.connect(effects.play.bind(&"cheer", 0.92))
	session.target_escaped.connect(world.round_view.audience.escaped)
	session.crowd_scored.connect(world.round_view.audience.struck)
	session.target_escaped.connect(effects.play.bind(&"boo"))
	session.throw_resolved.connect(func(result: ThrowRound.Result) -> void:
		world.round_view.show_result(result, session.progress.reduced_motion)
		effects.land(result))
	world.round_view.reactor.reacted.connect(func(knock: Knock) -> void:
		hit_stop.strike(knock, session.progress.effect_strength / 100.0))
	for button: BaseButton in find_children("*", "BaseButton", true, false):
		button.pressed.connect(effects.play.bind(&"tap"))
	_on_phase(session.phase)
	step(0.0)  # so the first frame is already complete


func _process(delta: float) -> void:
	step(minf(delta, 0.1))
	if session.phase == GameSession.Phase.PLAYING:
		governor.tick(delta)
		_frames.append(delta)


## Advances everything. Pausing freezes the round, the interface and the scenery.
func step(dt: float) -> void:
	var calm := session.progress.reduced_motion
	var view := world.round_view
	_sound.tick(session.phase, StoryStage.NEARNESS if session.in_story() else view.convoy_nearness, dt)
	if session.phase == GameSession.Phase.PAUSED:
		return
	_lean_on_horns(dt)
	if session.phase == GameSession.Phase.STORY:
		world.story.tick(dt)
	world.tick()
	# The last throw is a film, slower than life. A tap winds it on.
	var filming := session.round.showing_last_throw() and not calm
	_hurry = _hurry and filming
	var pace := HURRY_SPEED if _hurry else ThrowFilm.PACE[0] if filming and view.film == null else view.film.pace() if filming else 1.0
	view.reactor.hold = 1.0 if calm else hit_stop.tick(dt)
	pace *= view.reactor.hold
	var slow := dt * pace
	session.tick(slow)
	if session.in_story():
		return
	view.outside = session.round.showing_last_throw() and not calm
	view.tick(dt, calm)
	view.draw(session.round, session.level, slow, calm, pace)
	hud.clear_view(view.outside)
	if session.phase == GameSession.Phase.PLAYING:
		if view.outside:
			_aim.clear()
		else:
			view.show_aim(session.round, _aim)
			hud.let_go = view.on_target
	effects.tick(session, view.on_target, view.convoy_nearness)
	if hud.visible:
		hud.tick(dt, calm)


func _notification(what: int) -> void:
	if session == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		session.pause()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and world.round_view.film != null:
		_hurry = true


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_go_back()


func _honk(pitch := 1.0) -> void:
	# People hear it, whether the phone plays it or not.
	world.round_view.audience.happen(Happening.Kind.HORN, world.round_view.camera.global_position + Vector3(3.0 * (pitch - 1.0), -0.6, -0.8))
	if not session.progress.horn_sound:
		return
	_horn.pitch_scale = pitch
	_sound.make_room()
	_horn.play()  # beeps overlap, so tap as fast as you like


## Everybody in the queue leans on the horn.
func _honk_together() -> void:
	_honks.assign(CROWD_HORNS)
	_next_honk = 0.0


func _lean_on_horns(dt: float) -> void:
	_next_honk -= dt
	if not _honks.is_empty() and _next_honk <= 0.0:
		_honk(_honks.pop_front())
		_next_honk = CROWD_HORN_SECONDS


func _on_phase(phase: GameSession.Phase) -> void:
	world.show_story(session.in_story())
	if phase != GameSession.Phase.STORY and phase != GameSession.Phase.PAUSED:
		_show_place(false)
	if phase == GameSession.Phase.READY:
		world.finish_loading()
		hud.reset_attempt()
		world.round_view.clear_round()
		hit_stop.clear()
		world.round_view.set_distance(session.level.distance, session.progress.reduced_motion)
	if phase != GameSession.Phase.PLAYING and phase != GameSession.Phase.PAUSED:
		_aim.clear()
	var in_round := phase in [GameSession.Phase.PLAYING, GameSession.Phase.PAUSED]
	if not in_round:
		_honks.clear()
	hud.visible = in_round and not session.in_story()
	# Smoke and dust stand still as well.
	world.process_mode = Node.PROCESS_MODE_DISABLED if phase == GameSession.Phase.PAUSED else Node.PROCESS_MODE_INHERIT
	if phase == GameSession.Phase.PAUSED:
		_horn.stop()
		effects.silence()
	elif phase == GameSession.Phase.RESULT:
		effects.play(&"win" if session.result.passed or session.result.new_best else &"lose")
	if phase == GameSession.Phase.PAUSED or phase == GameSession.Phase.RESULT:
		_report_speed()
	_give_voice(phase)
	screens.show_phase(phase)


## Android back button, or Escape on a computer.
func _go_back() -> void:
	if screens.go_back():
		return
	match session.phase:
		GameSession.Phase.PLAYING, GameSession.Phase.STORY: session.pause()
		GameSession.Phase.PAUSED: session.resume()
		GameSession.Phase.JUNCTION_SELECT: session.open_menu()
		GameSession.Phase.LEVEL_SELECT: session.open_junctions()
		GameSession.Phase.READY, GameSession.Phase.RESULT: session.leave()
		GameSession.Phase.MAIN_MENU: _leave()


## Closing down can hang inside Godot, so on Android the game only steps aside, as with the home button.
func _leave() -> void:
	if Engine.has_singleton("AndroidRuntime"):
		Engine.get_singleton("AndroidRuntime").getActivity().moveTaskToBack(true)
	else:
		get_tree().quit()


func _show_place(now: bool) -> void:
	world.show_street(session.junction(), now)
	hud.show_place(session.junction())


func _apply_settings() -> void:
	world.apply_quality(session.progress.quality)
	world.round_view.strobe = session.progress.strobe
	_sound.enabled = session.progress.street_sound
	effects.enabled = session.progress.effects_sound
	world.round_view.reactor.detail.intensity = session.progress.effect_strength / 100.0
	governor.target = 1.0 / Quality.FPS[session.progress.quality]
	governor.reset()
	# A film that is recorded picture by picture is never late.
	governor.enabled = session.progress.auto_quality and not OS.has_feature("movie")
	_give_voice(session.phase)
	_save()


## Engines and knocks belong to the street, not to the menus.
func _give_voice(phase: GameSession.Phase) -> void:
	world.round_view.reactor.voices.enabled = session.progress.effects_sound \
			and phase in [GameSession.Phase.READY, GameSession.Phase.PLAYING, GameSession.Phase.RESULT] and not session.in_story()


func _save() -> void:
	_store.save(session.progress.to_save())


func _report_speed() -> void:
	if not OS.is_debug_build() or _frames.is_empty():
		return
	_frames.sort()
	var total := 0.0
	for seconds in _frames:
		total += seconds
	var text := "%.0f FPS rata-rata · 95%% di bawah %.0f ms" % [_frames.size() / total, _frames[int(_frames.size() * 0.95)] * 1000.0]
	_frames.clear()
	screens.show_stats(text)
	print("Speed: ", text)
