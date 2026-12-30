extends SceneTree
func _initialize()->void:
	call_deferred("probe")

func probe()->void:
	var actor=preload("res://scripts/npc_pose.gd").new()
	root.add_child(actor)
	actor.build(663)
	actor.equip_marshal()
	if not actor.skeleton:
		quit(1)
		return
	var stream:=FileAccess.open("user://marshal.jsonl",FileAccess.WRITE)
	print(ProjectSettings.globalize_path("user://marshal.jsonl"))
	var worst:=0.0
	var min_y:=INF
	for tick in range(360):
		var quality:=0 if tick<30 or tick>=330 else (1 if tick<180 else 2)
		var speed:=clampf(minf(tick-30,300-tick)*.06,0,1.2)
		actor.position.z-=speed/30
		actor.update_pose(1.0/30,Vector3.FORWARD*speed,Vector3.ZERO,.1,.15,.25,quality,0)
		if actor.marshal.visible!=(quality>0) or actor.torso.visible!=(quality==0):
			quit(2)
			return
		if quality==0:continue
		var frame:={}
		for key in actor.joints:
			var index:int=actor.joints[key]
			var delta:Transform3D=actor.skeleton.get_bone_global_pose(index)*actor.skeleton.get_bone_global_rest(index).affine_inverse()
			var values:=[]
			for v in [delta.basis.x,delta.basis.y,delta.basis.z,delta.origin]:
				values.append([v.x,v.y,v.z])
			frame[key]=values
		stream.store_line(JSON.stringify(frame))
		for i in range(2):
			var idx:int=actor.joints["Boot"+str(i)]
			var ankle:Vector3=actor.skeleton.to_global(actor.skeleton.get_bone_global_pose(idx).origin)
			min_y=minf(min_y,ankle.y-.065*actor.h)
			if actor.swing_leg!=i:worst=maxf(worst,ankle.distance_to(actor.anchors[i]))
	stream.close()
	print("seed=663 bones=",actor.skeleton.get_bone_count()," steps=",actor.step_count," support_error_m=",worst," min_sole_m=",min_y)
	quit(0 if actor.step_count>5 and worst<.001 and abs(min_y)<.001 else 3)
