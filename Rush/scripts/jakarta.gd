extends RefCounted

# Scenery uses the same local metre grid as the OSM corridor. No collision bodies.
var anchors:Array[Vector3]=[]
var lights:Array[OmniLight3D]=[]
var last_position:=Vector3.INF
var power:=0.0

func setup(host:Node3D, phase:String, wetness:float)->void:
	var world:Node3D=preload("res://assets/models/jakarta.glb").instantiate()
	world.name="JakartaScenery"
	host.add_child(world)
	var night:=phase=="night"
	var dusk:=phase=="dusk"
	power=3.4 if night else (1.5 if dusk else 0.0)
	var variants:Dictionary={}
	for mesh in world.find_children("*","MeshInstance3D",true,false):
		var part:=String(mesh.name)
		if part.begins_with("Boulevard") or part.begins_with("Median"):
			mesh.visibility_range_end=235.0
			mesh.visibility_range_end_margin=14.0
		elif part.begins_with("Skyline"):
			mesh.visibility_range_end=500.0
			mesh.visibility_range_end_margin=18.0
		if part.ends_with("Lantern"):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if power>0:_collect_lamps(mesh)
		if part.ends_with("Office glass") or part.ends_with("Lantern"):
			var glass:=part.ends_with("Office glass")
			if not variants.has(glass):
				var finish:StandardMaterial3D=mesh.get_active_material(0).duplicate()
				finish.emission_enabled=power>0
				finish.emission_energy_multiplier=(1.28 if night else .54) if glass else power
				if glass:finish.roughness=lerpf(.29,.17,clampf(wetness,0.0,1.0))
				variants[glass]=finish
			mesh.material_override=variants[glass]
	for i in range(4 if power>0 else 0):
		var light:=OmniLight3D.new()
		light.light_color=Color(1,.8,.57)
		light.omni_range=17.0
		light.shadow_enabled=false
		light.hide()
		host.add_child(light)
		lights.append(light)

func _collect_lamps(mesh:MeshInstance3D)->void:
	# Only the small lantern meshes are read, once at load. Bin each physical
	# luminaire separately from its opposite-side partner at the same station.
	var buckets:Dictionary={}
	var vertices:PackedVector3Array=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in vertices:
		var p:Vector3=mesh.transform*point
		var key:=Vector2i(roundi(-p.z),int(p.x>0.0))
		if not buckets.has(key):buckets[key]=AABB(p,Vector3.ZERO)
		buckets[key]=(buckets[key] as AABB).expand(p)
	for bounds:AABB in buckets.values():
		anchors.append(bounds.get_center()+Vector3.DOWN*.28)

func follow(position:Vector3)->void:
	if lights.is_empty() or position.distance_squared_to(last_position)<1.0:return
	last_position=position
	var count:=0
	# Two sides every 32 metres. A 30 m longitudinal radius includes at most
	# two pairs. Intensity goes to zero before a fixture leaves the pool.
	for anchor in anchors:
		if absf(position.z-anchor.z)>=30.0:continue
		var distance:=position.distance_to(anchor)
		if distance>=30.0:continue
		if count==lights.size():break
		var light:=lights[count]
		light.position=anchor
		light.light_energy=power*(1.0-smoothstep(16.0,30.0,distance))
		light.show()
		count+=1
	for i in range(count,lights.size()):lights[i].hide()
