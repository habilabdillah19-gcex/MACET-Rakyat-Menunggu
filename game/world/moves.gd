class_name Moves
extends RefCounted
## Recordings of real people who walk, wait, cheer and stretch, see blender/realistic/moves.py. Turns are those of the
## whole person against a body at rest, so they fit everybody: Puppet puts them on one.

const FILE := "res://data/moves.json"


class Clip:
	var count := 0
	var rate := 0.0
	## Whether it goes on from the beginning when it is over.
	var repeats := false
	## How far one step with each foot leads, in lengths of a leg. 0 for who stays where they are.
	var step := 0.0
	## Picture by picture, every bone of Moves.bones() in turn.
	var turns: Array[Quaternion] = []
	## The middle between the hips in each picture, in lengths of a leg.
	var places := PackedVector3Array()

	func seconds() -> float:
		return count / rate


static var _bones: Array[StringName] = []
static var _clips: Dictionary[StringName, Clip] = {}


static func bones() -> Array[StringName]:
	_read()
	return _bones


## null when there is no such recording.
static func clip(name: StringName) -> Clip:
	_read()
	return _clips.get(name)


static func _read() -> void:
	if not _bones.is_empty():
		return
	var given: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for bone: String in given.bones:
		_bones.append(StringName(bone))
	for name: String in given.clips:
		var one: Dictionary = given.clips[name]
		var clip := Clip.new()
		clip.rate = one.rate
		clip.repeats = one.repeats
		clip.step = one.step
		var turns := Marshalls.base64_to_raw(one.turns)
		for at in range(0, turns.size(), 8):
			clip.turns.append(Quaternion(turns.decode_s16(at), turns.decode_s16(at + 2), turns.decode_s16(at + 4), turns.decode_s16(at + 6)).normalized())
		var places := Marshalls.base64_to_raw(one.places)
		for at in range(0, places.size(), 6):
			clip.places.append(Vector3(places.decode_s16(at), places.decode_s16(at + 2), places.decode_s16(at + 4)) / 8192.0)
		clip.count = clip.places.size()
		_clips[StringName(name)] = clip
