extends SceneTree
## Rebuilds world/streets/*.tscn: each junction's city model with trees, waiting traffic and people on its
## Spawn_<Model>_<number> markers. Run it after exporting a new City_<junction>.glb. Edits made to the scene
## by hand are lost.
##   godot --headless --path game --script res://tools/build_street.gd

const MODELS := "res://models/"


func _initialize() -> void:
	quit()  # after this frame, also when something below fails
	for junction in Junction.all:
		_build(junction)


func _build(junction: Junction) -> void:
	var street := Node3D.new()
	street.name = "Street"
	var city: Node3D = (load(MODELS + "City_%s.glb" % junction.id) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	street.add_child(city)
	city.owner = street
	var groups := {}
	for marker: Node3D in city.find_children("Spawn_*", "", true, false):
		var model := marker.name.trim_prefix("Spawn_").rsplit("_", true, 1)[0]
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
	var scene := PackedScene.new()
	assert(scene.pack(street) == OK)
	assert(ResourceSaver.save(scene, junction.street()) == OK)
	print("%s built with %s" % [junction.name, ", ".join(groups.keys())])
	street.free()
