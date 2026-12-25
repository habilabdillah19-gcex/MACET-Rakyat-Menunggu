extends SceneTree
## Writes one .tres per entry of materials/materials.json. Run it after changing that file:
##   godot --headless --path game --script res://tools/build_materials.gd
## The Blender scripts read the same table, so models and game share one set of values.

const TEXTURES := "res://textures/"
const MATERIALS := "res://materials/"


func _initialize() -> void:
	quit()  # after this frame, also when something below fails
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MATERIALS + "materials.json"))
	for spec: Dictionary in table.materials:
		var error := ResourceSaver.save(_make(spec), MATERIALS + spec.name + ".tres")
		assert(error == OK, error_string(error))
	print("%d materials written" % table.materials.size())


func _make(spec: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = spec.name
	# The road is seen at a low angle, where plain mipmaps turn it into a blur.
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# The table holds linear values, material colours are entered in sRGB.
	m.albedo_color = Color(spec.color[0], spec.color[1], spec.color[2]).linear_to_srgb()
	m.metallic = spec.metallic
	m.roughness = 1.0 - spec.smoothness
	if spec.has("albedo"):
		m.albedo_texture = load(TEXTURES + spec.albedo)
	if spec.has("roughness"):
		m.roughness = 1.0
		m.roughness_texture = load(TEXTURES + spec.roughness)
	if spec.has("normal"):
		m.normal_enabled = true
		m.normal_texture = load(TEXTURES + spec.normal)
	if spec.has("emission"):
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = spec.emission
	if spec.get("cutout", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		# Sunlight shines through the leaves.
		m.backlight_enabled = true
		m.backlight = Color(0.16, 0.22, 0.05)
	return m
