extends SceneTree

func _initialize()->void:
	call_deferred("check_scenes")

func check_scenes()->void:
	for site in ["hospital_destination", "service_destination"]:
		for night in [false,true]:
			var facility:Node3D=load("res://assets/models/"+site+".glb").instantiate()
			root.add_child(facility)
			var before:=facility.get_child_count()
			preload("res://scripts/arrival_finish.gd").install(facility,1.0 if night else 0.0,night)
			assert(facility.get_child_count()==before+1)
			var details:=facility.get_child(-1)
			var parts:=details.find_children("*","MeshInstance3D",true,false)
			assert(parts.size()==7)
			var windows:=0
			var plants:=0
			for node in facility.find_children("*","MeshInstance3D",true,false):
				if String(node.name).begins_with("Glazed window"):
					assert(node.material_override!=null)
					assert(is_equal_approx(node.material_override.roughness,.105 if night else .19))
					windows+=1
				if String(node.name).begins_with("Icosphere"):
					assert(not node.visible)
					plants+=1
			assert(windows==36 and plants==8)
			for sign_name in ["Arrival signage","Building name"]:
				var sign:=facility.find_child(sign_name,true,false)
				assert(sign and sign.material_override.emission_enabled==night)
			print(site," night=",night," window panels=",windows," grouped detail meshes=",parts.size())
			facility.free()
	var trim:Node3D=load("res://assets/models/ambulance_trim.glb").instantiate()
	assert(trim.find_children("*","MeshInstance3D",true,false).size()==3)
	trim.free()
	print("ARRIVAL_FINISH_OK")
	quit()
