extends TestSuite
## People look like people: skin from photographs that lets light through, and hair of single strands.

const CLOSE: Array[String] = ["Hawker_A", "Hawker_B", "Rider_A", "Rider_B", "Rider_C", "Walker_A", "Walker_B", "Walker_C", "Walker_D", "Passenger"]


func _parts(model: String) -> Array[Node]:
	var root: Node = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
	tree.root.add_child(root)
	return root.find_children("*", "MeshInstance3D", true, false)


func _materials(model: String, family: String) -> Array[Material]:
	var out: Array[Material] = []
	var parts := _parts(model)
	for part: MeshInstance3D in parts:
		for i in part.mesh.get_surface_count():
			var m := part.mesh.surface_get_material(i)
			if m.resource_path.get_file().begins_with(family) and m not in out:
				out.append(m)
	tree.root.get_child(-1).free()
	return out


func test_light_goes_through_skin_but_not_through_cloth() -> void:
	for model in CLOSE:
		var found := _materials(model, "People ")
		check(not found.is_empty() and found[0] is ShaderMaterial, model + ": drawn as a person")
		if found.is_empty() or not found[0] is ShaderMaterial:
			continue
		var mask: Image = (found[0].get_shader_parameter(&"roughness_texture") as Texture2D).get_image()
		mask.decompress()
		var skin := 0
		var cloth := 0
		for y in range(4, mask.get_height(), 9):
			for x in range(4, mask.get_width(), 9):
				if mask.get_pixel(x, y).g > 0.7:
					skin += 1
				elif mask.get_pixel(x, y).g < 0.3:
					cloth += 1
		check(skin > 200 and cloth > 200, "%s: %d places of skin and %d of cloth" % [model, skin, cloth])


func test_people_without_a_hat_have_strands_of_hair() -> void:
	for model: String in ["Walker_A", "Walker_D", "Passenger", "Car_Target"]:
		var hair := _materials(model, "Hair ")
		check(hair.size() == 1, model + " has hair")
		if hair.size() == 1:
			var m := hair[0] as StandardMaterial3D
			check(m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "with air between the strands")
			check(m.cull_mode == BaseMaterial3D.CULL_DISABLED, "seen from both sides")
