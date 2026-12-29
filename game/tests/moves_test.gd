extends TestSuite
## People move like the real people of the recordings in data/moves.json, on every body.

const WALKERS: Array[String] = ["Walker_A", "Walker_B", "Walker_C", "Walker_D"]
const RIDERS: Array[String] = ["Rider_A", "Rider_B", "Rider_C"]
const FRAME := 1.0 / 30.0

var _body: Node3D


func _open(model: String, number := 0) -> Puppet:
	_body = (load("res://models/%s.glb" % model) as PackedScene).instantiate()
	tree.root.add_child(_body)
	return Puppet.new(_body, number)


func test_recordings_are_whole() -> void:
	for name: StringName in [&"Walk_A", &"Walk_B", &"Walk_C", &"Walk_D", &"Wait_A", &"Wait_B", &"Wait_C", &"Wait_D", &"Cheer", &"Clap", &"Laugh", &"Upset", &"Stretch"]:
		var clip := Moves.clip(name)
		check(clip != null and clip.count > 20, name)
		if clip == null:
			continue
		equal(clip.turns.size(), clip.count * Moves.bones().size(), name)
		equal(clip.places.size(), clip.count, name)
		for turn in clip.turns:
			if absf(turn.length() - 1.0) > 0.001:
				check(false, "%s: a turn is not whole" % name)
				break


## Nobody who waits for a bus stands like a statue, and nobody slides over the pavement either.
func test_who_stands_and_waits_is_never_quite_still() -> void:
	for model in WALKERS:
		for number in 4:
			var puppet := _open(model, number)
			var head: Array[Vector3] = []
			var lowest := INF
			var highest := 0.0
			for i in 200:
				puppet.wait(FRAME)
				puppet.pose({})
				head.append(puppet.place(&"Head"))
				var foot := minf(puppet.place(&"FootL").y, puppet.place(&"FootR").y)
				lowest = minf(lowest, foot)
				highest = maxf(highest, foot)
			var path := 0.0
			for i in range(1, head.size()):
				path += head[i].distance_to(head[i - 1])
			check(path > 0.05 and path < 2.0, "%s %d: the head goes %.2f m" % [model, number, path])
			check(lowest > 0.05 and highest < 0.13, "%s %d: ankles %.3f to %.3f" % [model, number, lowest, highest])
			_body.free()


func test_people_wait_each_in_their_own_way() -> void:
	var stands: Array[Vector3] = []
	for number in 4:
		var puppet := _open("Walker_D", number)
		puppet.wait(1.0)
		puppet.pose({})
		stands.append(puppet.place(&"HandR"))
		_body.free()
	for i in 4:
		for k in i:
			check(stands[i].distance_to(stands[k]) > 0.01, "%d and %d" % [i, k])


## Riders reach up from the saddle, and stay in it.
func test_stretching_lifts_both_hands_over_the_head() -> void:
	for model: String in WALKERS + RIDERS:
		var puppet := _open(model)
		check(&"Stretch" in puppet.gestures(), model)
		puppet.pose({})
		var seat := puppet.place(&"Hips")
		var most := -INF
		var rose := 0.0
		for i in 200:
			puppet.wait(FRAME)
			puppet.pose({&"Stretch": 1.0})
			most = maxf(most, minf(puppet.place(&"HandL").y, puppet.place(&"HandR").y) - puppet.place(&"Head").y)
			rose = maxf(rose, puppet.place(&"Hips").distance_to(seat))
		check(most > 0.08, "%s: hands %.2f m over the head" % [model, most])
		check(rose < (0.001 if model in RIDERS else 0.4), "%s: hips move %.3f m" % [model, rose])
		_body.free()


## A gesture starts at its beginning whenever somebody makes it anew.
func test_a_gesture_starts_from_the_beginning() -> void:
	var puppet := _open("Walker_D")
	var first: Array[float] = []
	for time in 2:
		puppet.wait(3.3)
		puppet.pose({&"Stretch": 0.0})
		for i in 60:
			puppet.wait(FRAME)
			puppet.pose({&"Stretch": 1.0})
		first.append(puppet.place(&"HandR").y)
	near(first[1], first[0], 0.03)
	_body.free()


## Pointing or filming is a matter of the arms. The legs go on shifting the weight.
func test_a_pose_of_the_arms_leaves_the_legs_alone() -> void:
	var puppet := _open("Walker_D")
	var hips: Array[Vector3] = []
	for i in 240:
		puppet.wait(FRAME)
		puppet.pose({&"Film": 1.0})
		hips.append(puppet.place(&"Hips"))
	var path := 0.0
	for i in range(1, hips.size()):
		path += hips[i].distance_to(hips[i - 1])
	check(path > 0.02, "%.3f m" % path)
	_body.free()


## A hawker goes with the legs of a real person but keeps the tray level in front of the chest.
func test_hawkers_keep_hold_of_their_tray() -> void:
	for model: String in ["Hawker_A", "Hawker_B"]:
		var puppet := _open(model)
		puppet.pose({})
		var least := Vector3.ONE * INF
		var most := -least
		for i in 60:
			puppet.walk(i * puppet.step_metres / 60.0)
			puppet.pose({})
			least = least.min(puppet.place(&"HandL"))
			most = most.max(puppet.place(&"HandL"))
		check((most - least).length() < 0.14, "%s: the tray sways %s" % [model, most - least])
		_body.free()


## Movement seen by players who asked for less of it.
func test_calm_people_hold_still_while_they_cheer() -> void:
	var puppet := _open("Rider_A")
	puppet.calm = true
	for i in 30:
		puppet.wait(FRAME)
		puppet.pose({&"Cheer": 1.0})
	var hand := puppet.place(&"HandR")
	for i in 30:
		puppet.wait(FRAME)
		puppet.pose({&"Cheer": 1.0})
	near(puppet.place(&"HandR").distance_to(hand), 0.0, 0.001)
	_body.free()
