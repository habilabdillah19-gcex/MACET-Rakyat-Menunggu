class_name GameSession
extends RefCounted
## The whole game flow without any node. Every command is ignored unless the current
## phase allows it, so a stray tap can never score or skip a screen.

signal phase_changed(phase: Phase)
signal throw_resolved(result: ThrowRound.Result)
signal target_escaped
signal horn_sounded
signal crowd_started
## A shoe of the crowd hit the official's car.
signal crowd_scored
## The save data changed and should be written.
signal progress_changed

enum Mode { LEVEL, ENDLESS, DAILY }
enum Phase { MAIN_MENU, JUNCTION_SELECT, LEVEL_SELECT, STORY, READY, PLAYING, PAUSED, RESULT }

## The screens before a level.
const BROWSING: Array[Phase] = [Phase.MAIN_MENU, Phase.JUNCTION_SELECT, Phase.LEVEL_SELECT]
## Tanpa Henti and the daily challenge open once this level is open.
const MODES_FROM_LEVEL := 4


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
var mode := Mode.LEVEL
var daily: DailyChallenge
var level: LevelDefinition
var round: ThrowRound
var result: LevelResult

var _resume_phase := Phase.MAIN_MENU


func _init(levels: LevelCatalog, saved: LevelProgress) -> void:
	catalog = levels
	progress = saved
	level = _level(progress.max_unlocked)
	_reset_attempt()


func shoe() -> ShoeType:
	return ShoeType.of(daily.shoe if mode == Mode.DAILY else progress.shoe as int)


## Where the game takes place now.
func junction() -> Junction:
	return Junction.all[daily.junction if mode == Mode.DAILY else progress.junction]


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
	return _go_from([Phase.JUNCTION_SELECT, Phase.READY, Phase.RESULT, Phase.PAUSED], Phase.LEVEL_SELECT)


## Leaves the start or the result: to the list of levels, or to the menu where the other modes begin.
func leave() -> bool:
	return _go_from([Phase.READY, Phase.RESULT], Phase.LEVEL_SELECT if mode == Mode.LEVEL else Phase.MAIN_MENU)


func open_junctions() -> bool:
	return _go_from([Phase.MAIN_MENU, Phase.LEVEL_SELECT], Phase.JUNCTION_SELECT)


func open_menu() -> bool:
	return _go_from([Phase.JUNCTION_SELECT, Phase.LEVEL_SELECT, Phase.RESULT, Phase.PAUSED], Phase.MAIN_MENU)


## Starts from the menu or the level list. Plays the story first if the level has one.
func start_level(id: int) -> bool:
	return phase in BROWSING and _prepare(id, true)


func modes_open() -> bool:
	return range(Junction.all.size()).any(func(i: int) -> bool: return progress.junction_level(i) >= MODES_FROM_LEVEL)


func start_endless() -> bool:
	if phase != Phase.MAIN_MENU or not modes_open():
		return false
	_enter(Mode.ENDLESS, LevelDefinition.endless_run())
	return true


## The challenge of that day, see DailyChallenge.today. Closed once it is passed.
func start_daily(day: int) -> bool:
	if phase != Phase.MAIN_MENU or not modes_open() or progress.daily_done(day):
		return false
	daily = DailyChallenge.new(day, catalog)
	_enter(Mode.DAILY, daily.level)
	return true


func next_level() -> bool:
	return phase == Phase.RESULT and result.has_next and _prepare(level.id + 1, true)


## Restarts the current level without replaying the story.
func retry() -> bool:
	if phase != Phase.RESULT and (phase != Phase.PAUSED or _resume_phase != Phase.PLAYING):
		return false
	if mode == Mode.DAILY and progress.daily_done(daily.day):
		return false
	_enter(mode, level)
	return true


## The story ended or was skipped.
func finish_story() -> bool:
	return _go_from([Phase.STORY], Phase.READY)


## Picks what to throw. Only before the level starts, and it is remembered.
func choose_shoe(kind: ShoeType.Kind) -> bool:
	if phase != Phase.READY or mode == Mode.DAILY or not progress.owns(ShoeType.of(kind)):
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
	if round.finished:
		_finish()


func _prepare(id: int, with_story: bool) -> bool:
	if not progress.is_unlocked(id):
		return false
	_enter(Mode.LEVEL, _level(id), with_story)
	return true


func _enter(next_mode: Mode, definition: LevelDefinition, with_story := false) -> void:
	mode = next_mode
	level = definition
	_reset_attempt()
	_go(Phase.STORY if with_story and level.plays_story else Phase.READY)


func _reset_attempt() -> void:
	result = null
	round = ThrowRound.new(level, shoe())
	round.resolved.connect(throw_resolved.emit)
	round.target_escaped.connect(target_escaped.emit)
	round.crowd_started.connect(crowd_started.emit)
	round.crowd_scored.connect(crowd_scored.emit)


func _finish() -> void:
	result = LevelResult.new()
	result.level = level.id
	result.passed = round.hits >= level.required_hits
	result.score = round.score
	var locked := progress.next_shoe()
	match mode:
		Mode.LEVEL: _record_level()
		Mode.ENDLESS: result.new_best = progress.record_endless(round.hits)
		Mode.DAILY:
			if result.passed:
				progress.pass_daily(daily.day)
	if locked != null and progress.owns(locked):
		result.new_shoe = locked
	result.hits = round.hits
	result.required_hits = level.required_hits
	result.best_combo = round.best_combo
	progress_changed.emit()
	_go(Phase.RESULT)


func _record_level() -> void:
	result.new_best = progress.record(level.id, round.score, result.passed)
	result.best_score = progress.best_score(level.id)
	result.has_next = level.id < catalog.count() and progress.is_unlocked(level.id + 1)


func _go_from(allowed: Array[Phase], next: Phase) -> bool:
	if phase not in allowed:
		return false
	_go(next)
	return true


func _go(next: Phase) -> void:
	phase = next
	if phase in BROWSING:
		mode = Mode.LEVEL
	phase_changed.emit(next)
