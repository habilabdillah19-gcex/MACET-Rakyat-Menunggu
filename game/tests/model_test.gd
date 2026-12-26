extends TestSuite
## The imported models have the parts the scripts look for, and every surface has a game material.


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
	for model: String in ["Car_Target", "Car_Convoy", "Car_Mpv", "Bus", "Escort", "Rider_A", "Walker_C", "Tree"]:
		var node := _open(model)
		var darkest := 1.0
		var brightest := 0.0
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			if part.name == "Contact":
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
	for model: String in ["Car_Target", "Car_Suv", "Car_Mpv", "Car_Taxi", "Car_Convoy", "Bus", "Escort", "Rider_A", "Rider_B", "Rider_C", "Thrower", "Walker_A", "Walker_D", "Tree"]:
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
