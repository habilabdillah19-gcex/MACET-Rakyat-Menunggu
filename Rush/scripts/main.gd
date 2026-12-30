extends Node3D

const PatientMission=preload("res://scripts/patient_mission.gd")
const ArcadeRace=preload("res://scripts/arcade_race.gd")
const LaneAssist=preload("res://scripts/lane_assist.gd")
const SafetyRules=preload("res://scripts/safety_rules.gd")
const Progress=preload("res://scripts/level_progress.gd")
const Road=preload("res://scripts/road.gd")
const HUD=preload("res://scripts/hud.gd")
const Record=preload("res://scripts/record_tracker.gd")
const Drive=preload("res://scripts/drive_model.gd")
const Traffic=preload("res://scripts/traffic_model.gd")
const Service=preload("res://scripts/service_mission.gd")
const YieldEvent=preload("res://scripts/yield_event.gd")
const CourtesyFlow=preload("res://scripts/courtesy_flow.gd")
const DestinationRoute=preload("res://scripts/destination_route.gd")
const DynamicIncident=preload("res://scripts/dynamic_incident.gd")
const RushFX=preload("res://scripts/rush_fx.gd")
var fx:Node3D
const PedestrianCrowd=preload("res://scripts/pedestrian_crowd.gd")
var crowd:Node3D
var npc_horn_until:float=0.0
const MIRROR_SHADER=preload("res://scripts/mirror_surface.gdshader")
var route:=Road.new()
var destination:RefCounted
var incident_manager:RefCounted
var game_seed:int=0
var last_contact:Dictionary={}
var destination_data:Dictionary={}
var spawn_station:float=0
var destination_facility:Node3D
var destination_guides:Array[Node3D]=[]
var player: Node3D
var cockpit:Node3D
var eye:Camera3D
var exterior:Node3D
var rider:Node3D
var camera_mode:int=0
var camera_audit:=false
var hud:Control
var views:Array[SubViewport]=[]
var mirror_native_sizes:Array[Vector2i]=[]
var mirror_budget_tier:int=-1
var mirror_budget_tick:int=0
var mirror_frames_requested:int=0
var mirror_cams:Array[Camera3D]=[]
var physical_mirrors:Array[MeshInstance3D]=[]
var mirror_positions:Array[Vector3]=[]
var mirror_directions:Array[Vector3]=[]
var fixture:Dictionary
var role:String="warga"
var play_style:String="civilian"
var patient:RefCounted
var race:RefCounted
var role_config:Dictionary={}
var dual_audit:=false
var switch_audit:=false
var returning_to_menu:=false
var courtesy_flow:RefCounted
var courtesy_started:=false
var service:RefCounted
var warning_active:=false
var warning_light:OmniLight3D
var warning_nodes:Array[MeshInstance3D]=[]
var warning_materials:Array[StandardMaterial3D]=[]
var mission_announced:=false
var courtesy_done:=false
var courtesy_id:int=0
var records:RefCounted
var record_fx:AudioStreamPlayer
var shadow_count:int=0
var controls_detail:=preload("res://scripts/cockpit_detail.gd").new()
var steer_wheel:Node3D
var analog_steer:float=0.0
var visual_steer:float=0.0
var speed_needle:Node3D
var speed_display:Label3D
var hud_audit:=false
var ordinary_passed:Dictionary={}
var safe_run_distance:float=0.0
var prior_help_pause:=false
var glance:float=0.0
var glance_target:float=0.0
var signal_nodes:Array[MeshInstance3D]=[]
var vehicles:Array[Dictionary]=[]
var yaw:float=0
var y:float=0
var offset:float=0
var speed:float=6.0
var dist:float=0
var elapsed:float=0
var safety:float=100
var stress:float=0
var condition:float=100
var cooldown:float=0
var sign_l:=false
var sign_r:=false
var paused:=false
var sound_enabled:=true
var action_state:Dictionary={"gas":false,"brake":false,"left":false,"right":false}
var siren:AudioStreamPlayer3D
var engine:AudioStreamPlayer
var horn:AudioStreamPlayer
var smoke:=false
var gameplay_audit:=false
var simulation_tick:int=0
var done:=false
var actual_layout:=Vector2.ZERO
var orientation_mode:int=0
var event_lights:Array[OmniLight3D]=[]
var geometry_ok:=false
var difficulty:int=1
var level_profile:Dictionary={}
var stage_enabled:=false
var stage_result:String="running"
var stage_medal:int=0
var stage_saved:=false
var level_audit:=false
var lane_assist:Node3D
var weather_rain:GPUParticles3D
var stage_environment:Environment
var stage_sun:DirectionalLight3D
var texture_overrides:int=0

func _ready() -> void:
	gameplay_audit=OS.get_cmdline_user_args().has("--gameplay-audit")
	dual_audit=OS.get_cmdline_user_args().has("--dual-mode-audit")
	switch_audit=OS.get_cmdline_user_args().has("--switch-audit")
	camera_audit=OS.get_cmdline_user_args().has("--camera-audit")
	hud_audit=OS.get_cmdline_user_args().has("--hud-audit")
	level_audit=Session.level_audit
	stage_enabled=not Session.legacy_audit
	level_profile=Session.profile()
	difficulty=Session.selected_level
	smoke=OS.get_cmdline_user_args().has("--smoke") or gameplay_audit or dual_audit or switch_audit or camera_audit or hud_audit or level_audit
	role=Session.driver_role()
	play_style=Session.style()
	sound_enabled=Session.sound_enabled
	AudioServer.set_bus_mute(0,not sound_enabled)
	role_config=Session.current()
	if Session.use_destination():
		destination_data=JSON.parse_string(FileAccess.get_file_as_string("res://data/destinations_osm.json"))
		destination=DestinationRoute.new(destination_data,Session.mode,float(role_config.target_distance))
		route.load_projected_network(JSON.parse_string(FileAccess.get_file_as_string("res://data/osm_corridor_v063.json")))
		level_profile=level_profile.duplicate(true)
		game_seed=17011+difficulty if smoke else int(Time.get_ticks_usec())
		if smoke:
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--seed="):game_seed=int(arg.trim_prefix("--seed="))
		var weather_rng:=RandomNumberGenerator.new()
		weather_rng.seed=game_seed+751
		# Randomized fictional weather, retaining easier early stages and heavy rain late.
		if difficulty>=6 and difficulty<20 and weather_rng.randf()<.45:
			level_profile.wetness=clampf(float(level_profile.wetness)+.18,0,.85)
			level_profile.weather="light_rain" if level_profile.wetness<.6 else "heavy_rain"
		spawn_station=float(role_config.spawn_station)
		y=spawn_station
	fixture=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+str(role_config.fixture)))
	speed=float(role_config.start_speed)
	if smoke:DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_records_v3.cfg"))
	records=Record.new("user://test_records_v3.cfg" if smoke else "user://totwuk_records.cfg")
	if play_style=="service":
		var path:String="user://test_service_v4.cfg" if smoke else ("user://totwuk_service_level_%02d.cfg" % Session.selected_level if stage_enabled else "user://totwuk_service_records.cfg")
		if destination!=null and not smoke:path="user://osm_dest_service_l%02d.cfg" % Session.selected_level
		if smoke:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		service=Service.new(float(role_config.mission_distance),float(role_config.mission_time_budget),path)
	elif play_style=="ambulance":
		patient=PatientMission.new(float(role_config.target_distance),float(role_config.mission_time_budget),"user://test_patient_l%d.cfg" % Session.selected_level if smoke else ("user://osm_dest_patient_l%d.cfg" if destination!=null else "user://patient_l%d.cfg") % Session.selected_level)
		patient.comfort_enabled=destination!=null
	elif play_style=="arcade":
		race=ArcadeRace.new(float(role_config.target_distance),float(role_config.mission_time_budget),"user://test_race_%s_l%d.cfg" % [Session.mode,Session.selected_level] if smoke else "user://race_%s_l%d.cfg" % [Session.mode,Session.selected_level])
	_setup_world()
	_setup_player()
	_setup_traffic()
	if destination!=null:
		_setup_incidents()
		crowd=PedestrianCrowd.new()
		crowd.name="DestinationPedestrians"
		add_child(crowd)
		crowd.setup(Vector3(destination.center(destination.bay),0,-destination.bay),difficulty,game_seed)
	if stage_enabled and play_style in ["ambulance","service"]:
		courtesy_flow=CourtesyFlow.new()
		var cue_seed:int=game_seed if destination!=null else (17011+difficulty if smoke else int(Time.get_ticks_usec()))
		if smoke:
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--seed="):cue_seed=int(arg.trim_prefix("--seed="))
		courtesy_flow.configure(vehicles,difficulty,cue_seed)
	_setup_hud()
	if destination!=null:
		hud.route_map=JSON.parse_string(FileAccess.get_file_as_string("res://data/osm_corridor_v063.json"))
		hud.state["station"]=y
	if play_style=="arcade":
		race.evaluate(0,0,100,100,vehicles)
		hud.state["race_rank"]=race.rank;hud.state["race_total"]=race.total
		hud.state["target"]=race.target;hud.state["remaining"]=race.budget
	elif play_style=="ambulance":
		hud.state["patient_stability"]=100;hud.state["target"]=patient.target;hud.state["remaining"]=patient.budget
	if stage_enabled and (role=="warga" or play_style=="arcade" or (play_style=="service" and not OS.get_cmdline_user_args().has("--assist-audit"))):
		lane_assist=LaneAssist.new()
		add_child(lane_assist)
		_refresh_lane_assist()
	_setup_audio()
	if destination!=null:
		fx=RushFX.new()
		add_child(fx)
		fx.setup(eye,player,engine,role=="patwal")
		fx.effect_rng.seed=game_seed+811
		fx.reduced_motion=Session.reduce_motion or OS.get_cmdline_user_args().has("--reduced-motion")
		fx.intensity=Session.fx_intensity
		fx.quality_mode=Session.fx_quality
		fx.apply_quality(1 if Session.fx_quality==0 else Session.fx_quality-1)
		hud.fx_available=true
		hud.reduced_motion=fx.reduced_motion
		hud.fx_intensity=Session.fx_intensity
		hud.fx_quality=Session.fx_quality
		fx.prepare_vehicle_lights(vehicles,level_profile.time_of_day=="night")
	get_viewport().size_changed.connect(_fit)
	_fit()
	geometry_ok=route.forward.size()>=2 and route.reverse.size()>=2
	print("READY_GODOT: roads ",route.forward.size(),"/",route.reverse.size()," traffic ",vehicles.size()," mirrors ",views.size())
	if level_audit:
		set_physics_process(false)
		if OS.get_cmdline_user_args().has("--advance-probe") and Session.switch_stage==1:
			call_deferred("_advance_probe_second")
		else:call_deferred("_level_scene_audit")
	elif hud_audit:
		set_physics_process(false)
		call_deferred("_hud_audit")
	elif camera_audit:
		set_physics_process(false)
		call_deferred("_camera_audit")
	elif switch_audit:
		set_physics_process(false)
		call_deferred("_switch_mode_audit")
	elif dual_audit:
		set_physics_process(false)
		call_deferred("_dual_mode_audit")
	elif gameplay_audit:
		set_physics_process(false)
		call_deferred("_gameplay_audit")
	elif smoke:
		# Exercise the actual scene, controls, dimensions and state in headless mode.
		action_state.gas=true
		call_deferred("_smoke_test")

func _mesh_instance(path:String,parent:Node3D)->Node3D:
	var packed:PackedScene=load(path)
	var obj:Node3D=packed.instantiate()
	parent.add_child(obj)
	return obj

var district:=preload("res://scripts/jakarta.gd").new()

func _legacy_city()->void:
	var city:=_mesh_instance("res://assets/models/city.glb",self)
	# Triplanar PBR detail on exported static urban surfaces. No map flattening.
	for n in city.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=n
		var nm:String=mesh.name.to_lower()
		if "damp" in nm or ("concrete" in nm and "jersey" in nm):
			var mat:=StandardMaterial3D.new()
			mat.albedo_texture=load("res://assets/textures/asphalt.png" if "damp" in nm else "res://assets/textures/concrete.png")
			mat.uv1_triplanar=true
			mat.uv1_world_triplanar=true
			mat.uv1_scale=Vector3(0.55,0.55,0.55)
			mat.roughness=lerpf(.68,.26,float(level_profile.wetness)) if "damp" in nm and stage_enabled else (0.68 if "damp" in nm else 0.88)
			if "damp" in nm:
				mat.normal_enabled=true
				mat.normal_texture=load("res://assets/textures/asphalt_normal.png")
				mat.normal_scale=0.55
			mesh.material_override=mat
			texture_overrides+=1

func _setup_world()->void:
	if destination!=null:
		district.setup(self,level_profile.time_of_day,float(level_profile.wetness))
	else:
		_legacy_city()
	var e:=Environment.new()
	var sky:=Sky.new()
	var material:=ProceduralSkyMaterial.new()
	material.sky_top_color=Color(0.29,0.42,0.59)
	material.sky_horizon_color=Color(0.88,0.65,0.45)
	material.ground_horizon_color=Color(0.48,0.44,0.40)
	material.ground_bottom_color=Color(0.14,0.14,0.15)
	sky.sky_material=material
	e.background_mode=Environment.BG_SKY
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(.66,.70,.78)
	e.ambient_light_sky_contribution=0.0
	e.ambient_light_energy=0.48
	e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure=.92
	e.fog_enabled=true
	e.fog_light_color=Color(.53,.55,.59)
	e.fog_density=.0017
	var world:=WorldEnvironment.new()
	world.environment=e
	add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-28,-32,0)
	sun.light_color=Color(1.0,0.83,0.67)
	sun.light_energy=1.05
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=150.0
	sun.shadow_bias=0.045
	sun.shadow_normal_bias=0.65
	add_child(sun)
	stage_environment=e
	stage_sun=sun
	if play_style=="arcade":
		_arena_sign(6.0,"ARCADE · ARENA TERTUTUP")
		_arena_sign(float(role_config.target_distance),"FINISH")
	elif destination!=null:
		_setup_destination()
	elif play_style=="ambulance":
		_arena_sign(float(role_config.target_distance),"POS SERAH TERIMA")
	if stage_enabled:
		var day:String=level_profile.time_of_day
		var wet:float=level_profile.wetness
		if day=="day":
			material.sky_top_color=Color(.39,.58,.78)
			material.sky_horizon_color=Color(.70,.78,.85)
			e.fog_light_color=Color(.58,.64,.70)
			sun.rotation_degrees.x=-48
			sun.light_color=Color(1,.94,.84)
		elif day=="dusk" and destination!=null:
			sun.rotation_degrees=Vector3(-16,-32,0)
			sun.light_color=Color(1,.72,.5)
			e.fog_light_color=Color(.67,.52,.43)
			e.fog_density=.0025
		elif day=="night":
			material.sky_top_color=Color(.025,.04,.09)
			material.sky_horizon_color=Color(.075,.095,.15)
			material.ground_horizon_color=Color(.055,.065,.09)
			sun.light_color=Color(.47,.59,.89)
			sun.light_energy=.35
			e.ambient_light_color=Color(.22,.28,.45)
			e.ambient_light_energy=.32
			e.fog_light_color=Color(.08,.12,.18)
			# Generic fictional road lights, not real-location operational data.
			for j in range(6 if destination==null else 0):
				var lamp:=OmniLight3D.new()
				lamp.position=route.pos(30+j*58,-5.2)+Vector3(0,5.5,0)
				lamp.light_energy=2.1
				lamp.omni_range=15
				lamp.light_color=Color(1,.78,.49)
				add_child(lamp)
		if wet>0:
			e.fog_density=.005+.009*wet
			if day!="night":
				material.sky_horizon_color=Color(.44,.49,.55)
				sun.light_energy=1.0
		elif level_profile.weather=="cloudy":
			material.sky_top_color=Color(.40,.46,.52)
			sun.light_energy=1.0

func _blender_vec(v:Array)->Vector3:
	return Vector3(float(v[0]),float(v[2]),-float(v[1]))

func _setup_player()->void:
	player=Node3D.new()
	player.name="Player"
	add_child(player)
	cockpit=_mesh_instance("res://assets/models/"+str(role_config.vehicle),player)
	controls_detail.install(cockpit,role=="patwal")
	for n in cockpit.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=n
		mesh.layers=2
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var material:Material=mesh.get_active_material(0)
		if material is StandardMaterial3D and ("Carry dashboard" in material.resource_name or "Carry molded" in material.resource_name or "Carry textured" in material.resource_name or "Carry seat" in material.resource_name):
			var m:StandardMaterial3D=material.duplicate()
			m.normal_enabled=true
			m.normal_texture=load("res://assets/textures/vinyl_normal.png")
			m.normal_scale=.45
			m.uv1_triplanar=true
			m.uv1_scale=Vector3(10,10,10)
			mesh.set_surface_override_material(0,m)
	eye=Camera3D.new()
	eye.name="DriverEye"
	player.add_child(eye)
	eye.position=_blender_vec(fixture.eye)
	eye.rotation_degrees=Vector3(-9,0,0) if role=="patwal" else Vector3(-10,17,0)
	eye.near=.035
	eye.far=520
	eye.cull_mask=3
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.fov=98 if role=="patwal" else 95
	eye.current=true
	eye.make_current()
	for i in range(fixture.mirrors.size()):
		var spec:Dictionary=fixture.mirrors[i]
		var vp:=SubViewport.new()
		vp.name=["RiderLeft","RiderRight"][i] if role=="patwal" else ["MirrorCenter","MirrorLeft","MirrorRight"][i]
		vp.size=Vector2i(512,285) if role=="patwal" else (Vector2i(768,235) if i==0 else Vector2i(512,366))
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		vp.world_3d=get_world_3d()
		add_child(vp)
		var cam:=Camera3D.new()
		cam.name="RearCamera"
		cam.cull_mask=1
		cam.keep_aspect=Camera3D.KEEP_WIDTH
		cam.fov=72 if role=="patwal" else (60 if i==0 else 78)
		cam.near=.08
		cam.far=180
		vp.add_child(cam)
		cam.current=true
		views.append(vp)
		mirror_native_sizes.append(vp.size)
		mirror_cams.append(cam)
		mirror_positions.append(_blender_vec(spec.position))
		mirror_directions.append(_blender_vec(spec.rear_direction))
		var surface:MeshInstance3D=cockpit.find_child(str(spec.name),true,false)
		assert(is_instance_valid(surface), "Physical mirror node missing: "+str(spec.name))
		var shader_mat:=ShaderMaterial.new()
		shader_mat.shader=MIRROR_SHADER
		shader_mat.set_shader_parameter("rear_view",vp.get_texture())
		surface.material_override=shader_mat
		surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		physical_mirrors.append(surface)
	if role=="warga":
		exterior=_mesh_instance("res://assets/models/"+str(role_config.external_vehicle),player)
		exterior.name="PlayerExterior"
		if str(role_config.external_vehicle)=="ambulance_exterior.glb":
			_mesh_instance("res://assets/models/ambulance_trim.glb",exterior)
			var designation:=exterior.find_child("Vehicle type label",true,false) as Node3D
			if designation:
				designation.rotation=Vector3(PI*.5,0,0)
				designation.scale*=1.24
		for n in exterior.find_children("*","MeshInstance3D",true,false):
			(n as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		exterior.hide()
	else:
		rider=cockpit.find_child("ExteriorRiderRig",true,false)
		if rider:rider.hide()
	steer_wheel=cockpit.find_child("SteeringWheelRig",true,false)
	speed_needle=cockpit.find_child("SpeedNeedleRig",true,false)
	if role=="patwal":
		# Label attached to the original modeled instrument display, not the mobile overlay.
		speed_display=Label3D.new()
		speed_display.name="InstrumentDigitalSpeed"
		speed_display.layers=2
		speed_display.font_size=36
		speed_display.pixel_size=.00072
		speed_display.modulate=Color("d6f9c7")
		speed_display.outline_size=0
		speed_display.text="%d" % (speed*3.6)
		speed_display.shaded=false
		speed_display.no_depth_test=false
		cockpit.add_child(speed_display)
		speed_display.position=Vector3(0,1.295,-.507)
		speed_display.look_at(eye.global_position,Vector3.UP,true)
		var unit:=Label3D.new()
		unit.name="InstrumentUnit"
		unit.layers=2
		unit.font_size=18
		unit.pixel_size=.00065
		unit.modulate=Color("d6f9c7")
		unit.outline_size=0
		unit.text="km/h"
		unit.shaded=false
		speed_display.add_child(unit)
		unit.position=Vector3(0,-.016,0)
		var screen:Node=cockpit.find_child("*windscreen*",true,false)
		if screen is MeshInstance3D:
			var tint:=StandardMaterial3D.new()
			tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			tint.albedo_color=Color(.12,.18,.21,.22)
			tint.roughness=.18
			tint.cull_mode=BaseMaterial3D.CULL_DISABLED
			screen.material_override=tint
	for n in ["SignalLampLeft","SignalLampRight"]:
		var lightmesh:MeshInstance3D=cockpit.find_child(n,true,false)
		if lightmesh:signal_nodes.append(lightmesh)
	if role=="patwal":
		for name in ["WarningIndicatorLeft","WarningIndicatorRight","WarningLensLeft","WarningLensRight"]:
			var mesh:MeshInstance3D=cockpit.find_child(name,true,false)
			if mesh:
				warning_nodes.append(mesh)
				var base:Material=mesh.get_active_material(0)
				if base is StandardMaterial3D:
					var mat:StandardMaterial3D=base.duplicate()
					mat.emission_enabled=true
					mat.emission=Color(.02,.19,1.0)
					mat.emission_energy_multiplier=.08
					mesh.set_surface_override_material(0,mat)
					warning_materials.append(mat)
		warning_light=OmniLight3D.new()
		warning_light.name="FictionalServiceWarning"
		warning_light.light_color=Color(.045,.32,1.0)
		warning_light.light_energy=0.0
		warning_light.omni_range=3.0
		warning_light.position=Vector3(0,1.18,-.7)
		player.add_child(warning_light)
	var bounce:=OmniLight3D.new()
	bounce.light_color=Color(.80,.88,1)
	bounce.light_energy=.3
	bounce.omni_range=2.1
	bounce.position=Vector3(0,1.57,-.75)
	bounce.shadow_enabled=false
	player.add_child(bounce)
	if stage_enabled and float(level_profile.wetness)>0:
		weather_rain=GPUParticles3D.new()
		weather_rain.name="ArcadeRain"
		weather_rain.amount=240 if float(level_profile.wetness)<.8 else 520
		weather_rain.lifetime=.8
		weather_rain.local_coords=true
		weather_rain.position=Vector3(0,5,-7)
		var process:=ParticleProcessMaterial.new()
		process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents=Vector3(7,2,14)
		process.direction=Vector3(0,-1,0)
		process.spread=8
		process.initial_velocity_min=10
		process.initial_velocity_max=15
		process.gravity=Vector3(0,-8,0)
		weather_rain.process_material=process
		var drops:=BoxMesh.new()
		drops.size=Vector3(.012,.22,.012)
		var drop_material:=StandardMaterial3D.new()
		drop_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		drop_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		drop_material.albedo_color=Color(.7,.83,1,.35)
		drops.material=drop_material
		weather_rain.draw_pass_1=drops
		player.add_child(weather_rain)
	if stage_enabled and level_profile.time_of_day=="night":
		var beam:=SpotLight3D.new()
		beam.position=Vector3(0,1,-1)
		beam.rotation_degrees.x=-4
		beam.spot_range=28
		beam.spot_angle=40
		beam.light_energy=1.9
		beam.light_color=Color(.88,.92,1)
		player.add_child(beam)
	_pose()

const FleetMotion=preload("res://scripts/fleet_motion.gd")

func _actor(model:String,start:float,lane:float,velocity:float,opposite:bool=false,fictional:bool=false)->Node3D:
	if destination!=null:start+=spawn_station
	var n:=Node3D.new()
	add_child(n)
	var fleet:=destination!=null and model in FleetMotion.MODELS
	var path:=("traffic_" if fleet else "")+model
	var body:=_mesh_instance("res://assets/models/"+path+".glb",n)
	if fleet:body.position.y=.021
	for obj in body.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=obj
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var material:Material=mesh.get_active_material(0)
		if material is StandardMaterial3D and ("Paint " in material.resource_name or "Pearl white" in material.resource_name):
			var paint:StandardMaterial3D=material.duplicate()
			if fleet:
				var index:=posmod(hash([game_seed,vehicles.size(),model]),FleetMotion.PALETTE.size())
				paint.albedo_color=Color(FleetMotion.PALETTE[index])
			paint.albedo_texture=load("res://assets/textures/paint_weathering.png")
			paint.roughness_texture=load("res://assets/textures/paint_roughness.png")
			paint.uv1_triplanar=true
			paint.uv1_scale=Vector3(.75,.75,.75)
			mesh.set_surface_override_material(0,paint)
	# Soft contact shading complements real directional shadows, including in mirror views.
	var contact:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.5,6.3) if model=="truck" else (Vector2(1.2,2.8) if model in ["escort_motor","race_bike"] else Vector2(2.0,4.9))
	contact.mesh=plane
	contact.position.y=.044
	var shadow_mat:=StandardMaterial3D.new()
	shadow_mat.albedo_texture=load("res://assets/textures/contact_shadow.png")
	shadow_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.no_depth_test=false
	contact.material_override=shadow_mat
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(contact)
	shadow_count+=1
	vehicles.append({"id":vehicles.size(),"model":model,"active":true,"node":n,"base":start,"y":start,"lane":lane,"speed":velocity,"cruise":velocity,"phase":vehicles.size()*0.79,"opp":opposite,"fictional":fictional,"width":2.4 if model=="truck" else (1.0 if model in ["escort_motor","race_bike"] else (1.675 if model=="carry_pickup" else 1.85)),"length":5.9 if model=="truck" else (2.47 if model in ["escort_motor","race_bike"] else (4.15 if model=="carry_pickup" else 4.5))})
	if fleet:vehicles.back()["rolling"]=FleetMotion.new(body)
	if fictional and model in ["escort","escort_motor"]:
		var light:=OmniLight3D.new()
		light.light_color=Color(0.08,0.36,1.0)
		light.light_energy=1.5
		light.omni_range=4.0
		light.position=Vector3(0,1.7,0)
		light.shadow_enabled=false
		n.add_child(light)
		event_lights.append(light)
	return n

func _setup_traffic()->void:
	if play_style=="arcade":
		_setup_arcade_traffic()
		return
	if play_style=="ambulance":
		_setup_ambulance_traffic()
		return
	if not stage_enabled:
		_actor("sedan",18,0,6.5)
		_actor("van",25,3.5,7.3)
		_actor("truck",22,-3.5,5.5)
		_actor("sedan",44,-3.5,7.0)
		_actor("carry_pickup",58,3.5,7.7)
		_actor("sedan",62,0,7.0)
		_actor("sedan",-18,0,6.4)
		_actor("carry_pickup",-25,-3.5,6.0)
		# Fictional ambient event with independent timeline. No real convoy identification,
		# target lock or score for delaying/impeding the event.
		var n:=_actor("escort",-40,3.5,8.6,false,true)
		_actor("escort_motor",-48,3.5,8.6,false,true)
		_actor("motorcade",-59,3.5,8.6,false,true)
		_actor("escort_motor",-68,3.5,8.6,false,true)
		_actor("escort",-79,3.5,8.6,false,true)
		siren=AudioStreamPlayer3D.new()
		siren.name="FictionalArcadeSiren"
		if role=="patwal":player.add_child(siren)
		else:n.add_child(siren)
		for i in range(12):
			_actor("truck" if i%4==0 else "sedan",-80+i*31,[-3.5,0.0,3.5][i%3],-8.5-float(i%3),true)
		_step_npcs(0.0)
		return
	# Shared fictional traffic patterns; density changes only ordinary NPC population.
	var population:int=int(level_profile.traffic_actors)
	_actor("sedan",24,0,6.5)
	_actor("van",33,3.5,7.3)
	_actor("truck",38,-3.5,5.5)
	_actor("sedan",66,0,7)
	_actor("sedan",-20,0,6.4)
	_actor("carry_pickup",-26,-3.5,6.0)
	var n:=_actor("escort",-40,3.5,8.6,false,true)
	_actor("escort_motor",-48,3.5,8.6,false,true)
	_actor("motorcade",-59,3.5,8.6,false,true)
	_actor("escort_motor",-68,3.5,8.6,false,true)
	_actor("escort",-79,3.5,8.6,false,true)
	siren=AudioStreamPlayer3D.new()
	siren.name="FictionalArcadeSiren"
	if role=="patwal":player.add_child(siren)
	else:n.add_child(siren)
	# The remaining slots fill ordinary lanes at independent positions on existing road.
	for i in range(population-11):
		var lane:float=[-3.5,0.0,3.5][i%3]
		var opposite:bool=i%2==0
		var start:float=(18+floori(float(i)/6)*53+float(i%3)*5) if opposite else (104+floori(float(i)/6)*45+float(i%3)*8)
		var velocity:float=(6.0+float(i%3)*.45)*(1.0-.18*float(level_profile.wetness))
		_actor("truck" if i%5==0 else ("van" if i%3==0 else "sedan"),start,lane,-velocity if opposite else velocity,opposite)
	_step_npcs(0)

func _setup_incidents()->void:
	incident_manager=DynamicIncident.new(game_seed+71)
	var incidents:Array=incident_manager.plan(vehicles,spawn_station,destination.junction,difficulty)
	for event in incidents:
		var n:=_actor(str(event.model),float(event.station)-spawn_station,float(event.lane),0)
		var a:Dictionary=vehicles[-1]
		a.incident=true;a.length=float(a.length)+1.1
		for i in range(3):
			var cone:=_mesh_instance("res://assets/models/incident_cone.glb",self)
			var station:float=float(event.station)-float(a.length)*.5+.3+float(i)*.75
			cone.position=route.pos(station,float(event.lane)-.72)
			cone.rotation.y=route.heading(station)
		_destination_label(route.pos(float(event.station),float(event.lane))+Vector3(0,3.3,0),str(event.kind),Color("ffd074"),34)
	_step_npcs(0)
func _setup_destination()->void:
	var origin:=Vector3(float(destination_data.terminal_origin_x),0,-float(destination_data.junction_station))
	var access:=_mesh_instance("res://assets/models/osm_corridor_v063.glb",self)
	access.name="FictionalServiceAccess"
	access.position=Vector3.ZERO
	var barrier:=StandardMaterial3D.new()
	barrier.albedo_texture=preload("res://assets/textures/concrete.png")
	barrier.uv1_triplanar=true
	barrier.uv1_world_triplanar=true
	barrier.uv1_scale=Vector3.ONE*.42
	barrier.albedo_color=Color("bebbb3").lerp(Color("8b8983"),float(level_profile.wetness))
	barrier.roughness=lerpf(.88,.52,float(level_profile.wetness))
	for n in access.find_children("*","MeshInstance3D",true,false):
		var mesh_name:String=str(n.name).to_lower()
		var concrete:bool="private facility driveway" in mesh_name or "arrival apron" in mesh_name
		if mesh_name.begins_with("fictional city block") or mesh_name.begins_with("window strip") or mesh_name.begins_with("generic streetlight") or mesh_name.begins_with("lamp housing"):
			n.hide()
			continue
		if "generic barrier" in mesh_name:
			n.material_override=barrier
			continue
		if "asphalt" in mesh_name or concrete:
			var surface:=StandardMaterial3D.new()
			surface.albedo_texture=load("res://assets/textures/concrete.png" if concrete else "res://assets/textures/asphalt.png")
			surface.uv1_triplanar=true;surface.uv1_world_triplanar=true
			surface.uv1_scale=Vector3(.55,.55,.55)
			if not concrete:
				surface.normal_enabled=true
				surface.normal_texture=load("res://assets/textures/asphalt_normal.png")
				surface.normal_scale=lerpf(.56,.29,float(level_profile.wetness))
				surface.albedo_color=Color.WHITE.lerp(Color("aeb8c0"),float(level_profile.wetness))
			surface.roughness=lerpf(.82 if concrete else .72,.28,float(level_profile.wetness))
			if concrete:
				var damp:=clampf(float(level_profile.wetness),0.0,1.0)
				surface.albedo_color=Color("b0aca4").lerp(Color("77797a"),damp)
				surface.uv1_scale=Vector3.ONE*.32
			n.material_override=surface
			texture_overrides+=1
	destination_facility=_mesh_instance("res://assets/models/"+str(destination_data[Session.mode].asset),self)
	destination_facility.name="DestinationFacility"
	var facility_origin:=Vector3(float(destination_data.facility_origin[0]),0,float(destination_data.facility_origin[1]))
	destination_facility.position=facility_origin
	preload("res://scripts/arrival_finish.gd").install(destination_facility,float(level_profile.wetness),level_profile.time_of_day=="night")
	for x in [-35.0,-29.0]:
		var lamp:=OmniLight3D.new()
		lamp.position=facility_origin+Vector3(x,3.1,-78);lamp.light_color=Color(1,.88,.72)
		lamp.light_energy=2.4 if level_profile.time_of_day=="night" else .6
		lamp.omni_range=8;lamp.shadow_enabled=false;add_child(lamp)
	for i in range(5):
		var marker:=_mesh_instance("res://assets/models/lane_guide.glb",self)
		marker.name="DestinationRouteChevron"
		marker.hide()
		for n in marker.find_children("*","MeshInstance3D",true,false):
			n.layers=2;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		destination_guides.append(marker)
	# In-world route sign and destination label, not a live map location.
	_destination_label(Vector3(origin.x-5.0,4.1,-440), "‹  "+destination.name,Color("c9f6d9"),55)
func _refresh_destination_guides()->void:
	if destination==null:return
	var enabled:bool=destination.branch and y>destination.junction+20 and not paused and not done and speed>.2 and absf(offset)<.75
	for i in range(destination_guides.size()):
		var mark:Node3D=destination_guides[i]
		var station:float=y+6+float(i)*3
		mark.visible=enabled and station<destination.bay-5
		if mark.visible:
			mark.position=Vector3(destination.center(station),.045,-station)
			mark.rotation.y=destination.heading(station)
func _destination_label(position_world:Vector3,caption:String,col:Color,sz:int)->void:
	var label:=Label3D.new()
	label.text=caption;label.font_size=sz;label.pixel_size=.021;label.outline_size=3
	label.modulate=col;label.outline_modulate=Color(.09,.15,.16,.95)
	label.position=position_world;label.no_depth_test=false
	add_child(label)

func _arena_sign(at:float,message:String)->void:
	var label:=Label3D.new()
	label.name="ScenarioMarker"
	label.text=message
	label.font_size=78
	label.pixel_size=.022
	label.outline_size=7
	label.modulate=Color("e4f2dc")
	label.outline_modulate=Color(.08,.13,.16,.9)
	label.no_depth_test=false
	label.position=route.pos(at,0)+Vector3(0,4.1,0)
	add_child(label)
	label.rotation.y=route.heading(at)
func _setup_ambulance_traffic()->void:
	# Same generic fictional public-road scene, no convoy event needed.
	var population:int=int(level_profile.traffic_actors)
	_actor("sedan",30,0,6.5)
	_actor("van",33,3.5,7.3)
	_actor("truck",38,-3.5,5.5)
	_actor("sedan",66,0,7)
	_actor("sedan",-20,0,6.4)
	_actor("carry_pickup",-26,-3.5,6.0)
	for i in range(population-6):
		var lane:float=[-3.5,0.0,3.5][i%3]
		var opp:bool=i%2==0
		var start:float=(18+floori(float(i)/6)*53+float(i%3)*5) if opp else (104+floori(float(i)/6)*45+float(i%3)*8)
		var velocity:float=(6.0+float(i%3)*.45)*(1.0-.18*float(level_profile.wetness))
		_actor("truck" if i%5==0 else ("van" if i%3==0 else "sedan"),start,lane,-velocity if opp else velocity,opp)
	siren=AudioStreamPlayer3D.new()
	siren.name="FictionalAmbulanceCue"
	player.add_child(siren)
	_step_npcs(0)
func _setup_arcade_traffic()->void:
	# Isolated CLOSED fictional course made from the same city/road art, not public traffic.
	# Participants are neutral arcade competitors and there is no service convoy or active siren.
	var count:int=int(role_config.race_npcs)
	var leading:bool=Session.mode=="arcade_rakyat"
	for i in range(count):
		var side:float=-3.5 if i%2==0 else 3.5
		var slot:int=floori(float(i)/2)
		var start:float=(-12.0-slot*13.0) if leading else (12.0+slot*10.0)
		var pace:float=7.1+float(i%3)*.6
		var model:String=("race_bike" if Session.mode=="arcade_rakyat" else "carry_pickup") if i==0 else ["sedan","carry_pickup","van"][i%3]
		_actor(model,start,side,pace)
		vehicles[-1]["race_participant"]=true
	# A neutral moving pace actor in the centre on advanced levels makes traffic varied.
	# Neutral non-ranking pace vehicle belongs to the closed competition, not public traffic.
	_actor("sedan",75,0,6.8)
	vehicles[-1]["pace_npc"]=true
	if difficulty>=12:
		_actor("van",165,0,7.0)
		vehicles[-1]["pace_npc"]=true
	siren=AudioStreamPlayer3D.new()
	siren.name="MutedRaceServiceCue"
	player.add_child(siren)
	_step_npcs(0)
func _has_warning()->bool:
	return play_style in ["service","ambulance"]

func _setup_hud()->void:
	var canvas:=CanvasLayer.new()
	canvas.layer=10
	add_child(canvas)
	hud=HUD.new()
	hud.role=role
	hud.play_style=play_style
	hud.warning_available=_has_warning()
	hud.sound_on=sound_enabled
	hud.speed_instrument=is_instance_valid(speed_display)
	canvas.add_child(hud)
	hud.control_changed.connect(func(key:String,on:bool):action_state[key]=on)
	hud.steering_changed.connect(func(amount:float):
		analog_steer=amount
		action_state.left=amount<-.07
		action_state.right=amount>.07)
	hud.action_pressed.connect(_action)
	hud.glance_changed.connect(func(amount:float):glance_target=amount)

func _setup_audio()->void:
	var source:AudioStreamWAV=load("res://assets/audio/ambulance_game_cue.wav" if play_style=="ambulance" else "res://assets/audio/tot_tot_wuk_wuk.wav")
	source=source.duplicate()
	source.loop_mode=AudioStreamWAV.LOOP_FORWARD
	source.loop_end=int(source.get_length()*source.mix_rate)
	siren.stream=source
	siren.max_distance=85
	siren.unit_size=12
	siren.volume_db=-1.0
	siren.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	if play_style=="civilian":siren.play()
	var engine_source:AudioStreamWAV=load("res://assets/audio/engine_road.wav")
	engine_source=engine_source.duplicate()
	engine_source.loop_mode=AudioStreamWAV.LOOP_FORWARD
	engine_source.loop_end=int(engine_source.get_length()*engine_source.mix_rate)
	engine=AudioStreamPlayer.new()
	engine.stream=engine_source
	engine.volume_db=-10
	add_child(engine)
	engine.play()
	horn=AudioStreamPlayer.new()
	var horn_source:AudioStreamWAV=load("res://assets/audio/horn.wav")
	horn.stream=horn_source
	horn.volume_db=-12
	add_child(horn)
	record_fx=AudioStreamPlayer.new()
	record_fx.stream=load("res://assets/audio/record_celebration.wav")
	record_fx.volume_db=-3
	add_child(record_fx)

func _action(key:String)->void:
	# Modal Help can never resume the mission behind the overlay.
	if is_instance_valid(hud) and hud.help_open and key=="help":
		_action("help_close")
		return
	if is_instance_valid(hud) and hud.help_open and key not in ["help_close","motion_fx","fx_intensity","fx_quality","sound"]:return
	if (paused or done or returning_to_menu) and key in ["warning","horn","sign_l","sign_r"]:return
	match key:
		"sign_l":sign_l=not sign_l;sign_r=false
		"sign_r":sign_r=not sign_r;sign_l=false
		"pause":_set_pause(not paused)
		"sound":
			sound_enabled=not sound_enabled
			Session.sound_enabled=sound_enabled
			Session.save_fx_settings()
			if is_instance_valid(hud):
				hud.sound_on=sound_enabled
				hud.queue_redraw()
			AudioServer.set_bus_mute(0,not sound_enabled)
		"motion_fx":
			if is_instance_valid(fx):
				fx.reduced_motion=not fx.reduced_motion
				Session.reduce_motion=fx.reduced_motion
				hud.reduced_motion=fx.reduced_motion
				Session.save_fx_settings()
				hud.queue_redraw()
		"fx_intensity":
			if is_instance_valid(fx):
				Session.fx_intensity=.4 if Session.fx_intensity>=.99 else (.7 if Session.fx_intensity<.6 else 1.0)
				fx.intensity=Session.fx_intensity
				hud.fx_intensity=Session.fx_intensity
				Session.save_fx_settings()
				hud.queue_redraw()
		"fx_quality":
			if is_instance_valid(fx):
				Session.fx_quality=(Session.fx_quality+1)%4
				fx.quality_mode=Session.fx_quality
				fx.apply_quality(1 if Session.fx_quality==0 else Session.fx_quality-1)
				_update_mirror_budget(true)
				hud.fx_quality=Session.fx_quality
				Session.save_fx_settings()
				hud.queue_redraw()
		"rotate":
			var is_portrait:bool=get_viewport().get_visible_rect().size.y>get_viewport().get_visible_rect().size.x
			if OS.has_feature("android") or OS.has_feature("ios"):
				orientation_mode=(orientation_mode+1)%3
				DisplayServer.screen_set_orientation([DisplayServer.SCREEN_SENSOR,DisplayServer.SCREEN_PORTRAIT,DisplayServer.SCREEN_LANDSCAPE][orientation_mode])
			else:
				get_window().size=Vector2i(1280,720) if is_portrait else Vector2i(720,1280)
			_release_controls()
		"camera":
			camera_mode=(camera_mode+1)%3
			_fit()
		"warning":
			if _has_warning():
				warning_active=not warning_active
				if warning_active and not paused:
					siren.play()
				else:siren.stop()
				_update_warning_visuals()
				if is_instance_valid(hud):
					hud.state.warning=warning_active
					hud.queue_redraw()
		"menu":_return_to_menu()
		"restart":_restart_role()
		"next":
			if stage_enabled and done and stage_result=="completed" and Session.selected_level<20 and Session.select_level(Session.selected_level+1):
				_restart_role()
		"horn":
			horn.play()
			npc_horn_until=elapsed+.65
		"help":
			prior_help_pause=paused
			_set_pause(true)
			hud.help_open=true
		"help_close":
			hud.help_open=false
			_set_pause(prior_help_pause)


func _set_pause(value:bool)->void:
	paused=value
	if is_instance_valid(crowd):crowd.set_paused(value)
	if is_instance_valid(fx):
		fx.set_paused(value)
		_update_mirror_budget(true)
	if is_instance_valid(weather_rain):weather_rain.speed_scale=0.0 if paused else 1.0
	_release_controls()
	# Stop looping audio during pause; resume only the eligible sources.
	if paused:
		for audio in [siren,engine,horn,record_fx]:
			if is_instance_valid(audio):audio.stop()
	else:
		if is_instance_valid(engine) and not done:engine.play()
		if is_instance_valid(siren) and not done and (play_style=="civilian" or warning_active):siren.play()
	if is_instance_valid(hud):
		hud.state.paused=paused
		if is_instance_valid(lane_assist):
			if paused:lane_assist.hide_cues()
			_refresh_lane_assist()
		hud.queue_redraw()
	_update_warning_visuals()

func _update_warning_visuals()->void:
	if not _has_warning():return
	var on:bool=warning_active and not paused and int(elapsed*2.0)%2==0
	if is_instance_valid(fx):fx.set_warning(on)
	for mat in warning_materials:mat.emission_energy_multiplier=1.65 if on else .08
	if is_instance_valid(warning_light):
		warning_light.light_color=Color(1.0,.25,.12) if play_style=="ambulance" else Color(.045,.32,1.0)
		warning_light.light_energy=.6 if on else 0.0

func _return_to_menu()->void:
	_leave_scene(true)

func _restart_role()->void:
	_leave_scene(false)

func _leave_scene(to_menu:bool)->void:
	if returning_to_menu:return
	returning_to_menu=true
	_set_pause(true)
	if play_style=="civilian" and not smoke:records.save()
	for audio in [siren,engine,horn,record_fx]:
		if is_instance_valid(audio):audio.stop()
	await get_tree().create_timer(.16).timeout
	if is_instance_valid(fx):fx.release_audio_streams()
	if is_instance_valid(crowd):crowd.release_audio()
	for audio in [siren,engine,horn,record_fx]:
		if is_instance_valid(audio):audio.stream=null
	await get_tree().process_frame
	if to_menu:get_tree().change_scene_to_file("res://scenes/menu.tscn")
	else:get_tree().reload_current_scene()

func _release_controls()->void:
	for k in action_state:action_state[k]=false
	analog_steer=0
	visual_steer=0
	if is_instance_valid(steer_wheel):
		controls_detail.steer(0.0)
	if is_instance_valid(hud):hud.clear_controls()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_release_controls()
		# Mobile app interruption (e.g. call/lock screen): no deadline or input
		# progression until player explicitly resumes.
		if is_instance_valid(hud) and not done and not paused and not returning_to_menu:
			_set_pause(true)


func _fit()->void:
	var v:=get_viewport().get_visible_rect().size
	actual_layout=v
	if is_instance_valid(eye):
		var portrait:bool=v.y>v.x
		if role=="patwal":
			eye.fov=98 if portrait else 92
			eye.keep_aspect=Camera3D.KEEP_HEIGHT if portrait else Camera3D.KEEP_WIDTH
			eye.rotation_degrees=Vector3(-9,0,0)
		else:
			eye.fov=95 if portrait else 98
			eye.keep_aspect=Camera3D.KEEP_HEIGHT if portrait else Camera3D.KEEP_WIDTH
			eye.rotation_degrees=Vector3(-10,17,0) if portrait else Vector3(-12,11.3,0)
		eye.position=_blender_vec(fixture.eye)
		if camera_mode!=0:
			var near_view:bool=camera_mode==1
			# Third-person camera is purely presentational; same vehicle, simulation and scoring.
			var rear:float=4.8 if near_view else 9.0
			var height:float=2.35 if near_view else 4.55
			if role=="warga":rear+=1.1;height+=.35
			eye.position=Vector3(0,height,rear)
			eye.rotation_degrees=Vector3(-17.0 if near_view else -23.0,0,0)
			eye.keep_aspect=Camera3D.KEEP_HEIGHT if portrait else Camera3D.KEEP_WIDTH
			eye.fov=68.0 if portrait else 79.0
		if is_instance_valid(exterior):exterior.visible=camera_mode!=0
		if role=="warga":cockpit.visible=camera_mode==0
		if is_instance_valid(rider):rider.visible=camera_mode!=0
		if is_instance_valid(speed_display):speed_display.visible=camera_mode==0
		if is_instance_valid(fx):
			fx.capture_camera()
			_update_mirror_budget(true)
		else:
			for vp in views:vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if camera_mode==0 else SubViewport.UPDATE_DISABLED
	if is_instance_valid(hud):
		hud.camera_mode=camera_mode
		hud._layout()

func _update_mirror_budget(force:bool=false)->void:
	if not is_instance_valid(fx):return
	var tier:int=fx.quality_tier
	var changed:bool=tier!=mirror_budget_tier
	if changed:
		mirror_budget_tier=tier
		for i in range(views.size()):
			var original:Vector2i=mirror_native_sizes[i]
			var scale_value:float=[.50,.75,1.0][tier]
			views[i].size=Vector2i(maxi(64,roundi(original.x*scale_value)),maxi(64,roundi(original.y*scale_value)))
	if paused or done or camera_mode!=0:
		for vp in views:vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if tier==2:
		for vp in views:vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		return
	# Mirrors use the exact same world/camera transforms. Reduce refresh cost,
	# not geometry correctness. Low 20 Hz, medium 30 Hz at 60 physics ticks.
	mirror_budget_tick+=1
	var interval:int=3 if tier==0 else 2
	if changed or force or mirror_budget_tick%interval==0:
		for vp in views:vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		mirror_frames_requested+=1

func _player_position()->Vector3:
	return Vector3(destination.center(y)+offset,0,-y) if destination!=null and destination.branch else route.pos(y,offset)
func _player_traffic_lane()->float:
	return _player_position().x-route.center(y)
func _pose()->void:
	player.position=_player_position()
	district.follow(player.position)
	player.rotation.y=destination.heading(y) if destination!=null and destination.branch else route.heading(y)
	if mirror_cams.size()!=fixture.mirrors.size():return
	for i in range(mirror_cams.size()):
		var origin:Vector3=mirror_positions[i]
		mirror_cams[i].global_position=player.to_global(origin)
		mirror_cams[i].look_at(player.to_global(origin+mirror_directions[i]*18.0),Vector3.UP)

func _step_npcs(dt:float,player_sample:Dictionary={})->void:
	if dt>0:
		var next:Dictionary=Traffic.advance(vehicles,player_sample,dt,elapsed,float(destination_data.bay_station)+20 if destination!=null else Traffic.FRONT_LIMIT)
		# Commit all states before updating any transforms. All viewports see one world.
		for a in vehicles:
			var v:Dictionary=next[a.id]
			a.y=v.y
			a.fx_decel=maxf(0.0,(absf(float(a.speed))-absf(float(v.speed)))/maxf(dt,.001))
			a.speed=v.speed
			a.active=v.active
	for a in vehicles:
		var n:Node3D=a.node
		n.visible=a.active
		var previous:=n.position
		n.position=route.pos(float(a.y),float(a.lane),a.opp)
		if dt>0 and a.active and a.has("rolling"):
			a.rolling.advance(previous.distance_to(n.position))
		n.rotation.y=route.heading(float(a.y),a.opp)
	for i in range(event_lights.size()):
		event_lights[i].light_energy=2.7 if int(elapsed*4.0+i)%2==0 else 0.15

func _step_courtesy(dt:float)->void:
	if courtesy_flow!=null:
		courtesy_flow.step(vehicles,warning_active,dt,{"y":y,"lane":_player_traffic_lane(),"length":float(role_config.body_length),"width":float(role_config.body_width),"speed":speed})
		if service!=null:service.safe_yields=courtesy_flow.yielded
		return
	# A single authored courtesy moment in the fictional scene. No targeting.
	if play_style!="service" or courtesy_done or (not warning_active and not courtesy_started):return
	var a:Dictionary=vehicles[courtesy_id]
	var courtesy_destination:float=-3.5
	if not YieldEvent.may_move(a,vehicles,courtesy_destination,{"y":y,"lane":offset,"length":float(role_config.body_length)}):return
	courtesy_started=true
	a.lane=move_toward(float(a.lane),courtesy_destination,1.05*dt)
	if is_equal_approx(float(a.lane),courtesy_destination):
		courtesy_done=true
		service.safe_yields+=1

func _physics_process(dt:float)->void:
	if not is_instance_valid(eye) or paused or done:return
	elapsed+=dt
	simulation_tick+=1
	cooldown=maxf(0.0,cooldown-dt)
	var gas:bool=action_state.gas or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var brake:bool=action_state.brake or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var left:bool=action_state.left or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var right:bool=action_state.right or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var previous_speed:float=speed
	var previous_world:Vector3=_player_position()
	var previous_y:float=y
	var previous_offset:float=offset
	var previous_dist:float=dist
	var previous_branch:bool=destination.branch if destination!=null else false
	var previous_decision:bool=destination.decision_made if destination!=null else false
	speed=Drive.next_speed(speed,gas,brake,condition,dt)
	if role=="patwal" and speed>float(role_config.max_speed):speed=move_toward(speed,float(role_config.max_speed),dt*2.0)
	var steering:float=analog_steer if absf(analog_steer)>.01 else float(right)-float(left)
	visual_steer=lerpf(visual_steer,steering,minf(dt*12.0,1.0))
	hud.steer_visual=visual_steer
	var portrait:bool=get_viewport().get_visible_rect().size.y>get_viewport().get_visible_rect().size.x
	if Input.is_physical_key_pressed(KEY_Z):glance_target=1.0
	elif Input.is_physical_key_pressed(KEY_C):glance_target=-1.0
	elif not hud.glance_active:glance_target=0.0
	glance=lerpf(glance,glance_target,minf(dt*7.0,1.0))
	if camera_mode==0:
		if role=="patwal":
			eye.rotation_degrees=Vector3(-9.0,glance*38.0,-steering*3.8)
		else:
			eye.rotation_degrees=Vector3(-10 if portrait else -12,(17.0 if portrait else 11.3)+glance*38.0,0)
	if is_instance_valid(steer_wheel):
		controls_detail.steer(visual_steer)
	if signal_nodes.size()==2:
		signal_nodes[0].visible=sign_l and int(elapsed*3)%2==0
		signal_nodes[1].visible=sign_r and int(elapsed*3)%2==0
	var old_lane:int=roundi(offset/3.5)
	var edge_limit:float=lerpf(4.4,2.1,clampf((y-destination.junction)/25.0,0,1)) if destination!=null and destination.branch else 4.4
	offset=clampf(offset+steering*minf(speed*(.29 if role=="patwal" else .25),3.8)*dt,-edge_limit,edge_limit)
	var new_lane:int=roundi(offset/3.5)
	if new_lane!=old_lane:
		if (new_lane<old_lane and not sign_l) or (new_lane>old_lane and not sign_r):
			safety=maxf(0.0,safety-3)
	var ordinary_before:Dictionary={}
	if play_style in ["service","ambulance"]:
		for a in vehicles:
			if a.active and not a.opp and not a.fictional:ordinary_before[a.id]=float(a.y)
	var travelled:float=Drive.distance_step(previous_speed,speed,dt)
	y+=travelled/(destination.scale(y) if destination!=null and destination.branch else 1.0)
	dist+=travelled
	if destination!=null:
		offset=destination.resolve_fork(previous_y,y,offset)
		if destination.branch and not previous_branch and not sign_l:safety=maxf(0,safety-3)
	if not stage_enabled:difficulty=clampi(1+int(dist/75.0),1,5)
	var actor_previous:Dictionary={}
	if is_instance_valid(fx):
		for a in vehicles:
			if a.active:actor_previous[a.id]=route.pos(float(a.y),float(a.lane),a.opp)
	_step_courtesy(dt)
	_step_npcs(dt,{"previous_y":previous_y,"next_y":y,"speed":speed,"lane":_player_traffic_lane(),"length":float(role_config.body_length),"width":float(role_config.body_width)})
	_update_warning_visuals()
	# Game contact checks use shared projected-world positions, including opposing lanes.
	var near:=false
	var contact:=false
	var contact_strength:float=0.0
	var collision_event:Dictionary={}
	var side_risk:=false
	var nearest_clearance:float=999.0
	if stage_enabled:
		var current_world:Vector3=_player_position()
		var player_velocity:Vector3=(current_world-previous_world)/maxf(dt,.001)
		var player_x:float=current_world.x
		for a in vehicles:
			if not a.active:continue
			var actor_x:float=route.center(float(a.y),a.opp)+float(a.lane)
			var w:float=float(a.get("width",1.85))
			var half_length:float=(float(a.length)+float(role_config.body_length))*.5
			if SafetyRules.overlaps(player_x,y,float(role_config.body_width),float(role_config.body_length),actor_x,float(a.y),w,float(a.length)):
				contact=true
				var actor_world:Vector3=route.pos(float(a.y),float(a.lane),a.opp)
				var actor_velocity:Vector3=(actor_world-Vector3(actor_previous.get(a.id,actor_world)))/maxf(dt,.001)
				var delta_v:float=(player_velocity-actor_velocity).length() if actor_previous.has(a.id) else absf(speed-float(a.speed))
				if delta_v>=contact_strength:
					contact_strength=delta_v
					var model:String=str(a.model)
					var material:String="rubber" if model=="incident_cone" else ("metal" if model in ["truck","van"] else "plastic")
					var actor_mass:float=3600.0 if model=="truck" else (350.0 if model in ["race_bike","escort_motor"] else 1250.0)
					collision_event=Drive.impact_event(delta_v,350.0 if role=="patwal" else 1750.0,actor_mass,material,dt)
					# Estimated contact location on the committed gameplay body.
					collision_event["position"]=current_world+Vector3(clampf(actor_world.x-current_world.x,-float(role_config.body_width)*.5,float(role_config.body_width)*.5),.45,clampf(actor_world.z-current_world.z,-float(role_config.body_length)*.5,float(role_config.body_length)*.5))
					last_contact={"actor":a.id,"model":a.model,"incident":a.get("incident",false),"y":a.y,"lane":a.lane,"player_y":y,"player_lane":_player_traffic_lane(),"seconds":elapsed}
			var lateral_clearance:float=absf(player_x-actor_x)-(w+float(role_config.body_width))*.5
			var longitudinal:float=absf(float(a.y)-y)-half_length
			nearest_clearance=minf(nearest_clearance,Vector2(maxf(lateral_clearance,0.0),maxf(longitudinal,0.0)).length())
			if lateral_clearance>=0.0 and lateral_clearance<.32 and absf(float(a.y)-y)<half_length and absf(speed-float(a.speed))>3.0:side_risk=true
			if not a.opp and lateral_clearance<0.0:
				var gap:float=float(a.y)-y-half_length
				if SafetyRules.closing_risk(speed,float(a.speed),gap):near=true
		if is_instance_valid(crowd):
			var npc_sample:Dictionary={"position":current_world,"velocity":player_velocity,"braking":maxf(0.0,(previous_speed-speed)/maxf(dt,.001)),"siren":warning_active,"horn":elapsed<npc_horn_until}
			var active_crowd:bool=destination.branch and current_world.distance_to(crowd.center)<95
			crowd.audio_enabled=sound_enabled
			crowd.tick(dt,npc_sample,float(level_profile.wetness),fx.quality_tier if is_instance_valid(fx) else 1,active_crowd)
			if active_crowd:
				var hit:Dictionary=crowd.collision(previous_world,current_world,float(role_config.body_length),float(role_config.body_width),speed)
				if not hit.is_empty():
					contact=true
					if cooldown<=0:
						contact_strength=maxf(contact_strength,speed)
						crowd.report_contact(int(hit.id),speed,npc_sample,float(level_profile.wetness))
						collision_event=Drive.impact_event(speed,350.0 if role=="patwal" else 1750.0,70.0,"rubber",dt)
						collision_event["position"]=hit.position
						last_contact={"actor":hit.id,"model":"pedestrian","seconds":elapsed}
		if contact:
			# Discard this tick's player translation to prevent credit from penetrating an NPC.
			y=previous_y;offset=previous_offset;dist=previous_dist
			if destination!=null:destination.branch=previous_branch;destination.decision_made=previous_decision
			speed=0.0
			if cooldown<=0:
				condition=maxf(0.0,condition-25)
				safety=maxf(0.0,safety-22)
				cooldown=1.25
				contact_strength=maxf(contact_strength,1.0)
			else:
				contact_strength=0.0
				collision_event.clear()
		elif near:safety=maxf(0.0,safety-dt*1.5)
	else:
		for a in vehicles:
			if a.opp or not a.active:continue
			var dy:float=float(a.y)-y
			var dx:float=absf(float(a.lane)-offset)
			var width:float=1.2 if role=="patwal" else 1.55
			if dx<width and dy>0 and dy<maxf(5,speed*1.5):near=true
			if dx<width and absf(dy)<(float(a.length)+float(role_config.body_length))*0.5 and cooldown<=0:
				condition=maxf(0.0,condition-25)
				safety=maxf(0.0,safety-22)
				speed*=0.35
				cooldown=1.25
		if near:safety=maxf(0.0,safety-dt*1.5)
	# Descriptive post-run statistics only: no score or progression effect.
	if play_style in ["service","ambulance"] and condition==100.0 and safety>=80.0:
		for a in vehicles:
			if a.active and ordinary_before.has(a.id) and previous_y<=float(ordinary_before[a.id]) and y>float(a.y):
				ordinary_passed[a.id]=true
	stress=clampf(stress+dt*(6.0 if near else -2.0)+(dt*1.8 if elapsed>4 and elapsed<20 else 0.0),0.0,100.0)
	var mission_distance:float=dist
	if destination!=null:
		if elapsed<float(role_config.mission_time_budget) and safety>=80 and condition>=75:destination.update(y,offset,speed,dt)
		mission_distance=destination.evaluate_distance(dist)
		if destination.missed:
			if service!=null:service.state="failed"
			if patient!=null:patient.state="failed"
	if play_style=="service":
		service.evaluate(mission_distance,elapsed,safety,condition)
		if service.state!="running":
			done=true
			_release_controls()
			warning_active=false
			siren.stop()
			_update_warning_visuals()
			if service.state=="completed" and not mission_announced:
				mission_announced=true
				hud.celebrate_mission(elapsed,service.new_record)
				record_fx.play()
	elif play_style=="ambulance":
		patient.update_comfort(dt,previous_speed,speed,steering,float(level_profile.wetness))
		patient.evaluate(mission_distance,elapsed,safety,condition)
		if patient.state!="running":
			done=true;_release_controls();warning_active=false;siren.stop();_update_warning_visuals()
			if patient.state=="completed" and not mission_announced:
				mission_announced=true;hud.celebrate_mission(elapsed,patient.new_record);record_fx.play()
	elif play_style=="arcade":
		race.evaluate(dist,elapsed,safety,condition,vehicles)
		if race.state!="running":done=true;_release_controls()
	else:
		if (stage_enabled and (dist>=float(role_config.target_distance) or safety<80 or condition<75)) or (not stage_enabled and (y>=350 or condition<=0 or safety<=0)):
			done=true
			_release_controls()
		if safety>=80.0 and condition>=75.0:safe_run_distance=dist
		if records.update(dist,safety,condition):_celebrate_record(dist)
		if done:records.save()
	if stage_enabled and done and stage_result=="running":
		_finalize_level()
	_pose()
	# Publish cockpit instruments from final committed speed, including contact response.
	if is_instance_valid(speed_needle):speed_needle.rotation.z=deg_to_rad(-speed*3.6*1.3)
	if is_instance_valid(speed_display):speed_display.text="%d" % (speed*3.6)
	if not is_instance_valid(fx):controls_detail.instruments(speed*3.6,1100.0)
	if is_instance_valid(fx):
		# Restore the authored camera origins; no accumulated presentation offset.
		if camera_mode==0:fx.base_rotation=eye.rotation_degrees
		var remaining_fraction:float=clampf(1.0-elapsed/maxf(float(role_config.mission_time_budget),1.0),0.0,1.0)
		var surface:String="concrete" if destination.branch and y>=float(destination_data.osm_branch_end) else "asphalt"
		var seam_crossed:bool=destination.branch and previous_y<float(destination_data.osm_branch_end) and y>=float(destination_data.osm_branch_end)
		var road_hit:float=clampf(speed/22.0,0.0,1.0)*.8 if seam_crossed else 0.0
		var telemetry:Dictionary=Drive.effect_telemetry(previous_speed,speed,dt,steering,gas,brake,float(level_profile.wetness),surface,road_hit)
		telemetry["collision"]=collision_event
		telemetry["near_miss"]=side_risk
		telemetry["traffic_distance"]=nearest_clearance
		telemetry["night"]=level_profile.time_of_day=="night"
		telemetry["patient_risk"]=1.0-float(patient.stability)/100.0 if patient!=null else 0.0
		fx.update_fx(dt,speed,previous_speed,steering,gas,brake,float(level_profile.wetness),near or side_risk,contact_strength,1.0-remaining_fraction,vehicles,telemetry)
		controls_detail.instruments(speed*3.6,float(fx.rpm))
		if done:
			fx.finish()
			if is_instance_valid(crowd):crowd.set_paused(true)
		_update_mirror_budget()
	elif is_instance_valid(engine):engine.pitch_scale=(0.95+speed*0.035) if role=="patwal" else (0.85+speed*0.024)
	hud.state={"distance":dist,"speed":speed*3.6,"safety":safety,"stress":stress,"condition":condition,"level":difficulty,"left":sign_l,"right":sign_r,"paused":paused,"best":records.best,"warning":warning_active,"done":done}
	hud.state["valid_distance"]=safe_run_distance
	hud.state["elapsed"]=elapsed
	if stage_enabled:
		hud.state["level_target"]=float(role_config.target_distance)
		hud.state["stage_result"]=stage_result
		hud.state["medal"]=stage_medal
		hud.state["saved"]=stage_saved
		hud.state["night"]=level_profile.time_of_day=="night"
	if play_style=="service":
		hud.state["mission"]=service.state
		hud.state["remaining"]=maxf(0,service.budget-elapsed)
		hud.state["target"]=service.target
		hud.state["mission_score"]=service.score
		hud.state["best_time"]=service.best_time
		hud.state["ordinary_passed"]=ordinary_passed.size()
	elif play_style=="ambulance":
		hud.state["patient_stability"]=patient.stability
		if patient.comfort_enabled:
			hud.state["comfort"]=patient.comfort;hud.state["rough_active"]=patient.rough_active
		hud.state["remaining"]=maxf(0,patient.budget-elapsed)
		hud.state["mission"]=patient.state
		hud.state["mission_score"]=patient.score
		hud.state["best_time"]=patient.best_time
		hud.state["target"]=patient.target
	elif play_style=="arcade":
		hud.state["race_rank"]=race.rank
		hud.state["race_total"]=race.total
		hud.state["remaining"]=maxf(0,race.budget-elapsed)
		hud.state["mission"]=race.state
		hud.state["mission_score"]=race.score
		hud.state["target"]=race.target
	if incident_manager!=null:
		hud.state["incident"]=incident_manager.upcoming(y)
		hud.state["incident_count"]=incident_manager.entries.size()
		hud.state["active_traffic"]=vehicles.filter(func(a:Dictionary)->bool:return a.active).size()
	if destination!=null:
		hud.state["station"]=y
		hud.state["map_x"]=_player_position().x
		hud.state["destination"]=destination.name
		hud.state["destination_guidance"]="HATI-HATI · PEJALAN KAKI" if is_instance_valid(crowd) and crowd.crossing_owner>=0 and destination.branch and absf(y-destination.bay)<27 else destination.guidance(y)
		hud.state["destination_arrived"]=destination.arrived
		hud.state["destination_failure"]=destination.failure
		hud.state["destination_remaining"]=0.0 if destination.arrived else maxf(0.0,float(role_config.target_distance)-dist)
	if courtesy_flow!=null:
		hud.state["courtesy"]=courtesy_flow.metrics()
		hud.state["ordinary_passed"]=ordinary_passed.size()
	if is_instance_valid(lane_assist):_refresh_lane_assist()
	if done:hud._layout()
	hud.queue_redraw()

func _unhandled_key_input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_Q:_action("sign_l")
			KEY_E:_action("sign_r")
			KEY_H:_action("horn")
			KEY_P:_action("pause")
			KEY_M:_action("sound")
			KEY_B:_action("motion_fx")
			KEY_N:_action("fx_intensity")
			KEY_K:_action("fx_quality")
			KEY_F:_action("rotate")
			KEY_V:_action("camera")
			KEY_R:_restart_role()
			KEY_T:_action("warning")
			KEY_ESCAPE:_action("menu")
			KEY_F1:_action("help")

func _celebrate_record(distance:float)->void:
	hud.celebrate(distance)
	if is_instance_valid(record_fx):record_fx.play()
	if not smoke and OS.has_feature("mobile"):Input.vibrate_handheld(140)
func _exit_tree()->void:
	if is_instance_valid(records) and not smoke and play_style=="civilian":records.save()
func _smoke_test()->void:
	# Assertions exercise runtime components, not pixels or Android sensors.
	await get_tree().create_timer(0.25).timeout
	assert(geometry_ok and views.size()==3 and mirror_cams.size()==3)
	assert(texture_overrides>=1 and shadow_count==vehicles.size())
	assert(physical_mirrors.size()==3 and hud.get_child_count()==0)
	assert(is_instance_valid(steer_wheel) and is_instance_valid(speed_needle) and signal_nodes.size()==2)
	for i in range(3):
		assert(physical_mirrors[i].material_override is ShaderMaterial)
		assert(physical_mirrors[i].layers==2)
		assert(physical_mirrors[i].material_override.get_shader_parameter("rear_view")!=null)
	assert(dist>0 and vehicles.size()>=20)
	assert(ResourceLoader.exists("res://assets/models/carry_pickup.glb"))
	assert(is_instance_valid(siren) and siren.stream.get_length()>1.0 and siren.playing)
	assert(views[0].world_3d==get_world_3d() and mirror_cams[0].cull_mask==1)
	# Direct layout tests for both dimensions, independent of headless OS window.
	hud.size=Vector2(720,1280);hud._layout()
	assert(hud.portrait and physical_mirrors.size()==3)
	hud.size=Vector2(1280,720);hud._layout()
	assert(not hud.portrait and physical_mirrors.size()==3)
	for key in hud.buttons:
		var b:Vector3=hud.buttons[key]
		assert(b.x>=b.z and b.y>=b.z and b.x+b.z<=hud.size.x and b.y+b.z<=hud.size.y)
	# Ordinary traffic collision has a consequence, without rewarding it.
	var sample:Dictionary=vehicles[0]
	sample.y=y
	sample.lane=offset
	var old_condition:float=condition
	_physics_process(0.016)
	assert(condition<old_condition)
	_action("sign_l");assert(sign_l and not sign_r)
	_action("sign_r");assert(sign_r and not sign_l)
	_action("pause");assert(paused and not action_state.gas)
	# Personal record and celebration are debounced and persistent.
	assert(not records.update(35.0,70.0,100.0))
	assert(records.update(35.0,100.0,100.0))
	_celebrate_record(35.0)
	assert(hud.celebration_count==1 and hud.confetti.size()==92 and record_fx.playing)
	assert(not records.update(36.0,100.0,100.0))
	records.save()
	var reopened:RefCounted=Record.new("user://test_records_v3.cfg")
	assert(reopened.best>=36.0 and reopened.record_count==1)
	_action("help");assert(hud.help_open)
	_action("help_close")
	print("SMOKE_OK: Carry GLB, 3 physical mesh mirrors, 25 contact shadows, audio, collision, both HUDs, labels/help, record persistence & celebration")
	record_fx.stop()
	record_fx.stream=null
	siren.stop()
	engine.stop()
	horn.stop()
	siren.stream=null
	engine.stream=null
	horn.stream=null
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(0)

func _audit_touch(key:String,id:int,pressed:bool)->void:
	var b:Vector3=hud.buttons["steer"] if key in ["left","right"] else hud.buttons[key]
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.pressed=pressed
	event.position=Vector2(b.x+(-b.z*.78 if key=="left" else (b.z*.78 if key=="right" else 0)),b.y)
	hud._input(event)

func _audit_advance(seconds:float)->void:
	for i in range(roundi(seconds*60.0)):
		_physics_process(1.0/60.0)

func _audit_snapshot()->void:
	assert(player.position.distance_to(route.pos(y,offset))<0.0001)
	assert(absf(float(hud.state.speed)-speed*3.6)<0.0001)
	assert(absf(float(hud.state.distance)-dist)<0.0001)
	assert(absf(speed_needle.rotation.z-deg_to_rad(-speed*3.6*1.3))<0.001)
	for a in vehicles:
		assert((a.node as Node3D).position.distance_to(route.pos(float(a.y),float(a.lane),bool(a.opp)))<0.0001)
		assert((a.node as Node3D).visible==bool(a.active))
	for i in range(3):
		assert(views[i].world_3d==get_world_3d())
		assert(mirror_cams[i].global_position.distance_to(player.to_global(mirror_positions[i]))<0.0001)

func _gameplay_audit()->void:
	# Actual root scene, actual input path/physics; no graphical pixels or physical Android.
	await get_tree().create_timer(0.25).timeout
	var checks:Array[Dictionary]=[]
	var initial_traffic:Array[Dictionary]=vehicles.duplicate(true)
	var v60:float=0.0
	var v30:float=0.0
	var v120:float=0.0
	for i in range(120):v60=Drive.next_speed(v60,true,false,100.0,1.0/60.0)
	for i in range(60):v30=Drive.next_speed(v30,true,false,100.0,1.0/30.0)
	for i in range(240):v120=Drive.next_speed(v120,true,false,100.0,1.0/120.0)
	assert(absf(v60-4.0)<0.00001 and absf(v60-v30)<0.00001 and absf(v60-v120)<0.00001)
	checks.append({"id":"G01","result":"PASS","throttle_from_rest_2s_kmh":v60*3.6,"same_30_60_120_hz":true})
	var damaged:float=6.0
	for i in range(120):damaged=Drive.next_speed(damaged,true,false,75.0,1.0/60.0)
	assert(damaged>6.0)
	assert(Drive.next_speed(6.0,true,true,100.0,1.0)<6.0 and Drive.next_speed(1.0,false,true,100.0,1.0)==0.0)
	checks.append({"id":"G02","result":"PASS","damaged_throttle_2s_kmh":damaged*3.6,"brake_priority":true,"no_reverse_under_brake":true})
	# Actual HUD touch event and actual scene motion, test both aspect layouts.
	hud.size=Vector2(720,1280);hud._layout()
	var start_speed:float=speed
	var start_y:float=y
	_audit_touch("gas",11,true)
	assert(action_state.gas)
	_audit_advance(1.0)
	assert(speed>start_speed and y>start_y)
	var gas_speed:float=speed
	_audit_snapshot()
	_audit_touch("brake",12,true)
	assert(action_state.gas and action_state.brake)
	_audit_advance(1.0)
	assert(speed<gas_speed)
	var brake_speed:float=speed
	_audit_touch("gas",11,false)
	_audit_advance(1.0)
	assert(is_zero_approx(speed))
	var stopped_y:float=y
	_audit_advance(0.5)
	assert(is_equal_approx(y,stopped_y))
	_audit_touch("brake",12,false)
	assert(not action_state.gas and not action_state.brake)
	_audit_snapshot()
	checks.append({"id":"G03","result":"PASS","actual_hud_start_kmh":start_speed*3.6,"after_gas_1s_kmh":gas_speed*3.6,"after_brake_both_1s_kmh":brake_speed*3.6,"after_brake_hold_kmh":speed*3.6,"stationary_under_brake":true,"portrait":true})
	hud.size=Vector2(1280,720);hud._layout()
	_audit_touch("gas",21,true);_audit_touch("left",22,true)
	assert(action_state.gas and action_state.left)
	_audit_touch("gas",21,false)
	assert(not action_state.gas and action_state.left)
	_release_controls()
	assert(not action_state.left and not action_state.gas)
	_audit_touch("brake",23,true);assert(action_state.brake)
	_audit_touch("brake",23,false);assert(not action_state.brake)
	checks.append({"id":"G04","result":"PASS","landscape_multitouch":true,"release_independent":true,"clear_controls":true})
	# Snapshot order and generic ordinary road following. No target logic.
	var sample:Array[Dictionary]=[
		{"id":1,"y":45.0,"lane":0.0,"speed":4.0,"length":4.2,"cruise":7.0,"phase":0.0,"fictional":false,"opp":false,"active":true},
		{"id":2,"y":34.0,"lane":0.0,"speed":7.0,"length":4.2,"cruise":8.0,"phase":0.2,"fictional":false,"opp":false,"active":true},
		{"id":3,"y":40.0,"lane":3.5,"speed":6.0,"length":5.0,"cruise":8.0,"phase":0.5,"fictional":false,"opp":false,"active":true},
		{"id":4,"y":60.0,"lane":0.0,"speed":-5.0,"length":4.2,"cruise":-8.0,"phase":0.4,"fictional":false,"opp":true,"active":true}]
	var reversed:Array[Dictionary]=sample.duplicate(true)
	reversed.reverse()
	var slow_player:Dictionary={"previous_y":20.0,"next_y":20.0,"speed":0.0,"lane":0.0,"length":4.15}
	var a:Dictionary=Traffic.advance(sample,slow_player,1.0/60.0,2.0)
	var b:Dictionary=Traffic.advance(reversed,slow_player,1.0/60.0,2.0)
	var c:Dictionary=Traffic.advance(sample,{},1.0/60.0,2.0)
	for id in a:
		assert(is_equal_approx(float(a[id].y),float(b[id].y)))
		assert(is_equal_approx(float(a[id].speed),float(b[id].speed)))
		assert(is_equal_approx(float(a[id].y),float(c[id].y)))
	assert(float(a[4].y)<60.0)
	checks.append({"id":"G05","result":"PASS","ahead_independent_of_slower_player_behind":true,"order_invariant":true,"opposing_direction":true})
	# Generic follower behind a stationary body slows without overlapping it.
	var followers:Array[Dictionary]=[
		{"id":0,"y":0.0,"lane":0.0,"speed":8.0,"length":4.0,"cruise":8.0,"phase":0.1,"opp":false,"fictional":false,"active":true},
		{"id":1,"y":12.0,"lane":0.0,"speed":0.0,"length":4.0,"cruise":0.0,"phase":0.0,"opp":false,"fictional":false,"active":true}]
	var min_gap:float=INF
	for tick in range(720):
		var next:Dictionary=Traffic.advance(followers,{},1.0/60.0,float(tick)/60.0)
		for item in followers:
			var r:Dictionary=next[item.id];item.y=r.y;item.speed=r.speed;item.active=r.active
		min_gap=minf(min_gap,float(followers[1].y)-float(followers[0].y)-4.0)
	assert(min_gap>=Traffic.MIN_CLEARANCE-0.0001)
	assert(float(followers[0].speed)<0.001)
	checks.append({"id":"G06","result":"PASS","ordinary_following_12s_min_body_clearance_m":min_gap,"follower_stopped":true})
	var exit_actor:Array[Dictionary]=[{"id":0,"y":447.99,"lane":0.0,"speed":8.0,"length":4.0,"cruise":8.0,"phase":0.0,"opp":false,"fictional":false,"active":true}]
	var ex:Dictionary=Traffic.advance(exit_actor,{},1.0/60.0,0.0)
	assert(not ex[0].active and float(ex[0].y)>447.99)
	checks.append({"id":"G07","result":"PASS","finite_slice_exit_no_wrap":true})
	# Run the existing shared world for another 10 seconds using ordinary controls.
	# Scene transitions use one committed pose, not separately animated mirror actors.
	var snapshots:int=0
	for tick in range(600):
		if done:break
		action_state.gas=tick%180<60
		action_state.brake=tick%180>=120
		_physics_process(1.0/60.0)
		_audit_snapshot()
		snapshots+=1
	assert(snapshots>=300)
	_release_controls()
	checks.append({"id":"G08","result":"PASS","actual_scene_ticks_checked":snapshots,"shared_world_camera_and_hud_sync":true})
	var before_pause:float=y
	_action("pause")
	_physics_process(1.0/60.0)
	assert(is_equal_approx(y,before_pause))
	checks.append({"id":"G09","result":"PASS","paused_motion_stops":true})
	# 60 seconds of the seeded 25-actor scene traffic independent of player controls.
	# Confirms no wrap and spacing consistency through a finite public-road test segment.
	var minimum:float=INF
	var active_retired:int=0
	for tick in range(3600):
		var next:Dictionary=Traffic.advance(initial_traffic,{},1.0/60.0,float(tick)/60.0)
		for item in initial_traffic:
			var motion:Dictionary=next[item.id]
			var old_y:float=float(item.y)
			var old_speed:float=float(item.speed)
			assert(absf(float(motion.y)-old_y)<=maxf(absf(old_speed),absf(float(motion.speed)))/60.0+0.001)
			if item.active and not motion.active:active_retired+=1
			item.y=motion.y;item.speed=motion.speed;item.active=motion.active
		for i in range(initial_traffic.size()):
			var first:Dictionary=initial_traffic[i]
			if not first.active:continue
			for j in range(i+1,initial_traffic.size()):
				var second:Dictionary=initial_traffic[j]
				if not second.active or first.opp!=second.opp or absf(float(first.lane)-float(second.lane))>.25:continue
				var gap_actual:float=absf(float(first.y)-float(second.y))-(float(first.length)+float(second.length))*.5
				minimum=minf(minimum,gap_actual)
	assert(minimum>=Traffic.MIN_CLEARANCE-0.001)
	checks.append({"id":"G10","result":"PASS","seeded_traffic_actor_count":initial_traffic.size(),"seconds":60,"same_lane_min_body_clearance_m":minimum,"actors_retired_without_wrap":active_retired})
	print("GAMEPLAY_AUDIT_OK ",JSON.stringify(checks))
	for audio in [record_fx,siren,engine,horn]:
		audio.stop()
	await get_tree().create_timer(0.25).timeout
	for audio in [record_fx,siren,engine,horn]:
		audio.stream=null
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(0)

func _dual_mode_audit()->void:
	await get_tree().create_timer(.2).timeout
	assert(Session.menu_selected and Session.mode==role)
	assert(role_config.vehicle.ends_with("cockpit.glb"))
	assert(vehicles.size()==25 and geometry_ok)
	var tests:Array[Dictionary]=[]
	var expected:int=2 if role=="patwal" else 3
	assert(physical_mirrors.size()==expected and views.size()==expected)
	for i in range(expected):
		assert(views[i].world_3d==get_world_3d())
		assert(physical_mirrors[i].material_override is ShaderMaterial)
		assert(mirror_cams[i].global_position.distance_to(player.to_global(mirror_positions[i]))<.0001)
	tests.append({"id":"D01","menu_selection":role,"physical_mirrors":expected,"world_shared":true})
	hud.size=Vector2(720,1280);hud._layout()
	assert(hud.portrait and hud.buttons.has("warning")==(role=="patwal"))
	var before:float=speed
	_audit_touch("gas",10,true)
	_audit_advance(1.0)
	_audit_touch("gas",10,false)
	assert(speed>before and y>0)
	var accel:float=speed
	hud.size=Vector2(1280,720);hud._layout()
	_audit_touch("brake",11,true)
	_audit_advance(1.0)
	_audit_touch("brake",11,false)
	assert(speed<accel and not action_state.brake)
	assert(absf(float(hud.state.speed)-speed*3.6)<.0001)
	tests.append({"id":"D02","portrait_gas_kmh":accel*3.6,"landscape_brake_kmh":speed*3.6,"hud_sync":true})
	if role=="patwal":
		assert(not warning_active and not siren.playing and service.state=="running")
		assert(warning_nodes.size()==4 and warning_materials.size()==4)
		_audit_touch("warning",12,true)
		_audit_touch("warning",12,false)
		assert(warning_active and siren.playing)
		# Pure generic courtesy fixture: blocked destination never gets forced.
		var sample:Dictionary={"id":0,"active":true,"opp":false,"fictional":false,"lane":0.0,"y":20.0,"length":4.0}
		var blocker:Dictionary={"id":1,"active":true,"opp":false,"fictional":false,"lane":-3.5,"y":20.0,"length":4.0}
		var samples:Array[Dictionary]=[sample,blocker]
		assert(not YieldEvent.may_move(sample,samples,-3.5,{}))
		blocker.y=50.0
		assert(YieldEvent.may_move(sample,samples,-3.5,{}))
		# Isolated authored courtesy animation, not an actual convoy maneuver.
		var original:Array[Dictionary]=vehicles.duplicate(true)
		for a in vehicles:
			if a.id!=courtesy_id:a.active=false
		vehicles[courtesy_id].y=y+25.0
		vehicles[courtesy_id].lane=0.0
		# Once a voluntary NPC lane transition has begun, turning warning off
		# does not freeze it half-way; generic safety gate remains active.
		for i in range(30):_physics_process(1.0/60.0)
		assert(courtesy_started and not courtesy_done)
		_action("warning")
		assert(not warning_active and not siren.playing)
		for i in range(240):_physics_process(1.0/60.0)
		assert(courtesy_done and service.safe_yields==1)
		_action("warning")
		assert(is_equal_approx(float(vehicles[courtesy_id].lane),-3.5))
		assert(float(hud.state.distance)==dist and hud.state.warning)
		tests.append({"id":"D03","warning_toggle":true,"blocked_courtesy_prevented":true,"clear_fictional_courtesy_completed":true,"no_frozen_transition_when_warning_disabled":true})
		# Pause holds both game and sound; resume without changing warning status.
		var t_before:float=elapsed
		_action("pause")
		assert(paused and not siren.playing)
		_physics_process(1.0/60.0)
		assert(elapsed==t_before)
		_action("pause")
		assert(not paused and siren.playing)
		_audit_touch("warning",15,true)
		_audit_touch("warning",15,false)
		assert(not warning_active and not siren.playing)
		tests.append({"id":"D05","pause_freezes_mission_timer_and_siren":true})
		# Unit mission criteria: safe completion only, no score for unsafe run.
		var bad:RefCounted=Service.new(280.0,80.0,"user://test_service_bad.cfg")
		bad.evaluate(280.0,20.0,60.0,100.0)
		assert(bad.state=="failed" and bad.score==0)
		var good:RefCounted=Service.new(280.0,80.0,"user://test_service_good.cfg")
		good.evaluate(280.0,30.0,92.0,90.0)
		assert(good.state=="completed" and good.score>0)
		# Complete the isolated fictional course with the actual motion loop.
		# No injected completion distance; other actors in this fixture are inactive
		# after the courtesy test, so this is not a full dense-traffic playtest.
		var mission_ticks:int=0
		action_state.gas=true
		while not done and mission_ticks<4800:
			_physics_process(1.0/60.0)
			mission_ticks+=1
		assert(done and service.state=="completed" and mission_announced)
		assert(hud.celebration_count>=1 and service.score>0 and dist>=service.target)
		assert(service.best_time>0.0)
		var reopen:RefCounted=Service.new(service.target,service.budget,"user://test_service_v4.cfg")
		assert(reopen.best_time==service.best_time)
		tests.append({"id":"D04","unsafe_mission_rejected":true,"actual_completion":service.state,"score":service.score,"record_fx":hud.celebration_count,"actual_mission_ticks":mission_ticks,"actual_distance_m":dist,"isolated_course":true,"persistent_record":true})
	else:
		assert(not hud.buttons.has("warning") and siren.playing)
		assert(service==null)
		records.update(35.0,100.0,100.0)
		assert(records.best>=35.0)
		tests.append({"id":"D03","citizen_record":true,"no_warning_control":true})
	print("DUAL_MODE_AUDIT_OK ",JSON.stringify(tests))
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.25).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.25).timeout
	get_tree().quit(0)


func _switch_mode_audit()->void:
	await get_tree().create_timer(.2).timeout
	assert(Session.menu_selected)
	if Session.switch_stage==0:
		assert(role=="patwal" and physical_mirrors.size()==2 and not warning_active)
		_action("warning")
		_action("sound")
		assert(warning_active and not Session.sound_enabled and AudioServer.is_bus_mute(0))
		action_state.gas=true
		Session.switch_stage=1
		_action("menu")
	elif Session.switch_stage==1:
		assert(role=="warga" and physical_mirrors.size()==3 and not action_state.gas and not warning_active)
		assert(not Session.sound_enabled and AudioServer.is_bus_mute(0))
		_action("sound")
		assert(Session.sound_enabled and not AudioServer.is_bus_mute(0))
		Session.switch_stage=2
		_action("menu")
	elif Session.switch_stage==2:
		assert(role=="patwal" and physical_mirrors.size()==2)
		assert(service.state=="running" and is_zero_approx(dist) and not warning_active and not courtesy_started and not courtesy_done)
		assert(not action_state.gas and not action_state.brake and Session.sound_enabled)
		# Same-role restart must recreate state without returning to menu.
		_action("warning")
		Session.switch_stage=3
		_action("restart")
	else:
		assert(role=="patwal" and is_zero_approx(dist) and service.state=="running" and not warning_active)
		print("ROLE_SWITCH_AUDIT_OK ",JSON.stringify({"sequence":["patwal","warga","patwal","patwal_restart"],"state_reset":true,"mute_persistence":true,"distinct_mirrors":true,"menu_return":true,"same_role_restart":true}))
		for audio in [record_fx,siren,engine,horn]:audio.stop()
		await get_tree().create_timer(.25).timeout
		for audio in [record_fx,siren,engine,horn]:audio.stream=null
		await get_tree().create_timer(.25).timeout
		get_tree().quit(0)


func _camera_audit()->void:
	await get_tree().create_timer(.25).timeout
	assert(Session.menu_selected and camera_mode==0)
	var start_pos:Vector3=eye.position
	var start_y:float=y
	var start_dist:float=dist
	var start_time:float=elapsed
	var start_speed:float=speed
	var traffic_before:Array=[]
	for a in vehicles:traffic_before.append([a.y,a.speed,a.lane])
	for dimensions in [Vector2(720,1280),Vector2(1280,720)]:
		hud.size=dimensions;hud._layout()
		for mode_i in [1,2,0]:
			_audit_touch("camera",99,true)
			_audit_touch("camera",99,false)
			assert(camera_mode==mode_i and hud.camera_mode==mode_i)
			assert(y==start_y and dist==start_dist and elapsed==start_time and speed==start_speed)
			for i in range(vehicles.size()):
				assert([vehicles[i].y,vehicles[i].speed,vehicles[i].lane]==traffic_before[i])
			for vp in views:
				assert(vp.render_target_update_mode==(SubViewport.UPDATE_ALWAYS if mode_i==0 else SubViewport.UPDATE_DISABLED))
			if role=="warga":assert(exterior.visible==(mode_i!=0) and cockpit.visible==(mode_i==0))
			else:assert(is_instance_valid(rider) and rider.visible==(mode_i!=0))
			if mode_i==0:assert(eye.position.distance_to(start_pos)<.0001)
			else:
				assert(eye.position.z>(3.0 if mode_i==1 else 8.0))
				var viewport_size:Vector2=get_viewport().get_visible_rect().size
				assert(is_equal_approx(eye.fov,68.0 if viewport_size.y>viewport_size.x else 79.0))
			var b:Vector3=hud.buttons.camera
			assert(b.x>=b.z and b.x+b.z<=hud.size.x)
	_action("camera")
	_audit_touch("gas",12,true)
	_audit_advance(.5)
	assert(y>start_y and speed>start_speed and camera_mode==1)
	_audit_touch("gas",12,false)
	_action("camera")
	var before:Vector3=eye.position
	_audit_advance(.25)
	assert(eye.position.is_equal_approx(before) and camera_mode==2)
	_action("camera")
	assert(camera_mode==0 and eye.position.distance_to(start_pos)<.0001)
	print("CAMERA_AUDIT_OK ",role," cockpit/near/far; HUD touch; no state mutation; gas and motion preserved; mirror viewport gating")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.2).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.2).timeout
	get_tree().quit(0)


func _hud_audit()->void:
	await get_tree().create_timer(.15).timeout
	assert(hud.glyphs.size()==25)
	for key in hud.glyphs:assert(hud.glyphs[key] is Texture2D)
	for dimensions in [Vector2(720,1280),Vector2(1280,720)]:
		hud.size=dimensions;hud._layout()
		for key in hud.buttons:
			var b:Vector3=hud.buttons[key]
			assert(b.x>=b.z and b.x+b.z<=hud.size.x and b.y>=b.z and b.y+b.z<=hud.size.y)
			for other in hud.buttons:
				if other==key:continue
				var q:Vector3=hud.buttons[other]
				assert(Vector2(b.x,b.y).distance_to(Vector2(q.x,q.y))>=b.z+q.z-.1)
		_audit_touch("gas",21,true);_audit_touch("left",22,true)
		assert(action_state.gas and action_state.left)
		_audit_touch("left",22,false);_audit_touch("gas",21,false)
		assert(not action_state.gas and not action_state.left)
		_audit_touch("camera",10,true);_audit_touch("camera",10,false)
		assert(camera_mode!=0)
		_action("camera");_action("camera")
	assert(camera_mode==0)
	if role=="patwal":
		assert(speed_display is Label3D and speed_display.visible and hud.speed_instrument)
		_audit_touch("gas",1,true);_audit_advance(.5);_audit_touch("gas",1,false)
		assert(speed_display.text=="%d" % (speed*3.6))
		_action("camera");assert(not speed_display.visible)
		_action("camera");_action("camera");assert(speed_display.visible)
		assert(hud.state.has("ordinary_passed"))
		var baseline=Service.new(100,80,"user://test_stats_ui.cfg")
		baseline.evaluate(100,40,100,100)
		assert(baseline.score==1580)
		var failed=Service.new(100,80,"user://test_stats_ui.cfg")
		failed.evaluate(100,40,78,75)
		assert(failed.state=="failed" and failed.score==0)
		var outside:=ArcadeRace.new(100,60,"user://test_race_probe.cfg")
		var ahead:Array[Dictionary]=[{"race_participant":true,"y":110.0},{"race_participant":true,"y":111.0},{"race_participant":true,"y":112.0},{"pace_npc":true,"y":150.0}]
		outside.evaluate(100,30,100,100,ahead)
		assert(outside.state=="failed" and outside.rank==4 and outside.total==4 and outside.score==0)
	else:assert(not hud.speed_instrument)
	print("HUD_AUDIT_OK ",role," 25 vector icons; both aspect layouts no hit overlaps; touch; speed telemetry; scoring unaffected")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.2).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.2).timeout
	get_tree().quit(0)


func _finalize_level()->void:
	var budget:float=float(role_config.get("mission_time_budget",0.0))
	var passed:=false
	match play_style:
		"service":passed=service.state=="completed"
		"ambulance":passed=patient.state=="completed"
		"arcade":passed=race.state=="completed"
		_:passed=safe_run_distance>=float(role_config.target_distance)
	if play_style=="arcade":stage_medal=race.grade if passed else 0
	elif play_style=="ambulance":stage_medal=patient.medal(safety,condition) if passed else 0
	else:stage_medal=Progress.grade(Session.mode,passed,safety,condition,elapsed,budget)
	stage_result="completed" if stage_medal>0 else "failed"
	for a in [engine,siren,horn]:
		if is_instance_valid(a):a.stop()
	if is_instance_valid(weather_rain):weather_rain.speed_scale=0
	if stage_medal>0:
		stage_saved=Session.progress.complete(Session.mode,Session.selected_level,stage_medal)
		if not mission_announced:
			hud.celebrate(dist)
			hud.celebration_title="LEVEL SELESAI!"
			hud.celebration_value=["","PERUNGGU","PERAK","EMAS"][stage_medal]
			record_fx.play()

func _level_scene_audit()->void:
	await get_tree().create_timer(.15).timeout
	assert(stage_enabled and Session.menu_selected and difficulty==Session.selected_level)
	if OS.get_cmdline_user_args().has("--npc-render-audit"):
		await _npc_render_audit()
		return
	if OS.get_cmdline_user_args().has("--npc-audit"):
		await _npc_audit()
		return
	if OS.get_cmdline_user_args().has("--render-fx-audit"):
		await _render_fx_audit()
		return
	if OS.get_cmdline_user_args().has("--deep-fx-audit"):
		await _deep_fx_audit()
		return
	if OS.get_cmdline_user_args().has("--fx-audit"):
		await _fx_audit()
		return
	if OS.get_cmdline_user_args().has("--destination-audit"):
		await _destination_audit()
		return
	if OS.get_cmdline_user_args().has("--rush-audit"):
		await _rush_audit()
		return
	if OS.get_cmdline_user_args().has("--new-mode-audit"):
		await _new_mode_audit()
		return
	assert(vehicles.size()==int(level_profile.traffic_actors))
	assert(is_instance_valid(weather_rain)==(float(level_profile.wetness)>0))
	assert(stage_sun.light_energy<1 if level_profile.time_of_day=="night" else stage_sun.light_energy>=1)
	for i in range(vehicles.size()):
		for j in range(i+1,vehicles.size()):
			var a:Dictionary=vehicles[i];var b:Dictionary=vehicles[j]
			if a.opp==b.opp and absf(float(a.lane)-float(b.lane))<.1:
				assert(absf(float(a.y)-float(b.y))>=(float(a.length)+float(b.length))*.5+Traffic.MIN_CLEARANCE)
	# Generic seeded NPC spacing, independent of the player's actions.
	var sim:Array[Dictionary]=vehicles.duplicate(true)
	var min_gap:float=INF
	for tick in range(600):
		var snapshot:Dictionary=Traffic.advance(sim,{},1.0/30.0,float(tick)/30.0)
		for actor in sim:
			var next:Dictionary=snapshot[actor.id]
			actor.y=next.y;actor.speed=next.speed;actor.active=next.active
		for i in range(sim.size()):
			for j in range(i+1,sim.size()):
				var a:Dictionary=sim[i];var b:Dictionary=sim[j]
				if a.active and b.active and a.opp==b.opp and absf(float(a.lane)-float(b.lane))<.1:
					min_gap=minf(min_gap,absf(float(a.y)-float(b.y))-(float(a.length)+float(b.length))*.5)
	assert(min_gap>=Traffic.MIN_CLEARANCE-.001)
	print("LEVEL_TRAFFIC_20S_OK ",vehicles.size()," actors min clearance ",min_gap)
	assert(Progress.grade(role,false,100,100,0,100)==0)
	assert(Progress.grade(role,true,79,100,0,100)==0)
	assert(Progress.grade(role,true,100,100,20,100)==3)
	assert(Progress.grade(role,true,90,95,90,100)==2)
	assert(Progress.grade(role,true,82,80,99,100)==1)
	if OS.get_cmdline_user_args().has("--assist-audit"):
		await _assist_audit()
		return
	if OS.get_cmdline_user_args().has("--steer-audit"):
		await _steer_audit()
		return
	if OS.get_cmdline_user_args().has("--livery-audit"):
		await _livery_audit()
		return
	if OS.get_cmdline_user_args().has("--timeout-probe"):
		assert(role=="patwal")
		for a in vehicles:a.active=false
		elapsed=service.budget+.1
		var before:int=Session.progress.unlocked(role)
		_physics_process(.1)
		assert(done and service.state=="failed" and service.score==0 and stage_medal==0 and Session.progress.unlocked(role)==before)
		print("TIMEOUT_PROBE_OK patwal; no medal or unlock")
		for audio in [record_fx,siren,engine,horn]:audio.stop()
		await get_tree().create_timer(.15).timeout
		for audio in [record_fx,siren,engine,horn]:audio.stream=null
		await get_tree().create_timer(.15).timeout
		get_tree().quit(0)
		return
	if OS.get_cmdline_user_args().has("--logic-probe"):
		await _logic_probe()
		return
	if OS.get_cmdline_user_args().has("--full-run"):
		await _full_run_audit()
		return
	# Isolated runtime completion: no claim of dense-traffic device playthrough.
	for a in vehicles:a.active=false
	var target:float=float(role_config.target_distance)
	var before:int=Session.progress.unlocked(role)
	var other:String="patwal" if role=="warga" else "warga"
	var other_before:int=Session.progress.unlocked(other)
	assert(not Session.progress.complete(role,0,3))
	assert(not Session.progress.complete(role,Session.selected_level,0))
	if level_profile.wetness>0:
		_set_pause(true);assert(weather_rain.speed_scale==0)
		_set_pause(false);assert(weather_rain.speed_scale==1)
	if OS.get_cmdline_user_args().has("--fail"):
		safety=78;condition=75
		_physics_process(.1)
		assert(done and stage_result=="failed" and stage_medal==0 and not stage_saved)
		assert(Session.progress.unlocked(role)==before and Session.progress.medal(role,Session.selected_level)==0)
	else:
		y=target-.1;dist=y;speed=2;elapsed=0
		_physics_process(.1)
		assert(done and stage_result=="completed" and stage_medal==3 and stage_saved)
		assert(Session.progress.unlocked(role)==mini(before+1,20))
		assert(Session.progress.complete(role,Session.selected_level,1))
		assert(Session.progress.medal(role,Session.selected_level)==3)
	assert(Session.progress.unlocked(other)==other_before)
	var persisted=Progress.new(Session.progress.path)
	assert(persisted.medal(role,Session.selected_level)==stage_medal and persisted.unlocked(role)==Session.progress.unlocked(role))
	if OS.get_cmdline_user_args().has("--advance-probe"):
		assert(Session.selected_level==1 and done and stage_result=="completed" and hud.buttons.has("next"))
		Session.switch_stage=1
		_audit_touch("next",31,true)
		_audit_touch("next",31,false)
		return
	print("LEVEL_SCENE_AUDIT_OK ",role," level=",difficulty," target=",target," actors=",vehicles.size()," env=",level_profile.weather," unlock=",persisted.unlocked(role)," medal=",stage_medal)
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)


func _full_run_audit()->void:
	# Generic simulator QA: hold course and obey surrounding ordinary traffic.
	# No vehicle-target scoring, convoy maneuvers, or real-world operation.
	var ticks:int=0
	var target:float=float(role_config.target_distance)
	var max_ticks:int=10500
	var peak_active:int=0
	var pauses:int=0
	for tick in range(max_ticks):
		if done:break
		var requested:float=9.0
		if stage_enabled and float(level_profile.wetness)>.7:requested=7.0
		var active:int=0
		for a in vehicles:
			if a.active:active+=1
			if not a.active or a.opp or a.fictional or absf(float(a.lane)-offset)>1.0 or float(a.y)<=y:continue
			var edge:float=float(a.y)-y-(float(a.length)+float(role_config.body_length))*.5
			requested=minf(requested,maxf(0,float(a.speed)+(edge-8.5)*.45))
		peak_active=maxi(peak_active,active)
		action_state.gas=speed<requested-.15
		action_state.brake=speed>requested+.35
		_physics_process(1.0/60.0)
		ticks+=1
		if tick==120:
			var old:float=elapsed
			var old_y:float=y
			var old_distance:float=dist
			_action("pause")
			_physics_process(1.0/60.0)
			assert(elapsed==old and old_y==y and old_distance==dist)
			_action("pause")
			pauses+=1
		if tick%120==0:
			assert(absf(float(hud.state.distance)-dist)<.001)
			assert(absf(float(hud.state.speed)-speed*3.6)<.001)
			assert(player.position.distance_to(route.pos(y,offset))<.001)
			assert(is_finite(dist) and speed>=0)
			for actor in vehicles:
				assert(actor.node.position.distance_to(route.pos(float(actor.y),float(actor.lane),actor.opp))<.001)
				assert(actor.node.visible==bool(actor.active))
	print("FULL_RUN_RESULT ",role," lvl ",difficulty," result ",stage_result," dist ",dist," target ",target," seconds ",elapsed," safety ",safety," condition ",condition," medal ",stage_medal," peakNPC ",peak_active," ticks ",ticks," pause ",pauses)
	var passed:bool=done and stage_result=="completed" and stage_medal>0 and stage_saved
	if passed:
		assert(dist>=target and Session.progress.medal(role,Session.selected_level)==stage_medal)
		assert(stage_medal==Progress.grade(role,true,safety,condition,elapsed,float(role_config.get("mission_time_budget",0.0))))
		if role=="patwal":assert(service.score==roundi(safety*10+condition*5+maxf(0,service.budget-elapsed)*2))
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0 if passed else 1)


func _logic_probe()->void:
	assert(not SafetyRules.closing_risk(0,0,0.2))
	assert(not SafetyRules.closing_risk(5,5,.2))
	assert(SafetyRules.closing_risk(7,2,1))
	assert(SafetyRules.overlaps(0,0,1.6,4.2,.5,1,1.8,4))
	assert(not SafetyRules.overlaps(0,0,1.6,4.2,8,1,1.8,4))
	var invalid=Progress.new("user://missing_v051_parent/invalid.cfg")
	assert(invalid.unlocked(role)==1)
	assert(not invalid.complete(role,1,3))
	assert(invalid.unlocked(role)==1 and invalid.medal(role,1)==0)
	# Job of a failure probe: stop behind stationary ordinary NPC without draining score.
	for a in vehicles:a.active=false
	var car:Dictionary=vehicles[0]
	car.active=true;car.y=(float(car.length)+float(role_config.body_length))*.5+.4
	car.lane=offset;car.speed=0.0;car.cruise=0.0
	speed=0.0;y=0;dist=0;elapsed=0
	var old:float=safety
	for i in range(180):_physics_process(1.0/60.0)
	assert(not done and safety==old and dist==0)
	# Inject overlap on ordinary fictional course; no distance or unlock from contact.
	car.y=.5
	var best_before:int=Session.progress.unlocked(role)
	speed=1.0
	var prev_dist:float=dist
	_physics_process(1.0/60.0)
	assert(done and stage_result=="failed" and condition<100 and speed==0)
	assert(dist==prev_dist and Session.progress.unlocked(role)==best_before and stage_medal==0)
	assert(hud.state.distance==dist and hud.state.speed==0.0)
	print("LOGIC_PROBE_OK ",role," stationary queue, collision rollback, save failure rollback, failed unlock")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)


func _advance_probe_second()->void:
	await get_tree().create_timer(.15).timeout
	assert(Session.selected_level==2 and difficulty==2 and level_profile.id==2)
	assert(Session.progress.medal(role,1)==3 and Session.progress.unlocked(role)==2)
	assert(not done and stage_result=="running" and y==0 and dist==0 and safety==100 and condition==100)
	assert(camera_mode==0 and not action_state.gas and not action_state.brake and not warning_active)
	assert(vehicles.size()==int(level_profile.traffic_actors))
	print("ADVANCE_PROBE_OK ",role," actual result next touch reloaded level 2 and reset state")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)


func _livery_audit()->void:
	var found:int=0
	for a in vehicles:
		if a.model in ["escort","escort_motor"] and a.fictional:
			assert(_has_service_palette(a.node))
			found+=1
	assert(found==4 and event_lights.size()==4)
	if role=="patwal":
		assert(_has_service_palette(cockpit))
		assert(warning_nodes.size()==4 and warning_materials.size()==4)
		_action("warning");assert(warning_active)
		_action("warning");assert(not warning_active)
	else:assert(not _has_service_palette(cockpit))
	assert(views.size()==(2 if role=="patwal" else 3))
	for i in range(views.size()):assert(views[i].world_3d==get_world_3d())
	var old:float=dist
	_action("camera");_action("camera");_action("camera")
	assert(camera_mode==0 and dist==old)
	print("LIVERY_SCENE_OK ",role," four shared white/cobalt/coral fictional service actors; player role palette; cameras same world; gameplay unchanged")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)

func _has_service_palette(root:Node)->bool:
	var cobalt:=false
	var coral:=false
	var white:=false
	for n in root.find_children("*","MeshInstance3D",true,false):
		if n.mesh==null:continue
		for i in range(n.mesh.get_surface_count()):
			var m:Material=n.get_active_material(i)
			if m==null:continue
			var name:String=m.resource_name.to_lower()
			if "cobalt" in name:cobalt=true
			if "coral" in name:coral=true
			if "white" in name and ("pearl" in name or "service" in name):white=true
	return cobalt and coral and white

 
func _steer_audit()->void:
	assert(hud.buttons.has("steer") and not hud.buttons.has("left") and not hud.buttons.has("right"))
	assert(hud.glyphs.has("handlebar") and hud.glyphs.has("steering_wheel"))
	# Independent test steering and throttle on a fictional isolated game test area.
	for a in vehicles:a.active=false
	for dimensions in [Vector2(720,1280),Vector2(1280,720)]:
		hud.size=dimensions;hud._layout()
		var b:Vector3=hud.buttons.steer
		var center:=Vector2(b.x,b.y)
		var t:=InputEventScreenTouch.new()
		t.index=11;t.pressed=true;t.position=center
		hud._input(t)
		assert(hud.steering_id==11 and analog_steer==0)
		_audit_touch("gas",12,true)
		var drag:=InputEventScreenDrag.new()
		drag.index=11;drag.position=center+Vector2(-b.z*.48,0)
		hud._input(drag)
		assert(analog_steer<-.5 and analog_steer>-.8 and action_state.gas)
		var before:float=offset
		var hand:Node3D=steer_wheel.find_child("Gloved palm",true,false) if role=="patwal" else steer_wheel.find_child("Palm",true,false)
		assert(is_instance_valid(hand))
		var hand_before:Vector3=player.to_local(hand.global_position)
		_audit_advance(.25)
		assert(player.to_local(hand.global_position).distance_to(hand_before)>.005)
		assert(offset<before and visual_steer<-.4 and hud.steer_visual==visual_steer)
		if role=="patwal":assert(steer_wheel.rotation.y>0 and steer_wheel.rotation.z>0)
		else:assert(steer_wheel.rotation.z>0)
		# Independent gas and drag updates, reverse direction without lifting the finger.
		drag.position=center+Vector2(b.z*.5,0);hud._input(drag)
		assert(analog_steer>.5 and action_state.gas)
		before=offset;_audit_advance(.3)
		assert(offset>before and visual_steer>.4)
		if role=="patwal":assert(steer_wheel.rotation.y<0 and steer_wheel.rotation.z<0)
		else:assert(steer_wheel.rotation.z<0)
		_audit_touch("gas",12,false);assert(analog_steer>.5 and not action_state.gas)
		t.pressed=false;hud._input(t)
		assert(analog_steer==0 and not action_state.right)
		_audit_advance(.6)
		assert(absf(visual_steer)<.001)
		if role=="patwal":assert(absf(steer_wheel.rotation.y)<.001)
		else:assert(absf(steer_wheel.rotation.z)<.001)
		_release_controls()
	print("STEER_AUDIT_OK ",role," single analog icon; left/right drag; multitouch; 3D rig follows; release neutral; two orientations")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)

 
func _refresh_lane_assist()->void:
	if not is_instance_valid(lane_assist):return
	var enabled:bool=not paused and not done and safety>=80 and condition>=75 and (destination==null or not destination.branch)
	lane_assist.refresh(route,y,offset,speed,float(role_config.body_width),float(role_config.body_length),vehicles,enabled,float(destination_data.junction_station) if destination!=null else float(role_config.target_distance))
	hud.state["side_caution_left"]=lane_assist.left
	hud.state["side_caution_right"]=lane_assist.right
	hud.state["lane_continuity"]=lane_assist.clear_lane
	_refresh_destination_guides()

func _assist_audit()->void:
	if role=="patwal":
		assert(not is_instance_valid(lane_assist))
		print("ASSIST_AUDIT_OK patwal disabled, no assist overlay")
	else:
		assert(is_instance_valid(lane_assist) and lane_assist.markers.size()==6)
		# Synthetic stationary game fixtures only, no prediction of service vehicles.
		var sample:Array[Dictionary]=[{"active":true,"opp":false,"fictional":false,"lane":-3.5,"y":0.0,"width":1.8,"length":4.4}]
		var a:Dictionary=LaneAssist.evaluate(0,0,5,1.675,4.15,sample,true)
		assert(a.left and not a.right and a.clear and a.lane==0)
		sample[0].lane=3.5
		a=LaneAssist.evaluate(0,0,5,1.675,4.15,sample,true)
		assert(a.right and not a.left and a.clear and a.lane==0)
		sample[0].fictional=true
		a=LaneAssist.evaluate(0,0,5,1.675,4.15,sample,true)
		assert(not a.right and not a.left and a.clear)
		sample[0].fictional=false;sample[0].lane=0.0;sample[0].y=14.0
		assert(not LaneAssist.evaluate(0,0,5,1.675,4.15,sample,true).clear)
		assert(not LaneAssist.evaluate(0,1.1,5,1.675,4.15,[],true).clear)
		assert(not LaneAssist.evaluate(0,0,0,1.675,4.15,[],true).clear)
		var active_before:Array=[]
		for vehicle in vehicles:
			active_before.append(vehicle.active)
			vehicle.active=false
		var old_y:float=y
		var old_offset:float=offset
		var old_score:float=safety
		_refresh_lane_assist()
		assert(lane_assist.clear_lane)
		for i in range(6):
			var m:Node3D=lane_assist.markers[i]
			assert(m.visible)
			assert(m.position.distance_to(route.pos(y+LaneAssist.MARKS[i],0)+Vector3(0,.045,0))<.001)
		for i in range(3):
			_action("camera")
			_refresh_lane_assist()
			assert(lane_assist.clear_lane and dist==0 and y==old_y and offset==old_offset and safety==old_score)
		_action("pause")
		assert(not lane_assist.clear_lane and not hud.state.side_caution_left and not hud.state.side_caution_right)
		for m in lane_assist.markers:assert(not m.visible)
		_action("pause")
		assert(lane_assist.clear_lane)
		# Amber caution chevrons sit on an existing adjacent lane, not a vehicle route.
		assert(lane_assist.amber_left.size()==4 and lane_assist.amber_right.size()==4)
		var ordinary:Dictionary=vehicles[0]
		var saved_lane:float=float(ordinary.lane)
		var saved_y:float=float(ordinary.y)
		ordinary.active=true;ordinary.lane=-3.5;ordinary.y=y
		_refresh_lane_assist()
		assert(lane_assist.left and not lane_assist.right)
		for i in range(4):
			var m:Node3D=lane_assist.amber_left[i]
			assert(m.visible and not lane_assist.amber_right[i].visible)
			assert(m.position.distance_to(route.pos(y+LaneAssist.AMBER_MARKS[i],-LaneAssist.ADJACENT_LANE_OFFSET)+Vector3(0,.047,0))<.001)
		_action("pause")
		for marker in lane_assist.amber_left+lane_assist.amber_right:assert(not marker.visible)
		_action("pause")
		assert(lane_assist.amber_left[0].visible)
		var previous_offset:float=offset
		offset=1.1
		_refresh_lane_assist()
		for marker in lane_assist.amber_left+lane_assist.amber_right:assert(not marker.visible)
		offset=previous_offset
		ordinary.lane=3.5
		_refresh_lane_assist()
		for i in range(4):
			assert(not lane_assist.amber_left[i].visible and lane_assist.amber_right[i].visible)
			assert(lane_assist.amber_right[i].position.distance_to(route.pos(y+LaneAssist.AMBER_MARKS[i],LaneAssist.ADJACENT_LANE_OFFSET)+Vector3(0,.047,0))<.001)
		# Outside the existing three-lane arcade carriageway no yellow geometry is generated.
		var old_side_x:float=offset
		offset=3.5
		ordinary.lane=7.0
		_refresh_lane_assist()
		for marker in lane_assist.amber_left+lane_assist.amber_right:assert(not marker.visible)
		offset=old_side_x;ordinary.lane=3.5
		ordinary.fictional=true
		_refresh_lane_assist()
		for marker in lane_assist.amber_left+lane_assist.amber_right:assert(not marker.visible)
		ordinary.fictional=false;ordinary.lane=saved_lane;ordinary.y=saved_y;ordinary.active=false
		_refresh_lane_assist()
		for marker in lane_assist.amber_left+lane_assist.amber_right:assert(not marker.visible)
		# Re-enable unmodified original traffic and ensure cues do not change driving state.
		for i in range(vehicles.size()):vehicles[i].active=active_before[i]
		_refresh_lane_assist()
		assert(y==old_y and offset==old_offset and safety==old_score)
		print("ASSIST_AUDIT_OK warga green current lane, ordinary present-adjacent caution chevrons, adjacent lane center, no group targeting, blocked/off-center disabled, 3 views, pause, score unchanged")
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)


func _new_mode_audit()->void:
	assert(play_style in ["ambulance","arcade"])
	assert(is_instance_valid(lane_assist))
	var key:String=Session.mode
	var before:int=Session.progress.unlocked(key)
	var target:float=float(role_config.target_distance)
	var base_rank:int=0
	if play_style=="ambulance":
		assert(patient!=null and race==null and hud.warning_available)
		assert(ResourceLoader.exists("res://assets/models/ambulance_exterior.glb") and is_instance_valid(exterior))
		assert(patient.state=="running" and patient.stability==100)
		var test:=PatientMission.new(100,60,"user://test_patient_probe.cfg")
		test.evaluate(20,30,100,100);assert(test.stability==50 and test.state=="running")
		test.evaluate(100,60,100,100);assert(test.state=="failed" and test.score==0)
		_action("warning");assert(warning_active);_action("warning");assert(not warning_active)
	else:
		assert(race!=null and patient==null and not hud.warning_available)
		assert(not hud.buttons.has("warning") and not siren.playing)
		var n:int=0
		for a in vehicles:
			assert(not a.fictional and not a.opp)
			if a.get("pace_npc",false):n+=1
		assert(n>=1)
		base_rank=race.rank
		assert((Session.mode=="arcade_rakyat" and base_rank==1) or (Session.mode=="arcade_patwal" and base_rank>1))
		_action("warning");assert(not warning_active and not siren.playing)
		var probe:=ArcadeRace.new(100,60,"user://test_race_probe.cfg")
		var competitors:Array[Dictionary]=[{"race_participant":true,"y":110.0},{"race_participant":true,"y":95.0},{"pace_npc":true,"y":150.0}]
		probe.evaluate(100,30,100,100,competitors)
		assert(probe.state=="completed" and probe.rank==2 and probe.total==3 and probe.grade==2)
		var failed:=ArcadeRace.new(100,60,"user://test_race_probe.cfg")
		failed.evaluate(100,30,78,75,competitors)
		assert(failed.state=="failed" and failed.score==0)
	if OS.get_cmdline_user_args().has("--fail"):
		for a in vehicles:a.active=false
		elapsed=float(role_config.mission_time_budget)+.1
		_physics_process(.1)
		assert(done and stage_result=="failed" and stage_medal==0 and Session.progress.unlocked(key)==before)
		if play_style=="ambulance":assert(patient.stability==0)
		print("NEW_MODE_FAILURE_OK ",key," expiry; no medal or progress")
	elif OS.get_cmdline_user_args().has("--full-new-run"):
		# End-to-end QA input in the fictional world, using ordinary same-lane traffic only.
		var ticks:int=0
		for i in range(10000):
			if done:break
			var requested:float=9.5
			for a in vehicles:
				if not a.active or a.opp or a.fictional or absf(float(a.lane)-offset)>1.0 or float(a.y)<=y:continue
				var edge:float=float(a.y)-y-(float(a.length)+float(role_config.body_length))*.5
				requested=minf(requested,maxf(0,float(a.speed)+(edge-8.5)*.45))
			action_state.gas=speed<requested-.15
			action_state.brake=speed>requested+.35
			_physics_process(1.0/60.0)
			ticks+=1
			if i==90:
				var old:float=elapsed
				_set_pause(true);_physics_process(.1);assert(elapsed==old);_set_pause(false)
			if i%120==0:assert(absf(float(hud.state.distance)-dist)<.001 and player.position.distance_to(route.pos(y,offset))<.001)
		assert(done)
		print("NEW_MODE_FULL_RESULT ",key," lvl ",Session.selected_level," result ",stage_result," dist ",dist," target ",target," seconds ",elapsed," safety ",safety," patient ",patient.stability if patient else -1," rank ",race.rank if race else -1," competitors ",race.total if race else 0," medal ",stage_medal," ticks ",ticks)
	else:
		# Isolated completion fixture verifies actual stage finalization/medal/save.
		for a in vehicles:
			a.active=false
			if a.get("race_participant",false):a.y=target-12
		y=target-.1;dist=y;speed=2;elapsed=0
		_physics_process(.1)
		assert(done and stage_result=="completed" and stage_medal==3 and stage_saved)
		assert(Session.progress.unlocked(key)==mini(before+1,20))
		print("NEW_MODE_FINISH_OK ",key," level ",Session.selected_level," medal ",stage_medal," saved ",stage_saved," initial rank ",base_rank)
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)

func _rush_audit()->void:
	assert(play_style in ["service","ambulance"] and courtesy_flow!=null and hud.warning_available)
	assert(Session.mode in ["ambulans","patwal"] and is_instance_valid(lane_assist))
	# Isolated synthetic NPC fixture: mixture, no cue => no response, blocked movement
	# waits, switching cue off does not re-roll or freeze committed voluntary movement.
	var flow:=CourtesyFlow.new()
	var group:Array[Dictionary]=[
		{"id":0,"y":15.0,"lane":0.0,"length":4.0,"active":true,"opp":false,"fictional":false},
		{"id":1,"y":15.0,"lane":-3.5,"length":4.0,"active":true,"opp":false,"fictional":false},
		{"id":2,"y":40.0,"lane":0.0,"length":4.0,"active":true,"opp":false,"fictional":false}]
	flow.configure(group,1,17)
	group[0].courtesy_willing=true;group[0].courtesy_target=-3.5;group[0].courtesy_delay=.1
	group[1].courtesy_willing=false;group[1].courtesy_delay=.1
	group[2].courtesy_willing=false;group[2].courtesy_delay=.1
	var p:Dictionary={"y":0.0,"lane":0.0,"length":2.0}
	flow.step(group,false,1,p)
	assert(flow.responded==0 and group[0].lane==0)
	flow.step(group,true,.2,p)
	assert(flow.responded==3 and flow.stayed==2 and group[0].courtesy_state=="waiting" and group[0].lane==0)
	group[1].active=false
	flow.step(group,true,.2,p)
	assert(group[0].courtesy_state=="moving" and group[0].lane<0 and group[0].lane>-3.5)
	for i in range(30):flow.step(group,false,.1,p)
	assert(group[0].courtesy_state=="yielded" and flow.yielded==1 and group[2].lane==0)
	flow.step(group,true,5,p)
	assert(flow.responded==3 and flow.stayed==2 and flow.yielded==1)
	var patterns:Dictionary={}
	for seeded in [1,2,3,4,5]:
		var seeded_group:Array[Dictionary]=group.duplicate(true)
		for a in seeded_group:a.active=true
		var random_flow:=CourtesyFlow.new()
		random_flow.configure(seeded_group,difficulty,seeded)
		var options:String=""
		for a in seeded_group:options+=str(a.courtesy_willing)+str(a.courtesy_target)
		patterns[options]=true
	assert(patterns.size()>1)
	# Real scene: toggle via same HUD action, then run with shared safe traffic.
	var key:String=Session.mode
	var target:float=float(role_config.target_distance)
	var budget:float=float(role_config.mission_time_budget)
	var old_unlock:int=Session.progress.unlocked(key)
	if OS.get_cmdline_user_args().has("--fail"):
		elapsed=budget+.1
		_physics_process(.1)
		assert(done and stage_result=="failed" and stage_medal==0 and Session.progress.unlocked(key)==old_unlock)
		print("RUSH_TIMEOUT_OK ",key," lvl ",difficulty," no medal/unlock")
	else:
		_audit_touch("warning",21,true);_audit_touch("warning",21,false)
		assert(warning_active and siren.playing)
		var ticks:int=0
		for i in range(10000):
			if done:break
			var requested:float=9.5
			for a in vehicles:
				if not a.active or a.opp or a.fictional or absf(float(a.lane)-offset)>1.5 or float(a.y)<=y:continue
				var edge:float=float(a.y)-y-(float(a.length)+float(role_config.body_length))*.5
				requested=minf(requested,maxf(0,float(a.speed)+(edge-8.5)*.45))
			action_state.gas=speed<requested-.15
			action_state.brake=speed>requested+.35
			_physics_process(1.0/60.0)
			ticks+=1
			if i==90:
				var old:float=elapsed
				var count:int=courtesy_flow.responded
				_set_pause(true);_physics_process(.1)
				assert(elapsed==old and courtesy_flow.responded==count and not siren.playing)
				_set_pause(false)
				assert(siren.playing)
			if i%120==0:assert(absf(float(hud.state.distance)-dist)<.001 and player.position.distance_to(route.pos(y,offset))<.001)
		print("RUSH_DIAG ",key," L",difficulty," result ",stage_result," t ",elapsed," d ",dist," safety ",safety," condition ",condition," metrics ",courtesy_flow.metrics())
		assert(done and stage_result=="completed" and stage_saved)
		assert(courtesy_flow.yielded>0 and courtesy_flow.stayed>0 and ordinary_passed.size()>0)
		print("RUSH_FULL_OK ",key," L",difficulty," result ",stage_result," d ",dist,"/",target," t ",elapsed,"/",budget," safety ",safety," condition ",condition," medal ",stage_medal," response ",courtesy_flow.metrics()," passed ",ordinary_passed.size()," ticks ",ticks)
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)

func _destination_audit()->void:
	assert(destination!=null and is_instance_valid(destination_facility))
	assert(get_node_or_null("FictionalServiceAccess")!=null and Session.use_destination())
	assert(spawn_station==float(destination_data.junction_station)-float(role_config.main_target_distance))
	assert(player.position.distance_to(route.pos(spawn_station,0))<.001)
	var key:String=Session.mode
	var target:float=float(role_config.target_distance)
	var budget:float=float(role_config.mission_time_budget)
	var junction:float=float(destination_data.junction_station)
	var bay:float=float(destination_data.bay_station)
	var before:int=Session.progress.unlocked(key)
	assert(incident_manager!=null and incident_manager.entries.size()>=1)
	var smooth:=PatientMission.new(100,80,"user://test_smooth_patient.cfg")
	var rough:=PatientMission.new(100,80,"user://test_rough_patient.cfg")
	smooth.comfort_enabled=true;rough.comfort_enabled=true
	for i in range(60):
		smooth.update_comfort(.1,5,5,0,0)
		rough.update_comfort(.1,6,5.3,.8,.5)
	smooth.evaluate(20,20,100,100);rough.evaluate(20,20,100,100)
	assert(rough.comfort<smooth.comfort and rough.stability<smooth.stability and rough.rough_events>0)
	var service_deadline:=Service.new(100,60,"user://test_deadline_probe.cfg")
	service_deadline.evaluate(100,60,100,100);assert(service_deadline.state=="failed")
	var patient_deadline:=PatientMission.new(100,60,"user://test_deadline_patient.cfg")
	patient_deadline.evaluate(100,60,100,100);assert(patient_deadline.state=="failed")
	# Geometry/arrival semantics: crossing the fork is continuous in world space.
	var test:=DestinationRoute.new(destination_data,key,target)
	var rebased:float=test.resolve_fork(junction-.001,junction,-3.5)
	assert(test.branch and absf(rebased-(-3.5-float(destination_data.branch_entry_offset)))<.001)
	assert(absf(test.center(junction)-route.center(junction)-float(destination_data.branch_entry_offset))<.01)
	assert(absf(test.center(bay)-test.center(junction))>28 and absf(test.heading(junction+26))>.08)
	assert(test.evaluate_distance(target+10)<target)
	test.update(bay,0,5,1);assert(not test.arrived)
	test.update(bay,2.1,0,1);assert(not test.arrived)
	test.update(bay,0,0,.6);assert(test.arrived and test.evaluate_distance(1)==target)
	if OS.get_cmdline_user_args().has("--collision"):
		for a in vehicles:a.active=false
		var hazard:Dictionary=vehicles[0]
		hazard.active=true;hazard.y=y+(float(hazard.length)+float(role_config.body_length))*.5-.15
		hazard.lane=offset;hazard.speed=0;hazard.cruise=0;hazard.fictional=false
		var old_pos:float=y;var old_dist:float=dist
		speed=4;action_state.gas=true;_physics_process(.1)
		assert(done and stage_result=="failed" and stage_medal==0 and not stage_saved and Session.progress.unlocked(key)==before)
		assert(is_equal_approx(y,old_pos) and is_equal_approx(dist,old_dist) and speed==0 and condition<100)
		print("DEST_COLLISION_OK ",key," rollback and no unlock")
	elif OS.get_cmdline_user_args().has("--wrong-route"):
		for a in vehicles:a.active=false
		y=junction-.05;offset=0;dist=target;speed=6
		for i in range(2000):
			if done:break
			_physics_process(.03)
		assert(done and stage_result=="failed" and destination.missed and not destination.arrived and stage_medal==0 and Session.progress.unlocked(key)==before)
		print("DEST_WRONG_ROUTE_OK ",key," ",destination.failure," target distance alone not completion")
	elif OS.get_cmdline_user_args().has("--overshoot"):
		for a in vehicles:a.active=false
		destination.branch=true;destination.decision_made=true
		y=bay-.1;offset=0;dist=target;speed=10
		for i in range(2000):
			if done:break
			action_state.gas=true;_physics_process(.03)
		assert(done and stage_result=="failed" and destination.missed and not destination.arrived and stage_medal==0 and Session.progress.unlocked(key)==before)
		print("DEST_OVERSHOOT_OK ",key," ",destination.failure)
	elif OS.get_cmdline_user_args().has("--fail"):
		for a in vehicles:a.active=false
		elapsed=budget+.1
		_physics_process(.1)
		assert(done and stage_result=="failed" and not destination.arrived and stage_medal==0 and Session.progress.unlocked(key)==before)
		print("DEST_TIMEOUT_OK ",key)
	else:
		# Actual full level from spawn; scripted QA follows ordinary traffic and the fictional
		# signed branch. No live navigation, harassment, lane blocking, or vehicle targeting.
		_audit_touch("warning",21,true);_audit_touch("warning",21,false)
		_action("sign_l")
		var ticks:int=0
		var branch_seen:=false
		var pause_checked:=false
		var initial_lateral:float=offset
		var npc_overlap_samples:int=0
		var first_overlap:String=""
		for i in range(14000):
			if done:break
			var requested:float=9.5
			var lane_change_clear:=false
			if destination.branch:
				requested=minf(9.0 if y<destination_data.osm_branch_end else 5.0,maxf(0.0,(bay-1.0-y)*.8))
				analog_steer=clampf(-offset*1.2,-1,1)
			else:
				# Begin the game-level lane alignment only when its synthetic space is clear.
				var desired_lane:float=-3.5
				if incident_manager!=null:
					for event in incident_manager.entries:
						if absf(float(event.lane)-desired_lane)<.1 and float(event.station)>y-10 and float(event.station)<y+65:
							desired_lane=0.0
					for event in incident_manager.entries:
						if absf(float(event.lane)-desired_lane)<.1 and float(event.station)>y-10 and float(event.station)<y+65:
							desired_lane=3.5
				var current_lane:float=roundf(offset/3.5)*3.5
				desired_lane=clampf(desired_lane,current_lane-3.5,current_lane+3.5)
				var clear:=true
				for a in vehicles:
					if not a.active or a.opp:continue
					var lane_lo:float=float(a.lane);var lane_hi:float=lane_lo
					if a.get("courtesy_state","")=="moving":
						lane_lo=minf(lane_lo,float(a.courtesy_target));lane_hi=maxf(lane_hi,float(a.courtesy_target))
					# A vehicle already in the current lane ahead is handled by following/braking;
					# it must not permanently lock the test controller out of an empty adjacent lane.
					if lane_hi>=desired_lane-2.2 and lane_lo<=desired_lane+2.2 and absf(float(a.y)-y)<12:clear=false
				lane_change_clear=clear and absf(desired_lane-offset)>.8
				if lane_change_clear:requested=minf(requested,5.5)
				if not is_equal_approx(desired_lane,offset):
					if desired_lane<offset and not sign_l:_action("sign_l")
					elif desired_lane>offset and not sign_r:_action("sign_r")
				analog_steer=clampf((desired_lane-offset)*1.1,-1,1) if clear else 0.0
			var px:float=_player_traffic_lane()
			for a in vehicles:
				if not a.active or a.opp or a.fictional or float(a.y)<=y:continue
				var margin:float=(float(a.width)+float(role_config.body_width))*.5+.4
				var low:float=float(a.lane);var high:float=low
				if a.get("courtesy_state","")=="moving":
					low=minf(low,float(a.courtesy_target));high=maxf(high,float(a.courtesy_target))
				if px<low-margin or px>high+margin:continue
				var edge:float=float(a.y)-y-(float(a.length)+float(role_config.body_length))*.5
				requested=minf(requested,maxf(0,float(a.speed)+(edge-8.0)*.45))
				if lane_change_clear and edge>6.5 and requested<1.8:requested=1.8
			action_state.gas=speed<requested-.15
			action_state.brake=speed>requested+.25
			_physics_process(1.0/60.0)
			ticks+=1
			if destination.branch:branch_seen=true
			if i==90:
				var old:float=elapsed
				_set_pause(true);_physics_process(.1)
				assert(elapsed==old and not siren.playing)
				_set_pause(false);pause_checked=true
				# Pause resets steering/controls; retain signal state.
				if not sign_l:_action("sign_l")
			if i%120==0:
				assert(absf(float(hud.state.distance)-dist)<.001)
				assert(player.position.distance_to(_player_position())<.001)
				if OS.get_cmdline_user_args().has("--matrix-audit"):
					for ai in range(vehicles.size()):
						var a:Dictionary=vehicles[ai]
						if not a.active:continue
						assert(a.node.position.distance_to(route.pos(float(a.y),float(a.lane),a.opp))<.001)
						for bi in range(ai+1,vehicles.size()):
							var b:Dictionary=vehicles[bi]
							if not b.active:continue
							if SafetyRules.overlaps(a.node.position.x,float(a.y),float(a.width),float(a.length),b.node.position.x,float(b.y),float(b.width),float(b.length)):
								npc_overlap_samples+=1
								if first_overlap.is_empty():first_overlap="%d/%d @ %.1fs" % [a.id,b.id,elapsed]
		print("DEST_RUN ",key," L",difficulty," result ",stage_result," station ",y," lateral ",offset," speed ",speed," traveled ",dist," target ",target," t ",elapsed,"/",budget," safety ",safety," condition ",condition," branch ",branch_seen," arrived ",destination.arrived," failed ",destination.failure," responses ",courtesy_flow.metrics()," passed ",ordinary_passed.size()," medal ",stage_medal," ticks ",ticks," best_time ",patient.best_time if patient else service.best_time," traffic ",vehicles.size())
		if OS.get_cmdline_user_args().has("--matrix-audit"):
			print("MATRIX_PLAN ",incident_manager.entries)
			print("MATRIX_INVARIANTS incidents=",incident_manager.entries.size() if incident_manager else 0," comfort=",patient.comfort if patient else -1," npc_overlap_samples=",npc_overlap_samples," first=",first_overlap," pause=",pause_checked," saved=",stage_saved," unlock=",Session.progress.unlocked(key)," last_contact=",last_contact)
			var valid:bool=done and stage_result=="completed" and stage_saved and branch_seen and destination.arrived and pause_checked and speed<.65 and npc_overlap_samples==0
			if not valid:
				fx.stop_all_audio()
				for audio in [record_fx,siren,engine,horn]:audio.stop()
				await get_tree().create_timer(.15).timeout
				fx.release_audio_streams()
				for audio in [record_fx,siren,engine,horn]:audio.stream=null
				await get_tree().create_timer(.15).timeout
				get_tree().quit(1);return
		assert(done and stage_result=="completed" and stage_saved and branch_seen and destination.arrived and pause_checked and speed<.65)
		assert(destination_facility.position.distance_to(Vector3(float(destination_data.facility_origin[0]),0,float(destination_data.facility_origin[1])))<.001)
		assert(absf(player.position.x-destination.center(bay))<float(destination_data.bay_half_width)+.01)
		assert(absf(y-bay)<=float(destination_data.bay_half_length) and absf(initial_lateral-offset)<3)
		print("DESTINATION_FULL_OK ",key," L",difficulty," facility ",destination.name," arrived parked")
	fx.stop_all_audio()
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	fx.release_audio_streams()
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)


func _fx_audit()->void:
	assert(is_instance_valid(fx) and destination!=null)
	assert(fx.traffic_pool.size()==4)
	fx.update_fx(1.0/60.0,speed,speed,0,false,false,0,false,0,0,vehicles)
	fx.update_fx(1.0/60.0,speed,speed,0,false,false,0,false,0,0,vehicles)
	var audible:int=0
	for src in fx.traffic_pool:
		if src.playing:
			audible+=1
			assert(src.doppler_tracking==AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP)
	assert(audible>0 and audible<=3)
	assert(fx.lamp_entries.size()>2 and fx.light_pool.size()==12)
	fx.apply_quality(0)
	assert(fx.quality_tier==0 and fx.tire_smoke.amount==10)
	fx.update_fx(1.0/60.0,speed,speed,0,false,false,0,false,0,0,vehicles)
	var low_voices:int=0
	for src in fx.traffic_pool:
		if src.playing:low_voices+=1
	assert(low_voices<=2)
	fx.apply_quality(2)
	assert(fx.tire_smoke.amount==30)
	for i in range(10):fx.sample_fps(15.0)
	assert(fx.quality_tier==0)
	for i in range(30):fx.sample_fps(60.0)
	assert(fx.quality_tier==2)
	fx.apply_quality(1)
	var wet_model:Dictionary=Drive.effect_telemetry(20.11,20.0,1.0/60,1,false,true,.8,"concrete",0)
	var dry_model:Dictionary=Drive.effect_telemetry(20.11,20.0,1.0/60,1,false,true,0,"asphalt",0)
	assert(wet_model.grip<dry_model.grip and wet_model.slip>=dry_model.slip)
	var light_impact:Dictionary=Drive.impact_event(4,350,1250,"plastic",1.0/60)
	var heavy_impact:Dictionary=Drive.impact_event(16,350,3600,"metal",1.0/60)
	assert(heavy_impact.force_n>light_impact.force_n and heavy_impact.severity>light_impact.severity)
	assert(fx.screen.size.x>0 and fx.screen.size.y>0)
	var original_fov:float=fx.base_fov
	var initial_score_distance:float=dist
	var speed_before:float=speed
	var reduction:bool=OS.get_cmdline_user_args().has("--reduced-motion")
	# Actual scene controls, clear road for deterministic effect assertions.
	for a in vehicles:a.active=false
	action_state.gas=true
	for k in range(120):_physics_process(1.0/60.0)
	assert(speed>speed_before and dist>initial_score_distance)
	assert(float(fx.last_effects.rpm)>900)
	assert(fx.last_effects.fov>=original_fov)
	assert(float(fx.last_effects.blur)>0.0 if not reduction else is_zero_approx(float(fx.last_effects.blur)))
	action_state.gas=false
	# Actual side close-pass in the game scene; no collision/no score award.
	var close:Dictionary=vehicles[0]
	close.active=true;close.opp=false;close.y=y
	close.lane=_player_traffic_lane()+(float(close.width)+float(role_config.body_width))*.5+.14
	close.speed=1.0;close.cruise=1.0
	var before_condition:float=condition
	_physics_process(1.0/60.0)
	assert(fx.last_effects.near_miss and condition==before_condition)
	close.active=false
	action_state.brake=true
	# Simulate presentation events through the controller's public input.
	for i in range(25):fx.update_fx(1.0/60.0,20.0,20.11,1.0,false,true,0.0,true,0.0,.85,vehicles)
	assert(fx.slip>.24 and fx.risk_strength>.5 and fx.tension>.5)
	assert(fx.smoke_active and fx.next_mark>0 and fx.squeal.playing and fx.wind.playing)
	assert(fx.shift_fx.stream!=null and fx.gear==5)
	assert(float(fx.last_effects.blur)<.03)
	# Presentation-only events cannot award a score or change game coordinates.
	var d:float=dist
	var old_condition:float=condition
	var old_safety:float=safety
	fx.update_fx(1.0/60.0,0.0,18.0,0,false,true,0,false,18,.9,vehicles)
	assert(fx.effects_count==1 and fx.impact_strength>.9 and fx.impact_fx.playing and fx.burst.emitting)
	assert(dist==d and condition==old_condition and safety==old_safety)
	var material_telemetry:Dictionary=Drive.effect_telemetry(18,0,1.0/60,0,false,true,.6,"concrete",.4)
	material_telemetry.collision=heavy_impact
	material_telemetry.near_miss=true
	material_telemetry.traffic_distance=.2
	fx.update_fx(1.0/60.0,0,18,0,false,true,.6,true,16,.8,vehicles,material_telemetry)
	assert(fx.last_effects.material=="metal" and fx.last_effects.impact_force_n>0 and fx.last_effects.road_surface=="concrete" and fx.last_effects.road_hit>0)
	assert(fx.last_effects.near_miss and fx.last_effects.traffic_distance==.2 and fx.impact_bank.metal.has(fx.impact_fx.stream))
	assert(not fx.smoke_active)
	var prior_intensity:float=fx.intensity
	_action("help")
	assert(hud.help_open and paused and hud.fx_available)
	hud._press(101,Vector2(hud.size.x*.5,hud.size.y*.77))
	assert(hud.help_open and paused)
	hud._press(102,Vector2(hud.size.x*.5,hud.size.y*.92))
	assert(not hud.help_open and not paused)
	assert(fx.intensity!=prior_intensity and hud.fx_intensity==fx.intensity)
	_action("fx_intensity");_action("fx_intensity")
	assert(is_equal_approx(fx.intensity,prior_intensity))
	var prior_quality:int=fx.quality_mode
	_action("fx_quality")
	assert(fx.quality_mode!=prior_quality and hud.fx_quality==fx.quality_mode and fx.quality_tier==0)
	_action("fx_quality");_action("fx_quality");_action("fx_quality")
	assert(fx.quality_mode==prior_quality)
	_action("motion_fx")
	assert(fx.reduced_motion!=reduction and hud.reduced_motion==fx.reduced_motion)
	_action("motion_fx")
	assert(fx.reduced_motion==reduction)
	_action("warning")
	assert(warning_active and siren.playing)
	fx.set_warning(true)
	assert(fx.warning_halos.size()==2 and fx.warning_halos[0].visible)
	_set_pause(true)
	assert(not fx.wind.playing and not fx.squeal.playing and not fx.tire_smoke.emitting and not fx.screen.visible)
	assert(eye.position.is_equal_approx(fx.base_position) and is_equal_approx(eye.fov,fx.base_fov))
	_set_pause(false)
	_action("camera")
	assert(camera_mode==1 and eye.position.is_equal_approx(fx.base_position))
	_action("camera")
	assert(camera_mode==2)
	_action("camera")
	assert(camera_mode==0)
	# Actual collision event uses accepted damage and relative motion, not arbitrary timer.
	speed=15.0
	var a:Dictionary=vehicles[0]
	a.active=true
	a.opp=false
	a.y=y+.12
	a.lane=_player_traffic_lane()
	a.speed=0.0
	a.cruise=0.0
	cooldown=0.0
	action_state.brake=false
	var prev_count:int=fx.effects_count
	_physics_process(1.0/60.0)
	assert(condition<old_condition and fx.effects_count==prev_count+1 and speed==0.0 and float(fx.last_effects.impact_force_n)>0.0 and str(fx.last_effects.material)!="none")
	print("RUSH_FX_AUDIT_OK ",Session.mode," reduced_motion=",reduction," RPM/FOV/blur/slip/grip/marks/risk/material/impulse/road/pulse/Doppler/pause/cameras/halo/quality/intensity")
	fx.finish()
	fx.stop_all_audio()
	for audio in [siren,engine,horn,record_fx]:audio.stop()
	await get_tree().create_timer(.15).timeout
	fx.release_audio_streams()
	for audio in [siren,engine,horn,record_fx]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)

func _deep_fx_audit()->void:
	var results:Dictionary={}
	# Reproduce actual input paths, not only pure helper calls.
	_action("help")
	_action("pause")
	_physics_process(1.0/60.0)
	results["help_modal_stays_paused"]=paused and hud.help_open
	hud.help_open=false
	_set_pause(true)
	_action("horn")
	results["paused_horn_silent"]=not horn.playing
	horn.stop()
	_set_pause(false)
	done=true
	_action("warning")
	results["finished_siren_off"]=not siren.playing and not warning_active
	_action("horn")
	results["finished_horn_silent"]=not horn.playing
	horn.stop();siren.stop();warning_active=false;done=false
	var brake_only:=Drive.effect_telemetry(17.1,17.0,1.0/60.0,.5,false,true,.0,"asphalt",0)
	var both:=Drive.effect_telemetry(17.1,17.0,1.0/60.0,.5,true,true,.0,"asphalt",0)
	results["brake_priority_telemetry"]=is_equal_approx(float(brake_only.slip),float(both.slip))
	var before:Vector2i=views[0].size
	_action("fx_quality") # auto -> low
	results["mirror_quality_reduces_budget"]=views[0].size.x<before.x
	# At a complete stop a lingering filtered-slip value must not keep the squeal audible.
	fx.slip=.95
	fx.update_fx(1.0/60.0,0,12,0,false,true,0,false,0,0,vehicles)
	results["stationary_squeal_off"]=not fx.squeal.playing
	# Multiple touches: simultaneous gas and brake, cancel one pointer, keep the other.
	_audit_touch("gas",11,true);_audit_touch("brake",12,true)
	var simultaneous:bool=action_state.gas and action_state.brake
	_audit_touch("brake",12,false)
	results["multitouch_release_independent"]=simultaneous and action_state.gas and not action_state.brake
	_audit_touch("gas",11,false)
	# Focus loss must pause the mission rather than consume the deadline in background.
	_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	results["focus_loss_pauses"]=paused
	var passed:int=0
	for key in results:
		print("DEEP_CHECK ",key,"=",results[key])
		if results[key]:passed+=1
	print("DEEP_FX_RESULT ",Session.mode," passed=",passed," total=",results.size())
	fx.stop_all_audio()
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	fx.release_audio_streams()
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0 if OS.get_cmdline_user_args().has("--deep-fx-baseline") or passed==results.size() else 1)

func _save_render_audit(label:String)->void:
	# Actual Godot renderer frame; called only by explicit QA command.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image:Image=get_viewport().get_texture().get_image()
	assert(image!=null and not image.is_empty())
	var path:String="user://render_"+Session.mode+"_"+label+".png"
	assert(image.save_png(path)==OK)
	print("RENDER_FRAME ",label," ",image.get_size()," path=",path)

func _render_fx_audit()->void:
	assert(DisplayServer.get_name()!="headless" and is_instance_valid(fx))
	_set_pause(false)
	fx.quality_mode=1
	fx.apply_quality(0)
	_update_mirror_budget(true)
	get_window().size=Vector2i(480,854)
	await get_tree().process_frame
	_fit()
	var capture:=AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,capture)
	capture.set_recording_active(true)
	_action("warning")
	# Scene QA accelerates only while unobstructed, then exercises FX under controlled input.
	for a in vehicles:
		if a.active and absf(float(a.y)-y)<12 and absf(float(a.lane)-offset)<1.4:a.active=false
	_audit_touch("gas",41,true)
	for i in range(70):_physics_process(1.0/60.0)
	_audit_touch("gas",41,false)
	if done:push_warning("Rendering probe interrupted by scene outcome")
	_update_mirror_budget(true)
	await _save_render_audit("portrait")
	# Verify camera change and screen effect survive different aspect ratios.
	get_window().size=Vector2i(854,480)
	await get_tree().process_frame
	_fit()
	_action("camera")
	_update_mirror_budget(true)
	for i in range(25):_physics_process(1.0/60.0)
	await _save_render_audit("landscape_rear")
	# Real post-processing and particles at controlled shared event, not live driving.
	fx.apply_quality(1)
	var t:=Drive.effect_telemetry(18.11,18.0,1.0/60.0,.8,false,true,0,"asphalt",0)
	var impact:=Drive.impact_event(10,350.0 if role=="patwal" else 1750.0,1250,"metal",1.0/60.0)
	impact["position"]=player.to_global(Vector3(.5,.45,1.2))
	t["collision"]=impact;t["near_miss"]=true;t["traffic_distance"]=.2
	fx.update_fx(1.0/60.0,18.0,18.11,.8,false,true,0,true,10,.8,vehicles,t)
	await _save_render_audit("impact_shader")
	# Let the bus mixer yield real samples; software dummy backend, not device playback.
	await get_tree().create_timer(.22).timeout
	capture.set_recording_active(false)
	var recording:AudioStreamWAV=capture.get_recording()
	if recording!=null and recording.get_length()>0:
		var result:=recording.save_to_wav("user://render_"+Session.mode+"_mix.wav")
		print("MIX_CAPTURE seconds=",recording.get_length()," status=",result)
	else:print("MIX_CAPTURE unavailable on selected audio backend")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	fx.stop_all_audio()
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.15).timeout
	fx.release_audio_streams()
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.15).timeout
	print("RENDER_FX_AUDIT_OK ",Session.mode," method=",RenderingServer.get_current_rendering_method())
	get_tree().quit(0)

func _npc_audit()->void:
	# Actual scene and systems, separate from player mission statistics.
	assert(is_instance_valid(crowd))
	var dt:float=1.0/30
	var expected:int=6+6*int(difficulty>=8)+6*int(difficulty>=15)
	assert(crowd.people.size()==expected)
	var origin:Vector3=crowd.center
	var initial:Array=[]
	var delays:Dictionary={}
	var moved:Dictionary={}
	var previous:Array=[]
	for p in crowd.people:
		initial.append(p.p);previous.append(p.p);delays[p.delay]=true
	assert(delays.size()==expected)
	var max_step:float=0.0
	var max_foot_error:float=0.0
	# Quiet, then local siren, horn, wetness and brake/approach events.
	for i in range(3600):
		var t:float=i*dt
		var sample:Dictionary={"position":origin+Vector3(0,0,44),"velocity":Vector3.ZERO,"siren":false,"horn":false,"braking":0.0}
		if t>15 and t<25:
			sample.position=origin+Vector3(0,0,16);sample.siren=true
		elif t>40 and t<43:
			sample.position=origin+Vector3(0,0,13);sample.horn=true
		elif t>55 and t<58:
			sample.position=origin+Vector3(0,0,12-(t-55)*3);sample.velocity=Vector3(0,0,-3);sample.braking=4.0
		crowd.tick(dt,sample,.7 if t>70 else 0.0,0 if t<40 else (1 if t<80 else 2),true)
		for p in crowd.people:
			var id:int=p.id
			assert(crowd._safe_area(p.p))
			assert(Vector2(p.v).length()<2.0)
			var delta:float=Vector2(p.p).distance_to(previous[id])
			max_step=maxf(max_step,delta)
			if Vector2(p.p).distance_to(initial[id])>.4:moved[id]=true
			max_foot_error=maxf(max_foot_error,float(p.node.planted_error))
			previous[id]=p.p
	for p in crowd.people:
		print("NPC_STATE ",p.id," ",p.p," v=",p.v," goal=",p.goal," state=",p.state," cross=",p.cross_stage," side=",p.side," stuck=",p.stuck)
	var lastclock:float=crowd.clock
	crowd.set_paused(true)
	crowd.tick(dt,{"position":origin},0,2,true)
	assert(crowd.clock==lastclock)
	crowd.set_paused(false)
	var max_reach:float=0
	for p in crowd.people:max_reach=maxf(max_reach,p.node.max_leg_reach)
	print("NPC_LEG_REACH_RATIO ",max_reach)
	assert(max_reach<=1.01 and float(crowd.counts.max_accel)<5.0)
	var target:Dictionary=crowd.people[0]
	var point:Vector3=crowd._world(target.p)
	var facing:=Vector3(-sin(float(target.heading)),0,-cos(float(target.heading)))
	assert(crowd._perceive(target,{"position":point+facing*4.0,"velocity":-facing*4.0},0)=="near_miss")
	assert(not crowd._cross_clear({"position":origin+Vector3(0,0,crowd.CROSS_Z+2),"velocity":Vector3.ZERO},target))
	assert(crowd._cross_clear({"position":origin+Vector3(0,0,80),"velocity":Vector3.ZERO},target))
	var hit:Dictionary=crowd.collision(point+Vector3(0,0,3),point,4,1.8,3)
	assert(not hit.is_empty())
	crowd.report_contact(int(hit.id),3,{"position":point},0)
	assert(crowd.people[int(hit.id)].memory=="contact")
	print("NPC_METRICS mode=",Session.mode," L",difficulty," count=",expected," moved=",moved.size()," max_step=",max_step," plant_error=",max_foot_error," stats=",crowd.counts)
	assert(moved.size()==expected and crowd.counts.steps>0 and crowd.counts.reactions>0 and crowd.counts.max_penetration<.001 and max_step<.07 and max_foot_error<.001)
	assert(crowd.counts.crossings>0 and crowd.counts.contacts==1)
	assert(crowd.counts.recoveries==0)
	var unique_times:Dictionary={}
	for t in crowd.counts.reaction_times:unique_times[t]=true
	assert(unique_times.size()>4 and crowd.counts.reaction_types.has("siren") and crowd.counts.reaction_types.has("rain"))
	# Actual gameplay collision path: inject a synthetic crossing occupant in a QA-only scene.
	for a in vehicles:a.active=false
	var cross:Dictionary=crowd.people[-1]
	cross.p=Vector2(0,crowd.CROSS_Z);cross.goal=cross.p;cross.v=Vector2.ZERO
	cross.cross_stage=2;cross.pause_until=crowd.clock+2;cross.node.initialized=false
	destination.branch=true;destination.decision_made=true
	y=destination.bay-crowd.CROSS_Z-1.0;offset=-destination.center(y)+crowd.center.x
	speed=3.5;cooldown=0.0
	var old_dist:float=dist;var old_y:float=y
	_physics_process(1.0/30.0)
	assert(last_contact.get("model","")=="pedestrian" and done and stage_result=="failed" and speed==0 and dist==old_dist and y==old_y)
	print("NPC_GAMEPLAY_CONTACT_OK safety=",safety," condition=",condition," near_miss_perception and crossing_clearance verified")
	print("NPC_COST active_ticks=",crowd.active_ticks," mean_us=",float(crowd.tick_us_sum)/maxi(1,crowd.active_ticks)," peak_us=",crowd.max_tick_us)
	crowd.set_paused(true)
	fx.stop_all_audio()
	for audio in [record_fx,siren,engine,horn]:audio.stop()
	await get_tree().create_timer(.2).timeout
	crowd.release_audio()
	fx.release_audio_streams()
	for audio in [record_fx,siren,engine,horn]:audio.stream=null
	await get_tree().create_timer(.2).timeout
	print("NPC_AUDIT_OK")
	get_tree().quit(0)

func _npc_render_audit()->void:
	assert(DisplayServer.get_name()!="headless")
	get_window().size=Vector2i(1080,600)
	await get_tree().process_frame
	camera_mode=2;_fit()
	destination.branch=true;destination.decision_made=true
	y=destination.bay-10.0;offset=0;speed=0;_pose()
	fx.quality_mode=1;fx.apply_quality(0);_update_mirror_budget(true)
	var origin:Vector3=crowd.center
	# Warm the finite scene; no actual user record or unlock is modified.
	for i in range(210):
		crowd.tick(1.0/30,{"position":origin+Vector3(0,0,40),"velocity":Vector3.ZERO},0,2,true)
	await _save_render_audit("NPC_rear")
	# Inspection camera, explicitly not a gameplay screenshot.
	var inspector:=Camera3D.new();add_child(inspector)
	inspector.position=origin+Vector3(7,2.6,6.2)
	inspector.look_at(origin+Vector3(1.7,1.0,0.0),Vector3.UP)
	inspector.fov=63;inspector.current=true
	hud.hide()
	var before:Dictionary=crowd.counts.duplicate(true)
	for i in range(60):
		crowd.tick(1.0/30,{"position":origin+Vector3(0,0,11.8),"siren":true,"velocity":Vector3.ZERO},0,2,true)
		if i%15==0:await get_tree().process_frame
	await _save_render_audit("NPC_inspection")
	# Actual audio mixer and near-foot fall events during 1.6 wall seconds.
	var capture:=AudioEffectRecord.new();AudioServer.add_bus_effect(0,capture);capture.set_recording_active(true)
	fx.stop_all_audio();engine.stop();siren.stop()
	for i in range(48):
		crowd.tick(1.0/30,{"position":origin+Vector3(3.8,0,0),"velocity":Vector3.ZERO},0,2,true)
		await get_tree().create_timer(.025).timeout
	capture.set_recording_active(false)
	var recording:AudioStreamWAV=capture.get_recording()
	if recording!=null:
		recording.save_to_wav("user://npc_mixer.wav")
	print("NPC_RENDER_AUDIO events=",crowd.counts.audio_played," steps=",crowd.counts.steps," baseline=",before.audio_played)
	crowd.set_paused(true);crowd.release_audio();fx.release_audio_streams()
	for audio in [record_fx,siren,engine,horn]:audio.stop();audio.stream=null
	await get_tree().create_timer(.15).timeout
	get_tree().quit(0)
