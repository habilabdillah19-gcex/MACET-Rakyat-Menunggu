class_name DailyChallenge
extends RefCounted
## One challenge per calendar day, the same on every phone without a connection: the date picks a
## level from the middle of the game, a pace, and the shoe to do it with.

const EASIEST := 3
const HARDEST := 14
const PACE := 0.12

var day: int
var level: LevelDefinition
var shoe: ShoeType.Kind
## Index into Junction.all.
var junction: int


func _init(date: int, catalog: LevelCatalog) -> void:
	day = date
	var random := RandomNumberGenerator.new()
	random.seed = hash(date)
	level = catalog.get_level(random.randi_range(mini(EASIEST, catalog.count()), mini(HARDEST, catalog.count()))).copy()
	junction = place_of(date)
	level.traffic = junction
	level.id = 0
	level.title = "Tantangan Harian"
	level.new_threat = "Sepatu hari ini sudah ditentukan."
	level.plays_story = false
	level.speed *= random.randf_range(1.0 - PACE, 1.0 + PACE)
	level.both_directions = random.randf() < 0.5
	shoe = random.randi_range(0, ShoeType.all.size() - 1) as ShoeType.Kind


## Every day somewhere else, as an index into Junction.all.
static func place_of(date: int) -> int:
	return posmod(date, Junction.all.size())


## Days since 1970 on the clock of the phone.
static func today() -> int:
	return int((Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60) / 86400.0)
