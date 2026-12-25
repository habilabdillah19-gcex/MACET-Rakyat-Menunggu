class_name GameSession
extends RefCounted
## The whole game flow without any node. Every command is ignored unless the current
## phase allows it, so a stray tap can never score or skip a screen.

signal phase_changed(phase: Phase)
signal throw_resolved(result: ThrowRound.Result)
signal target_escaped
signal horn_sounded
## The save data changed and should be written.
signal progress_changed

enum Phase { MAIN_MENU, LEVEL_SELECT, STORY, READY, PLAYING, PAUSED, RESULT }


class LevelResult:
	var level: int
	var passed: bool
	var score: int
	var best_score: int
	var new_best: bool
	var hits: int
	var required_hits: int
	var best_combo: int
	var has_next: bool


var catalog: LevelCatalog
var progress: LevelProgress
var phase := Phase.MAIN_MENU
var level: LevelDefinition
var round: ThrowRound
var result: LevelResult

var _resume_phase := Phase.MAIN_MENU


func _init(levels: LevelCatalog, saved: LevelProgress) -> void:
	catalog = levels
	progress = saved
	level = catalog.get_level(progress.max_unlocked)
	_reset_attempt()


func shoe() -> ShoeType:
	return ShoeType.of(progress.shoe)


## True while the story owns the screen, including when the story is paused.
func in_story() -> bool:
	return phase == Phase.STORY or (phase == Phase.PAUSED and _resume_phase == Phase.STORY)


func open_level_select() -> bool:
	return _go_from([Phase.MAIN_MENU, Phase.READY, Phase.RESULT, Phase.PAUSED], Phase.LEVEL_SELECT)


func open_menu() -> bool:
	return _go_from([Phase.LEVEL_SELECT, Phase.RESULT, Phase.PAUSED], Phase.MAIN_MENU)


## Starts from the menu or the level list. Plays the story first if the level has one.
func start_level(id: int) -> bool:
	return (phase == Phase.MAIN_MENU or phase == Phase.LEVEL_SELECT) and _prepare(id, true)


func next_level() -> bool:
	return phase == Phase.RESULT and result.has_next and _prepare(level.id + 1, true)


## Restarts the current level without replaying the story.
func retry() -> bool:
	return (phase == Phase.RESULT or (phase == Phase.PAUSED and _resume_phase == Phase.PLAYING)) and _prepare(level.id, false)


## The story ended or was skipped.
func finish_story() -> bool:
	return _go_from([Phase.STORY], Phase.READY)


## Picks what to throw. Only before the level starts, and it is remembered.
func choose_shoe(kind: ShoeType.Kind) -> bool:
	if phase != Phase.READY:
		return false
	progress.shoe = kind
	_reset_attempt()
	progress_changed.emit()
	return true


func horn() -> bool:
	if phase != Phase.PLAYING or not round.horn():
		return false
	horn_sounded.emit()
	return true


func begin() -> bool:
	return _go_from([Phase.READY], Phase.PLAYING)


func pause() -> bool:
	if phase != Phase.PLAYING and phase != Phase.STORY:
		return false
	_resume_phase = phase
	round.cancel_charge()
	_go(Phase.PAUSED)
	return true


func resume() -> bool:
	return _go_from([Phase.PAUSED], _resume_phase)


## Finger down: start charging.
func press() -> bool:
	return phase == Phase.PLAYING and round.begin_charge()


## Finger up: throw.
func release() -> bool:
	return phase == Phase.PLAYING and round.release()


func tick(dt: float) -> void:
	if phase != Phase.PLAYING:
		return
	round.tick(dt)
	if round.finished:
		_finish()


func _prepare(id: int, with_story: bool) -> bool:
	if not progress.is_unlocked(id):
		return false
	level = catalog.get_level(id)
	_reset_attempt()
	_go(Phase.STORY if with_story and level.plays_story else Phase.READY)
	return true


func _reset_attempt() -> void:
	result = null
	round = ThrowRound.new(level, shoe())
	round.resolved.connect(throw_resolved.emit)
	round.target_escaped.connect(target_escaped.emit)


func _finish() -> void:
	result = LevelResult.new()
	result.level = level.id
	result.passed = round.hits >= level.required_hits
	result.score = round.score
	result.new_best = progress.record(level.id, round.score, result.passed)
	result.best_score = progress.best_score(level.id)
	result.hits = round.hits
	result.required_hits = level.required_hits
	result.best_combo = round.best_combo
	result.has_next = level.id < catalog.count() and progress.is_unlocked(level.id + 1)
	progress_changed.emit()
	_go(Phase.RESULT)


func _go_from(allowed: Array[Phase], next: Phase) -> bool:
	if phase not in allowed:
		return false
	_go(next)
	return true


func _go(next: Phase) -> void:
	phase = next
	phase_changed.emit(next)
