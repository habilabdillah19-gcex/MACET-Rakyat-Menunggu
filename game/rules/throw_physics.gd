class_name ThrowPhysics
extends RefCounted
## Shoe flight in the aiming frame: X along the street (right is positive), Y up, Z from the
## player towards the street. The aim line is fixed at X = 0, so the player controls power and timing.

const GRAVITY := 9.81
const HAND_HEIGHT := 1.55
const MIN_SPEED := 8.0
const MAX_SPEED := 25.0
const SIN := 0.374606593415912  # of the throwing angle, 22 degrees
const COS := 0.927183854566787


static func speed(power: float) -> float:
	return MIN_SPEED + (MAX_SPEED - MIN_SPEED) * power


## Distance (x) and height (y) after t seconds for a throw of the given power, 0 to 1.
static func position(power: float, t: float) -> Vector2:
	var v := speed(power)
	return Vector2(v * COS * t, HAND_HEIGHT + v * SIN * t - 0.5 * GRAVITY * t * t)


## Speed over the ground (x) and upwards (y) after t seconds.
static func velocity(power: float, t: float) -> Vector2:
	var v := speed(power)
	return Vector2(v * COS, v * SIN - GRAVITY * t)


## Seconds until the shoe has covered this distance.
static func time_to(distance: float, power: float) -> float:
	return distance / (speed(power) * COS)


## Power that passes through the given height at the given distance, or -1 if out of reach.
static func power_for(distance: float, height: float) -> float:
	var drop := HAND_HEIGHT + distance * SIN / COS - height
	if drop <= 0.0:
		return -1.0
	var v := distance * sqrt(GRAVITY / (2.0 * COS * COS * drop))
	var power := (v - MIN_SPEED) / (MAX_SPEED - MIN_SPEED)
	return -1.0 if power < 0.0 or power > 1.0 else power
