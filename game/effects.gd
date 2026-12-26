class_name Effects
extends Node
## The short sounds: the pull and the throw, what the shoe lands on, the crowd's verdict, the
## convoy driving by, and the buttons. Files come from tools/audio/make_effects.py.

const VOLUMES: Dictionary[StringName, float] = {
	&"stretch": 0.3, &"ready": 0.5, &"throw": 0.8, &"slow": 0.75, &"hit": 1.0, &"bonk": 0.9, &"helmet": 0.85, &"umbrella": 0.9, &"goods": 0.6,
	&"road": 0.8, &"cheer": 0.75, &"boo": 0.55, &"pass": 0.6, &"win": 0.8, &"lose": 0.45, &"tap": 0.4}
const LANDING: Dictionary[ThrowRound.Outcome, StringName] = {
	ThrowRound.Outcome.HIT: &"hit", ThrowRound.Outcome.BULLSEYE: &"bonk", ThrowRound.Outcome.GUARDED: &"helmet",
	ThrowRound.Outcome.ESCORT_CAR: &"hit", ThrowRound.Outcome.BLOCKED: &"umbrella", ThrowRound.Outcome.HAWKER: &"goods"}
## A sandal slaps higher than a boot. In the order of ShoeType.all.
const SHOE_PITCH: Array[float] = [1.0, 1.22, 0.8, 1.1, 0.94, 1.15]
const CROWD_PITCH := [0.85, 1.05, 0.95, 1.18]
const STRETCH_LOW := 0.75
const STRETCH_HIGH := 1.7
## The convoy is this close when its sound starts, and this far away before it can start again.
const CLOSE := 0.62
const GONE := 0.3

var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			silence()

var _players: Dictionary[StringName, AudioStreamPlayer] = {}
var _heard: Array[StringName] = []
var _charging := false
var _flying := false
var _let_go := false
var _close := false
var _crowd_hits := 0


func _ready() -> void:
	for name in VOLUMES:
		var made := AudioStreamPlayer.new()
		made.stream = load("res://audio/effects/%s.wav" % name)
		made.volume_linear = VOLUMES[name]
		made.max_polyphony = 3
		add_child(made)
		_players[name] = made


func player(name: StringName) -> AudioStreamPlayer:
	return _players[name]


## What was played since the last silence().
func heard() -> Array[StringName]:
	return _heard


func play(name: StringName, pitch := 1.0) -> void:
	if not enabled:
		return
	_players[name].pitch_scale = pitch
	_players[name].play()
	_heard.append(name)


func silence() -> void:
	_heard.clear()
	for name in _players:
		_players[name].stop()


## Follows the round. let_go is true while the aim line says so.
func tick(session: GameSession, let_go: bool, nearness: float) -> void:
	var playing := session.phase == GameSession.Phase.PLAYING
	var round := session.round
	var charging := playing and round.charging
	if charging:
		_players[&"stretch"].pitch_scale = lerpf(STRETCH_LOW, STRETCH_HIGH, round.power())
		if not _charging and enabled:
			_players[&"stretch"].play()
		if let_go and not _let_go:
			play(&"ready")
	elif _charging:
		_players[&"stretch"].stop()
	_let_go = charging and let_go
	_charging = charging
	if not playing:
		return
	if round.flying and not _flying:
		play(&"slow" if round.showing_last_throw() and not session.progress.reduced_motion else &"throw", _shoe_pitch(session))
	_flying = round.flying
	if nearness > CLOSE and not _close:
		play(&"pass")
	_close = nearness > (GONE if _close else CLOSE)


func land(result: ThrowRound.Result, session: GameSession) -> void:
	play(LANDING.get(result.outcome, &"road"), _shoe_pitch(session))
	play(&"cheer" if result.success() else &"boo", randf_range(0.95, 1.06))


## The shoe bounces on: softer and higher the slower it knocks. The first knock has its own sound.
func knock(speed: float, _place: Vector3, on_car: bool) -> void:
	if on_car or speed < 1.5:
		return
	play(&"road", clampf(1.7 - speed * 0.08, 1.0, 1.6))


## One of the crowd's many shoes.
func land_crowd() -> void:
	_crowd_hits += 1
	play(&"hit", CROWD_PITCH[_crowd_hits % CROWD_PITCH.size()])


func _shoe_pitch(session: GameSession) -> float:
	return SHOE_PITCH[session.round.shoe.kind]
