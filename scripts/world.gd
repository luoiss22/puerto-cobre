extends Node3D

const ROADS: Array[float] = [-52.0, 0.0, 52.0]
const SURFACE_SHADER: Shader = preload("res://shaders/surface.gdshader")
var _materials: Dictionary = {}
var _instances: Dictionary = {}


func _ready() -> void:
	_solid_box(Vector3(188.0, 1.0, 188.0), Vector3(0.0, -0.5, 0.0), Color("b6a38a"))
	for road in ROADS:
		_box(Vector3(14.0, 0.04, 184.0), Vector3(road, 0.02, 0.0), Color("3c494d"), self)
		_box(Vector3(184.0, 0.04, 14.0), Vector3(0.0, 0.025, road), Color("3c494d"), self)
		for step in range(-88, 89, 9):
			var near_crossing := false
			for crossing in ROADS:
				if absf(step - crossing) < 11.0:
					near_crossing = true
			if not near_crossing:
				_box(Vector3(0.15, 0.03, 3.0), Vector3(road, 0.055, step), Color("e6c786"), self)
				_box(Vector3(3.0, 0.03, 0.15), Vector3(step, 0.06, road), Color("e6c786"), self)
	for center_x in [-26.0, 26.0]:
		for center_z in [-26.0, 26.0]:
			_box(Vector3(37.0, 0.14, 37.0), Vector3(center_x, 0.055, center_z), Color("d2bfa1"), self)
	add_child(CityBuildings.new())
	for side in [-1.0, 1.0]:
		_solid_box(Vector3(1.0, 1.5, 184.0), Vector3(side * 92.0, 0.75, 0.0), Color("a6a090"))
		_solid_box(Vector3(184.0, 1.5, 1.0), Vector3(0.0, 0.75, side * 92.0), Color("a6a090"))
	for z in range(-80, 81, 20):
		_palm(Vector3(84.0, 0.0, z))
		_palm(Vector3(-78.0, 0.0, z))
	_box(Vector3(280.0, 0.15, 500.0), Vector3(234.0, -0.5, 0.0), Color("478e9a"), self)
	for index in range(9):
		var mountain := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 32.0
		shape.height = 64.0
		shape.radial_segments = 5
		shape.rings = 6
		mountain.mesh = shape
		mountain.material_override = _material(Color("889693"))
		mountain.position = Vector3(-140.0 + index * 34.0, -6.0, -145.0)
		mountain.scale = Vector3(1.3, 0.45 + float(index % 3) * 0.08, 1.0)
		add_child(mountain)
	var welcome := Label3D.new()
	welcome.text = "PUERTO COBRE\nEL MALECÓN"
	welcome.font_size = 64
	welcome.pixel_size = 0.018
	welcome.modulate = Color("fff0d4")
	welcome.outline_modulate = Color("203e49")
	welcome.outline_size = 12
	welcome.position = Vector3(0.0, 5.5, -86.0)
	add_child(welcome)
	_flush_geometry()
	_populate_sidewalks()


func _populate_sidewalks() -> void:
	var outfit := 0
	for center_x in [-26.0, 26.0]:
		for center_z in [-26.0, 26.0]:
			var route := PackedVector3Array([
				Vector3(center_x - 17.2, 0.05, center_z - 17.2),
				Vector3(center_x + 17.2, 0.05, center_z - 17.2),
				Vector3(center_x + 17.2, 0.05, center_z + 17.2),
				Vector3(center_x - 17.2, 0.05, center_z + 17.2),
			])
			for index in range(6):
				var pedestrian := Pedestrian.new()
				pedestrian.route = route
				pedestrian.start_segment = index % 4
				pedestrian.start_fraction = 0.25 if index < 4 else 0.72
				pedestrian.outfit = outfit
				outfit += 1
				add_child(pedestrian)


func _palm(base: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_shape := CylinderMesh.new()
	trunk_shape.top_radius = 0.18
	trunk_shape.bottom_radius = 0.35
	trunk_shape.height = 6.5
	trunk_shape.radial_segments = 6
	trunk.mesh = trunk_shape
	trunk.material_override = _material(Color("8f745c"))
	trunk.position = base + Vector3.UP * 3.25
	add_child(trunk)
	for index in range(6):
		var angle := float(index) * TAU / 6.0
		_box(Vector3(0.8, 0.15, 3.8), base + Vector3(sin(angle) * 1.3, 6.5, cos(angle) * 1.3), Color("537f68"), self, Vector3(0.2, angle, 0.0))


func _solid_box(size: Vector3, center: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = center
	add_child(body)
	_box(size, Vector3.ZERO, color, body)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)


func _box(size: Vector3, center: Vector3, color: Color, parent: Node3D, angles: Vector3 = Vector3.ZERO) -> void:
	if not _instances.has(color):
		_instances[color] = []
	var local := Transform3D(Basis.from_euler(angles).scaled(size), center)
	var placement := global_transform.affine_inverse() * parent.global_transform * local
	_instances[color].append(placement)


func _flush_geometry() -> void:
	var unit_box := BoxMesh.new()
	for color: Color in _instances:
		var placements: Array = _instances[color]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = unit_box
		batch.instance_count = placements.size()
		for index in placements.size():
			batch.set_instance_transform(index, placements[index])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.material_override = _material(color)
		add_child(instance)
	_instances.clear()


func _material(color: Color) -> ShaderMaterial:
	if not _materials.has(color):
		var material := ShaderMaterial.new()
		material.shader = SURFACE_SHADER
		material.set_shader_parameter("base_color", color)
		material.set_shader_parameter("asphalt", color == Color("3c494d"))
		_materials[color] = material
	return _materials[color]
