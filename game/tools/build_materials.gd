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


func _make(spec: Dictionary) -> Material:
	if spec.has("shader"):
		return _make_aged(spec)
	var m := StandardMaterial3D.new()
	m.resource_name = spec.name
	# The road is seen at a low angle, where plain mipmaps turn it into a blur.
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# The table holds linear values, material colours are entered in sRGB.
	m.albedo_color = Color(spec.color[0], spec.color[1], spec.color[2]).linear_to_srgb()
	# Blender stores in the vertices how much daylight reaches them.
	m.vertex_color_use_as_albedo = true
	m.uv1_scale = Vector3.ONE * spec.get("repeat", 1.0)
	m.metallic = spec.metallic
	m.roughness = 1.0 - spec.smoothness
	if spec.smoothness == 0:
		# Quite dull: thin cables would glitter against the low sun.
		m.metallic_specular = 0.0
	if spec.has("albedo"):
		m.albedo_texture = load(TEXTURES + spec.albedo)
	if spec.has("roughness"):
		m.roughness = 1.0
		m.roughness_texture = load(TEXTURES + spec.roughness)
	if spec.has("normal"):
		m.normal_enabled = true
		m.normal_texture = load(TEXTURES + spec.normal)
	if spec.has("solid"):
		# Laid on from three sides, for parts without texture coordinates: metres that the picture covers.
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / spec.solid
	if spec.has("emission"):
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = spec.emission
		if spec.has("albedo"):
			m.emission_texture = m.albedo_texture
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	if spec.has("fill"):
		# Light that the bright road and the haze throw back into the shade, so faces stay readable.
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_energy_multiplier = spec.fill
		m.emission_texture = m.albedo_texture
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	if spec.get("hair", false):
		# Cards with strands on them, seen from both sides. A2C keeps their edges soft.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.metallic_specular = 0.35
	if spec.get("cutout", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		# Leaves are dull, or the low sun would turn them white. It shines through them instead.
		m.metallic_specular = 0.12
		m.backlight_enabled = true
		m.backlight = Color(0.05, 0.075, 0.012)
	if spec.has("clear"):
		# Tinted glass to look through, from both sides.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = spec.clear
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if spec.get("fade", false):
		# The dark contact shadow under things, thinner towards its edge.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


## A surface that shows its age: ground.gdshader for what lies on the street, water.gdshader for the
## canal, body.gdshader for bodywork, person.gdshader for people and weathered.gdshader for the rest.
func _make_aged(spec: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = spec.name
	m.shader = load(MATERIALS + spec.shader + ".gdshader")
	if spec.shader == "water":
		return m
	var values := {
		"albedo": Color(spec.color[0], spec.color[1], spec.color[2]).linear_to_srgb(),
		"roughness": 1.0 if spec.has("roughness") else 1.0 - spec.smoothness,
		"wear_texture": load(TEXTURES + "Wear.png"),
	}
	for key: String in ["albedo", "normal", "roughness"]:
		if spec.has(key):
			values[key + "_texture"] = load(TEXTURES + spec[key])
	if spec.shader == "person":
		values.erase("wear_texture")
		values.erase("roughness")
		values.fill = spec.get("fill", 0.0)
	elif spec.shader == "ground":
		values.tile = spec.tile
		values.wear = spec.wear
		values.broken = 1.0 if spec.get("albedo") == "Asphalt.jpg" else 0.0
		if spec.has("paint"):
			values.paint = Color(spec.paint[0], spec.paint[1], spec.paint[2], spec.paint[3]).linear_to_srgb()
	else:
		values.metallic = spec.metallic
		values.stain = spec.stain
		values.rust = spec.get("rust", 0.0)
		values.flake = spec.get("flake", 0.0)
		values.dust = Vector3(spec.dust[0], spec.dust[1], spec.dust[2])
		values.normal_depth = 1.0 if spec.has("normal") else 0.0
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	return m
