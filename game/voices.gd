class_name Voices
extends Node3D
## A fixed set of players for the sounds of the street. Knocks compete for them: when all are busy the most important and
## loudest win. Sounds that go on, such as engines, are asked for again in every frame, and only the best few are heard.

const FOLDER := "res://audio/effects/%s.wav"
## Different takes of the same knock.
const TAKES: Dictionary[StringName, int] = {&"paint": 3, &"glass": 3, &"rubber": 3, &"asphalt": 3, &"step": 4, &"clap": 3, &"cloth": 3}
const LOOPS: Array[StringName] = [&"engine", &"engine_bike", &"engine_scooter", &"skid", &"scrape", &"air"]
const SINGLE: Array[StringName] = [&"helmet", &"bonk", &"umbrella", &"goods", &"gasp", &"breath"]
## By quality: knocks at once, and running sounds at once.
const SHOTS: Array[int] = [4, 7, 10]
const HOLDS: Array[int] = [2, 4, 6]
## Metres. Beyond this nothing is played.
const REACH := 45.0
const FADE_PER_SECOND := 6.0
## A sound that is running keeps its player unless another is worth this much more, or two engines would take turns.
const KEEPS := 0.08
## Chance alone never gives the same pitch twice.
const PITCH_SPREAD := 0.05
const LEAST := 0.012


class Voice:
	var player := AudioStreamPlayer3D.new()
	var name: StringName
	var worth := 0.0
	## What it plays, for a running sound.
	var key: StringName
	var wanted := 0.0


class Wish:
	var name: StringName
	var place: Vector3
	var volume: float
	var pitch: float
	var worth: float


var enabled := true:
	set(value):
		enabled = value
		if not value:
			silence()
var quality := 2
## Speed of time: slow motion sounds lower.
var pace := 1.0

var _streams: Dictionary[StringName, AudioStream] = {}
var _shots: Array[Voice] = []
var _holds: Array[Voice] = []
var _wishes: Dictionary[StringName, Wish] = {}
var _last_take: Dictionary[StringName, int] = {}
var _heard: Array[StringName] = []
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	for name in TAKES:
		for take in TAKES[name]:
			var full := StringName("%s_%d" % [name, take + 1])
			_streams[full] = load(FOLDER % full)
	for name: StringName in LOOPS + SINGLE:
		_streams[name] = load(FOLDER % name)
	for i in SHOTS[-1] + HOLDS[-1]:
		var voice := Voice.new()
		voice.player.unit_size = 9.0
		voice.player.max_distance = REACH * 1.5
		voice.player.panning_strength = 0.8
		voice.player.max_db = 0.0
		add_child(voice.player)
		(_shots if i < SHOTS[-1] else _holds).append(voice)


func stream(name: StringName) -> AudioStream:
	return _streams[name]


## Names of the knocks that got a player since the last silence().
func heard() -> Array[StringName]:
	return _heard


## Running sounds that can be heard now.
func holding() -> Array[StringName]:
	var keys: Array[StringName] = []
	for voice in _holds:
		if voice.player.playing:
			keys.append(voice.key)
	return keys


func silence() -> void:
	_heard.clear()
	_wishes.clear()
	for voice: Voice in _shots + _holds:
		voice.player.stop()
		voice.key = &""


## A knock. Returns false when it was too soft, too far, or everything else matters more.
func shot(name: StringName, place: Vector3, volume: float, pitch: float, priority: float) -> bool:
	if not enabled or volume < LEAST or _metres(place) > REACH:
		return false
	var worth := priority + volume
	var best: Voice = null
	for i in SHOTS[quality]:
		var voice := _shots[i]
		if not voice.player.playing:
			best = voice
			break
		# What has rung for a while matters less.
		if voice.worth < worth and (best == null or voice.worth < best.worth):
			best = voice
	if best == null:
		return false
	best.name = name
	best.worth = worth
	var player := best.player
	player.stream = _streams[_take(name)]
	player.position = place
	player.volume_linear = volume * _random.randf_range(0.9, 1.0)
	player.pitch_scale = maxf(0.1, pitch * _random.randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD) * _slowed())
	player.play()
	_heard.append(name)
	return true


## Asks for a running sound in this frame. The key tells one engine from the other.
func hold(key: StringName, name: StringName, place: Vector3, volume: float, pitch: float, priority: float) -> void:
	if not enabled or volume < LEAST or _metres(place) > REACH:
		return
	var wish := Wish.new()
	wish.name = name
	wish.place = place
	wish.volume = volume
	wish.pitch = pitch
	wish.worth = priority + volume * clampf(9.0 / maxf(_metres(place), 1.0), 0.0, 1.0)
	_wishes[key] = wish


## Gives the running sounds of this frame their players and lets the others fade.
func settle(dt: float) -> void:
	for voice in _holds:
		if voice.wanted > 0.0 and _wishes.has(voice.key):
			_wishes[voice.key].worth += KEEPS
	var keys := _wishes.keys()
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return _wishes[a].worth > _wishes[b].worth)
	keys.resize(mini(keys.size(), HOLDS[quality]))
	for voice in _holds:
		voice.worth = maxf(0.0, voice.worth - dt)
		if voice.key != &"" and voice.key not in keys:
			voice.wanted = 0.0
	for key: StringName in keys:
		var voice := _holder(key)
		if voice == null:
			continue
		var wish := _wishes[key]
		if voice.key != key:
			voice.key = key
			voice.player.stream = _streams[wish.name]
			voice.player.volume_linear = 0.0
			# Two engines of the same kind must not run in step.
			voice.player.play(_random.randf() * 0.9)
		voice.wanted = wish.volume
		voice.player.position = wish.place
		voice.player.pitch_scale = maxf(0.1, wish.pitch * _slowed())
	for voice in _holds:
		if voice.key == &"":
			continue
		voice.player.volume_linear = move_toward(voice.player.volume_linear, voice.wanted, FADE_PER_SECOND * dt)
		if voice.wanted == 0.0 and voice.player.volume_linear < LEAST:
			voice.player.stop()
			voice.key = &""
	for voice in _shots:
		voice.worth *= exp(-3.0 * dt)
	_wishes.clear()


func _holder(key: StringName) -> Voice:
	var free: Voice = null
	for voice in _holds:
		if voice.key == key:
			return voice
		if voice.key == &"" and free == null:
			free = voice
	return free


func _slowed() -> float:
	return lerpf(0.55, 1.0, clampf(pace, 0.0, 1.0))


## Another take than the last time.
func _take(name: StringName) -> StringName:
	if not TAKES.has(name):
		return name
	var take := _random.randi_range(0, TAKES[name] - 2)
	if take >= _last_take.get(name, TAKES[name]):
		take += 1
	_last_take[name] = take
	return StringName("%s_%d" % [name, take + 1])


func _metres(place: Vector3) -> float:
	var camera := get_viewport().get_camera_3d()
	return 0.0 if camera == null else camera.global_position.distance_to(to_global(place))
