class_name World
extends Node3D
## The street, with either the round or the story in it. The two are never visible together.

@onready var round_view: RoundView = $RoundView
@onready var story: StoryStage = $Story
@onready var _sun: DirectionalLight3D = $Sun


func _ready() -> void:
	# Phones without Vulkan get the OpenGL renderer, which adds sunlight much more strongly.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_sun.light_energy *= 0.8
		var air: Environment = $Environment.environment
		air.ambient_light_energy *= 0.8
		air.adjustment_enabled = false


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
