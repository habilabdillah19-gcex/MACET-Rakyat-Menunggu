class_name Happening
extends RefCounted
## Something that people can see or hear, at one place and one moment.

## HORN: the player or the queue honks. BRAKE: a car of the convoy brakes hard. NEAR_MISS: a shoe came by close.
## THUD: a shoe hit something. BUMP: somebody ran into them. GUST: a squall. AIM: the player raises a shoe.
## SHOUT: people nearby cheer or shout. SIREN: the convoy comes. RUSH: a vehicle comes straight at them.
enum Kind { HORN, BRAKE, NEAR_MISS, THUD, BUMP, GUST, AIM, SHOUT, SIREN, RUSH }

## Metres that each of them carries to somebody with good ears, and how much it alarms, 0 to 1.
const CARRIES: Array[float] = [60.0, 40.0, 5.0, 24.0, 1.5, 1000.0, 9.0, 16.0, 90.0, 14.0]
const ALARMS: Array[float] = [0.55, 0.6, 0.95, 0.4, 0.7, 0.25, 0.2, 0.25, 0.3, 1.0]
## What makes no sound has to be seen.
const SILENT: Array[Kind] = [Kind.AIM, Kind.NEAR_MISS]

var kind: Kind
var place: Vector3
## Metres per second: for a shoe, a car, or the wind.
var velocity := Vector3.ZERO
## Counts up, so everybody knows what they have already noticed.
var number := 0


static func make(what: Kind, where: Vector3, how_fast := Vector3.ZERO) -> Happening:
	var it := Happening.new()
	it.kind = what
	it.place = where
	it.velocity = how_fast
	return it
