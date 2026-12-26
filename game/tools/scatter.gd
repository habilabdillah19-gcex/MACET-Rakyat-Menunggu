class_name Scatter
extends RefCounted
## Procedural instancing: fills a street with thousands of small things from a few meshes. Each kind is one MultiMesh,
## so the phone draws it in one go. The same seed always gives the same street. Used by build_street.gd.

const FOLDER := "res://world/scatter/"
## What the player can see from the queue.
const SEEN := Rect2(-34.0, -62.0, 68.0, 98.0)
const NEAR_CARDS := 3
## Crowns further from the junction than this get a third of the cards, each larger.
const NEAR_METRES := 62.0

static var _random := RandomNumberGenerator.new()


## Four crowns with their own twigs, shared by all trees of all streets: near ones first, then a light far one.
static func crowns() -> Array[MultiMesh]:
	var tree: Node = (load("res://models/Tree.glb") as PackedScene).instantiate()
	var old: Mesh = (tree.find_child("Leaves") as MeshInstance3D).mesh
	var corners: PackedVector3Array = old.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# The old model has one card of eight corners at every bunch of leaves of the scanned tree.
	var bunches := PackedVector3Array()
	for i in range(0, corners.size() - 7, 8):
		bunches.append((corners[i] + corners[i + 1] + corners[i + 2] + corners[i + 3]) / 4.0)
	tree.free()
	var made: Array[MultiMesh] = []
	for n in 2:
		made.append(_saved(_crown(bunches, NEAR_CARDS if n == 0 else 1, 1.35 if n == 0 else 2.3, 40 + n), "crown_%d" % n))
	return made


static func _crown(bunches: PackedVector3Array, cards: int, size: float, seed_number: int) -> MultiMesh:
	_random.seed = seed_number
	var centre := Vector3.ZERO
	for place in bunches:
		centre += place / bunches.size()
	centre.y -= 1.5
	var rim := 0.0
	for place in bunches:
		rim = maxf(rim, place.distance_to(centre))
	var many := _many(_card(1.0, 0.0), bunches.size() * cards, "twigs")
	for i in many.instance_count:
		var place := bunches[i / cards] + Vector3(_random.randfn(), _random.randfn(), _random.randfn()) * 0.42 * minf(cards - 1.0, 1.0)
		var out := (place - centre).normalized()
		# Twigs grow outwards and hang a little.
		var up := (out + Vector3(_random.randfn(), _random.randfn() - 0.25, _random.randfn()) * 0.55).normalized()
		var side := up.cross(Vector3(_random.randfn(), _random.randfn(), _random.randfn())).normalized()
		var basis := Basis(side, up, side.cross(up)) * _random.randf_range(0.8, 1.2) * size
		many.set_instance_transform(i, Transform3D(basis, place - basis.y * 0.5))
		var deep := clampf(place.distance_to(centre) / rim, 0.0, 1.0)
		var light := (0.22 + 0.78 * pow(deep, 2.0)) * (0.7 + 0.3 * clampf(0.5 + out.y, 0.0, 1.0)) * _random.randf_range(0.78, 1.15)
		many.set_instance_color(i, Color(light * _random.randf_range(0.95, 1.2), light, light * 0.9))
		_face(many, i, basis, out * 0.75 + Vector3.UP * 0.5)
	return many


## Grass along the kerbs and in the beds, fallen leaves under the trees and in the gutter, and loose grit.
static func ground(city: Node3D, trees: Array[Transform3D], name: String) -> Dictionary[String, MultiMesh]:
	_random.seed = name.hash()
	var kerbs := _points(city, ["Curb white", "Curb black"], 2600)
	var gutter := {}
	for point in kerbs:
		gutter[Vector2i(roundi(point.x), roundi(point.z))] = point
	var road := _points(city, ["Asphalt"], 9000)
	var beds := _points(city, ["Grass"], 1500)
	var paving := _points(city, ["Pavers"], 1600)
	var near_kerb := road.filter(func(p: Vector3) -> bool: return gutter.has(Vector2i(roundi(p.x), roundi(p.z))))
	var made: Dictionary[String, MultiMesh] = {}

	var tufts: Array[Vector3] = []
	tufts.append_array(beds)
	tufts.append_array(kerbs.filter(func(p: Vector3) -> bool: return p.y < 0.05))
	var grass := _many(_card(1.0, 0.5), tufts.size(), "blades")
	for i in tufts.size():
		var basis := Basis(Vector3.UP, _random.randf() * TAU) * Basis.from_scale(Vector3(1.0, _random.randf_range(0.6, 1.3), 1.0) * _random.randf_range(0.2, 0.42) * (1.0 if i < beds.size() else 0.6))
		grass.set_instance_transform(i, Transform3D(basis, tufts[i] - Vector3.UP * 0.01))
		var tone := _random.randf_range(0.6, 1.1)
		grass.set_instance_color(i, Color(tone * _random.randf_range(0.95, 1.25), tone, tone * 0.85))
		_face(grass, i, basis, Vector3.UP)
	made["Grass"] = _saved(grass, name + "_grass")

	var spots: Array[Vector3] = []
	spots.append_array(near_kerb.slice(0, 500))
	spots.append_array(paving.filter(func(p: Vector3) -> bool: return _random.randf() < 0.25 or _under(p, trees)).slice(0, 700))
	spots.append_array(road.filter(func(p: Vector3) -> bool: return _under(p, trees)).slice(0, 260))
	spots.append_array(road.slice(0, 160))
	var leaves := _many(_card(1.0, 0.0), spots.size(), "fallen")
	for i in spots.size():
		# They lie nearly flat, one edge curled up.
		var basis := Basis(Vector3.UP, _random.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0 + _random.randf_range(0.02, 0.4)) * _random.randf_range(0.09, 0.19)
		leaves.set_instance_transform(i, Transform3D(basis, spots[i] + Vector3.UP * 0.012))
		var tone := _random.randf_range(0.6, 1.15)
		leaves.set_instance_color(i, Color(tone, tone, tone))
		_face(leaves, i, basis, Vector3.UP)
	made["FallenLeaves"] = _saved(leaves, name + "_leaves")

	var grit: Array[Vector3] = []
	grit.append_array(near_kerb.slice(0, 1100))
	grit.append_array(road.slice(400, 1300))
	var stones := _many(_stone(), grit.size(), "grit")
	for i in grit.size():
		var basis := Basis(Vector3.UP, _random.randf() * TAU) * Basis.from_scale(Vector3(_random.randf_range(0.7, 1.4), _random.randf_range(0.4, 0.8), 1.0) * _random.randf_range(0.008, 0.026))
		stones.set_instance_transform(i, Transform3D(basis, grit[i] + Vector3.UP * basis.y.y * 0.4))
		var tone := _random.randf_range(0.35, 1.0)
		stones.set_instance_color(i, Color(tone, tone * 0.96, tone * 0.9))
		stones.set_instance_custom_data(i, Color(0, 0, 0, 0))
	made["Grit"] = _saved(stones, name + "_grit")
	return made


static func _under(place: Vector3, trees: Array[Transform3D]) -> bool:
	for tree in trees:
		if Vector2(place.x - tree.origin.x, place.z - tree.origin.z).length() < 6.5 * tree.basis.get_scale().x:
			return _random.randf() < 0.7
	return false


## Spots spread evenly over the parts of the ground made of these materials.
static func _points(city: Node3D, materials: Array[String], count: int) -> Array[Vector3]:
	var corners := PackedVector3Array()
	var sums := PackedFloat32Array()
	var total := 0.0
	for part: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		for s in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(s)
			if material == null or material.resource_name not in materials:
				continue
			var arrays := part.mesh.surface_get_arrays(s)
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				corners.append(part.transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[index])
	for i in range(0, corners.size(), 3):
		var across := (corners[i + 1] - corners[i]).cross(corners[i + 2] - corners[i])
		# Only what faces up; Godot winds triangles clockwise.
		if absf(across.normalized().y) > 0.6:
			total += across.length()
		sums.append(total)
	var found: Array[Vector3] = []
	var tries := 0
	while total > 0.0 and found.size() < count and tries < count * 60:
		tries += 1
		var i := sums.bsearch(_random.randf() * total) * 3
		var a := sqrt(_random.randf())
		var b := _random.randf()
		var place := corners[i] * (1.0 - a) + corners[i + 1] * a * (1.0 - b) + corners[i + 2] * a * b
		if SEEN.has_point(Vector2(place.x, place.z)):
			found.append(place)
	return found


static func _many(mesh: Mesh, count: int, material: String) -> MultiMesh:
	mesh.surface_set_material(0, load(FOLDER + material + ".tres"))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	return many


## Picks one of the four pictures and turns the wanted daylight direction into the card's own axes.
static func _face(many: MultiMesh, i: int, basis: Basis, out: Vector3) -> void:
	var own := (basis.orthonormalized().transposed() * out.normalized()) * 0.5 + Vector3.ONE * 0.5
	many.set_instance_custom_data(i, Color(_random.randf(), own.x, own.y, own.z))


## A square card that stands on its lower edge, twice crossed when it is grass.
static func _card(size: float, crossed: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in (2 if crossed > 0.0 else 1):
		var side := Vector3.RIGHT.rotated(Vector3.UP, turn * PI / 2.0) * size / 2.0
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(corner)
			tool.set_uv2(corner)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(side * (corner.x * 2.0 - 1.0) + Vector3.UP * (1.0 - corner.y) * size)
	return tool.commit()


static func _stone() -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = 5
	ball.rings = 2
	ball.radius = 1.0
	ball.height = 2.0
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ball.get_mesh_arrays())
	return made


static func _saved(many: MultiMesh, name: String) -> MultiMesh:
	var file := FOLDER + name + ".res"
	assert(ResourceSaver.save(many, file, ResourceSaver.FLAG_COMPRESS) == OK)
	return load(file)
