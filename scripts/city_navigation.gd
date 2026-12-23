class_name CityNavigation
extends NavigationRegion3D

var is_ready: bool = false
## Caja de horneado. Vacía, toma la ciudad completa; Isla Plata hornea la suya aparte
var bounds := AABB()
var _mesh := NavigationMesh.new()
var _source := NavigationMeshSourceGeometryData3D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if bounds.size == Vector3.ZERO:
		add_to_group("city_navigation")
	_mesh.cell_size = 0.5
	_mesh.cell_height = 0.25
	_mesh.agent_radius = 0.5
	_mesh.agent_height = 2.0
	_mesh.agent_max_climb = 0.25
	# Las islas sueltas de menos de 36 m² (azoteas chicas, techos de contenedor) no llevan a ningún
	# lado y agotan los 65 mil vértices que admite una sola malla
	_mesh.region_min_size = 12.0
	_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_mesh.geometry_collision_mask = 1
	var border := CityGrid.border()
	# Incluir las cimas transitables y el espacio libre sobre la cabeza del agente.
	var height := CityGrid.MAX_GROUND_Y + _mesh.agent_height + 2.0
	_mesh.filter_baking_aabb = AABB(Vector3(-border, -1.0, -border), Vector3(border * 2.0, height, border * 2.0)) if bounds.size == Vector3.ZERO else bounds
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, _mesh.cell_size)
	call_deferred("_bake")


func _bake() -> void:
	NavigationServer3D.parse_source_geometry_data(_mesh, _source, get_parent())
	NavigationServer3D.bake_from_source_geometry_data_async(_mesh, _source, _on_baked)


func _on_baked() -> void:
	navigation_mesh = _mesh
	# La región debe sincronizarse con el mapa antes de pedir caminos
	await get_tree().physics_frame
	await get_tree().physics_frame
	is_ready = _mesh.get_polygon_count() > 0
	_source = null
