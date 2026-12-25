class_name Screens
extends Control
## Every screen other than the gameplay interface. One is visible at a time.

signal settings_changed

const SHOE_CARD := preload("res://ui/shoe_card.tscn")
const LEVEL_CARD := preload("res://ui/level_card.tscn")

var _session: GameSession

@onready var _screens: Dictionary[GameSession.Phase, Control] = {
	GameSession.Phase.MAIN_MENU: %Menu,
	GameSession.Phase.LEVEL_SELECT: %Levels,
	GameSession.Phase.STORY: %Story,
	GameSession.Phase.READY: %Ready,
	GameSession.Phase.PAUSED: %Paused,
	GameSession.Phase.RESULT: %Result,
}


func setup(session: GameSession) -> void:
	_session = session
	%MenuPlay.pressed.connect(func() -> void: session.start_level(session.progress.max_unlocked))
	%MenuLevels.pressed.connect(session.open_level_select)
	%LevelsBack.pressed.connect(session.open_menu)
	%StoryPause.pressed.connect(session.pause)
	%StorySkip.pressed.connect(session.finish_story)
	%ReadyStart.pressed.connect(session.begin)
	%PausedResume.pressed.connect(session.resume)
	%PausedRetry.pressed.connect(session.retry)
	%PausedLevels.pressed.connect(session.open_level_select)
	%PausedMenu.pressed.connect(session.open_menu)
	%Quality.pressed.connect(_next_quality)
	%Motion.pressed.connect(_toggle_motion)
	%ResultNext.pressed.connect(session.next_level)
	%ResultRetry.pressed.connect(session.retry)
	%ResultLevels.pressed.connect(session.open_level_select)
	for i in session.catalog.count():
		var card: LevelCard = LEVEL_CARD.instantiate()
		%LevelGrid.add_child(card)
		card.chosen.connect(session.start_level.bind(i + 1))
	for type in ShoeType.all:
		var card: ShoeCard = SHOE_CARD.instantiate()
		%ShoeGrid.add_child(card)
		card.setup(type)
		card.pressed.connect(_choose_shoe.bind(type.kind))


func show_phase(phase: GameSession.Phase) -> void:
	for key in _screens:
		_screens[key].visible = key == phase
	match phase:
		GameSession.Phase.MAIN_MENU: %MenuPlay.text = "Main level %d" % _session.progress.max_unlocked
		GameSession.Phase.LEVEL_SELECT: _show_levels()
		GameSession.Phase.READY: _show_ready()
		GameSession.Phase.PAUSED: _show_paused()
		GameSession.Phase.RESULT: _show_result(_session.result)


## Measured speed on the pause screen. Debug builds only.
func show_stats(text: String) -> void:
	%Stats.write(text)


func _show_levels() -> void:
	for i in _session.catalog.count():
		var card: LevelCard = %LevelGrid.get_child(i)
		card.show_level(i + 1, _session.progress.is_unlocked(i + 1), _session.progress.best_score(i + 1))


func _show_ready() -> void:
	var level := _session.level
	%ReadyTitle.write("Level %d" % level.id)
	%ReadyRow.write(level.row_label)
	var goal := "Kenai mobil rombongan %d kali.\nJatah %d lemparan." % [level.required_hits, _session.round.shoes_left]
	%ReadyGoal.write(goal + ("\n" + level.new_threat if level.new_threat else ""))
	for card: ShoeCard in %ShoeGrid.get_children():
		card.mark(card.shoe == _session.shoe())


func _choose_shoe(kind: ShoeType.Kind) -> void:
	_session.choose_shoe(kind)
	_show_ready()


func _show_paused() -> void:
	%PausedTitle.write("Cerita dijeda" if _session.in_story() else "Jeda")
	%PausedRetry.disabled = _session.in_story()
	%Quality.text = "Kualitas: " + Quality.NAMES[_session.progress.quality]
	%Motion.text = "Gerakan: " + ("dikurangi" if _session.progress.reduced_motion else "penuh")


func _next_quality() -> void:
	_session.progress.quality = (_session.progress.quality + 1) % Quality.NAMES.size()
	settings_changed.emit()
	_show_paused()


func _toggle_motion() -> void:
	_session.progress.reduced_motion = not _session.progress.reduced_motion
	settings_changed.emit()
	_show_paused()


func _show_result(result: GameSession.LevelResult) -> void:
	%ResultTitle.write("Level %d selesai" % result.level if result.passed else "Belum cukup")
	%ResultScore.write(str(result.score))
	%ResultDetail.write("Kena %d kali, target %d\nKombo terbaik %d\n%s" % [result.hits, result.required_hits,
		result.best_combo, "Skor terbaik baru!" if result.new_best else "Skor terbaik %d" % result.best_score])
	%Press.write("“%s”" % PressConference.closing(result))
	%ResultNext.visible = result.has_next
