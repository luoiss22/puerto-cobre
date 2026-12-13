extends RefCounted


# Sin límite de error se pide un nivel concreto, hasta el último disponible.
static func simplified(mesh: Mesh, max_error: float = 0.0, omit_materials: Array = [], level: int = 1) -> Mesh:
	var result := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface)
		if material and material.resource_name in omit_materials:
			continue
		var arrays := mesh.surface_get_arrays(surface)
		var data := RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		var lods: Array = data.get("lods", [])
		var raw := PackedByteArray()
		if max_error == 0.0 and not lods.is_empty():
			raw = lods[clampi(level, 1, lods.size()) - 1]["index_data"]
		else:
			for lod: Dictionary in lods:
				if lod["edge_length"] > max_error:
					break
				raw = lod["index_data"]
		if not raw.is_empty():
			var wide: bool = int(data.get("vertex_count", 0)) > 65535
			var indices := PackedInt32Array()
			indices.resize(raw.size() / (4 if wide else 2))
			for i in indices.size():
				indices[i] = raw.decode_u32(i * 4) if wide else raw.decode_u16(i * 2)
			arrays[Mesh.ARRAY_INDEX] = indices
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, material)
	return result


static func batch(mesh: Mesh, placements: Array, offset: Transform3D = Transform3D.IDENTITY, colors: Array = []) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.use_colors = not colors.is_empty()
	multimesh.instance_count = placements.size()
	var apply_offset := offset != Transform3D.IDENTITY
	for index in placements.size():
		var placement: Transform3D = placements[index]
		multimesh.set_instance_transform(index, placement * offset if apply_offset else placement)
	for index in colors.size():
		multimesh.set_instance_color(index, colors[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	return instance


# Una sola superficie sin material con la forma de la malla, para el pase de sombra.
# Deja fuera lo transparente y los materiales indicados.
static func shadow_proxy(mesh: Mesh, max_error: float = 0.0, omit_materials: Array = []) -> Mesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for surface in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface)
		if material and material.resource_name in omit_materials:
			continue
		if material is BaseMaterial3D and (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var source: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var data := RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		var raw := PackedByteArray()
		for lod: Dictionary in data.get("lods", []):
			if max_error > 0.0 and lod["edge_length"] > max_error:
				break
			raw = lod["index_data"]
			if max_error == 0.0:
				break
		if not raw.is_empty():
			var wide: bool = int(data.get("vertex_count", 0)) > 65535
			source = PackedInt32Array()
			source.resize(raw.size() / (4 if wide else 2))
			for i in source.size():
				source[i] = raw.decode_u32(i * 4) if wide else raw.decode_u16(i * 2)
		var base := vertices.size()
		vertices.append_array(points)
		for index in source:
			indices.append(base + index)
	var result := ArrayMesh.new()
	if indices.is_empty():
		return result
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
