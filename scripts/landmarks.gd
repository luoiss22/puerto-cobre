class_name CityLandmarks
extends Node3D
## Mobiliario de plaza, con modelos CC0 de Poly Haven (assets/city/landmarks).
## En el malecón: bancas con botes junto al muro. En cada plaza: fuente redonda, bancas,
## botes, macetas, un gabinete de luz y un carrito de café con mesitas.

const Asientos := preload("res://scripts/asientos.gd")
const ROOT := "res://assets/city/landmarks/%s/%s.gltf"
const STONE := Color("b9a585")

var _scenes := {}
var _meshes := {}
## Árboles, setos y flores de los parques (modelos horneados en kits.res)
var _kits := KitBatch.new()
## Juegos, canchas y pérgolas de los parques
var _geo := GeoBatch.new()
const SHADE_TREES := ["fresno_4", "fresno_4", "tabachin_3"]
## Los árboles van aparte, en cuadros grandes, para que los parques se vean verdes desde lejos
var _sombra := KitBatch.new()
var _focos: Array[Vector3] = []


func build(parks: Array[Vector2]) -> void:
	_waterfront(CityGrid.border())
	var armory_park := -1
	for index in parks.size():
		if armory_park < 0 or parks[index].length() < parks[armory_park].length():
			armory_park = index
	for index in parks.size():
		_park(parks[index], index, index == armory_park)
		# Godot mide la distancia al centro de la malla. Cada parque necesita
		# su propio centro para que los juegos cercanos sigan visibles.
		_geo.commit(self, 140.0)
	_kits.commit(self, 95.0, 160.0)
	_sombra.sector_size = 420.0
	_sombra.commit(self, 330.0, 330.0)
	# Plata se arma después de los parques
	_alumbrar.call_deferred()


## Fuera del muro ya no hay nada: el mar, el muelle y las boyas se quitaron
func _waterfront(border: float) -> void:
	# Bancas del malecón junto al muro, cada una con su bote, entre las palmeras y lejos de las calles
	if Costa.activa():
		return
	var to_wall := Basis(Vector3.UP, PI * 0.5)
	for z: float in [-126.0, -86.0, 20.0, 32.0, 74.0, 134.0, 174.0]:
		_bench(Transform3D(to_wall, CityGrid.lift(Vector3(border - 3.4, 0.0, z))))
		_bin(Transform3D(to_wall, CityGrid.lift(Vector3(border - 3.6, 0.0, z + 1.9))), int(z) % 3 == 0)


func _alumbrar() -> void:
	var plata := get_node_or_null("../Isla/Plata")
	if plata == null:
		return
	for at in _focos:
		var foco := OmniLight3D.new()
		foco.position = at
		foco.light_color = Color(1.0, 0.78, 0.48)
		foco.omni_range = 15.0
		foco.light_energy = 2.0
		foco.distance_fade_enabled = true
		foco.distance_fade_begin = 90.0
		foco.distance_fade_length = 30.0
		foco.visible = plata.night
		add_child(foco)
		plata.lights.append(foco)


## Plaza de barrio: fuente redonda al centro, bancas junto a los andadores, botes, macetas,
## un gabinete de luz en la esquina y un carrito de café con mesitas
func _park(center: Vector2, index: int, armory: bool) -> void:
	# Pasto y andadores quedan a 0.14 m sobre la calle
	# Cada pieza se asienta en el terreno de su propio lugar (CityGrid.lift)
	var middle := Vector3(center.x, 0.14, center.y)
	_fountain(CityGrid.lift(middle))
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
			_bench(Transform3D(facing, CityGrid.lift(spot)))
			if side > 0.0:
				_bin(Transform3D(facing, CityGrid.lift(spot + arm * 1.9)), (index + int(along)) % 2 == 0)
	for corner: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		_pot(CityGrid.lift(middle + corner * 4.2))
	var box_spot := CityGrid.lift(middle + Vector3(14.4, 0.0, -12.5))
	_far(_place("utility_box_02", Transform3D(Basis(Vector3.UP, PI * 0.5), box_spot)), 60.0, false)
	_box_collider(Vector3(0.5, 1.12, 0.95), box_spot + Vector3(0.0, 0.56, 0.0))
	# Carrito de café junto a un sendero, con sillas de plástico y una mesita
	var corner := Vector2(1.0 if index % 2 == 0 else -1.0, 1.0 if index % 3 == 0 else -1.0)
	var flat_spot := Vector3(center.x + corner.x * 5.2, 0.14, center.y + corner.y * 9.5)
	var spot := CityGrid.lift(flat_spot)
	var facing := 0.0 if corner.x > 0.0 else PI
	var cart := _place("CoffeeCart_01", Transform3D(Basis(Vector3.UP, facing + PI * 0.5), spot))
	_far(cart, 75.0, true)
	_box_collider(Vector3(1.2, 1.7, 2.2), spot + Vector3(0.0, 0.85, 0.0))
	for chair in [Vector3(2.0, 0.0, 1.2), Vector3(2.4, 0.0, -0.9)]:
		var place := CityGrid.lift(flat_spot + Vector3(chair.x * corner.x, 0.0, chair.z))
		_far(_place("plastic_monobloc_chair_01", Transform3D(Basis(Vector3.UP, facing + chair.z), place)), 50.0, false)
	var table := CityGrid.lift(flat_spot + Vector3(3.9 * corner.x, 0.0, 0.2))
	_far(_place("outdoor_table_chair_set_01", Transform3D(Basis(Vector3.UP, facing), table)), 50.0, false)
	_park_life(center, index, corner, armory)


## Lo que le da sombra y uso a cada parque: árboles de hoja ancha en los cuadros de
## pasto, setos en la orilla, flores alrededor de la fuente y, según el parque,
## juegos infantiles, una cancha de básquet o una pérgola con mesas.
func _park_life(center: Vector2, index: int, cart: Vector2, armory: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(center.x), roundi(center.y), 31])
	var quadrants: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	# El cuadro del gabinete de luz (+x, -z) y el del carrito no reciben juegos
	var free: Array[Vector2] = []
	for q in quadrants:
		if not q.is_equal_approx(Vector2(1, -1)) and not q.is_equal_approx(cart):
			free.append(q)
	var feature: Vector2 = free[index % free.size()]
	var kind := index % 3
	if armory:
		kind = 2
	match kind:
		0:
			_playground(center + feature * 9.6, feature)
		1:
			_court(center + feature * 9.6, feature)
		_:
			_pergola(center + feature * 9.6, feature)
	# Sombra: un árbol grande en cada cuadro libre y otro chico junto a la orilla
	for q in quadrants:
		if q.is_equal_approx(feature):
			continue
		var spots: Array[Vector2] = [q * Vector2(11.5, 11.5)]
		if not q.is_equal_approx(cart):
			spots.append(q * Vector2(6.8, 12.6))
		for offset in spots:
			var tree := center + offset + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8))
			var id: String = SHADE_TREES[rng.randi() % SHADE_TREES.size()]
			var where := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.1)), CityGrid.lift(Vector3(tree.x, 0.12, tree.y)))
			where = KitBatch.settle(id, where)
			_sombra.add(id, where)
			_kits.collider(Vector3(0.6, 3.0, 0.6), Transform3D(Basis.IDENTITY, where.origin + Vector3.UP * 1.5))
	# Un farol a la entrada de cada andador; dos de los cuatro alumbran de verdad
	for arm: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var at := center + arm * 12.9 + Vector2(-arm.y, arm.x) * 2.1
		var base := Transform3D(Basis.IDENTITY, CityGrid.lift(Vector3(at.x, 0.14, at.y)))
		_geo.cyl(0.06, 0.11, 3.8, base.translated_local(Vector3(0, 1.9, 0)), _geo.material(Color("2b3f49")), 8, true)
		_geo.sphere(0.27, base.translated_local(Vector3(0, 4.0, 0)), _geo.material(Color("ffdd8c"), 0.4, 0.0, 1.0), 10)
		if arm.y == 0.0:
			_focos.append(base.origin + Vector3.UP * 3.7)
	# Hilera junto a los setos: desde el aire el parque se lee como una mancha verde
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		for k: float in [-9.4, -4.6, 4.6, 9.4]:
			var tree := center + side * (CityGrid.LAWN_HALF - 1.9) + Vector2(-side.y, side.x) * k
			if tree.distance_to(center + Vector2(14.4, -12.5)) < 4.0 or tree.distance_to(center + feature * 9.6) < 6.5 or tree.distance_to(center + Vector2(cart.x * 5.2, cart.y * 9.5)) < 4.5:
				continue
			var where := KitBatch.settle("fresno_4", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 0.9)), CityGrid.lift(Vector3(tree.x, 0.12, tree.y))))
			_sombra.add("fresno_4", where)
			_kits.collider(Vector3(0.45, 2.6, 0.45), Transform3D(Basis.IDENTITY, where.origin + Vector3.UP * 1.3))
	# Setos bajos por la orilla del parque, abiertos donde llegan los andadores
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var across := Vector2(-side.y, side.x)
		for k in range(-4, 5):
			var along := k * 3.0
			if absf(along) < 3.5:
				continue
			var p := center + side * (CityGrid.LAWN_HALF - 0.6) + across * along
			# Junto al gabinete de luz no cabe el seto
			if p.distance_to(center + Vector2(14.4, -12.5)) < 2.6:
				continue
			var yaw := atan2(across.x, across.y)
			_kits.add("seto", KitBatch.settle("seto", Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(Vector3(p.x, 0.12, p.y)))))
	# Arriate de flores alrededor de la fuente
	var flowers := ["arbusto_flores", "flor_redA", "flor_yellowA", "flor_purpleA", "arbusto_grande_flores"]
	for i in 12:
		var angle := TAU * i / 12.0 + 0.26
		var p := center + Vector2.from_angle(angle) * 4.6
		if absf(p.x - center.x) < 2.0 or absf(p.y - center.y) < 2.0:
			continue
		var id: String = flowers[(i + index) % flowers.size()]
		_kits.add(id, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), CityGrid.lift(Vector3(p.x, 0.12, p.y))))


## Juegos infantiles sobre arena: columpios, resbaladilla, sube y baja y una barra
func _playground(at: Vector2, q: Vector2) -> void:
	var base := Transform3D(Basis(Vector3.UP, 0.0 if q.y > 0.0 else PI), CityGrid.lift(Vector3(at.x, 0.14, at.y)))
	var sand := _geo.material(Color("dcc69a"))
	var red := _geo.material(Color("c8423a"), 0.4, 0.3)
	var yellow := _geo.material(Color("e7b43a"), 0.4, 0.3)
	var blue := _geo.material(Color("2f79b8"), 0.4, 0.3)
	var chain := _geo.material(Color("3a3d42"), 0.4, 0.6)
	_geo.box(Vector3(8.6, 0.06, 8.6), base.translated_local(Vector3(0, 0.0, 0)), sand)
	for x: float in [-4.3, 4.3]:
		_geo.box(Vector3(0.25, 0.3, 8.6), base.translated_local(Vector3(x, 0.08, 0)), _geo.material(Color("8a6a4c")), true)
	for z: float in [-4.3, 4.3]:
		_geo.box(Vector3(8.6, 0.3, 0.25), base.translated_local(Vector3(0, 0.08, z)), _geo.material(Color("8a6a4c")))
	# Columpios: marco en A con dos asientos colgando
	var swing := base.translated_local(Vector3(-1.8, 0, -2.2))
	for x: float in [-2.0, 2.0]:
		for z: float in [-1.1, 1.1]:
			_leg(swing * Vector3(x, 0, z), swing * Vector3(x, 2.4, 0), 0.09, red)
		_geo.collider_box(Vector3(0.3, 2.4, 2.2), swing.translated_local(Vector3(x, 1.2, 0)))
	_geo.cyl(0.06, 0.06, 4.2, swing.translated_local(Vector3(0, 2.4, 0)).rotated_local(Vector3.FORWARD, PI * 0.5), red, 8)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.2, 0.2]:
			_geo.cable(swing * Vector3(x + z, 2.4, 0), swing * Vector3(x + z, 0.55, 0), 0.0, 1, chain)
		_geo.box(Vector3(0.6, 0.05, 0.25), swing.translated_local(Vector3(x, 0.55, 0)), yellow)
	# Resbaladilla: escalera, plataforma con techo y la rampa
	var slide := base.translated_local(Vector3(2.2, 0, 1.4))
	_geo.box(Vector3(1.1, 0.12, 1.1), slide.translated_local(Vector3(0, 1.6, 0)), blue, true)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			_geo.cyl(0.05, 0.05, 2.6, slide.translated_local(Vector3(x, 1.3, z)), yellow, 8)
	_geo.prism(Vector3(1.4, 0.5, 1.4), slide.translated_local(Vector3(0, 2.85, 0)), red)
	var ramp := slide.translated_local(Vector3(0, 0.82, 1.9)).rotated_local(Vector3.RIGHT, 0.62)
	_geo.box(Vector3(0.7, 0.06, 3.0), ramp, yellow)
	for x: float in [-0.36, 0.36]:
		_geo.box(Vector3(0.05, 0.22, 3.0), ramp.translated_local(Vector3(x, 0.11, 0)), yellow)
	for step in 5:
		_geo.box(Vector3(0.6, 0.05, 0.08), slide.translated_local(Vector3(0, 0.3 + step * 0.3, -0.75 - step * 0.05)), chain)
	# Sube y baja
	var seesaw := base.translated_local(Vector3(-1.6, 0, 2.4))
	_geo.prism(Vector3(0.4, 0.45, 0.5), seesaw.translated_local(Vector3(0, 0.22, 0)), blue)
	_geo.box(Vector3(3.2, 0.08, 0.3), seesaw.translated_local(Vector3(0, 0.5, 0)).rotated_local(Vector3.FORWARD, 0.14), red)
	_geo.collider_box(Vector3(3.2, 0.6, 0.5), seesaw.translated_local(Vector3(0, 0.3, 0)))


func _leg(a: Vector3, b: Vector3, thick: float, key: String) -> void:
	var along := b - a
	_geo.box(Vector3(thick, thick, along.length()), Transform3D(Basis.looking_at(along.normalized(), Vector3.RIGHT), (a + b) * 0.5), key)


## Media cancha de básquet con su tablero y una banca
func _court(at: Vector2, q: Vector2) -> void:
	var base := Transform3D(Basis(Vector3.UP, 0.0 if q.y > 0.0 else PI), CityGrid.lift(Vector3(at.x, 0.14, at.y)))
	var slab := _geo.material(Color("3f7a6a"))
	var line := _geo.material(Color("f2efe4"))
	_geo.box(Vector3(9.4, 0.06, 9.4), base, slab)
	for x: float in [-4.5, 4.5]:
		_geo.box(Vector3(0.08, 0.02, 9.0), base.translated_local(Vector3(x, 0.04, 0)), line)
	for z: float in [-4.5, 4.5]:
		_geo.box(Vector3(9.0, 0.02, 0.08), base.translated_local(Vector3(0, 0.04, z)), line)
	_geo.box(Vector3(3.6, 0.02, 0.08), base.translated_local(Vector3(0, 0.04, -0.4)), line)
	for x: float in [-1.8, 1.8]:
		_geo.box(Vector3(0.08, 0.02, 4.1), base.translated_local(Vector3(x, 0.04, 1.65)), _geo.material(Color("f2efe4")))
	_geo.torus(1.7, 1.78, base.translated_local(Vector3(0, 0.04, -0.4)), line, 28)
	# Tablero al fondo del cuadro, mirando a la cancha
	var hoop := base.translated_local(Vector3(0, 0, 4.2))
	_geo.cyl(0.09, 0.11, 3.4, hoop.translated_local(Vector3(0, 1.7, 0.6)), _geo.material(Color("3a3d42"), 0.4, 0.6), 8, true)
	_geo.box(Vector3(1.8, 1.05, 0.06), hoop.translated_local(Vector3(0, 3.35, 0.0)), _geo.material(Color("f7f5ee")))
	_geo.box(Vector3(0.6, 0.45, 0.07), hoop.translated_local(Vector3(0, 3.15, -0.01)), _geo.material(Color("c8423a")))
	_geo.torus(0.21, 0.24, hoop.translated_local(Vector3(0, 3.05, -0.3)), _geo.material(Color("e07b2e"), 0.4, 0.5), 16)
	var bench := base.translated_local(Vector3(-4.0, 0, -2.0)).rotated_local(Vector3.UP, PI * 0.5)
	_geo.box(Vector3(3.0, 0.45, 0.4), bench.translated_local(Vector3(0, 0.22, 0)), _geo.material(Color("a27a52")), true)


## Pérgola de madera con bugambilias, mesas de piedra y bancas
func _pergola(at: Vector2, q: Vector2) -> void:
	var base := Transform3D(Basis(Vector3.UP, 0.0 if q.y > 0.0 else PI), CityGrid.lift(Vector3(at.x, 0.14, at.y)))
	var wood := _geo.material(Color("7b4e30"))
	var stone := _geo.material(Color("c9b48f"))
	_geo.box(Vector3(8.0, 0.08, 6.4), base, _geo.material(Color("b9a585")))
	for x: float in [-3.6, 0.0, 3.6]:
		for z: float in [-2.8, 2.8]:
			_geo.box(Vector3(0.22, 2.7, 0.22), base.translated_local(Vector3(x, 1.35, z)), wood, true)
	for z: float in [-2.8, 2.8]:
		_geo.box(Vector3(7.8, 0.18, 0.18), base.translated_local(Vector3(0, 2.75, z)), wood)
	for k in 10:
		_geo.box(Vector3(0.12, 0.12, 6.4), base.translated_local(Vector3(-3.6 + k * 0.8, 2.9, 0)), wood)
	# Las vigas y el enrejado son sólidos: las bugambilias se apoyan en ellos
	_kits.collider(Vector3(7.8, 0.3, 6.4), base.translated_local(Vector3(0, 2.81, 0)))
	# Bugambilias sobre las vigas
	var bloom := ["arbusto_flores", "arbusto_grande_flores"]
	for k in 6:
		var p := base * Vector3(-3.2 + k * 1.3, 2.75, (k % 2) * 2.0 - 1.0)
		_kits.add(bloom[k % 2], Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3(1.1, 0.7, 1.1)), p))
	for x: float in [-1.8, 1.8]:
		var table := base.translated_local(Vector3(x, 0, 0))
		_geo.cyl(0.75, 0.75, 0.08, table.translated_local(Vector3(0, 0.76, 0)), stone, 16)
		_geo.cyl(0.18, 0.25, 0.72, table.translated_local(Vector3(0, 0.36, 0)), stone, 10, true)
		for z: float in [-1.2, 1.2]:
			_geo.box(Vector3(1.4, 0.42, 0.35), table.translated_local(Vector3(0, 0.21, z)), stone, true)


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
	Asientos.banca(where)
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
	# Arbusto de Quaternius con hojas con textura; uno de cada tres lleva flores
	var flowers := int(absf(base.x * 3.0 + base.z)) % 3 == 0
	var spin := fposmod(base.x + base.z * 1.7, TAU)
	_kits.add("arbusto_chico_flores" if flowers else "arbusto_chico", Transform3D(Basis(Vector3.UP, spin).scaled(Vector3.ONE * 1.05), base + Vector3.UP * 0.62))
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
