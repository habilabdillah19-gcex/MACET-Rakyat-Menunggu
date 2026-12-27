class_name Reactor
extends Node3D
## Turns what the physics says into pictures and sounds, both in the same frame. Nothing here starts by itself:
## every cloud and every sound has a knock, a speed, a slip, an engine or the wind behind it.

## A knock that was shown or played, for whoever wants to know.
signal reacted(knock: Knock)

const SOUNDS: Dictionary[Knock.Stuff, StringName] = {
	Knock.Stuff.PAINT: &"paint", Knock.Stuff.GLASS: &"glass", Knock.Stuff.RUBBER: &"rubber", Knock.Stuff.ROAD: &"asphalt",
	Knock.Stuff.HELMET: &"helmet", Knock.Stuff.HEAD: &"bonk", Knock.Stuff.CLOTH: &"umbrella", Knock.Stuff.GOODS: &"goods"}
## What the player aimed at matters more than what the shoe touches afterwards.
const PRIORITY: Dictionary[Knock.Stuff, float] = {
	Knock.Stuff.PAINT: 1.0, Knock.Stuff.GLASS: 1.0, Knock.Stuff.RUBBER: 0.8, Knock.Stuff.ROAD: 0.4,
	Knock.Stuff.HELMET: 0.9, Knock.Stuff.HEAD: 1.2, Knock.Stuff.CLOTH: 0.9, Knock.Stuff.GOODS: 0.9}
const KNOCK_VOLUME := 0.8
## Revolutions at which the recordings of the engines run.
const LOOP_RPM: Dictionary[StringName, float] = {&"engine": 1500.0, &"engine_bike": 1500.0, &"engine_scooter": 3000.0}
const ENGINE_VOLUME := 0.34
const SKID_VOLUME := 0.38
const SCRAPE_VOLUME := 0.4
const AIR_VOLUME := 0.3
## Metres that a sliding shoe or tyre covers between two puffs.
const TRAIL_METRES := 0.3
const TYRE_METRES := 0.45
const FULL_SPEED := 25.0
## People blip the throttle about this often when they are quite furious, in seconds.
const BLIP_SECONDS := 1.6

var weather := Weather.new()
var detail := EffectDetail.new()
var voices := Voices.new()
var bursts := BurstPool.new()
## Speed of time in the picture, more than 0.
var pace := 1.0
## The part of it that a hit stop takes. Ears do not notice such a short halt.
var hold := 1.0
## The player asked for little movement: no trails behind the cars.
var calm := false

var _clock := 0.0
var _smokers: Array[CPUParticles3D] = []
var _scooters: Array[Motor] = []
var _smoke_speeds: Array[float] = []
var _trails: Dictionary[Object, float] = {}


func _ready() -> void:
	add_child(voices)
	add_child(bursts)


## dust: how a cloud looks. smokers: the exhausts of the queue.
func setup(dust: CPUParticles3D, smokers: Array[CPUParticles3D]) -> void:
	bursts.setup(dust)
	_smokers = smokers
	for smoker in smokers:
		_scooters.append(Motor.scooter())
		_smoke_speeds.append(smoker.initial_velocity_max)


func set_quality(quality: int) -> void:
	detail.quality = quality
	voices.quality = quality


func scooters() -> Array[Motor]:
	return _scooters


## One hit of one shoe: a cloud, crumbs and a sound, all from the same numbers.
func knock(it: Knock) -> void:
	if it.strength() < Knock.LEAST:
		return
	var share := share_at(it.place)
	var speed := lerpf(0.8, 3.6, it.strength())
	bursts.throw_up(BurstPool.Kind.DUST, it.place + it.normal * 0.05, it.normal, it.dust(weather.dryness) * share, speed, weather.wind)
	bursts.throw_up(BurstPool.Kind.GRIT, it.place + it.normal * 0.02, it.normal, it.grit() * share, speed * 1.2, weather.wind)
	voices.shot(SOUNDS[it.stuff], it.place, KNOCK_VOLUME * it.loudness() * lerpf(0.35, 1.0, detail.intensity), it.pitch(), PRIORITY[it.stuff])
	reacted.emit(it)


## How much of an effect at this place is drawn: nothing far away or outside the picture.
func share_at(place: Vector3) -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0.0
	var there := to_global(place)
	return detail.share(camera.global_position.distance_to(there), camera.is_position_in_frustum(there))


## Everything that goes on: engines, tyres, sliding shoes, the shoe in the air, the exhausts of the queue.
## dt is time in the street. anger is 0 to 1.
func follow(dt: float, vehicles: Array[Vehicle], loose: LooseShoes, flying: Node3D, flying_speed: float, anger: float) -> void:
	_clock += dt
	weather.tick(dt)
	voices.pace = pace / hold
	bursts.tick(dt, pace)
	for vehicle in vehicles:
		_drive(dt, vehicle)
	for body in loose.bodies():
		_scrape(dt, body)
	if flying != null:
		var rush := flying_speed / FULL_SPEED
		voices.hold(&"air", &"air", flying.position, AIR_VOLUME * rush * rush, 0.6 + 0.8 * rush, 0.6)
	_wait(dt, anger)
	# Ears live in real time, also while the picture is slow.
	voices.settle(dt / pace)


func forget() -> void:
	_trails.clear()
	voices.silence()


func _drive(dt: float, vehicle: Vehicle) -> void:
	var name: StringName = &"engine_bike" if vehicle.kind == ThrowRound.MoverKind.ESCORT else &"engine"
	var motor := vehicle.motor
	voices.hold(StringName("motor%d" % vehicle.number), name, vehicle.position, ENGINE_VOLUME * (0.45 + 0.55 * motor.load) * minf(motor.rpm / 1500.0, 1.4),
			motor.rpm / LOOP_RPM[name], 0.3)
	var share := share_at(vehicle.position + Vector3.UP * 0.5)
	vehicle.smoke(0.0 if calm else share, weather.wind, pace)
	vehicle.raise_dust(0.0 if calm else share * weather.dryness, weather.wind, pace)
	if vehicle.skid <= 0.0:
		_trails.erase(vehicle)
		return
	voices.hold(StringName("skid%d" % vehicle.number), &"skid", vehicle.position, SKID_VOLUME * vehicle.skid, 0.8 + 0.3 * vehicle.skid, 0.7)
	_trails[vehicle] = _trails.get(vehicle, 0.0) + absf(vehicle.speed) * dt
	if _trails[vehicle] > TYRE_METRES:
		_trails[vehicle] = 0.0
		for wheel in vehicle.tyres():
			bursts.throw_up(BurstPool.Kind.DUST, wheel, Vector3(-signf(vehicle.speed), 0.6, 0.0), 9.0 * vehicle.skid * share, 1.2, weather.wind)


func _scrape(dt: float, body: ShoeTumble) -> void:
	if body.scrape < 0.3:
		_trails.erase(body)
		return
	var rush := clampf(body.scrape / 6.0, 0.0, 1.0)
	voices.hold(StringName("scrape%d" % body.get_instance_id()), &"scrape", body.place, SCRAPE_VOLUME * rush, 0.8 + 0.5 * rush, 0.5)
	_trails[body] = _trails.get(body, 0.0) + body.scrape * dt
	if _trails[body] > TRAIL_METRES:
		_trails[body] = 0.0
		bursts.throw_up(BurstPool.Kind.DUST, Vector3(body.place.x, 0.03, body.place.z), Vector3.UP, 12.0 * rush * weather.dryness * share_at(body.place), 0.6 + rush, weather.wind)


## The queue idles. The angrier people are, the more often they twist the grip.
func _wait(dt: float, anger: float) -> void:
	for i in _scooters.size():
		var motor := _scooters[i]
		var beat := fposmod(_clock / BLIP_SECONDS + i * 0.37 + 0.2 * sin(_clock * 0.7 + i * 2.0), 1.0)
		var throttle := smoothstep(0.35, 1.0, anger) if beat < 0.3 else 0.0
		motor.tick(dt, 0.0, 0.0, throttle)
		var smoker := _smokers[i]
		var share := share_at(smoker.position)
		var smoke := motor.smoke()
		smoker.emitting = share > 0.05 and smoker.visible
		smoker.speed_scale = clampf(0.7 + 0.3 * smoke, 0.5, 2.0) * pace
		smoker.initial_velocity_max = _smoke_speeds[i] * clampf(smoke, 0.8, 2.6)
		smoker.color.a = clampf(share * (0.65 + 0.35 * smoke), 0.0, 1.0)
		smoker.gravity = Vector3(0.0, 0.28, 0.0) + weather.wind * 0.8
		voices.hold(StringName("scooter%d" % i), &"engine_scooter", smoker.position, 0.2 * minf(motor.rpm / 3000.0, 1.3) * (0.6 + 0.4 * motor.load), motor.rpm / 3000.0, 0.1)
