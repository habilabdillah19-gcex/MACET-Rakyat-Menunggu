class_name LevelProgress
extends RefCounted
## Unlocking, best scores and settings. Holds no personal data.

const SCHEMA := 1

var max_unlocked := 1
var best_scores: Array[int] = []
## 0 = low, 1 = medium, 2 = high.
var quality := 1
var reduced_motion := false
## Index into ShoeType.all.
var shoe := 0


## Accepts any save, including an empty or a damaged one, and repairs it.
func _init(data: Variant, level_count: int) -> void:
	best_scores.resize(level_count)
	if not (data is Dictionary) or _number(data, "schemaVersion", 0) != SCHEMA:
		return
	max_unlocked = clampi(_number(data, "maxUnlockedLevel", 1), 1, level_count)
	var best: Variant = data.get("bestScoreByLevel")
	if best is Array:
		for i in mini(level_count, best.size()):
			best_scores[i] = maxi(0, int(best[i])) if best[i] is float or best[i] is int else 0
	var settings: Variant = data.get("settings")
	if settings is Dictionary:
		quality = clampi(_number(settings, "quality", 1), 0, 2)
		shoe = clampi(_number(settings, "shoe", 0), 0, ShoeType.all.size() - 1)
		reduced_motion = settings.get("reducedMotion") == true


static func _number(data: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = data.get(key)
	return int(value) if value is float or value is int else fallback


func to_save() -> Dictionary:
	return {
		"schemaVersion": SCHEMA,
		"maxUnlockedLevel": max_unlocked,
		"bestScoreByLevel": best_scores,
		"settings": {"quality": quality, "reducedMotion": reduced_motion, "shoe": shoe},
	}


func is_unlocked(level: int) -> bool:
	return level >= 1 and level <= max_unlocked


func best_score(level: int) -> int:
	return best_scores[level - 1]


## Records a finished attempt. Returns whether it is a new best score.
func record(level: int, score: int, passed: bool) -> bool:
	if passed and level == max_unlocked and level < best_scores.size():
		max_unlocked = level + 1
	if score <= best_scores[level - 1]:
		return false
	best_scores[level - 1] = score
	return true
