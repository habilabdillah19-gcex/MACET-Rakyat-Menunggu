extends SceneTree

func _initialize()->void:
	call_deferred("verify")

func verify()->void:
	for phase in ["night","day","dusk"]:
		var host:=Node3D.new()
		root.add_child(host)
		var scene:=preload("res://scripts/jakarta.gd").new()
		scene.setup(host,phase,1.0 if phase=="night" else 0.0)
		var windows:=0
		var rows:=0
		for item in host.get_node("JakartaScenery").get_children():
			if String(item.name).ends_with("Office glass"):
				windows+=1
				var m:StandardMaterial3D=item.material_override
				assert(m!=null and m.albedo_texture!=null and m.emission_texture!=null)
				assert(m.emission_enabled==(phase!="day"))
				assert(is_equal_approx(m.roughness,.17 if phase=="night" else .29))
			if String(item.name).ends_with("Canopy"):
				rows+=1
				assert(item.visibility_range_end>0)
		assert(windows==8 and rows==7)
		assert(scene.anchors.size()==(0 if phase=="day" else 54))
		assert(scene.lights.size()==(0 if phase=="day" else 4))
		var peak:=0
		for station in range(-98,800,2):
			var p:=Vector3(0,0,-station)
			scene.follow(p)
			var expected:=0
			for anchor in scene.anchors:
				assert(absf(anchor.y-7.955)<.015)
				if p.distance_to(anchor)<30:expected+=1
			var visible:=0
			for lamp in scene.lights:
				if lamp.visible:
					assert(lamp.position in scene.anchors and lamp.light_energy>=0)
					visible+=1
			assert(visible==expected)
			peak=maxi(peak,visible)
		print(phase," anchors=",scene.anchors.size()," peak lights=",peak," facade groups=",windows)
		host.free()
	print("DISTRICT_PROBE_OK")
	quit()
