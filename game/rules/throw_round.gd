class_name ThrowRound
extends RefCounted
## One attempt at a level: vehicles pass, the player holds to charge and releases to throw.
## Runs in fixed steps, so the result does not depend on the frame rate.

signal resolved(result: Result)
## A target left without being hit.
signal target_escaped
signal crowd_started
## A shoe of the crowd hit the official's car.
signal crowd_scored

## Target: the official's car. Convoy: a black escort car in the same row.
## Escort: a motorbike on the player's side.
enum MoverKind { TARGET, CONVOY, ESCORT }
enum Outcome { HIT, BULLSEYE, BLOCKED, GUARDED, ESCORT_CAR, TOO_SHORT, TOO_FAR, TOO_EARLY, TOO_LATE, HAWKER }

const RELOAD_SECONDS := 0.45
const HIT_SCORE := 100
const BULLSEYE_SCORE := 250
const COMBO_BONUS := 50
const SPARE_SHOE_BONUS := 50
## For the goods of a hawker who was hit.
const HAWKER_COST := 50
const STEP := 1.0 / 120.0
## The horn can sound as often as the player likes. It startles the convoy into braking, and
## then the drivers are used to the noise for a while, so honking non-stop is no way to win.
const HORN_SECONDS := 1.8
const HORN_CALM_SECONDS := 5.0
const HORN_SPEED := 0.45
const BRAKE_PER_SECOND := 2.2
const DUCK_SECONDS := 1.4
## Time to see the last throw land before the result comes.
const OUTRO_SECONDS := 1.7

## Emosi Warga: at full anger the horn makes everybody in the queue throw.
const ANGER_PER_HIT := 0.3
const ANGER_PER_ESCAPE := 0.2
const ANGER_PER_HONK := 0.04
## People only join in once the player has shown them how: until the next hit the anger stops here,
## or the horn alone would win every level.
const ANGER_WITHOUT_HIT := 0.9
## Honking faster than this adds no more anger.
const HONK_SECONDS := 1.0
## Tanpa Henti: throws at the start, how much faster each hit makes the convoy, and the limit.
const ENDLESS_SHOES := 3
const ENDLESS_FASTER := 0.03
const ENDLESS_FASTEST := 2.0
## Hits before another car, motorbike or umbrella joins.
const ENDLESS_CONVOY_EVERY := 4
const ENDLESS_ESCORT_EVERY := 7
const ENDLESS_UMBRELLA_FROM := 10
const CROWD_SHOES := 12
const CROWD_SCORE := 25
const CROWD_INTERVAL := 0.12
## The convoy gets stuck while shoes rain down on it.
const CROWD_SPEED := 0.15
const CROWD_FLIGHT := 0.9

## The passenger standing in the open roof, relative to the target's centre.
const ROOF_HALF_LENGTH := 0.55
## From the roof to just above his head.
const ROOF_RISE := 0.73
const CAR_HEIGHT := 1.94
const CAR_HALF_LENGTH := 2.47
const CAR_HALF_WIDTH := 0.93
const ESCORT_CAR_HEIGHT := 1.45
## Bodywork lower than the roof: from this many metres ahead of the middle to the front, and how high it is there.
const BONNETS: Dictionary[MoverKind, Vector2] = {MoverKind.TARGET: Vector2(1.5, 1.2), MoverKind.CONVOY: Vector2(0.9, 1.0)}
const CAR_SPACING := 7.2
## Rider and motorbike. Only a low throw is caught, a normal arc goes over the helmet.
const RIDER_HEIGHT := 1.65
const RIDER_HALF_LENGTH := 1.24
const RIDER_HALF_WIDTH := 0.45
const RIDER_GAP := 1.75
const WEAVE_REACH := 3.0
const WEAVE_RATE := 0.7
## Nothing can be hit further than this in front of the lane.
const NEAR_LANE := 3.0


## A vehicle crossing in front of the player. The view places a model at the same spot.
class Mover:
	var id: int
	var kind: MoverKind
	var x: float
	var z: float
	var half_length: float
	var half_width: float
	var height: float
	## +1 drives to the right, -1 to the left.
	var direction: int
	## Target only: seconds left in which the passenger ducks.
	var ducking := 0.0
	var umbrella_open := false
	## A shoe knocked the umbrella out of the aide's hand.
	var umbrella_lost := false
	## Metres per second to the right at this moment.
	var speed := 0.0
	## Escort only: where in its weave it started.
	var phase := 0.0

	## Metres an outrider is ahead of or behind the car it guards.
	func weave(time: float) -> float:
		return WEAVE_REACH * sin(time * WEAVE_RATE + phase)


## A shoe thrown by somebody else in the queue. It follows the car, so it always arrives.
class CrowdShoe:
	var kind: ShoeType.Kind
	var age := 0.0
	## Where it comes from: metres to the right of the player and ahead of them.
	var start: Vector2


class Result:
	var outcome: Outcome
	var points := 0
	var combo := 0
	var y := 0.0
	var z := 0.0
	## How fast the shoe was going: away from the player (x) and upwards (y).
	var velocity := Vector2.ZERO

	func success() -> bool:
		return outcome == Outcome.HIT or outcome == Outcome.BULLSEYE


## The end of a planned throw, for the line the player sees.
class AimPoint:
	var time: float
	var y: float
	var z: float
	var on_target: bool
	var through_roof: bool


var movers: Array[Mover] = []
## Roof of the official's car.
var car_height := CAR_HEIGHT
var bonnets := BONNETS
## The two who sell snacks and drinks to the queue.
var hawkers: Array[HawkerWalk] = []
var shoe: ShoeType
var shoes_left: int
## Seconds the horn still slows the convoy.
var horn_time := 0.0
## Seconds until the horn startles the convoy again.
var horn_calm := 0.0
var passes_started := 0
var hits := 0
var score := 0
var combo := 0
var best_combo := 0
var umbrellas := 0
## Emosi Warga, 0 to 1.
var anger := 0.0
var crowds_started := 0
var crowd_shoes: Array[CrowdShoe] = []
var finished := false
## True from the moment the last shoe, or the one that decides the level, is in the air.
var last_throw := false
var charging := false
var flying := false
var shoe_y := 0.0
var shoe_z := 0.0

var _level: LevelDefinition
## Returns the next number from 0 up to 1. Every level always plays the same way.
var _draw: Callable
var _random := RandomNumberGenerator.new()  # a Callable does not keep its object alive
var _accumulator := 0.0
var _charge_time := 0.0
var _reload := 0.0
var _flight := 0.0
var _pass_gap := 0.8
var _clock := 0.0
var _shoe_power := 0.0
var _pace := 1.0
var _next_id := 0
var _was_hit: Dictionary[int, bool] = {}
var _honk_wait := 0.0
var _crowd_left := 0
var _crowd_wait := 0.0
var _crowd_counted := false
## The player hit the official's car since the last shower.
var _joined := false
var _over := false
var _outro := 0.0
## Separate from _random, so a shower never changes the traffic of the level.
var _crowd_random := RandomNumberGenerator.new()


func _init(level: LevelDefinition, chosen: ShoeType = ShoeType.all[0], draw := Callable()) -> void:
	_level = level
	shoe = chosen
	shoes_left = ENDLESS_SHOES if level.endless else maxi(level.required_hits, level.shoes + chosen.extra_throws)
	_random.seed = level.id * 7919 + level.traffic * 104729
	if level.endless:
		_random.randomize()
	_crowd_random.seed = level.id
	wander(_random.randi() if level.endless else level.id * 31 + level.traffic)
	_draw = draw if draw.is_valid() else _random.randf


## Puts the hawkers in the queue. The same number brings the same walk, whatever the traffic does.
func wander(number: int) -> void:
	hawkers = [HawkerWalk.new(-1.0, _level.hawkers > 0, _level.distance, number), HawkerWalk.new(1.0, _level.hawkers > 1, _level.distance, number + 7919)]


## Moves only the hawkers, for the time before the round starts.
func stroll(dt: float) -> void:
	for i in 2:
		hawkers[i].tick(dt, not hawkers[1 - i].in_front)


## After the round the convoy goes its way. Nothing counts any more.
func drive_on(dt: float) -> void:
	if not finished:
		return
	for i in range(movers.size() - 1, -1, -1):
		var m := movers[i]
		m.speed = m.direction * convoy_speed()
		m.x += m.speed * dt
		if m.x * m.direction > edge() + m.half_length:
			movers.remove_at(i)


func can_charge() -> bool:
	return not finished and not _over and not charging and not flying and _reload <= 0.0 and shoes_left > 0


## Rises to 1 and falls back to 0 for as long as the button is held.
func power() -> float:
	if not charging:
		return 0.0
	var phase := fmod(_charge_time / (_level.charge_seconds * shoe.charge_factor), 2.0)
	return phase if phase <= 1.0 else 2.0 - phase


## Power of the throw that is being aimed or is in the air, or -1.
func aim_power() -> float:
	return power() if charging else _shoe_power if flying else -1.0


## Half the street length that is simulated. Wider than the view at any row.
func edge() -> float:
	return 10.0 + _level.distance * 0.75


func begin_charge() -> bool:
	if not can_charge():
		return false
	charging = true
	_charge_time = 0.0
	return true


func cancel_charge() -> void:
	charging = false


func release() -> bool:
	if not charging:
		return false
	var hit := will_hit()
	_shoe_power = power()
	charging = false
	flying = true
	_flight = 0.0
	shoes_left -= 1
	if _level.endless:
		last_throw = shoes_left == 0 and not hit  # a hit brings a new shoe
	else:
		last_throw = shoes_left == 0 or (hit and hits + 1 >= _level.required_hits)
	shoe_y = ThrowPhysics.HAND_HEIGHT
	shoe_z = 0.0
	return true


## True when the horn would start a shower of shoes: people are furious, and the official is in view
## with enough street ahead to be hit by all of it.
func crowd_ready() -> bool:
	var target := _target()
	if anger < 1.0 or finished or target == null:
		return false
	var travelled := target.x * target.direction
	return travelled > -_level.distance * 0.22 and travelled < 1.0


## People are furious, but wait for the player to hit first.
func waits_for_a_hit() -> bool:
	return not _joined and anger >= ANGER_WITHOUT_HIT and anger < 1.0


## True while the crowd is throwing or its shoes are in the air.
func crowd_active() -> bool:
	return _crowd_left > 0 or not crowd_shoes.is_empty()


## Sounds the horn. Works while charging too, so both thumbs have a job.
func horn() -> bool:
	if finished or _over:
		return false
	if crowd_ready():
		anger = 0.0
		_joined = false
		crowds_started += 1
		_crowd_left = CROWD_SHOES
		_crowd_wait = 0.0
		_crowd_counted = false
		crowd_started.emit()
	elif _honk_wait <= 0.0:
		_add_anger(ANGER_PER_HONK)
		_honk_wait = HONK_SECONDS
	if horn_calm <= 0.0:
		horn_time = HORN_SECONDS
		horn_calm = HORN_SECONDS + HORN_CALM_SECONDS
	return true


func tick(dt: float) -> void:
	if finished or dt <= 0.0:
		return
	_accumulator += dt
	while _accumulator >= STEP and not finished:
		_accumulator -= STEP
		_advance()


## Where a throw of this power ends if the official's car is in front at that moment. Uses the same
## steps and the same shapes as the real flight, so the drawn line cannot promise something else.
func aim(throw_power: float) -> AimPoint:
	var end := AimPoint.new()
	while true:
		end.time += STEP
		var p := ThrowPhysics.position(throw_power, end.time)
		end.y = p.y
		end.z = p.x
		var dz := absf(p.x - _level.distance)
		end.through_roof = _through_roof(0.0, dz, p.y - car_height)
		end.on_target = end.through_roof or (dz < CAR_HALF_WIDTH + shoe.radius and p.y < car_height + shoe.radius)
		if end.on_target or p.y <= 0.05:
			break
	return end


## Whether letting go right now hits the official's car. Plays the flight ahead with the same steps
## and shapes as the real one, so the green line can be trusted.
func will_hit() -> bool:
	if not charging or _target() == null:
		return false
	var throw_power := power()
	var clock := _clock
	var pace := _pace
	var honk := horn_time
	var crowd := _crowd_steps()
	# The first shoe of the crowd is a hit, and in Tanpa Henti every hit makes the convoy faster.
	var counts := _first_crowd_hit()
	var time := 0.0
	var places := PackedFloat32Array()
	for m in movers:
		places.append(m.x)
	# Whoever is still in the aisle does not get into the line while a shoe flies.
	var near: Array[HawkerWalk] = []
	for hawker in hawkers:
		if hawker.in_front:
			near.append(hawker.copy())
	while true:
		clock += STEP
		time += STEP
		honk = maxf(0.0, honk - STEP)
		pace = _next_pace(pace, honk, crowd > 0)
		crowd -= 1
		counts -= 1
		var step := pace * _speed_at(clock, hits + (1 if counts < 0 else 0)) * STEP
		var p := ThrowPhysics.position(throw_power, time)
		for hawker in near:
			hawker.tick(STEP, true)
			if hawker.touched_by(p.y, p.x - _level.distance + hawker.place.y, shoe.radius):
				return false
		for i in movers.size():
			var m := movers[i]
			places[i] += m.direction * step
			if m.kind == MoverKind.ESCORT:
				places[i] += m.weave(clock) - m.weave(clock - STEP)
			if p.x < _level.distance - NEAR_LANE:
				continue
			if _umbrella_catches(m, places[i], _umbrella_up(m, clock, hits + (1 if counts < 0 else 0)), p.y, p.x):
				return false
			var outcome := _touched(m, places[i], p.y, p.x)
			if outcome >= 0:
				return outcome == Outcome.HIT or outcome == Outcome.BULLSEYE
		if p.y <= 0.05:
			break
	return false


## True while the last throw is in the air and for a moment after it landed.
func showing_last_throw() -> bool:
	return last_throw and (flying or _over) and not finished


func _advance() -> void:
	_clock += STEP
	if charging:
		_charge_time += STEP
	if _reload > 0.0:
		_reload -= STEP
	_honk_wait = maxf(0.0, _honk_wait - STEP)
	_move_traffic()
	_move_crowd()
	stroll(STEP)
	if flying:
		_move_shoe()
	if _over:
		_outro -= STEP
		finished = _outro <= 0.0
	if finished or _over or flying:
		return
	if crowd_active():
		last_throw = false
		return
	if _level.endless:
		if shoes_left == 0:
			_end()
		return
	# With people this angry the horn is still a chance when the shoes are gone.
	if hits >= _level.required_hits or (shoes_left == 0 and anger < 1.0) or (passes_started >= _level.passes and movers.is_empty()):
		_end()
	else:
		last_throw = false


func _move_traffic() -> void:
	horn_time = maxf(0.0, horn_time - STEP)
	horn_calm = maxf(0.0, horn_calm - STEP)
	_pace = _next_pace(_pace, horn_time, crowd_active())
	var speed := _pace * _speed_at(_clock, hits)
	for i in range(movers.size() - 1, -1, -1):
		var m := movers[i]
		var before := m.x
		if m.kind == MoverKind.ESCORT:
			m.x += m.weave(_clock) - m.weave(_clock - STEP)
		m.x += m.direction * speed * STEP
		m.speed = (m.x - before) / STEP
		if m.ducking > 0.0:
			m.ducking -= STEP
		if m.kind == MoverKind.TARGET:
			m.umbrella_open = _umbrella_up(m, _clock, hits)
		if m.x * m.direction <= edge() + m.half_length:
			continue
		movers.remove_at(i)
		if m.kind == MoverKind.TARGET and not _was_hit.erase(m.id):
			combo = 0
			_add_anger(ANGER_PER_ESCAPE)
			if _level.endless:
				shoes_left = maxi(0, shoes_left - 1)
			target_escaped.emit()
	if not movers.is_empty() or (passes_started >= _level.passes and not _level.endless):
		return
	_pass_gap -= STEP
	if _pass_gap <= 0.0:
		_start_pass()


func _next_pace(pace: float, honk: float, crowd: bool) -> float:
	return move_toward(pace, CROWD_SPEED if crowd else HORN_SPEED if honk > 0.0 else 1.0, BRAKE_PER_SECOND * STEP)


func _speed_at(clock: float, hit_count: int) -> float:
	return convoy_speed(hit_count) * (1.0 + _level.speed_change * sin(clock * 1.9))


func _umbrella_up(m: Mover, clock: float, hit_count: int) -> bool:
	var share := 0.2 if _level.endless and hit_count >= ENDLESS_UMBRELLA_FROM else _level.umbrella_share
	return m.kind == MoverKind.TARGET and share > 0.0 and not m.umbrella_lost and fmod(clock * 0.55, 1.0) < share


## Average speed of the convoy in metres per second after this many hits.
func convoy_speed(hit_count := hits) -> float:
	return _level.speed * (minf(1.0 + ENDLESS_FASTER * hit_count, ENDLESS_FASTEST) if _level.endless else 1.0)


func _start_pass() -> void:
	var convoy := mini(2, hits / ENDLESS_CONVOY_EVERY) if _level.endless else _level.convoy
	var escorts := mini(2, hits / ENDLESS_ESCORT_EVERY) if _level.endless else _level.escorts
	passes_started += 1
	_pass_gap = 1.1
	var direction := -1 if _level.both_directions and _draw.call() < 0.5 else 1
	# Only the official and his escort: the police keep everybody else waiting.
	var slots := 1 + convoy
	var target_slot := int(_draw.call() * slots)
	for i in slots:
		var x := -direction * (edge() + i * CAR_SPACING)
		if i != target_slot:
			_add(MoverKind.CONVOY, direction, x, _level.distance, CAR_HALF_LENGTH, CAR_HALF_WIDTH, ESCORT_CAR_HEIGHT)
			continue
		var target := _add(MoverKind.TARGET, direction, x, _level.distance, CAR_HALF_LENGTH, CAR_HALF_WIDTH, car_height)
		var first_phase := 0.0
		for e in escorts:
			var m := _add(MoverKind.ESCORT, direction, target.x, target.z - RIDER_GAP, RIDER_HALF_LENGTH, RIDER_HALF_WIDTH, RIDER_HEIGHT)
			var drawn: float = _draw.call() * 6.28
			# Two outriders are half a sway apart, so they never ride as one wall for long.
			m.phase = drawn if e == 0 else first_phase + 3.14
			first_phase = m.phase
			m.x += m.weave(_clock)


func _add(kind: MoverKind, direction: int, x: float, z: float, half_length: float, half_width: float, height: float) -> Mover:
	var m := Mover.new()
	_next_id += 1
	m.id = _next_id
	m.kind = kind
	m.direction = direction
	m.x = x
	m.z = z
	m.half_length = half_length
	m.half_width = half_width
	m.height = height
	movers.append(m)
	return m


func _move_shoe() -> void:
	_flight += STEP
	var p := ThrowPhysics.position(_shoe_power, _flight)
	shoe_y = p.y
	shoe_z = p.x
	for hawker in hawkers:
		if hawker.touched_by(shoe_y, shoe_z - _level.distance + hawker.place.y, shoe.radius):
			hawker.be_hit()
			_resolve(Outcome.HAWKER, null)
			return
	for m in movers:
		if _umbrella_catches(m, m.x, m.umbrella_open, shoe_y, shoe_z):
			m.umbrella_open = false
			m.umbrella_lost = true
			umbrellas += 1
			_resolve(Outcome.BLOCKED, m)
			return
		var outcome := _touched(m, m.x, shoe_y, shoe_z)
		if outcome >= 0:
			_resolve(outcome as Outcome, m)
			return
	if shoe_y <= 0.05:
		_resolve(_diagnose(shoe_z), null)


func _umbrella_catches(m: Mover, x: float, open: bool, y: float, z: float) -> bool:
	return open and not shoe.pierces_umbrella and absf(x) < 1.05 and absf(z - (m.z - 0.75)) < 0.35 and y > m.height - 0.27 and y < m.height + 1.18


## What a shoe at this height and distance does to a vehicle at x, or -1 when it does not touch it.
func _touched(m: Mover, x: float, y: float, z: float) -> int:
	var dz := absf(z - m.z)
	var dx := absf(x)
	if m.kind == MoverKind.TARGET and _through_roof(dx, dz, y - m.height):
		# While he ducks the shoe drops into the car without touching him.
		return Outcome.HIT if m.ducking > 0.0 else Outcome.BULLSEYE
	if dx < m.half_length + shoe.radius and dz < m.half_width + shoe.radius and y < _height_of(m, x) + shoe.radius:
		return [Outcome.HIT, Outcome.ESCORT_CAR, Outcome.GUARDED][m.kind]
	return -1


## Height of the bodywork of a vehicle whose middle is at x, where the shoe passes.
func _height_of(m: Mover, x: float) -> float:
	return minf(m.height, height_at(m.kind, -x * m.direction)) if bonnets.has(m.kind) else m.height


## Height of a vehicle this many metres ahead of its middle.
static func height_at(kind: MoverKind, ahead: float) -> float:
	if BONNETS.has(kind) and ahead > BONNETS[kind].x:
		return BONNETS[kind].y
	return [CAR_HEIGHT, ESCORT_CAR_HEIGHT, RIDER_HEIGHT][kind]


## Where a shoe touches the bodywork: height, and metres behind the middle of the lane. The rules forgive a few
## centimetres, but the picture must not show a hit in thin air.
static func contact(kind: MoverKind, ahead: float, y: float, behind: float) -> Vector2:
	return Vector2(clampf(y, 0.35, height_at(kind, ahead) - 0.05), minf(behind, 0.4))


## Seconds that have passed since the last step, for a picture that moves on in every frame.
func since_step() -> float:
	return _accumulator


## Seconds that the shoe is in the air.
func flight_time() -> float:
	return _flight + _accumulator


## Height and distance of the flying shoe at this very moment.
func shoe_now() -> Vector2:
	return ThrowPhysics.position(_shoe_power, _flight + _accumulator)


static func _through_roof(dx: float, dz: float, above: float) -> bool:
	return dx < ROOF_HALF_LENGTH and dz < 0.6 and above > 0.0 and above < ROOF_RISE


## Tells the player what to change after a miss.
func _diagnose(landing: float) -> Outcome:
	if landing < _level.distance - 1.0:
		return Outcome.TOO_SHORT
	# The shoe lands a little behind the car when it flies over the lane at body height.
	var ideal := ThrowPhysics.power_for(_level.distance, car_height + 0.2)
	if ideal >= 0.0 and _shoe_power > ideal + 0.03:
		return Outcome.TOO_FAR
	for m in movers:
		if m.kind == MoverKind.TARGET:
			return Outcome.TOO_EARLY if m.x * m.direction < 0.0 else Outcome.TOO_LATE
	return Outcome.TOO_LATE


func _resolve(outcome: Outcome, mover: Mover) -> void:
	flying = false
	_reload = RELOAD_SECONDS
	var result := Result.new()
	result.outcome = outcome
	if result.success():
		_joined = true
		_count_hit(mover)
		combo += 1
		best_combo = maxi(best_combo, combo)
		var base := BULLSEYE_SCORE * shoe.bullseye_factor if outcome == Outcome.BULLSEYE else HIT_SCORE
		result.points = base + shoe.hit_bonus + (combo - 1) * COMBO_BONUS
	else:
		combo = 0
		if outcome == Outcome.HAWKER:
			result.points = -mini(score, HAWKER_COST)
	score += result.points
	result.combo = combo
	result.y = shoe_y
	result.z = shoe_z
	result.velocity = ThrowPhysics.velocity(_shoe_power, _flight)
	resolved.emit(result)
	if hits >= _level.required_hits and not crowd_active() and not _level.endless:
		_end()


func _count_hit(mover: Mover) -> void:
	hits += 1
	if _level.endless:
		shoes_left = mini(ENDLESS_SHOES, shoes_left + 1)
	mover.ducking = DUCK_SECONDS
	_was_hit[mover.id] = true
	_add_anger(ANGER_PER_HIT)


func _add_anger(amount: float) -> void:
	if anger >= 1.0:
		return
	anger = minf(anger + amount, 1.0 if _joined else ANGER_WITHOUT_HIT)
	# Ten times 0.1 is a hair less than 1, and then the full bar would not work.
	if anger > 0.9999:
		anger = 1.0


func _target() -> Mover:
	for m in movers:
		if m.kind == MoverKind.TARGET:
			return m
	return null


## Steps until the last shoe of the crowd has landed.
func _crowd_steps() -> int:
	if _crowd_left > 0:
		return _steps(_crowd_wait) + (_crowd_left - 1) * _steps(CROWD_INTERVAL) + _steps(CROWD_FLIGHT)
	return 0 if crowd_shoes.is_empty() else _steps(CROWD_FLIGHT - crowd_shoes[-1].age)


## Steps until the crowd scores its one hit, or more than any flight takes when that is not to come.
func _first_crowd_hit() -> int:
	if _crowd_counted or not crowd_active():
		return 1 << 20
	return _steps(_crowd_wait) + _steps(CROWD_FLIGHT) if crowd_shoes.is_empty() else _steps(CROWD_FLIGHT - crowd_shoes[0].age)


static func _steps(seconds: float) -> int:
	return maxi(1, ceili(seconds / STEP - 0.001))


func _move_crowd() -> void:
	if _crowd_left > 0:
		_crowd_wait -= STEP
		if _crowd_wait <= 0.0:
			_crowd_wait = CROWD_INTERVAL
			_crowd_left -= 1
			var thrown := CrowdShoe.new()
			thrown.kind = _crowd_random.randi_range(0, ShoeType.all.size() - 1) as ShoeType.Kind
			var side := 1.0 if _crowd_left % 2 == 0 else -1.0
			thrown.start = Vector2(side * _crowd_random.randf_range(1.5, 6.0), _crowd_random.randf_range(0.0, _level.distance * 0.5))
			crowd_shoes.append(thrown)
	for i in range(crowd_shoes.size() - 1, -1, -1):
		crowd_shoes[i].age += STEP
		if crowd_shoes[i].age < CROWD_FLIGHT:
			continue
		crowd_shoes.remove_at(i)
		var target := _target()
		if target == null:
			continue
		score += CROWD_SCORE
		target.ducking = DUCK_SECONDS
		if not _crowd_counted:
			# The whole shower is one hit for the goal, or the crowd would play the level alone.
			_crowd_counted = true
			_count_hit(target)
		crowd_scored.emit()


func _end() -> void:
	if hits >= _level.required_hits:
		score += shoes_left * SPARE_SHOE_BONUS
	charging = false
	_over = last_throw
	_outro = OUTRO_SECONDS
	finished = not _over
