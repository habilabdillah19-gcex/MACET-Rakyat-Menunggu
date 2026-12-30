extends Node3D
## Low-cost procedural humanoid. Bone segments are driven by a two-bone IK solver.
## Ground is a flat, measured apron; planted anchors are world-space.
var skin:StandardMaterial3D
var shirt:StandardMaterial3D
var trousers:StandardMaterial3D
var shoe:StandardMaterial3D
var hair:StandardMaterial3D
var torso:MeshInstance3D
var pelvis:MeshInstance3D
var head:MeshInstance3D
var hair_mesh:MeshInstance3D
var neck:MeshInstance3D
var thighs:Array[MeshInstance3D]=[]
var shins:Array[MeshInstance3D]=[]
var shoes:Array[MeshInstance3D]=[]
var upper_arms:Array[MeshInstance3D]=[]
var forearms:Array[MeshInstance3D]=[]
var hands:Array[MeshInstance3D]=[]
var anchors:Array[Vector3]=[]
var swing_from:=Vector3.ZERO
var swing_to:=Vector3.ZERO
var swing_leg:int=-1
var swing_clock:float=0
var swing_duration:float=.25
var last_leg:int=1
var step_count:int=0
var stride:float=.56
var phase:float=0
var gait_phase:float=0
var body_style:float=1.0
var h:float=1.0
var lean:float=0
var planted_error:float=0
var last_foot_audio:bool=false
var impact_tilt:=Vector2.ZERO
var max_leg_reach:float=0.0
var breath_phase:float=0.0
var detail:int=1
var last_pos:=Vector3.ZERO
var initialized:=false

func _material(c:Color,rough:float=.86)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.roughness=rough
	return m

func _sphere(m:Material,size:Vector3)->MeshInstance3D:
	var s:=SphereMesh.new()
	s.radius=.5;s.height=1;s.radial_segments=8;s.rings=4
	var n:=MeshInstance3D.new()
	n.mesh=s;n.scale=size;n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _segment(m:Material,width:float)->MeshInstance3D:
	return _sphere(m,Vector3(width,1,width))

func build(seed_value:int)->void:
	var rng:=RandomNumberGenerator.new();rng.seed=seed_value
	h=rng.randf_range(.9,1.08)
	stride=rng.randf_range(.48,.66)
	phase=rng.randf_range(0,TAU);gait_phase=phase
	body_style=rng.randf_range(.92,1.12)
	skin=_material([Color("#ad795c"),Color("#d6a680"),Color("#8e5f48"),Color("#c18b68")][rng.randi_range(0,3)])
	shirt=_material([Color("#547182"),Color("#b9a76c"),Color("#855b57"),Color("#687f65"),Color("#ded7c2"),Color("#4a4a62")][rng.randi_range(0,5)])
	trousers=_material([Color("#303e48"),Color("#42444a"),Color("#645746")][rng.randi_range(0,2)])
	shoe=_material(Color("#302d2b"));hair=_material(Color("#292622"))
	pelvis=_sphere(trousers,Vector3(.32,.24,.24)*h)
	torso=_sphere(shirt,Vector3(.40*body_style,.53,.26*body_style)*h)
	neck=_sphere(skin,Vector3(.12,.18,.12)*h)
	head=_sphere(skin,Vector3(.20,.245,.21)*h)
	hair_mesh=_sphere(hair,Vector3(.21,.13,.22)*h)
	# Very cheap planted-foot contact shadow; high tier also enables selected mesh shadows.
	var contact:=MeshInstance3D.new()
	var plane:=PlaneMesh.new();plane.size=Vector2(.72,.64)*h;contact.mesh=plane
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/textures/contact_shadow.png")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	contact.material_override=mat;contact.position.y=.004
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	for i in range(2):
		thighs.append(_segment(trousers,.16*h));shins.append(_segment(trousers,.12*h))
		shoes.append(_sphere(shoe,Vector3(.14,.13,.25)*h))
		upper_arms.append(_segment(shirt,.12*h));forearms.append(_segment(skin,.085*h))
		hands.append(_sphere(skin,Vector3(.085,.12,.08)*h))
		anchors.append(Vector3.ZERO)

func _limb(n:MeshInstance3D,a:Vector3,b:Vector3,w:float)->void:
	var d:Vector3=b-a
	n.position=(a+b)*.5
	n.basis=Basis(Quaternion(Vector3.UP,d.normalized())).scaled(Vector3(w,maxf(d.length()+.045,.02),w)) if d.length()>.001 else Basis.IDENTITY.scaled(Vector3(w,.02,w))

func _local_foot(i:int)->Vector3:
	return Vector3((-.115 if i==0 else .115)*h,.065*h,.0)

func react_impact(direction:Vector3,strength:float)->void:
	var local:Vector3=global_basis.inverse()*direction.normalized()
	impact_tilt=Vector2(local.z,-local.x)*clampf(strength*.045,.04,.30)

func update_pose(dt:float,vel:Vector3,accel:Vector3,emotion:float,fatigue:float,look:float,quality:int,ground:float)->bool:
	last_foot_audio=false
	var shadow_mode:int=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if torso.cast_shadow!=shadow_mode:
		torso.cast_shadow=shadow_mode;head.cast_shadow=shadow_mode;pelvis.cast_shadow=shadow_mode
	var pace:float=vel.length()
	phase+=dt*(1.35+pace*.55)
	gait_phase+=pace*dt/maxf(stride*2,.1)*TAU
	if not initialized:
		for i in range(2):
			anchors[i]=to_global(_local_foot(i));anchors[i].y=ground+.065*h
		initialized=true
		last_pos=global_position
	var forward:Vector3=-global_basis.z.normalized()
	var hip_y:float=(.855-.035*fatigue-.023*emotion)*h
	# Replant when the support position approaches the leg reach limit.
	if swing_leg<0:
		var best:int=-1;var distance:float=0
		for i in range(2):
			var nominal:Vector3=to_global(_local_foot(i))
			var gap:float=Vector2(anchors[i].x-nominal.x,anchors[i].z-nominal.z).length()
			var threshold:float=.19*h if pace>.12 else .12*h
			if gap>threshold and gap>distance:
				best=i;distance=gap
		if best>=0:
			swing_leg=best;swing_clock=0;swing_duration=clampf(.29-pace*.04,.19,.30)
			swing_from=anchors[best]
			swing_to=to_global(_local_foot(best))+forward*minf(stride*.43,pace*swing_duration*.8)
			swing_to.y=ground+.065*h
	var feet:Array[Vector3]=anchors.duplicate()
	if swing_leg>=0:
		swing_clock+=dt
		var t:float=clampf(swing_clock/swing_duration,0,1)
		var s:float=t*t*(3-2*t)
		feet[swing_leg]=swing_from.lerp(swing_to,s)+Vector3.UP*sin(PI*t)*(.095+pace*.025)*h
		if t>=1:
			anchors[swing_leg]=swing_to;feet[swing_leg]=swing_to
			last_leg=swing_leg;swing_leg=-1;step_count+=1;last_foot_audio=pace>.10
	# Lower pelvis just enough to keep both legs within their summed reach.
	for i in range(2):
		var f:Vector3=to_local(feet[i])
		var x:float=f.x-(-.115 if i==0 else .115)*h
		var horizontal:float=sqrt(x*x+f.z*f.z)
		var reach:float=.86*h
		var limit:float=f.y+sqrt(maxf(.04,reach*reach-horizontal*horizontal))
		hip_y=minf(hip_y,limit-.01*h)
	impact_tilt=impact_tilt.move_toward(Vector2.ZERO,dt*.36)
	lean=lerpf(lean,clampf(accel.dot(forward)*.035,-.12,.12)+pace*.025,minf(1,dt*5))
	var bob:float=sin(gait_phase*2)*.008*h if pace>.1 else sin(phase)*.004*h
	var sway:float=sin(gait_phase)*minf(.025,pace*.018)*h
	pelvis.position=Vector3(sway,hip_y+bob,0)
	pelvis.rotation.y=sin(gait_phase)*.035*minf(pace,1.0)
	torso.position=Vector3(sway*.7,hip_y+.30*h+bob,-lean*.14)
	torso.rotation=Vector3(-lean-.04*fatigue+impact_tilt.x,-pelvis.rotation.y,emotion*.025+impact_tilt.y)
	torso.scale.z=.26*body_style*h*(1.0+.018*sin(phase))
	neck.position=Vector3(sway*.3,hip_y+.58*h+bob,-lean*.13)
	head.position=neck.position+Vector3(0,.13*h,0)
	head.rotation.y=clampf(look,-.65,.65)
	hair_mesh.position=head.position+Vector3(0,.07*h,.005*h)
	var gait_swing:float=sin(gait_phase)*minf(pace*.13,.23)
	var detailed:=marshal!=null and quality>0
	if marshal and marshal.visible!=detailed:
		marshal.visible=detailed
		for part in simple_parts:part.visible=not detailed
	if detailed:
		_joint("Hip",pelvis.position,Basis.from_euler(pelvis.rotation))
		_joint("Chest",pelvis.position,Basis.from_euler(torso.rotation))
		_joint("Head",neck.position,Basis.from_euler(head.rotation))
	for i in range(2):
		var side:float=-1 if i==0 else 1
		var hip:Vector3=Vector3(side*.115*h,pelvis.position.y,0)
		var ankle:Vector3=to_local(feet[i])
		var d:Vector3=ankle-hip
		var upper:float=.43*h;var lower:float=.43*h
		max_leg_reach=maxf(max_leg_reach,d.length()/(upper+lower))
		var len:float=clampf(d.length(),.10,upper+lower-.001)
		var axis:Vector3=d.normalized()
		var pole:Vector3=Vector3.FORWARD-axis*Vector3.FORWARD.dot(axis)
		if pole.length()<.01:pole=Vector3.RIGHT
		var knee:Vector3=hip+axis*(len*.5)+pole.normalized()*sqrt(maxf(0,upper*upper-len*len*.25))
		_limb(thighs[i],hip,knee,.155*h);_limb(shins[i],knee,ankle,.115*h)
		shoes[i].position=ankle+Vector3(0,.005,-.045*h)
		shoes[i].rotation.y=0.0
		var shoulder:=Vector3(side*.215*h,hip_y+.48*h+bob,0)
		var arm_swing:float=gait_swing*side
		var elbow:=shoulder+Vector3(side*.035,-.255*h,arm_swing*.65+emotion*.025)
		var hand:=elbow+Vector3(-side*.018,-.235*h,arm_swing*.55-emotion*.085)
		_limb(upper_arms[i],shoulder,elbow,.12*h);_limb(forearms[i],elbow,hand,.085*h)
		hands[i].position=hand
		if detailed:
			var suffix:=str(i)
			_segment_pose("Thigh"+suffix,hip,knee,.43)
			_segment_pose("Shin"+suffix,knee,ankle,.43)
			_joint("Boot"+suffix,ankle,Basis.IDENTITY)
			_segment_pose("Arm"+suffix,shoulder,elbow,.255)
			_segment_pose("Sleeve"+suffix,elbow,hand,.235)
			_joint("Palm"+suffix,hand,Basis(Quaternion(Vector3.DOWN,(hand-elbow).normalized())))
		elif quality==0:
			forearms[i].hide();hands[i].hide();_limb(upper_arms[i],shoulder,hand,.105*h)
		else:
			forearms[i].show();hands[i].show()
		# Check the actual planted ankle against its persistent world anchor.
		if swing_leg!=i:planted_error=maxf(planted_error,to_global(ankle).distance_to(anchors[i]))
	last_pos=global_position
	return last_foot_audio

# Optional skinned crossing attendant. No second locomotion clock.
var marshal:Node3D
var skeleton:Skeleton3D
var joints:Dictionary={}
var simple_parts:Array[Node3D]=[]

func equip_marshal()->void:
	var path:="res://assets/models/Damar.glb"
	if not ResourceLoader.exists(path):return
	var scene:=load(path) as PackedScene
	if not scene:return
	var model:=scene.instantiate() as Node3D
	var rig:Skeleton3D
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:
		model.free()
		return
	rig=rigs[0]
	for name_key in ["Hip","Chest","Head","Thigh0","Thigh1","Shin0","Shin1","Boot0","Boot1","Arm0","Arm1","Sleeve0","Sleeve1","Palm0","Palm1"]:
		var index:=rig.find_bone(name_key)
		if index<0:
			model.free()
			return
		joints[name_key]=index
	for child in get_children():
		if child is MeshInstance3D and not child.mesh is PlaneMesh:simple_parts.append(child)
	marshal=model
	skeleton=rig
	add_child(model)
	model.scale=Vector3.ONE*h
	model.hide()

func _joint(key:String,point:Vector3,rotation_delta:Basis)->void:
	var index:int=joints[key]
	var rest:=skeleton.get_bone_global_rest(index)
	skeleton.set_bone_global_pose(index,Transform3D(rotation_delta*rest.basis,point/h))

func _segment_pose(key:String,start:Vector3,finish:Vector3,length_m:float)->void:
	var delta:=finish-start
	var turn:=Basis(Quaternion(Vector3.DOWN,delta.normalized()))
	_joint(key,start,turn*Basis.from_scale(Vector3(1,delta.length()/(length_m*h),1)))
