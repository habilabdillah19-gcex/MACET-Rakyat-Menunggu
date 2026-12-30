extends SceneTree
func _initialize()->void:
	call_deferred("run_cases")

func run_cases()->void:
	for level in [1,10,20]:
		var crowd=preload("res://scripts/pedestrian_crowd.gd").new()
		root.add_child(crowd)
		crowd.setup(Vector3(100,2,-100),level,663)
		crowd.audio_enabled=false
		await physics_frame
		var actor=crowd.people.back().node
		if actor.skeleton==null or crowd.people.filter(func(p):return p.node.marshal!=null).size()!=1:
			quit(1)
			return
		var times:=[]
		var floor_error:=0.0
		var support_error:=0.0
		var samples:=0
		for tick in range(1800):
			var begin:=Time.get_ticks_usec()
			crowd.tick(1.0/30,{"position":crowd.center+Vector3(0,0,25),"velocity":Vector3.ZERO,"siren":tick>=900 and tick<950},0,1+int(tick>=900),true)
			times.append(Time.get_ticks_usec()-begin)
			if not actor.marshal.is_visible_in_tree() or actor.head.is_visible_in_tree():
				quit(2)
				return
			for i in range(2):
				if actor.swing_leg==i:continue
				var idx:int=actor.joints["Boot"+str(i)]
				var ankle:Vector3=actor.skeleton.to_global(actor.skeleton.get_bone_global_pose(idx).origin)
				floor_error=maxf(floor_error,absf(ankle.y-.065*actor.h-crowd.ground-crowd.center.y))
				support_error=maxf(support_error,ankle.distance_to(actor.anchors[i]))
				samples+=1
		times.sort()
		print("actors=",crowd.people.size()," samples=",samples," floor_error_m=",floor_error," support_error_m=",support_error," crossings=",crowd.counts.crossings," steps=",actor.step_count," tick_us p50/p95/p99=",[times[900],times[1710],times[1782]]," process_static_bytes=",OS.get_static_memory_usage())
		if samples<1800 or floor_error>.001 or support_error>.001 or crowd.counts.crossings==0 or actor.step_count==0:
			quit(3)
			return
		crowd.release_audio()
		crowd.queue_free()
		await process_frame
	print("MARSHAL_CROWD_OK")
	quit()
