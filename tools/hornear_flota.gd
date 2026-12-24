extends SceneTree

## Convierte la triangulación de Blender a una superficie por barco.
func _init() -> void:
	var carpeta := OS.get_cmdline_user_args()[0]
	var destino := "res://assets/flota"
	DirAccess.make_dir_recursive_absolute(destino)
	for archivo in DirAccess.get_files_at(carpeta):
		if archivo.get_extension() != "flota":
			continue
		var datos := FileAccess.open(carpeta.path_join(archivo), FileAccess.READ)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		while datos.get_position() < datos.get_length():
			var tono := datos.get_buffer(3)
			st.set_color(Color8(tono[0], tono[1], tono[2]))
			for i in 3:
				st.add_vertex(Vector3(datos.get_float(), datos.get_float(), datos.get_float()))
		st.generate_normals()
		st.index()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.68
		st.set_material(mat)
		var mesh := st.commit()
		var ruta := destino.path_join(archivo.get_basename() + ".res")
		if ResourceSaver.save(mesh, ruta, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error(ruta)
			quit(1)
			return
		print(ruta)
	quit()
