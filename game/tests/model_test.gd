extends TestSuite
## The imported models have the parts the scripts look for, and every surface has a game material.


func test_cars_have_creases_in_their_paint() -> void:
	for model: String in ["Car_Target", "Car_Convoy", "Car_Mpv", "Car_Suv", "Car_Taxi"]:
		check(_has_relief(model, "Body "), "%s has gaps and creases drawn on its body" % model)
	for model: String in ["Escort", "Rider_A", "Rider_B", "Rider_C"]:
		check(_has_relief(model, "Body "), "%s has gaps and creases drawn on its fairing" % model)


func test_people_nearby_have_woven_clothes_and_skin() -> void:
	for model: String in ["Hawker_A", "Hawker_B", "Rider_A", "Rider_B", "Rider_C", "Escort"]:
		check(_has_relief(model, "People "), "%s has cloth and skin with relief" % model)


func test_pictures_on_the_models_stay_calm_from_afar() -> void:
	for file: String in DirAccess.get_files_at("res://textures"):
		if file.get_extension() == "jpg":
			var picture: Texture2D = load("res://textures/" + file)
			check(picture.get_image().has_mipmaps(), "%s has smaller copies for the distance" % file)
			check(picture.get_image().is_compressed(), "%s is compressed for the graphics memory" % file)


## Whether a material of that family is on the model, with a colour, a relief and a gloss picture.
func _has_relief(model: String, family: String) -> bool:
	var root: Node = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
	var found := false
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		for i in part.mesh.get_surface_count():
			var skin: Material = part.mesh.surface_get_material(i)
			if not skin.resource_path.get_file().replace("_", " ").begins_with(family):
				continue
			found = true
			for kind: String in ["albedo_texture", "normal_texture", "roughness_texture"]:
				if (skin.get_shader_parameter(kind) if skin is ShaderMaterial else skin.get(kind)) == null:
					found = false
	root.free()
	return found


func _open(model: String) -> Node3D:
	var node: Node3D = load("res://models/%s.glb" % model).instantiate()
	tree.root.add_child(node)
	return node


func test_every_junction_has_its_markers_and_scenery() -> void:
	for junction in Junction.all:
		var city := _open("City_" + junction.id)
		for part: String in ["LaneMarker", "QueueMarker", "Ground", "Buildings", "Furniture"]:
			check(city.find_child(part) != null, "%s: %s" % [junction.id, part])
		check(city.find_children("Spawn_Tree_*").size() > 30, junction.id + ": trees")
		var lane: Node3D = city.find_child("LaneMarker")
		var queue: Node3D = city.find_child("QueueMarker")
		near((queue.position - lane.position).z, 12.0, 0.05, junction.id + ": metres from the lane to the queue")
		near(lane.position.y, 0.0, 0.01, junction.id + ": road surface")
		city.free()


func test_vehicles_face_forward_on_four_wheels() -> void:
	for model: String in ["Car_Target", "Car_Suv", "Car_Mpv", "Car_Taxi", "Car_Convoy", "Bus"]:
		var car := _open(model)
		equal(car.find_children("Wheel_*").size(), 4, model)
		var front: Node3D = car.find_child("Wheel_FL")
		var rear: Node3D = car.find_child("Wheel_RL")
		check(front.position.z > rear.position.z + 2.0, model + " drives towards +Z")
		car.free()


func test_moving_parts_have_their_names() -> void:
	var car := _open("Car_Target")
	for part: String in ["Passenger", "WaveArm", "Umbrella"]:
		check(car.find_child(part) != null, part)
	car.free()
	var cockpit := _open("Cockpit")
	check(cockpit.find_child("ThrowArm") != null, "ThrowArm")
	for shoe in ShoeType.all:
		check(cockpit.find_child("Held_" + shoe.model) != null, shoe.model)
		check(ResourceLoader.exists("res://models/Shoe_%s.glb" % shoe.model), shoe.model)
		check(ResourceLoader.exists("res://ui/shoes/%s.png" % shoe.model.to_lower()), shoe.model)
	cockpit.free()


func test_every_surface_uses_a_game_material() -> void:
	for file in ResourceLoader.list_directory("res://models"):
		if not file.ends_with(".glb"):
			continue
		var model := _open(file.get_basename())
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
			for i in node.mesh.get_surface_count():
				check(node.mesh.surface_get_material(i).resource_path.begins_with("res://materials/"), file + "/" + node.name)
		model.free()


## Vertex colours hold how much daylight reaches a spot, worked out by blender/realistic/common.py.
func test_things_are_darker_where_daylight_does_not_reach() -> void:
	for model: String in ["Car_Target", "Car_Convoy", "Car_Mpv", "Bus", "Escort", "Rider_A", "Walker_C", "Hawker_A", "Tree"]:
		var node := _open(model)
		var darkest := 1.0
		var brightest := 0.0
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			# The picture of the hair is dark between the strands already.
			if part.name == "Contact" or part.name.begins_with("Hair"):
				continue
			for i in part.mesh.get_surface_count():
				var colors: Variant = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
				if colors == null:
					failures.append("%s/%s has no vertex colours" % [model, part.name])
					break
				for color: Color in colors:
					darkest = minf(darkest, color.r)
					brightest = maxf(brightest, color.r)
		check(darkest < 0.5, "%s: darkest is %.2f" % [model, darkest])
		check(brightest > 0.9, "%s: brightest is %.2f" % [model, brightest])
		node.free()


func test_everything_on_the_road_has_a_contact_shadow() -> void:
	for model: String in ["Car_Target", "Car_Suv", "Car_Mpv", "Car_Taxi", "Car_Convoy", "Bus", "Escort", "Rider_A", "Rider_B", "Rider_C", "Thrower", "Walker_A", "Walker_D", "Hawker_A", "Hawker_B", "Tree"]:
		var node := _open(model)
		var contact: MeshInstance3D = node.find_child("Contact")
		check(contact != null, model + ": contact shadow")
		if contact != null:
			equal(contact.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, model + ": casts no shadow of its own")
			var box := contact.global_transform * contact.get_aabb()
			check(box.position.y > 0.012 and box.end.y < 0.06, "%s: lies just above the road paint, %s" % [model, box])
		node.free()


func test_every_junction_has_the_small_things_of_a_street() -> void:
	for junction in Junction.all:
		var city := _open("City_" + junction.id)
		for part: String in ["Cables", "Litter", "Contact"]:
			check(city.find_child(part) != null, "%s: %s" % [junction.id, part])
		city.free()


## A Toyota Alphard, a Toyota Camry and a BMW K 1600 B, in metres: length, width, height.
func test_the_convoy_has_the_size_of_the_real_vehicles_and_of_the_rules() -> void:
	var real := {"Car_Target": Vector3(4.95, 1.85, 1.94), "Car_Convoy": Vector3(4.89, 1.84, 1.45)}
	var rules := {
		"Car_Target": Vector3(ThrowRound.CAR_HALF_LENGTH * 2.0, ThrowRound.CAR_HALF_WIDTH * 2.0, ThrowRound.CAR_HEIGHT),
		"Car_Convoy": Vector3(ThrowRound.CAR_HALF_LENGTH * 2.0, ThrowRound.CAR_HALF_WIDTH * 2.0, ThrowRound.ESCORT_CAR_HEIGHT),
	}
	for name: String in real:
		var car := _open(name)
		var body: AABB = (car.find_child("Body") as MeshInstance3D).get_aabb()
		var size := Vector3(body.size.z, body.size.x, body.end.y)
		for axis in 3:
			near(size[axis], real[name][axis], 0.06, "%s, real, side %d" % [name, axis])
			near(size[axis], rules[name][axis], 0.08, "%s, rules, side %d" % [name, axis])
		car.free()
	var bike := _open("Escort")
	var front: Node3D = bike.find_child("Wheel_F")
	var rear: Node3D = bike.find_child("Wheel_R")
	check(front != null and rear != null, "the escort's wheels turn")
	if front and rear:
		near(front.position.z - rear.position.z, 1.618, 0.02, "wheelbase of a K 1600 B")
	var length := 0.0
	for part: MeshInstance3D in bike.find_children("*", "MeshInstance3D"):
		if part.name != "Contact":
			length = maxf(length, (part.global_transform * part.get_aabb()).size.z)
	near(length, 2.49, 0.1, "length of a K 1600 B")
	near(length, ThrowRound.RIDER_HALF_LENGTH * 2.0, 0.1, "the rules know that length")
	bike.free()


func test_scooter_bodies_are_closed_so_no_side_can_be_seen_through() -> void:
	# A face that is wound the wrong way is invisible from outside: the road shows through the body like through glass.
	for model in ["Rider_A", "Rider_B", "Rider_C", "Thrower"]:
		var root: Node = load("res://models/%s.glb" % model).instantiate()
		var bodies := root.find_children("Body*", "MeshInstance3D", true, false)
		check(not bodies.is_empty(), "%s has a body" % model)
		for body: MeshInstance3D in bodies:
			var edges := {}
			var wrong := 0
			var points := body.mesh.get_faces()
			for i in points.size():
				var a := points[i].snappedf(0.0005)
				var b := points[i - 2 if i % 3 == 2 else i + 1].snappedf(0.0005)
				if a == b:
					continue
				if edges.has([a, b]):
					wrong += 1
				edges[[a, b]] = true
			check(wrong < 8, "%s: %d edges run the same way twice" % [model, wrong])
		root.free()


func test_the_umbrella_can_be_seen_from_above_and_from_below() -> void:
	var car: Node = load("res://models/Car_Target.glb").instantiate()
	var cloth: MeshInstance3D = car.find_child("UmbrellaMesh", true, false)
	var points := cloth.mesh.get_faces()
	var above := 0
	var below := 0
	for i in range(0, points.size(), 3):
		var up := (points[i + 2] - points[i]).cross(points[i + 1] - points[i]).normalized().y
		above += int(up > 0.3)
		below += int(up < -0.3)
	check(above > 200, "%d faces of cloth look up" % above)
	check(below > 200, "%d faces of cloth look down" % below)
	car.free()
