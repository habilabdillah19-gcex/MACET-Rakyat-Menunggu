extends SceneTree
## Rebuilds world/streets/*.tscn: each junction's city model with trees, waiting traffic and people on its
## Spawn_<Model>_<number> markers. Run it after exporting a new City_<junction>.glb. Edits made to the scene
## by hand are lost.
## It needs a screen: without one (--headless) Godot forgets where the copies stand.
##   godot --path game --script res://tools/build_street.gd

const MODELS := "res://models/"

var _crowns: Array[MultiMesh]


func _initialize() -> void:
	quit()  # after this frame, also when something below fails
	assert(DisplayServer.get_name() != "headless", "needs a screen")
	_crowns = Scatter.crowns()
	for junction in Junction.all:
		_build(junction)


func _build(junction: Junction) -> void:
	var street := Node3D.new()
	street.name = "Street"
	var city: Node3D = (load(MODELS + "City_%s.glb" % junction.id) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	street.add_child(city)
	city.owner = street
	var groups := {}
	var trees: Array[Transform3D] = []
	for marker: Node3D in city.find_children("Spawn_*", "", true, false):
		var model := marker.name.trim_prefix("Spawn_").rsplit("_", true, 1)[0]
		if model == "Tree":
			trees.append(marker.transform)
			continue
		if not groups.has(model):
			var group := Node3D.new()
			group.name = model
			street.add_child(group)
			group.owner = street
			groups[model] = group
		var item: Node3D = (load(MODELS + model + ".glb") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		item.name = marker.name.trim_prefix("Spawn_")
		item.transform = marker.transform
		groups[model].add_child(item)
		item.owner = street
	_plant(street, trees, junction.id)
	var scattered := Scatter.ground(city, trees, junction.id)
	for kind in scattered:
		_add(street, kind, scattered[kind], false)
	var scene := PackedScene.new()
	assert(scene.pack(street) == OK)
	assert(ResourceSaver.save(scene, junction.street()) == OK)
	print("%s built with %s" % [junction.name, ", ".join(groups.keys())])
	street.free()


## Trunks and the shadows under them are drawn in one go each, crowns one by one so the hidden ones are skipped.
func _plant(street: Node3D, trees: Array[Transform3D], id: String) -> void:
	var model: Node = (load(MODELS + "Tree.glb") as PackedScene).instantiate()
	for part: String in ["Trunk", "Contact"]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = (model.find_child(part) as MeshInstance3D).mesh
		many.instance_count = trees.size()
		for i in trees.size():
			many.set_instance_transform(i, trees[i])
		var file := Scatter.FOLDER + "%s_%s.res" % [id, part.to_lower()]
		assert(ResourceSaver.save(many, file, ResourceSaver.FLAG_COMPRESS) == OK)
		_add(street, part + "s", load(file), part == "Trunk")
	model.free()
	for i in trees.size():
		var far := Vector2(trees[i].origin.x, trees[i].origin.z).length() > Scatter.NEAR_METRES
		_add(street, "Crown_%d" % i, _crowns[1 if far else 0], true).transform = trees[i]


func _add(street: Node3D, title: String, many: MultiMesh, shadow: bool) -> MultiMeshInstance3D:
	var item := MultiMeshInstance3D.new()
	item.name = title
	item.multimesh = many
	if not shadow:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	street.add_child(item)
	item.owner = street
	return item
