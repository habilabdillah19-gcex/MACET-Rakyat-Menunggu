extends Node3D
## Original finite crowd for the fictional destination apron only. No pedestrians on motorway.
## Author-defined navigable strips, crossing, stable snapshot avoidance and no spawning in view.
const Pose=preload("res://scripts/npc_pose.gd")
const CELL:=1.5
const RADIUS:=.29
const WALK_MIN:=3.4
const WALK_MAX:=5.05
const Z_MIN:=-9.8
const Z_MAX:=6.0
const CROSS_Z:=4.3
const CROSS_HALF:=.72
var people:Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
var center:=Vector3.ZERO
var ground:float=.05
var clock:float=0
var sim_tick:int=0
var quality:int=1
var nav_region:NavigationRegion3D
var nav_id:RID
var voice_pool:Array[AudioStreamPlayer3D]=[]
var voice_cursor:=0
var step_streams:Array[AudioStreamWAV]=[]
var reaction_stream:AudioStreamWAV
var breath_stream:AudioStreamWAV
var cloth_stream:AudioStreamWAV
var counts:Dictionary={"steps":0,"reactions":0,"crossings":0,"waits":0,"recoveries":0,"contacts":0,"audio_requests":0,"audio_played":0,"path_queries":0,"decision_updates":0,"reaction_types":{},"reaction_times":[],"max_penetration":0.0,"max_accel":0.0}
var signal_mesh:MeshInstance3D
var signal_mat:StandardMaterial3D
var enabled:=true
var paused:=false
var active_last:=false
var audio_enabled:=true
var crossing_owner:int=-1
var disturbance_until:float=0
var disturbance_pos:=Vector2.ZERO
var last_tick_us:int=0
var max_tick_us:int=0
var tick_us_sum:int=0
var active_ticks:int=0

func setup(origin:Vector3,level:int,seed_value:int)->void:
	center=origin;position=center
	rng.seed=seed_value+32791
	_build_navigation()
	_build_crossing()
	# 6, 12, 18 independent people by difficulty; both strips are outside the bay.
	var total:int=6+6*int(level>=8)+6*int(level>=15)
	for i in range(total):
		var walker:bool=i<total-1
		var side:float=-1 if i%2==0 else 1
		var slots:int=ceili(float(total-1)/2) if side<0 else floori(float(total-1)/2)
		var slot:int=i/2
		var loop_s:float=(_loop_length()*float(slot)/maxi(1,slots)+.37*(1 if side>0 else 0))
		var initial:Vector2=_loop_point(loop_s,side) if walker else Vector2(side*4.43,CROSS_Z)
		var goal:Vector2=_loop_point(loop_s+.65,side) if walker else initial
		var p:=Pose.new()
		add_child(p);p.position=Vector3(initial.x,ground,initial.y);p.build(seed_value*31+i*7919);p.hide()
		if not walker:p.equip_marshal()
		people.append({"id":i,"node":p,"p":initial,"v":Vector2.ZERO,"goal":goal,"side":side,"lane":absf(initial.x),"walker":walker,"loop_s":loop_s,"loop_v":0.0,
			"speed":rng.randf_range(.82,1.46),"accel":rng.randf_range(1.2,2.25),"turn":rng.randf_range(2.0,3.4),
			"caution":rng.randf_range(.25,.95),"sociability":rng.randf(),"delay":rng.randf_range(.22,1.22),
			"hearing":rng.randf_range(18,32),"fov":rng.randf_range(1.05,1.7),"emotion":0.0,"fatigue":rng.randf_range(0,.3),
			"state":"walk","memory":"","memory_until":0.0,"pending":"","reaction_due":0.0,"reacted":"","next_think":rng.randf_range(0,.28),
			"pause_until":0.0,"stuck":0.0,"last_goal_distance":INF,"cross_wanted":not walker,"cross_count":0,"cross_stage":0 if walker else 1,
			"group":i/4,"heading":atan2(-(goal-initial).x,-(goal-initial).y),"rendered":true,"pose_accum":0.0,"last_pos":initial,"balance":0.0})
	_build_audio()

func _build_navigation()->void:
	# One mesh with shared polygon boundaries: strip--crossing--strip.
	nav_region=NavigationRegion3D.new();nav_region.name="ApronWalkable"
	var mesh:=NavigationMesh.new()
	var verts:=PackedVector3Array()
	var cells:Array[Vector2]=[Vector2(-WALK_MAX,-WALK_MIN),Vector2(-WALK_MIN,WALK_MIN),Vector2(WALK_MIN,WALK_MAX)]
	var xs:Array[float]=[-WALK_MAX,-WALK_MIN,WALK_MIN,WALK_MAX]
	var zs:Array[float]=[Z_MIN,CROSS_Z-CROSS_HALF,CROSS_Z+CROSS_HALF,Z_MAX]
	for z in zs:
		for x in xs:verts.append(Vector3(x,ground,z))
	mesh.vertices=verts
	for iz in range(3):
		for ix in range(3):
			if ix==1 and iz!=1:continue
			var a:int=iz*4+ix
			mesh.add_polygon(PackedInt32Array([a,a+4,a+5,a+1]))
	nav_region.navigation_mesh=mesh
	add_child(nav_region)
	nav_id=get_world_3d().navigation_map

func _box(sz:Vector3,pos:Vector3,c:Color)->MeshInstance3D:
	var b:=MeshInstance3D.new();var m:=BoxMesh.new();m.size=sz;b.mesh=m;b.position=pos
	var mat:=StandardMaterial3D.new();mat.albedo_color=c;mat.roughness=.9;b.material_override=mat
	b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(b);return b

func _build_crossing()->void:
	for i in range(8):
		_box(Vector3(.55,.006,1.32),Vector3(-3.0+i*.86,ground+.004,CROSS_Z),Color("#c2c2af"))
	# Local pedestrian signal, not an actual mapped traffic light.
	_box(Vector3(.09,1.55,.09),Vector3(5.33,.80,CROSS_Z),Color("#454c50"))
	_box(Vector3(.23,.29,.18),Vector3(5.33,1.64,CROSS_Z),Color("#262c2e"))
	signal_mesh=_box(Vector3(.14,.14,.012),Vector3(5.33,1.65,CROSS_Z+.096),Color("#252d29"))
	signal_mat=signal_mesh.material_override
	signal_mat.emission_enabled=true
	signal_mat.emission_energy_multiplier=.55

func _sample(seed_value:int,kind:int)->AudioStreamWAV:
	var r:=RandomNumberGenerator.new();r.seed=seed_value
	var frames:int=2200 if kind==0 else 4800
	var bytes:=PackedByteArray();bytes.resize(frames*2)
	var last:float=0
	for i in range(frames):
		var t:float=float(i)/22050.0
		var env:float=exp(-t*(33 if kind==0 else 12))*minf(1,t*200)
		last=lerpf(last,r.randf_range(-1,1),.28 if kind==0 else .11)
		var v:float=(last*.7+sin(TAU*(92 if kind==0 else 180)*t)*.25)*env*.45
		bytes.encode_s16(i*2,int(clampf(v,-1,1)*32760))
	var wav:=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.mix_rate=22050;wav.data=bytes
	return wav

func _build_audio()->void:
	for i in range(4):step_streams.append(_sample(107+i,0))
	reaction_stream=_sample(357,1)
	breath_stream=_sample(729,2);cloth_stream=_sample(234,2)
	for i in range(4):
		var a:=AudioStreamPlayer3D.new();a.max_distance=12;a.unit_size=2;a.volume_db=-18;add_child(a);voice_pool.append(a)

func set_paused(value:bool)->void:
	paused=value
	if value:
		for a in voice_pool:a.stop()

func release_audio()->void:
	for a in voice_pool:
		a.stop();a.stream=null
	step_streams.clear();reaction_stream=null;breath_stream=null;cloth_stream=null

func _sound(p:Vector2,kind:int,listener:Vector3,wet:float)->void:
	counts.audio_requests+=1
	if not audio_enabled or paused or _world(p).distance_to(listener)>12:return
	var budget:int=[1,2,4][quality]
	for i in range(budget):
		var a:=voice_pool[(voice_cursor+i)%budget]
		if a.playing:continue
		a.position=Vector3(p.x,.35,p.y)
		a.stream=step_streams[rng.randi_range(0,3)] if kind==0 else (reaction_stream if kind==1 else (cloth_stream if kind==2 else breath_stream))
		a.pitch_scale=rng.randf_range(.92,1.08)*(1.0-.09*wet)
		a.volume_db=-19 if kind==0 else (-16 if kind==1 else -29)
		a.play();voice_cursor=(voice_cursor+i+1)%budget;counts.audio_played+=1;return

func _world(p:Vector2)->Vector3:
	return center+Vector3(p.x,ground,p.y)

func _cell(p:Vector2)->Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func _near(grid:Dictionary,p:Vector2)->Array:
	var result:Array=[]
	var c:Vector2i=_cell(p)
	for a in range(-1,2):
		for b in range(-1,2):result.append_array(grid.get(c+Vector2i(a,b),[]))
	return result

func _safe_area(p:Vector2)->bool:
	return p.y>=Z_MIN+.1 and p.y<=Z_MAX-.1 and absf(p.x)<=WALK_MAX-.12 and (absf(p.x)>=WALK_MIN+.12 or absf(p.y-CROSS_Z)<=CROSS_HALF-.12)

func _green()->bool:
	return fmod(clock,18.0)>=7.0 and fmod(clock,18.0)<14.0

func _cross_clear(body:Dictionary,p:Dictionary)->bool:
	var pos:Vector3=body.get("position",Vector3(0,0,1000))
	var v:Vector3=body.get("velocity",Vector3.ZERO)
	var gap:float=pos.distance_to(_world(Vector2(0,CROSS_Z)))
	# Gap accepted only for genuinely empty space or a safely receding vehicle.
	if gap<12:return false
	var toward:float=v.dot((_world(Vector2(0,CROSS_Z))-pos).normalized())
	return toward<=.02 or gap/maxf(toward,2.0)>(10.0/maxf(float(p.speed),.5)+3.0)

func _perceive(p:Dictionary,body:Dictionary,wet:float)->String:
	var pos:Vector3=body.get("position",Vector3(0,0,1000))
	var rel3:Vector3=pos-_world(p.p)
	var rel:=Vector2(rel3.x,rel3.z)
	var velocity:Vector3=body.get("velocity",Vector3.ZERO)
	var v:=Vector2(velocity.x,velocity.z)-Vector2(p.v)
	var dist:float=rel.length()
	var ttc:float=clampf(-rel.dot(v)/maxf(v.length_squared(),.001),0,8)
	var closest:float=(rel+v*ttc).length()
	var front:=Vector2(-sin(float(p.heading)),-cos(float(p.heading)))
	var seen:bool=dist<26 and (dist<4 or front.dot(rel.normalized())>cos(float(p.fov)))
	var hear:bool=dist<float(p.hearing)*(1.0-.30*wet)
	if clock<disturbance_until and Vector2(p.p).distance_to(disturbance_pos)<5.5:return "disturbance"
	if seen and ttc<2.2 and closest<2.2 and v.length()>1.0:return "near_miss"
	if seen and dist<12 and float(body.get("braking",0))>2.0:return "brake"
	if hear and bool(body.get("horn",false)):return "horn"
	if hear and bool(body.get("siren",false)):return "siren"
	if seen and dist<14 and rel.dot(v)<0:return "vehicle"
	if wet>.45:return "rain"
	return ""

func _react(p:Dictionary,cue:String,dt:float,body:Dictionary,wet:float)->void:
	if cue.is_empty():
		if clock>float(p.memory_until):p.reacted=""
		p.pending=""
	elif cue!=p.reacted:
		if p.pending!=cue:
			p.pending=cue;p.reaction_due=clock+float(p.delay)*(.55 if cue=="near_miss" else 1.0)
		if clock>=float(p.reaction_due):
			p.pending="";p.reacted=cue;p.memory=cue;p.memory_until=clock+3.5
			p.emotion=clampf(float(p.emotion)+(.65 if cue=="near_miss" else .28)*float(p.caution),0,1)
			p.pause_until=clock+.35+float(p.caution)*.7
			counts.reactions+=1
			counts.reaction_types[cue]=int(counts.reaction_types.get(cue,0))+1
			if counts.reaction_times.size()<120:counts.reaction_times.append(roundf(clock*100)/100)
			if cue!="rain":_sound(p.p,1,body.get("position",Vector3.ZERO),wet)
	p.emotion=move_toward(float(p.emotion),0.0,dt*.10)

# Stadium-shaped circulating walking routes. The two straights have opposite
# direction and physically separated centers. Rounded ends avoid instant turns.
const LOOP_R:=.52
const LOOP_TOP:=2.35
const LOOP_BOTTOM:=-8.75
const LOOP_X:=4.23
func _loop_length()->float:
	return 2.0*(LOOP_TOP-LOOP_BOTTOM)+TAU*LOOP_R

func _loop_point(s:float,side:float)->Vector2:
	var d:float=fposmod(s,_loop_length())
	var straight:float=LOOP_TOP-LOOP_BOTTOM
	var curve:float=PI*LOOP_R
	if d<straight:return Vector2(side*(LOOP_X-LOOP_R),LOOP_BOTTOM+d)
	d-=straight
	if d<curve:
		var a:float=d/LOOP_R;return Vector2(side*(LOOP_X-LOOP_R*cos(a)),LOOP_TOP+LOOP_R*sin(a))
	d-=curve
	if d<straight:return Vector2(side*(LOOP_X+LOOP_R),LOOP_TOP-d)
	d-=straight
	var a:float=d/LOOP_R
	return Vector2(side*(LOOP_X+LOOP_R*cos(a)),LOOP_BOTTOM-LOOP_R*sin(a))

func _plan(p:Dictionary,body:Dictionary)->void:
	var pos:Vector2=p.p
	var goal:Vector2=p.goal
	if bool(p.walker):
		p.goal=_loop_point(float(p.loop_s)+.65,float(p.side))
		return
	if pos.distance_to(goal)>.21:return
	if int(p.cross_stage)==1:
		if crossing_owner<0 and clock>=float(p.pause_until) and _green() and _cross_clear(body,p):
			crossing_owner=int(p.id);p.cross_stage=2
			p.goal=Vector2(-float(p.side)*4.43,CROSS_Z)
		else:
			p.state="wait";counts.waits+=1
		return
	if int(p.cross_stage)==2:
		p.side=-float(p.side);p.cross_stage=1;p.cross_count=int(p.cross_count)+1
		crossing_owner=-1;counts.crossings+=1
		p.pause_until=clock+2.0+float(p.sociability)*2.0

func _direction(p:Dictionary)->Vector2:
	var target:Vector2=p.goal
	var pos:Vector2=p.p
	# Direct routes inside a single convex walk strip or crossing are exact.
	# For other routes, NavigationServer returns a path across the authored mesh.
	if nav_id.is_valid() and NavigationServer3D.map_get_iteration_id(nav_id)>0:
		var path:PackedVector3Array=NavigationServer3D.map_get_path(nav_id,_world(pos),_world(target),true)
		counts.path_queries+=1
		if (pos.x*target.x<=0 and absf(pos.y-CROSS_Z)>CROSS_HALF*.7) and path.size()>1:
			for point in path:
				var q:=Vector2(point.x-center.x,point.z-center.z)
				if q.distance_to(pos)>.20:return (q-pos).normalized()
	return (target-pos).normalized()

func tick(dt:float,body:Dictionary,wet:float,new_quality:int,active:bool)->void:
	if paused or not enabled:return
	clock+=dt;sim_tick+=1;quality=clampi(new_quality,0,2)
	signal_mat.emission=Color("#44b66d") if _green() else Color("#c23b39")
	signal_mat.albedo_color=signal_mat.emission
	if not active:return
	var start_us:int=Time.get_ticks_usec()
	active_ticks+=1
	var grid:Dictionary={}
	for p in people:
		var c:Vector2i=_cell(p.p)
		if not grid.has(c):grid[c]=[]
		grid[c].append(p)
	var plans:Array[Dictionary]=[]
	var listener:Vector3=body.get("position",Vector3.ZERO)
	for p in people:
		var pos:Vector2=p.p;var old:Vector2=p.v
		var distance:float=listener.distance_to(_world(pos))
		var think_rate:float=.10 if distance<18 else (.25 if distance<40 else .55)
		think_rate*=1.4 if quality==0 else 1.0
		if clock>=float(p.next_think):
			p.next_think=clock+think_rate+rng.randf_range(0,.065)
			counts.decision_updates+=1
			_react(p,_perceive(p,body,wet),think_rate,body,wet)
			_plan(p,body)
			p.direction=_direction(p)
		var direction:Vector2=p.get("direction",(Vector2(p.goal)-pos).normalized())
		var goal_delta:Vector2=Vector2(p.goal)-pos
		var fatigue:float=float(p.fatigue)
		var pace:float=float(p.speed)*(1.0-.20*fatigue)*(1.0-.15*wet)
		if bool(p.walker):
			var station:float=float(p.loop_s)
			var prior_v:float=float(p.loop_v)
			var target_v:float=pace
			# Decelerate into rounded corners and anticipate the nearest person in the loop.
			var straight:float=LOOP_TOP-LOOP_BOTTOM
			var arc:float=PI*LOOP_R
			var ahead_station:float=fposmod(station+.45,_loop_length())
			if (ahead_station>=straight and ahead_station<straight+arc) or ahead_station>=2*straight+arc:
				target_v=minf(target_v,.88)
			for other in people:
				if other.id==p.id or not bool(other.walker) or other.side!=p.side:continue
				var gap:float=fposmod(float(other.loop_s)-station,_loop_length())
				if gap<3.0:
					target_v=minf(target_v,maxf(0.0,float(other.loop_v)+(gap-.88)*1.5))
					if p.group==other.group and float(p.sociability)>.65 and gap<1.8:
						target_v=minf(target_v,maxf(.3,float(other.loop_v)+.10))
			if clock<float(p.pause_until):target_v=0.0
			var nv:float=move_toward(prior_v,target_v,float(p.accel)*dt)
			var new_s:float=fposmod(station+(nv+prior_v)*.5*dt,_loop_length())
			var candidate:Vector2=_loop_point(new_s,float(p.side))
			plans.append({"p":p,"candidate":candidate,"v":(candidate-pos)/dt,"old":old,"loop_s":new_s,"loop_v":nv})
			continue
		var remaining:float=goal_delta.x
		var target_x:float=signf(remaining)*minf(pace,sqrt(maxf(0.0,2.0*float(p.accel)*maxf(0.0,absf(remaining)-.075))))
		if clock<float(p.pause_until) and int(p.cross_stage)!=2:target_x=0.0
		var step_v:float=move_toward(old.x,target_x,float(p.accel)*dt)
		var step:float=(old.x+step_v)*.5*dt
		if absf(remaining)<.075:step_v=move_toward(old.x,0.0,float(p.accel)*dt);step=(old.x+step_v)*.5*dt
		var candidate:Vector2=Vector2(pos.x+step,pos.y)
		var next_v:=Vector2(step_v,0)
		if not _safe_area(candidate):candidate=pos;next_v=Vector2.ZERO
		plans.append({"p":p,"candidate":candidate,"v":next_v,"old":old})
	# Deterministic reservation against uncommitted and committed neighbors, no warp.
	for plan in plans:
		var p:Dictionary=plan.p
		var pos:Vector2=p.p;var candidate:Vector2=plan.candidate
		for other in _near(grid,pos):
			if other.id==p.id:continue
			if candidate.distance_to(other.p)<RADIUS*2 and candidate.distance_to(other.p)<pos.distance_to(other.p):
				candidate=pos;break
		if bool(p.walker):
			if candidate!=pos:
				p.loop_s=plan.loop_s;p.loop_v=plan.loop_v
			else:p.loop_v=0.0
		var old:Vector2=plan.old
		var actual:Vector2=(candidate-pos)/maxf(dt,.00001)
		p.p=candidate;p.v=actual
		counts.max_accel=maxf(float(counts.max_accel),(actual-old).length()/maxf(dt,.00001))
		p.fatigue=clampf(float(p.fatigue)+dt*(.0007 if actual.length()>.25 else -.002),0,1)
		if actual.length()<.035 and Vector2(p.goal).distance_to(candidate)>.42 and clock>float(p.pause_until) and p.state!="wait" and (not bool(p.walker) or float(p.loop_v)>.1):
			p.stuck=float(p.stuck)+dt
			if float(p.stuck)>2.5:
				p.stuck=0.0;counts.recoveries+=1
				if int(p.cross_stage)!=2:
					if bool(p.walker):
						# Requery the next reachable point without teleporting.
						p.next_think=clock
		else:p.stuck=0.0
		if actual.length()>.04:
			p.heading=rotate_toward(float(p.heading),atan2(-actual.x,-actual.y),float(p.turn)*dt)
		p.state="cross" if int(p.cross_stage)==2 else ("wait" if int(p.cross_stage)==1 and actual.length()<.04 else ("walk" if actual.length()>.06 else "idle"))
		var node:Node3D=p.node
		node.position=Vector3(candidate.x,ground,candidate.y);node.rotation.y=float(p.heading)
		var distance:float=listener.distance_to(_world(candidate))
		node.visible=distance<100
		var pose_rate:int=1 if distance<45 else (2 if distance<65 else 4)
		if quality==0 and distance>=45:pose_rate*=2
		p.pose_accum=float(p.pose_accum)+dt
		if node.visible and ((sim_tick+int(p.id))%pose_rate==0 or not node.initialized):
			var gaze:float=0.0
			if float(p.emotion)>.05:
				var d:Vector3=listener-_world(candidate)
				gaze=clampf(wrapf(atan2(-d.x,-d.z)-float(p.heading),-PI,PI),-.65,.65)
			elif float(p.sociability)>.65:
				for other in _near(grid,candidate):
					if other.id!=p.id and Vector2(other.p).distance_to(candidate)<1.5:
						var d:Vector2=Vector2(other.p)-candidate
						gaze=clampf(wrapf(atan2(-d.x,-d.y)-float(p.heading),-PI,PI),-.4,.4);break
			var a:=Vector3((actual.x-old.x)/dt,0,(actual.y-old.y)/dt)
			p.balance=move_toward(float(p.balance),0.0,dt*.7)
			if node.update_pose(float(p.pose_accum),Vector3(actual.x,0,actual.y),a,maxf(float(p.emotion),float(p.balance)),float(p.fatigue),gaze,quality,center.y+ground):
				counts.steps+=1;_sound(candidate,0,listener,wet)
				if node.step_count%5==0 and actual.length()>.75 and distance<5.0:_sound(candidate,2,listener,wet)
			if distance<3.0 and floori(node.phase/TAU)!=floori(float(p.get("prior_phase",0.0))/TAU):_sound(candidate,3,listener,wet)
			p.prior_phase=node.phase
			p.pose_accum=0.0
		elif not node.visible:p.pose_accum=0.0
	for i in range(people.size()):
		for j in range(i+1,people.size()):
			var gap:float=Vector2(people[i].p).distance_to(people[j].p)
			counts.max_penetration=maxf(float(counts.max_penetration),maxf(0,RADIUS*2-gap))
	last_tick_us=Time.get_ticks_usec()-start_us
	max_tick_us=maxi(max_tick_us,last_tick_us)
	tick_us_sum+=last_tick_us

func collision(sample_from:Vector3,sample_to:Vector3,length:float,width:float,speed:float)->Dictionary:
	# Swept point vs axis-aligned body in the same model as service traffic contact.
	var local_to:Vector3=sample_to-center
	var local_from:Vector3=sample_from-center
	if minf(local_from.z,local_to.z)>Z_MAX+length or maxf(local_from.z,local_to.z)<Z_MIN-length:return {}
	for p in people:
		var q:Vector2=p.p
		var left:float=minf(local_from.x,local_to.x)-width*.5-RADIUS
		var right:float=maxf(local_from.x,local_to.x)+width*.5+RADIUS
		var front:float=minf(local_from.z,local_to.z)-length*.5-RADIUS
		var back:float=maxf(local_from.z,local_to.z)+length*.5+RADIUS
		if q.x>=left and q.x<=right and q.y>=front and q.y<=back:
			return {"id":p.id,"position":_world(q)+Vector3.UP*.75,"speed":speed}
	return {}

func report_contact(id:int,strength:float,body:Dictionary,wet:float)->void:
	counts.contacts+=1
	var p:Dictionary=people[id]
	disturbance_pos=p.p;disturbance_until=clock+3.5
	p.emotion=1.0;p.memory="contact";p.memory_until=clock+8;p.pause_until=clock+1.4
	p.balance=clampf(strength*.1,.1,1.0)
	var direction:Vector3=_world(p.p)-Vector3(body.get("position",_world(p.p)+Vector3.BACK))
	if direction.length()<.001:direction=Vector3.BACK
	p.node.react_impact(direction,strength)
	if not bool(p.walker):
		p.goal=Vector2(float(p.side)*4.43,CROSS_Z)
		p.cross_stage=1 if absf(Vector2(p.p).x)>WALK_MIN else 2
	p.next_think=clock
	_sound(p.p,1,body.get("position",Vector3.ZERO),wet)
