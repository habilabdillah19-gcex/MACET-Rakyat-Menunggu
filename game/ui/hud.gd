class_name Hud
extends Control
## The interface while playing: score, shoes, power meter, horn and the hold-to-throw button.
## Positions are set in hud.tscn: "Top" sticks to the top of the screen and "Bottom" to the bottom,
## so taller phones only gain free space in between.

const TOAST_SECONDS := 1.1
const ANSWER_SECONDS := 2.6
## What minimap.png shows, from render_minimap.py: metres across, and where the lane is in it.
const MAP_SPAN := 150.0
const MAP_AHEAD := 8.0
const MAP_ASIDE := 5.0
const CREAM := HitBurst.CREAM
const CHILI := HitBurst.CHILI
const MARIGOLD := HitBurst.MARIGOLD
const CALM_NOTE := "Emosi warga"
const TIRED := Color(0.62, 0.42, 0.4, 0.8)

## The aim line is green, so the button says it as well.
var let_go := false

var _session: GameSession
var _clock := 0.0
var _toast_left := 0.0
var _answer_left := 0.0

@onready var throw_button: HoldButton = %Throw
@onready var horn_button: HoldButton = %Horn
@onready var pause_button: Button = %Pause
@onready var burst: HitBurst = %HitBurst
@onready var start_grid: StartGrid = %StartGrid
@onready var _anger_width: float = %AngerFill.size.x
@onready var _power_height: float = %PowerFill.size.y


func setup(session: GameSession) -> void:
	_session = session
	throw_button.pressed.connect(session.press)
	throw_button.pressed.connect(start_grid.dismiss)
	throw_button.released.connect(session.release)
	throw_button.dropped.connect(session.drop)
	horn_button.pressed.connect(session.horn)
	pause_button.pressed.connect(session.pause)
	session.throw_resolved.connect(_show_result)
	session.crowd_started.connect(func() -> void:
		_toast_left = 0.0
		burst.play("SERBU!", "Semua ikut nimpuk", false))
	session.target_escaped.connect(_toast.bind("Lolos", "Tunggu rombongan berikutnya"))


## The inset map belongs to the place.
func show_place(junction: Junction) -> void:
	%Minimap.texture = load(junction.minimap())


## During the last throw only the party and the verdict stay on the screen.
func clear_view(clear: bool) -> void:
	$Shade.visible = not clear
	$Bottom.visible = not clear
	for part: Control in $Top.get_children():
		if part not in [burst, start_grid, %Toast]:
			part.visible = not clear


## Call when an attempt starts, so the last message of the previous one is gone.
func reset_attempt() -> void:
	_toast_left = 0.0
	_answer_left = 0.0
	burst.stop()
	start_grid.play(_session.level.grid_row(), _session.level.row_label)


## dt is 0 while paused, which freezes every animation.
func tick(dt: float, reduced_motion: bool) -> void:
	_clock += dt
	var round := _session.round
	var level := _session.level
	%Score.write(str(round.score))
	_show_goal(round, level)
	%Shoes.write("%s %d" % [round.shoe.name, round.shoes_left])
	_answer_left = maxf(0.0, _answer_left - dt)
	%Answer.visible = _answer_left > 0.0
	var wave := 0.0 if reduced_motion else sin(_clock * 7.0)
	_show_position(level.distance, 0.0 if reduced_motion else sin(_clock * 2.5))
	_show_power(round, wave)
	_show_anger(round, wave)
	# The only sign that the horn does something else now.
	%HornRing.visible = round.crowd_ready()
	%HornRing.scale = Vector2.ONE * (1.15 + 0.06 * wave)
	burst.tick(dt, reduced_motion)
	start_grid.tick(dt, reduced_motion)
	_toast_left = maxf(0.0, _toast_left - dt)
	%Toast.visible = _toast_left > 0.0
	var fresh := clampf((_toast_left - TOAST_SECONDS + 0.15) / 0.15, 0.0, 1.0)
	%Toast.scale = Vector2.ONE * (1.0 if reduced_motion else 1.0 + 0.25 * fresh)


func _show_goal(round: ThrowRound, level: LevelDefinition) -> void:
	%Objective.write("Kena %d kali" % round.hits if level.endless else "Kena %d dari %d" % [round.hits, level.required_hits])
	match _session.mode:
		GameSession.Mode.LEVEL:
			%Level.write("%02d" % level.id)
			%Extra.write(_session.junction().name)
		GameSession.Mode.ENDLESS:
			%Level.write("∞")
			%Extra.write("Rekor %d kena" % _session.progress.endless_best)
		GameSession.Mode.DAILY:
			%Level.write("HR")
			%Extra.write("Hari ke-%d beruntun" % (_session.progress.streak_on(_session.daily.day) + 1))


func _show_position(distance: float, wave: float) -> void:
	var map: Control = %Minimap
	var here := map.size / 2.0 + Vector2(-MAP_ASIDE, distance + MAP_AHEAD) * map.size.x / MAP_SPAN
	%Dot.position = here - %Dot.size / 2.0
	%Halo.position = here - %Halo.size / 2.0
	%Halo.scale = Vector2.ONE * (1.0 + 0.18 * wave)


func _show_anger(round: ThrowRound, wave: float) -> void:
	var fill: Panel = %AngerFill
	fill.visible = round.anger > 0.0
	fill.size.x = maxf(fill.size.y, _anger_width * round.anger)
	fill.self_modulate = MARIGOLD.lerp(CHILI, round.anger)
	var full := round.anger >= 1.0
	%AngerText.write("Bunyikan klakson!" if round.crowd_ready() else "Warga siap menyerbu" if full else "Kenai dulu, warga ikut" if round.waits_for_a_hit() else CALM_NOTE)
	%AngerText.add_theme_color_override(&"font_color", MARIGOLD if full else CREAM)
	%Anger.scale = Vector2.ONE * (1.0 + 0.04 * wave if full else 1.0)


func _show_power(round: ThrowRound, wave: float) -> void:
	var power := round.power()
	throw_button.self_modulate = Color.WHITE if round.can_charge() or round.charging else TIRED
	%ThrowText.write("Lempar" if not round.charging else "Lepas!" if let_go else "Tahan")
	%ThrowRing.scale = Vector2.ONE * (1.12 + 0.03 * wave if round.charging else 1.04)
	var fill: Panel = %PowerFill
	fill.visible = round.charging
	fill.size.y = maxf(fill.size.x, _power_height * power)
	fill.position.y = 8.0 + _power_height - fill.size.y
	fill.self_modulate = MARIGOLD.lerp(CHILI, clampf((power - 0.55) / 0.45, 0.0, 1.0))
	%PowerMark.position.y = 8.0 + _power_height * (1.0 - power) - %PowerMark.size.y / 2.0


func _show_result(result: ThrowRound.Result) -> void:
	if result.success():
		%AnswerText.write("Pejabat: “%s”" % PressConference.hit(_session.level.id, _session.round.hits))
		_answer_left = ANSWER_SECONDS
	match result.outcome:
		# A hit gets the whole party instead of a plain message.
		ThrowRound.Outcome.HIT: _cheer("HIT!", result)
		ThrowRound.Outcome.BULLSEYE: _cheer("TEPAT!", result)
		ThrowRound.Outcome.GUARDED: _toast("Ditangkis!", "Lempar melewati pengawal")
		ThrowRound.Outcome.ESCORT_CAR: _toast("Bukan yang itu", "Itu mobil pengawal")
		ThrowRound.Outcome.BLOCKED: _toast("Terhalang", "Tunggu celahnya")
		ThrowRound.Outcome.TOO_SHORT: _toast("Kurang kuat", "Tahan lebih lama")
		ThrowRound.Outcome.TOO_FAR: _toast("Terlalu kuat", "Lepas lebih cepat")
		ThrowRound.Outcome.TOO_EARLY: _toast("Terlalu cepat", "Tunggu mobil lebih dekat")
		ThrowRound.Outcome.TOO_LATE: _toast("Terlambat", "Lempar lebih awal")
		ThrowRound.Outcome.HAWKER: _toast("Aduh, salah orang!", "Ganti rugi dagangan %d" % result.points if result.points < 0 else "Tunggu asongan lewat")


func _cheer(title: String, result: ThrowRound.Result) -> void:
	_toast_left = 0.0
	burst.play(title, "+%d" % result.points + ("  KOMBO x%d" % result.combo if result.combo > 1 else ""))


func _toast(title: String, note: String) -> void:
	%ToastTitle.write(title)
	%ToastNote.write(note)
	_toast_left = TOAST_SECONDS
