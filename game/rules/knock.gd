class_name Knock
extends RefCounted
## One shoe hitting one thing. The picture and the sound of it both come from this, so they cannot drift apart.

enum Stuff { PAINT, GLASS, RUBBER, ROAD, HELMET, HEAD, CLOTH, GOODS }

## Newton seconds of a very hard hit.
const FULL_IMPULSE := 9.0
const USUAL_MASS := 0.4
## Below this nothing is heard or seen.
const LEAST := 0.02
## Puffs of dust that a full hit shakes loose, and crumbs that fly off.
const DUST: Dictionary[Stuff, float] = {
	Stuff.PAINT: 20.0, Stuff.GLASS: 7.0, Stuff.RUBBER: 18.0, Stuff.ROAD: 30.0, Stuff.HELMET: 9.0, Stuff.HEAD: 6.0, Stuff.CLOTH: 16.0, Stuff.GOODS: 6.0}
const GRIT: Dictionary[Stuff, float] = {
	Stuff.PAINT: 8.0, Stuff.GLASS: 0.0, Stuff.RUBBER: 4.0, Stuff.ROAD: 16.0, Stuff.HELMET: 0.0, Stuff.HEAD: 0.0, Stuff.CLOTH: 0.0, Stuff.GOODS: 14.0}

var stuff: Stuff
var place: Vector3
## Direction the surface faces.
var normal: Vector3
## Newton seconds.
var impulse: float
## Metres per second along the surface.
var slip: float
var mass: float


func _init(what: Stuff, where: Vector3, facing: Vector3, push: float, sliding: float, weight: float) -> void:
	stuff = what
	place = where
	normal = facing
	impulse = push
	slip = sliding
	mass = weight


## 0 to 1.
func strength() -> float:
	return clampf(impulse / FULL_IMPULSE, 0.0, 1.0)


## Ears notice a soft knock more than its share of the energy.
func loudness() -> float:
	return pow(strength(), 0.65)


## A heavy shoe sounds lower than a light one, a hard hit brighter than a soft one.
func pitch() -> float:
	return clampf(pow(USUAL_MASS / mass, 0.3), 0.75, 1.35) * lerpf(0.9, 1.08, strength())


## A shoe that slides along kicks up more than one that lands flat.
func dust(dryness: float) -> float:
	return DUST[stuff] * strength() * dryness * (1.0 + minf(slip, 8.0) * 0.08)


func grit() -> float:
	return GRIT[stuff] * strength()
