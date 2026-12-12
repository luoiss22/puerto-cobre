extends SceneTree
func _init() -> void:
	var root: Node = load("res://assets/city/urban_modules.glb").instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mats := []
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m == null: m = mi.mesh.surface_get_material(s)
			mats.append(m.resource_name if m else "-")
		print("N %s %s %s" % [mi.name, mi.mesh.resource_name, mats])
	root.free(); quit()
