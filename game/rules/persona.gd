class_name Persona
extends RefCounted
## What one person is like. Everything is 0 to 1 unless it says otherwise, drawn once from a number, so the same person
## is the same in every game.

## Who waits at the kerb and who runs, who gets angry soon, who likes company, who looks at everything.
var boldness: float
var temper: float
var sociable: float
var curious: float
var patience: float
## How long they keep going before they slow down.
var stamina: float
## How much of what goes on around them they notice while busy with something else.
var awareness: float
## Seconds from noticing something to moving, without surprise.
var reaction: float
## Metres per second when nobody is in the way, and metres to others that feel right.
var speed: float
var space: float
## Shares of normal hearing and of the usual swing of the arms.
var hearing: float
var swing: float
## How they carry themselves: radians forward and to the side.
var stoop: float
var tilt: float


func _init(number: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(number * 2654435761 + 17)
	boldness = dice.randf()
	temper = dice.randf()
	sociable = dice.randf()
	curious = dice.randf()
	patience = dice.randf()
	stamina = dice.randf()
	awareness = dice.randf_range(0.35, 1.0)
	reaction = dice.randf_range(0.16, 0.62)
	speed = clampf(dice.randfn(1.28, 0.15), 0.95, 1.65)
	space = dice.randf_range(0.10, 0.45)
	hearing = dice.randf_range(0.7, 1.15)
	swing = dice.randf_range(0.6, 1.0)
	stoop = dice.randf_range(-0.02, 0.07)
	tilt = dice.randf_range(-0.025, 0.025)
