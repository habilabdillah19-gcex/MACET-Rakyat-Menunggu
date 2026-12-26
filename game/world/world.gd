class_name World
extends Node3D
## The street, with either the round or the story in it. The two are never visible together.

## The render layer of the street. The mirror for paint and glass shows only this one, and only the other things use it.
const STREET_LAYER := 2

var _place := ""
## The street that is still being loaded.
var _next := ""
var _street: Node3D
var _hot := false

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
	if _next != "" and ResourceLoader.load_threaded_get_status(_next) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		finish_loading()


func finish_loading() -> void:
	if _next == "":
		return
	var scene: PackedScene = ResourceLoader.load_threaded_get(_next)
	if _street != null:
		_street.free()
	_street = scene.instantiate()
	for part: GeometryInstance3D in _street.find_children("*", "GeometryInstance3D", true, false):
		part.layers = STREET_LAYER
	add_child(_street)
	# The mirror is taken again only when it moves.
	_mirror.position.x = 0.01 if _mirror.position.x == 0.0 else 0.0
	_place = _next
	_next = ""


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
	_rays.visible = quality > 0
	_hot = quality > 1  # copies the whole picture once more
	round_view.lens_effects = quality > 0 and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	for smoke: CPUParticles3D in find_children("Exhaust*", "CPUParticles3D"):
		smoke.emitting = quality > 0
		smoke.visible = quality > 0
