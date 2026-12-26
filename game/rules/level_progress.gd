class_name LevelProgress
extends RefCounted
## Unlocking, best scores and settings. Holds no personal data.

const SCHEMA := 1


class Record:
	var max_unlocked := 1
	var best_scores: Array[int] = []
	## Levels are won in order, so the highest one says it all.
	var passed := 0


## Index into Junction.all. The levels below are the ones of this junction.
var junction := 0
var max_unlocked: int:
	get: return _here().max_unlocked
var best_scores: Array[int]:
	get: return _here().best_scores
## Most hits in one go of Tanpa Henti.
var endless_best := 0
## The last day a daily challenge was passed, in days since 1970.
var daily_last := 0
var daily_streak := 0
var best_streak := 0
## One for every daily challenge passed.
var daily_wins := 0
## 0 = low, 1 = medium, 2 = high.
var quality := 1
## Gives up detail while the phone cannot keep up.
var auto_quality := true
## Percent: how much dust, smoke and rocking there is, and how loud knocks are.
var effect_strength := 100
var reduced_motion := false
var street_sound := true
var horn_sound := true
var effects_sound := true
## Flashing lights of the escort. Off means they stay lit without flashing.
var strobe := true
## Index into ShoeType.all.
var shoe := 0


var _records: Array[Record] = []


## Accepts any save, including an empty or a damaged one, and repairs it.
func _init(data: Variant, level_count: int) -> void:
	for i in Junction.all.size():
		var record := Record.new()
		record.best_scores.resize(level_count)
		_records.append(record)
	if not (data is Dictionary) or _number(data, "schemaVersion", 0) != SCHEMA:
		return
	# The first junction is stored where the only one was before.
	_read_record(data, _records[0])
	var others: Variant = data.get("junctions")
	if others is Dictionary:
		for i in range(1, _records.size()):
			var saved: Variant = others.get(Junction.all[i].id)
			if saved is Dictionary:
				_read_record(saved, _records[i])
	endless_best = maxi(0, _number(data, "endlessBest", 0))
	var daily: Variant = data.get("daily")
	if daily is Dictionary:
		daily_last = maxi(0, _number(daily, "last", 0))
		daily_streak = maxi(0, _number(daily, "streak", 0))
		best_streak = maxi(daily_streak, _number(daily, "bestStreak", 0))
		daily_wins = maxi(0, _number(daily, "wins", _number(daily, "stars", 0)))
	var settings: Variant = data.get("settings")
	if settings is Dictionary:
		quality = clampi(_number(settings, "quality", 1), 0, 2)
		auto_quality = settings.get("autoQuality") != false
		effect_strength = clampi(_number(settings, "effectStrength", 100), 0, 100)
		shoe = clampi(_number(settings, "shoe", 0), 0, ShoeType.all.size() - 1)
		junction = clampi(_number(settings, "junction", 0), 0, Junction.all.size() - 1)
		reduced_motion = settings.get("reducedMotion") == true
		street_sound = settings.get("streetSound") != false
		horn_sound = settings.get("hornSound") != false
		effects_sound = settings.get("effectsSound") != false
		strobe = settings.get("strobe") != false
	if not owns(ShoeType.of(shoe)):
		shoe = 0


static func _read_record(data: Dictionary, into: Record) -> void:
	into.max_unlocked = clampi(_number(data, "maxUnlockedLevel", 1), 1, into.best_scores.size())
	_read_list(data.get("bestScoreByLevel"), into.best_scores, 1 << 30)
	into.passed = clampi(_number(data, "passedLevels", into.max_unlocked - 1), into.max_unlocked - 1, into.best_scores.size())


static func _record_data(record: Record) -> Dictionary:
	return {"maxUnlockedLevel": record.max_unlocked, "bestScoreByLevel": record.best_scores, "passedLevels": record.passed}


func _here() -> Record:
	return _records[junction]


static func _read_list(saved: Variant, into: Array[int], highest: int) -> void:
	if saved is Array:
		for i in mini(into.size(), saved.size()):
			into[i] = clampi(int(saved[i]), 0, highest) if saved[i] is float or saved[i] is int else 0


static func _number(data: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = data.get(key)
	return int(value) if value is float or value is int else fallback


func to_save() -> Dictionary:
	var others := {}
	for i in range(1, _records.size()):
		others[Junction.all[i].id] = _record_data(_records[i])
	var save := _record_data(_records[0])
	save.merge({
		"schemaVersion": SCHEMA,
		"junctions": others,
		"endlessBest": endless_best,
		"daily": {"last": daily_last, "streak": daily_streak, "bestStreak": best_streak, "wins": daily_wins},
		"settings": {"quality": quality, "reducedMotion": reduced_motion, "shoe": shoe,
			"streetSound": street_sound, "hornSound": horn_sound, "effectsSound": effects_sound,
			"strobe": strobe, "junction": junction, "autoQuality": auto_quality, "effectStrength": effect_strength},
	})
	return save


func is_unlocked(level: int) -> bool:
	return level >= 1 and level <= max_unlocked


func best_score(level: int) -> int:
	return best_scores[level - 1]


func junction_wins(index: int) -> int:
	return _records[index].passed


func junction_level(index: int) -> int:
	return _records[index].max_unlocked


func wins() -> int:
	var total := daily_wins
	for i in _records.size():
		total += junction_wins(i)
	return total


func owns(type: ShoeType) -> bool:
	return wins() >= type.wins_needed


## The next shoe that wins will open, or null when all are open.
func next_shoe() -> ShoeType:
	for type in ShoeType.all:
		if not owns(type):
			return type
	return null


func daily_done(day: int) -> bool:
	return day <= daily_last


## Days in a row as seen on that day. Today still counts as unbroken until it is over.
func streak_on(day: int) -> int:
	return daily_streak if day <= daily_last + 1 else 0


func pass_daily(day: int) -> void:
	if daily_done(day):
		return
	daily_streak = streak_on(day) + 1
	best_streak = maxi(best_streak, daily_streak)
	daily_last = day
	daily_wins += 1


## Returns whether it is a new record.
func record_endless(hits: int) -> bool:
	if hits <= endless_best:
		return false
	endless_best = hits
	return true


## Records a finished attempt. Returns whether it is a new best score.
func record(level: int, score: int, passed: bool) -> bool:
	if passed:
		_here().passed = maxi(_here().passed, level)
	if passed and level == max_unlocked and level < best_scores.size():
		_here().max_unlocked = level + 1
	if score <= best_scores[level - 1]:
		return false
	best_scores[level - 1] = score
	return true
