class_name LevelCatalog
extends RefCounted
## Checked, read-only access to the levels.

const SCHEMA := 3
const FILE := "res://data/levels.json"

var _levels: Array[LevelDefinition] = []


static func load_file(path := FILE) -> LevelCatalog:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(int(data.schemaVersion) == SCHEMA, "Unsupported level schema")
	var levels: Array[LevelDefinition] = []
	for entry: Dictionary in data.levels:
		levels.append(LevelDefinition.from_json(entry))
	return LevelCatalog.new(levels)


func _init(levels: Array[LevelDefinition]) -> void:
	assert(not levels.is_empty(), "There are no levels")
	for i in levels.size():
		assert(levels[i].id == i + 1, "Levels must be numbered 1, 2, 3 without gaps")
		assert(levels[i].problem() == "", "Level %d %s" % [i + 1, levels[i].problem()])
	_levels = levels


func count() -> int:
	return _levels.size()


func get_level(id: int) -> LevelDefinition:
	return _levels[id - 1]
