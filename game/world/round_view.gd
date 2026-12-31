class_name RoundView
extends Node3D
## Shows a ThrowRound in the street, seen from the motorbike in the queue. The round decides
## everything, this class only draws it. The player looks along -Z, and the target's lane is at z = 0.

const EYE_HEIGHT := 1.7
const LOOK_HEIGHT := 1.5
const CAMERA_SECONDS := 0.28
const NEAR_DISTANCE := 12.0
const FAR_DISTANCE := 30.0
const NEAR_LENS := 58.0
const FAR_LENS := 44.0
## Metres right of the eye where the thrower's hand is, seen from outside.
const HAND_OFFSET := 0.26
## The shoe leaves the hand low and to the right, but the round throws from the eye. The drawing
## joins the round's flight after this share of the way, long before anything can be hit.
const JOINS := 0.8
## It swings wide on the way, up to a seventh of this many metres, so the line is an open arch.
const CURL := 2.3
## The shoe is drawn larger as it flies away, or it would be a dot at the lane.
const FLIGHT_GROWTH := 1.9
## Metres that the crowd's shoes rise above a straight line.
const CROWD_ARC := 3.2
const OUTSIDE_SHOE := 1.5
## Small lateral twists from the grip, in ShoeType order.
const TWIST := [0.05, 0.24, 0.025, -0.08, 0.09, -0.18]
const SOFT := Vector3(0.0, 0.35, 0.94)
## What has no hard model of its own.
const SOFT_STUFF: Dictionary[ThrowRound.Outcome, Knock.Stuff] = {
	ThrowRound.Outcome.BULLSEYE: Knock.Stuff.HEAD, ThrowRound.Outcome.GUARDED: Knock.Stuff.HELMET,
	ThrowRound.Outcome.BLOCKED: Knock.Stuff.CLOTH, ThrowRound.Outcome.HAWKER: Knock.Stuff.GOODS}
## From this strength on a knock makes people look.
const LOUD := 0.25
const SMEAR_FRAME := 1.0 / 60.0
## First-person release is visual only. The round still uses the input timestamp.
const GRIP_TIME := 0.115
const RELEASE := Vector3(-0.104, 0.147, -0.068)
const FOLLOW := Vector3(-0.195, 0.185, -0.122)
const ARM_BACK := -2.6
const ARM_FORWARD := -0.9
const SWING_SECONDS := 0.55
const PATH_POINTS := 64
## More of the points near the hand, where the flight crosses the screen fastest.
const PATH_BEND := 1.6

## Metres between the camera and the target's lane.
var distance := NEAR_DISTANCE
var target_distance := NEAR_DISTANCE
## Whether the lights of the escort flash.
var strobe := true
## Letting go now hits: the line is green.
var on_target := false
## Watches the throw from beside the thrower instead of through their eyes.
var outside := false
## The camera work of the last throw, while outside is true.
var film: ThrowFilm
## Blur of lens and movement in the film. Off for slow phones.
var lens_effects := true
var loose := LooseShoes.new()
## Everything that is seen and heard because of physics.
var reactor := Reactor.new()
## 0 when the official is out of sight, 1 when the car is right in front.
var convoy_nearness := 0.0

var _vehicles: Dictionary[int, Vehicle] = {}
var _crowd: Dictionary[ThrowRound.CrowdShoe, Node3D] = {}
var _held: Array[Node3D] = []
var _held_rest: Array[Vector3] = []
var _flying: Array[Node3D] = []
var _holding := 0
var _target_x := 0.0
var _speed := 0.0
var _clock := 0.0
var _shake := 0.0
## How much of the way the shoe has flown.
var _flight := 0.0
var _thrown_for := 0.0
var _hawkers := Hawkers.new()
## The people of the street.
var audience := Audience.new()
var _aimed := false
var _seen_before := Projection.IDENTITY

@onready var camera: StreetCamera = $Camera
@onready var _cockpit: Node3D = $Cockpit
@onready var thrower: Node3D = $Thrower
@onready var _thrower_arm: Node3D = $Thrower.find_child("ThrowArm")
@onready var _arm: Node3D = $Cockpit.find_child("ThrowArm")
@onready var _smear: MeshInstance3D = $Smear
@onready var _impact: CPUParticles3D = $Impact


func _ready() -> void:
	add_child(_hawkers)
	add_child(audience)
	audience.hawkers = _hawkers
	add_child(loose)
	add_child(reactor)
	var smokers: Array[CPUParticles3D] = []
	smokers.assign(find_children("Exhaust*", "CPUParticles3D"))
	reactor.setup(_impact, smokers)
	loose.knocked.connect(reactor.knock)
	audience.voices = reactor.voices
	reactor.reacted.connect(func(knock: Knock) -> void:
		if knock.strength() > LOUD:
			audience.happen(Happening.Kind.THUD, knock.place))
	for kind: ThrowRound.MoverKind in Vehicle.HARD_PARTS:
		Vehicle.shape(kind)  # takes a moment, so not during the first throw
	for shoe in ShoeType.all:
		var held: Node3D = _cockpit.find_child("Held_" + shoe.model)
		_held.append(held)
		_held_rest.append(held.position)
		var flying := _shoe_model(shoe)
		LooseShoes.shape(shoe, flying)  # takes a moment, so not during the first throw
		flying.hide()
		_flying.append(flying)
	_place()


## Converts the round's aiming frame to a position in the street.
func to_world(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, distance - z)


func set_distance(metres: float, instant: bool) -> void:
	target_distance = metres
	if instant:
		distance = metres
		_speed = 0.0
		_place()


## Removes all vehicles, for a new attempt.
func clear_round() -> void:
	for id in _vehicles:
		_vehicles[id].queue_free()
	_vehicles.clear()
	for shoe in _flying:
		shoe.hide()
	for thrown in _crowd:
		_crowd[thrown].queue_free()
	_crowd.clear()
	loose.clear()
	reactor.forget()
	audience.settle()
	film = null
	convoy_nearness = 0.0


func vehicles() -> Array[Vehicle]:
	return _vehicles.values()


func vehicle_count() -> int:
	return _vehicles.size()


## Shoes of other people in the air.
func crowd_count() -> int:
	return _crowd.size()


func tick(dt: float, reduced_motion: bool) -> void:
	_clock += dt
	if reduced_motion:
		_shake = 0.0
		_speed = 0.0
		distance = target_distance
	else:
		_shake = move_toward(_shake, 0.0, dt * 2.5)
		_ride(dt)
	_place()
	camera.position += Vector3(sin(_clock * 71.0), sin(_clock * 53.0), 0.0) * 0.05 * _shake
	_cockpit.visible = not outside
	thrower.visible = outside
	if outside:
		_film(dt)
		return
	if film != null:
		film = null
		camera.attributes = null
		_smear.hide()
	_flight = 0.0
	_thrown_for = 0.0
	if not reduced_motion:
		_cockpit.position.y += sin(_clock * 38.0) * 0.0012  # the engine idles
		# Aiming steadies the head. Reset by _place every frame, including reduced motion.
		var steady := 0.22 if _aimed else 1.0
		camera.position += Vector3(0.0011 * sin(_clock * 1.27), 0.002 * sin(_clock * 1.61), 0.0) * steady


## dt is time in the street, which runs at this pace compared with a clock.
func draw(round: ThrowRound, level: LevelDefinition, dt: float, reduced_motion: bool, pace := 1.0) -> void:
	_draw_vehicles(round, level, dt, reduced_motion)
	_draw_hand(round, reduced_motion)
	_draw_crowd(round, dt)
	loose.tick(dt, vehicles())
	var speed := ThrowPhysics.velocity(round.aim_power(), round.flight_time()).length() if round.flying else 0.0
	reactor.calm = reduced_motion
	reactor.pace = pace
	reactor.follow(dt, vehicles(), loose, flying_shoe() if round.flying else null, speed, round.anger)
	_hawkers.follow(round.hawkers, reduced_motion, pace, audience.sight())
	var car := Vector3(_target_x, 1.5, 0.0) if convoy_nearness > 0.0 else Vector3.INF
	audience.traffic.follow(round, level, dt)
	audience.hear_brakes(vehicles())
	audience.dodge(loose.bodies())
	if round.charging and not _aimed:
		audience.happen(Happening.Kind.AIM, to_world(0.0, EYE_HEIGHT, 0.0))
	_aimed = round.charging
	audience.follow(dt, camera, car, flying_shoe().global_position if round.flying else Vector3.INF, round.anger, reduced_motion)
	for i in _flying.size():
		_flying[i].visible = round.flying and i == round.shoe.kind
	if round.flying:
		var shoe := _flying[round.shoe.kind]
		var at := round.shoe_now()
		if not outside and not reduced_motion:
			var age := round.flight_time()
			# Let the shoe leave the palm, then catch up along the actual aiming arc.
			var delay := GRIP_TIME * (1.0 - smoothstep(GRIP_TIME, 0.36, age))
			at = ThrowPhysics.position(round.aim_power(), maxf(0.0, age - delay))
			shoe.visible = age >= GRIP_TIME
		shoe.position = _drawn(at.x, at.y)
		_flight = round.shoe_z / distance
		shoe.scale = Vector3.ONE * OUTSIDE_SHOE if outside else Vector3.ONE * lerpf(1.0, FLIGHT_GROWTH, clampf(2.0 * round.shoe_z / distance, 0.0, 1.0))
		var spin := release_spin(round.shoe, ThrowPhysics.speed(round.aim_power()))
		shoe.quaternion = Quaternion(spin.normalized(), spin.length() * round.flight_time())


## The whole flight from the hand to the point where it ends, or nothing when no throw is planned.
## It stays while the shoe is in the air.
func show_aim(round: ThrowRound, line: AimLine) -> void:
	var power := round.aim_power()
	if power < 0.0:
		line.clear()
		return
	var end := round.aim(power)
	if round.charging:
		on_target = round.will_hit()
	var path := PackedVector3Array()
	for i in PATH_POINTS:
		var p := ThrowPhysics.position(power, end.time * pow(i / (PATH_POINTS - 1.0), PATH_BEND))
		path.append(_drawn(p.x, p.y))
	line.show_path(camera, path, Vector3.UP if end.on_target else Vector3.FORWARD, on_target, _clock)


## The shoe in our own hand, before the arm pulls back.
func hand() -> Vector3:
	return _cockpit.global_transform * (_held_rest[_holding] + _release_offset)


func flying_shoe() -> Node3D:
	return _flying[_holding]


func show_result(result: ThrowRound.Result, reduced_motion: bool) -> void:
	_let_go(result)
	if result.success():
		audience.struck()
		_shake = 0.0 if reduced_motion else 1.0


## Visual launch model. Same release speed and mass give the same pose at any frame rate.
static func release_spin(type: ShoeType, speed: float) -> Vector3:
	var mass := ShoeTumble.STUFF[type.kind].x
	# The elevated heel puts more mass away from the rotation axis.
	var inertia_factor := 1.5 if type.kind == ShoeType.Kind.HEEL else 1.0
	var rate := clampf(0.72 * speed * sqrt(0.35 / (mass * inertia_factor)), 4.0, 21.0)
	var twist: float = TWIST[type.kind]
	return Vector3(-1.0, twist * 0.5, twist).normalized() * rate


## From here on the shoe obeys mechanics instead of the rules.
func _let_go(result: ThrowRound.Result) -> void:
	var type := ShoeType.all[_holding]
	var flown := flying_shoe()
	var model := _shoe_model(type)
	# Resolve at the fixed collision time, even if a frame skipped the last part of the arc.
	var spin := release_spin(type, result.velocity.x / ThrowPhysics.COS)
	var seconds := result.z / maxf(result.velocity.x, 0.001)
	model.quaternion = Quaternion(spin.normalized(), spin.length() * seconds)
	model.scale = flown.scale
	var place := to_world(0.0, result.y, result.z)
	var soft := SOFT.normalized() if SOFT_STUFF.has(result.outcome) else Vector3.ZERO
	match result.outcome:
		ThrowRound.Outcome.HIT: place = _contact(ThrowRound.MoverKind.TARGET, result)
		ThrowRound.Outcome.ESCORT_CAR: place = _contact(ThrowRound.MoverKind.CONVOY, result)
	loose.add(type, model, _drawn(result.z, result.y), place, Vector3(0.0, result.velocity.y, -result.velocity.x), spin, soft, SOFT_STUFF.get(result.outcome, Knock.Stuff.CLOTH))


## Where the shoe really touches the bodywork that the rules say it hit.
func _contact(kind: ThrowRound.MoverKind, result: ThrowRound.Result) -> Vector3:
	var ahead := 0.0
	var nearest := INF
	for vehicle in vehicles():
		if vehicle.kind == kind and absf(vehicle.position.x) < nearest:
			nearest = absf(vehicle.position.x)
			ahead = -vehicle.position.x * vehicle.direction
	var spot := ThrowRound.contact(kind, ahead, result.y, result.z - distance)
	return Vector3(0.0, spot.x, -spot.y)


## The camera of the last throw. The picture stays with the shoe until it lies on the road.
func _film(dt: float) -> void:
	var first := film == null
	if first:
		film = ThrowFilm.new(-1.0 if _target_side() < 0 else 1.0)
	_thrown_for += dt * film.pace()
	thrower.position = Vector3(0.0, 0.0, distance)
	_thrower_arm.rotation.x = lerpf(ARM_BACK, ARM_FORWARD, smoothstep(0.0, SWING_SECONDS * 0.4, _thrown_for))
	var flying := flying_shoe().visible
	var shoe := flying_shoe() if flying or loose.latest() == null else loose.latest()
	var shot := film.shot
	film.tick(dt, _flight, flying, shoe.position, thrower.position)
	camera.lens = film.lens
	camera.look_at_from_position(film.place + Vector3(sin(_clock * 71.0), sin(_clock * 53.0), 0.0) * 0.02 * _shake, film.look)
	camera.attributes = film.lens_blur if lens_effects else null
	var seen := camera.get_camera_projection() * Projection(camera.global_transform.affine_inverse())
	_smear.visible = lens_effects and dt > 0.0 and not first and shot == film.shot
	if _smear.visible:
		var material: ShaderMaterial = _smear.mesh.surface_get_material(0)
		material.set_shader_parameter(&"now", seen)
		material.set_shader_parameter(&"before", _seen_before)
		# The film runs slower than life, but its blur is that of a fast camera.
		material.set_shader_parameter(&"strength", film.smear() * SMEAR_FRAME / dt * 1.4)
	_seen_before = seen


## The side the official's car comes from: the camera looks at its face.
func _target_side() -> int:
	for vehicle in vehicles():
		if vehicle.kind == ThrowRound.MoverKind.TARGET:
			return vehicle.direction
	return 1


## Where the shoe is drawn when the round has it at this distance and height.
func _drawn(z: float, y: float) -> Vector3:
	var from := Vector3(HAND_OFFSET, 0.0, 0.0) if outside else hand() - to_world(0.0, ThrowPhysics.HAND_HEIGHT, 0.0)
	var share := clampf(z / (distance * JOINS), 0.0, 1.0)
	return to_world(0.0, y, z) + (from + Vector3.RIGHT * CURL * share) * pow(1.0 - share, 2.0)


## Critically damped spring, exact for any frame time.
func _ride(dt: float) -> void:
	var offset := distance - target_distance
	var rate := 1.0 / CAMERA_SECONDS
	var push := _speed + rate * offset
	var fade := exp(-rate * dt)
	distance = target_distance + (offset + push * dt) * fade
	_speed = (_speed - rate * push * dt) * fade


func _place() -> void:
	# Looks slightly down when close, so the handlebar and the lane both stay in view.
	camera.look_at_from_position(Vector3(0.0, EYE_HEIGHT, distance), Vector3(0.0, LOOK_HEIGHT, 0.0))
	camera.lens = lerpf(NEAR_LENS, FAR_LENS, clampf(inverse_lerp(NEAR_DISTANCE, FAR_DISTANCE, distance), 0.0, 1.0))
	# The lens narrows with distance; scaling the cockpit keeps it the same size on screen.
	var zoom := tan(deg_to_rad(camera.lens) / 2.0) / tan(deg_to_rad(NEAR_LENS) / 2.0)
	_cockpit.position = camera.position
	_cockpit.scale = Vector3(zoom, zoom, 1.0)


var _release_offset := Vector3.ZERO


## Pivot the forearm about the grip, keeping the cuff outside the right edge.
func _draw_hand(round: ThrowRound, reduced_motion: bool) -> void:
	var charge := round.aim_power() if round.flying else round.power()
	var wind := smoothstep(0.0, 0.65, charge)
	var pull := Vector3(-0.054, 0.087, 0.082) * wind
	var turn := 0.0
	var holding := not round.flying
	_release_offset = Vector3.ZERO if reduced_motion else RELEASE
	if reduced_motion:
		pull = Vector3.ZERO
	elif round.flying:
		var age := round.flight_time()
		holding = not outside and age < GRIP_TIME
		var drive := smoothstep(0.0, GRIP_TIME, age)
		var sweep := smoothstep(GRIP_TIME, 0.255, age)
		var recover := smoothstep(0.29, 0.68, age)
		pull = pull.lerp(RELEASE, drive).lerp(FOLLOW, sweep)
		pull.y += 0.026 * sin(PI * sweep)
		pull *= 1.0 - recover
		turn = (0.21 * drive + 0.24 * sweep) * (1.0 - recover)
	else:
		pull.y += 0.0025 * sin(_clock * 1.61 - 0.32) * (1.0 - charge)
	_holding = round.shoe.kind
	var pivot := _held_rest[_holding]
	_arm.rotation.y = turn
	_arm.scale.x = 1.0 + 0.45 * turn
	_arm.position = pivot + pull - _arm.basis * pivot
	for i in _held.size():
		_held[i].visible = i == round.shoe.kind and holding and (round.flying or round.shoes_left > 0)
		_held[i].position = _held_rest[i] + pull


## They fly from the queue to wherever the official is by then.
func _draw_crowd(round: ThrowRound, dt: float) -> void:
	for thrown: ThrowRound.CrowdShoe in _crowd.keys():
		if thrown not in round.crowd_shoes:
			_land_crowd(thrown)
	for thrown in round.crowd_shoes:
		if not _crowd.has(thrown):
			_crowd[thrown] = _shoe_model(ShoeType.all[thrown.kind])
		var share := thrown.age / ThrowRound.CROWD_FLIGHT
		var from := to_world(thrown.start.x, 1.6, thrown.start.y)
		var place := from.lerp(to_world(_target_x, 1.3, distance), share)
		_crowd[thrown].position = place + Vector3.UP * CROWD_ARC * 4.0 * share * (1.0 - share)
		_crowd[thrown].scale = Vector3.ONE * lerpf(1.0, FLIGHT_GROWTH, share)
		_crowd[thrown].rotation += Vector3(-1.7, 0.6, 0.0) * TAU * dt


## It reaches the side of the car that faces the queue, and then falls like any other shoe.
func _land_crowd(thrown: ThrowRound.CrowdShoe) -> void:
	var model := _crowd[thrown]
	_crowd.erase(thrown)
	var from := to_world(thrown.start.x, 1.6, thrown.start.y)
	var velocity := (Vector3(_target_x, 1.3, 0.0) - from) / ThrowRound.CROWD_FLIGHT + Vector3.DOWN * 4.0
	loose.add(ShoeType.all[thrown.kind], model, model.position, Vector3(model.position.x, 1.35, 1.25), velocity, Vector3(-1.7, 0.6, 0.0) * TAU)


func _shoe_model(type: ShoeType) -> Node3D:
	var model: Node3D = load("res://models/Shoe_%s.glb" % type.model).instantiate()
	add_child(model)
	return model


func _draw_vehicles(round: ThrowRound, level: LevelDefinition, dt: float, reduced_motion: bool) -> void:
	convoy_nearness = 0.0
	var present: Dictionary[int, bool] = {}
	for mover in round.movers:
		present[mover.id] = true
		if not _vehicles.has(mover.id):
			# The first levels have just the one car.
			_vehicles[mover.id] = Vehicle.new(mover, level.convoy + level.escorts > 0)
			add_child(_vehicles[mover.id])
		_vehicles[mover.id].springs.strength = reactor.detail.intensity
		_vehicles[mover.id].follow(mover, to_world(mover.x + mover.speed * round.since_step(), 0.0, mover.z), _clock, dt, reduced_motion, strobe)
		if mover.kind == ThrowRound.MoverKind.TARGET:
			_target_x = mover.x
			convoy_nearness = 1.0 - clampf(absf(mover.x) / round.edge(), 0.0, 1.0)
	for id: int in _vehicles.keys():
		if not present.has(id):
			_vehicles[id].queue_free()
			_vehicles.erase(id)
