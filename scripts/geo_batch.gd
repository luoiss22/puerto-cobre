class_name GeoBatch
extends RefCounted

## Junta muchas piezas sencillas (cajas, cilindros, prismas) en una sola malla con una
## superficie por color, y sus colisiones en un solo cuerpo. Así un edificio hecho por código
## cuesta unas cuantas llamadas de dibujo en vez de cientos.

var _tools: Dictionary = {}
var _materials: Dictionary = {}
var _shapes: Array = []


func material(color: Color, rough: float = 0.85, metal: float = 0.0, glow: float = 0.0) -> String:
	var key := "%s|%.2f|%.2f|%.2f" % [color.to_html(), rough, metal, glow]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_materials[key] = m
	return key


func _append(mesh: PrimitiveMesh, xform: Transform3D, key: String) -> void:
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
	(_tools[key] as SurfaceTool).append_from(mesh, 0, xform)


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


func commit(parent: Node3D, draw_range: float = 0.0, shadows: bool = true) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for key: String in _tools:
		var st: SurfaceTool = _tools[key]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[key])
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
