extends TestSuite
## The people of the street move on their bones: they walk without sliding, cheer, and keep out of each other's way.

const MODELS: Array[String] = ["Rider_A", "Rider_B", "Rider_C", "Walker_A", "Walker_B", "Walker_C", "Walker_D"]
const FRAME := 1.0 / 60.0

var _street: Node3D
var _audience: Audience
var _camera: Camera3D


func _open(junction: Junction) -> void:
	_street = (load(junction.street()) as PackedScene).instantiate()
	tree.root.add_child(_street)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 1.6, 12.0)
	tree.root.add_child(_camera)
	_audience = Audience.new()
	_audience.gather(_street)


func _close() -> void:
	_street.free()
	_camera.free()
	_audience.free()


func _watch(seconds: float, anger := 0.0) -> void:
	for i in roundi(seconds / FRAME):
		_audience.follow(FRAME, _camera, Vector3.INF, Vector3.INF, anger, false)


func _people(prefix: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for group in _street.get_children():
		if String(group.name).begins_with(prefix):
			for body: Node3D in group.get_children():
				out.append(body)
	return out


func test_everybody_knows_their_gestures() -> void:
	for model in MODELS:
		var body: Node3D = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
		var known := Puppet.new(body).gestures()
		check(&"Cheer" in known and &"Fist" in known, model)
		check(&"Clap" in known or model in ["Walker_B", "Walker_C"], model + ": one hand holds the phone")
		check((&"Laugh" in known) == (model in ["Walker_A", "Walker_D"]), model + ": nobody bends double on a motorbike")
		body.free()


func test_feet_stay_where_they_are_put_down() -> void:
	for model: String in ["Walker_A", "Walker_B", "Walker_C", "Walker_D", "Hawker_A", "Hawker_B"]:
		var body: Node3D = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
		tree.root.add_child(body)
		var puppet := Puppet.new(body)
		var slid := 0.0
		var stood := 0.0
		var flat := INF
		for i in 40:
			puppet.walk(i * puppet.step_metres / 40.0)
			puppet.pose({})
			flat = minf(flat, minf(puppet.place(&"FootL").y, puppet.place(&"FootR").y))
		var before := {}
		for i in 80:
			var metres := i * puppet.step_metres / 40.0
			puppet.walk(metres)
			puppet.pose({})
			var feet := {&"FootL": puppet.place(&"FootL"), &"FootR": puppet.place(&"FootR")}
			# The ankle rises when the heel comes up, so look only at feet that lie flat.
			for foot: StringName in feet:
				if before.has(foot) and maxf(feet[foot].y, before[foot].y) < flat + 0.012:
					slid += absf(feet[foot].z - before[foot].z + puppet.step_metres / 40.0)
					stood += puppet.step_metres / 40.0
			before = feet
		check(stood > 0.6 and slid < stood * 0.2, "%s slides %.2f m of %.2f" % [model, slid, stood])
		body.free()


## Any corner in the movement shows as a jerk.
func test_steps_flow_without_a_jerk() -> void:
	# In millimetres. A heel really does stop short when it lands, hands and head never do.
	var most: Dictionary[StringName, float] = {&"HandL": 2.5, &"HandR": 2.5, &"Head": 1.0, &"ShinL": 12.0, &"ShinR": 12.0}
	for model: String in ["Walker_A", "Walker_B", "Walker_C", "Walker_D"]:
		var body: Node3D = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
		tree.root.add_child(body)
		var puppet := Puppet.new(body)
		for part in most:
			var seen: Array[Vector3] = []
			var worst := 0.0
			for i in 122:
				puppet.walk(1.05 * i / 60.0)
				puppet.pose({})
				seen.append(puppet.place(part))
				if i >= 3:
					# How much the acceleration changes from picture to picture.
					var jerk := seen[i] - 3.0 * seen[i - 1] + 3.0 * seen[i - 2] - seen[i - 3]
					worst = maxf(worst, jerk.length() * 1000.0)
			check(worst < most[part], "%s %s: %.2f mm" % [model, part, worst])
		body.free()


func test_a_hit_lifts_the_hands_of_the_queue() -> void:
	_open(Junction.all[0])
	_watch(0.5)
	_audience.struck()
	var up := 0
	# Those behind the player's back do nothing: nobody sees them.
	var riders := _people("Rider").filter(func(body: Node3D) -> bool: return body.position.z < _camera.position.z)
	var glad := {}
	for i in 12:
		_watch(0.25)
		for body in riders:
			var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
			var height := func(bone: String) -> float: return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin.y
			# Up in the air, or together in front of the chest.
			if maxf(height.call("HandL"), height.call("HandR")) > height.call("Chest") + 0.12:
				glad[body] = true
	up = glad.size()
	check(up >= riders.size() * 0.7, "%d of %d" % [up, riders.size()])
	_close()


func test_people_far_away_cost_little() -> void:
	_open(Junction.all[0])
	_watch(0.2)
	var before := Time.get_ticks_usec()
	_watch(2.0)
	var each := (Time.get_ticks_usec() - before) / 120.0 / 1000.0
	print("      %.2f ms a picture for %d people" % [each, _audience.size()])
	check(each < 4.0, "%.2f ms" % each)
	_close()
