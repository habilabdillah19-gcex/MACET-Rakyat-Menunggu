class_name ShoeType
extends RefCounted
## What the player chose to throw. Every shoe has one strength and one weakness.

enum Kind { SNEAKER, SANDAL, BOOT, CLOG, LOAFER, HEEL }

static var all: Array[ShoeType] = [
	_make(Kind.SNEAKER, "Sneaker", "Sneakers", "Seimbang", 0, 0.14, 0, 1.0),
	_make(Kind.SANDAL, "Sandal", "Sandal jepit", "+3 lemparan, tapi kecil", 0, 0.06, 3, 1.0),
	_make(Kind.BOOT, "Boot", "Sepatu bot", "Tembus payung, tenaga cepat naik", 2, 0.24, -1, 0.75, true),
	_make(Kind.CLOG, "Clog", "Bakiak", "+50 poin tiap kena, -1 lemparan", 5, 0.15, -1, 1.0, false, 50),
	_make(Kind.LOAFER, "Loafer", "Pantofel", "Tenaga naik pelan, tapi agak kecil", 9, 0.09, 0, 1.35),
	_make(Kind.HEEL, "Heel", "Hak tinggi", "Poin TEPAT dua kali lipat, tapi kecil", 14, 0.07, 0, 1.0, false, 0, 2),
]

var kind: Kind
## Part of the model names: Shoe_<model>.glb and Held_<model>.
var model: String
var name: String
var note: String
## Levels and daily challenges to win before it opens. 0 means it is there from the start.
var wins_needed: int
## Half the size that counts for a hit, in metres.
var radius: float
## Added to the number of throws a level gives.
var extra_throws: int
## Multiplies the time the power meter needs. Below 1 is harder to control.
var charge_factor: float
var pierces_umbrella: bool
## Points on top of every hit.
var hit_bonus: int
## Multiplies the points of a throw through the roof.
var bullseye_factor: int


static func _make(k: Kind, model_name: String, label: String, text: String, wins: int, size: float, extra: int, charge: float,
		pierces := false, bonus := 0, bullseye := 1) -> ShoeType:
	var s := ShoeType.new()
	s.kind = k
	s.model = model_name
	s.name = label
	s.note = text
	s.wins_needed = wins
	s.radius = size
	s.extra_throws = extra
	s.charge_factor = charge
	s.pierces_umbrella = pierces
	s.hit_bonus = bonus
	s.bullseye_factor = bullseye
	return s


## Accepts any saved number.
static func of(index: int) -> ShoeType:
	return all[index if index >= 0 and index < all.size() else 0]
