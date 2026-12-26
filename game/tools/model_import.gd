@tool
extends EditorScenePostImport
## Runs on every imported .glb: gives each surface the game material with the same name.

## Flat on the ground or far away: their shadows are never seen.
const NO_SHADOW: Array[String] = ["Skyline", "Paint", "Ground", "Contact", "Litter"]


func _post_import(scene: Node) -> Object:
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var label := node.mesh.surface_get_material(i).resource_name
			var path := "res://materials/%s.tres" % label
			if ResourceLoader.exists(path):
				node.mesh.surface_set_material(i, load(path))
			else:
				push_error("%s has the unknown material '%s'" % [get_source_file(), label])
		if String(node.name) in NO_SHADOW:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return scene
