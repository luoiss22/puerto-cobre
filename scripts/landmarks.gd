class_name CityLandmarks
extends Node3D
## Monumentos y vida de puerto, con modelos CC0 de Poly Haven (assets/city/landmarks).
## En la bahía: un fuerte colonial armado con las piezas del kit modular, un galeón
## anclado, boyas y marcas. En el malecón: muelle de madera, cañones y una ballena
## de bronce. En cada parque: estatua sobre la fuente y un carrito de café.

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
	for index in parks.size():
		_park(parks[index], index)


func _bay(border: float) -> void:
	# El fuerte queda frente a La Aduana, como los fuertes de isla de los puertos coloniales
	_fort(Transform3D(Basis(Vector3.UP, deg_to_rad(12.0)), Vector3(border + 88.0, WATER_Y, -96.0)))
	var ship := _place("dutch_ship_medium", Transform3D(Basis(Vector3.UP, deg_to_rad(-62.0)), Vector3(border + 46.0, WATER_Y + 0.25, -8.0)))
	_far(ship, 0.0, true)
	for spot in [Vector3(border + 22.0, 0.0, -44.0), Vector3(border + 26.0, 0.0, -18.0), Vector3(border + 30.0, 0.0, 24.0), Vector3(border + 58.0, 0.0, -60.0)]:
		_far(_place("ocean_buoy", Transform3D(Basis(Vector3.UP, spot.z), Vector3(spot.x, WATER_Y + 0.35, spot.z))), 140.0, false)
	for spot in [Vector3(border + 64.0, 0.0, -70.0), Vector3(border + 64.0, 0.0, -122.0)]:
		_far(_place("lateral_sea_marker", Transform3D(Basis.IDENTITY, Vector3(spot.x, WATER_Y + 0.4, spot.z))), 220.0, true)


## Cuatro torres redondas unidas por muros gruesos, sobre una isla de piedra
func _fort(where: Transform3D) -> void:
	var fort := Node3D.new()
	fort.name = "FuerteDelCobre"
	fort.transform = where
	add_child(fort)
	var half := 23.0
	var island := MeshInstance3D.new()
	var rock := BoxMesh.new()
	rock.size = Vector3(half * 2.0 + 22.0, 1.6, half * 2.0 + 22.0)
	island.mesh = rock
	island.position = Vector3(0.0, -0.55, 0.0)
	island.material_override = _flat(STONE.darkened(0.12))
	fort.add_child(island)
	var tower := _piece("modular_fort_01", "modular_fort_01_tower_round")
	var wall := _piece("modular_fort_01", "modular_fort_01_wall_thick_straight_01")
	var walk := _piece("modular_fort_01", "modular_fort_01_wall_walkway_straight_01")
	var top := 0.25
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_mesh(fort, tower, Transform3D(Basis.IDENTITY, Vector3(sx * half, top, sz * half)), true)
	# Cada muro mide 14.56 m a lo largo de +Z y 4.17 m de grueso hacia +X desde su origen
	var thickness := 4.17
	var length := 14.56
	for side in [-1.0, 1.0]:
		for start in [-length, 0.0]:
			_mesh(fort, wall, Transform3D(Basis.IDENTITY, Vector3(side * half - thickness * 0.5, top, start)), true)
			var across := Basis(Vector3.UP, PI * 0.5)
			_mesh(fort, wall, Transform3D(across, Vector3(start, top, side * half + thickness * 0.5)), true)
		# Adarve por dentro del muro de cada lado este y oeste
		for start in [-length, 0.0]:
			_mesh(fort, walk, Transform3D(Basis.IDENTITY, Vector3(side * (half - thickness) - 1.7, top, start)), false)
	var flag := _flag_pole()
	flag.position = Vector3(half, top + 13.4, -half)
	fort.add_child(flag)


func _flag_pole() -> Node3D:
	var pole := Node3D.new()
	var stick := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.06
	cylinder.bottom_radius = 0.08
	cylinder.height = 6.0
	stick.mesh = cylinder
	stick.position.y = 3.0
	stick.material_override = _flat(Color("3a3a38"))
	pole.add_child(stick)
	var cloth := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 1.6)
	cloth.mesh = quad
	cloth.position = Vector3(1.32, 5.1, 0.0)
	var fabric := _flat(Color("c4622d"))
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.material_override = fabric
	pole.add_child(cloth)
	return pole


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
	# Cañones apuntando al mar entre las palmeras, lejos de las calles y de la rampa
	for z in [-126.0, -86.0, 74.0, 134.0, 174.0]:
		var base := Vector3(border - 3.2, 0.0, z)
		_plinth(Vector3(2.8, 0.35, 2.0), base, Color("9c8f7c"))
		_far(_place("cannon_01", Transform3D(Basis(Vector3.UP, PI * 0.5), base + Vector3(0.0, 0.35, 0.0))), 80.0, true)
	# Ballena de bronce en el centro del malecón
	var whale_spot := Vector3(border - 20.0, 0.0, 26.0)
	_plinth(Vector3(3.6, 1.4, 3.6), whale_spot, STONE)
	var whale := _place("bronze_whale_statue", Transform3D(Basis(Vector3.UP, PI * 0.25).scaled(Vector3.ONE * 3.2), whale_spot + Vector3(0.0, 1.4, 0.0)))
	_far(whale, 170.0, true)
	_label("BALLENA DEL MALECÓN", whale_spot + Vector3(0.0, 1.0, 1.85))


func _park(center: Vector2, index: int) -> void:
	# La fuente del parque (5 x 5 m, 0.57 m de alto) recibe un pedestal con la estatua
	var middle := Vector3(center.x, 0.57, center.y)
	_plinth(Vector3(1.3, 1.5, 1.3), middle, STONE.lightened(0.1))
	var statue := _place("gothic_statue", Transform3D(Basis(Vector3.UP, float(index) * 1.7).scaled(Vector3.ONE * 1.25), middle + Vector3(0.0, 1.5, 0.0)))
	_far(statue, 130.0, true)
	# Carrito de café junto a un sendero, con dos sillas de plástico
	var corner := Vector2(1.0 if index % 2 == 0 else -1.0, 1.0 if index % 3 == 0 else -1.0)
	var spot := Vector3(center.x + corner.x * 5.2, 0.14, center.y + corner.y * 9.5)
	var facing := 0.0 if corner.x > 0.0 else PI
	var cart := _place("CoffeeCart_01", Transform3D(Basis(Vector3.UP, facing + PI * 0.5), spot))
	_far(cart, 75.0, true)
	_box_collider(Vector3(1.2, 1.7, 2.2), spot + Vector3(0.0, 0.85, 0.0))
	for chair in [Vector3(2.0, 0.0, 1.2), Vector3(2.4, 0.0, -0.9)]:
		var place := spot + Vector3(chair.x * corner.x, 0.0, chair.z)
		_far(_place("plastic_monobloc_chair_01", Transform3D(Basis(Vector3.UP, facing + chair.z), place)), 50.0, false)


func _plinth(size: Vector3, base: Vector3, color: Color) -> void:
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	block.mesh = box
	block.position = base + Vector3(0.0, size.y * 0.5, 0.0)
	block.material_override = _flat(color)
	add_child(block)
	_box_collider(size, block.position)


func _label(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.006
	label.modulate = Color("f3e6c8")
	label.outline_modulate = Color("203e49")
	label.outline_size = 8
	label.position = at
	label.visibility_range_end = 45.0
	add_child(label)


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


## Malla de una pieza del kit, sin la posición que tiene en el catálogo de Poly Haven
func _piece(id: String, piece: String) -> Mesh:
	var key := id + "/" + piece
	if not _meshes.has(key):
		if not _scenes.has(id):
			_scenes[id] = load(ROOT % [id, id])
		var catalog: Node = _scenes[id].instantiate()
		var found := catalog.find_child(piece, true, false) as MeshInstance3D
		_meshes[key] = found.mesh if found != null else null
		catalog.free()
	return _meshes[key]


func _mesh(parent: Node3D, mesh: Mesh, where: Transform3D, shadows: bool) -> void:
	if mesh == null:
		return
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = where
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
