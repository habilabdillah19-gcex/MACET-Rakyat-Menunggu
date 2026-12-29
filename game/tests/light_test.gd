extends TestSuite
## The light of every junction was worked out beforehand: dark under the flyover, bright in the open, long shadows far
## beyond what the phone draws itself.


func _light(street: Node3D) -> LightmapGI:
	return street.get_node_or_null("Light") as LightmapGI


## Where the picture of the light is looked up for a place on the road, in metres of the game.
func _at(data: LightmapGIData, place: Vector2) -> Color:
	var image := (data.get_lightmap_textures()[0] as TextureLayered).get_layer_data(0)
	image.decompress()
	var near := Rect2(-48.0, -44.0, 96.0, 78.0)
	var part := (place - near.position) / near.size
	return image.get_pixel(int(4.0 + part.x * 1016.0), image.get_height() - 828 + int(part.y * 824.0))


func test_every_street_has_its_light() -> void:
	for junction in Junction.all:
		var street: Node3D = (load(junction.street()) as PackedScene).instantiate()
		var light := _light(street)
		check(light != null and light.light_data != null, junction.name)
		if light != null:
			var lit := light.light_data.get_user_count()
			check(lit >= 6, "%s: %d parts" % [junction.name, lit])
			for i in lit:
				var part := light.get_node_or_null(light.light_data.get_user_path(i)) as MeshInstance3D
				check(part != null, "%s: %s is gone" % [junction.name, light.light_data.get_user_path(i)])
				if part != null:
					check(part.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0, "%s has no place in the picture" % part.name)
			# Saved without a screen the pictures would silently be empty.
			check(FileAccess.get_file_as_bytes(light.light_data.resource_path).size() > 2000000, junction.name + ": the picture is there")
			check(light.light_data.get_shadowmask_textures().size() == 1, junction.name + ": long shadows")
		street.free()


## Only a graphics card can read the picture back, so this needs a screen.
func test_it_is_darker_under_the_flyover() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var street: Node3D = (load("res://world/streets/simatupang.tscn") as PackedScene).instantiate()
	var light := _light(street)
	check(light != null)
	if light != null:
		var open := _at(light.light_data, Vector2(0.0, 0.0)).get_luminance()
		var under := _at(light.light_data, Vector2(0.0, -26.0)).get_luminance()
		check(open > 0.4 and open < 0.8, "in the open: %.2f" % open)
		check(under < open * 0.6, "under it: %.2f" % under)
	street.free()
