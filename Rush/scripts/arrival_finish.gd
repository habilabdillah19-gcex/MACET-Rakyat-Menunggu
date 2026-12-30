extends RefCounted

# Static material variants are shared by the panels of one facility.
static func install(facility:Node3D, wetness:float, night:bool)->void:
	var wet:=clampf(wetness,0.0,1.0)
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color("345361")
	glass.metallic=.63
	glass.roughness=lerpf(.19,.105,wet)
	var wall:=StandardMaterial3D.new()
	wall.albedo_texture=preload("res://assets/textures/concrete.png")
	wall.uv1_triplanar=true
	wall.uv1_world_triplanar=true
	wall.uv1_scale=Vector3.ONE*.22
	wall.albedo_color=Color("d8d4ca")
	wall.roughness=lerpf(.86,.66,wet)
	var letters:=StandardMaterial3D.new()
	letters.albedo_color=Color("fcf6e2")
	letters.emission_enabled=night
	letters.emission=Color("ffedc3")
	letters.emission_energy_multiplier=.92
	for panel in facility.find_children("*","MeshInstance3D",true,false):
		var part:=String(panel.name)
		if part.begins_with("Glazed window") or part.begins_with("Side window") or part=="Reception entry":
			panel.material_override=glass
		elif part in ["Main facility","Upper wing"] or part.begins_with("Low planter"):
			panel.material_override=wall
		elif part in ["Arrival signage","Building name"]:
			panel.material_override=letters
		elif part.begins_with("Icosphere"):
			panel.hide()
	var details:=preload("res://assets/models/arrival.glb").instantiate()
	facility.add_child(details)
	for mesh in details.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end=88.0
		mesh.visibility_range_end_margin=8.0
		if String(mesh.name).begins_with("Foliage"):
			mesh.visibility_range_end=145.0
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
