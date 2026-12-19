class_name CityBuildings
extends "res://scripts/facade_layout.gd"


class CityBlock:
	var center: Vector2
	var facades: Array[Facade] = []
	## Altura de la planta baja de cada edificio, en el mismo orden que facades
	var floors: Array[float] = []
	var exterior: MeshInstance3D
	var detail: Node3D


const ATLAS: Texture2D = preload("res://assets/city/facades.png")
const PREFETCH := 24.0
const UNLOAD_MARGIN := 22.0
const SWITCH_MARGIN := 3.0
var _blocks: Array[CityBlock] = []
var _last_focus := Vector2.INF
var _pending := false
var _colliders: Dictionary[Vector3, BoxShape3D] = {}
var _solid_material := StandardMaterial3D.new()
var _flat_material := StandardMaterial3D.new()
var _draw_distance: float
var _detail_range: float


func build(blocks: Array[Vector2]) -> void:
	add_to_group("city_buildings")
	_prepare_modules()
	_flat_material.albedo_texture = ATLAS
	_flat_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_flat_material.texture_repeat = false
	_flat_material.roughness = 0.92
	_solid_material.vertex_color_use_as_albedo = true
	_solid_material.vertex_color_is_srgb = true
	_solid_material.roughness = 0.95
	_update_ranges()
	var generator := RandomNumberGenerator.new()
	generator.seed = Ajustes.entero("mapa", "semilla") + 101
	var plans: Dictionary[Vector2i, Facade] = {}
	for center in blocks:
		# Cada zona usa su propia mezcla de edificios de la biblioteca.
		var styles := PackedInt32Array([0, 4, 6, 7, 7])
		if center.x < -156.0:
			styles = PackedInt32Array([0, 2, 6, 6, 7])
		elif center.x > 208.0:
			styles = PackedInt32Array([0, 0, 2, 2, 4])
		elif center.y < -104.0:
			styles = PackedInt32Array([1, 3, 3, 4, 5])
		elif center.y > 156.0:
			styles = PackedInt32Array([0, 1, 1, 6, 7])
		var block := CityBlock.new()
		block.center = center
		_blocks.append(block)
		var solids: Array[Transform3D] = []
		var colors: Array[Color] = []
		for dx: float in [-8.0, 8.0]:
			for dz: float in [-8.0, 8.0]:
				var style_id := styles[generator.randi() % styles.size()]
				var style := STYLES[style_id]
				var key := Vector2i(style_id, block.facades.size())
				if not plans.has(key):
					_plan = Facade.new()
					_plan_facade(style, dx, dz)
					plans[key] = _plan
				block.facades.append(plans[key])
				var location := Vector3(center.x + dx, 0.0, center.y + dz)
				var footing := _footing(style, location)
				block.floors.append(footing.y)
				_add_structure(style, location + Vector3.UP * footing.y, solids, colors, footing.x)
		_add_solids(solids, colors)
	_plan = null
	_modules.clear()
	_colliders.clear()
	call_deferred("_stream", true)


func _process(_delta: float) -> void:
	_stream(false)


func _stream(initial: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var view := to_local(camera.global_position)
	var focus := Vector2(view.x, view.z)
	var moved := focus.distance_squared_to(_last_focus)
	if not initial and not _pending and moved < 2.0 * 2.0:
		return
	var jumped := moved > CityGrid.PITCH * CityGrid.PITCH
	_last_focus = focus
	var exterior_range := _draw_distance if _draw_distance > 0.0 else INF
	var next_block: CityBlock
	var next_detail := false
	var best := INF
	for block in _blocks:
		var offset := block.center - focus
		var distance := offset.length()
		var gap := (offset.abs() - Vector2.ONE * (CityGrid.BLOCK_SIZE * 0.5)).max(Vector2.ZERO).length()
		if block.detail != null and distance > _detail_range + PREFETCH + UNLOAD_MARGIN:
			block.detail.queue_free()
			block.detail = null
			block.exterior.visible = true
		if block.exterior != null and gap > exterior_range + PREFETCH + UNLOAD_MARGIN:
			block.exterior.queue_free()
			block.exterior = null
		# Tras un salto de posición, preparar las calles inmediatas en el mismo cuadro.
		if initial or (jumped and gap < CityGrid.PITCH):
			if block.exterior == null and gap <= exterior_range + 10.0:
				_load_exterior(block)
			if block.detail == null and distance <= _detail_range + SWITCH_MARGIN:
				_load_detail(block)
		if block.detail != null:
			_select_layer(block, distance)
			continue
		var detail := block.exterior != null
		var remaining := distance - _detail_range if detail else gap - exterior_range
		if remaining <= PREFETCH and (next_block == null or remaining < best):
			best = remaining
			next_block = block
			next_detail = detail
	_pending = next_block != null
	if next_block != null:
		if next_detail:
			_load_detail(next_block)
			_select_layer(next_block, next_block.center.distance_to(focus))
		else:
			_load_exterior(next_block)


# Un único cambio para toda la manzana mantiene juntos muros, cristales y letreros.
func _select_layer(block: CityBlock, distance: float) -> void:
	var threshold := _detail_range + (SWITCH_MARGIN if block.detail.visible else -SWITCH_MARGIN)
	var close := distance <= threshold
	block.detail.visible = close
	block.exterior.visible = not close


func _update_ranges() -> void:
	_draw_distance = maxf(0.0, Ajustes.num("mapa", "distancia_dibujo"))
	match Ajustes.profile:
		Ajustes.Profile.NORMAL:
			_detail_range = 75.0
		Ajustes.Profile.BALANCED:
			_detail_range = 58.0
		Ajustes.Profile.PERFORMANCE:
			_draw_distance = minf(_draw_distance, 145.0) if _draw_distance > 0.0 else 145.0
			_detail_range = 44.0
	if _draw_distance > 0.0:
		_detail_range = minf(_detail_range, _draw_distance)


func refresh_draw_distance() -> void:
	_update_ranges()
	for node in get_children():
		if node is MultiMeshInstance3D:
			node.visibility_range_end = _solid_range()
	for block in _blocks:
		if block.exterior != null:
			block.exterior.visibility_range_end = _draw_distance
		if block.detail != null:
			_select_layer(block, block.center.distance_to(_last_focus))
	_pending = true


func _solid_range() -> float:
	return _draw_distance + 40.0 if _draw_distance > 0.0 else 0.0


## Suelo más bajo (x) y más alto (y) bajo la planta de un edificio, sobre la banqueta.
## El edificio se apoya en el más alto y un zócalo cubre la diferencia
func _footing(style: BuildingStyle, location: Vector3) -> Vector2:
	var half := Vector2(float(style.columns), float(style.depth_columns)) * 1.5
	var lowest := INF
	var highest := -INF
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			var y := CityGrid.ground_y(location.x + sx * half.x, location.z + sz * half.y) + CityGrid.SIDEWALK_Y
			lowest = minf(lowest, y)
			highest = maxf(highest, y)
	return Vector2(lowest, highest)


func _add_structure(style: BuildingStyle, location: Vector3, solids: Array[Transform3D], colors: Array[Color], ground_low: float) -> void:
	var width := float(style.columns) * 3.0
	var depth := float(style.depth_columns) * 3.0
	var height := float(style.floors) * 3.0
	# Zócalo de concreto desde el punto más bajo del terreno hasta la planta baja
	var plinth := location.y - ground_low + 0.3
	solids.append(Transform3D(Basis.from_scale(Vector3(width + 0.3, plinth, depth + 0.3)), Vector3(location.x, location.y - plinth * 0.5 + 0.02, location.z)))
	colors.append(Color("8d877c"))
	var body := StaticBody3D.new()
	body.name = style.title.validate_node_name()
	body.position = location
	add_child(body)
	# La colisión baja hasta el suelo para que el zócalo también sea macizo
	var below := snappedf(plinth, 0.1)
	var size := Vector3(width + 0.2, height + 0.2 + below, depth + 0.2)
	if not _colliders.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_colliders[size] = shape
	var collider := CollisionShape3D.new()
	collider.shape = _colliders[size]
	collider.position.y = (height + 0.2 - below) * 0.5
	body.add_child(collider)
	# El volumen del edificio tapa lo que está detrás: Godot deja de dibujar las manzanas ocultas
	var occluder := OccluderInstance3D.new()
	var block := BoxOccluder3D.new()
	block.size = Vector3(width - 0.5, height - 0.2, depth - 0.5)
	occluder.occluder = block
	occluder.position = location + Vector3.UP * (height * 0.5)
	add_child(occluder)
	var inside := Vector3(width - 0.45, height - 0.3, depth - 0.45)
	var roof := Vector3(width + 0.15, 0.20, depth + 0.15)
	solids.append(Transform3D(Basis.from_scale(inside), location + Vector3.UP * (height * 0.5)))
	colors.append(Color("343a3b"))
	solids.append(Transform3D(Basis.from_scale(roof), location + Vector3.UP * (height + 0.1)))
	colors.append(Color("777d78"))


func _add_solids(placements: Array[Transform3D], colors: Array[Color]) -> void:
	var instance := MeshLod.batch(_volume_mesh, placements, Transform3D.IDENTITY, colors)
	instance.material_override = _solid_material
	instance.visibility_range_end_margin = 10.0
	instance.visibility_range_end = _solid_range()
	add_child(instance)


func _load_exterior(block: CityBlock) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_flat_material)
	for index in block.facades.size():
		for side in block.facades[index].sides:
			_add_quad(surface, side, block.floors[index])
	var exterior := MeshInstance3D.new()
	exterior.mesh = surface.commit()
	exterior.position = Vector3(block.center.x, 0.0, block.center.y)
	exterior.visibility_range_end = _draw_distance
	exterior.visibility_range_end_margin = 10.0
	exterior.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.exterior = exterior
	add_child(exterior)
	exterior.reset_physics_interpolation()


func _add_quad(surface: SurfaceTool, side: Dictionary, floor_y: float) -> void:
	var frame: Transform3D = side.frame
	var tile: Vector2 = side.tile
	var size := Vector2(side.width, side.height)
	var atlas_size := ATLAS.get_size()
	var start := (tile * TILE + Vector2.ONE * (BORDER + 0.5)) / atlas_size
	var span := Vector2.ONE * (TILE - BORDER * 2 - 1) / atlas_size
	# La cámara del horneado mira hacia +Z. Su derecha corresponde al eje -X local.
	surface.set_normal(-frame.basis.z)
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		surface.set_uv(start + (Vector2.ONE - corner) * span)
		surface.add_vertex(frame * Vector3(corner.x * size.x, corner.y * size.y, 0.0) + Vector3.UP * floor_y)


func _load_detail(block: CityBlock) -> void:
	var layer := Node3D.new()
	layer.position = Vector3(block.center.x, 0.0, block.center.y)
	var batches := {}
	for index in block.facades.size():
		var plan := block.facades[index]
		# Los planos se comparten entre manzanas; la altura de cada edificio se suma aquí
		var lift := Vector3.UP * block.floors[index]
		for sign_data in plan.signs:
			_add_lettering(layer, sign_data, lift)
		for key in plan.batches:
			var part: Dictionary = plan.batches[key]
			if not batches.has(key):
				batches[key] = {"mesh": part.mesh, "material": part.material, "transforms": [], "colors": []}
			for placement: Transform3D in part.transforms:
				batches[key].transforms.append(placement.translated(lift))
			batches[key].colors.append_array(part.colors)
	for batch: Dictionary in batches.values():
		var instance := MeshLod.batch(batch.mesh, batch.transforms, Transform3D.IDENTITY, batch.colors)
		instance.material_override = batch.material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.add_child(instance)
	block.detail = layer
	add_child(layer)
	layer.reset_physics_interpolation()
