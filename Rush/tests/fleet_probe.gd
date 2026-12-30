extends SceneTree
const Motion=preload("res://scripts/fleet_motion.gd")
func _initialize()->void:
	call_deferred("probe")

func probe()->void:
	var fx=preload("res://scripts/rush_fx.gd").new()
	root.add_child(fx)
	fx.player=Node3D.new()
	fx.add_child(fx.player)
	fx.camera=Camera3D.new()
	fx.add_child(fx.camera)
	for model in Motion.MODELS:
		var body=load("res://assets/models/traffic_"+model+".glb").instantiate()
		root.add_child(body)
		var motion=Motion.new(body)
		var r=motion.front.position.y
		assert(r>.28 and r<.42 and is_equal_approx(r,motion.rear.position.y))
		motion.advance(r*PI/2)
		motion.advance(0)
		assert(is_equal_approx(motion.front.rotation.x,-PI/2))
		assert(is_equal_approx(motion.rear.rotation.x,-PI/2))
		motion.advance(3*r*PI/2)
		assert(absf(motion.angle)<.00001)
		var actor={"active":true,"fx_decel":0.0}
		fx._collect_lamps(body,actor,false,false)
		assert(fx.lamp_entries.size()==2 and fx.lamp_entries[0].head!=fx.lamp_entries[1].head)
		for row in [[true,false,.45,.20,.07],[true,false,.46,.20,2.1],[true,true,0,1.5,.45],[false,true,1,0,0]]:
			actor.active=row[0]
			actor.fx_decel=row[2]
			fx._vehicle_lights(1,false,row[1])
			for item in fx.lamp_entries:
				assert(is_equal_approx(item.mat.emission_energy_multiplier,row[3 if item.head else 4]))
		fx.lamp_entries.clear()
		body.free()
		print(model," radius=",r," wheel and light checks PASS")
	fx.free()
	print("FLEET PASS")
	quit()
