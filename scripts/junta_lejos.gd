extends RefCounted

## Suelos vistos de muy lejos: junta los pedazos vecinos en una sola malla por zona. Al pasar de
## `desde` metros se dibuja la malla junta y se apagan sus pedazos; de cerca todo queda igual.
## Es la misma figura con los mismos triángulos, solo que en una llamada y no en veinte.


static func suelos(parent: Node3D, pedazos: Array[MeshInstance3D], zona: float, desde: float) -> void:
	var grupos := {}
	for tile in pedazos:
		var centro := tile.transform * tile.mesh.get_aabb().get_center()
		var key := Vector2i(floori(centro.x / zona), floori(centro.z / zona))
		if not grupos.has(key):
			grupos[key] = [] as Array[MeshInstance3D]
		(grupos[key] as Array[MeshInstance3D]).append(tile)
	for lista: Array[MeshInstance3D] in grupos.values():
		if lista.size() < 2:
			continue
		var por_material := {}
		for tile in lista:
			for s in tile.mesh.get_surface_count():
				var mat := tile.material_override if tile.material_override != null else tile.mesh.surface_get_material(s)
				if not por_material.has(mat):
					por_material[mat] = SurfaceTool.new()
				(por_material[mat] as SurfaceTool).append_from(tile.mesh, s, tile.transform)
		var malla := ArrayMesh.new()
		for mat: Material in por_material:
			(por_material[mat] as SurfaceTool).commit(malla)
			malla.surface_set_material(malla.get_surface_count() - 1, mat)
		var junta := MeshInstance3D.new()
		junta.mesh = malla
		junta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		junta.visibility_range_begin = desde
		parent.add_child(junta)
		for tile in lista:
			tile.visibility_parent = tile.get_path_to(junta)
