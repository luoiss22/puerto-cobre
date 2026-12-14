class_name CityLandmarks
extends Node3D
## Vida de puerto y mobiliario de plaza, con modelos CC0 de Poly Haven (assets/city/landmarks).
## En la bahía: boyas y marcas del canal. En el malecón: muelle de madera y bancas con botes
## mirando al mar. En cada plaza: fuente redonda, bancas, botes, macetas, un gabinete de luz
## y un carrito de café con mesitas.

const ROOT := "res://assets/city/landmarks/%s/%s.gltf"
## Nivel del agua: la caja del mar está en y = -0.5 con 0.15 de alto
const WATER_Y := -0.425
const STONE := Color("b9a585")

var _scenes := {}
var _meshes := {}


func build(parks: Array[Vector2]) -> void:
	var border := CityGrid.border()
	_bay(border)
	_waterfront(border)
	var armory_park := -1
	for index in parks.size():
		if armory_park < 0 or parks[index].length() < parks[armory_park].length():
			armory_park = index
	for index in parks.size():
		_park(parks[index], index, index == armory_park)


func _bay(border: float) -> void:
	for spot in [Vector3(border + 22.0, 0.0, -44.0), Vector3(border + 26.0, 0.0, -18.0), Vector3(border + 30.0, 0.0, 24.0), Vector3(border + 58.0, 0.0, -60.0)]:
		_far(_place("ocean_buoy", Transform3D(Basis(Vector3.UP, spot.z), Vector3(spot.x, WATER_Y + 0.35, spot.z))), 140.0, false)
	for spot in [Vector3(border + 64.0, 0.0, -70.0), Vector3(border + 64.0, 0.0, -122.0)]:
		_far(_place("lateral_sea_marker", Transform3D(Basis.IDENTITY, Vector3(spot.x, WATER_Y + 0.4, spot.z))), 220.0, true)


func _waterfront(border: float) -> void:
	# Muelle que sale del muro del malecón hacia el mar, entre la calle 0 y la -52
	var pier_z := -30.0
	# El tramo mide de +7.5 a -12 m en su eje Z; girado, el extremo de tierra toca el muro
	var pier := _place("modular_wooden_pier", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(border + 7.6, -1.55, pier_z)))
	_far(pier, 160.0, true)
	for spot in [Vector3(border + 0.62, 0.75, pier_z - 4.0), Vector3(border + 0.62, 0.75, pier_z + 4.0)]:
		_far(_place("lifebuoy", Transform3D(Basis(Vector3.UP, PI * 0.5), spot)), 70.0, false)
	for offset in [Vector3(6.0, 0.0, 0.7), Vector3(6.6, 0.0, -0.4), Vector3(15.0, 0.0, 0.6)]:
		_far(_place("barrel_03", Transform3D(Basis(Vector3.UP, offset.x), Vector3(border + offset.x, 1.06, pier_z + offset.z))), 70.0, false)
	# Bancas del malecón mirando al mar, cada una con su bote, entre las palmeras y lejos de las calles
	var to_sea := Basis(Vector3.UP, PI * 0.5)
	for z: float in [-126.0, -86.0, 20.0, 32.0, 74.0, 134.0, 174.0]:
		_bench(Transform3D(to_sea, Vector3(border - 3.4, 0.0, z)))
		_bin(Transform3D(to_sea, Vector3(border - 3.6, 0.0, z + 1.9)), int(z) % 3 == 0)


## Plaza de barrio: fuente redonda al centro, bancas junto a los andadores, botes, macetas,
## un gabinete de luz en la esquina y un carrito de café con mesitas
func _park(center: Vector2, index: int, armory: bool) -> void:
	# Pasto y andadores quedan a 0.14 m sobre la calle
	var middle := Vector3(center.x, 0.14, center.y)
	_fountain(middle)
	# Cuatro brazos del andador; el del sur de la plaza de la armería queda libre para el puesto
	var arms: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
	for arm in arms:
		if armory and arm == Vector3.BACK:
			continue
		var across := Vector3(-arm.z, 0.0, arm.x)
		for side: float in [-1.0, 1.0]:
			var along := 8.5 if side > 0.0 else 11.5
			var spot: Vector3 = middle + arm * along + across * side * 2.7
			# La banca mira hacia el andador
			var facing := Basis.looking_at(across * side, Vector3.UP)
			_bench(Transform3D(facing, spot))
			if side > 0.0:
				_bin(Transform3D(facing, spot + arm * 1.9), (index + int(along)) % 2 == 0)
	for corner: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		_pot(middle + corner * 4.2)
	_far(_place("utility_box_02", Transform3D(Basis(Vector3.UP, PI * 0.5), middle + Vector3(14.4, 0.0, -12.5))), 60.0, false)
	_box_collider(Vector3(0.5, 1.12, 0.95), middle + Vector3(14.4, 0.56, -12.5))
	# Carrito de café junto a un sendero, con sillas de plástico y una mesita
	var corner := Vector2(1.0 if index % 2 == 0 else -1.0, 1.0 if index % 3 == 0 else -1.0)
	var spot := Vector3(center.x + corner.x * 5.2, 0.14, center.y + corner.y * 9.5)
	var facing := 0.0 if corner.x > 0.0 else PI
	var cart := _place("CoffeeCart_01", Transform3D(Basis(Vector3.UP, facing + PI * 0.5), spot))
	_far(cart, 75.0, true)
	_box_collider(Vector3(1.2, 1.7, 2.2), spot + Vector3(0.0, 0.85, 0.0))
	for chair in [Vector3(2.0, 0.0, 1.2), Vector3(2.4, 0.0, -0.9)]:
		var place := spot + Vector3(chair.x * corner.x, 0.0, chair.z)
		_far(_place("plastic_monobloc_chair_01", Transform3D(Basis(Vector3.UP, facing + chair.z), place)), 50.0, false)
	var table := spot + Vector3(3.9 * corner.x, 0.0, 0.2)
	_far(_place("outdoor_table_chair_set_01", Transform3D(Basis(Vector3.UP, facing), table)), 50.0, false)


## Fuente de plaza: pileta redonda de cantera con una copa de dos niveles
func _fountain(base: Vector3) -> void:
	var stone := _flat(STONE.lightened(0.08))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("4f98a6")
	water.roughness = 0.08
	water.metallic_specular = 0.9
	_cylinder(base, 3.05, 3.1, 0.3, stone)
	_cylinder(base + Vector3.UP * 0.3, 2.9, 2.9, 0.12, water)
	# Borde redondeado de la pileta, a la altura de una banca
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.78
	torus.outer_radius = 3.18
	torus.rings = 40
	torus.ring_segments = 8
	rim.mesh = torus
	rim.material_override = stone
	rim.position = base + Vector3.UP * 0.36
	rim.scale = Vector3(1.0, 1.0, 1.0)
	rim.visibility_range_end = 150.0
	add_child(rim)
	_cylinder(base, 0.32, 0.42, 1.35, stone)
	_cylinder(base + Vector3.UP * 1.35, 1.15, 0.45, 0.28, stone)
	_cylinder(base + Vector3.UP * 1.6, 1.0, 1.0, 0.03, water)
	_cylinder(base + Vector3.UP * 1.6, 0.16, 0.22, 0.6, stone)
	_cylinder(base + Vector3.UP * 2.2, 0.55, 0.25, 0.18, stone)
	_cylinder(base + Vector3.UP * 2.36, 0.46, 0.46, 0.02, water)
	var body := StaticBody3D.new()
	body.position = base + Vector3.UP * 0.4
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 3.1
	cylinder.height = 0.8
	shape.shape = cylinder
	body.add_child(shape)
	add_child(body)


func _cylinder(base: Vector3, top: float, bottom: float, height: float, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 28
	mesh.rings = 1
	instance.mesh = mesh
	instance.material_override = material
	instance.position = base + Vector3.UP * height * 0.5
	instance.visibility_range_end = 150.0
	add_child(instance)


## Banca de calle del kit modular, armada con respaldo y dos descansabrazos (2.4 m)
func _bench(where: Transform3D) -> void:
	var parts := ["legs_single", "legs_double", "seat", "seat_back", "back_support_r", "back_support_l", "arm_rest_01", "arm_rest_02", "crossbar"]
	_kit_mesh("modular_street_seating", parts, Vector3(1.16, 0.0, 0.0), 1.0, where, 55.0)
	_box_collider_at(Vector3(2.4, 0.9, 0.75), where, Vector3(0.0, 0.45, -0.05))


func _bin(where: Transform3D, rusty: bool) -> void:
	var parts := ["metal_trash_can_rust", "metal_trash_can_rust_handle_left", "metal_trash_can_rust_handle_right"] if rusty else ["metal_trash_can", "metal_trash_can_handle_left", "metal_trash_can_handle_right"]
	_kit_mesh("metal_trash_can", parts, Vector3(0.5 if rusty else -0.5, 0.0, 0.0), 1.0, where, 45.0)
	_box_collider_at(Vector3(0.6, 0.92, 0.6), where, Vector3(0.0, 0.46, 0.0))


## Maceta de barro grande con un arbusto
func _pot(base: Vector3) -> void:
	_kit_mesh("planter_pot_clay", ["planter_pot_clay"], Vector3.ZERO, 3.4, Transform3D(Basis.IDENTITY, base), 60.0)
	var bush := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 0.8
	sphere.radial_segments = 12
	sphere.rings = 6
	bush.mesh = sphere
	bush.material_override = _flat(Color("4c6e35"))
	bush.position = base + Vector3.UP * 0.86
	bush.visibility_range_end = 60.0
	add_child(bush)
	_box_collider(Vector3(0.9, 0.75, 0.9), base + Vector3.UP * 0.37)


## Junta en una sola malla las piezas pedidas de un modelo (una superficie por material),
## así cada banca o bote son pocas llamadas de dibujo
func _kit_mesh(id: String, parts: Array, offset: Vector3, scale: float, where: Transform3D, distance: float) -> void:
	var key := id + ":" + ",".join(parts) + ":" + str(offset) + ":" + str(scale)
	if not _meshes.has(key):
		if not _scenes.has(id):
			_scenes[id] = load(ROOT % [id, id])
		var catalog: Node3D = _scenes[id].instantiate()
		var tools := {}
		for node: MeshInstance3D in catalog.find_children("*", "MeshInstance3D", true, false):
			if not parts.has(String(node.name)):
				continue
			var local := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), offset * scale) * _relative(catalog, node)
			for surface in node.mesh.get_surface_count():
				var material := node.get_active_material(surface)
				if not tools.has(material):
					var tool := SurfaceTool.new()
					tool.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[material] = tool
				tools[material].append_from(node.mesh, surface, local)
		var merged := ArrayMesh.new()
		for material in tools:
			tools[material].set_material(material)
			tools[material].commit(merged)
		catalog.free()
		_meshes[key] = merged
	var instance := MeshInstance3D.new()
	instance.mesh = _meshes[key]
	instance.transform = where
	instance.visibility_range_end = distance
	instance.visibility_range_end_margin = 5.0
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _relative(root: Node3D, node: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent() as Node3D
	while parent != null and parent != root:
		result = parent.transform * result
		parent = parent.get_parent() as Node3D
	return result


func _box_collider_at(size: Vector3, where: Transform3D, local: Vector3) -> void:
	var body := StaticBody3D.new()
	body.transform = Transform3D(where.basis, where * local)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _box_collider(size: Vector3, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _place(id: String, where: Transform3D) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(ROOT % [id, id])
	var node: Node3D = _scenes[id].instantiate()
	node.transform = where
	add_child(node)
	return node


## Distancia de dibujo y sombras de un modelo. 0 es sin límite
func _far(node: Node3D, distance: float, shadows: bool) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = distance
		mesh.visibility_range_end_margin = 6.0 if distance > 0.0 else 0.0
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
