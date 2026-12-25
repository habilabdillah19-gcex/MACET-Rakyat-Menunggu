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
const INK := HitBurst.INK
const CREAM := HitBurst.CREAM
const CHILI := HitBurst.CHILI
const MARIGOLD := HitBurst.MARIGOLD
const CALM_NOTE := "Emosi warga"
const DONE := Color8(0, 122, 82)
const TIRED := Color(0.62, 0.42, 0.4, 0.8)

var _session: GameSession
var _clock := 0.0
var _toast_left := 0.0
var _answer_left := 0.0

@onready var throw_button: HoldButton = %Throw
@onready var horn_button: HoldButton = %Horn
@onready var pause_button: Button = %Pause
@onready var burst: HitBurst = %HitBurst
@onready var _anger_width: float = %AngerFill.size.x
@onready var _power_height: float = %PowerFill.size.y


func setup(session: GameSession) -> void:
	_session = session
	throw_button.pressed.connect(session.press)
	throw_button.released.connect(session.release)
	horn_button.pressed.connect(session.horn)
	pause_button.pressed.connect(session.pause)
	session.throw_resolved.connect(_show_result)
	session.crowd_started.connect(func() -> void:
		_toast_left = 0.0
		burst.play("SERBU!", "Semua ikut nimpuk", false))
	session.target_escaped.connect(_toast.bind("Lolos", "Tunggu rombongan berikutnya", INK))


## Call when an attempt starts, so the last message of the previous one is gone.
func reset_attempt() -> void:
	_toast_left = 0.0
	_answer_left = 0.0
	burst.stop()


## dt is 0 while paused, which freezes every animation.
func tick(dt: float, reduced_motion: bool) -> void:
	_clock += dt
	var round := _session.round
	var level := _session.level
	%Score.write(str(round.score))
	_show_goal(round, level)
	%Shoes.write("%s %d" % [round.shoe.name, round.shoes_left])
	%Row.write(level.row_label)
	_answer_left = maxf(0.0, _answer_left - dt)
	%Answer.visible = _answer_left > 0.0
	var wave := 0.0 if reduced_motion else sin(_clock * 7.0)
	_show_position(level.distance, 0.0 if reduced_motion else sin(_clock * 2.5))
	_show_power(round, wave)
	_show_anger(round, wave)
	var honking := round.horn_time > 0.0
	%HornText.write("Serbu!" if round.crowd_ready() else "Klakson")
	%HornNote.write("tekan!" if round.crowd_ready() else "mereka kaget" if honking else "mereka kebal" if round.horn_calm > 0.0 else "bikin kaget")
	%HornRing.scale = Vector2.ONE * (1.15 + 0.06 * wave if honking or round.crowd_ready() else 1.04)
	burst.tick(dt, reduced_motion)
	_toast_left = maxf(0.0, _toast_left - dt)
	%Toast.visible = _toast_left > 0.0
	var fresh := clampf((_toast_left - TOAST_SECONDS + 0.15) / 0.15, 0.0, 1.0)
	%Toast.scale = Vector2.ONE * (1.0 if reduced_motion else 1.0 + 0.25 * fresh)


func _show_goal(round: ThrowRound, level: LevelDefinition) -> void:
	%Objective.write("Kena %d kali" % round.hits if level.endless else "Kena %d dari %d" % [round.hits, level.required_hits])
	var color := INK
	match _session.mode:
		GameSession.Mode.LEVEL:
			var done := level.mission.done(round)
			%Level.write("%02d" % level.id)
			%Mission.write(level.mission.status(round))
			color = INK if done == level.mission.is_limit() else DONE if done else CHILI
		GameSession.Mode.ENDLESS:
			var best := _session.progress.endless_best
			%Level.write("∞")
			%Mission.write("Rekor %d kena" % best)
			color = DONE if round.hits > best else INK
		GameSession.Mode.DAILY:
			%Level.write("HR")
			%Mission.write("Hari ke-%d beruntun" % (_session.progress.streak_on(_session.daily.day) + 1))
	%Mission.add_theme_color_override(&"font_color", color)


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
	%AngerText.write("Bunyikan klakson!" if round.crowd_ready() else "Warga siap menyerbu" if full else CALM_NOTE)
	%AngerText.add_theme_color_override(&"font_color", CREAM if full else INK)
	%Anger.scale = Vector2.ONE * (1.0 + 0.02 * wave if full else 1.0)


func _show_power(round: ThrowRound, wave: float) -> void:
	var power := round.power()
	throw_button.self_modulate = Color.WHITE if round.can_charge() or round.charging else TIRED
	%ThrowText.write("Lepas!" if round.charging else "Lempar")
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
		ThrowRound.Outcome.GUARDED: _toast("Ditangkis!", "Lempar melewati pengawal", CHILI)
		ThrowRound.Outcome.ESCORT_CAR: _toast("Bukan yang itu", "Itu mobil pengawal", CHILI)
		ThrowRound.Outcome.BLOCKED: _toast("Terhalang", "Tunggu celahnya", CHILI)
		ThrowRound.Outcome.TOO_SHORT: _toast("Kurang kuat", "Tahan lebih lama", INK)
		ThrowRound.Outcome.TOO_FAR: _toast("Terlalu kuat", "Lepas lebih cepat", INK)
		ThrowRound.Outcome.TOO_EARLY: _toast("Terlalu cepat", "Tunggu mobil lebih dekat", INK)
		ThrowRound.Outcome.TOO_LATE: _toast("Terlambat", "Lempar lebih awal", INK)


func _cheer(title: String, result: ThrowRound.Result) -> void:
	_toast_left = 0.0
	burst.play(title, "+%d" % result.points + ("  KOMBO x%d" % result.combo if result.combo > 1 else ""))


func _toast(title: String, note: String, color: Color) -> void:
	%ToastTitle.write(title)
	%ToastTitle.add_theme_color_override(&"font_color", color)
	%ToastNote.write(note)
	_toast_left = TOAST_SECONDS
