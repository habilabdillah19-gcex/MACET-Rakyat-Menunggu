class_name BurstPool
extends Node3D
## Clouds of dust and crumbs that are made once and used again and again, so nothing is created while people play.

enum Kind { DUST, GRIT }

## Particles in the three sizes, and how many of each there are.
const SIZES: Array[int] = [6, 14, 28]
const COUNTS: Dictionary[Kind, Array] = {Kind.DUST: [6, 4, 2], Kind.GRIT: [4, 2, 1]}
## Fewer than this is not worth a cloud.
const FEWEST := 2.0


class Cloud:
	var particles: CPUParticles3D
	var size: int
	var started := -100.0


var _clouds: Dictionary[Kind, Array] = {Kind.DUST: [], Kind.GRIT: []}
var _clock := 0.0
var _random := RandomNumberGenerator.new()


## The dust looks like the given cloud.
func setup(dust: CPUParticles3D) -> void:
	for kind: Kind in COUNTS:
		for i in SIZES.size():
			for n: int in COUNTS[kind][i]:
				var cloud := Cloud.new()
				cloud.particles = dust.duplicate() if kind == Kind.DUST else _crumbs()
				cloud.particles.amount = SIZES[i]
				cloud.particles.emitting = false
				cloud.particles.one_shot = true
				cloud.particles.explosiveness = 1.0
				cloud.size = i
				add_child(cloud.particles)
				_clouds[kind].append(cloud)


func tick(dt: float, pace: float) -> void:
	_clock += dt
	for kind in _clouds:
		for cloud: Cloud in _clouds[kind]:
			cloud.particles.speed_scale = pace


func busy() -> int:
	var sum := 0
	for kind in _clouds:
		for cloud: Cloud in _clouds[kind]:
			sum += int(cloud.particles.emitting)
	return sum


func size() -> int:
	return _clouds[Kind.DUST].size() + _clouds[Kind.GRIT].size()


## Throws up about `count` particles from a surface that faces `way`, at `speed` metres per second. Returns how many it became.
func throw_up(kind: Kind, place: Vector3, way: Vector3, count: float, speed: float, wind: Vector3) -> int:
	if count < FEWEST:
		return 0
	var size := 0
	while size < SIZES.size() - 1 and count > SIZES[size] * 1.3:
		size += 1
	var best: Cloud = null
	for cloud: Cloud in _clouds[kind]:
		# The right size and the longest at rest.
		if cloud.size == size and (best == null or cloud.started < best.started):
			best = cloud
	best.started = _clock
	var particles := best.particles
	particles.position = place
	particles.direction = way + Vector3.UP * 0.3
	particles.initial_velocity_min = speed * 0.25
	particles.initial_velocity_max = speed * _random.randf_range(0.85, 1.25)
	if kind == Kind.DUST:
		# Smoke rides on the wind; its own weight hardly counts.
		particles.gravity = wind * 1.4 + Vector3(0.0, _random.randf_range(-0.7, -0.2), 0.0)
		particles.spread = _random.randf_range(55.0, 100.0)
		particles.scale_amount_max = _random.randf_range(0.6, 0.95)
	particles.restart()
	return SIZES[size]


## Crumbs of asphalt, paint and peanuts.
func _crumbs() -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(0.022, 0.014, 0.018)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.19, 0.15)
	material.roughness = 1.0
	shape.material = material
	made.mesh = shape
	made.lifetime = 0.8
	made.lifetime_randomness = 0.4
	made.gravity = Vector3(0.0, -9.8, 0.0)
	made.spread = 48.0
	made.angle_max = 360.0
	made.scale_amount_min = 0.5
	made.scale_amount_max = 1.5
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
