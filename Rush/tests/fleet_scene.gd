extends SceneTree
func _initialize()->void:
	call_deferred("probe")

func probe()->void:
	var session=root.get_node("Session")
	assert(session.select_mode("patwal"))
	session.selected_level=20
	var world=load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	var previous:Dictionary={}
	for a in world.vehicles:
		previous[a.id]=a.node.position
	world._step_npcs(1.0/60)
	var forward:=0
	var opposite:=0
	var stopped:=0
	for a in world.vehicles:
		if not a.model in ["sedan","van","truck","carry_pickup"]:continue
		assert(a.has("rolling"))
		if not a.active:continue
		var travel:float=previous[a.id].distance_to(a.node.position)
		assert(is_equal_approx(a.rolling.angle,-travel/a.rolling.front.position.y))
		if travel==0:stopped+=1
		elif a.opp:opposite+=1
		else:forward+=1
	assert(forward>0 and opposite>0 and stopped>0)
	print("SCENE PASS forward=",forward," opposite=",opposite," stationary=",stopped)
	world.free()
	quit()
