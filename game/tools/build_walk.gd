extends SceneTree
## Works out where people can walk in each junction and saves it as world/walk/<junction>.res. Run it after build_street.gd.
##   godot --headless --path game --script res://tools/build_walk.gd [-- senayan]
## The ground is that of the city model: the pavements and the islands, plus the zebra crossings. Whatever stands on it is
## left out: poles, hedges, walls, trunks, waiting cars and bikes.

## x of the left and right kerb of the street the player waits in and of the one ahead (at Harmoni two streets and a canal), metres to the far carriageway, half its width.
## The same numbers as in blender/realistic/junctions.py.
const SHAPES := {
	"thamrin": [-5.0, 15.0, -5.0, 15.0, 31.0, 8.35], "senayan": [-5.0, 15.0, -19.0, -1.0, 28.0, 7.6],
	"simatupang": [-5.0, 15.0, -5.0, 15.0, 52.0, 7.6], "pancoran": [-5.0, 15.0, -9.0, 13.0, 66.0, 7.6],
	"harmoni": [-5.0, 15.0, -36.0, 11.0, 38.0, 7.6]}
const REACH := 62.0
const PAVED: Array[String] = ["Pavers", "Tactile", "Curb white", "Curb black", "Concrete"]
const STEP_WIDTH := 2.4


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for junction in Junction.all:
		if only.is_empty() or junction.id in only:
			_build(junction)
	quit()


func _build(junction: Junction) -> void:
	var shape: Array = SHAPES[junction.id]
	var far: float = shape[4]
	var half: float = shape[5]
	var kerb := -(far + half)
	var street: Node3D = (load(junction.street()) as PackedScene).instantiate()
	root.add_child(street)
	var land := AABB(Vector3(-REACH, -0.2, kerb - 9.0), Vector3(2.0 * REACH, 2.4, 9.0 - kerb + half + 9.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	for part: MeshInstance3D in street.find_children("*", "MeshInstance3D", true, false):
		var of_city := part.owner == street.get_child(0) or street.get_child(0).is_ancestor_of(part)
		if of_city and part.name in [&"Paint", &"Contact", &"Litter", &"Cables", &"Skyline"]:
			continue
		if not of_city and (part.name == &"Contact" or not _parked(part, street)):
			continue
		for i in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(i)
			if of_city and part.name == &"Ground" and (material == null or material.resource_path.get_file().get_basename() not in PAVED):
				continue
			_add(source, part.mesh.surface_get_arrays(i), part.global_transform, land)
	var trunks: MultiMeshInstance3D = street.get_node("Trunks")
	for i in trunks.multimesh.instance_count:
		var at := trunks.multimesh.get_instance_transform(i).origin
		if land.has_point(Vector3(at.x, 0.5, at.z)):
			_block(source, at, 0.35)
	# The zebras: across the convoy's street and the other carriageway on both sides, and across the street ahead.
	var crossings: Array[Dictionary] = []
	for x: float in [(shape[0] if shape[2] < -30.0 else minf(shape[0], shape[2])) - 6.4, maxf(shape[1], shape[3]) + 6.4]:
		crossings.append({"from": Vector2(x, half + 0.4), "to": Vector2(x, -half - 0.4), "convoy": true})
		crossings.append({"from": Vector2(x, -half - 0.4), "to": Vector2(x, kerb - 1.2), "convoy": false})
	crossings.append({"from": Vector2(shape[2] - 4.5, kerb - 2.0), "to": Vector2(shape[3] + 4.5, kerb - 2.0), "convoy": false})
	for crossing in crossings:
		var a: Vector2 = crossing.from
		var b: Vector2 = crossing.to
		var side := (b - a).normalized().orthogonal() * STEP_WIDTH / 2.0
		var corners: Array[Vector2] = [a - side, a + side, b + side, b - side]
		if side.cross(b - a) < 0.0:
			corners.reverse()
		source.add_faces(PackedVector3Array([_at(corners[0]), _at(corners[1]), _at(corners[2]), _at(corners[0]), _at(corners[2]), _at(corners[3])]), Transform3D.IDENTITY)
	var mesh := NavigationMesh.new()
	mesh.cell_size = WalkMap.CELL
	mesh.cell_height = WalkMap.CELL_HEIGHT
	mesh.agent_radius = 0.3
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 40.0
	mesh.region_min_size = 6.0
	mesh.filter_baking_aabb = land
	mesh.edge_max_error = 1.0
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	mesh.set_meta(&"crossings", crossings)
	mesh.set_meta(&"kerb", kerb)
	assert(ResourceSaver.save(mesh, WalkMap.FOLDER % junction.id, ResourceSaver.FLAG_COMPRESS) == OK)
	print("%s: %d corners, %d pieces" % [junction.name, mesh.get_vertices().size(), mesh.get_polygon_count()])
	street.free()


func _parked(part: MeshInstance3D, street: Node3D) -> bool:
	var group: Node = part
	while group.get_parent() != street:
		group = group.get_parent()
	return String(group.name).begins_with("Car") or String(group.name).begins_with("Bus")


func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.02, p.y)


## Only triangles near the pavements, or a whole city would be baked.
func _add(source: NavigationMeshSourceGeometryData3D, arrays: Array, where: Transform3D, land: AABB) -> void:
	var points: PackedVector3Array = where * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out := PackedVector3Array()
	for i in range(0, order.size(), 3):
		var a := points[order[i]]
		var b := points[order[i + 1]]
		var c := points[order[i + 2]]
		if AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.01).intersects(land):
			out.append_array([a, b, c])
	if not out.is_empty():
		source.add_faces(out, Transform3D.IDENTITY)


func _block(source: NavigationMeshSourceGeometryData3D, at: Vector3, radius: float) -> void:
	source.add_projected_obstruction(PackedVector3Array([at + Vector3(-radius, 0, -radius), at + Vector3(radius, 0, -radius), at + Vector3(radius, 0, radius), at + Vector3(-radius, 0, radius)]), -0.5, 3.0, true)
