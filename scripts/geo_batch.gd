class_name GeoBatch
extends RefCounted

## Junta muchas piezas sencillas (cajas, cilindros, prismas) en una sola malla con una
## superficie por color, y sus colisiones en un solo cuerpo. Así un edificio hecho por código
## cuesta unas cuantas llamadas de dibujo en vez de cientos.

var _tools: Dictionary = {}
var _materials: Dictionary = {}
var _shapes: Array = []


## Devuelve una clave "acabado|color": el color va en los vértices y el acabado decide
## el material, así una pieza entera se dibuja con dos o tres materiales nada más
func material(color: Color, rough: float = 0.85, metal: float = 0.0, glow: float = 0.0) -> String:
	var finish := "mate"
	if glow > 0.0:
		finish = "luz:" + color.to_html()
	elif metal >= 0.3 or rough < 0.45:
		finish = "brillo"
	return finish + "|" + color.to_html()


func _finish_material(finish: String) -> StandardMaterial3D:
	if not _materials.has(finish):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.9
		if finish == "brillo":
			m.roughness = 0.45
			m.metallic = 0.45
		elif finish.begins_with("luz:"):
			m.roughness = 0.3
			m.emission_enabled = true
			m.emission = Color(finish.substr(4))
			m.emission_energy_multiplier = 1.8
		_materials[finish] = m
	return _materials[finish]


func _append(mesh: PrimitiveMesh, xform: Transform3D, key: String) -> void:
	var parts := key.split("|")
	var finish := parts[0]
	var color := Color(parts[1])
	if not _tools.has(finish):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[finish] = [st, 0]
	var entry: Array = _tools[finish]
	var st: SurfaceTool = entry[0]
	var offset: int = entry[1]
	var arrays := mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normal_basis := xform.basis.inverse().transposed()
	for i in vertices.size():
		st.set_color(color)
		st.set_normal((normal_basis * normals[i]).normalized())
		st.add_vertex(xform * vertices[i])
	if indices.is_empty():
		for i in vertices.size():
			st.add_index(offset + i)
	else:
		for index in indices:
			st.add_index(offset + index)
	entry[1] = offset + vertices.size()


func box(size: Vector3, xform: Transform3D, key: String, solid: bool = false) -> void:
	var m := BoxMesh.new()
	m.size = size
	_append(m, xform, key)
	if solid:
		collider_box(size, xform)


func cyl(top: float, bottom: float, height: float, xform: Transform3D, key: String, segments: int = 16, solid: bool = false) -> void:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	m.cap_top = top > 0.0
	_append(m, xform, key)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top, bottom)
		shape.height = height
		_shapes.append([shape, xform])


func dome(radius: float, height: float, xform: Transform3D, key: String, segments: int = 16) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height * 2.0
	m.is_hemisphere = true
	m.radial_segments = segments
	m.rings = maxi(4, segments / 3)
	_append(m, xform, key)


func sphere(radius: float, xform: Transform3D, key: String, segments: int = 10) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = maxi(3, segments / 2)
	_append(m, xform, key)


func prism(size: Vector3, xform: Transform3D, key: String, solid: bool = false) -> void:
	var m := PrismMesh.new()
	m.size = size
	_append(m, xform, key)
	if solid:
		collider_box(Vector3(size.x, size.y * 0.5, size.z), xform.translated_local(Vector3(0, -size.y * 0.25, 0)))


func torus(inner: float, outer: float, xform: Transform3D, key: String, segments: int = 24) -> void:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = segments
	m.ring_segments = 6
	_append(m, xform, key)


func collider_box(size: Vector3, xform: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_shapes.append([shape, xform])


func text(letters: String, size: float, depth: float, xform: Transform3D, key: String) -> void:
	var m := TextMesh.new()
	m.text = letters
	m.font_size = 64
	m.pixel_size = size / 64.0
	m.depth = depth
	m.curve_step = 2.0
	_append(m, xform, key)


func commit(parent: Node3D, draw_range: float = 0.0, shadows: bool = true) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for finish: String in _tools:
		var st: SurfaceTool = _tools[finish][0]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _finish_material(finish))
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if draw_range > 0.0:
		instance.visibility_range_end = draw_range
		instance.visibility_range_end_margin = 10.0
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		parent.add_child(body)
		for item: Array in _shapes:
			var cs := CollisionShape3D.new()
			cs.shape = item[0]
			cs.transform = item[1]
			body.add_child(cs)
	_tools.clear()
	_shapes.clear()
	return instance
