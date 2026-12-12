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

var _library: Node3D
var _modules: Dictionary = {}
var _batches: Dictionary = {}
var _roof_material := StandardMaterial3D.new()
var _interior_material := StandardMaterial3D.new()


func _ready() -> void:
	_library = MODULE_LIBRARY.instantiate()
	add_child(_library)
	_library.visible = false
	for module in _library.find_child("BuildingModules", true, false).get_children():
		_modules[StringName(module.name)] = module
	_roof_material.albedo_color = Color("777d78")
	_roof_material.roughness = 0.95
	_interior_material.albedo_color = Color("343a3b")
	_interior_material.roughness = 1.0
	var index := 0
	for center_x in [-26.0, 26.0]:
		for center_z in [-26.0, 26.0]:
			for dx in [-8.0, 8.0]:
				for dz in [-8.0, 8.0]:
					_add_building(STYLES[index % STYLES.size()], Vector3(center_x + dx, 0.0, center_z + dz))
					index += 1
	_flush_batches()


func _add_building(style: BuildingStyle, location: Vector3) -> void:
	var width := float(style.columns) * 3.0
	var depth := float(style.depth_columns) * 3.0
	var height := float(style.floors) * 3.0
	var body := StaticBody3D.new()
	body.name = style.title.validate_node_name()
	body.position = location
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, depth)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height * 0.5
	body.add_child(collider)
	_box(body, Vector3(width - 0.45, height - 0.3, depth - 0.45), Vector3(0, height * 0.5, 0), _interior_material)
	_box(body, Vector3(width + 0.15, 0.20, depth + 0.15), Vector3(0, height + 0.1, 0), _roof_material)
	var origins: Array[Vector3] = [Vector3(-width/2, 0, -depth/2), Vector3(width/2, 0, -depth/2), Vector3(width/2, 0, depth/2), Vector3(-width/2, 0, depth/2)]
	var headings: Array[float] = [0.0, -PI/2, PI, PI/2]
	var entrance_side := 0 if location.z > 0.0 else 2
	for side in range(4):
		var face_basis := Basis(Vector3.UP, headings[side])
		var columns := style.columns if side % 2 == 0 else style.depth_columns
		for floor_index in range(style.floors):
			var column := 0
			while column < columns:
				var module_name := style.window_module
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
	if style.floors <= 3:
		var sign_label := Label3D.new()
		sign_label.text = style.title
		sign_label.font = preload("res://assets/fonts/barlow-condensed.ttf")
		sign_label.font_size = 64
		sign_label.pixel_size = 0.009
		sign_label.outline_size = 12
		sign_label.modulate = Color("f1dab0")
		sign_label.outline_modulate = Color("233d43")
		sign_label.rotation.y = headings[entrance_side] + PI
		sign_label.position = location + Vector3(0, height + 0.55, -depth/2 - 0.05 if entrance_side == 0 else depth/2 + 0.05)
		add_child(sign_label)


func _place_module(module_name: StringName, placement: Transform3D) -> void:
	var prototype: Node3D = _modules[module_name]
	for part: MeshInstance3D in prototype.find_children("*", "MeshInstance3D", true, false):
		var key := part.mesh.get_instance_id()
		if not _batches.has(key):
			_batches[key] = {"mesh": part.mesh, "material": part.material_override, "transforms": []}
		var relative := prototype.global_transform.affine_inverse() * part.global_transform
		_batches[key].transforms.append(placement * relative)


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
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	_batches.clear()


func _box(parent: Node3D, size: Vector3, center: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var geometry := BoxMesh.new()
	geometry.size = size
	instance.mesh = geometry
	instance.material_override = material
	instance.position = center
	parent.add_child(instance)
