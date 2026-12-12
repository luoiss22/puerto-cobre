extends SceneTree
func _init() -> void:
	for path in ["res://assets/city/urban_modules.glb", "res://assets/city/palms/palm_tree.glb", "res://assets/city/furniture/street_lamp_01/street_lamp_01_1k.gltf", "res://assets/models/pedestrian.glb", "res://assets/vehicles/blue-sedan-car.glb", "res://assets/vehicles/grand-tourer.glb", "res://assets/models/luis.glb"]:
		var root: Node = load(path).instantiate()
		var seen := {}
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or seen.has(mi.mesh): continue
			seen[mi.mesh] = true
			var line := "%s/%s:" % [path.get_file(), mi.name]
			for s in mi.mesh.get_surface_count():
				var d: Dictionary = RenderingServer.mesh_get_surface(mi.mesh.get_rid(), s)
				var ib := 4 if d.get("vertex_count", 0) > 65535 else 2
				var l := "[%d" % (d.get("index_count", 0) / 3)
				for lod in d.get("lods", []):
					l += " %d@%.3f" % [(lod["index_data"] as PackedByteArray).size() / ib / 3, lod["edge_length"]]
				line += " " + l + "]"
			print(line)
		root.free()
	quit()
