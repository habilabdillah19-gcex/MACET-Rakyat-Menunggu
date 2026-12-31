class_name World
extends Node3D
## The street, with either the round or the story in it. The two are never visible together.

## The render layer of the street. The mirror for paint and glass shows only this one, and only the other things use it.
const STREET_LAYER := 2

const LEAVES: Array[ShaderMaterial] = [preload("res://world/scatter/twigs.tres"), preload("res://world/scatter/blades.tres")]
## What lies on the road and can stand under water, and the pass that shows people in it.
const ROADS: Array[ShaderMaterial] = [preload("res://materials/Asphalt.tres"), preload("res://materials/Road paint.tres"),
		preload("res://materials/Road paint yellow.tres"), preload("res://materials/Zebra red.tres")]
const PUDDLES := preload("res://materials/wet.tres")
## Share of the screen by which the hottest air bends the picture.
const HOT_AIR := 0.0045

## Heat, dryness and direct sunlight. Keep the direction of baked shadows intact.
const AFTERNOON := {
	"thamrin": Vector3(0.82, 0.84, 0.86),
	"senayan": Vector3(0.95, 0.97, 0.97),
	"simatupang": Vector3(0.28, 0.18, 0.32),
	"pancoran": Vector3(1.0, 1.0, 1.0),
	"harmoni": Vector3(0.52, 0.56, 0.58),
}

var _place := ""
## The street that is still being loaded.
var _next := ""
var _street: Node3D
var _hot := false
var _quality := 1

@onready var round_view: RoundView = $RoundView
@onready var story: StoryStage = $Story
@onready var _sun: DirectionalLight3D = $Sun
@onready var _mirror: ReflectionProbe = $Mirror
@onready var _rays: MeshInstance3D = $Rays
@onready var _heat: MeshInstance3D = $Heat


func _ready() -> void:
	(_rays.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"sun", _sun.global_basis.z)
	# Phones without Vulkan get the OpenGL renderer: sunlight is stronger there, shade much darker.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_sun.light_energy *= 0.8
		var air: Environment = $Environment.environment
		air.ambient_light_energy *= 3.2
		air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		air.tonemap_exposure = 1.3
		air.adjustment_enabled = false
		# Without grade and glow the clouds at the horizon would be darker than the hazy towers in front of them.
		air.fog_sky_affect = 0.45


## Brings another junction. The old one stays until the new one is ready, so nothing stutters.
func show_street(junction: Junction, now: bool) -> void:
	if junction.street() == _place:
		_next = ""
		return
	if junction.street() != _next:
		_next = junction.street()
		ResourceLoader.load_threaded_request(_next)
	if now:
		finish_loading()


func tick() -> void:
	# The film has its own blur over the same picture.
	_heat.visible = _hot and not round_view.outside
	_blow()
	if _next != "" and ResourceLoader.load_threaded_get_status(_next) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		finish_loading()


func finish_loading() -> void:
	if _next == "":
		return
	var scene: PackedScene = ResourceLoader.load_threaded_get(_next)
	if _street != null:
		_street.free()
	_street = scene.instantiate()
	round_view.reactor.weather = Weather.new(hash(_next) % 5)
	_light_street(_next.get_file().get_basename())
	for part: GeometryInstance3D in _street.find_children("*", "GeometryInstance3D", true, false):
		part.layers = STREET_LAYER
	add_child(_street)
	round_view.audience.weather = round_view.reactor.weather
	round_view.audience.gather(_street)
	# The mirror is taken again only when it moves.
	_mirror.position.x = 0.01 if _mirror.position.x == 0.0 else 0.0
	_place = _next
	_next = ""


func _light_street(id: String) -> void:
	var sky: Vector3 = AFTERNOON.get(id, AFTERNOON["thamrin"])
	var weather := round_view.reactor.weather
	weather.heat = sky.x
	weather.dryness = sky.y
	var direct := sky.z
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var air: Environment = $Environment.environment
	_sun.light_energy = 2.2 * direct * (0.8 if compatibility else 1.0)
	_sun.light_color = Color(0.94, 0.96, 1.0).lerp(Color(1.0, 0.85, 0.66), direct)
	air.ambient_light_energy = lerpf(3.8, 2.65, direct) * (3.2 if compatibility else 1.0)
	air.fog_sun_scatter = 0.10 * direct
	air.fog_density = lerpf(0.58, 0.45, direct)
	var shafts := _rays.mesh.surface_get_material(0) as ShaderMaterial
	shafts.set_shader_parameter(&"strength", 0.44 * direct * direct)
	# The reflection pass and the base coat must agree on puddle boundaries.
	for road in ROADS:
		road.set_shader_parameter(&"damp", 1.0 - weather.dryness)
	PUDDLES.set_shader_parameter(&"damp", 1.0 - weather.dryness)


## Leaves and hot air follow the same weather as smoke and dust.
func _blow() -> void:
	var weather := round_view.reactor.weather
	var wind := Vector2(weather.wind.x, weather.wind.z) / 0.55
	for leaves in LEAVES:
		leaves.set_shader_parameter(&"wind_xz", wind)
	if ROADS[0].next_pass != null:
		PUDDLES.set_shader_parameter(&"wind_xz", wind)
	(_heat.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"strength", HOT_AIR * weather.heat)


## The id of the junction that is shown.
func street_id() -> String:
	return _place.get_file().get_basename()


func show_story(on: bool) -> void:
	if story.visible == on:
		return
	story.visible = on
	round_view.visible = not on
	if on:
		story.start()
	else:
		round_view.camera.make_current()


func apply_quality(quality: int) -> void:
	Quality.apply(quality, get_viewport(), _sun)
	round_view.reactor.set_quality(quality)
	round_view.audience.quality = quality
	for smoke: CPUParticles3D in find_children("Exhaust*", "CPUParticles3D"):
		smoke.visible = quality > 0
		smoke.emitting = quality > 0
	_quality = quality
	thin_out(1.0, 1.0, 0)


## Drops detail while the phone cannot keep up: pixels, clouds, then whatever covers the whole screen.
func thin_out(pixels: float, effects: float, step: int) -> void:
	Quality.set_pixels(_quality, get_viewport(), pixels)
	round_view.reactor.detail.allowed = effects
	round_view.audience.spared = step
	_hot = _quality > 1 and step == 0  # copies the whole picture once more
	_rays.visible = _quality > 0 and step < 3
	round_view.lens_effects = _quality > 0 and step < 2 and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	for road in ROADS:
		road.next_pass = PUDDLES if _quality > 0 and step < 2 else null
