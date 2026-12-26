class_name Bot
extends RefCounted
## A simulated player. It aims for the car body and errs by a normally distributed amount
## in timing (seconds) and power, which stands in for skill.

var _level: LevelDefinition
var _timing_error: float
var _power_error: float
var _random := RandomNumberGenerator.new()
var _until := 0.0
## Height it aims for: 1.05 is the body of the car, 2.1 the open roof.
var _height: float
## Starts the shower of shoes as soon as the crowd is angry enough.
var uses_horn := false
## Keeps honking to make the crowd angry.
var hammers_horn := false
var _over_hawker := false
var _error := 0.0
var _seen: Dictionary[int, float] = {}


func _init(level: LevelDefinition, timing_error: float, power_error: float, random_seed: int, height := 1.05) -> void:
	_level = level
	_height = height
	_timing_error = timing_error
	_power_error = power_error
	_random.seed = random_seed


func act(round: ThrowRound, dt: float) -> void:
	if hammers_horn or (uses_horn and round.crowd_ready()):
		round.horn()
	_aim(round, dt)
	var target := _target(round)
	for m in round.movers:
		if m.kind == ThrowRound.MoverKind.ESCORT and target != null:
			_seen[m.id] = (m.x - target.x) * m.direction


func _target(round: ThrowRound) -> ThrowRound.Mover:
	for m in round.movers:
		if m.kind == ThrowRound.MoverKind.TARGET:
			return m
	return null


## Watches where the outriders are drifting and picks the part of the car they will leave open,
## in metres ahead of its centre.
func _exposed_end(round: ThrowRound, target: ThrowRound.Mover, lead: float, dt: float) -> float:
	var best := 0.0
	var room := -1.0
	for spot: float in [0.0, 1.4, -1.4]:
		var free := 9.0
		for m in round.movers:
			if m.kind != ThrowRound.MoverKind.ESCORT:
				continue
			var offset := (m.x - target.x) * m.direction
			var drift := (offset - _seen[m.id]) / dt if _seen.has(m.id) else 0.0
			free = minf(free, absf(offset + 0.7 * drift * lead - spot) - m.half_length)
		if free > room and room < 0.4:
			best = spot
			room = free
	return best


func _power() -> float:
	return ThrowPhysics.power_for(_level.distance, maxf(_height, 1.5) if _over_hawker else _height)


func _full(round: ThrowRound) -> float:
	return _level.charge_seconds * round.shoe.charge_factor


func _aim(round: ThrowRound, dt: float) -> void:
	if round.charging:
		# Half a frame early on average is as close as a frame gets.
		if round.power() + 0.5 * dt / _full(round) >= clampf(_power() + _error, 0.02, 0.99):
			round.release()
		return
	if not round.can_charge():
		return
	var target := _target(round)
	if target == null or target.x * target.direction > 0.0:
		_until = 0.0
		return
	# Everybody sees a hawker who walks through the picture, and throws over them.
	_over_hawker = round.hawkers.any(func(h: HawkerWalk) -> bool: return absf(h.place.x) < 1.2)
	var power := _power()
	if _until == 0.0:
		_error = _power_error * _random.randfn()
		_until = 1.0 + _timing_error * _random.randfn()
	var arrival := -target.x * target.direction / _level.speed
	var lead := _full(round) * power + ThrowPhysics.time_to(_level.distance, power)
	if arrival - _exposed_end(round, target, lead, dt) / _level.speed > lead + _until - 1.0:
		return
	_until = 0.0
	round.begin_charge()
