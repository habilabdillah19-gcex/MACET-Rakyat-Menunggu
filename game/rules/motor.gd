class_name Motor
extends RefCounted
## The engine of a vehicle: how fast it turns and how hard it works, from the speed and the acceleration of the wheels.

## Revolutions per minute at a standstill and where the gearbox shifts up.
var idle: float
var shift: float
var rpm: float
## 0 when it only turns along, 1 at full throttle.
var load := 0.0

## Metres per second at which each gear reaches the shifting speed.
var _tops: Array[float]
var _gear := 0
var _time := 0.0

const SHIFT_DOWN := 0.42
## How fast the flywheel follows, per second.
const FOLLOWS := 7.0
const FULL_THROTTLE := 3.5


static func car() -> Motor:
	return Motor.new(720.0, 2500.0, [4.2, 7.6, 12.0, 18.0, 27.0])


## Six cylinders, tall gears.
static func bike() -> Motor:
	return Motor.new(950.0, 3400.0, [6.0, 10.0, 15.0, 21.0, 30.0])


## The scooters in the queue have no gears.
static func scooter() -> Motor:
	return Motor.new(1500.0, 6000.0, [28.0])


func _init(at_rest: float, at_shift: float, tops: Array[float]) -> void:
	idle = at_rest
	shift = at_shift
	rpm = at_rest
	_tops = tops


func gear() -> int:
	return _gear + 1


## speed in metres per second, acceleration forwards. throttle is a twist of the grip while standing, 0 to 1.
func tick(dt: float, speed: float, acceleration: float, throttle := 0.0) -> void:
	_time += dt
	while _gear < _tops.size() - 1 and speed > _tops[_gear]:
		_gear += 1
	while _gear > 0 and speed < _tops[_gear - 1] * SHIFT_DOWN / 0.6:
		_gear -= 1
	# Rolling along costs a little, slowing down costs nothing.
	var works := clampf(acceleration / FULL_THROTTLE + speed * 0.015, 0.0, 1.0)
	load = lerpf(load, maxf(works, throttle), 1.0 - exp(-10.0 * dt))
	var turning := shift * speed / _tops[_gear]
	# An idling engine hunts a little.
	var hunting := 1.0 + 0.025 * sin(_time * 5.1) + 0.02 * sin(_time * 8.3 + 1.0)
	var wanted := maxf(turning, idle * hunting + (shift - idle) * 0.65 * maxf(throttle, works * float(speed < 2.0)))
	rpm = lerpf(rpm, wanted, 1.0 - exp(-FOLLOWS * dt))


## Exhaust compared with idling: more revolutions and more fuel in each.
func smoke() -> float:
	return rpm / idle * (0.6 + 1.6 * load)
