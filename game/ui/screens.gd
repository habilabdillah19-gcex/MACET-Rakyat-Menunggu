class_name Screens
extends Control
## Every screen other than the gameplay interface. One is visible at a time. The settings and
## the texts behind them open on top of the menu or the pause, without a phase of their own.

signal settings_changed

const SHOE_CARD := preload("res://ui/shoe_card.tscn")
const LEVEL_CARD := preload("res://ui/level_card.tscn")

var _session: GameSession
## The settings, and the text opened from there.
var _opened: Array[Control] = []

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
	%MenuDaily.pressed.connect(func() -> void: session.start_daily(DailyChallenge.today()))
	%MenuEndless.pressed.connect(session.start_endless)
	%ResultMenu.pressed.connect(session.open_menu)
	%MenuLevels.pressed.connect(session.open_level_select)
	%LevelsBack.pressed.connect(session.open_menu)
	%StoryPause.pressed.connect(session.pause)
	%StorySkip.pressed.connect(session.finish_story)
	%ReadyStart.pressed.connect(session.begin)
	%PausedResume.pressed.connect(session.resume)
	%PausedRetry.pressed.connect(session.retry)
	%PausedLevels.pressed.connect(session.open_level_select)
	%PausedMenu.pressed.connect(session.open_menu)
	%MenuSettings.pressed.connect(_open.bind(%Settings))
	%PausedSettings.pressed.connect(_open.bind(%Settings))
	%SettingsBack.pressed.connect(go_back)
	%PageBack.pressed.connect(go_back)
	%OpenPrivacy.pressed.connect(_open_page.bind("Kebijakan Privasi", Pages.privacy))
	%OpenAbout.pressed.connect(_open_page.bind("Tentang Game", Pages.about))
	%OpenCredits.pressed.connect(_open_page.bind("Kredit dan Lisensi", Pages.credits))
	_bind_switch(%StreetSoundSwitch, &"street_sound")
	_bind_switch(%HornSwitch, &"horn_sound")
	_bind_switch(%StrobeSwitch, &"strobe")
	_bind_switch(%MotionSwitch, &"reduced_motion")
	for i in Quality.NAMES.size():
		var button: Button = get_node("%%Quality%d" % i)
		button.text = "%s\n%d FPS" % [Quality.NAMES[i], Quality.FPS[i]]
		button.pressed.connect(_choose_quality.bind(i))
	_mark_quality()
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
	_opened.clear()
	%Settings.hide()
	%Page.hide()
	for key in _screens:
		_screens[key].visible = key == phase
	match phase:
		GameSession.Phase.MAIN_MENU: _show_menu()
		GameSession.Phase.LEVEL_SELECT: _show_levels()
		GameSession.Phase.READY: _show_ready()
		GameSession.Phase.PAUSED: _show_paused()
		GameSession.Phase.RESULT: _show_result(_session.result)


## Closes the settings or the text on top. Returns false when there is nothing to close.
func go_back() -> bool:
	if _opened.is_empty():
		return false
	_opened.pop_back().hide()
	(_screens[_session.phase] if _opened.is_empty() else _opened[-1]).show()
	return true


func _open(screen: Control) -> void:
	(_screens[_session.phase] if _opened.is_empty() else _opened[-1]).hide()
	_opened.append(screen)
	screen.show()


func _open_page(title: String, text: Callable) -> void:
	%PageTitle.write(title)
	%PageText.text = text.call()
	%PageScroll.scroll_vertical = 0
	_open(%Page)


## Ties a switch to the setting of that name in LevelProgress.
func _bind_switch(row: SwitchRow, setting: StringName) -> void:
	row.button_pressed = _session.progress.get(setting)
	row.toggled.connect(func(on: bool) -> void:
		_session.progress.set(setting, on)
		settings_changed.emit())


func _choose_quality(quality: int) -> void:
	_session.progress.quality = quality
	_mark_quality()
	settings_changed.emit()


func _mark_quality() -> void:
	for i in Quality.NAMES.size():
		var chosen := i == _session.progress.quality
		(get_node("%%Quality%d" % i) as Button).theme_type_variation = &"ChosenCard" if chosen else &"Card"


## Measured speed on the pause screen. Debug builds only.
func show_stats(text: String) -> void:
	%Stats.write(text)


func _show_menu() -> void:
	var progress := _session.progress
	var today := DailyChallenge.today()
	var open := _session.modes_open()
	%MenuPlay.text = "Main level %d" % progress.max_unlocked
	var later := "Terbuka di level %d" % GameSession.MODES_FROM_LEVEL
	var streak := progress.streak_on(today)
	%MenuDaily.disabled = not open or progress.daily_done(today)
	%MenuDaily.text = "Tantangan Harian\n" + (later if not open else "Selesai, besok ada lagi" if progress.daily_done(today)
		else "%d hari beruntun" % streak if streak > 0 else "Hadiah 1 bintang")
	%MenuEndless.disabled = not open
	%MenuEndless.text = "Tanpa Henti\n" + ("Rekor %d kena" % progress.endless_best if open else later)


## What the stars are for, as a short line.
func _next_shoe() -> String:
	var progress := _session.progress
	var next := progress.next_shoe()
	return "Semua sepatu sudah terbuka" if next == null else \
		"%d bintang lagi: %s" % [next.stars_needed - progress.total_stars(), next.name]


func _show_levels() -> void:
	for i in _session.catalog.count():
		var card: LevelCard = %LevelGrid.get_child(i)
		card.show_level(i + 1, _session.progress.is_unlocked(i + 1), _session.progress.best_score(i + 1),
			_session.progress.stars(i + 1))


func _show_ready() -> void:
	var level := _session.level
	var daily := _session.mode == GameSession.Mode.DAILY
	%ReadyTitle.write(level.title)
	%ReadyRow.write(level.row_label)
	match _session.mode:
		GameSession.Mode.LEVEL: %ReadyMission.write("Misi: " + level.mission.text())
		GameSession.Mode.ENDLESS: %ReadyMission.write("Rekor: %d kena" % _session.progress.endless_best)
		GameSession.Mode.DAILY: %ReadyMission.write("Hadiah: 1 bintang")
	%ShoeTitle.write("Sepatu hari ini" if daily else "Pilih sepatu · " + _next_shoe())
	var goal := "Kenai mobil rombongan sebanyak mungkin." if level.endless else "Kenai mobil rombongan %d kali. Jatah %d lemparan." % [level.required_hits, _session.round.shoes_left]
	%ReadyGoal.write(goal + ("\n" + level.new_threat if level.new_threat else ""))
	for card: ShoeCard in %ShoeGrid.get_children():
		card.mark(card.shoe == _session.shoe(), not _session.progress.owns(card.shoe), daily)


func _choose_shoe(kind: ShoeType.Kind) -> void:
	_session.choose_shoe(kind)
	_show_ready()


func _show_paused() -> void:
	%PausedTitle.write("Cerita dijeda" if _session.in_story() else "Jeda")
	%PausedRetry.disabled = _session.in_story()


func _show_result(result: GameSession.LevelResult) -> void:
	var mode := _session.mode
	var progress := _session.progress
	%ResultStars.visible = mode == GameSession.Mode.LEVEL
	%ResultStars.earned = result.stars
	%ResultScore.write(str(result.score))
	%Press.write("“%s”" % PressConference.closing(result))
	%ResultNext.visible = result.has_next
	%ResultRetry.visible = mode != GameSession.Mode.DAILY or not result.passed
	var good := result.passed
	var detail := "Kena %d kali, target %d" % [result.hits, result.required_hits]
	match mode:
		GameSession.Mode.LEVEL:
			%ResultTitle.write("Level %d selesai" % result.level if result.passed else "Belum cukup")
			good = result.mission_done
			%ResultMission.write("%s: %s" % ["Misi berhasil" if good else "Misi belum", _session.level.mission.text()])
			detail += "\n" + ("Skor terbaik baru!" if result.new_best else "Skor terbaik %d" % result.best_score)
		GameSession.Mode.ENDLESS:
			good = result.new_best
			%ResultTitle.write("Rekor baru!" if good else "Sepatu habis")
			%ResultMission.write("Kena %d kali. Rekor %d." % [result.hits, progress.endless_best])
			detail = "Kombo terbaik %d" % result.best_combo
		GameSession.Mode.DAILY:
			%ResultTitle.write("Tantangan selesai" if good else "Belum cukup")
			%ResultMission.write("%d hari beruntun. Dapat 1 bintang!" % progress.daily_streak if good else "Coba lagi, masih ada waktu hari ini.")
	%ResultMission.add_theme_color_override(&"font_color", HitBurst.MARIGOLD if good else HitBurst.CREAM)
	%ResultDetail.write(detail + "\n" + ("Sepatu baru: %s!" % result.new_shoe.name if result.new_shoe else _next_shoe()))
