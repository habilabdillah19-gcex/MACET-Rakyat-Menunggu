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
