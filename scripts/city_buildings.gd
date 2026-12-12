class_name CityBuildings
extends Node3D

const MODULE_LIBRARY: PackedScene = preload("res://assets/city/urban_modules.glb")
const STYLES: Array[BuildingStyle] = [
	preload("res://assets/city/styles/apartamentos_mar.tres"),
	preload("res://assets/city/styles/taller_cobre.tres"),
	preload("res://assets/city/styles/hotel_sierra.tres"),
	preload("res://assets/city/styles/almacen_puerto.tres"),
	preload("res://assets/city/styles/oficinas_costa.tres"),
	preload("res://assets/city/styles/fabrica_reforma.tres"),
	preload("res://assets/city/styles/pension_sol.tres"),
	preload("res://assets/city/styles/comercio_esquina.tres"),
]

var _modules: Dictionary = {}
var _batches: Dictionary = {}
var _colliders: Dictionary[Vector3, BoxShape3D] = {}
var _volume_mesh := BoxMesh.new()
var _roof_material := StandardMaterial3D.new()
var _interior_material := StandardMaterial3D.new()
var _finishes := {}
var _shop_glass := ShaderMaterial.new()
var _canopies := {}
const SHOP_NAMES := ["CAFÉ BAHÍA", "PALMA  SUR", "HOTEL SIERRA", "MERCADO  24", "COSTA AZUL", "LA MARINA", "PENSIÓN SOL", "PAN DEL PUERTO"]
const SHOP_COLORS := ["116267", "af4c2f", "1e566b", "a03732", "146767", "304964", "b75629", "9b3828"]

var _draw_distance: float = 230.0
# Los marcos y vidrios de las ventanas son la parte más pesada de las fachadas (0.8k a 1.6k triángulos
# por ventana) y casi no tienen LOD útil. Más allá de esta distancia se cambian por su versión simple.
const WINDOW_DETAIL_RANGE := 75.0
var _far_meshes: Dictionary = {}


func build(blocks: Array[Vector2]) -> void:
	add_to_group("city_buildings")
	_shop_glass.shader = preload("res://shaders/storefront.gdshader")
	var library := MODULE_LIBRARY.instantiate() as Node3D
	add_child(library)
	library.visible = false
	var prepared_meshes := {}
	for module: Node3D in library.find_child("BuildingModules", true, false).get_children():
		var parts: Array = []
		var inverse := module.global_transform.affine_inverse()
		for part: MeshInstance3D in module.find_children("*", "MeshInstance3D", true, false):
			var material_id := part.material_override.get_instance_id() if part.material_override else 0
			var key := "%s:%s" % [part.mesh.get_instance_id(), material_id]
			var surface_overrides: Array[Material] = []
			var has_surface_overrides := false
			for surface in part.mesh.get_surface_count():
				var material := part.get_surface_override_material(surface)
				surface_overrides.append(material)
				key += ":%s" % (material.get_instance_id() if material else 0)
				has_surface_overrides = has_surface_overrides or material != null
			if not prepared_meshes.has(key):
				var mesh := part.mesh
				if has_surface_overrides:
					mesh = part.mesh.duplicate() as Mesh
					for surface in surface_overrides.size():
						if surface_overrides[surface] != null:
							mesh.surface_set_material(surface, surface_overrides[surface])
				prepared_meshes[key] = mesh
			var detail := not String(part.name).ends_with("Part0")
			if detail and not _far_meshes.has(key):
				_far_meshes[key] = _simplified(prepared_meshes[key])
			parts.append({"key": key, "mesh": prepared_meshes[key], "material": part.material_override, "transform": inverse * part.global_transform, "detail": detail})
		_modules[StringName(module.name)] = parts
	library.free()
	_roof_material.albedo_color = Color("777d78")
	_roof_material.roughness = 0.95
	_interior_material.albedo_color = Color("343a3b")
	_interior_material.roughness = 1.0
	_draw_distance = _profile_distance()
	var generator := RandomNumberGenerator.new()
	generator.seed = Ajustes.entero("mapa", "semilla") + 101
	var index := 0
	for center in blocks:
		for dx in [-8.0, 8.0]:
			for dz in [-8.0, 8.0]:
				var style := STYLES[index % STYLES.size()] if center.length() < 40.0 else STYLES[generator.randi() % STYLES.size()]
				_add_building(style, Vector3(center.x + dx, 0.0, center.y + dz), dx, dz)
				index += 1
		_flush_batches()
	_modules.clear()
	_colliders.clear()
	_far_meshes.clear()


func _profile_distance() -> float:
	var distance := Ajustes.num("mapa", "distancia_dibujo")
	if Ajustes.performance_mode:
		return minf(distance, 145.0) if distance > 0.0 else 145.0
	return distance


func refresh_draw_distance() -> void:
	_draw_distance = _profile_distance()
	for node in get_children():
		if node is MultiMeshInstance3D:
			var solid: bool = node.multimesh.mesh == _volume_mesh
			node.visibility_range_end = _draw_distance + 40.0 if solid else _draw_distance
			match node.get_meta("detail", ""):
				"near":
					node.visibility_range_end = minf(_draw_distance, WINDOW_DETAIL_RANGE)
				"far":
					node.visible = _draw_distance > WINDOW_DETAIL_RANGE
		elif node is Label3D:
			node.visibility_range_end = minf(_draw_distance, 120.0)


func _add_building(style: BuildingStyle, location: Vector3, x_offset: float, side_offset: float) -> void:
	var width := float(style.columns) * 3.0
	var depth := float(style.depth_columns) * 3.0
	var height := float(style.floors) * 3.0
	var body := StaticBody3D.new()
	body.name = style.title.validate_node_name()
	body.position = location
	add_child(body)
	var size := Vector3(width + 0.2, height + 0.2, depth + 0.2)
	if not _colliders.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_colliders[size] = shape
	var collider := CollisionShape3D.new()
	collider.shape = _colliders[size]
	collider.position.y = height * 0.5 + 0.1
	body.add_child(collider)
	# El volumen del edificio tapa lo que está detrás: Godot deja de dibujar las manzanas ocultas
	var occluder := OccluderInstance3D.new()
	var block := BoxOccluder3D.new()
	block.size = Vector3(width - 0.5, height - 0.2, depth - 0.5)
	occluder.occluder = block
	occluder.position = location + Vector3.UP * (height * 0.5)
	add_child(occluder)
	_box(Vector3(width - 0.45, height - 0.3, depth - 0.45), location + Vector3.UP * (height * 0.5), _interior_material)
	_box(Vector3(width + 0.15, 0.20, depth + 0.15), location + Vector3.UP * (height + 0.1), _roof_material)
	var origins: Array[Vector3] = [Vector3(-width/2, 0, -depth/2), Vector3(width/2, 0, -depth/2), Vector3(width/2, 0, depth/2), Vector3(-width/2, 0, depth/2)]
	var headings: Array[float] = [0.0, -PI/2, PI, PI/2]
	var entrance_side := 0 if side_offset < 0.0 else 2
	for side in range(4):
		var face_basis := Basis(Vector3.UP, headings[side])
		var columns := style.columns if side % 2 == 0 else style.depth_columns
		var street := side == entrance_side or side == (3 if x_offset < 0.0 else 1)
		var facade := Transform3D(face_basis, location + origins[side] + face_basis * Vector3(columns * 1.5, 0, 0))
		var shop := street and style.door_module != &"BrickGarage"
		if street:
			var brand := STYLES.find(style)
			_frontage(facade, columns * 3.0, brand, style, shop, side == entrance_side)
		# Los lados que dan al patio entre los cuatro edificios de la manzana casi no se ven desde la
		# calle; llevan muro liso en vez de ventanas, que es lo que más triángulos cuesta
		var window_module := style.window_module if street else _plain_wall(style)
		for floor_index in range(1 if shop else 0, style.floors):
			var column := 0
			while column < columns:
				var module_name := window_module
				var span := 1
				if floor_index == 0 and side == entrance_side and column == 1:
					module_name = style.door_module
					span = 2 if module_name == &"BrickGarage" else 1
				var local := origins[side] + face_basis * Vector3(column * 3.0, floor_index * 3.0, 0.0)
				_place_module(module_name, Transform3D(face_basis, location + local))
				column += span
		for column in range(columns):
			var cornice := origins[side] + face_basis * Vector3(column * 3.0, height, 0.0)
			_place_module(style.cornice_module, Transform3D(face_basis, location + cornice))


func _simplified(mesh: Mesh) -> Mesh:
	# Copia la malla usando como base su primer LOD, que el importador ya generó
	var result := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var data := RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
		var lods: Array = data.get("lods", [])
		if not lods.is_empty():
			var raw: PackedByteArray = lods[0]["index_data"]
			var wide: bool = int(data.get("vertex_count", 0)) > 65535
			var indices := PackedInt32Array()
			indices.resize(raw.size() / (4 if wide else 2))
			for i in indices.size():
				indices[i] = raw.decode_u32(i * 4) if wide else raw.decode_u16(i * 2)
			arrays[Mesh.ARRAY_INDEX] = indices
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	return result


func _plain_wall(style: BuildingStyle) -> StringName:
	return &"BrickWall" if String(style.window_module).begins_with("Brick") else &"ApartmentWall"


func _finish(hex: String) -> StandardMaterial3D:
	if not _finishes.has(hex):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(hex)
		material.roughness = 0.78
		_finishes[hex] = material
	return _finishes[hex]


func _trim(frame: Transform3D, offset: Vector3, size: Vector3, color: String) -> void:
	_box(size, frame * offset, _finish(color), frame.basis)


func _frontage(frame: Transform3D, span: float, brand: int, style: BuildingStyle, shop: bool, entrance: bool) -> void:
	const IVORY := "e1d3b4"
	const METAL := "273436"
	var paint: String = SHOP_COLORS[brand]
	if shop:
		_box(Vector3(span, 2.94, 0.10), frame * Vector3(0, 1.47, 0), _shop_glass, frame.basis)
		_trim(frame, Vector3(0, 0.23, -0.08), Vector3(span, 0.37, 0.16), METAL)
		_trim(frame, Vector3(0, 2.18, -0.09), Vector3(span, 0.065, 0.14), METAL)
		var bays := roundi(span / 1.5)
		for i in range(bays + 1):
			var x := i * 1.5 - span * 0.5
			var column := i == 0 or i == bays or i % 4 == 0
			_trim(frame, Vector3(x, 1.5, -0.08), Vector3(0.34 if column else 0.067, 3, 0.22), IVORY if column else METAL)
		_trim(frame, Vector3(0, 2.96, -0.21), Vector3(span + 0.38, 0.18, 0.46), IVORY)
		_canopy(frame, span - 0.38, paint)
		_sign(frame, SHOP_NAMES[brand], 2.64, -1.18, span - 0.38, paint, 0.0095)
		for level in range(1, style.floors):
			if level > 2 and brand != 2:
				break
			var y := 3.0 * level + 0.14
			var length := span - 0.68
			_trim(frame, Vector3(0, y, -0.51), Vector3(length, 0.14, 1.04), IVORY)
			for rail in [0.18, 0.84, 0.96]:
				_trim(frame, Vector3(0, y + rail, -0.98), Vector3(length, 0.042, 0.045), METAL)
			var posts := ceili(length / 0.35)
			for post in range(posts + 1):
				_trim(frame, Vector3(length * (float(post) / posts - 0.5), y + 0.53, -0.98), Vector3(0.032, 0.89, 0.032), METAL)
			for side: float in [-1.0, 1.0]:
				_trim(frame, Vector3(side * length * 0.5, y + 0.96, -0.49), Vector3(0.044, 0.045, 1.0), METAL)
	elif entrance:
		_sign(frame, style.title, 3.15, -0.38, span * 0.72, paint, 0.012)


func _sign(frame: Transform3D, caption: String, height: float, depth: float, width: float, paint: String, scale_factor: float) -> void:
	var center := Vector3(0, height, depth)
	_trim(frame, center, Vector3(width, 0.66, 0.1), paint)
	for dy in [-0.31, 0.31]:
		_trim(frame, center + Vector3(0, dy, -0.055), Vector3(width, 0.027, 0.02), "e1d3b4")
	var lettering := Label3D.new()
	lettering.text = caption
	lettering.font = preload("res://assets/fonts/barlow-condensed.ttf")
	lettering.font_size = 64
	lettering.pixel_size = scale_factor
	lettering.outline_size = 0
	lettering.modulate = Color("ffedc7")
	lettering.transform = frame * Transform3D(Basis(Vector3.UP, PI), center + Vector3(0, 0, -0.065))
	lettering.visibility_range_end = minf(_draw_distance, 90.0)
	add_child(lettering)


func _canopy(frame: Transform3D, length: float, paint: String) -> void:
	# Curva de lona continua con franjas tejidas y faldón al frente.
	if not _canopies.has(paint):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for stripe in 25:
			var color := Color(paint) if stripe % 2 == 0 else Color("f6e7c3")
			for segment in 10:
				for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
					var a := (segment + corner.y) * PI / 20.0
					surface.set_color(color)
					surface.set_normal(Vector3(0, cos(a), -sin(a)))
					surface.add_vertex(Vector3((stripe + corner.x) / 25.0 - 0.5, 2.40 + 0.55 * cos(a), -1.16 * sin(a)))
		var fabric := StandardMaterial3D.new()
		fabric.vertex_color_use_as_albedo = true
		fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
		fabric.roughness = 0.94
		surface.set_material(fabric)
		_canopies[paint] = surface.commit()
	var canopy: Mesh = _canopies[paint]
	if not _batches.has(canopy):
		_batches[canopy] = {"mesh": canopy, "material": null, "transforms": []}
	_batches[canopy].transforms.append(frame.scaled_local(Vector3(length, 1, 1)))


func _place_module(module_name: StringName, placement: Transform3D) -> void:
	for part: Dictionary in _modules[module_name]:
		var key: String = part.key
		if not _batches.has(key):
			_batches[key] = {"mesh": part.mesh, "material": part.material, "transforms": [], "far": _far_meshes.get(key) if part.detail else null}
		_batches[key].transforms.append(placement * part.transform)


func _flush_batches() -> void:
	for batch: Dictionary in _batches.values():
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = batch.mesh
		multimesh.instance_count = batch.transforms.size()
		for index in multimesh.instance_count:
			multimesh.set_instance_transform(index, batch.transforms[index])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		instance.material_override = batch.material
		if multimesh.mesh == _volume_mesh or multimesh.mesh in _canopies.values():
			instance.visibility_range_end = _draw_distance + 40.0
		else:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.visibility_range_end = _draw_distance
		instance.visibility_range_end_margin = 10.0
		add_child(instance)
		if batch.get("far") != null:
			# Cerca se dibuja la ventana completa y lejos la simplificada, con el mismo acomodo
			instance.set_meta("detail", "near")
			instance.visibility_range_end = minf(_draw_distance, WINDOW_DETAIL_RANGE)
			instance.visibility_range_end_margin = 0.0
			var far := MultiMesh.new()
			far.transform_format = MultiMesh.TRANSFORM_3D
			far.mesh = batch.far
			far.instance_count = multimesh.instance_count
			for index in far.instance_count:
				far.set_instance_transform(index, batch.transforms[index])
			var distant := MultiMeshInstance3D.new()
			distant.multimesh = far
			distant.material_override = batch.material
			distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			distant.set_meta("detail", "far")
			distant.visibility_range_begin = WINDOW_DETAIL_RANGE
			distant.visibility_range_end = _draw_distance
			distant.visibility_range_end_margin = 10.0
			distant.visible = _draw_distance > WINDOW_DETAIL_RANGE
			add_child(distant)
	_batches.clear()


func _box(size: Vector3, center: Vector3, material: Material, orientation: Basis = Basis.IDENTITY) -> void:
	# Las piezas de una manzana que comparten material se dibujan juntas.
	if not _batches.has(material):
		_batches[material] = {"mesh": _volume_mesh, "material": material, "transforms": []}
	_batches[material].transforms.append(Transform3D(orientation * Basis.from_scale(size), center))
