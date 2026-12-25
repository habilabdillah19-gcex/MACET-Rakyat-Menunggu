class_name LevelProgress
extends RefCounted
## Unlocking, best scores and settings. Holds no personal data.

const SCHEMA := 1

var max_unlocked := 1
var best_scores: Array[int] = []
var best_stars: Array[int] = []
## Most hits in one go of Tanpa Henti.
var endless_best := 0
## The last day a daily challenge was passed, in days since 1970.
var daily_last := 0
var daily_streak := 0
var best_streak := 0
## One for every daily challenge passed.
var daily_stars := 0
## 0 = low, 1 = medium, 2 = high.
var quality := 1
var reduced_motion := false
var street_sound := true
var horn_sound := true
## Flashing lights of the escort. Off means they stay lit without flashing.
var strobe := true
## Index into ShoeType.all.
var shoe := 0


## Accepts any save, including an empty or a damaged one, and repairs it.
func _init(data: Variant, level_count: int) -> void:
	best_scores.resize(level_count)
	best_stars.resize(level_count)
	if not (data is Dictionary) or _number(data, "schemaVersion", 0) != SCHEMA:
		return
	max_unlocked = clampi(_number(data, "maxUnlockedLevel", 1), 1, level_count)
	_read_list(data.get("bestScoreByLevel"), best_scores, 1 << 30)
	if data.has("bestStarsByLevel"):
		_read_list(data.bestStarsByLevel, best_stars, 3)
	else:
		# Saved before there were stars.
		for i in max_unlocked - 1:
			best_stars[i] = 1
	endless_best = maxi(0, _number(data, "endlessBest", 0))
	var daily: Variant = data.get("daily")
	if daily is Dictionary:
		daily_last = maxi(0, _number(daily, "last", 0))
		daily_streak = maxi(0, _number(daily, "streak", 0))
		best_streak = maxi(daily_streak, _number(daily, "bestStreak", 0))
		daily_stars = maxi(0, _number(daily, "stars", 0))
	var settings: Variant = data.get("settings")
	if settings is Dictionary:
		quality = clampi(_number(settings, "quality", 1), 0, 2)
		shoe = clampi(_number(settings, "shoe", 0), 0, ShoeType.all.size() - 1)
		reduced_motion = settings.get("reducedMotion") == true
		street_sound = settings.get("streetSound") != false
		horn_sound = settings.get("hornSound") != false
		strobe = settings.get("strobe") != false
	if not owns(ShoeType.of(shoe)):
		shoe = 0


static func _read_list(saved: Variant, into: Array[int], highest: int) -> void:
	if saved is Array:
		for i in mini(into.size(), saved.size()):
			into[i] = clampi(int(saved[i]), 0, highest) if saved[i] is float or saved[i] is int else 0


static func _number(data: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = data.get(key)
	return int(value) if value is float or value is int else fallback


func to_save() -> Dictionary:
	return {
		"schemaVersion": SCHEMA,
		"maxUnlockedLevel": max_unlocked,
		"bestScoreByLevel": best_scores,
		"bestStarsByLevel": best_stars,
		"endlessBest": endless_best,
		"daily": {"last": daily_last, "streak": daily_streak, "bestStreak": best_streak, "stars": daily_stars},
		"settings": {"quality": quality, "reducedMotion": reduced_motion, "shoe": shoe,
			"streetSound": street_sound, "hornSound": horn_sound, "strobe": strobe},
	}


func is_unlocked(level: int) -> bool:
	return level >= 1 and level <= max_unlocked


func best_score(level: int) -> int:
	return best_scores[level - 1]


func stars(level: int) -> int:
	return best_stars[level - 1]


func total_stars() -> int:
	var total := daily_stars
	for earned in best_stars:
		total += earned
	return total


func owns(type: ShoeType) -> bool:
	return total_stars() >= type.stars_needed


## The next shoe that stars will open, or null when all are open.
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
	daily_stars += 1


## Returns whether it is a new record.
func record_endless(hits: int) -> bool:
	if hits <= endless_best:
		return false
	endless_best = hits
	return true


## Records a finished attempt. Returns whether it is a new best score.
func record(level: int, score: int, passed: bool, earned_stars := 0) -> bool:
	best_stars[level - 1] = maxi(best_stars[level - 1], earned_stars)
	if passed and level == max_unlocked and level < best_scores.size():
		max_unlocked = level + 1
	if score <= best_scores[level - 1]:
		return false
	best_scores[level - 1] = score
	return true
