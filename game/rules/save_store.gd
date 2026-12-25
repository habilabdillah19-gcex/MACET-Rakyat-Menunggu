class_name SaveStore
extends RefCounted
## JSON save in the app's private storage.

const FILE := "user://save.json"

var _path: String


func _init(path := FILE) -> void:
	_path = path


## Returns null when there is no readable save. A damaged file is kept beside the new one.
func load_data() -> Variant:
	if not FileAccess.file_exists(_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) == OK:
		return json.data
	push_warning("Save could not be read, starting fresh: " + json.get_error_message())
	DirAccess.copy_absolute(_path, _path + ".damaged")
	return null


## Writes to a temporary file first, so a crash cannot leave half a save.
func save(data: Dictionary) -> void:
	var temp := _path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Save failed: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.close()
	var error := DirAccess.rename_absolute(temp, _path)
	if error != OK:
		push_error("Save failed: " + error_string(error))
