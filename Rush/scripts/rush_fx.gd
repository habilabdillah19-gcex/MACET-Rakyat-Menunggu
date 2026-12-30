extends Node3D
## Presentation only. No writes into physics, NPC movement, scoring or lane assist.
const SCREEN_SHADER=preload("res://scripts/rush_screen_fx.gdshader")
const Drive=preload("res://scripts/drive_model.gd")
var intensity:float=1.0
var quality_mode:int=0 # 0 Auto, 1 Low, 2 Medium, 3 High
var quality_tier:int=1
var adaptive_clock:float=0.0
var quality_stable:float=0.0
var avg_fps:float=60.0
var effect_rng:=RandomNumberGenerator.new()
var impact_bank:Dictionary={}
var lamp_entries:Array[Dictionary]=[]
var light_pool:Array[MeshInstance3D]=[]
var light_clock:float=0.0
var road_shake:float=0.0
var engine_load:float=0.0
var fov_delta:float=0.0
var camera:Camera3D
var engine:AudioStreamPlayer
var player:Node3D
var hud_layer:int=10
var bike:=false
var reduced_motion:=false
var screen:ColorRect
var screen_mat:ShaderMaterial
var warning_halos:Array[MeshInstance3D]=[]
var emitter_materials:Array[StandardMaterial3D]=[]
var cabin_bounce:OmniLight3D
var tire_smoke:GPUParticles3D
var burst:GPUParticles3D
var marks:Array[MeshInstance3D]=[]
var next_mark:=0
var mark_clock:=0.0
var yaw_input:=0.0
var slip:=0.0
var rpm:=900.0
var gear:=1
var speed01:=0.0
var risk_strength:=0.0
var impact_strength:=0.0
var time:=0.0
var warning_active:=false
var base_fov:=95.0
var base_position:=Vector3.ZERO
var base_rotation:=Vector3.ZERO
var wind:AudioStreamPlayer
var squeal:AudioStreamPlayer
var shift_fx:AudioStreamPlayer
var impact_fx:AudioStreamPlayer
var tension_fx:AudioStreamPlayer
var alert_fx:AudioStreamPlayer
var road_fx:AudioStreamPlayer
var alert_cooldown:float=0.0
var traffic_pool:Array[AudioStreamPlayer3D]=[]
var traffic_ids:Array[int]=[]
var tension:=0.0
var pulse_clock:=0.0
var near_latched:=false
var last_effects:Dictionary={}
var paused:=false
var ended:=false
var smoke_active:=false
var effects_count:=0

func _wav(name:String,loop:bool=false)->AudioStreamWAV:
	var sample:AudioStreamWAV=load("res://assets/audio/fx/"+name+".wav").duplicate()
	if loop:
		sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sample.loop_end=int(sample.get_length()*sample.mix_rate)
	return sample

func _sound(name:String,loop:bool=false)->AudioStreamPlayer:
	var n:=AudioStreamPlayer.new()
	n.stream=_wav(name,loop)
	n.volume_db=-70.0
	add_child(n)
	return n

func setup(c:Camera3D,p:Node3D,e:AudioStreamPlayer,is_bike:bool)->void:
	camera=c;player=p;engine=e;bike=is_bike
	effect_rng.seed=27111+int(bike)
	reduced_motion=OS.get_cmdline_user_args().has("--reduced-motion")
	engine.stop()
	engine.stream=_wav("bike_engine" if bike else "van_engine",true)
	engine.volume_db=-16.0
	engine.play()
	wind=_sound("wind",true)
	squeal=_sound("squeal",true)
	shift_fx=_sound("shift")
	impact_fx=_sound("impact")
	for material in ["metal","plastic","rubber"]:
		impact_bank[material]=[]
		for k in range(3):impact_bank[material].append(_wav("impact_"+material+"_"+str(k)))
	tension_fx=_sound("tension")
	alert_fx=_sound("alert")
	road_fx=_sound("impact_rubber_0")
	camera.doppler_tracking=Camera3D.DOPPLER_TRACKING_PHYSICS_STEP
	for i in range(4):
		var source:=AudioStreamPlayer3D.new()
		source.stream=_wav("traffic",true)
		source.unit_size=4.0
		source.max_distance=30.0
		source.volume_db=-23.0
		source.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		add_child(source)
		traffic_pool.append(source)
		traffic_ids.append(-1)
	var layer:=CanvasLayer.new()
	layer.layer=0
	add_child(layer)
	screen=ColorRect.new()
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_mat=ShaderMaterial.new()
	screen_mat.shader=SCREEN_SHADER
	screen.material=screen_mat
	layer.add_child(screen)
	screen.hide()
	tire_smoke=_particles(false)
	burst=_particles(true)
	for i in range(64):
		var mark:=MeshInstance3D.new()
		var shape:=BoxMesh.new()
		shape.size=Vector3(.09,.004,.65)
		mark.mesh=shape
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(.025,.024,.022,.60)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness=1.0
		mark.material_override=mat
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		mark.hide()
		marks.append(mark)
	# Selective bloom: local additive halos only around abstract light emitters.
	# Billboard shader fallback works without the expensive full-scene HDR glow pass.
	for i in range(2):
		var halo:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(.68,.68)
		halo.mesh=quad
		var mat:=ShaderMaterial.new()
		var shader:=Shader.new()
		shader.code="""shader_type spatial; render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform vec4 tint: source_color = vec4(.1,.4,1.,1.);
uniform float strength=0.;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){float r=length(UV-.5)*2.; ALBEDO=tint.rgb; ALPHA=pow(max(0.,1.-r),3.)*strength;}"""
		mat.shader=shader
		mat.set_shader_parameter("tint",Color(.08,.35,1.0) if bike else Color(1.0,.26,.1))
		halo.material_override=mat
		halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(halo)
		var lamp_name:String=["WarningLensLeft","WarningLensRight"][i] if bike else ["Safety light","Safety light001"][i]
		var lamp:MeshInstance3D=p.find_child(lamp_name,true,false) as MeshInstance3D
		if lamp==null and not bike:
			var lamps:=p.find_children("Safety light*","MeshInstance3D",true,false)
			if lamps.size()>i:lamp=lamps[i]
		halo.position=p.to_local(lamp.global_position) if lamp!=null else Vector3(-.37 if i==0 else .37,1.20 if bike else 2.27,-.787 if bike else 0)
		if lamp!=null and not bike:
			var original:Material=lamp.get_active_material(0)
			if original is StandardMaterial3D:
				var emissive:StandardMaterial3D=original.duplicate()
				emissive.emission_enabled=true
				emissive.emission=Color(1.0,.14,.04)
				emissive.emission_energy_multiplier=.06
				lamp.set_surface_override_material(0,emissive)
				emitter_materials.append(emissive)
		halo.hide()
		warning_halos.append(halo)
	for j in range(12):
		var h:=_make_light_halo()
		add_child(h)
		h.hide()
		light_pool.append(h)
	if not bike:
		cabin_bounce=OmniLight3D.new()
		cabin_bounce.light_color=Color(1,.18,.08)
		cabin_bounce.omni_range=3.0
		cabin_bounce.light_energy=0
		p.add_child(cabin_bounce)
		cabin_bounce.position=Vector3(0,1.75,-1.5)

func _make_light_halo()->MeshInstance3D:
	var h:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(.40,.40)
	h.mesh=quad
	var mat:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""shader_type spatial; render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform vec4 tint: source_color=vec4(1.,.84,.6,1.);
uniform float strength=0.;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){float r=length(UV-.5)*2.; ALBEDO=tint.rgb; ALPHA=pow(max(0.,1.-r),3.)*strength;}"""
	mat.shader=shader
	h.material_override=mat
	h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h

func _collect_lamps(root:Node3D,actor:Dictionary,own:bool,night:bool)->void:
	for node in root.find_children("*","MeshInstance3D",true,false):
		var nm:String=str(node.name).to_lower()
		var is_head:bool="headlight" in nm or "headlamp lens" in nm or "warm white led" in nm
		var is_tail:bool="tail lamp" in nm or "tail light" in nm
		if not is_head and not is_tail:continue
		var mesh:MeshInstance3D=node
		var original:Material=mesh.get_active_material(0)
		if not original is StandardMaterial3D:continue
		var mat:StandardMaterial3D=original.duplicate()
		mat.emission_enabled=true
		mat.emission=Color(1.0,.87,.68) if is_head else Color(1.0,.045,.014)
		mat.emission_energy_multiplier=.08
		mesh.set_surface_override_material(0,mat)
		lamp_entries.append({"node":mesh,"mat":mat,"actor":actor,"own":own,"head":is_head,"night":night})

func prepare_vehicle_lights(actors:Array[Dictionary],night:bool)->void:
	_collect_lamps(player,{},true,night)
	for a in actors:_collect_lamps(a.node,a,false,night)

func _vehicle_lights(dt:float,brake:bool,night:bool)->void:
	light_clock-=dt
	if light_clock>0:return
	light_clock=.055 if quality_tier==2 else (.10 if quality_tier==1 else .18)
	var cap:float=[20.0,36.0,56.0][quality_tier]
	var candidates:Array[Dictionary]=[]
	for item in lamp_entries:
		var node:MeshInstance3D=item.node
		var visible:bool=node.is_visible_in_tree()
		var dist:float=player.global_position.distance_to(node.global_position)
		var active:bool=item.own or bool(item.actor.get("active",false))
		var braking:bool=brake if item.own else float(item.actor.get("fx_decel",0.0))>.45
		var power:float=0.0
		if active and visible:
			if item.head:power=1.5 if night else .20
			else:power=2.1 if braking else (.45 if night else .07)
		item.mat.emission_energy_multiplier=power
		if power>1.0 and dist<cap:
			var bounds:AABB=node.get_aabb()
			var center:Vector3=bounds.get_center()
			var lamp_points:Array[Vector3]=[center]
			# Merged GLB tail/head lamps often contain both left/right lenses; anchor
			# two separate highlights at their lens bounds instead of the car origin.
			if bounds.size.x>.55:
				lamp_points=[center+Vector3(-bounds.size.x*.38,0,0),center+Vector3(bounds.size.x*.38,0,0)]
			for point in lamp_points:
				var wp:Vector3=node.to_global(point)
				if camera.is_position_in_frustum(wp):
					candidates.append({"position":wp,"distance":dist,"power":power,"tint":item.mat.emission})
	candidates.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.distance)<float(b.distance))
	var budget:int=[3,7,12][quality_tier]
	for i in range(light_pool.size()):
		var halo:=light_pool[i]
		halo.visible=i<mini(budget,candidates.size())
		if halo.visible:
			var item:Dictionary=candidates[i]
			halo.global_position=item.position+(camera.global_position-Vector3(item.position)).normalized()*.065
			halo.material_override.set_shader_parameter("tint",item.tint)
			halo.material_override.set_shader_parameter("strength",minf(.7,float(item.power)*.26)*intensity)

func apply_quality(tier:int)->void:
	quality_tier=clampi(tier,0,2)
	if is_instance_valid(tire_smoke):
		tire_smoke.amount=[10,20,30][quality_tier]
		tire_smoke.visibility_aabb=AABB(Vector3(-4,-2,-4),Vector3(8,6,8))
	if is_instance_valid(burst):burst.visibility_aabb=AABB(Vector3(-5,-3,-5),Vector3(10,9,10))
	for i in range(marks.size()):
		if i>=[16,32,64][quality_tier]:marks[i].hide()
	next_mark=next_mark%int([16,32,64][quality_tier])
	screen_mat.set_shader_parameter("quality_tier",quality_tier)

func _adaptive_quality(delta:float)->void:
	if quality_mode!=0 or DisplayServer.get_name()=="headless":return
	adaptive_clock+=delta
	if adaptive_clock<1.0:return
	adaptive_clock=0
	sample_fps(float(Engine.get_frames_per_second()))

func sample_fps(fps:float)->void:
	# Shared with deterministic QA; only runtime render FPS invokes it in Auto.
	if quality_mode!=0:return
	avg_fps=lerpf(avg_fps,fps,.28)
	if avg_fps<31.0 and quality_tier>0:
		quality_stable=0
		apply_quality(quality_tier-1)
	elif avg_fps>55.0 and quality_tier<2:
		quality_stable+=1
		if quality_stable>=5.0:
			apply_quality(quality_tier+1)
			quality_stable=0
	else:quality_stable=0

func _particles(impact:bool)->GPUParticles3D:
	var ps:=GPUParticles3D.new()
	ps.emitting=false
	ps.one_shot=impact
	ps.amount=22 if impact else 28
	ps.lifetime=.48 if impact else .75
	ps.explosiveness=1.0 if impact else .05
	ps.randomness=.18
	ps.local_coords=false
	var mat:=ParticleProcessMaterial.new()
	mat.direction=Vector3(0,1,0)
	mat.spread=72 if impact else 38
	mat.initial_velocity_min=1.2 if impact else .3
	mat.initial_velocity_max=3.0 if impact else 1.1
	mat.gravity=Vector3(0,-5,0) if impact else Vector3(0,.45,0)
	mat.scale_min=.07 if impact else .12
	mat.scale_max=.14 if impact else .28
	ps.process_material=mat
	var mesh:=SphereMesh.new()
	mesh.radius=.5;mesh.height=1.0;mesh.radial_segments=6;mesh.rings=3
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(.95,.66,.25) if impact else Color(.56,.57,.60,.18)
	if impact:
		material.emission_enabled=true
		material.emission=Color(1.0,.55,.12)
	else:material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material=material
	if impact:ps.draw_pass_1=mesh
	else:
		var mist:=QuadMesh.new()
		mist.size=Vector2(2.0,2.0)
		var sm:=ShaderMaterial.new()
		var sh:=Shader.new()
		sh.code="""shader_type spatial; render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
void vertex(){vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)); MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s.x,INV_VIEW_MATRIX[1]*s.y,INV_VIEW_MATRIX[2]*s.z,MODEL_MATRIX[3]);}
void fragment(){float r=length(UV-.5)*2.;float cloud=pow(max(0.,1.-r),2.5);float detail=.65+.35*sin(UV.x*23.+cos(UV.y*15.))*sin(UV.y*21.);ALBEDO=vec3(.57,.59,.62);ALPHA=cloud*detail*.34;}"""
		sm.shader=sh
		mist.material=sm
		ps.draw_pass_1=mist
	add_child(ps)
	return ps

func capture_camera()->void:
	base_fov=camera.fov;base_position=camera.position;base_rotation=camera.rotation_degrees
func set_paused(value:bool)->void:
	paused=value
	if value:
		for a in [wind,squeal,shift_fx,impact_fx,tension_fx,alert_fx,road_fx]:a.stop()
		for a in traffic_pool:a.stop()
		tire_smoke.emitting=false
		tire_smoke.speed_scale=0
		burst.speed_scale=0
		screen.hide()
		for h in light_pool:h.hide()
		camera.position=base_position;camera.rotation_degrees=base_rotation;camera.fov=base_fov
		set_warning(false)
	else:
		tire_smoke.speed_scale=1;burst.speed_scale=1
func set_warning(on:bool)->void:
	warning_active=on
	for mat in emitter_materials:mat.emission_energy_multiplier=1.7 if on else .06
	if is_instance_valid(cabin_bounce):cabin_bounce.light_energy=.34 if on else 0.0
	for h in warning_halos:
		h.visible=on
		h.material_override.set_shader_parameter("strength",(.34 if reduced_motion else .65)*intensity)
func finish()->void:
	ended=true
	camera.position=base_position;camera.rotation_degrees=base_rotation;camera.fov=base_fov
	screen_mat.set_shader_parameter("blur_amount",0.0)
	screen_mat.set_shader_parameter("risk",0.0)
	engine.stop()
	wind.stop();squeal.stop();tension_fx.stop();alert_fx.stop();shift_fx.stop();road_fx.stop()
	for a in traffic_pool:a.stop()
	tire_smoke.emitting=false
	set_warning(false)

func stop_all_audio()->void:
	for a in [wind,squeal,shift_fx,impact_fx,tension_fx,alert_fx,road_fx]:
		if is_instance_valid(a):a.stop()
	for a in traffic_pool:a.stop()

func release_audio_streams()->void:
	for a in [wind,squeal,shift_fx,impact_fx,tension_fx,alert_fx,road_fx]:
		if is_instance_valid(a):a.stream=null
	for a in traffic_pool:a.stream=null

func _process(delta:float)->void:
	if not ended and not paused:_adaptive_quality(delta)
	if ended and not paused:
		impact_strength=maxf(0.0,impact_strength-delta*2.8)
		screen_mat.set_shader_parameter("impact",impact_strength*intensity)
		screen.visible=impact_strength>.02

func _volume(amount:float,maximum:float)->float:
	return lerpf(-70.0,maximum,clampf(amount,0.0,1.0)**.4)
func _loop(sound:AudioStreamPlayer,amount:float,maximum:float)->void:
	if amount>.015:
		sound.volume_db=_volume(amount,maximum)
		if not sound.playing:sound.play()
	elif sound.playing:sound.stop()

func _traffic(actors:Array[Dictionary])->void:
	var nearby:Array[Dictionary]=[]
	var max_distance:float=[22.0,30.0,42.0][quality_tier]
	var max_voices:int=[2,3,4][quality_tier]
	for a in actors:
		if a.active and is_instance_valid(a.node):
			var d:float=player.global_position.distance_squared_to(a.node.global_position)
			if d<max_distance*max_distance:nearby.append({"id":int(a.id),"node":a.node,"speed":absf(float(a.speed)),"distance":d/(1.0+.015*absf(float(a.speed)))})
	nearby.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.distance)<float(b.distance))
	var selected:Dictionary={}
	for i in range(mini(nearby.size(),max_voices)):
		selected[int(nearby[i].id)]=nearby[i]
	var preserved:Dictionary={}
	for i in range(traffic_pool.size()):
		var src:=traffic_pool[i]
		var existing:int=traffic_ids[i]
		if i>=max_voices or not selected.has(existing):
			if src.playing:src.stop()
			traffic_ids[i]=-1
		else:preserved[existing]=true
	for i in range(max_voices):
		if traffic_ids[i]>=0:continue
		for id in selected:
			if preserved.has(id):continue
			traffic_ids[i]=int(id)
			preserved[id]=true
			break
	for i in range(max_voices):
		var src:=traffic_pool[i]
		if not selected.has(traffic_ids[i]):continue
		var item:Dictionary=selected[traffic_ids[i]]
		if not src.playing:
			src.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
			src.global_position=item.node.global_position
			src.reset_physics_interpolation()
			src.play()
		else:
			src.global_position=item.node.global_position
			if src.doppler_tracking!=AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP:src.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		src.max_distance=max_distance
		src.volume_db=-23.0+linear_to_db(maxf(.1,intensity))
		src.pitch_scale=.75+clampf(float(item.speed)/22.0,0.0,1.0)*.8

func update_fx(dt:float,speed:float,before:float,steer:float,gas:bool,brake:bool,wet:float,near:bool,hit:float,time_pressure:float,actors:Array[Dictionary],telemetry:Dictionary={})->void:
	if paused or ended:return
	time+=dt
	if telemetry.is_empty():telemetry=Drive.effect_telemetry(before,speed,dt,steer,gas,brake,wet,"asphalt",0.0)
	var acceleration:float=float(telemetry.acceleration)
	var grip:float=float(telemetry.grip)
	var actual_throttle:float=float(telemetry.throttle)
	var surface:String=str(telemetry.surface)
	var impact:Dictionary=telemetry.get("collision",{})
	var vehicle_distance:float=float(telemetry.get("traffic_distance",999))
	var intensity_gain:float=linear_to_db(maxf(.1,intensity))
	var n:=clampf(speed/22.0,0.0,1.0)
	speed01=n
	# Synthetic presentation RPM and automatic gear, not measured telemetry.
	var new_gear:=gear
	if gear<5 and speed>gear*4.85:new_gear=mini(5,1+int(speed/4.85))
	elif gear>1 and speed<(gear-1)*4.85-.55:new_gear=maxi(1,1+int(speed/4.85))
	if new_gear!=gear:
		gear=new_gear
		shift_fx.volume_db=-15+intensity_gain;shift_fx.pitch_scale=(1.1 if bike else .9)*effect_rng.randf_range(.94,1.06);shift_fx.play()
	var target_rpm:=lerpf(900.0 if not bike else 1100.0,5400.0 if not bike else 6800.0,clampf((speed-(gear-1)*4.85)/4.85+.12*actual_throttle+.07*maxf(acceleration,0),0.0,1.0))
	if speed<.1:target_rpm=1100.0 if bike else 900.0
	rpm=lerpf(rpm,target_rpm,1.0-exp(-dt*7.0))
	engine.pitch_scale=clampf(rpm/(2600.0 if bike else 2100.0),.48,2.4)
	engine_load=lerpf(engine_load,clampf(n*.55+actual_throttle*.30+maxf(acceleration,0.0)*.075,0.0,1.0),1.0-exp(-dt*8))
	engine.volume_db=lerpf(-21.0,-10.0,engine_load)+intensity_gain
	var target_slip:float=float(telemetry.slip)
	slip=lerpf(slip,target_slip,1.0-exp(-dt*10.0))
	risk_strength=lerpf(risk_strength,1.0 if near else 0.0,1.0-exp(-dt*9.0))
	alert_cooldown=maxf(0.0,alert_cooldown-dt)
	if near and not near_latched and alert_cooldown<=0:
		alert_cooldown=.65
		alert_fx.volume_db=-18+intensity_gain;alert_fx.pitch_scale=effect_rng.randf_range(.94,1.08);alert_fx.play()
	near_latched=near
	impact_strength=maxf(0.0,impact_strength-dt*2.8)
	road_shake=maxf(0.0,road_shake-dt*4.0)
	if float(telemetry.road_hit)>0:
		road_shake=float(telemetry.road_hit)
		road_fx.stream=impact_bank.rubber[effect_rng.randi_range(0,2)]
		road_fx.volume_db=-26+road_shake*9+intensity_gain
		road_fx.pitch_scale=effect_rng.randf_range(.94,1.06)
		road_fx.play()
	if hit>0.0:
		impact_strength=float(impact.get("severity",clampf(hit/16.0,.12,1.0)))
		var material:String=str(impact.get("material","metal"))
		if not impact_bank.has(material):material="metal"
		effects_count+=1
		burst.amount=clampi(roundi(lerpf(5,22,impact_strength)*[.55,.8,1.0][quality_tier]*intensity),3,24)
		var particle:ParticleProcessMaterial=burst.process_material
		particle.initial_velocity_min=.4+impact_strength*.8
		particle.initial_velocity_max=1.0+impact_strength*2.6
		var particle_mesh:Mesh=burst.draw_pass_1
		var pm:StandardMaterial3D=particle_mesh.material
		pm.albedo_color={"metal":Color(.95,.66,.25),"plastic":Color(.42,.43,.46),"rubber":Color(.14,.14,.14)}[material]
		pm.emission_enabled=material=="metal"
		burst.lifetime=effect_rng.randf_range(.36,.55)
		burst.global_position=impact.get("position",player.to_global(Vector3(0,.45,-1.2)))
		burst.restart();burst.emitting=true
		impact_fx.stream=impact_bank[material][effect_rng.randi_range(0,2)]
		impact_fx.volume_db=_volume(impact_strength,-5.0)+intensity_gain
		impact_fx.pitch_scale=lerpf(1.25,.78,impact_strength)*effect_rng.randf_range(.93,1.07)
		impact_fx.play()
	var rear:=player.to_global(Vector3(0,.12,1.05))
	tire_smoke.global_position=rear
	smoke_active=slip>.24 and wet<.55 and n>.23 and surface in ["asphalt","concrete"]
	tire_smoke.emitting=smoke_active
	tire_smoke.amount_ratio=clampf(slip*1.8*intensity,.1,1.0)
	mark_clock+=dt
	if slip>.24 and n>.25 and mark_clock>.075:
		mark_clock=0.0
		for x in ([0.0] if bike else [-.57,.57]):
			var mark:=marks[next_mark]
			next_mark=(next_mark+1)%int([16,32,64][quality_tier])
			mark.global_position=player.to_global(Vector3(x,.012,1.05))
			mark.global_rotation=Vector3(0,player.global_rotation.y,0)
			var mark_mat:StandardMaterial3D=mark.material_override
			mark_mat.albedo_color=Color(.025,.024,.022,slip*.75*intensity*(1.0-wet*.55))
			mark.visible=true
	_loop(wind,n*n*intensity,-12.0+intensity_gain)
	_loop(squeal,slip*intensity if speed>.45 else 0.0,-11.0+intensity_gain)
	squeal.pitch_scale=.72+slip*.45+grip*.12
	# Nonmusical pulse responds to deadline/road risk. Never grants points for near miss.
	tension=clampf(maxf(time_pressure*.84,maxf(risk_strength*.75,float(telemetry.get("patient_risk",0.0))))+clampf(1.0-vehicle_distance/8.0,0,1)*.11,0.0,1.0)
	pulse_clock-=dt
	if tension>.38 and pulse_clock<=0:
		tension_fx.volume_db=_volume(tension,-19.0)+intensity_gain;tension_fx.pitch_scale=effect_rng.randf_range(.97,1.03);tension_fx.play()
		pulse_clock=lerpf(1.6,.52,tension)*effect_rng.randf_range(.94,1.06)
	_traffic(actors)
	_vehicle_lights(dt,brake,bool(telemetry.get("night",false)))
	var blur:=0.0 if reduced_motion else pow(n,1.6)*.028*intensity
	screen.visible=blur>.002 or risk_strength>.025 or impact_strength>.025
	screen_mat.set_shader_parameter("blur_amount",blur)
	screen_mat.set_shader_parameter("risk",risk_strength*intensity)
	screen_mat.set_shader_parameter("impact",impact_strength*intensity)
	var hard_load:float=clampf(absf(acceleration)/6.7,0.0,1.0)
	var shake:=0.0 if reduced_motion else (.003*n+.018*impact_strength+.010*slip+.012*hard_load+.018*road_shake)*intensity
	camera.position=base_position+Vector3(sin(time*43.0)*shake,cos(time*37.0)*shake,0)
	camera.rotation_degrees=base_rotation+Vector3(sin(time*36.0)*shake*8.0,0,cos(time*29.0)*shake*7.0)
	var fov_target:float=0.0 if reduced_motion else (4.0*n*n+clampf(acceleration/2.0,0.0,1.0)*1.0)*intensity
	fov_delta=0.0 if reduced_motion else lerpf(fov_delta,fov_target,1.0-exp(-dt*8.0))
	camera.fov=base_fov+fov_delta
	last_effects={"speed01":n,"rpm":rpm,"gear":gear,"slip":slip,"risk":risk_strength,"impact":impact_strength,"blur":blur,"fov":camera.fov,"tension":tension,"smoke":smoke_active,"marks":next_mark,"grip":grip,"acceleration":acceleration,"road_surface":surface,"material":impact.get("material","none"),"impact_force_n":impact.get("force_n",0.0),"quality_tier":quality_tier,"near_miss":telemetry.get("near_miss",false),"traffic_distance":vehicle_distance,"road_hit":road_shake}
