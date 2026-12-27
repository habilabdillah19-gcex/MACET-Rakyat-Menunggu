class_name GameSession
extends RefCounted
## The whole game flow without any node. Every command is ignored unless the current
## phase allows it, so a stray tap can never score or skip a screen.

signal phase_changed(phase: Phase)
signal throw_resolved(result: ThrowRound.Result)
signal target_escaped
## The player has hit often enough to win. The level goes on until the shoes are gone.
signal goal_reached
signal horn_sounded
signal crowd_started
## A shoe of the crowd hit the official's car.
signal crowd_scored
## The save data changed and should be written.
signal progress_changed

enum Phase { MAIN_MENU, JUNCTION_SELECT, LEVEL_SELECT, STORY, READY, PLAYING, PAUSED, RESULT }

## The screens before a level.
const BROWSING: Array[Phase] = [Phase.MAIN_MENU, Phase.JUNCTION_SELECT, Phase.LEVEL_SELECT]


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
	## The shoe that this result opened, or null.
	var new_shoe: ShoeType


var catalog: LevelCatalog
var progress: LevelProgress
var phase := Phase.MAIN_MENU
var level: LevelDefinition
var round: ThrowRound
var result: LevelResult

var _resume_phase := Phase.MAIN_MENU
## What the player had before this attempt: the next shoe to open and the best score.
var _locked_before: ShoeType
var _best_before := 0
var _won := false


func _init(levels: LevelCatalog, saved: LevelProgress) -> void:
	catalog = levels
	progress = saved
	level = _level(progress.max_unlocked)
	_reset_attempt()


func shoe() -> ShoeType:
	return ShoeType.of(progress.shoe)


## Where the game takes place now.
func junction() -> Junction:
	return Junction.all[progress.junction]


## Picks another place, with its own progress. All are open from the start.
func choose_junction(index: int) -> bool:
	if phase not in BROWSING:
		return false
	progress.junction = index
	level = _level(progress.max_unlocked)
	_reset_attempt()
	progress_changed.emit()
	return true


func _level(id: int) -> LevelDefinition:
	return Junction.all[progress.junction].adapt(catalog.get_level(id))


## True while the story owns the screen, including when the story is paused.
func in_story() -> bool:
	return phase == Phase.STORY or (phase == Phase.PAUSED and _resume_phase == Phase.STORY)


func open_level_select() -> bool:
	_keep_win()
	return _go_from([Phase.JUNCTION_SELECT, Phase.READY, Phase.RESULT, Phase.PAUSED], Phase.LEVEL_SELECT)


## Leaves the start or the result, to the list of levels.
func leave() -> bool:
	return _go_from([Phase.READY, Phase.RESULT], Phase.LEVEL_SELECT)


func open_junctions() -> bool:
	return _go_from([Phase.MAIN_MENU, Phase.LEVEL_SELECT], Phase.JUNCTION_SELECT)


func open_menu() -> bool:
	_keep_win()
	return _go_from([Phase.JUNCTION_SELECT, Phase.LEVEL_SELECT, Phase.RESULT, Phase.PAUSED], Phase.MAIN_MENU)


## Starts from the menu or the level list. Plays the story first if the level has one.
func start_level(id: int) -> bool:
	return phase in BROWSING and _prepare(id, true)


func next_level() -> bool:
	return phase == Phase.RESULT and result.has_next and _prepare(level.id + 1, true)


## Restarts the current level without replaying the story.
func retry() -> bool:
	if phase != Phase.RESULT and (phase != Phase.PAUSED or _resume_phase != Phase.PLAYING):
		return false
	_keep_win()
	_enter(level)
	return true


## The story ended or was skipped.
func finish_story() -> bool:
	return _go_from([Phase.STORY], Phase.READY)


## Picks what to throw. Only before the level starts, and it is remembered.
func choose_shoe(kind: ShoeType.Kind) -> bool:
	if phase != Phase.READY or not progress.owns(ShoeType.of(kind)):
		return false
	progress.shoe = kind
	var walking := round.hawkers
	_reset_attempt()
	round.hawkers = walking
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
	_keep_win()
	_go(Phase.PAUSED)
	return true


func resume() -> bool:
	return _go_from([Phase.PAUSED], _resume_phase)


## Finger down: start charging.
func press() -> bool:
	return phase == Phase.PLAYING and round.begin_charge()


## The phone took the finger away, for example for a system gesture: no throw.
func drop() -> void:
	round.cancel_charge()


## Finger up: throw.
func release() -> bool:
	return phase == Phase.PLAYING and round.release()


func tick(dt: float) -> void:
	if phase != Phase.PLAYING:
		if phase != Phase.PAUSED:
			round.stroll(dt)
			round.drive_on(dt)
		return
	round.tick(dt)
	if round.goal_reached() and not _won:
		# Saved at once: the level may go on for minutes, and the phone may end the game before that.
		_won = true
		_keep_win()
		goal_reached.emit()
	if round.finished:
		_finish()


func _prepare(id: int, with_story: bool) -> bool:
	if not progress.is_unlocked(id):
		return false
	_enter(_level(id), with_story)
	return true


func _enter(definition: LevelDefinition, with_story := false) -> void:
	level = definition
	_reset_attempt()
	_go(Phase.STORY if with_story and level.plays_story else Phase.READY)


func _reset_attempt() -> void:
	result = null
	_won = false
	_locked_before = progress.next_shoe()
	_best_before = progress.best_score(level.id)
	round = ThrowRound.new(level, shoe())
	round.resolved.connect(throw_resolved.emit)
	round.target_escaped.connect(target_escaped.emit)
	round.crowd_started.connect(crowd_started.emit)
	round.crowd_scored.connect(crowd_scored.emit)


## Records a level that is won but not over yet.
func _keep_win() -> void:
	if _won and phase in [Phase.PLAYING, Phase.PAUSED]:
		progress.record(level.id, round.score, true)
		progress_changed.emit()


func _finish() -> void:
	result = LevelResult.new()
	result.level = level.id
	result.passed = round.goal_reached()
	result.score = round.score
	progress.record(level.id, round.score, result.passed)
	result.new_best = round.score > _best_before
	result.best_score = progress.best_score(level.id)
	result.has_next = level.id < catalog.count() and progress.is_unlocked(level.id + 1)
	if _locked_before != null and progress.owns(_locked_before):
		result.new_shoe = _locked_before
	result.hits = round.hits
	result.required_hits = level.required_hits
	result.best_combo = round.best_combo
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
