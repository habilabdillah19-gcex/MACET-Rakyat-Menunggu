extends SceneTree

func _initialize()->void:
	call_deferred("probe")

func probe()->void:
	for bike in [false,true]:
		var path:="cruiser" if bike else "carry"
		var cab:Node3D=load("res://assets/models/"+path+"_cockpit.glb").instantiate()
		root.add_child(cab)
		var mirrors:=cab.find_children("MirrorSurface*","MeshInstance3D",true,false)
		var anchors:=[]
		for m in mirrors:anchors.append(m.global_transform)
		assert(mirrors.size()==(2 if bike else 3))
		var detail:=preload("res://scripts/cockpit_detail.gd").new()
		detail.install(cab,bike)
		assert(detail.sleeves.size()==2)
		assert(detail.wheel.find_children("Grip *","MeshInstance3D",true,false).size()>2)
		var ticks:=cab.find_children("Speed tick*" if bike else "Speed gauge tick*","MeshInstance3D",true,false)
		assert(ticks.size()==(16 if bike else 17))
		var rpm_ticks:=cab.find_children("Tachometer tick*","MeshInstance3D",true,false)
		var worst:=0.0
		for j in range(ticks.size()):
			var kmh:=float(j)*10
			detail.speed_rig.rotation.z=deg_to_rad(-kmh*1.3)
			detail.instruments(kmh,0.0)
			var axis:Vector3=detail.pointer.global_basis.y.normalized()
			var ref:Vector3=ticks[j].position-detail.speed_center
			worst=maxf(worst,rad_to_deg(axis.angle_to(ref.slide(detail.normal))))
		if bike:
			assert(rpm_ticks.size()==13)
			for j in range(13):
				detail.instruments(0.0,j*8000.0/12)
				var ref:Vector3=rpm_ticks[j].position-detail.rpm_center
				worst=maxf(worst,rad_to_deg(detail.tach.basis.y.angle_to(ref.slide(detail.normal))))
		print(path," max tick error degrees=",worst)
		assert(worst<.05)
		for i in range(-20,21):
			detail.steer(i/20.0)
			for k in range(2):
				var arm:Transform3D=detail.wheel.transform*detail.sleeves[k].transform
				assert((arm*(Vector3.DOWN*.5)).distance_to(detail.elbows[k])<.0001)
				assert((arm*(Vector3.UP*.5)).distance_to(detail.wheel.transform*detail.wrists[k])<.0001)
			for j in range(mirrors.size()):assert(mirrors[j].global_transform==anchors[j])
		cab.free()
	print("CONTROLS_PROBE_OK")
	quit()
