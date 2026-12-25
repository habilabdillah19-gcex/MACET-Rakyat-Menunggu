class_name Junction
extends RefCounted
## A place to play. All have the same twenty levels, each with a habit of its own traffic.

static var all: Array[Junction] = [
	_make("thamrin", "Thamrin", "Thamrin – Kebon Sirih", "Rombongan standar"),
	_make("senayan", "Senayan", "Depan pintu masuk Senayan", "Rombongan lebih ngebut"),
	_make("simatupang", "Simatupang", "TB Simatupang – Fatmawati", "Suka ngerem mendadak"),
	_make("pancoran", "Pancoran", "Bawah patung Pancoran", "Motor pengawal lebih cepat datang"),
	_make("harmoni", "Harmoni", "Gajah Mada – Harmoni", "Datang dari dua arah"),
]

var id: String
var name: String
var place: String
var note: String


static func _make(key: String, label: String, where: String, habit: String) -> Junction:
	var j := Junction.new()
	j.id = key
	j.name = label
	j.place = where
	j.note = habit
	return j


func street() -> String:
	return "res://world/streets/%s.tscn" % id


func minimap() -> String:
	return "res://ui/junctions/%s_map.png" % id


func picture() -> String:
	return "res://ui/junctions/%s.jpg" % id


func adapt(level: LevelDefinition) -> LevelDefinition:
	var l := level.copy()
	l.traffic = all.find(self)
	if l.traffic == 0:
		return l
	l.plays_story = false
	match id:
		"senayan": l.speed *= 1.07
		"simatupang": l.speed_change += 0.12
		"pancoran":
			if l.id >= 6:
				l.escorts = mini(2, l.escorts + 1)
		"harmoni": l.both_directions = true
	return l
